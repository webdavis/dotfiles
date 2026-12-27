return function()
  require("catppuccin").setup({
    flavour = "macchiato",
    background = {
      light = "latte",
      dark = "macchiato",
    },
    transparent_background = false,
    lsp_styles = {
      underlines = {
        errors = { "undercurl" },
        hints = { "undercurl" },
        warnings = { "undercurl" },
        information = { "undercurl" },
      },
    },
    -- Each integration is listed by hand; a table entry needs `enabled = true` to count.
    auto_integrations = false,
    integrations = {
      aerial = true,
      alpha = true,
      blink_cmp = { enabled = true, style = "bordered" },
      cmp = true,
      dap = true,
      dap_ui = true,
      dashboard = true,
      flash = true,
      fzf = true,
      gitsigns = true,
      harpoon = true,
      headlines = true,
      illuminate = { enabled = true, lsp = false },
      indent_blankline = { enabled = true },
      leap = true,
      lsp_trouble = true,
      markview = true,
      mason = true,
      mini = true,
      navic = { enabled = true, custom_bg = "lualine" },
      neogit = true,
      neotree = true,
      nvim_surround = true,
      overseer = true,
      notify = true,
      snacks = { enabled = true, indent_scope_color = "lavender" },
    },
    dim_inactive = { enabled = true, shade = "light", percentage = 0.35 },
    custom_highlights = function(colors)
      return {
        PantryStickyContextLit = { fg = colors.peach, bold = true },
        PantryClipboardPaste = { bg = colors.mauve, fg = colors.base },
        KeytoolsKey = { fg = colors.pink },
        KeytoolsGroup = { fg = colors.blue },
        -- The tabline's other files and tabs sit on a raised tab, apart from the bar behind them.
        TabLine = { fg = colors.text, bg = colors.surface0 },
      }
    end,
  })

  -- Older catppuccin ships only `catppuccin`, so load whichever name the runtimepath has.
  local installed = vim.fn.getcompletion("catppuccin", "color")
  local name
  for _, candidate in ipairs({ "catppuccin-nvim", "catppuccin" }) do
    if vim.tbl_contains(installed, candidate) then
      name = candidate
      break
    end
  end

  if not name then
    vim.notify("catppuccin: neither `catppuccin-nvim` nor `catppuccin` is installed", vim.log.levels.WARN)
    return
  end

  local ok, err = pcall(vim.cmd.colorscheme, name)
  if not ok then
    vim.notify(("catppuccin: `%s` failed to load: %s"):format(name, err), vim.log.levels.WARN)
  end
end
