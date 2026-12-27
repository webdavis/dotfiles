-- The packtools plugin list. pantry.nvim is added before it, in setup/pantry.lua.
-- An entry without `when` loads right after the first screen. Plugins load in list order.

local paired = require("custom_api.paired_plugin")

-- Requires the plugin's `setup.<name>` module only when packtools runs its setup.
local function setup_from(name)
  return function(...)
    return require("setup." .. name)(...)
  end
end

-- Late in an Xcode or Swift package folder, so `:XcodebuildSetup` works before a Swift file opens.
local function in_xcode_folder()
  for name in vim.fs.dir(vim.uv.cwd() or ".") do
    if name == "Package.swift" or name:match("%.xcodeproj$") or name:match("%.xcworkspace$") then
      return true
    end
  end
  return false
end

local vault = vim.fn.expand("~/workspaces/Ivy")

-- Functions the keys below call.

local overseer_title = { title = "Overseer" }

local function toggle_runner(window)
  local overseer = require("overseer")
  if vim.bo.buftype == "terminal" then
    vim.cmd("close")
    return
  end

  local task_list = require("overseer.task_list")
  local tasks = overseer.list_tasks({
    status = {
      overseer.STATUS.RUNNING,
      overseer.STATUS.SUCCESS,
      overseer.STATUS.FAILURE,
      overseer.STATUS.CANCELED,
    },
    sort = task_list.sort_finished_recently,
  })

  if vim.tbl_isempty(tasks) then
    vim.notify("No tasks found", vim.log.levels.WARN, overseer_title)
  else
    local most_recent = tasks[1]
    overseer.run_action(most_recent, "open " .. window)
  end
end

-- A split that always shows the newest task's output, following every task started later.
local function output_view()
  local overseer = require("overseer")
  vim.cmd("botright split")
  overseer.create_task_output_view(vim.api.nvim_get_current_win(), {
    list_task_opts = {
      filter = function(task)
        return task.time_start ~= nil
      end,
    },
    -- Always the newest task, so the view never stays on the task last hovered in the sidebar.
    select = function(_, tasks)
      -- By start sequence, because `time_start` has one-second resolution and ties.
      -- `time_start` breaks ties for tasks started without a sequence.
      table.sort(tasks, function(a, b)
        local sa = a.metadata and a.metadata.start_sequence or 0
        local sb = b.metadata and b.metadata.start_sequence or 0
        if sa ~= sb then
          return sa > sb
        end
        return (a.time_start or 0) > (b.time_start or 0)
      end)
      return tasks[1]
    end,
  })
end

-- Catches what a provider's cache_key misses, such as a recipe added to a justfile further up the tree.
local function refresh_templates()
  local overseer = require("overseer")
  local dir = vim.uv.cwd()
  overseer.clear_task_cache({ dir = dir })
  overseer.preload_task_cache({ dir = dir }, function()
    vim.notify("Task templates refreshed", vim.log.levels.INFO, overseer_title)
  end)
end

local function view(window)
  return function()
    toggle_runner(window)
  end
end

---Shows `yf`'s matches for the words under the cursor in a float. `yf` is a bash function, so it
---runs in a login shell. The words pass as arguments, so quotes and `$` stay plain text.
local function yaml_find()
  local guess = vim.fn.expand("<cWORD>"):gsub("^[^%w]+", ""):gsub("[^%w]+$", "")
  vim.ui.input({ prompt = "yf: ", default = guess }, function(input)
    local words = vim.split(input or "", "%s+", { trimempty = true })
    if #words == 0 then
      return
    end
    local cmd = { "bash", "-lc", 'yf "$@" || echo "yf: no YAML values match: $*"', "yf", unpack(words) }
    Snacks.terminal.open(cmd, { interactive = false, win = { position = "float" } })
  end)
end

-- Saves only the current buffer's breakpoints, because the plugin's `save_breakpoints()` erases
-- the saved entry of every listed buffer that is not loaded yet.
local function save_current_buffer_breakpoints()
  local path = require("xcodebuild.project.appdata").breakpoints_filepath
  local saved = {}
  if vim.fn.filereadable(path) == 1 then
    local decoded_ok, decoded = pcall(vim.fn.json_decode, table.concat(vim.fn.readfile(path), ""))
    if decoded_ok and type(decoded) == "table" then
      saved = decoded
    end
  end

  local bufnr = vim.api.nvim_get_current_buf()
  saved[vim.api.nvim_buf_get_name(bufnr)] = require("dap.breakpoints").get()[bufnr]

  -- Outside a configured project the open fails and nothing is written.
  local fp = io.open(path, "w")
  if fp then
    fp:write(vim.fn.json_encode(saved))
    fp:close()
  end
end

-- A Swift buffer while xcodebuild runs, whose session and breakpoints xcodebuild keeps.
local function in_swift_project()
  return vim.bo.filetype == "swift" and package.loaded["xcodebuild"] ~= nil
end

local function save_swift_breakpoints()
  if in_swift_project() then
    save_current_buffer_breakpoints()
  end
end

local function act(fn)
  return function()
    fn(require("harpoon"))
  end
end

local add = act(function(h)
  h:list():add()
end)
local menu = act(function(h)
  h.ui:toggle_quick_menu(h:list())
end)
local prev = act(function(h)
  h:list():prev()
end)
local next_file = act(function(h)
  h:list():next()
end)

