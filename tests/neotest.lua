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
		if id == root then return { data = function() return { type = "dir" } end } end
		local test = { id = id, path = file, type = "test", range = { 0, 0, 0, 16 } }
		return { data = function() return test end }
	end
	return tree
end

local config, run, draft, terminal
Snacks = { terminal = {} }
function Snacks.terminal.open(command, opts)
	terminal = { cmd = command, opts = opts, buf = vim.api.nvim_create_buf(false, true) }
	return terminal
end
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
require("config.rust").environment = function() return { RUSTUP_TOOLCHAIN = "stable" } end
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
actions.coverage()
assert(terminal.opts.cwd == root and not terminal.opts.interactive)
assert(table.concat(terminal.cmd, " ") == "mise exec -- cargo llvm-cov nextest --workspace")
client.listeners.results(rust, { test_add = { status = "failed", short = "assertion failed" } })

-- A passing Python run in the same folder must leave the Rust failure intact.
vim.api.nvim_buf_set_name(0, root .. "/module.py")
vim.bo.filetype = "python"
actions.suite()
assert(run.suite and run.adapter == python)
assert(not config.run.augment(suite, run).env)
actions.coverage()
assert(terminal.opts.cwd == root and not terminal.opts.interactive)
assert(table.concat(terminal.cmd, " ") == "uv run --with pytest-cov python -m pytest --cov --cov-report=term-missing")
client.listeners.results(python, { test_add = { status = "passed" } })
actions.investigate()
assert(not draft)
run = nil
actions.rerun()
assert(not run)

vim.api.nvim_buf_set_name(0, file)
vim.bo.filetype = "rust"
actions.investigate()
assert(draft and not draft.auto_submit)
assert(draft.user_prompt:find("fn test_add") and draft.user_prompt:find("assertion failed"))
draft = nil
client.listeners.results(rust, { test_add = { status = "passed" } })
actions.investigate()
assert(not draft)

-- Retry every failed leaf, including failures without a traceback. Each run
-- reports its own results before the next test starts.
local batch = {
	[root] = { status = "failed" },
	test_a = { status = "failed" },
	test_b = { status = "failed" },
	test_c = { status = "passed" },
}
local retries = {}
package.loaded.neotest.run.run = function(args)
	assert(args.adapter == rust)
	local id = args[1]
	table.insert(retries, id)
	client.listeners.results(rust, { [id] = { status = id == "test_a" and "failed" or "passed" } })
end
client.listeners.results(rust, batch)
client.listeners.results(rust, {}, true)
actions.rerun()
assert(vim.deep_equal(retries, { "test_a", "test_b" }))
retries = {}
actions.rerun()
assert(vim.deep_equal(retries, { "test_a" }))

-- Stop the running test and its pending retries without stopping Python.
local stopped = {}
function client:running_positions()
	return { { adapter = rust, position = "test_a" }, { adapter = python, position = "other" } }
end
function client:stop(position, args)
	assert(args.adapter == rust)
	table.insert(stopped, position)
end
client.listeners.results(rust, batch)
package.loaded.neotest.run.run = function() actions.stop() end
actions.rerun()
assert(vim.deep_equal(stopped, { "test_a" }))
client.listeners.results(rust, { interrupted = { status = "failed" } })
retries = {}
package.loaded.neotest.run.run = function(args) table.insert(retries, args[1]) end
actions.rerun()
assert(vim.deep_equal(retries, { "test_a", "test_b" }))

-- Exercise the Linux debugger fallback even on a Mac.
local path = vim.env.PATH
vim.env.PATH = root
assert(vim.uv.fs_symlink("/bin/sh", root .. "/gdb"))
require("config.rust").debug_test(file, "tests::test_add")
vim.env.PATH = path
assert(terminal.opts.cwd == root)
assert(vim.tbl_contains(terminal.cmd, "rust-gdb --args"))
assert(terminal.cmd[#terminal.cmd] == "tests::test_add")
