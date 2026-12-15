return {
	"folke/which-key.nvim",
	event = "VeryLazy",
	opts = { spec = { { "<leader>a", group = "AI" }, { "<leader>t", group = "Tests" } } },
	keys = {
		{
			"<leader>?",
			function() require("which-key").show({ global = false }) end,
			desc = "Buffer Local Keymaps (which-key)",
		},
	},
}
