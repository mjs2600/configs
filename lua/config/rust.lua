local M = {}

-- A long-lived editor may have inherited another project's RUSTUP_TOOLCHAIN.
function M.environment(directory)
	if not directory or vim.fn.executable("mise") == 0 then return {} end
	local result = vim.system({ "mise", "current", "rust" }, { cwd = directory, text = true }):wait()
	if result.code ~= 0 or vim.trim(result.stdout) == "" then return {} end
	return { RUSTUP_TOOLCHAIN = vim.trim(result.stdout) }
end

function M.setup()
	vim.lsp.config("rust_analyzer", {
		cmd = function(dispatchers, config)
			-- Resolve the server in the workspace, including toolchain-specific components.
			return vim.lsp.rpc.start({ "mise", "exec", "--", "rust-analyzer" }, dispatchers, {
				cwd = config.root_dir,
				env = { MISE_AUTO_INSTALL = "0" },
			})
		end,
		settings = {
			["rust-analyzer"] = { check = { command = "clippy" } },
		},
	})
	vim.lsp.enable("rust_analyzer")
end

return M
