-- Neotest IDs include both the adapter name and its discovered project root.
-- A directory alone is ambiguous when Python and Rust share a repository.
local function project_adapter(client)
	local file = vim.api.nvim_buf_get_name(0)
	local prefix = "neotest-" .. vim.bo.filetype .. ":"
	local closest
	for _, id in ipairs(client:get_adapters()) do
		local root = id:sub(#prefix + 1)
		if vim.startswith(id, prefix) and vim.fs.relpath(root, file) then
			if not closest or #id > #closest then closest = id end
		end
	end
	if closest then return closest, closest:sub(#prefix + 1) end
end

local function coverage(adapter, root)
	local command
	if vim.startswith(adapter, "neotest-rust:") then
		command = { "mise", "exec", "--", "cargo", "llvm-cov", "nextest", "--workspace" }
	else
		command = { "uv", "run", "--with", "pytest-cov", "python", "-m", "pytest", "--cov", "--cov-report=term-missing" }
	end
	-- Keep the report open in normal mode so it can be searched and copied.
	local terminal = Snacks.terminal.open(command, { cwd = root, interactive = false })
	vim.keymap.set("n", "<leader>tx", function()
		local job = vim.b[terminal.buf].terminal_job_id
		if job and vim.fn.jobwait({ job }, 0)[1] == -1 then vim.fn.jobstop(job) end
	end, { buffer = terminal.buf, desc = "Stop coverage" })
end

return function(client)
	local nio = require("nio")
	local failures = {}
	local retrying = {}
	local stopping = {}

	local function project_action(action)
		return nio.create(function()
			local adapter, root = project_adapter(client)
			nio.scheduler()
			if not adapter then return vim.notify("No test suite found for this file.") end
			action(adapter, root)
		end, 0)
	end

	client.listeners.results = function(adapter, results, partial)
		if partial then return end
		-- Neotest reports interrupted tests as failures. Preserve the last completed run.
		if (stopping[adapter] or 0) > 0 then
			stopping[adapter] = stopping[adapter] - 1
			return
		end
		local tree = client:get_position(nil, { adapter = adapter })
		if not tree then return end
		-- Each retry reports separately. Keep the rest of the failed batch intact.
		if not retrying[adapter] then failures[adapter] = {} end
		for id, result in pairs(results) do
			local test = tree:get_key(id)
			failures[adapter][id] = nil
			if result.status == "failed" and test and test:data().type == "test" then
				failures[adapter][id] = { position = test:data(), traceback = result.short }
			end
		end
	end

	local function suite(adapter)
		require("neotest").run.run({ suite = true, adapter = adapter })
	end

	local function rerun(adapter)
		if retrying[adapter] or (stopping[adapter] or 0) > 0 then return end
		local ids = vim.tbl_keys(failures[adapter] or {})
		if #ids == 0 then return vim.notify("No failed tests to rerun.") end
		table.sort(ids)
		retrying[adapter] = true
		-- Retry one at a time to avoid concurrent writes to the same result files.
		for _, id in ipairs(ids) do
			if not retrying[adapter] then break end
			require("neotest").run.run({ id, adapter = adapter })
		end
		retrying[adapter] = nil
	end

	local function stop(adapter)
		retrying[adapter] = nil
		for _, run in ipairs(client:running_positions()) do
			if run.adapter == adapter then
				stopping[adapter] = (stopping[adapter] or 0) + 1
				client:stop(run.position, { adapter = adapter })
			end
		end
	end

	local function debug_nearest()
		local file = nio.fn.expand("%:p")
		local tree = client:get_nearest(file, nio.fn.line(".") - 1)
		nio.scheduler()
		if not tree or tree:data().type ~= "test" then
			return vim.notify("Place the cursor in a test.")
		end
		if file:match("%.rs$") then return require("config.rust").debug_test(file, tree:data().id) end
		local python = require("config.python")
		local command = python.pytest_runner(python.root(file))
		vim.list_extend(command, { "-m", "pytest", "--pdb", "-s", tree:data().id })
		Snacks.terminal.open(command, { auto_close = false })
	end

	-- Keep failures local until the user explicitly requests a draft.
	local function investigate(adapter)
		local failure
		for _, result in vim.spairs(failures[adapter] or {}) do
			if result.traceback then
				failure = result
				break
			end
		end
		if not failure then return vim.notify("No failure details from the last run of this suite.") end
		local test = failure.position
		if vim.fn.filereadable(test.path) == 0 then return vim.notify("Test file moved. Run the tests again.") end
		local lines = vim.fn.readfile(test.path, "", test.range[3] + 1)
		local source = table.concat(lines, "\n", test.range[1] + 1, #lines)
		local traceback = failure.traceback:gsub("\27%[[%d;]*m", "")
		local language = test.path:match("%.rs$") and "rust" or "python"
		require("config.ai").draft("Explain this test failure and suggest a fix.", {
			test.id, "```" .. language, source, "```", "```text", traceback, "```",
		})
	end

	return {
		debug = nio.create(debug_nearest, 0),
		suite = project_action(suite),
		rerun = project_action(rerun),
		stop = project_action(stop),
		coverage = project_action(coverage),
		investigate = project_action(investigate),
	}
end
