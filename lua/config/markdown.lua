local M = { vault = vim.fn.expand("~/Notes") }

local function in_vault(bufnr)
	return vim.startswith(vim.api.nvim_buf_get_name(bufnr), M.vault .. "/")
end

function M.setup()
	vim.api.nvim_create_autocmd("FileType", {
		group = vim.api.nvim_create_augroup("MarkdownWriting", { clear = true }),
		pattern = "markdown",
		callback = function(event)
			-- Wrap paragraphs at word boundaries without changing the file.
			vim.opt_local.linebreak = true
			vim.opt_local.breakindent = true
			if in_vault(event.buf) then vim.opt_local.conceallevel = 2 end
		end,
	})

	-- Obsidian supplies its own link completion and navigation in the vault.
	vim.lsp.config("marksman", {
		root_dir = function(bufnr, on_dir)
			if in_vault(bufnr) then return end
			on_dir(vim.fs.root(bufnr, { ".marksman.toml", ".git" }))
		end,
	})
	if vim.fn.executable("marksman") == 1 then vim.lsp.enable("marksman") end
end

return M
