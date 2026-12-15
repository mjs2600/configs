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
		local python = require("neotest-python")({
			runner = "pytest",
			python = require("config.python").pytest_runner,
		})
		require("neotest").setup({
			adapters = { from_buffer(python), from_buffer(require("neotest-rust")) },
			consumers = { actions = require("config.test_actions") },
			run = { augment = test_options },
			discovery = { filter_dir = function(name) return name ~= ".venv" and name ~= "target" end },
		})
	end,
	keys = {
		{ "<leader>tt", function() require("neotest").run.run() end, desc = "Run nearest test" },
		{ "<leader>tf", function() require("neotest").run.run(vim.fn.expand("%:p")) end, desc = "Run test file" },
		{ "<leader>ta", function() require("neotest").actions.suite() end, desc = "Run project tests" },
		{ "<leader>tl", function() require("neotest").run.run_last() end, desc = "Repeat last test run" },
		{ "<leader>tr", function() require("neotest").actions.rerun() end, desc = "Rerun failed tests" },
		{ "<leader>to", function() require("neotest").output_panel.toggle() end, desc = "Toggle test output" },
		{ "<leader>tw", function() require("neotest").watch.toggle(vim.fn.expand("%:p")) end, desc = "Toggle test file watch" },
		{ "<leader>tx", function() require("neotest").actions.stop() end, desc = "Stop running tests" },
		{ "<leader>tc", function() require("neotest").actions.coverage() end, desc = "Run suite with coverage" },
		{ "<leader>ts", function() require("neotest").summary.toggle() end, desc = "Toggle test summary" },
		{ "<leader>td", function() require("neotest").actions.debug() end,
			ft = { "python", "rust" }, desc = "Debug nearest test" },
		{ "<leader>aT", function() require("neotest").actions.investigate() end, desc = "AI: investigate failing test" },
	},
}
