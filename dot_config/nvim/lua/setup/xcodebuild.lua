-- Says whether Xcode keeps the project's file list itself. Such a project names folders, not source
-- files, so the project manager finds no file in it and raises on every lookup.
local keeps_own_file_list = {}
local function xcode_keeps_file_list(xcodeproj)
  if keeps_own_file_list[xcodeproj] == nil then
    local readable, lines = pcall(vim.fn.readfile, xcodeproj .. "/project.pbxproj")
    keeps_own_file_list[xcodeproj] = readable
      and vim.iter(lines):any(function(line)
        return line:find("PBXFileSystemSynchronizedRootGroup", 1, true) ~= nil
      end)
  end
  return keeps_own_file_list[xcodeproj]
end

-- Says whether the function named above the cursor is a Swift Testing test, marked `@Test`.
local function is_swift_testing_test(name)
  local lines = vim.api.nvim_buf_get_lines(0, 0, vim.api.nvim_win_get_cursor(0)[1], false)
  for index = #lines, 1, -1 do
    if lines[index]:find("func " .. name .. "(", 1, true) then
      return (lines[index] .. (lines[index - 1] or "")):find("@Test", 1, true) ~= nil
    end
  end
  return false
end

local opts = {
  -- Saves the report so logs, marks and diagnostics survive a restart. `config` reads it back.
  restore_on_start = true,
  code_coverage = { enabled = true },
  code_coverage_report = {
    open_expanded = true,
  },
  project_config = {
    -- For a workspace that holds a package and an app side by side.
    search_in_parent_dirs = true,
    reload_on_cwd_change = true,
  },
  project_manager = {
    -- Adds a new file to its nearest xcodeproj, for workspaces with more than one project.
    find_xcodeproj = true,
    should_update_project = function()
      local xcodeproj = require("xcodebuild.project.config").settings.xcodeproj
      return not (xcodeproj and xcode_keeps_file_list(xcodeproj))
    end,
  },
  test_explorer = {
    -- Shows skipped tests, so they read as skipped rather than missing.
    show_disabled_tests = true,
  },
  integrations = {
    -- Debugging on a recent iOS device runs the plugin's `remote_debugger` helper as root.
    -- For this to work, a sudoers rule must let that helper run without a password.
    pymobiledevice = { enabled = true },
    -- Scheme guessing keeps buildServer.json on the edited target. The plugin's own trigger stays
    -- off, because it raises errors in a Swift package. `config` registers a guarded one instead.
    xcode_build_server = { enabled = true, guess_scheme = false },
    -- Off, because the plugin debugs with the toolchain's `lldb-dap`. The path stays so codelldb
    -- works again by setting `enabled = true`.
    codelldb = {
      enabled = false,
      codelldb_path = vim.fn.stdpath("data") .. "/mason/packages/codelldb/extension/adapter/codelldb",
    },
    -- Turning these off makes snacks the picker, matching the rest of this config.
    telescope_nvim = { enabled = false },
    fzf_lua = { enabled = false },
  },
}

