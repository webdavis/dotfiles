local dashboard_width = 60

---Each key is `hidden`, because the verb row below draws them and these entries only bind the keys.
-- stylua: ignore
local action_keys = {
  { icon = " ", key = "f", desc = "Find File",    action = ":lua Snacks.dashboard.pick('files')", hidden = true },
  { icon = " ", key = "r", desc = "Recent Files", action = ":lua Snacks.dashboard.pick('oldfiles')", hidden = true },
  { icon = " ", key = "g", desc = "Find Text",    action = ":lua Snacks.dashboard.pick('live_grep')", hidden = true },
  { icon = " ", key = "n", desc = "New File",     action = ":ene | startinsert", hidden = true },
  { icon = " ", key = "c", desc = "Config",       action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})", hidden = true },
  { icon = " ", key = "q", desc = "Quit",         action = ":qa", hidden = true },
}

-- A key claimed twice makes one dashboard row do another's work, so refuse at load.
do
  local claimed = {}
  for _, item in ipairs(action_keys) do
    if claimed[item.key] then
      error(("dashboard key %q is claimed by both %s and %s"):format(item.key, claimed[item.key], item.desc))
    end
    claimed[item.key] = item.desc
  end
end

-- The label above the file list, the verb row, and a bottom margin.
local rows_around_the_file_list = 8

---File rows that fit this window. Read on every render, because the dashboard redraws on
---`VimResized`.
---@return number
local function file_rows()
  return math.max(3, math.min(9, vim.o.lines - rows_around_the_file_list))
end

