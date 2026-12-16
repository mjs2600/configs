return {
	"folke/which-key.nvim",
	event = "VeryLazy",
	opts = {
		spec = {
			{ "<leader>a", group = "AI" },
			{ "<leader>f", group = "Files" },
			{ "<leader>g", group = "Git" },
			{ "<leader>p", group = "Projects" },
			{ "<leader>q", group = "Sessions" },
			{ "<leader>s", group = "Search" },
			{ "<leader>t", group = "Tests" },
			{ "<leader>u", group = "Toggles" },
			{ "<localleader>t", group = "Tests" },
		},
	},
	keys = {
		{
			"<leader>?",
			function() require("which-key").show({ global = false }) end,
			desc = "Buffer Local Keymaps (which-key)",
		},
	},
}
