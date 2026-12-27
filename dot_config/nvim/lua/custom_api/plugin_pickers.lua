local plugin_configs = require("custom_api.plugin_configs")

---@class custom_api.plugin_pickers
---Snacks pickers over the plugins packtools knows.
local M = {}

---packtools' rows, sorted by name, with each installed plugin's folder. A missing plugin has no folder.
local function plugins()
  local by_name, order = {}, {}
  for _, plugin in ipairs(vim.pack.get(nil, { info = false })) do
    by_name[plugin.spec.name] = plugin
    order[#order + 1] = plugin.spec.name
  end
  local rows = require("pantry.packtools").actions().list(by_name, order)
  for _, row in ipairs(rows) do
    if row.state == "local" then
      row.dir = row.source
    elseif row.state ~= "missing" and by_name[row.name] then
      row.dir = by_name[row.name].path
    end
  end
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

---Opens an installed plugin's folder.
function M.open()
  local items = {}
  for _, row in ipairs(plugins()) do
    if row.dir and vim.fn.isdirectory(row.dir) == 1 then
      items[#items + 1] = { text = row.name, file = row.dir, dir = true, detail = row.state }
    end
  end
  if #items == 0 then
    vim.notify("No installed plugins", vim.log.levels.WARN)
    return
  end
  Snacks.picker.pick({
    title = "Plugin folders",
    items = items,
    format = format,
    preview = "file",
    confirm = function(picker, item)
      picker:close()
      if item then
        vim.cmd.edit(vim.fn.fnameescape(item.file))
      end
    end,
  })
end

return M
