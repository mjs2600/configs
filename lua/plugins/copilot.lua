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
		},
		keys = {
			{ "<leader>as", "<CMD>Copilot status<CR>",  desc = "Copilot status" },
			{ "<leader>aA", "<CMD>Copilot auth<CR>",    desc = "Copilot auth" },
			{ "<leader>aD", "<CMD>Copilot disable<CR>", desc = "Copilot disable" },
			{ "<leader>aE", "<CMD>Copilot enable<CR>",  desc = "Copilot enable" },
		},
	},
}
