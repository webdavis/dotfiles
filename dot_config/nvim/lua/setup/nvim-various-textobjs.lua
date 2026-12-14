return function()
  local various_textobjs = require("various-textobjs")

  various_textobjs.setup({
    keymaps = {
      -- The default set installs right after the first screen, below.
      useDefaults = false,
      -- `iN`/`aN` are mini.ai's "next", and `in`/`an` are Neovim's own grow/shrink
      -- selection. mini.ai's `q` and `b` cover any quote and any bracket, with next and last.
      -- `r` and `R` stay flash's remote and treesitter search.
      disabledDefaults = { "iN", "aN", "in", "an", "iq", "aq", "io", "ao", "r", "R" },
    },
  })

  -- Only these at startup, because the full default set would take keys from other plugins.
  local EARLY_KEYS = {
    { lhs = "im", textobj = "chainMember", scope = "inner" },
    { lhs = "am", textobj = "chainMember", scope = "outer" },
    { lhs = "ik", textobj = "key", scope = "inner" },
    { lhs = "ak", textobj = "key", scope = "outer" },
    { lhs = "id", textobj = "number", scope = "inner" },
    { lhs = "ad", textobj = "number", scope = "outer" },
  }
  for _, early in ipairs(EARLY_KEYS) do
    map({
      mode = { "o", "x" },
      lhs = early.lhs,
      rhs = function()
        various_textobjs[early.textobj](early.scope)
      end,
      desc = ("Various Textobjs: %s %s"):format(early.scope, early.textobj),
    })
  end

  -- Installing the defaults after the first screen leaves other plugins their keys during startup.
  -- `setup` with `useDefaults = true` installs them and replaces the keys above.
  local function install_defaults()
    various_textobjs.setup({ keymaps = { useDefaults = true } })

    map({
      mode = "n",
      lhs = "gx",
      rhs = function()
        various_textobjs.url()

        -- `url()` enters visual mode only when it finds a URL.
        local foundURL = vim.fn.mode() == "v"
        if not foundURL then
          return
        end

        local url = vim.fn.getregion(vim.fn.getpos("."), vim.fn.getpos("v"), { type = "v" })[1]
        vim.ui.open(url)

        vim.cmd.normal({ "v", bang = true })
      end,
      desc = "Various Textobjs: open URL",
    })
  end

  vim.api.nvim_create_autocmd("UIEnter", {
    once = true,
    callback = vim.schedule_wrap(install_defaults),
  })
end
