local M = {}

local function version(result)
	if result.code == 0 and vim.trim(result.stdout) ~= "" then return vim.trim(result.stdout) end
end

-- Test runs need the answer immediately. Status lines can wait without blocking editing.
function M.current(tool, directory, callback)
	if not directory or vim.fn.isdirectory(directory) == 0 or vim.fn.executable("mise") == 0 then return end
	local command = { "mise", "current", tool }
	local options = { cwd = directory, text = true, timeout = 2000 }
	if callback then
		vim.system(command, options, vim.schedule_wrap(function(result) callback(version(result)) end))
	else
		return version(vim.system(command, options):wait())
	end
end

local function update_label(event)
	local buf = event.buf
	local tool = vim.bo[buf].filetype
	local directory = vim.fs.dirname(vim.api.nvim_buf_get_name(buf))
	if tool == "python" then
		local venv = require("config.python").environment(directory)
		if venv then
			vim.b[buf].toolchain_label = "Py:" .. vim.fs.basename(vim.fs.dirname(venv)) .. "/" .. vim.fs.basename(venv)
			return
		end
	end

	M.current(tool, directory, function(selected)
		if selected and vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == tool then
			vim.b[buf].toolchain_label = (tool == "python" and "Py:" or "Rust:") .. selected
			vim.cmd.redrawstatus()
		end
	end)
end

function M.setup()
	vim.api.nvim_create_autocmd("FileType", { pattern = { "python", "rust" }, callback = update_label })
end

return M
