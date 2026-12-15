-- Reserve a space in the gutter to avoid layout shift
vim.opt.signcolumn = 'yes'

-- Buffer-local LSP keymaps. Navigation keymaps (gd, gD, gi, gr, gy) are
-- intentionally omitted here — snacks.picker provides fuzzy-find versions
-- in lua/plugins/snacks.lua. Format is on <leader>F (capital) so it doesn't
-- shadow the <leader>f* snacks file-picker group.
vim.api.nvim_create_autocmd('LspAttach', {
	desc = 'LSP actions',
	callback = function(event)
		local opts = { buffer = event.buf }
		vim.keymap.set('n', 'K', vim.lsp.buf.hover, opts)
		vim.keymap.set('n', 'gs', vim.lsp.buf.signature_help, opts)
		vim.keymap.set('n', '<F2>', vim.lsp.buf.rename, opts)
		vim.keymap.set('n', '<F4>', vim.lsp.buf.code_action, opts)
		if vim.bo[event.buf].filetype ~= "python" then
			vim.keymap.set({ "n", "x" }, "<leader>F", function()
				vim.lsp.buf.format({ async = true })
			end, opts)
		end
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

-- Share mise's Harper with Emacs, even if Mason has an older copy installed.
local harper = vim.fn.exepath("harper-ls")
if harper ~= "" then
	local filetypes = vim.deepcopy(vim.lsp.config.harper_ls.filetypes)
	vim.list_extend(filetypes, { "text", "org", "mail", "elixir", "terraform", "hcl", "javascriptreact" })
	local language_ids = { sh = "shellscript", cs = "csharp" }
	vim.lsp.config("harper_ls", {
		cmd = { harper, "--stdio" },
		filetypes = filetypes,
		get_language_id = function(_, filetype)
			return language_ids[filetype] or filetype
		end,
	})
	vim.lsp.enable("harper_ls")
end

-- Keep mise's tools ahead of any old Mason installations on PATH.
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

-- Skip special buffers and languages without a formatter.
vim.api.nvim_create_autocmd("BufWritePre", {
	callback = function(event)
		local buffer = vim.bo[event.buf]
		if not buffer.modified or buffer.buftype ~= "" or buffer.filetype == "oil" or buffer.filetype == "python" then
			return
		end
		if vim.api.nvim_get_mode().mode ~= "n" then
			return
		end
		local clients = vim.lsp.get_clients({ bufnr = event.buf, method = "textDocument/formatting" })
		if #clients > 0 then
			vim.lsp.buf.format({ bufnr = event.buf })
		end
	end,
})