return function()
  require("snacks").setup({
    bigfile = { enabled = true },
    dashboard = {
      enabled = true,
      width = dashboard_width,
      preset = { keys = action_keys },
      sections = {
        {
          padding = 1,
          -- stylua: ignore
          text = { { "  where you left off", hl = "dir" } },
        },
        function()
          return require("custom_api.dashboard_files").section(file_rows(), dashboard_width)
        end,
        -- Every verb here is also on the leader map, so one reminder row is enough.
        {
          padding = 1,
          -- stylua: ignore
          text = {
            { "  " },
            { "f", hl = "key" }, { " find   ", hl = "desc" },
            { "g", hl = "key" }, { " grep   ", hl = "desc" },
            { "n", hl = "key" }, { " new   ", hl = "desc" },
            { "c", hl = "key" }, { " config   ", hl = "desc" },
            { "q", hl = "key" }, { " quit", hl = "desc" },
          },
        },
        -- Binds the hidden keys above without drawing them.
        { section = "keys" },
      },
    },
    explorer = {
      enabled = true,
      replace_netrw = false,
      trash = true,
    },
    -- Rex draws images with the kitty graphics protocol but snacks does not know its name, so it is forced.
    -- xcodebuild.nvim's previews and snapshot diffs render only when this is enabled.
    image = { enabled = true, force = true },
    indent = { enabled = false },
    input = { enabled = true },
    -- Notifications go to ui2's message window with every other message.
    notifier = { enabled = false },
    picker = {
      enabled = true,
      layout = {
        preset = "default",
      },
      -- The prompt edits like bash.
      win = {
        input = {
          keys = {
            ["<c-a>"] = { "<Home>", mode = "i", expr = true, desc = "start of line" },
            ["<c-e>"] = { "<End>", mode = "i", expr = true, desc = "end of line" },
            ["<c-f>"] = { "<Right>", mode = "i", expr = true, desc = "right one character" },
            ["<c-b>"] = { "<Left>", mode = "i", expr = true, desc = "left one character" },
            ["<c-u>"] = { "<C-u>", mode = "i", expr = true, desc = "delete to start of line" },
            ["<a-a>"] = { "select_all", mode = { "n", "i" } },
            ["<a-j>"] = { "preview_scroll_down", mode = { "n", "i" } },
            ["<a-k>"] = { "preview_scroll_up", mode = { "n", "i" } },
            ["<a-u>"] = { "list_scroll_up", mode = { "n", "i" } },
            ["<c-t>"] = false,
            ["<c-y>"] = { "tab", mode = { "n", "i" } },
          },
        },
        list = {
          keys = {
            ["<c-t>"] = false,
            ["<c-y>"] = "tab",
          },
        },
      },
      sources = {
        explorer = {
          diagnostics_open = true,
          git_status_open = true,
          hidden = true,
          ignored = true,
          win = {
            list = {
              keys = {
                ["<c-t>"] = false,
              },
            },
          },
        },
        files = {
          show_empty = true,
          hidden = true,
          ignored = true,
        },
        git_branches = {
          layout = {
            preview = false,
          },
        },
        git_log = {
          layout = {
            preview = false,
          },
        },
        git_log_file = {
          layout = {
            preview = false,
          },
        },
        notifications = {
          win = {
            preview = {
              wo = {
                wrap = true,
              },
            },
          },
          actions = {
            yank_msg = function(_, item)
              vim.fn.setreg("+", item.item.msg)
            end,
            -- Joins every <Tab>-selected message with spaces.
            yank_many_msg = function(picker)
              local selected = picker:selected({ fallback = true })
              local messages = vim.tbl_map(function(s)
                return s.item.msg
              end, selected)
              vim.fn.setreg("+", table.concat(messages, " "))
            end,
          },
          confirm = { "yank_msg", "close" },
        },
        gh_issue = {
          win = {
            input = {
              keys = {
                ["<c-y>"] = false,
                ["<a-y>"] = { "gh_yank", mode = { "n", "i" } },
              },
            },
            list = { keys = { ["<c-y>"] = false } },
          },
        },
        gh_pr = {
          win = {
            input = {
              keys = {
                ["<c-y>"] = false,
                ["<a-y>"] = { "gh_yank", mode = { "n", "i" } },
              },
            },
            list = { keys = { ["<c-y>"] = false } },
          },
        },
        undo = {
          win = {
            input = {
              keys = {
                ["<c-y>"] = false,
                ["<c-s-y>"] = false,
                ["<a-y>"] = { "yank_add", mode = { "n", "i" } },
                ["<a-Y>"] = { "yank_del", mode = { "n", "i" } },
              },
            },
            list = { keys = { ["<c-y>"] = false } },
          },
        },
        projects = {
          win = {
            input = {
              keys = {
                ["<c-t>"] = false,
                ["<c-y>"] = {
                  function(picker)
                    vim.cmd("tabnew")
                    Snacks.notify("New tab opened")
                    picker:close()
                    Snacks.picker.projects()
                  end,
                  mode = { "n", "i" },
                },
              },
            },
          },
        },
      },
    },
    quickfile = { enabled = true },
    scope = { enabled = true },
    scroll = { enabled = false },
    statuscolumn = { enabled = true },
    words = { enabled = true },
    styles = {
      notification = {
        -- Wraps notification popups only, because the notifications picker sets its own wrap above.
        wo = { wrap = true },
      },
      input = {
        width = 100,
      },
    },
  })

  -- Runs once right after the first screen.
  vim.api.nvim_create_autocmd("UIEnter", {
    once = true,
    callback = vim.schedule_wrap(function()
      _G.dd = function(...)
        Snacks.debug.inspect(...)
      end
      _G.bt = function()
        Snacks.debug.backtrace()
      end
      vim.print = _G.dd -- makes `:=` print through snacks

      local toggle_key = require("custom_api.toggle_key")

      toggle_key(Snacks.toggle.animate(), "<leader>ua")
      toggle_key(
        Snacks.toggle.option(
          "showtabline",
          { off = 0, on = vim.o.showtabline > 0 and vim.o.showtabline or 2, name = "Tabline" }
        ),
        "<leader>uA"
      )
      toggle_key(
        Snacks.toggle.option("background", { off = "light", on = "dark", name = "Dark Background" }),
        "<leader>ub"
      )
      toggle_key(
        Snacks.toggle.option(
          "conceallevel",
          { off = 0, on = vim.o.conceallevel > 0 and vim.o.conceallevel or 2, name = "Conceal Level" }
        ),
        "<leader>uc"
      )
      toggle_key(Snacks.toggle.diagnostics(), "<leader>uD")
      -- Compare this window with the other windows in the tab that have it on.
      toggle_key(
        Snacks.toggle.new({
          id = "diff",
          name = "Diff",
          get = function()
            return vim.wo.diff
          end,
          set = function(state)
            vim.cmd(state and "diffthis" or "diffoff")
          end,
        }),
        "<leader>ud"
      )
      toggle_key(Snacks.toggle.words(), "<leader>ui")
      toggle_key(Snacks.toggle.indent(), "<leader>uI")

      toggle_key(
        Snacks.toggle({
          name = "Git Signs",
          get = function()
            -- Read gitsigns only when already loaded, so this toggle never loads it.
            local gitsigns_config = package.loaded["gitsigns.config"]
            return gitsigns_config ~= nil and gitsigns_config.config.signcolumn or false
          end,
          set = function(state)
            require("gitsigns").toggle_signs(state)
          end,
        }),
        "<leader>uG"
      )

      toggle_key(Snacks.toggle.option("hlsearch", { off = false, on = true, name = "Search Highlight" }), "<leader>uh")
      if vim.lsp.inlay_hint then
        toggle_key(Snacks.toggle.inlay_hints(), "<leader>uH")
      end

      toggle_key(Snacks.toggle.option("relativenumber", { name = "Relative Number" }), "<leader>ul")
      toggle_key(Snacks.toggle.line_number(), "<leader>uL")
      toggle_key(Snacks.toggle.option("spell", { name = "Spelling" }), "<leader>us")
      toggle_key(Snacks.toggle.scroll(), "<leader>uS")
      toggle_key(
        Snacks.toggle.option("textwidth", { off = 999, on = vim.opt.textwidth:get(), name = "Textwidth Limit" }),
        "<leader>ut"
      )
      toggle_key(Snacks.toggle.treesitter(), "<leader>uT")
      toggle_key(Snacks.toggle.option("wrap", { name = "Wrap" }), "<leader>uw")
      toggle_key(Snacks.toggle.option("list", { name = "Whitespace" }), "<leader>u<Tab>")
      toggle_key(Snacks.toggle.option("ignorecase", { name = "Ignore Case" }), "<leader>uC")

      toggle_key(
        Snacks.toggle.new({
          id = "cursor_guides",
          name = "Cursor Guides",
          get = function()
            return vim.wo.cursorline and vim.wo.cursorcolumn
          end,
          set = function(state)
            vim.wo.cursorline = state
            vim.wo.cursorcolumn = state
          end,
        }),
        "<leader>uX"
      )

      toggle_key(Snacks.toggle.zoom(), "<leader>uz")
      toggle_key(Snacks.toggle.zen(), "<leader>uZ")

      toggle_key(
        Snacks.toggle({
          name = "QuickFix List",
          get = function()
            for _, win in pairs(vim.fn.getwininfo()) do
              if win["quickfix"] == 1 then
                return true
              end
            end
            return false
          end,
          set = function(open)
            if open then
              vim.cmd("copen")
              vim.api.nvim_feedkeys([['"]], "im", false)
            else
              vim.cmd("cclose")
            end
          end,
        }),
        "<leader>uq"
      )

      toggle_key(Snacks.toggle.profiler(), "<leader>Dpp")
      toggle_key(Snacks.toggle.profiler_highlights(), "<leader>Dph")

      local function pick_cmd_result(picker_opts)
        local git_root = Snacks.git.get_root()
        local function finder(opts, ctx)
          return require("snacks.picker.source.proc").proc({
            opts,
            {
              cmd = picker_opts.cmd,
              args = picker_opts.args,
              transform = function(item)
                item.cwd = picker_opts.cwd or git_root
                item.file = item.text
              end,
            },
          }, ctx)
        end

        Snacks.picker.pick({
          source = picker_opts.name,
          finder = finder,
          preview = picker_opts.preview,
          title = picker_opts.title,
        })
      end

      local custom_pickers = {}

      function custom_pickers.git_show()
        pick_cmd_result({
          cmd = "git",
          args = { "diff-tree", "--no-commit-id", "--name-only", "--diff-filter=d", "HEAD", "-r" },
          name = "git_show",
          title = "Git Last Commit",
          preview = "git_show",
        })
      end

      function custom_pickers.git_diff_upstream()
        pick_cmd_result({
          cmd = "git",
          args = { "diff-tree", "--no-commit-id", "--name-only", "--diff-filter=d", "HEAD@{u}..HEAD", "-r" },
          name = "git_diff_upstream",
          title = "Git Branch Changed Files",
          preview = "file",
        })
      end

      map({
        mode = "n",
        lhs = "<leader>g<",
        rhs = custom_pickers.git_show,
        desc = "Snacks (Git): show last commit changes",
      })

      map({
        mode = "n",
        lhs = "<leader>gu",
        rhs = custom_pickers.git_diff_upstream,
        desc = "Snacks (Git): diff - current vs upstream",
      })
    end),
  })
end
