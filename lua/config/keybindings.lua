-- Editor options
vim.o.tabstop = 4      -- A TAB character looks like 4 spaces
vim.o.softtabstop = 4  -- Number of spaces inserted instead of a TAB character
vim.o.shiftwidth = 4   -- Number of spaces inserted when indenting
vim.o.expandtab = true -- Pressing TAB inserts spaces
vim.o.undofile = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.scrolloff = 8
vim.o.splitright = true
vim.o.splitbelow = true
vim.o.cursorline = true

-- Global keymaps. Plugin-specific keymaps live with their plugin specs
-- under lua/plugins/ so lazy.nvim can lazy-load on keypress.
vim.keymap.set("n", "-", "<CMD>Oil<CR>", { desc = "Open parent directory" })
vim.keymap.set("n", "<leader>.", "<CMD>edit $MYVIMRC<CR>", { desc = "Open Neovim config" })
vim.keymap.set("n", "<leader>fk", "<CMD>edit ~/configs/SHORTCUTS.md<CR>", { desc = "Shortcut reference" })

-- Spacemacs uses the local leader for language commands. Keep the original
-- Space shortcuts as the single implementation of each action.
local function local_alias(keys, target, description)
	vim.keymap.set("n", "<localleader>" .. keys, "<leader>" .. target, { remap = true, desc = description })
end

local_alias("tt", "tt", "Run nearest test")
local_alias("tm", "tf", "Run tests in this file")
local_alias("ta", "ta", "Run suite")
local_alias("tr", "tr", "Retry failed tests")
local_alias("tl", "tl", "Repeat last test run")
local_alias("ss", "ss", "Find headings or symbols")
if vim.fn.isdirectory(require("config.markdown").vault) == 1 then
	local_alias("so", "so", "Search notes")
end
local_alias("uw", "uw", "Toggle wrapping")
local_alias("us", "us", "Toggle spell checking")
