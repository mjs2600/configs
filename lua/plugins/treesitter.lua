return {
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "master", -- This config uses the legacy configs.setup API.
		build = ":TSUpdate",
		opts = {
			ensure_installed = {
				"elixir", "heex", "html", "javascript", "just",
				"lua", "markdown", "markdown_inline", "python", "query", "rust", "yaml",
			},
			highlight = { enable = true },
			indent = { enable = true },
		},
		config = function(_, opts)
			require("nvim-treesitter.configs").setup(opts)
			-- The legacy plugin's Markdown directive uses the pre-0.12 capture API.
			-- Neovim's bundled query handles fenced code blocks with the current API.
			if vim.fn.has("nvim-0.12") == 1 then
				local query = vim.env.VIMRUNTIME .. "/queries/markdown/injections.scm"
				vim.treesitter.query.set("markdown", "injections", table.concat(vim.fn.readfile(query), "\n"))
			end
		end,
	},
}
