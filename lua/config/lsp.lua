-- Keep the gutter width stable as diagnostics appear.
vim.opt.signcolumn = 'yes'

-- Snacks handles navigation. Conform handles formatting for all languages.
vim.api.nvim_create_autocmd('LspAttach', {
	desc = 'LSP actions',
	callback = function(event)
		local opts = { buffer = event.buf }
		vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
		vim.keymap.set('n', 'gs', vim.lsp.buf.signature_help, opts)
		vim.keymap.set('n', '<F2>', vim.lsp.buf.rename, opts)
		vim.keymap.set('n', '<F4>', vim.lsp.buf.code_action, opts)
	end,
})

-- Register overrides before Mason enables the installed servers.
vim.lsp.config("lua_ls", {
	settings = {
		Lua = { diagnostics = { globals = { "vim" } } },
	},
})
vim.lsp.config("nextls", {
	cmd = { "nextls", "--stdio" },
	init_options = {
		extensions = { credo = { enable = true } },
		experimental = { completions = { enable = true } },
	},
})

-- Share the Harper binary from mise with Emacs, even if Mason has an older copy.
local harper = vim.fn.exepath("harper-ls")
if harper ~= "" then
	local filetypes = vim.deepcopy(vim.lsp.config.harper_ls.filetypes)
	vim.list_extend(filetypes, { "text", "org", "mail", "elixir", "terraform", "hcl", "javascriptreact" })
	local language_ids = { sh = "shellscript", cs = "csharp" }
	vim.lsp.config("harper_ls", {
		cmd = { harper, "--stdio" },
		-- Harper expects a JSON object even when using its default rules.
		settings = { ["harper-ls"] = vim.empty_dict() },
		filetypes = filetypes,
		get_language_id = function(_, filetype)
			return language_ids[filetype] or filetype
		end,
	})
	vim.lsp.enable("harper_ls")
end

-- Keep tools from mise ahead of any old Mason installations on PATH.
require("config.markdown").setup()
require("config.python").setup()
require("config.rust").setup()
require("mason").setup({ PATH = "append" })
local managed_servers = {
	"awk_ls", "bashls", "lua_ls", "nextls",
}
require("mason-lspconfig").setup({
	ensure_installed = managed_servers,
	automatic_enable = managed_servers,
})
