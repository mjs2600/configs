local M = {}

-- A long-lived editor may have inherited another project's toolchain.
function M.environment(directory)
	local version = require("config.toolchain").current("rust", directory)
	return { RUSTUP_TOOLCHAIN = version }
end

function M.debug_test(file, id)
	local debugger
	if vim.fn.executable("lldb") == 1 then
		debugger = "rust-lldb --"
	elseif vim.fn.executable("gdb") == 1 then
		debugger = "rust-gdb --args"
	else
		return vim.notify("Install LLDB or GDB to debug Rust tests.", vim.log.levels.WARN)
	end
	-- Limit discovery to the current crate, even when the workspace has duplicate test names.
	local root = vim.fs.root(file, "Cargo.toml")
	Snacks.terminal.open({
		"mise", "exec", "--", "cargo", "nextest", "run", "--debugger", debugger, "--", "--exact", id,
	}, { cwd = root, auto_close = false })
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
