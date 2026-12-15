local M = {}

function M.sensitive(path)
	local name = vim.fs.basename(path):lower()
	return name == ".env" or name:match("^%.env%.") or name == ".netrc"
		or name == "credentials" or name:match("^credentials[%.%-]") or name:match("^secrets?%.")
		or name:match("^id_rsa") or name:match("^id_ed25519") or name:match("^id_ecdsa")
		or name:match("%.pem$") or name:match("%.key$") or name:match("%.p12$")
end

-- Open a draft so the user can inspect logs or a staged diff before sending.
function M.draft(prompt, lines)
	require("codecompanion").chat({
		user_prompt = prompt .. "\n\n" .. table.concat(lines, "\n"),
		auto_submit = false,
		stop_context_insertion = true,
	})
end

function M.ask(prompt, edit)
	return function()
		if M.sensitive(vim.api.nvim_buf_get_name(0)) then
			return vim.notify("Skipping Copilot context for this file.")
		end
		-- Capture the selection before the input prompt changes windows.
		local context = require("codecompanion.utils.context").get(vim.api.nvim_get_current_buf())
		local function send(question)
			if not question or not question:match("%S") then return end
			local source = context.is_visual and "#{selection}" or "#{buffer}"
			local tools = edit and "@{agent} " or ""
			require("codecompanion").chat({
				context = context,
				user_prompt = tools .. source .. " " .. question,
				stop_context_insertion = true,
			})
		end
		if prompt then
			send(prompt)
		else
			vim.ui.input({ prompt = "Ask AI: " }, send)
		end
	end
end

function M.diagnostics()
	local file = vim.api.nvim_buf_get_name(0)
	if M.sensitive(file) then return vim.notify("Skipping Copilot context for this file.") end
	local row = vim.api.nvim_win_get_cursor(0)[1]
	local diagnostics = vim.diagnostic.get(0, { lnum = row - 1 })
	if #diagnostics == 0 then return vim.notify("No diagnostics on this line.") end
	local lines = { vim.fs.basename(file) .. ":" .. row, vim.api.nvim_get_current_line() }
	for _, item in ipairs(diagnostics) do
		table.insert(lines, ("%s %s: %s"):format(item.source or "", item.code or "", item.message))
	end
	M.draft("Explain these diagnostics and suggest fixes.", lines)
end

function M.staged(prompt)
	return function()
		local path = vim.api.nvim_buf_get_name(0)
		local root = vim.fs.root(path, ".git") or vim.fn.getcwd()
		local command = { "git", "diff", "--cached", "--no-ext-diff", "--no-textconv", "--no-color" }
		local result = vim.system(command, { cwd = root, text = true }):wait()
		if result.code ~= 0 then return vim.notify(result.stderr, vim.log.levels.ERROR) end
		if result.stdout == "" then return vim.notify("No staged changes.") end
		M.draft(prompt, { "```diff", result.stdout, "```" })
	end
end

return M
