vim.loader.enable()
require("config.packlock")

-- `PROFILE=1 nvim` profiles startup.
if vim.env.PROFILE then
  vim.cmd.packadd({ "snacks.nvim", bang = true })
  require("snacks.profiler").startup({
    startup = {
      event = "VimEnter",
    },
  })
end

-- Runs before config.options sets the leader, so require only the module that exports `map`.
_G.map = require("custom_api.keymap").map

-- Neovim's own plugins this config never uses.
vim.g.loaded_gzip = 1
vim.g.loaded_tarPlugin = 1
vim.g.loaded_nvim_zip_plugin = 1
vim.g.loaded_tutor_mode_plugin = 1

require("config.options")
require("config.keymaps")
require("config.autocmds")

require("setup.early")
require("setup.pantry")
