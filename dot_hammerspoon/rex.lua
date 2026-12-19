local function title(binding)
  local action, keys = binding.action, binding.keys
  if binding.source:find("pwe/last_pane", 1, true) then
    return "PWE · Last pane"
  end
  if action == "client.key.forward" and binding.source:find("pwe/navigate", 1, true) then
    local direction = { h = "left", j = "down", k = "up", l = "right" }
    return "PWE · Focus " .. direction[keys[1]:sub(-1)]
  end
  if action == "com.superlogical.terminal.write" then
    return "Terminal · Send " .. keys[#keys]
  end
  local name = action:gsub("^client%.", ""):gsub("[._]", " "):gsub("^%l", string.upper)
  local args = binding.args or {}
  for _, field in ipairs({ "direction", "amount", "index", "name", "key" }) do
    if args[field] then
      name = name .. " " .. args[field]
    end
  end
  return binding.mode and (binding.mode .. " mode · " .. name) or name
end

return function(bindings)
  local rows, byTitle = {}, {}
  for _, binding in ipairs(bindings) do
    local name = title(binding)
    local row = byTitle[name]
    if not row then
      row = { kind = "Rex", label = name, prefix = "", detail = "", keywords = binding.action }
      byTitle[name] = row
      rows[#rows + 1] = row
    end
    local keys = binding.keys
    local prefixed = keys[1] == "ctrl+d" and #keys > 1
    local column = prefixed and "prefix" or "detail"
    local chord = table.concat(keys, " → ", prefixed and 2 or 1)
    row[column] = row[column] == "" and chord or row[column] .. "  /  " .. chord
    row.keywords = row.keywords .. " " .. table.concat(keys, " ")
  end
  table.sort(rows, function(a, b) return a.label:lower() < b.label:lower() end)
  return rows
end
