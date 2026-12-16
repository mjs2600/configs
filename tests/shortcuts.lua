-- Check the actual lazy.nvim key specs without installing plugins.
local root = arg[1]
vim.opt.runtimepath:prepend(root)
vim.g.mapleader = " "
vim.g.maplocalleader = ","
vim.fn.mkdir(vim.fn.expand("~/Notes"), "p")
require("config.keybindings")

local mappings = {}
local function register(key, mode, source)
	if mode == "v" then mode = "x" end
	local id = mode .. ":" .. key
	assert(not mappings[id], ("Duplicate %s in %s and %s"):format(id, source, mappings[id] or ""))
	mappings[id] = source
end

for _, file in ipairs(vim.fn.glob(root .. "/lua/plugins/*.lua", false, true)) do
	local spec = dofile(file)
	for _, plugin in ipairs(type(spec[1]) == "string" and { spec } or spec) do
		for _, mapping in ipairs(plugin.keys or {}) do
			local modes = mapping.mode or "n"
			for _, mode in ipairs(type(modes) == "string" and { modes } or modes) do
				register(mapping[1], mode, file)
			end
		end
	end
end

-- Toggle keys are registered after startup rather than in the plugin's keys table.
for _, line in ipairs(vim.fn.readfile(root .. "/lua/plugins/snacks.lua")) do
	local key = line:match(':map%("([^"]+)"%)')
	if key then register(key, "n", "Snacks toggles") end
end

for _, mapping in ipairs(vim.api.nvim_get_keymap("n")) do
	local key = mapping.lhsraw
	if key:sub(1, 1) == " " then
		register("<leader>" .. key:sub(2), "n", "keybindings.lua")
	end
end

local function check_row(line)
	for sequence in line:gmatch("`Space ([^`]+)`") do
		local key = "<leader>" .. sequence:gsub(" ", ""):gsub("Space", "<space>")
		assert(mappings["n:" .. key], "Documented shortcut has no mapping: " .. key)
	end
	for sequence in line:gmatch("`, ([a-z] [a-z])`") do
		local key = "," .. sequence:gsub(" ", "")
		local target = vim.fn.maparg(key, "n"):gsub("^ ", "<leader>")
		assert(mappings["n:" .. target], "Missing alias or target for " .. key)
	end
end

for _, line in ipairs(vim.fn.readfile(root .. "/SHORTCUTS.md")) do
	if vim.startswith(line, "|") then check_row(line) end
end

local invoked
vim.keymap.set("n", "<leader>tf", function() invoked = true end)
vim.api.nvim_feedkeys(",tm", "mx", false)
assert(invoked, "The local test shortcut should run the current file")

local completion = require("plugins.completion")[1].opts.keymap
local provider
completion["<M-/>"][1]({ show = function(opts) provider = opts.providers[1] end })
assert(provider == "copilot")
