return {
	"stevearc/conform.nvim",
	ft = "python",
	opts = {
		formatters_by_ft = { python = { "ruff_organize_imports", "ruff_format" } },
		format_on_save = function(bufnr)
			if vim.bo[bufnr].filetype == "python" then
				return { timeout_ms = 2000 }
			end
		end,
	},
	keys = {
		{ "<leader>F", function() require("conform").format() end, ft = "python", desc = "Sort imports and format" },
		{ "<leader>F", function() require("conform").format({ formatters = { "ruff_format" } }) end,
			ft = "python", mode = "x", desc = "Format selection" },
	},
}
