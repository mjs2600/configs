-- Use a temporary home and exercise the editor hooks without plugins or servers.
vim.opt.runtimepath:prepend(arg[1])
vim.env.PATH = ""
require("config.markdown").setup()
local function obsidian()
	return dofile(arg[1] .. "/lua/plugins/notes.lua")[1]
end

local home = vim.fn.getcwd()
local vault = home .. "/Notes"
assert(not obsidian().cond)
vim.fn.mkdir(vault .. "/Inbox", "p")
vim.fn.mkdir(home .. "/Code/project/.git", "p")
vim.fn.mkdir(home .. "/Notes-archive", "p")

local spec = obsidian()
assert(spec.cond and spec.opts.workspaces[1].path == vault)
assert(not spec.opts.frontmatter.enabled)

-- Exercise the file patterns that trigger the plugin.
local triggered
local event = spec.event[1]
vim.api.nvim_create_autocmd(event.event, {
	pattern = event.pattern,
	callback = function() triggered = true end,
})

local function check(path, note, expected_root)
	triggered = false
	vim.cmd.edit(vim.fn.fnameescape(home .. "/" .. path))
	vim.bo.filetype = "markdown"
	assert(triggered == note, path)
	assert(vim.wo.linebreak and vim.wo.breakindent, path)
	assert(vim.wo.conceallevel == (note and 2 or 0), path)

	local enabled = false
	vim.lsp.config.marksman.root_dir(0, function(root)
		enabled = true
		assert(root == expected_root, path)
	end)
	assert(enabled ~= note, path)
end

vim.fn.writefile({ "# Home" }, vault .. "/Index.md")
check("Code/project/README.md", false, home .. "/Code/project")
check("Notes/Index.md", true)
check("Notes/Inbox/New note.md", true)
check("Notes/Inbox/Draft.markdown", true)
check("Notes-archive/Index.md", false)
