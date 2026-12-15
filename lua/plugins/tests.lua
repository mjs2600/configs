local function pytest_runner(root)
	return { "uv", "run", "--directory", root, "--with", "pytest", "python" }
end

-- Neotest starts discovery in the editor's working directory. Start from the
-- open file instead, so each adapter can find its own workspace and metadata.
local function from_buffer(adapter)
	local function root(directory)
		if directory == vim.uv.cwd() then
			local file = require("nio").api.nvim_buf_get_name(0)
			if file ~= "" then directory = vim.fs.dirname(file) end
		end
		local workspace = adapter.root(directory)
		-- A Cargo member and its workspace have separate metadata caches.
		-- Load both before the directory scan, where blocking calls are unsafe.
		if workspace and adapter.name == "neotest-rust" then adapter.root(workspace) end
		return workspace
	end
	return vim.tbl_extend("force", adapter, { root = root })
end

local function test_options(tree, args)
	local position = tree:data()
	if position.path:match("%.rs$") or vim.startswith(args.adapter or "", "neotest-rust:") then
		local dir = position.type == "dir" and position.path or vim.fs.dirname(position.path)
		args.env = vim.tbl_extend("keep", args.env or {}, require("config.rust").environment(dir))
	end
	return args
end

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
	return closest
end

-- Keep test results local. Only the explicit AI shortcut opens a draft.
local function test_actions(client)
	local nio = require("nio")
	local failures = {}

	client.listeners.results = function(adapter, results, partial)
		if partial then return end
		local tree = client:get_position(nil, { adapter = adapter })
		if not tree then return end
		failures[adapter] = nil
		for id, result in vim.spairs(results) do
			local test = tree:get_key(id)
			if result.status == "failed" and result.short and test and test:data().type == "test" then
				failures[adapter] = { position = test:data(), traceback = result.short }
				break
			end
		end
	end

	local function debug_nearest()
		local file = nio.fn.expand("%:p")
		local tree = client:get_nearest(file, nio.fn.line(".") - 1)
		nio.scheduler()
		if not tree or tree:data().type ~= "test" then
			return vim.notify("Place the cursor in a Python test.")
		end
		local command = pytest_runner(require("config.python").root(file))
		vim.list_extend(command, { "-m", "pytest", "--pdb", "-s", tree:data().id })
		Snacks.terminal.open(command, { auto_close = false })
	end

	local function suite()
		local adapter = project_adapter(client)
		nio.scheduler()
		if not adapter then return vim.notify("No test suite found for this file.") end
		require("neotest").run.run({ suite = true, adapter = adapter })
	end

	local function investigate()
		local failure = failures[project_adapter(client)]
		nio.scheduler()
		if not failure then return vim.notify("No failure from the last run of this suite.") end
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
		suite = nio.create(suite, 0),
		investigate = nio.create(investigate, 0),
	}
end

return {
	"nvim-neotest/neotest",
	dependencies = {
		"nvim-neotest/neotest-python",
		"rouge8/neotest-rust",
		"nvim-neotest/nvim-nio",
		"nvim-lua/plenary.nvim",
		"nvim-treesitter/nvim-treesitter",
	},
	config = function()
		require("neotest").setup({
			adapters = {
				from_buffer(require("neotest-python")({ runner = "pytest", python = pytest_runner })),
				from_buffer(require("neotest-rust")),
			},
			consumers = { actions = test_actions },
			run = { augment = test_options },
			discovery = { filter_dir = function(name) return name ~= ".venv" and name ~= "target" end },
		})
	end,
	keys = {
		{ "<leader>tt", function() require("neotest").run.run() end, desc = "Run nearest test" },
		{ "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%:p")) end, desc = "Run test file" },
		{ "<leader>ta", function() require("neotest").actions.suite() end, desc = "Run project tests" },
		{ "<leader>tl", function() require("neotest").run.run_last() end, desc = "Repeat last test run" },
		{ "<leader>ts", function() require("neotest").summary.toggle() end, desc = "Toggle test summary" },
		{ "<leader>td", function() require("neotest").actions.debug() end, ft = "python", desc = "Debug nearest test with pdb" },
		{ "<leader>aT", function() require("neotest").actions.investigate() end, desc = "AI: investigate failing test" },
	},
}
