local keys = {
  semicolon = ";", comma = ",", slash = "/", period = ".", grave_accent_and_tilde = "`",
  open_bracket = "[", close_bracket = "]", backslash = "\\", equal_sign = "=",
  return_or_enter = "Enter", spacebar = "Space", down_arrow = "Down",
}
local targets = {
  open_bracket = "leftSquareBracket", close_bracket = "rightSquareBracket",
  grave_accent_and_tilde = "backtick", return_or_enter = "enter", spacebar = "space",
  equal_sign = "equal", down_arrow = "down",
}
local modifiers = { command = "Cmd", control = "Ctrl" }
local labels = {
  ["quick_terminal.toggle"] = "Rex (Quick Terminal)",
  ["espanso restart"] = "Restart Espanso",
  ["make new window"] = "Dia (New Window)",
  ["--incognito"] = "Brave (Incognito Window)",
  ["set visible"] = "Hide focused app",
  v_accordion = "Vertical accordion",
  h_accordion = "Horizontal accordion",
  ["layout tiles"] = "Tiled layout",
  ["reload-config"] = "Reload AeroSpace",
}

local function label(command)
  for fragment, title in pairs(labels) do
    if command:find(fragment, 1, true) then
      return title
    end
  end
  local app = command:match("^exec%-and%-forget%s+(.*)")
  if app then
    return (app:gsub("^open %-a ", ""):gsub(" %-%-args.*", ""):gsub("\\ ", " "))
  end
  local action = command:match("^[^;]+")
  return (action:gsub("%-%-boundaries%-action wrap%-around%-the%-workspace ", ""):gsub("^%l", string.upper):gsub("%-", " "))
end

local groups = { Applications = 1, Windows = 2, Layouts = 3, Workspaces = 4, System = 5 }
local prefixes = {
  { "Workspaces", "Workspace ", "Move node to workspace " },
  { "Windows", "Focus ", "Move ", "Join ", "Hide ", "Switch Windows" },
  { "Layouts", "Layout ", "Mode resize", "Flatten ", "Fullscreen", "Tiled ", "Vertical ", "Horizontal " },
  { "System", "Clipboard History", "System Settings", "Reload ", "Restart " },
}

local function category(title)
  for _, group in ipairs(prefixes) do
    for i = 2, #group do
      if title:find(group[i], 1, true) == 1 then
        return group[1]
      end
    end
  end
  return "Applications"
end

local directions = { Focus = 0, Move = 4, Join = 8 }
local function rank(row)
  local key = row.detail:match("([^+]+)$")
  if row.kind == "Windows" then
    local offset = directions[row.label:match("^%a+")]
    local position = ("HJKL"):find(key, 1, true)
    if offset and position then
      return offset + position
    end
  elseif row.kind == "Workspaces" and tonumber(key) then
    return tonumber(key) * 2 + (row.label:match("^Move") and 1 or 0)
  end
  return math.huge
end

local function before(a, b)
  if a.kind ~= b.kind then
    return groups[a.kind] < groups[b.kind]
  end
  local left, right = rank(a), rank(b)
  if left ~= right then
    return left < right
  end
  return a.label:lower() < b.label:lower()
end

local function row(id, title, chord)
  local group = category(title)
  return { id = id, label = title, detail = chord, kind = group, keywords = chord .. " " .. group }
end

local function shortcut(item, bindings)
  local source, output = item.from, item.to[1]
  if output.key_code == "vk_none" then
    return
  end
  local prefix = "alt-ctrl-"
  if hs.fnutils.contains(output.modifiers, "left_command") then
    prefix = prefix .. "cmd-"
  end
  if hs.fnutils.contains(output.modifiers, "left_shift") then
    prefix = prefix .. "shift-"
  end
  local id = prefix .. (targets[output.key_code] or output.key_code)
  local command = bindings[id]
  if not command then
    return
  end
  local chord = "Tab+"
  for _, mod in ipairs(source.modifiers.mandatory or {}) do
    chord = chord .. modifiers[mod] .. "+"
  end
  return row(id, label(command), chord .. (keys[source.key_code] or source.key_code:upper()))
end

return function(bindings)
  local config = assert(hs.json.read(os.getenv("HOME") .. "/.config/karabiner/karabiner.json"))
  local profile = hs.fnutils.find(config.profiles, function(p) return p.selected end)
  local rows = { row("mini", "Fantastical (Menu Bar Window)", "Tab+C") }
  for key, command in pairs(require("raycast")) do
    local entry = row(key, command.label, "Tab+" .. key:upper())
    entry.url = "raycast://extensions/" .. command.path
    rows[#rows + 1] = entry
  end
  for _, rule in ipairs(profile.complex_modifications.rules) do
    for _, item in ipairs(rule.manipulators) do
      for _, condition in ipairs(item.conditions or {}) do
        if condition.name == "tab_layer" then
          rows[#rows + 1] = shortcut(item, bindings)
          break
        end
      end
    end
  end
  table.sort(rows, before)
  return rows
end
