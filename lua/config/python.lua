local M = {}

local project_files = { "pyproject.toml", "uv.lock", "pytest.ini", "setup.cfg", "setup.py", ".git" }

function M.root(path)
	return vim.fs.root(path, project_files) or vim.fs.dirname(path)
end

function M.environment(root)
	local path = root and vim.fs.find(".venv", { path = root, upward = true, type = "directory" })[1]
	if path and vim.fn.executable(path .. "/bin/python") == 1 then return path end

	-- Allow named environments but ignore a different project's virtual environment.
	local active = vim.fs.normalize(vim.env.VIRTUAL_ENV or "")
	if active ~= "" and vim.fs.basename(active) ~= ".venv" and vim.fn.executable(active .. "/bin/python") == 1 then
		return active
	end
end

function M.pytest_runner(root)
	return { "uv", "run", "--directory", root, "--with", "pytest", "python" }
end

function M.setup()
	vim.lsp.config("ty", {
		cmd = function(dispatchers, config)
			return vim.lsp.rpc.start({ "ty", "server" }, dispatchers, {
				cwd = config.root_dir,
				-- An omitted variable would inherit the editor's environment.
				env = { VIRTUAL_ENV = M.environment(config.root_dir) or "" },
			})
		end,
	})
	vim.lsp.config("ruff", {
		on_attach = function(client)
			client.server_capabilities.hoverProvider = false -- Only the type checker should answer hover requests.
		end,
	})
	vim.lsp.enable({ "ty", "ruff" })
end

return M
