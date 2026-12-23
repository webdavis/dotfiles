-- pantry.nvim carries packtools, so it is added before the plugin list and set up first.
-- ui2 then shows and records the messages other plugins print while they start.
vim.pack.add(
  { { src = "https://github.com/webdavis/pantry.nvim", version = "119aea71fd472ee52991c2ef085e97aaf9d9f20f" } },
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
  ansible = {
    trusted_folders = { "~/workspaces/Ivy/webdavis/homelab" },
    keys = {
      ["<leader>ar"] = "run",
      ["<leader>ad"] = "dry-run",
      ["<leader>al"] = "run-last",
      ["<leader>av"] = "view",
      ["<leader>ah"] = "runs",
      ["<leader>ax"] = "stop",
      ["<leader>ao"] = "options",
      ["<leader>at"] = "task",
      ["<leader>af"] = "failures",
      ["<leader>au"] = "uses",
      ["<leader>ai"] = "outline",
      ["<leader>as"] = "hosts",
      ["<leader>ae"] = "evaluate",
      ["<leader>ap"] = "preview",
    },
  },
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
  packtools = { plugins = dofile(vim.fn.stdpath("config") .. "/lua/plugins.lua") },
  helptools = { sidebar = { command = true, key = "<leader>so" } },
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
