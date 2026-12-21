-- Asks for the program to debug, starting from `folder` under the working directory.
local function program_in(folder)
  return function()
    return vim.fn.input("Program: ", vim.fs.joinpath(vim.fn.getcwd(), folder), "file")
  end
end

-- C, C++ and Zig through codelldb. Mason's folder is first on PATH, so the adapter runs by name.
local function codelldb(dap)
  dap.adapters.codelldb = {
    type = "server",
    port = "${port}",
    executable = { command = "codelldb", args = { "--port", "${port}" } },
  }
  local function launch(folder)
    return {
      {
        name = "Launch",
        type = "codelldb",
        request = "launch",
        program = program_in(folder),
        cwd = "${workspaceFolder}",
      },
    }
  end
  dap.configurations.c = launch("")
  dap.configurations.cpp = launch("")
  dap.configurations.zig = launch("zig-out/bin/")
end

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

-- Bash through bash-debug-adapter and the bashdb it ships. bashdb needs bash 5, which macOS's /bin/bash is not.
local function bashdb(dap)
  dap.adapters.bashdb = { type = "executable", command = "bash-debug-adapter", name = "bashdb" }
  local bashdb_dir = vim.fn.stdpath("data") .. "/mason/packages/bash-debug-adapter/extension/bashdb_dir"
  local launch = {
    {
      name = "Launch file",
      type = "bashdb",
      request = "launch",
      program = "${file}",
      cwd = "${workspaceFolder}",
      args = {},
      env = {},
      pathBashdb = bashdb_dir .. "/bashdb",
      pathBashdbLib = bashdb_dir,
      pathBash = "bash",
      pathCat = "cat",
      pathMkfifo = "mkfifo",
      pathPkill = "pkill",
      terminalKind = "integrated",
    },
  }
  dap.configurations.sh = launch
  dap.configurations.bash = launch
end

-- Lua inside a Neovim that runs one-small-step-for-vimkind's server, started with its key there.
local function osv(dap)
  dap.adapters.nlua = function(callback, config)
    callback({ type = "server", host = config.host or "127.0.0.1", port = config.port or 8086 })
  end
  dap.configurations.lua = {
    { name = "Attach to a running Neovim", type = "nlua", request = "attach" },
  }
end

-- Elixir through elixir-ls's debugger, which runs a mix task in the project.
local function elixir_ls(dap)
  dap.adapters.mix_task = { type = "executable", command = "elixir-ls-debugger" }
  local function task(name, args)
    return {
      name = "mix " .. name,
      type = "mix_task",
      request = "launch",
      task = name,
      taskArgs = args,
      projectDir = "${workspaceFolder}",
    }
  end
  dap.configurations.elixir = {
    task("run", {}),
    vim.tbl_extend("force", task("test", { "--trace" }), {
      requireFiles = { "test/**/test_helper.exs", "test/**/*_test.exs" },
    }),
  }
end

-- Perl through perl-debug-adapter, which drives Perl's own debugger.
local function perl_debug(dap)
  dap.adapters.perl = { type = "executable", command = "perl-debug-adapter" }
  dap.configurations.perl = {
    { name = "Launch file", type = "perl", request = "launch", program = "${file}", cwd = "${workspaceFolder}" },
  }
end

-- Java through nvim-jdtls, which asks jdtls to start java-debug and offers each main class to launch.
local function java_debug()
  require("jdtls.dap").setup_dap()
end

-- Go through delve, launching the open file's package or its tests.
local function delve(dap)
  dap.adapters.delve = {
    type = "server",
    port = "${port}",
    executable = { command = "dlv", args = { "dap", "--listen", "127.0.0.1:${port}" } },
  }
  dap.configurations.go = {
    { name = "Launch package", type = "delve", request = "launch", program = "${fileDirname}" },
    { name = "Test package", type = "delve", request = "launch", mode = "test", program = "${fileDirname}" },
  }
end

-- Ruby through rdbg, the debug gem's debugger, running the open file.
local function rdbg(dap)
  dap.adapters.ruby = function(callback, config)
    callback({
      type = "server",
      host = "127.0.0.1",
      port = "${port}",
      executable = {
        command = "rdbg",
        args = { "--nonstop", "--open", "--port", "${port}", "--command", "--", "ruby", config.program },
      },
    })
  end
  dap.configurations.ruby = {
    { name = "Run file", type = "ruby", request = "attach", localfs = true, program = "${file}" },
  }
end

-- Erlang through els_dap, which runs `rebar3 shell` as a named node and attaches to it.
local function els_dap(dap)
  dap.adapters.erlang = { type = "executable", command = "els_dap" }
  local node = "dap-project-node@localhost"
  dap.configurations.erlang = {
    {
      name = "rebar3 shell",
      type = "erlang",
      request = "launch",
      cwd = "${workspaceFolder}",
      projectnode = node,
      cookie = "dap",
      timeout = 300,
      runinterminal = { "rebar3", "shell", "--sname", node, "--setcookie", "dap" },
    },
  }
