return {
	"folke/persistence.nvim",
	lazy = false,
	config = function()
		vim.api.nvim_create_autocmd("VimEnter", {
			once = true,
			nested = true, -- Restored buffers need FileType and LSP events.
			callback = function()
				-- Headless plugin management must leave editor sessions untouched.
				if #vim.api.nvim_list_uis() == 0 then return end
				local sessions = require("persistence")
				sessions.setup({ branch = true, need = 1 })
				if vim.fn.argc() == 0 and not vim.bo.modified then
					sessions.load()
				end
			end,
		})
	end,
	keys = {
		{ "<leader>qs", function() require("persistence").load() end, desc = "Restore project session" },
		{ "<leader>qS", function() require("persistence").select() end, desc = "Choose session" },
		{ "<leader>qd", function() require("persistence").stop() end, desc = "Skip saving this session" },
	},
}
