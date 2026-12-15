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
vim.env.VIRTUAL_ENV = root .. "/.venv/"
assert(not python.environment(vim.fn.getcwd()))
vim.env.VIRTUAL_ENV = vim.fn.getcwd() .. "/named"
assert(vim.uv.fs_symlink(root .. "/.venv", vim.env.VIRTUAL_ENV))
assert(python.environment(vim.fn.getcwd()) == vim.env.VIRTUAL_ENV)
assert(python.environment(root) == root .. "/.venv")

-- Choose the version from the buffer's directory even if the editor started elsewhere.
local mise = root .. "/mise"
vim.fn.writefile({ "#!/bin/sh", 'test "$PWD" = "$PROJECT" && test "$*" = "current rust" && echo stable' }, mise)
vim.fn.setfperm(mise, "rwx------")
vim.env.PATH = root .. ":" .. vim.env.PATH
vim.env.PROJECT = root
require("config.toolchain").setup()
vim.api.nvim_buf_set_name(0, root .. "/lib.rs")
vim.bo.filetype = "rust"
assert(vim.wait(2000, function() return vim.b.toolchain_label == "Rust:stable" end))
assert(require("config.rust").environment(root).RUSTUP_TOOLCHAIN == "stable")
vim.api.nvim_buf_set_name(0, file)
vim.bo.filetype = "python"
assert(vim.b.toolchain_label == "Py:sample project/.venv")

-- Both languages use one save hook. Never run it in file pickers or terminals.
local format = require("plugins.format").opts
assert(format.default_format_opts.lsp_format == "fallback")
for _, ft in ipairs({ "python", "rust", "lua", "oil" }) do
	vim.bo.filetype = ft
	vim.bo.modified = true
	assert((format.format_on_save(0) ~= nil) == (ft ~= "oil"))
	vim.bo.modified = false
	assert(not format.format_on_save(0))
end
vim.bo.filetype = "python"
vim.bo.buftype = "nofile"
assert(not format.format_on_save(0))
vim.bo.buftype = ""

local available = true
package.loaded.conform = { get_formatter_info = function() return { available = available } end }
assert(format.formatters_by_ft.go(0)[1] == "goimports")
for _, ft in ipairs({ "javascript", "typescript", "json" }) do
	assert(format.formatters_by_ft[ft](0)[1] == "prettier")
end
available = false
assert(vim.tbl_isempty(format.formatters_by_ft.go(0)))
assert(vim.tbl_isempty(format.formatters_by_ft.javascript(0)))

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
