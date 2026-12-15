local function active_chat()
	return require("codecompanion.interactions.chat").last_chat() or require("codecompanion").chat()
end

local function ask(prompt)
	return function()
		require("codecompanion").chat({ user_prompt = "#{buffer} " .. prompt })
	end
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
					-- Ordinary chat requests can edit files and run tests.
					tools = { opts = { default_tools = { "agent" } } },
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
		{ "<leader>aq", function()
			vim.ui.input({ prompt = "Ask AI: " }, function(input)
				if input and input:match("%S") then ask(input)() end
			end)
		end, desc = "AI: quick ask" },
		{ "<leader>ac", function()
			require("codecompanion").chat({
				user_prompt = "Read the staged git diff and suggest a concise commit message. Do not edit files or create a commit.",
			})
		end, desc = "AI: commit message" },
		{ "<leader>am", function()
			require("codecompanion.interactions.chat.keymaps.change_adapter").select_model(active_chat())
		end, desc = "AI: pick model" },
		{ "<leader>ar", function() active_chat():clear() end, desc = "AI: reset chat" },
		{ "<leader>aa", "<CMD>CodeCompanionChat Toggle<CR>", desc = "AI: toggle chat", mode = { "n", "v" } },
		{ "<leader>an", "<CMD>CodeCompanionChat<CR>", desc = "AI: new chat", mode = { "n", "v" } },
		{ "<leader>ap", "<CMD>CodeCompanionActions<CR>", desc = "AI: actions", mode = { "n", "v" } },
		{ "<leader>av", "<CMD>CodeCompanionChat Add<CR>", desc = "AI: add selection to chat", mode = "v" },
		{ "<leader>ai", ":CodeCompanion ", desc = "AI: inline edit", mode = { "n", "v" } },
		{ "<leader>ae", ask("Explain this code."), desc = "AI: explain", mode = { "n", "v" } },
		{ "<leader>aR", ask("Review this code for bugs. Report findings without editing files."), desc = "AI: review", mode = { "n", "v" } },
		{ "<leader>af", ask("Find and fix the problem in this code. Apply the edits and run relevant tests."), desc = "AI: fix", mode = { "n", "v" } },
		{ "<leader>ao", ask("Improve this code's performance and readability. Apply the edits."), desc = "AI: optimize", mode = { "n", "v" } },
		{ "<leader>ad", ask("Add useful documentation to this code. Apply the edits."), desc = "AI: document", mode = { "n", "v" } },
		{ "<leader>at", ask("Add tests for this code and run them."), desc = "AI: tests", mode = { "n", "v" } },
	},
}
