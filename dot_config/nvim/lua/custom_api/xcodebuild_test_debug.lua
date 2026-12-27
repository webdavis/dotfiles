-- Debugging a Swift test stops at its breakpoints. The plugin attaches by process ID once the test host runs, and a
-- short test is over before the debugger is ready, so the debugger waits for the host by name from the start.
local M = {}

local debugging_tests = false

local function stop()
  debugging_tests = false
  local dap = require("dap")
  local session = dap.session()
  if session and session.initialized then
    dap.terminate()
    return
  end
  -- A session still waiting for the host never answers a terminate request. Closing it stops only `xcrun`, and the
  -- `lldb-dap` it started keeps listening and blocks the next adapter's port.
  if session then
    dap.close()
  end
  vim.system({ "pkill", "-f", "lldb-dap --connection listen://127.0.0.1:" .. dap.adapters["lldb-dap"].port })
end

local function attach_when_host_starts()
  debugging_tests = true
  local settings = require("xcodebuild.project.config").settings
  require("dap").run({
    name = "iOS test host",
    type = "lldb-dap",
    request = "attach",
    cwd = settings.workingDirectory,
    stopOnEntry = false,
    -- No `program`: given the app, lldb waits on the simulator platform and never sees the host start.
    attachCommands = { ('process attach --waitfor --name "%s"'):format(settings.productName) },
  })

  local group = vim.api.nvim_create_augroup("xcodebuild_test_debug", { clear = true })
  vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = { "XcodebuildTestsFinished", "XcodebuildActionCancelled", "XcodebuildBuildFinished" },
    callback = function(event)
      if event.match == "XcodebuildBuildFinished" and event.data and event.data.success then
        return
      end
      vim.api.nvim_del_augroup_by_id(group)
      stop()
    end,
  })
end

-- `wrap(module_name, name, make)` replaces a plugin function with `make(original)`.
function M.setup(wrap)
  wrap("xcodebuild.integrations.dap", "attach_debugger_for_tests", function(attach_debugger_for_tests)
    return function()
      local settings = require("xcodebuild.project.config").settings
      if require("xcodebuild.core.constants").is_device(settings.platform) then
        return attach_debugger_for_tests()
      end
      attach_when_host_starts()
    end
  end)

  -- A parallel run starts the host on a clone of the simulator, which boots too slowly to debug.
  wrap("xcodebuild.core.xcode", "run_tests", function(run_tests)
    return function(test_opts)
      if debugging_tests then
        local args =
          vim.list_extend(vim.list_slice(test_opts.extraTestArgs or {}), { "-parallel-testing-enabled", "NO" })
        test_opts = vim.tbl_extend("force", test_opts, { extraTestArgs = args })
      end
      return run_tests(test_opts)
    end
  end)
end

return M