end

-- Haskell through haskell-debug-adapter, which runs the open file in ghci-dap under stack.
local function haskell_debug_adapter(dap)
  dap.adapters.haskell = { type = "executable", command = "haskell-debug-adapter" }
  dap.configurations.haskell = {
    {
      name = "Debug file",
      type = "haskell",
      request = "launch",
      workspace = "${workspaceFolder}",
      startup = "${file}",
      stopOnEntry = true,
      logFile = vim.fn.stdpath("log") .. "/haskell-dap.log",
      logLevel = "WARNING",
      ghciEnv = vim.empty_dict(),
      ghciPrompt = "λ: ",
      ghciInitialPrompt = "λ: ",
      ghciCmd = "stack ghci --test --no-load --no-build --main-is TARGET --ghci-options -fprint-evld-with-show",
    },
  }
end

-- Kotlin through kotlin-debug-adapter, launching a main class of the Gradle or Maven project.
local function kotlin_debug_adapter(dap)
  dap.adapters.kotlin = { type = "executable", command = "kotlin-debug-adapter" }
  dap.configurations.kotlin = {
    {
      name = "Launch main class",
      type = "kotlin",
      request = "launch",
      projectRoot = "${workspaceFolder}",
      mainClass = function()
        return vim.fn.input("Main class: ", vim.fn.expand("%:t:r") .. "Kt")
      end,
    },
  }
end

-- C# and F# through netcoredbg, launching a built .dll.
local function netcoredbg(dap)
  dap.adapters.coreclr = { type = "executable", command = "netcoredbg", args = { "--interpreter=vscode" } }
  local launch = {
    {
      name = "Launch",
      type = "coreclr",
      request = "launch",
      program = program_in("bin/Debug/"),
      cwd = "${workspaceFolder}",
    },
  }
  dap.configurations.cs = launch
  dap.configurations.fsharp = launch
end

-- PHP through php-debug-adapter, listening for Xdebug on its default port.
local function php_debug_adapter(dap)
  dap.adapters.php = { type = "executable", command = "php-debug-adapter" }
  dap.configurations.php = {
    { name = "Listen for Xdebug", type = "php", request = "launch", port = 9003 },
  }
end

-- Dart through the debug adapter that the Dart SDK ships, so Mason's copy is not needed.
local function dart_debug_adapter(dap)
  dap.adapters.dart = { type = "executable", command = "dart", args = { "debug_adapter" } }
  dap.configurations.dart = {
    { name = "Launch file", type = "dart", request = "launch", program = "${file}", cwd = "${workspaceFolder}" },
  }
end

-- OCaml through ocamlearlybird, launching a bytecode build.
local function ocamlearlybird(dap)
  dap.adapters.ocamlearlybird = { type = "executable", command = "ocamlearlybird", args = { "debug" } }
  dap.configurations.ocaml = {
    { name = "Launch bytecode", type = "ocamlearlybird", request = "launch", program = program_in("_build/default/") },
  }
end

-- Starlark through `bzl debug adapter`, attaching to a `bazel build --experimental_skylark_debug` started by hand.
local function bzl(dap)
  dap.adapters.starlark = {
    type = "server",
    host = "127.0.0.1",
    port = 4711,
    executable = { command = "bzl", args = { "debug", "adapter" } },
  }
  local attach = { { name = "Attach to Bazel", type = "starlark", request = "attach" } }
  dap.configurations.bzl = attach
  dap.configurations.starlark = attach
end

return function()
  local dap, dapui = require("dap"), require("dapui")
  dapui.setup()
  dap.listeners.after.event_initialized["dapui_config"] = function()
    dapui.open()
  end
  -- Closes when the last session ends, also for adapters such as bashdb's that send no terminated event.
  dap.listeners.on_session["dapui_config"] = function(_, new)
    if not new then
      dapui.close()
    end
  end
  require("nvim-dap-virtual-text").setup({})
  -- preLaunchTask and postDebugTask run as overseer tasks.
  require("overseer").enable_dap()

  codelldb(dap)
  debugpy(dap)
  js_debug(dap)
  bashdb(dap)
  osv(dap)
  elixir_ls(dap)
  perl_debug(dap)
  java_debug()
  delve(dap)
  rdbg(dap)
  els_dap(dap)
  haskell_debug_adapter(dap)
  kotlin_debug_adapter(dap)
  netcoredbg(dap)
  php_debug_adapter(dap)
  dart_debug_adapter(dap)
  ocamlearlybird(dap)
  bzl(dap)
end
