-- Run without plugins, credentials, or a network connection.
vim.opt.runtimepath:prepend(arg[1])
local python = require("config.python")
local ai = require("config.ai")
local root = vim.fn.getcwd() .. "/sample project"
local file = root .. "/src/example.py"
vim.fn.mkdir(root .. "/src", "p")
vim.fn.mkdir(root .. "/.venv/bin", "p")
vim.fn.writefile({}, root .. "/pyproject.toml")
assert(vim.uv.fs_symlink(vim.fn.exepath("python3"), root .. "/.venv/bin/python"))
vim.env.VIRTUAL_ENV = "/another/project/.venv"
assert(python.root(file) == root)
assert(python.environment(root .. "/src") == root .. "/.venv")
assert(vim.env.VIRTUAL_ENV == "/another/project/.venv")

local chat
package.loaded.codecompanion = { chat = function(args) chat = args end }
package.loaded["codecompanion.utils.context"] = {
	get = function() return { is_visual = vim.fn.mode() == "V" } end,
}
for _, name in ipairs({ ".env", ".env.local", "credentials.json", "id_ed25519", "private.pem" }) do
	assert(ai.sensitive(root .. "/" .. name))
end
vim.api.nvim_buf_set_name(0, root .. "/.env")
ai.ask("Explain")()
assert(not chat)

vim.api.nvim_buf_set_name(0, file)
ai.ask("Review")()
assert(chat.user_prompt == "#{buffer} Review")
vim.cmd("normal! V")
ai.ask("Fix", true)()
assert(chat.user_prompt == "@{agent} #{selection} Fix")
vim.cmd("normal! V")

vim.api.nvim_buf_set_lines(0, 0, -1, false, { "x = 1", "y = 2" })
vim.diagnostic.set(vim.api.nvim_create_namespace("test"), 0, {
	{ lnum = 0, col = 0, message = "first diagnostic" },
	{ lnum = 1, col = 0, message = "unrelated diagnostic" },
})
ai.diagnostics()
assert(chat.auto_submit == false)
assert(chat.user_prompt:find("first diagnostic") and not chat.user_prompt:find("unrelated"))

-- The editor is outside the repository and the working file has since changed.
local function git(...)
	local result = vim.system({ "git", ... }, { cwd = root }):wait()
	assert(result.code == 0, result.stderr)
end
git("init", "-q")
vim.fn.writefile({ "staged = True" }, file)
git("add", "src/example.py")
vim.fn.writefile({ "unsaved = True" }, file)
ai.staged("Review")()
assert(chat.auto_submit == false)
assert(chat.user_prompt:find("staged = True") and not chat.user_prompt:find("unsaved"))
