-- Python through debugpy, running the project's virtual environment when it has one.
local function debugpy(dap)
  dap.adapters.python = { type = "executable", command = "debugpy-adapter" }
  dap.configurations.python = {
    {
      name = "Launch file",
      type = "python",
      request = "launch",
      program = "${file}",
      pythonPath = function()
        local venv = vim.env.VIRTUAL_ENV or vim.fs.joinpath(vim.fn.getcwd(), ".venv")
        local python = vim.fs.joinpath(venv, "bin", "python")
        return vim.fn.executable(python) == 1 and python or vim.fn.exepath("python3")
      end,
    },
  }
end

-- JavaScript and TypeScript through js-debug, run by Node, which strips TypeScript's types itself.
local function js_debug(dap)
  dap.adapters["pwa-node"] = {
    type = "server",
    host = "localhost",
    port = "${port}",
    executable = { command = "js-debug-adapter", args = { "${port}" } },
  }
  local launch = {
    { name = "Launch file", type = "pwa-node", request = "launch", program = "${file}", cwd = "${workspaceFolder}" },
  }
  dap.configurations.javascript = launch
  dap.configurations.typescript = launch
end

return function()
  local dap, dapui = require("dap"), require("dapui")
  dapui.setup()
  dap.listeners.after.event_initialized["dapui_config"] = function()
    dapui.open()
  end
  dap.listeners.before.event_terminated["dapui_config"] = function()
    dapui.close()
  end
  dap.listeners.before.event_exited["dapui_config"] = function()
    dapui.close()
  end
  require("nvim-dap-virtual-text").setup({})
  -- preLaunchTask and postDebugTask run as overseer tasks.
  require("overseer").enable_dap()

  debugpy(dap)
  js_debug(dap)
end