return function()
  if vim.fn.has("mac") == 0 then
    return
  end
  -- `stdbuf` must stay off PATH, because the plugin then launches apps through
  -- `stdbuf -o0 open`, which crashes on Apple silicon.
  require("xcodebuild").setup(opts)
  -- The plugin reads the report on `VimEnter`, so read it here only when this loads later.
  if vim.v.vim_did_enter == 1 then
    require("xcodebuild.project.appdata").load_last_report()
  end
  -- In a project that keeps its own file list, the project-management commands change files on
  -- disk only. Left to them, they write file references that Xcode then builds twice or misses.
  local function project_keeps_file_list()
    local xcodeproj = require("xcodebuild.project.config").settings.xcodeproj
    return xcodeproj and xcode_keeps_file_list(xcodeproj)
  end
  -- Replaces a plugin function with `make(original)`, and warns when an update removed it.
  local function wrap(module_name, name, make)
    local found, module = pcall(require, module_name)
    if not found or type(module[name]) ~= "function" then
      vim.notify(
        module_name .. "." .. name .. " is gone, so its fix in setup/xcodebuild.lua is off",
        vim.log.levels.WARN
      )
      return
    end
    module[name] = make(module[name])
  end
  wrap("xcodebuild.project.manager", "add_file", function(add_file)
    return function(filepath, callback, add_opts)
      if project_keeps_file_list() then
        return callback and callback()
      end
      add_file(filepath, callback, add_opts)
    end
  end)
  wrap("xcodebuild.util", "shell", function(shell)
    return function(cmd, ...)
      local writes_project = type(cmd) == "string" and cmd:find("^xcp ") and not cmd:find("^xcp list%-targets")
      if writes_project and project_keeps_file_list() then
        -- The manager reads this file for the command's errors, so an old error must not linger.
        io.open("/tmp/xcodebuild_project_manager", "w"):close()
        return {}
      end
      return shell(cmd, ...)
    end
  end)
  -- The saved report holds only the last action, so a build would drop the last test results that
  -- a restart brings back. A plain build's report keeps those already on disk. A test action's
  -- report never does, so a failed test run shows no old results.
  local plain_build = false
  wrap("xcodebuild.project.builder", "build_project", function(build_project)
    return function(build_opts, ...)
      plain_build = not (build_opts and build_opts.buildForTesting)
      return build_project(build_opts, ...)
    end
  end)
  wrap("xcodebuild.project.appdata", "write_report", function(write_report)
    return function(report)
      local keep_tests = plain_build
      plain_build = false
      local saved = keep_tests and (report.testsCount or 0) == 0 and require("xcodebuild.project.appdata").read_report()
      if not saved or (saved.testsCount or 0) == 0 then
        return write_report(report)
      end
      local kept = vim.tbl_extend("force", report, {
        tests = saved.tests,
        testsCount = saved.testsCount,
        failedTestsCount = saved.failedTestsCount,
        testErrors = saved.testErrors,
        usesSwiftTesting = saved.usesSwiftTesting,
      })
      write_report(kept)
    end
  end)

  -- Registers the debugger commands, which the ordinary setup path skips.
  require("xcodebuild.integrations.dap").setup()
  -- Waits ten seconds for the debugger to start listening. On a busy machine it needs longer
  -- than nvim-dap's default wait, and attaching then fails with a refused connection.
  require("dap").adapters["lldb-dap"].options = { max_retries = 40 }

  -- Reload breakpoints when the project changes, since the plugin reloads only settings and the
  -- report. Gated on the breakpoints file changing, because the loader adds without clearing.
  local restored_breakpoints_file = require("xcodebuild.project.appdata").breakpoints_filepath
  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("xcodebuild_breakpoints_on_cwd_change", { clear = true }),
    pattern = "XcodebuildCwdChanged",
    callback = function()
      local path = require("xcodebuild.project.appdata").breakpoints_filepath
      if path == restored_breakpoints_file then
        return
      end
      restored_breakpoints_file = path
      -- Only buffers without live breakpoints, because the loader adds beside existing ones.
      local existing = require("dap.breakpoints").get()
      for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        if not existing[buf] then
          require("xcodebuild.integrations.dap").load_breakpoints(buf)
        end
      end
    end,
  })

  -- Guess the scheme only for a complete Xcode project. `settings.xcodeproj` is nil for a Swift
  -- package, and `validate_project` catches a setup cancelled after picking the project.
  vim.api.nvim_create_autocmd("BufEnter", {
    group = vim.api.nvim_create_augroup("xcodebuild_guess_scheme_when_xcodeproj", { clear = true }),
    pattern = "*.swift",
    callback = function()
      local xcodeproj = require("xcodebuild.project.config").settings.xcodeproj
      if not xcodeproj or xcode_keeps_file_list(xcodeproj) then
        return
      end
      if require("xcodebuild.helpers").validate_project({ requiresXcodeproj = true, silent = true }) then
        require("xcodebuild.integrations.xcode-build-server").guess_scheme()
      end
    end,
  })

  -- Running the test under the cursor ran nothing for a Swift Testing test, because xcodebuild
  -- matches such a test only when its name ends in parentheses and the plugin leaves them off.
  local test_provider = require("xcodebuild.tests.provider")
  local find_tests = test_provider.find_tests
  test_provider.find_tests = function(find_opts)
    local class, tests = find_tests(find_opts)
    if find_opts.currentTest then
      for _, test in ipairs(tests) do
        if is_swift_testing_test(test.name) then
          test.name = test.name .. "()"
        end
      end
    end
    return class, tests
  end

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

  -- pns armed itself at startup, before xcodebuild was loaded, so it arms again now.
  if require("custom_api.paired_plugin").is_present("pns") then
    require("pns.integrations.xcodebuild").arm()
  end
end
