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
end
