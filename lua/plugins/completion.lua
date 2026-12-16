local function copilot_only(cmp)
	return cmp.show({ providers = { "copilot" } })
end

return {
	{
		-- Keep language-server matches competitive with asynchronous suggestions.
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
				["<M-/>"] = { copilot_only },
				["<C-x><C-a>"] = { copilot_only },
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
						score_offset = 0,
						async = true,
					},
				},
			},
			fuzzy = { implementation = "prefer_rust_with_warning" },
		},
		opts_extend = { "sources.default" },
	},
}
