return {
	{
		-- Completion sources: copilot sits above lsp via score_offset=100.
		-- async=true ensures Copilot's network latency doesn't block the menu.
		"saghen/blink.cmp",
		version = "1.*",
		dependencies = {
			"rafamadriz/friendly-snippets",
			"fang2hou/blink-copilot",
			"L3MON4D3/LuaSnip",
			"onsails/lspkind.nvim",
		},
		---@module 'blink.cmp'
		---@type blink.cmp.Config
		opts = {
			keymap = {
				preset = "super-tab",
				["<C-y>"] = { "select_and_accept", "fallback" },
				["<C-x><C-a>"] = {
					function(cmp) return cmp.show({ providers = { "copilot" } }) end,
				},
			},
			appearance = { nerd_font_variant = "mono" },
			completion = {
				-- Preview candidates without inserting them while navigating.
				list = { selection = { preselect = true, auto_insert = false } },
				menu = {
					draw = {
						treesitter = { "lsp" },
						columns = {
							{ "kind_icon" },
							{ "label", "label_description", gap = 1 },
							{ "source_name" },
						},
					},
				},
				documentation = {
					auto_show = true,
					auto_show_delay_ms = 200,
					window = { border = "rounded" },
				},
			},
			signature = { enabled = true },
			sources = {
				default = { "copilot", "lsp", "path", "snippets", "buffer" },
				providers = {
					copilot = {
						name = "Copilot",
						module = "blink-copilot",
						score_offset = 100,
						async = true,
					},
				},
			},
			fuzzy = { implementation = "prefer_rust_with_warning" },
		},
		opts_extend = { "sources.default" },
	},
}
