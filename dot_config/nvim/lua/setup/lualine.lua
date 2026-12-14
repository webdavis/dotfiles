return function()
  require("lualine").setup({
    opts = {
      options = {
        theme = "auto",
        globalstatus = true,
        component_separators = { left = "", right = "" },
        section_separators = { left = "", right = "" },
        disabled_filetypes = { statusline = { "snacks_dashboard" } },
      },
      sections = {
        lualine_a = { "mode" },
        lualine_b = {
          -- The linked worktree's folder name, shown only inside a linked worktree.
          {
            function()
              return require("custom_api.worktree").name()
            end,
            icon = "󰙅",
            cond = function()
              return require("custom_api.worktree").name() ~= nil
            end,
          },
          "branch",
          "diff",
        },
        lualine_c = {
          {
            "filename",
            path = 1,
            newfile_status = true,
            symbols = { modified = "●", readonly = "", unnamed = "[no name]" },
          },
          { "diagnostics", sources = { "nvim_diagnostic" } },
        },
        lualine_x = {
          {
            function()
              return require("custom_api.overseer_status").render()
            end,
            cond = function()
              return not require("custom_api.overseer_status").is_idle()
            end,
          },
          -- A Claude Code session connected to this Neovim through claudecode.nvim (`--ide`).
          {
            function()
              return "claude"
            end,
            icon = "󰚩",
            cond = function()
              return package.loaded.claudecode ~= nil and require("claudecode").is_claude_connected()
            end,
          },
          {
            function()
              return "recording @" .. vim.fn.reg_recording()
            end,
            cond = function()
              return vim.fn.reg_recording() ~= ""
            end,
          },
          {
            function()
              local names = {}
              for _, client in ipairs(vim.lsp.get_clients({ bufnr = 0 })) do
                table.insert(names, client.name)
              end
              return table.concat(names, " ")
            end,
            icon = "",
            cond = function()
              return #vim.lsp.get_clients({ bufnr = 0 }) > 0
            end,
          },
          "searchcount",
          "filetype",
        },
        lualine_y = { "progress" },
        lualine_z = { "location" },
      },
      tabline = {
        lualine_a = {
          {
            "buffers",
            mode = 2,
            use_mode_colors = true,
            buffers_color = { inactive = "TabLine" },
            symbols = { modified = " ●", alternate_file = "", directory = "" },
            filetype_names = {
              checkhealth = "Health",
              ["nvim-pack"] = "Plugins",
              mason = "Mason",
              oil = "Oil",
              snacks_dashboard = "Dashboard",
              snacks_picker_list = "Explorer",
            },
          },
        },
        lualine_z = {
          {
            "tabs",
            mode = 1,
            tabs_color = { inactive = "TabLine" },
            cond = function()
              return #vim.api.nvim_list_tabpages() > 1
            end,
          },
        },
      },
      extensions = {
        "aerial",
        "fugitive",
        "man",
        "mason",
        "nvim-dap-ui",
        "oil",
        "overseer",
        "quickfix",
        "trouble",
      },
    },
  })
end
