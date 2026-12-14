-- pantry.nvim carries packtools, so it is added before the plugin list and set up first.
-- ui2 then shows and records the messages other plugins print while they start.
vim.pack.add(
  { { src = "https://github.com/webdavis/pantry.nvim", version = "d1ac5cf855b1a1372c4a9eaa7afc37b7c3b41d84" } },
  { confirm = false }
)

require("pantry").setup({
  messages = { keys = { ["<leader>nh"] = "history" } },
  rsi = {},
  jumps = {},
  markdown = {},
  linelimit = {},
  focus = {},
  ["sticky-context"] = { heights = { json = 6, yaml = 6 } },
  yamlect = { trusted_folders = { "~/workspaces/Ivy/webdavis" } },
  autosave = {
    mode = "off",
    skip = {
      "gitcommit",
      "NvimTree",
      "Outline",
      "alpha",
      "dashboard",
      "lazygit",
      "neo-tree",
      "oil",
      "prompt",
      "toggleterm",
      "harpoon",
    },
    -- A write to a claudecode.nvim proposed-edit buffer accepts the edit.
    condition = function(buf)
      return vim.b[buf].claudecode_diff_tab_name == nil
    end,
  },
  packtools = { plugins = require("plugins") },
  keytools = require("setup.keytools"),
})

vim.keymap.set("n", "<leader>ux", function()
  require("pantry.focus").toggle()
end, { desc = "Toggle focus on the code around the cursor" })
require("pantry.keytools").toggle("<leader>ux", require("pantry.focus").is_enabled)
vim.keymap.set("n", "<leader>uv", function()
  local autosave = require("pantry.autosave")
  autosave.toggle()
  vim.notify("Autosave is " .. (autosave.is_enabled() and "on" or "off"))
end, { desc = "Toggle Autosave" })
require("pantry.keytools").toggle("<leader>uv", require("pantry.autosave").is_enabled)
