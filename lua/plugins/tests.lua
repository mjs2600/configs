local function pytest_runner(root)
	return { "uv", "run", "--directory", root, "--with", "pytest", "python" }
end

local function project_root()
	if vim.bo.filetype == "rust" then
		local server = vim.lsp.get_clients({ bufnr = 0, name = "rust_analyzer" })[1]
		return server and server.root_dir or vim.fs.root(0, "Cargo.toml")
	end
	return require("config.python").root(vim.api.nvim_buf_get_name(0))
end

local function test_options(tree, args)
	local position = tree:data()
	local dir = position.type == "dir" and position.path or vim.fs.dirname(position.path)
	if position.path:match("%.rs$") or (position.type == "dir" and vim.fs.root(dir, "Cargo.toml")) then
		args.env = vim.tbl_extend("keep", args.env or {}, require("config.rust").environment(dir))
	end
	return args
end

-- Keep test results local. Only the explicit AI shortcut opens a draft.
local function test_actions(client)
	local nio = require("nio")
	local failures = {}

	client.listeners.results = function(adapter, results, partial)
		if partial then return end
		local tree = client:get_position(nil, { adapter = adapter })
		if not tree then return end
		local root = tree:data().path
		failures[root] = nil
		for id, result in vim.spairs(results) do
			local test = tree:get_key(id)
			if result.status == "failed" and result.short and test and test:data().type == "test" then
				failures[root] = { position = test:data(), traceback = result.short }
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

	local function investigate()
		local failure = failures[project_root()]
		if not failure then return vim.notify("No failure from the last run in this project.") end
		local test = failure.position
		if vim.fn.filereadable(test.path) == 0 then return vim.notify("Test file moved. Run pytest again.") end
		local lines = vim.fn.readfile(test.path, "", test.range[3] + 1)
		local source = table.concat(lines, "\n", test.range[1] + 1, #lines)
		local traceback = failure.traceback:gsub("\27%[[%d;]*m", "")
		local language = test.path:match("%.rs$") and "rust" or "python"
		require("config.ai").draft("Explain this test failure and suggest a fix.", {
			test.id, "```" .. language, source, "```", "```text", traceback, "```",
		})
	end

	return { debug = nio.create(debug_nearest, 0), investigate = investigate }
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
				require("neotest-python")({ runner = "pytest", python = pytest_runner }),
				require("neotest-rust"),
			},
			consumers = { actions = test_actions },
			run = { augment = test_options },
			discovery = { filter_dir = function(name) return name ~= ".venv" and name ~= "target" end },
		})
	end,
	keys = {
		{ "<leader>tt", function() require("neotest").run.run() end, desc = "Run nearest test" },
		{ "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%:p")) end, desc = "Run test file" },
		{ "<leader>ta", function()
			require("neotest").run.run(project_root())
		end, desc = "Run project tests" },
		{ "<leader>tl", function() require("neotest").run.run_last() end, desc = "Repeat last test run" },
		{ "<leader>ts", function() require("neotest").summary.toggle() end, desc = "Toggle test summary" },
		{ "<leader>td", function() require("neotest").actions.debug() end, ft = "python", desc = "Debug nearest test with pdb" },
		{ "<leader>aT", function() require("neotest").actions.investigate() end, desc = "AI: investigate failing test" },
	},
}
