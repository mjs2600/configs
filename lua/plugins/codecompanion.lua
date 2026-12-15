local ai = require("config.ai")

local function active_chat()
	return require("codecompanion.interactions.chat").last_chat() or require("codecompanion").chat()
end

return {
	"olimorris/codecompanion.nvim",
	version = "v19.25.0",
	branch = "main",
	cmd = { "CodeCompanion", "CodeCompanionChat", "CodeCompanionActions" },
	dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
	opts = function()
		local wide = vim.o.columns >= 120
		return {
			interactions = {
				chat = {
					adapter = { name = "copilot", model = "auto" },
					-- Only the edit shortcuts opt into the agent's write and shell tools.
					tools = {
						opts = { default_tools = { "read_file", "file_search", "grep_search", "get_diagnostics" } },
					},
				},
				inline = { adapter = { name = "copilot", model = "auto" } },
			},
			display = {
				chat = {
					start_in_insert_mode = true,
					window = {
						layout = wide and "vertical" or "horizontal",
						position = wide and "right" or "bottom",
						width = 0.4,
						height = 0.4,
					},
				},
			},
		}
	end,
	keys = {
		{ "<leader>aq", ai.ask(), desc = "AI: quick ask", mode = { "n", "x" } },
		{ "<leader>ac", ai.staged("Suggest a concise commit message for these staged changes."), desc = "AI: commit message" },
		{ "<leader>ag", ai.staged("Review these staged changes for bugs and missing tests."), desc = "AI: review staged diff" },
		{ "<leader>ah", function() require("codecompanion").sessions() end, desc = "AI: restore saved chat" },
		{ "<leader>ax", ai.diagnostics, desc = "AI: explain diagnostics on this line" },
		{ "<leader>am", function()
			require("codecompanion.interactions.chat.keymaps.change_adapter").select_model(active_chat())
		end, desc = "AI: pick model" },
		{ "<leader>ar", function() active_chat():clear() end, desc = "AI: reset chat" },
		{ "<leader>aa", "<CMD>CodeCompanionChat Toggle<CR>", desc = "AI: toggle chat", mode = { "n", "v" } },
		{ "<leader>an", "<CMD>CodeCompanionChat<CR>", desc = "AI: new chat", mode = { "n", "v" } },
		{ "<leader>ap", "<CMD>CodeCompanionActions<CR>", desc = "AI: actions", mode = { "n", "v" } },
		{ "<leader>av", "<CMD>CodeCompanionChat Add<CR>", desc = "AI: add selection to chat", mode = "v" },
		{ "<leader>ai", ":CodeCompanion ", desc = "AI: inline edit", mode = { "n", "v" } },
		{ "<leader>ae", ai.ask("Explain this code."), desc = "AI: explain", mode = { "n", "x" } },
		{ "<leader>aR", ai.ask("Review this code for bugs. Report findings without editing files."), desc = "AI: review", mode = { "n", "x" } },
		{ "<leader>af", ai.ask("Find and fix the problem in this code. Apply the edits and run relevant tests.", true), desc = "AI: fix", mode = { "n", "x" } },
		{ "<leader>ao", ai.ask("Improve this code's performance and readability. Apply the edits.", true), desc = "AI: optimize", mode = { "n", "x" } },
		{ "<leader>ad", ai.ask("Add useful documentation to this code. Apply the edits.", true), desc = "AI: document", mode = { "n", "x" } },
		{ "<leader>at", ai.ask("Add tests for this code and run them.", true), desc = "AI: tests", mode = { "n", "x" } },
	},
}