return {
  -- Startup, in today's order.
  {
    src = "https://github.com/nvim-treesitter/nvim-treesitter-textobjects",
    version = "main",
    when = "startup",
    setup = setup_from("nvim-treesitter-textobjects"),
  },
  {
    src = "https://github.com/nvim-treesitter/nvim-treesitter",
    version = "main",
    when = "startup",
    build = function()
      vim.cmd("TSUpdate")
    end,
    setup = setup_from("nvim-treesitter"),
  },
  {
    src = "https://github.com/folke/snacks.nvim",
    when = "startup",
    setup = setup_from("snacks"),
    keys = {
      {
        "<leader>fs",
        function()
          Snacks.picker.smart()
        end,
        desc = "Snacks: smart find files",
      },
      {
        "<leader>s:",
        function()
          Snacks.picker.command_history()
        end,
        desc = "Snacks: command history",
      },
      {
        "<C-g><C-f>",
        function()
          Snacks.picker.git_files()
        end,
        desc = "Snacks (Git): find files",
      },
      {
        "<leader>g,",
        function()
          Snacks.picker.git_files()
        end,
        desc = "Snacks (Git): find files (alt)",
      },
      {
        "<C-g>.",
        function()
          Snacks.picker.git_grep()
        end,
        desc = "Snacks (Git): grep git files",
      },
      {
        "<leader>g.",
        function()
          Snacks.picker.git_grep()
        end,
        desc = "Snacks (Git): grep git files (alt)",
      },
      {
        "<leader>ee",
        function()
          Snacks.explorer()
        end,
        desc = "File Explorer (Snacks)",
      },
      {
        "<leader>fb",
        function()
          Snacks.picker.buffers()
        end,
        desc = "Snacks: open buffers",
      },
      {
        "<leader>fB",
        function()
          Snacks.picker.buffers({ hidden = true, nofile = true })
        end,
        desc = "Snacks: buffers (all)",
      },
      {
        "<leader>fc",
        function()
          Snacks.picker.files({ cwd = vim.fn.stdpath("config") })
        end,
        desc = "Snacks: find config file",
      },
      {
        "<leader>ff",
        function()
          Snacks.picker.files()
        end,
        desc = "Snacks: find files",
      },
      {
        "<leader>fp",
        function()
          Snacks.picker.projects()
        end,
        desc = "Snacks: projects",
      },
      {
        "<leader>fr",
        function()
          Snacks.picker.recent()
        end,
        desc = "Snacks: recent files",
      },
      {
        "<leader>fR",
        function()
          Snacks.picker.recent({ filter = { cwd = true } })
        end,
        desc = "Snacks: recent files (cwd)",
      },
      {
        "<leader>/g",
        function()
          Snacks.picker.git_grep()
        end,
        desc = "Snacks (Git): grep git files",
      },
      {
        "<leader>/p",
        function()
          Snacks.picker.grep()
        end,
        desc = "Grep: entire project",
      },
      {
        "<leader>/e",
        function()
          Snacks.picker.grep()
        end,
        desc = "Grep: entire project (alt)",
      },
      {
        "<leader>//",
        function()
          Snacks.picker.lines()
        end,
        desc = "Grep: current buffer",
      },
      {
        "<leader>/B",
        function()
          Snacks.picker.lines()
        end,
        desc = "Grep: current buffer (alt)",
      },
      {
        "<leader>/w",
        function()
          Snacks.picker.grep_word()
        end,
        desc = "Grep: <cword> / visual selection",
        mode = { "n", "x" },
      },
      {
        "<leader>/b",
        function()
          Snacks.picker.grep_buffers()
        end,
        desc = "Grep: available buffers",
      },
      {
        "<leader>go",
        function()
          Snacks.gitbrowse()
        end,
        desc = "Snacks (Git): browse (opens file on GitHub)",
        mode = { "n", "v" },
      },
      {
        "<leader>gb",
        function()
          Snacks.picker.git_branches()
        end,
        desc = "Snacks (Git): branches",
      },
      {
        "<leader>gd",
        function()
          Snacks.picker.git_diff()
        end,
        desc = "Snacks (Git): diff hunks",
      },
      {
        "<leader>gf",
        function()
          Snacks.picker.git_log_file()
        end,
        desc = "Snacks (Git): log - current file",
      },
      {
        "<leader>gl",
        function()
          Snacks.picker.git_log()
        end,
        desc = "Snacks (Git): log",
      },
      {
        "<leader>gL",
        function()
          Snacks.picker.git_log_line()
        end,
        desc = "Snacks (Git): log - current line in file",
      },
      {
        "<leader>gs",
        function()
          Snacks.picker.git_status()
        end,
        desc = "Snacks (Git): status",
      },
      {
        "<leader>gS",
        function()
          Snacks.picker.git_stash()
        end,
        desc = "Snacks (Git): stash",
      },
      {
        "<leader>ghfi",
        function()
          Snacks.picker.gh_issue()
        end,
        desc = "GitHub Issues (open)",
      },
      {
        "<leader>ghfI",
        function()
          Snacks.picker.gh_issue({ state = "all" })
        end,
        desc = "GitHub Issues (all)",
      },
      {
        "<leader>ghfp",
        function()
          Snacks.picker.gh_pr()
        end,
        desc = "GitHub Pull Requests (open)",
      },
      {
        "<leader>ghfP",
        function()
          Snacks.picker.gh_pr({ state = "all" })
        end,
        desc = "GitHub Pull Requests (all)",
      },
      {
        "<leader>s/",
        function()
          Snacks.picker.search_history()
        end,
        desc = "Snacks: search history",
      },
      {
        "<leader>sa",
        function()
          Snacks.picker.autocmds()
        end,
        desc = "Snacks: autocmds",
      },
      {
        "<leader>sb",
        function()
          Snacks.picker.lines()
        end,
        desc = "Snacks: buffer lines",
      },
      {
        "<leader>sc",
        function()
          Snacks.picker.commands()
        end,
        desc = "Snacks: commands",
      },
      {
        "<leader>sD",
        function()
          Snacks.picker.diagnostics()
        end,
        desc = "Snacks: diagnostics",
      },
      {
        "<leader>sd",
        function()
          Snacks.picker.diagnostics_buffer()
        end,
        desc = "Snacks: buffer diagnostics",
      },
      {
        "<leader>sh",
        function()
          Snacks.picker.help()
        end,
        desc = "Snacks: help pages",
      },
      {
        "<leader>sH",
        function()
          Snacks.picker.highlights()
        end,
        desc = "Snacks: highlights",
      },
      {
        "<leader>si",
        function()
          Snacks.picker.icons()
        end,
        desc = "Snacks: icons",
      },
      {
        "<leader>sj",
        function()
          Snacks.picker.jumps()
        end,
        desc = "Snacks: jumps",
      },
      {
        "<leader>sk",
        function()
          Snacks.picker.keymaps()
        end,
        desc = "Snacks: keymaps",
      },
      {
        "<leader>sl",
        function()
          Snacks.picker.loclist()
        end,
        desc = "Snacks: location list",
      },
      {
        "<leader>sM",
        function()
          Snacks.picker.man()
        end,
        desc = "Snacks: man pages",
      },
      {
        "<leader>sm",
        function()
          Snacks.picker.marks()
        end,
        desc = "Snacks: marks",
      },
      {
        "<leader>spf",
        function()
          require("custom_api.plugin_pickers").config()
        end,
        desc = "Snacks: find a plugin's configuration",
      },
      {
        "<leader>spo",
        function()
          require("custom_api.plugin_pickers").open()
        end,
        desc = "Snacks: open a plugin's folder",
      },
      {
        "<leader>sq",
        function()
          Snacks.picker.qflist()
        end,
        desc = "Snacks: Quickfix List",
      },
      {
        "<leader>sR",
        function()
          Snacks.picker.resume()
        end,
        desc = "Snacks: Resume Picker",
      },
      {
        "<leader>sC",
        function()
          Snacks.picker.colorschemes()
        end,
        desc = "Snacks: colorschemes",
      },
      {
        "<leader>su",
        function()
          Snacks.picker.undo()
        end,
        desc = "Snacks: undo history",
      },
      { "<leader>sy", yaml_find, desc = "Search: YAML values (yf)" },
      {
        '<leader>s"',
        function()
          Snacks.picker.registers()
        end,
        desc = "Snacks: registers",
      },
      {
        "<leader>ld",
        function()
          Snacks.picker.lsp_definitions()
        end,
        desc = "Snacks (LSP): go-to definition",
      },
      {
        "<leader>lD",
        function()
          Snacks.picker.lsp_declarations()
        end,
        desc = "Snacks (LSP): go-to declaration",
      },
      {
        "<leader>li",
        function()
          Snacks.picker.lsp_implementations()
        end,
        desc = "Snacks (LSP): go-to implementation",
      },
      {
        "<leader>lr",
        function()
          Snacks.picker.lsp_references()
        end,
        desc = "Snacks (LSP): references",
        nowait = true,
      },
      {
        "<leader>ls",
        function()
          Snacks.picker.lsp_symbols()
        end,
        desc = "Snacks (LSP): symbols",
      },
      {
        "<leader>lw",
        function()
          Snacks.picker.lsp_workspace_symbols()
        end,
        desc = "Snacks (LSP): workspace symbols",
      },
      {
        "<leader>lt",
        function()
          Snacks.picker.lsp_type_definitions()
        end,
        desc = "Snacks (LSP): go-to type definition",
      },
      {
        "<leader>Dps",
        function()
          Snacks.profiler.scratch()
        end,
        desc = "Snacks (Debug): profiler scratch buffer",
      },
      {
        "<leader>s.",
        function()
          Snacks.scratch()
        end,
        desc = "Snacks: toggle scratch buffer",
      },
      {
        "<leader>s>",
        function()
          Snacks.scratch.select()
        end,
        desc = "Snacks: select scratch buffer",
      },
      {
        "<c-/>",
        function()
          Snacks.terminal()
        end,
        desc = "Snacks: toggle terminal",
      },
      {
        "<c-_>",
        function()
          Snacks.terminal()
        end,
        desc = "Snacks: toggle terminal",
      },
      {
        "<leader>bd",
        function()
          Snacks.bufdelete()
        end,
        desc = "Snacks: delete buffer",
      },
      {
        "<leader>rf",
        function()
          Snacks.rename.rename_file()
        end,
        desc = "Snacks (Rename): file",
      },
      {
        "<M-n>",
        function()
          Snacks.words.jump(vim.v.count1, true)
        end,
        desc = "Next Reference",
        mode = { "n", "t" },
      },
      {
        "<M-p>",
        function()
          Snacks.words.jump(-vim.v.count1, true)
        end,
        desc = "Prev Reference",
        mode = { "n", "t" },
      },
      {
        "<leader>N",
        function()
          Snacks.win({
            file = vim.api.nvim_get_runtime_file("doc/news.txt", false)[1],
            width = 0.6,
            height = 0.6,
            wo = {
              spell = false,
              wrap = false,
              signcolumn = "yes",
              statuscolumn = " ",
              conceallevel = 3,
            },
          })
        end,
        desc = "News: Neovim",
      },
    },
  },
  {
    src = "https://github.com/catppuccin/nvim",
    name = "catppuccin",
    when = "startup",
    setup = setup_from("catppuccin"),
  },
  { src = "https://github.com/OXY2DEV/helpview.nvim", when = "startup" },
  { src = "https://github.com/OXY2DEV/markview.nvim", when = "startup", setup = setup_from("markview") },
  { src = "https://github.com/nvim-mini/mini.icons", when = "startup" },
  { src = "https://github.com/stevearc/oil.nvim", when = "startup", setup = setup_from("oil") },
  {
    src = "https://github.com/saghen/blink.nvim",
    when = "startup",
    build = "cargo build --release",
    setup = setup_from("blink"),
    keys = {
      {
        "<leader>;",
        function()
          require("blink.chartoggle").toggle_char_eol(";")
        end,
        desc = "Toggle ; at end-of-line",
        mode = { "n", "v" },
      },
      {
        "<leader>,",
        function()
          require("blink.chartoggle").toggle_char_eol(",")
        end,
        desc = "Toggle , at end-of-line",
        mode = { "n", "v" },
      },
      {
        "<leader>.",
        function()
          require("blink.chartoggle").toggle_char_eol(".")
        end,
        desc = "Toggle . at end-of-line",
        mode = { "n", "v" },
      },
      {
        "<leader>:",
        function()
          require("blink.chartoggle").toggle_char_eol(":")
        end,
        desc = "Toggle : at end-of-line",
        mode = { "n", "v" },
      },
    },
  },
  paired.is_present("pns")
      and { dir = vim.fn.stdpath("data") .. "/paired/pns", when = "startup", setup = setup_from("pns") }
    or nil,
  paired.is_present("pwe")
      and { dir = vim.fn.stdpath("data") .. "/paired/pwe", when = "startup", setup = setup_from("pwe") }
    or nil,
  {
    src = "https://github.com/nvim-mini/mini.move",
    version = vim.version.range("*"),
    when = "startup",
    setup = setup_from("mini-move"),
  },
  { src = "https://github.com/tpope/vim-repeat", when = "startup" },
  {
    src = "https://github.com/chrisgrieser/nvim-various-textobjs",
    when = "startup",
    setup = setup_from("nvim-various-textobjs"),
  },

  -- Libraries other plugins use.
  { src = "https://github.com/nvim-lua/plenary.nvim" },
  { src = "https://github.com/MunifTanjim/nui.nvim" },
  { src = "https://github.com/nvim-tree/nvim-web-devicons" },
  { src = "https://github.com/ColinKennedy/mega.logging" },
  { src = "https://github.com/ColinKennedy/mega.cmdparse" },
  {
    src = "https://github.com/mfussenegger/nvim-dap",
    when = "used",
    -- nvim-jdtls and rustaceanvim try `require("dap")` when their server attaches, which would load it.
    wake = false,
    setup = setup_from("nvim-dap"),
    cmds = {
      "DapContinue",
      "DapNew",
      "DapToggleBreakpoint",
      "DapClearBreakpoints",
      "DapToggleRepl",
      "DapStepOver",
      "DapStepInto",
      "DapStepOut",
      "DapPause",
      "DapTerminate",
      "DapDisconnect",
      "DapRestartFrame",
      "DapEval",
      "DapShowLog",
      "DapSetLogLevel",
    },
    keys = {
      {
        "<leader>Db",
        function()
          require("dap").toggle_breakpoint()
          save_swift_breakpoints()
        end,
        desc = "Debug: toggle breakpoint",
      },
      {
        "<leader>DB",
        function()
          require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: "))
          save_swift_breakpoints()
        end,
        desc = "Debug: conditional breakpoint",
      },
      {
        "<leader>Dm",
        function()
          require("dap").set_breakpoint(nil, nil, vim.fn.input("Breakpoint message: "))
          save_swift_breakpoints()
        end,
        desc = "Debug: toggle message breakpoint",
      },
      {
        "<leader>Dc",
        function()
          require("dap").continue()
        end,
        desc = "Debug: continue",
      },
      {
        "<leader>Do",
        function()
          require("dap").step_over()
        end,
        desc = "Debug: step over",
      },
      {
        "<leader>Di",
        function()
          require("dap").step_into()
        end,
        desc = "Debug: step into",
      },
      {
        "<leader>DO",
        function()
          require("dap").step_out()
        end,
        desc = "Debug: step out",
      },
      {
        "<leader>Dx",
        function()
          if in_swift_project() then
            require("xcodebuild.integrations.dap").terminate_session()
          else
            require("dap").terminate()
          end
        end,
        desc = "Debug: terminate",
      },
      {
        "<leader>Du",
        function()
          require("dapui").toggle()
        end,
        desc = "Debug: toggle dap-ui panel",
      },
      { "<F5>", "<cmd>DapContinue<cr>", desc = "Debug: continue" },
      { "<F10>", "<cmd>DapStepOver<cr>", desc = "Debug: step over" },
      { "<F11>", "<cmd>DapStepInto<cr>", desc = "Debug: step into" },
      { "<F12>", "<cmd>DapStepOut<cr>", desc = "Debug: step out" },
    },
  },
  { src = "https://github.com/nvim-neotest/nvim-nio", when = "used" },
  { src = "https://github.com/rcarriga/nvim-dap-ui", when = "used" },
  { src = "https://github.com/theHamsta/nvim-dap-virtual-text", when = "used" },
  {
    src = "https://github.com/jbyuki/one-small-step-for-vimkind",
    when = "used",
    keys = {
      {
        "<leader>Dl",
        function()
          require("osv").launch({ port = 8086 })
        end,
        desc = "Debug: let another Neovim debug this one's Lua",
      },
    },
  },
  { src = "https://github.com/tpope/vim-rhubarb" },

  -- Opening or creating a file.
  {
    src = "https://github.com/neovim/nvim-lspconfig",
    when = { event = { "BufReadPre", "BufNewFile" } },
    setup = setup_from("nvim-lspconfig"),
  },
  { src = "https://github.com/mason-org/mason.nvim", setup = setup_from("mason"), cmds = { "Mason" } },
  {
    src = "https://github.com/mason-org/mason-lspconfig.nvim",
    when = { event = { "BufReadPre", "BufNewFile" } },
    setup = setup_from("mason-lspconfig"),
  },
  {
    src = "https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim",
    when = { event = { "BufReadPre", "BufNewFile" } },
    setup = setup_from("mason-tool-installer"),
    cmds = {
      "MasonToolsClean",
      "MasonToolsInstall",
      "MasonToolsInstallSync",
      "MasonToolsUpdate",
      "MasonToolsUpdateSync",
    },
  },
  {
    src = "https://github.com/stevearc/conform.nvim",
    when = { event = { "BufReadPre", "BufNewFile" } },
    setup = setup_from("conform"),
    keys = {
      {
        "ZZ",
        function()
          if vim.g.autoformat_on_save then
            require("conform").format({ async = false })
          end
          if vim.bo.modified then
            vim.cmd("update")
          end
          vim.cmd("quit")
        end,
        desc = "Custom ZZ with safe formatting before closing the file",
        silent = true,
      },
      {
        "<leader>uf",
        function()
          if vim.g.autoformat_on_save then
            vim.cmd("CustomFormatDisable")
          else
            vim.cmd("CustomFormatEnable")
          end
        end,
        desc = "Format: toggle autoformat-on-save (alias of <leader>cc)",
        silent = true,
      },
      {
        "<leader>cc",
        function()
          if vim.g.autoformat_on_save then
            vim.cmd("CustomFormatDisable")
          else
            vim.cmd("CustomFormatEnable")
          end
        end,
        desc = "Format: toggle autoformat-on-save",
        silent = true,
      },
      {
        "<leader>ce",
        function()
          vim.cmd("CustomFormatEnable")
        end,
        desc = "Format: enable autoformat-on-save",
        silent = true,
      },
      {
        "<leader>cd",
        function()
          vim.cmd("CustomFormatDisable")
        end,
        desc = "Format: disable autoformat-on-save",
        silent = true,
      },
      {
        "<leader>cf",
        function()
          require("conform").format({ async = false })
        end,
        desc = "Format: default",
        silent = true,
      },
    },
    cmds = { "ConformInfo", "CustomFormatDisable", "CustomFormatEnable" },
  },
  {
    src = "https://github.com/mfussenegger/nvim-lint",
    when = { event = { "BufReadPre", "BufNewFile" } },
    setup = setup_from("nvim-lint"),
  },
  {
    src = "https://github.com/lewis6991/gitsigns.nvim",
    when = { event = { "BufReadPre", "BufNewFile", "BufFilePost", "BufWritePost" } },
    setup = setup_from("gitsigns"),
  },
  {
    src = "https://github.com/stevearc/aerial.nvim",
    when = { event = { "BufReadPost", "BufNewFile" } },
    setup = setup_from("aerial"),
    keys = {
      { "<leader>ia", "<cmd>AerialToggle!<cr>", desc = "Aerial: toggle sidebar (don't focus)" },
      { "<leader>iA", "<cmd>AerialToggle<cr>", desc = "Aerial: toggle sidebar (and focus)" },
      { "<leader>io", "<cmd>AerialOpen!<cr>", desc = "Aerial: open sidebar (don't focus)" },
      { "<leader>iO", "<cmd>AerialOpen<cr>", desc = "Aerial: open sidebar (and focus)" },
      { "<leader>ic", "<cmd>AerialClose<cr>", desc = "Aerial: close sidebar" },
      { "<leader>iC", "<cmd>AerialCloseAll<cr>", desc = "Aerial: close all sidebars" },
    },
    cmds = {
      "AerialClose",
      "AerialCloseAll",
      "AerialGo",
      "AerialInfo",
      "AerialNavClose",
      "AerialNavOpen",
      "AerialNavToggle",
      "AerialNext",
      "AerialOpen",
      "AerialOpenAll",
      "AerialPrev",
      "AerialToggle",
    },
  },
  {
    src = "https://github.com/saecki/crates.nvim",
    version = "stable",
    when = { event = "BufRead", pattern = "Cargo.toml" },
    setup = setup_from("crates"),
  },

  -- File types.
  {
    src = "https://github.com/immanuwell/droast.nvim",
    when = { event = "FileType", pattern = "dockerfile" },
    cmds = { "DroastLint", "DroastQuickfix" },
  },
  {
    src = "https://github.com/kevinhwang91/nvim-bqf",
    when = { event = "FileType", pattern = "qf" },
    setup = setup_from("nvim-bqf"),
  },
  {
    src = "https://github.com/hat0uma/csvview.nvim",
    when = { event = "FileType", pattern = { "csv", "tsv" } },
    setup = setup_from("csvview"),
    cmds = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle" },
  },
  {
    src = "https://github.com/folke/lazydev.nvim",
    version = vim.version.range("1.*"),
    when = { event = "FileType", pattern = "lua" },
    setup = setup_from("lazydev"),
    cmds = { "LazyDev" },
  },
  {
    src = "https://github.com/yousefhadder/markdown-plus.nvim",
    when = { event = "FileType", pattern = "markdown" },
    setup = setup_from("markdown-plus"),
  },
  {
    src = "https://github.com/mrcjkb/rustaceanvim",
    version = "a968f5133b8b24f481de12f08cd79420d1ace559",
    when = { event = "FileType", pattern = "rust" },
  },
  {
    src = "https://github.com/mfussenegger/nvim-jdtls",
    version = "6e9d953f0b82bccdb834cfde0e893f3119c22592",
    when = { event = "FileType", pattern = "java" },
  },
  { src = "https://github.com/benomahony/oil-git.nvim", when = { event = "FileType", pattern = "oil" } },
  {
    src = "https://github.com/dont-be-evil-company/kulala.nvim",
    when = { event = { "BufReadPre", "BufNewFile" }, pattern = { "*.http", "*.rest" } },
    -- Required now, because the module adds its keys' FileType autocommand when it loads.
    setup = require("setup.kulala"),
  },
  {
    src = "https://github.com/wojciech-kulik/xcodebuild.nvim",
    version = "45fe63834becbd879c8bff4165f92d1e460cfb46",
    when = in_xcode_folder() and "late" or { event = { "BufReadPre", "BufNewFile" }, pattern = "*.swift" },
    setup = setup_from("xcodebuild"),
    keys = vim.fn.has("mac") == 1 and {
      { "<leader>xb", "<cmd>XcodebuildBuild<cr>", desc = "Xcode: build" },
      { "<leader>xB", "<cmd>XcodebuildCleanBuild<cr>", desc = "Xcode: clean build" },
      { "<leader>xr", "<cmd>XcodebuildBuildRun<cr>", desc = "Xcode: build and run" },
      { "<leader>xc", "<cmd>XcodebuildCancel<cr>", desc = "Xcode: cancel action" },
      { "<leader>xD", "<cmd>XcodebuildCleanDerivedData<cr>", desc = "Xcode: clean derived data" },
      { "<leader>xt", "<cmd>XcodebuildTest<cr>", desc = "Xcode: test all" },
      { "<leader>xt", "<cmd>XcodebuildTestSelected<cr>", desc = "Xcode: test selected", mode = "v" },
      { "<leader>xT", "<cmd>XcodebuildTestNearest<cr>", desc = "Xcode: test nearest" },
      { "<leader>xC", "<cmd>XcodebuildTestClass<cr>", desc = "Xcode: test current class" },
      { "<leader>xf", "<cmd>XcodebuildTestFailing<cr>", desc = "Xcode: test failing" },
      { "<leader>x.", "<cmd>XcodebuildTestRepeat<cr>", desc = "Xcode: repeat last test run" },
      { "<leader>xe", "<cmd>XcodebuildTestExplorerToggle<cr>", desc = "Xcode: toggle test explorer" },
      { "<leader>xv", "<cmd>XcodebuildToggleCodeCoverage<cr>", desc = "Xcode: toggle code coverage" },
      { "<leader>xV", "<cmd>XcodebuildShowCodeCoverageReport<cr>", desc = "Xcode: show code coverage report" },
      { "<leader>x]", "<cmd>XcodebuildJumpToNextCoverage<cr>", desc = "Xcode: jump to next coverage mark" },
      { "<leader>x[", "<cmd>XcodebuildJumpToPrevCoverage<cr>", desc = "Xcode: jump to previous coverage mark" },
      { "<leader>xa", "<cmd>XcodebuildCodeActions<cr>", desc = "Xcode: code actions for the line" },
      { "<leader>xq", "<cmd>XcodebuildQuickfixLine<cr>", desc = "Xcode: quickfix the line" },
      { "<leader>xg", "<cmd>XcodebuildBuildDebug<cr>", desc = "Xcode: build and debug" },
      {
        "<leader>xG",
        function()
          require("xcodebuild.integrations.dap").debug_func_test()
        end,
        desc = "Xcode: debug nearest test",
      },
      {
        "<leader>xF",
        function()
          require("xcodebuild.integrations.dap").debug_failing_tests()
        end,
        desc = "Xcode: debug failing tests",
      },
      { "<leader>xi", "<cmd>XcodebuildPreviewGenerateAndShow<cr>", desc = "Xcode: generate and show preview" },
      { "<leader>xI", "<cmd>XcodebuildPreviewToggle<cr>", desc = "Xcode: toggle preview" },
      { "<leader>xS", "<cmd>XcodebuildFailingSnapshots<cr>", desc = "Xcode: failing snapshot tests" },
      { "<leader>xA", "<cmd>XcodebuildAssetsManager<cr>", desc = "Xcode: assets manager" },
      { "<leader>xM", "<cmd>XcodebuildApproveMacros<cr>", desc = "Xcode: approve Swift macros" },
      { "<leader>xh", "<cmd>XcodebuildAttachDebugger<cr>", desc = "Xcode: attach debugger" },
      { "<leader>xH", "<cmd>XcodebuildDetachDebugger<cr>", desc = "Xcode: detach debugger" },
      { "<leader>xw", "<cmd>XcodebuildSetup<cr>", desc = "Xcode: setup wizard" },
      { "<leader>x?", "<cmd>XcodebuildShowConfig<cr>", desc = "Xcode: show current configuration" },
      { "<leader>xs", "<cmd>XcodebuildSelectScheme<cr>", desc = "Xcode: select scheme" },
      { "<leader>xd", "<cmd>XcodebuildSelectDevice<cr>", desc = "Xcode: select device" },
      { "<leader>xP", "<cmd>XcodebuildSelectTestPlan<cr>", desc = "Xcode: select test plan" },
      { "<leader>xl", "<cmd>XcodebuildToggleLogs<cr>", desc = "Xcode: toggle logs" },
      { "<leader>xp", "<cmd>XcodebuildProjectManager<cr>", desc = "Xcode: project manager" },
      { "<leader>xo", "<cmd>XcodebuildOpenInXcode<cr>", desc = "Xcode: open in Xcode" },
      { "<leader>xE", "<cmd>XcodebuildEditEnvVars<cr>", desc = "Xcode: edit env vars" },
      { "<leader>xR", "<cmd>XcodebuildEditRunArgs<cr>", desc = "Xcode: edit run args" },
      { "<leader>xx", "<cmd>XcodebuildPicker<cr>", desc = "Xcode: available actions" },
    } or nil,
    cmds = vim.fn.has("mac") == 1 and {
      "XcodebuildSetup",
      "XcodebuildPicker",
      "XcodebuildBuild",
      "XcodebuildBuildRun",
      "XcodebuildTest",
      "XcodebuildToggleLogs",
      "XcodebuildSelectScheme",
      "XcodebuildSelectDevice",
      "XcodebuildProjectManager",
      "XcodebuildCleanDerivedData",
      "XcodebuildAttachDebugger",
      "XcodebuildDetachDebugger",
      "XcodebuildDebug",
    } or nil,
  },
  -- Only inside the vault. `wake = false` keeps an early `require("obsidian")` from loading it elsewhere.
  {
    src = "https://github.com/obsidian-nvim/obsidian.nvim",
    version = vim.version.range("*"),
    when = { event = { "BufReadPre", "BufNewFile" }, pattern = vault .. "/*.md" },
    wake = false,
    setup = setup_from("obsidian"),
    cmds = { "Obsidian" },
  },

  -- Completion.
  { src = "https://github.com/xzbdmw/colorful-menu.nvim", setup = setup_from("colorful-menu") },
  { src = "https://github.com/rafamadriz/friendly-snippets" },
  { src = "https://github.com/bydlw98/blink-cmp-env" },
  { src = "https://github.com/Kaiser-Yang/blink-cmp-git" },
  { src = "https://github.com/moyiz/blink-emoji.nvim" },
  { src = "https://github.com/joelazar/blink-calc" },
  { src = "https://github.com/mikavilpas/blink-ripgrep.nvim", version = vim.version.range("*") },
  {
    src = "https://github.com/saghen/blink.cmp",
    version = vim.version.range("1.*"),
    when = { event = { "InsertEnter", "CmdlineEnter" } },
    setup = setup_from("blink-cmp"),
  },

  -- Right after the first screen.
  { src = "https://github.com/nvim-lualine/lualine.nvim", setup = setup_from("lualine") },
  { src = "https://github.com/nvim-mini/mini.ai", setup = setup_from("mini-ai") },
  {
    src = "https://github.com/kylechui/nvim-surround",
    version = vim.version.range("^4.0.0"),
    setup = setup_from("nvim-surround"),
  },
  { src = "https://github.com/monaqa/dial.nvim", setup = setup_from("dial") },
  { src = "https://github.com/kevinhwang91/nvim-hlslens", setup = setup_from("nvim-hlslens") },
  { src = "https://github.com/unblevable/quick-scope", setup = setup_from("quick-scope") },
  {
    src = "https://github.com/linw1995/nvim-mcp",
    build = { "cargo", "install", "--locked", "--path", "." },
    setup = setup_from("nvim-mcp"),
  },
  {
    src = "https://github.com/coder/claudecode.nvim",
    version = "2390c6e45c4789072c293ac69de051d169668b29",
    setup = setup_from("claudecode"),
    keys = {
      { "<leader>Cs", "<cmd>ClaudeCodeSend<cr>", desc = "Claude: send selection", mode = "v" },
      { "<leader>Ca", "<cmd>ClaudeCodeAdd %<cr>", desc = "Claude: add current file" },
      { "<leader>Cy", "<cmd>ClaudeCodeDiffAccept<cr>", desc = "Claude: accept diff" },
      { "<leader>Cn", "<cmd>ClaudeCodeDiffDeny<cr>", desc = "Claude: deny diff" },
    },
    cmds = { "ClaudeCodeAdd", "ClaudeCodeDiffAccept", "ClaudeCodeDiffDeny", "ClaudeCodeSend", "ClaudeCodeStatus" },
  },
  {
    src = "https://github.com/avante-corp/avante.nvim",
    build = "make",
    setup = setup_from("avante"),
    keys = {
      {
        "<leader>va",
        function()
          require("avante.api").ask()
        end,
        desc = "Avante: ask",
        mode = { "n", "v" },
      },
      {
        "<leader>vn",
        function()
          require("avante.api").ask({ new_chat = true })
        end,
        desc = "Avante: new chat",
        mode = { "n", "v" },
      },
      {
        "<leader>ve",
        function()
          require("avante.api").edit()
        end,
        desc = "Avante: edit selection",
        mode = "v",
      },
      {
        "<leader>vv",
        function()
          require("avante").toggle()
        end,
        desc = "Avante: toggle sidebar",
      },
      {
        "<leader>vf",
        function()
          require("avante.api").focus()
        end,
        desc = "Avante: focus sidebar",
      },
      {
        "<leader>vr",
        function()
          require("avante.api").refresh()
        end,
        desc = "Avante: refresh sidebar",
      },
      {
        "<leader>vs",
        function()
          require("avante.api").stop()
        end,
        desc = "Avante: stop the request in flight",
      },
      {
        "<leader>vh",
        function()
          require("avante.api").select_history()
        end,
        desc = "Avante: select chat history",
      },
      {
        "<leader>vm",
        function()
          require("avante.api").select_acp_model()
        end,
        desc = "Avante: select agent model",
      },
      {
        "<leader>vM",
        function()
          require("avante.api").select_acp_mode()
        end,
        desc = "Avante: select agent mode",
      },
      {
        "<leader>vc",
        function()
          require("avante.api").add_selected_file(vim.fn.expand("%"))
        end,
        desc = "Avante: add current file",
      },
      {
        "<leader>vB",
        function()
          require("avante.api").add_buffer_files()
        end,
        desc = "Avante: add all buffer files",
      },
    },
    cmds = { "AvanteAsk", "AvanteBuild", "AvanteChat", "AvanteClear", "AvanteSwitchProvider", "AvanteToggle" },
  },
  {
    src = "https://github.com/xvzc/chezmoi.nvim",
    -- Required now, because the module adds a BufRead autocommand that must exist before the first file opens.
    setup = require("setup.chezmoi"),
    cmds = { "ChezmoiEdit", "ChezmoiList" },
  },
  {
    src = "https://github.com/webdavis/damnit.nvim",
    version = "a60975baf023e79174a43c52169ee390c0aa004c",
    setup = setup_from("damnit"),
    keys = {
      { "<leader>Ts", "<Cmd>Dam<CR>", desc = "dam: the staging window" },
      { "<leader>Tt", "<Cmd>Dam list<CR>", desc = "dam: every open task" },
      { "<leader>Td", "<Cmd>Dam list today<CR>", desc = "dam: today" },
      { "<leader>Tb", "<Cmd>Dam toggle<CR>", desc = "dam: toggle the sidebar" },
      { "<leader>Tp", "<Cmd>Dam pick<CR>", desc = "dam: search the tasks" },
      { "<leader>Th", "<Cmd>Dam done<CR>", desc = "dam: the completed history" },
      { "<leader>Tc", "<Cmd>Dam capture<CR>", desc = "dam: capture a task from here" },
      { "<leader>Tc", ":Dam capture<CR>", desc = "dam: capture this selection", mode = "x" },
    },
    cmds = { "Dam" },
  },
  {
    src = "https://github.com/folke/flash.nvim",
    setup = setup_from("flash"),
    keys = {
      {
        "<leader>/f",
        function()
          require("flash").jump()
        end,
        desc = "Flash: Search",
        mode = { "n", "x", "o" },
      },
      {
        "<leader>r",
        function()
          require("flash").remote()
        end,
        desc = "Flash: choose remote location for text operation",
        mode = "o",
      },
      {
        "<leader>R",
        function()
          require("flash").treesitter_search()
        end,
        desc = "Treesitter Search",
        mode = { "o", "x" },
      },
      {
        "<c-s>",
        function()
          require("flash").toggle()
        end,
        desc = "Flash: Toggle flash style search",
        mode = { "c" },
      },
      {
        "<c-space>",
        function()
          require("flash").treesitter({
            actions = {
              ["<c-space>"] = "next",
              ["<BS>"] = "prev",
            },
          })
        end,
        desc = "Treesitter Incremental Selection",
        mode = { "n", "o", "x" },
      },
    },
  },
  {
    src = "https://github.com/ThePrimeagen/harpoon",
    version = "harpoon2",
    setup = setup_from("harpoon"),
    keys = {
      { "<leader>ha", add, desc = "Harpoon: mark current file", silent = true },
      { "<leader>hh", menu, desc = "Harpoon: open file menu", silent = true },
      { "<C-p>", prev, desc = "Harpoon: jump to previous file", silent = true },
      { "<leader>hp", prev, desc = "Harpoon: jump to previous file", silent = true },
      { "<C-n>", next_file, desc = "Harpoon: jump to next file", silent = true },
      { "<leader>hn", next_file, desc = "Harpoon: jump to next file", silent = true },
      {
        "<leader>1",
        act(function(h)
          h:list():select(1)
        end),
        desc = "Harpoon: jump to file 1",
        silent = true,
      },
      {
        "<leader>2",
        act(function(h)
          h:list():select(2)
        end),
        desc = "Harpoon: jump to file 2",
        silent = true,
      },
      {
        "<leader>3",
        act(function(h)
          h:list():select(3)
        end),
        desc = "Harpoon: jump to file 3",
        silent = true,
      },
      {
        "<leader>4",
        act(function(h)
          h:list():select(4)
        end),
        desc = "Harpoon: jump to file 4",
        silent = true,
      },
      {
        "<leader>5",
        act(function(h)
          h:list():select(5)
        end),
        desc = "Harpoon: jump to file 5",
        silent = true,
      },
    },
  },
  {
    src = "https://github.com/saecki/live-rename.nvim",
    keys = {
      {
        "<leader>rn",
        function()
          require("live-rename").rename()
        end,
        desc = "Live Rename: normal mode",
      },
      {
        "<leader>rN",
        function()
          require("live-rename").rename({ text = "", insert = true })
        end,
        desc = "Live Rename: insert mode",
      },
    },
  },
  {
    src = "https://github.com/stevearc/overseer.nvim",
    setup = setup_from("overseer"),
    keys = {
      {
        "<leader>or",
        "<cmd>OverseerOpen!<cr><cmd>OverseerRun<cr>",
        desc = "Overseer: run (and open list)",
        silent = true,
      },
      { "<leader>oR", "<cmd>OverseerRun<cr>", desc = "Overseer: run", silent = true },
      { "<leader>ol", "<cmd>OverseerRestartLast<cr>", desc = "Overseer: run last task", silent = true },
      { "<leader>oo", "<cmd>OverseerOpen<cr>", desc = "Overseer: open (and focus)", silent = true },
      { "<leader>oO", "<cmd>OverseerOpen!<cr>", desc = "Overseer: open (without focus)", silent = true },
      { "<leader>oc", "<cmd>OverseerClose<cr>", desc = "Overseer: close", silent = true },
      { "<leader>ot", "<cmd>OverseerToggle<cr>", desc = "Overseer: toggle (and focus)", silent = true },
      { "<leader>oT", "<cmd>OverseerToggle!<cr>", desc = "Overseer: toggle (without focus)", silent = true },
      { "<leader>ov", output_view, desc = "Overseer: open a live view of the newest task's output" },
      { "<M-'>", output_view, desc = "Overseer: open a live view of the newest task's output" },
      { "<leader>oC", refresh_templates, desc = "Overseer: refresh the task templates", silent = true },
      { "<leader>ob", ":OverseerSaveBundle ", desc = "Overseer: save the task list as a bundle" },
      { "<leader>oB", ":OverseerLoadBundle ", desc = "Overseer: load a task bundle" },
      { "<leader>oX", ":OverseerDeleteBundle ", desc = "Overseer: delete a task bundle" },
      { "<leader>os", ":OverseerShell ", desc = "Overseer: run a shell command as a task" },
      { "<leader>oa", "<cmd>OverseerTaskAction<cr>", desc = "Overseer: run an action on a task", silent = true },
      { '<leader>o"', view("hsplit"), desc = "Overseer: open task in hsplit" },
      { "<M-7>", view("hsplit"), desc = "Overseer: open task in hsplit" },
      { "<leader>o%", view("vsplit"), desc = "Overseer: open task in vsplit" },
      { "<M-8>", view("vsplit"), desc = "Overseer: open task in vsplit" },
      { "<M-;>", view("float"), desc = "Overseer: open task in floating window" },
      { "<leader>ow", "<cmd>OverseerWatchRun<cr>", desc = "Overseer: watch-run", silent = true },
    },
    cmds = {
      "OverseerClose",
      "OverseerDeleteBundle",
      "OverseerLoadBundle",
      "OverseerOpen",
      "OverseerRestartLast",
      "OverseerRun",
      "OverseerSaveBundle",
      "OverseerShell",
      "OverseerTaskAction",
      "OverseerToggle",
      "OverseerWatchRun",
    },
  },
  { src = "https://github.com/sQVe/sort.nvim", setup = setup_from("sort"), cmds = { "Sort" } },
  {
    src = "https://github.com/gbprod/yanky.nvim",
    setup = setup_from("yanky"),
    keys = {
      {
        "<leader>p",
        function()
          require("snacks").picker.yanky()
        end,
        desc = "Open Yank History",
        mode = { "n", "x" },
      },
      { "y", "<Plug>(YankyYank)", desc = "Yank Text", mode = { "n", "x" } },
      { "p", "<Plug>(YankyPutAfter)", desc = "Put Text After Cursor", mode = { "n", "x" } },
      { "P", "<Plug>(YankyPutBefore)", desc = "Put Text Before Cursor", mode = { "n", "x" } },
      { "gp", "<Plug>(YankyGPutAfter)", desc = "Put Text After Selection", mode = { "n", "x" } },
      { "gP", "<Plug>(YankyGPutBefore)", desc = "Put Text Before Selection", mode = { "n", "x" } },
      { "[y", "<Plug>(YankyCycleForward)", desc = "Cycle Forward Through Yank History" },
      { "]y", "<Plug>(YankyCycleBackward)", desc = "Cycle Backward Through Yank History" },
      { "]p", "<Plug>(YankyPutIndentAfterLinewise)", desc = "Put Indented After Cursor (Linewise)" },
      { "[p", "<Plug>(YankyPutIndentBeforeLinewise)", desc = "Put Indented Before Cursor (Linewise)" },
      { ">p", "<Plug>(YankyPutIndentAfterShiftRight)", desc = "Put and Indent Right" },
      { "<p", "<Plug>(YankyPutIndentAfterShiftLeft)", desc = "Put and Indent Left" },
      { ">P", "<Plug>(YankyPutIndentBeforeShiftRight)", desc = "Put Before and Indent Right" },
      { "<P", "<Plug>(YankyPutIndentBeforeShiftLeft)", desc = "Put Before and Indent Left" },
      { "=p", "<Plug>(YankyPutAfterFilter)", desc = "Put After Applying a Filter" },
      { "=P", "<Plug>(YankyPutBeforeFilter)", desc = "Put Before Applying a Filter" },
    },
  },
  {
    src = "https://github.com/gbprod/substitute.nvim",
    setup = setup_from("substitute"),
    keys = {
      {
        "gs",
        function()
          require("substitute").operator()
        end,
        desc = "Substitute: operator",
      },
      {
        "gss",
        function()
          require("substitute").line()
        end,
        desc = "Substitute: line",
      },
      {
        "gS",
        function()
          require("substitute").eol()
        end,
        desc = "Substitute: to end of line",
      },
      {
        "gs",
        function()
          require("substitute").visual()
        end,
        desc = "Substitute: selection",
        mode = "x",
      },
      {
        "<leader>S",
        function()
          require("substitute.range").operator()
        end,
        desc = "Substitute: over range (operator)",
      },
      {
        "<leader>S",
        function()
          require("substitute.range").visual()
        end,
        desc = "Substitute: over range (selection)",
        mode = "x",
      },
      {
        "<leader>SS",
        function()
          require("substitute.range").word()
        end,
        desc = "Substitute: over range (word)",
      },
      {
        "gsx",
        function()
          require("substitute.exchange").operator()
        end,
        desc = "Substitute: exchange operator",
      },
      {
        "gsxx",
        function()
          require("substitute.exchange").line()
        end,
        desc = "Substitute: exchange line",
      },
      {
        "gsxc",
        function()
          require("substitute.exchange").cancel()
        end,
        desc = "Substitute: cancel exchange",
      },
      {
        "X",
        function()
          require("substitute.exchange").visual()
        end,
        desc = "Substitute: exchange selection",
        mode = "x",
      },
    },
  },
  {
    src = "https://github.com/Wansmer/treesj",
    setup = setup_from("treesj"),
    keys = {
      {
        "<leader>jt",
        function()
          require("treesj").toggle({ split = { recursive = true } })
        end,
        desc = "TreeSJ: toggle (recursive)",
        silent = true,
      },
      {
        "<leader>jT",
        function()
          require("treesj").toggle()
        end,
        desc = "TreeSJ: toggle",
        silent = true,
      },
      {
        "<leader>js",
        function()
          require("treesj").split({ split = { recursive = true } })
        end,
        desc = "TreeSJ: split (recursive)",
        silent = true,
      },
      {
        "<leader>jS",
        function()
          require("treesj").split()
        end,
        desc = "TreeSJ: split",
        silent = true,
      },
      {
        "<leader>jj",
        function()
          require("treesj").join()
        end,
        desc = "TreeSJ: join",
        silent = true,
      },
    },
    cmds = { "TSJJoin", "TSJSplit", "TSJToggle" },
  },
  {
    src = "https://github.com/folke/trouble.nvim",
    setup = setup_from("trouble"),
    keys = {
      { "<leader>Xx", "<cmd>Trouble diagnostics toggle<cr>", desc = "Trouble: diagnostics" },
      { "<leader>XX", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Trouble: buffer diagnostics" },
      { "<leader>XL", "<cmd>Trouble loclist toggle<cr>", desc = "Trouble: Location List" },
      { "<leader>Xq", "<cmd>Trouble qflist toggle<cr>", desc = "Trouble: Quickfix List" },
      {
        "<leader>lx",
        "<cmd>Trouble lsp toggle focus=false win.position=right<cr>",
        desc = "Trouble (LSP): definitions／references／etc",
      },
      { "<leader>lX", "<cmd>Trouble symbols toggle focus=false<cr>", desc = "Trouble (LSP): symbols (don't focus)" },
      { "<leader>lS", "<cmd>Trouble symbols toggle focus=true<cr>", desc = "Trouble (LSP): symbols (and focus)" },
      {
        "[q",
        function()
          local trouble = require("trouble")
          if trouble.is_open() then
            trouble.prev({ skip_groups = true, jump = true })
          else
            local ok, err = pcall(vim.cmd.cprev)
            if not ok then
              vim.notify(err, vim.log.levels.ERROR)
            end
          end
        end,
        desc = "Trouble／Quickfix: jump to previous item",
      },
      {
        "]q",
        function()
          local trouble = require("trouble")
          if trouble.is_open() then
            trouble.next({ skip_groups = true, jump = true })
          else
            local ok, err = pcall(vim.cmd.cnext)
            if not ok then
              vim.notify(err, vim.log.levels.ERROR)
            end
          end
        end,
        desc = "Trouble／Quickfix: jump to next item",
      },
    },
    cmds = { "Trouble" },
  },
  {
    src = "https://github.com/axieax/urlview.nvim",
    setup = setup_from("urlview"),
    keys = {
      {
        "<leader>UU",
        "<cmd>UrlView buffer action=system<cr>",
        desc = "UrlView: open selected URL in the browser",
        silent = true,
      },
      {
        "<leader>Uo",
        "<cmd>UrlView buffer action=system<cr>",
        desc = "UrlView: open selected URL in the browser (alias of <leader>UU)",
        silent = true,
      },
      {
        "<leader>Ul",
        "<cmd>UrlView pack action=system<cr>",
        desc = "UrlView: open an installed plugin's page",
        silent = true,
      },
    },
    cmds = { "UrlView" },
  },
  {
    src = "https://github.com/tpope/vim-fugitive",
    cmds = { "G", "GcLog", "Gclog", "Git", "GlLog", "Gllog" },
    keys = require("setup.vim-fugitive"),
  },
  {
    src = "https://github.com/linrongbin16/gitlinker.nvim",
    setup = setup_from("gitlinker"),
    keys = {
      { "<C-g>y", "<cmd>GitLink<cr>", desc = "Yank git link", mode = { "n", "v" } },
      { "<C-g>oL", "<cmd>GitLink!<cr>", desc = "Git Linker: browse (line in file)", mode = { "n", "v" } },
    },
    cmds = { "GitLink" },
  },
}
