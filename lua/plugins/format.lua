-- Use a project's formatter when installed. Otherwise let its language server format.
local function optional(name)
	return function(bufnr)
		local info = require("conform").get_formatter_info(name, bufnr)
		return info.available and { name } or {}
	end
end

local prettier = optional("prettier")

local function format_selection()
	if vim.fn.mode() == "\22" then return vim.notify("Select characters or lines to format.") end
	-- Import sorting would also change lines outside the selection.
	local formatters = vim.bo.filetype == "python" and { "ruff_format" } or nil
	require("conform").format({ formatters = formatters })
end

return {
	"stevearc/conform.nvim",
	event = "BufWritePre",
	opts = {
		-- The Rust language server supplies the project's edition and toolchain.
		default_format_opts = { lsp_format = "fallback", timeout_ms = 2000 },
		formatters_by_ft = {
			python = { "ruff_organize_imports", "ruff_format" },
			go = optional("goimports"),
			javascript = prettier,
			javascriptreact = prettier,
			typescript = prettier,
			typescriptreact = prettier,
			json = prettier,
			jsonc = prettier,
			terraform = { "terraform_fmt" },
			["terraform-vars"] = { "terraform_fmt" },
		},
		format_on_save = function(bufnr)
			local buffer = vim.bo[bufnr]
			if not buffer.modified or buffer.buftype ~= "" or buffer.filetype == "oil" then return end
			if vim.api.nvim_get_mode().mode == "n" then return { bufnr = bufnr } end
		end,
	},
	keys = {
		{ "<leader>F", function() require("conform").format() end, desc = "Format file" },
		{ "<leader>F", format_selection, mode = "x", desc = "Format selection" },
	},
}
