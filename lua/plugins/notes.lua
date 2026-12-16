local vault = require("config.markdown").vault

return {
	{
		"obsidian-nvim/obsidian.nvim",
		version = "^3.16.10",
		cond = vim.fn.isdirectory(vault) == 1,
		event = {
			{ event = { "BufReadPre", "BufNewFile" }, pattern = vault .. "/**.{md,markdown}" },
		},
		cmd = "Obsidian",
		keys = {
			{ "<leader>fo", "<cmd>Obsidian quick_switch<cr>", desc = "Find Obsidian notes" },
			{ "<leader>so", "<cmd>Obsidian search<cr>", desc = "Search Obsidian notes" },
		},
		opts = {
			legacy_commands = false,
			workspaces = { { name = "Notes", path = vault } },
			picker = { name = "snacks.picker" },
			note_id_func = function(title, dir) return require("obsidian.builtin").title_id(title, dir) end,
			-- Preserve the metadata written by Obsidian on other devices.
			frontmatter = { enabled = false },
		},
	},
	{
		"epwalsh/pomo.nvim",
		version = "*",
		cmd = { "TimerStart", "TimerRepeat", "TimerSession" },
		dependencies = { "rcarriga/nvim-notify" },
		opts = {
			update_interval = 1000,
			notifiers = {
				{
					name = "Default",
					opts = {
						sticky = true,
						title_icon = "󱎫",
						text_icon = "󰄉",
					},
				},
				{ name = "System" },
			},
			timers = {
				Break = { { name = "System" } },
			},
			sessions = {
				pomodoro = {
					{ name = "Work",        duration = "25m" },
					{ name = "Short Break", duration = "5m" },
					{ name = "Work",        duration = "25m" },
					{ name = "Short Break", duration = "5m" },
					{ name = "Work",        duration = "25m" },
					{ name = "Long Break",  duration = "15m" },
				},
			},
		},
	},
}
