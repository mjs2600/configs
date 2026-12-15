local M = {}

-- A long-lived editor may have inherited another project's toolchain.
function M.environment(directory)
	local version = require("config.toolchain").current("rust", directory)
	return { RUSTUP_TOOLCHAIN = version }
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
