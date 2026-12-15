return {
	{
		-- Backend only: suggestion/panel UIs are disabled because blink.cmp
		-- (see lua/plugins/completion.lua) consumes Copilot via blink-copilot
		-- and renders suggestions in the regular completion menu.
		"zbirenbaum/copilot.lua",
		cmd = "Copilot",
		event = "InsertEnter",
		opts = {
			suggestion = { enabled = false },
			panel = { enabled = false },
			filetypes = { markdown = true },
			should_attach = function(bufnr, name)
				return vim.bo[bufnr].buflisted and vim.bo[bufnr].buftype == ""
					and not require("config.ai").sensitive(name)
			end,
		},
		keys = {
			{ "<leader>ab", "<CMD>Copilot toggle<CR>", desc = "Toggle Copilot for this buffer" },
			{ "<leader>as", "<CMD>Copilot status<CR>",  desc = "Copilot status" },
			{ "<leader>aA", "<CMD>Copilot auth<CR>",    desc = "Copilot auth" },
			{ "<leader>aD", "<CMD>Copilot disable<CR>", desc = "Copilot disable" },
			{ "<leader>aE", "<CMD>Copilot enable<CR>",  desc = "Copilot enable" },
		},
	},
}
