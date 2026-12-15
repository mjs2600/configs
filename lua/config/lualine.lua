require("config.toolchain").setup()

-- The Copilot plugin supplies the status component.
require("lualine").setup({
	options = {
		theme = 'nord',
		component_separators = { left = '', right = '' },
		section_separators = { left = '', right = '' },
	},
	sections = {
		lualine_b = {
			'branch',
			'diff',
			{
				'diagnostics',
				symbols = { error = ' ', warn = ' ', info = ' ', hint = ' ' },
			},
		},
		lualine_x = {
			function() return vim.b.toolchain_label or "" end,
			'copilot', 'encoding', 'fileformat', 'filetype',
		},
	},
})
