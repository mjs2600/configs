local M = {}

local project_files = { "pyproject.toml", "uv.lock", "pytest.ini", "setup.cfg", "setup.py", ".git" }

function M.root(path)
	return vim.fs.root(path, project_files) or vim.fs.dirname(path)
end

function M.environment(root)
	local path = root and vim.fs.find(".venv", { path = root, upward = true, type = "directory" })[1]
	if path and vim.fn.executable(path .. "/bin/python") == 1 then
		return path
	end
	return vim.env.VIRTUAL_ENV
end

function M.setup()
	-- A long-lived editor may have been launched from another project's .venv.
	vim.lsp.config("ty", {
		cmd = function(dispatchers, config)
			return vim.lsp.rpc.start({ "ty", "server" }, dispatchers, {
				cwd = config.root_dir,
				env = { VIRTUAL_ENV = M.environment(config.root_dir) },
			})
		end,
	})
	vim.lsp.config("ruff", {
		on_attach = function(client)
			client.server_capabilities.hoverProvider = false -- ty owns Python hover.
		end,
	})
	vim.lsp.enable({ "ty", "ruff" })

	vim.api.nvim_create_autocmd({ "FileType", "BufEnter" }, {
		callback = function(event)
			if vim.bo[event.buf].filetype ~= "python" then return end
			local directory = vim.fs.dirname(vim.api.nvim_buf_get_name(event.buf))
			local venv = M.environment(directory)
			local label = "mise"
			if venv then
				label = vim.fs.basename(vim.fs.dirname(venv)) .. "/" .. vim.fs.basename(venv)
			end
			vim.b[event.buf].python_environment = label
		end,
	})
end

return M
