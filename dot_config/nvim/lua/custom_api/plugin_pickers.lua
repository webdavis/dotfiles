local plugin_configs = require("custom_api.plugin_configs")

---@class custom_api.plugin_pickers
---Snacks pickers over the plugins packtools knows.
local M = {}

---packtools' rows, sorted by name.
local function plugins()
  local by_name, order = {}, {}
  for _, plugin in ipairs(vim.pack.get(nil, { info = false })) do
    by_name[plugin.spec.name] = plugin
    order[#order + 1] = plugin.spec.name
  end
  local rows = require("pantry.packtools").actions().list(by_name, order)
  table.sort(rows, function(a, b)
    return a.name:lower() < b.name:lower()
  end)
  return rows
end

local function format(item)
  return { { item.text }, { " " }, { item.detail, "SnacksPickerComment" } }
end

---Jumps to a plugin's setup, or to its entry in the plugin list when it has no setup file.
function M.config()
  local config_dir = vim.fn.stdpath("config")
  local list_file = vim.fs.joinpath(config_dir, "lua", "plugins.lua")
  local configs = plugin_configs.configs(list_file)
  local items = {}
  for _, row in ipairs(plugins()) do
    -- A plugin outside the list, as pantry.nvim is, keeps its setup in the file named after it.
    local own = plugin_configs.setup_file((row.name:gsub("%.nvim$", "")))
    local place = configs[row.name] or (own and { file = own, row = 1, col = 0 })
    if place then
      local where = vim.fs.relpath(config_dir, place.file) or place.file
      items[#items + 1] = {
        text = row.name,
        file = place.file,
        pos = { place.row, place.col },
        detail = place.row > 1 and where .. ":" .. place.row or where,
      }
    end
  end
  if #items == 0 then
    vim.notify("No plugin configuration found in " .. list_file, vim.log.levels.WARN)
    return
  end
  Snacks.picker.pick({ title = "Plugin configuration", items = items, format = format, preview = "file" })
end

return M
