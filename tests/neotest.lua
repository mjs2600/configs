-- Exercise the Neotest consumer offline with two suites in one directory.
vim.opt.runtimepath:prepend(arg[1])
local root = vim.fn.getcwd() .. "/mixed"
vim.fn.mkdir(root, "p")
vim.fn.writefile({}, root .. "/Cargo.toml")
local file = root .. "/lib.rs"
vim.fn.writefile({ "fn test_add() {}" }, file)
vim.api.nvim_buf_set_name(0, file)

local python = "neotest-python:" .. root
local rust = "neotest-rust:" .. root
local client = { listeners = {} }
function client:get_adapters()
	return { python, rust, "neotest-rust:" .. vim.fn.getcwd(), rust .. "-other" }
end
function client:get_position(_, args)
	assert(args.adapter == rust or args.adapter == python)
	local tree = {}
	function tree:get_key(id)
		local test = { id = id, path = file, type = "test", range = { 0, 0, 0, 16 } }
		return { data = function() return test end }
	end
	return tree
end

local config, run, draft
package.loaded.nio = { api = vim.api, create = function(fn) return fn end, scheduler = function() end }
package.loaded["neotest-python"] = function()
	return { root = function(directory) return directory end }
end
local metadata = {}
package.loaded["neotest-rust"] = {
	name = "neotest-rust",
	root = function(directory)
		metadata[directory] = true
		return directory == root .. "/member" and root or directory
	end,
}
package.loaded.neotest = {
	setup = function(opts) config = opts end,
	run = { run = function(args) run = args end },
}
package.loaded.codecompanion = { chat = function(args) draft = args end }
package.loaded["config.rust"] = { environment = function() return { RUSTUP_TOOLCHAIN = "stable" } end }
require("plugins.tests").config()
for _, runner in ipairs(config.adapters) do
	assert(runner.root(vim.uv.cwd()) == root)
	assert(runner.root("/another/project") == "/another/project")
	if runner.name == "neotest-rust" then
		metadata = {}
		assert(runner.root(root .. "/member") == root)
		assert(metadata[root], "Load workspace metadata before asynchronous discovery")
	end
end
local actions = config.consumers.actions(client)
local suite = { data = function() return { path = root, type = "dir" } end }

vim.bo.filetype = "rust"
actions.suite()
assert(run.suite and run.adapter == rust)
assert(config.run.augment(suite, run).env.RUSTUP_TOOLCHAIN == "stable")
client.listeners.results(rust, { test_add = { status = "failed", short = "assertion failed" } })

-- A passing Python run in the same folder must leave the Rust failure intact.
vim.api.nvim_buf_set_name(0, root .. "/module.py")
vim.bo.filetype = "python"
actions.suite()
assert(run.suite and run.adapter == python)
assert(not config.run.augment(suite, run).env)
client.listeners.results(python, { test_add = { status = "passed" } })
actions.investigate()
assert(not draft)

vim.api.nvim_buf_set_name(0, file)
vim.bo.filetype = "rust"
actions.investigate()
assert(draft and not draft.auto_submit)
assert(draft.user_prompt:find("fn test_add") and draft.user_prompt:find("assertion failed"))
draft = nil
client.listeners.results(rust, { test_add = { status = "passed" } })
actions.investigate()
assert(not draft)
