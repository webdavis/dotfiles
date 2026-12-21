local raycast = "com.raycast.macos"
local active, previous

local M = {
  commands = {
    p = { label = "KeePassXC (Search)", path = "pabroux/keepassxc/search" },
    y = { label = "Clipboard History", path = "raycast/clipboard-history/clipboard-history" },
    ["/"] = { label = "Switch Windows", path = "raycast/navigation/switch-windows" },
  },
}

function M.toggle(key, app)
  if app:bundleID() ~= raycast then
    previous = app
  elseif active == key and previous and previous:activate() then
    active = nil
    return
  end
  active = key
  hs.urlevent.openURL("raycast://extensions/" .. M.commands[key].path)
end

for key in pairs(M.commands) do
  local mods = { "cmd", "ctrl", "alt" }
  if key ~= "/" then mods[4] = "shift" end
  hs.hotkey.bind(mods, key, function()
    M.toggle(key, hs.application.frontmostApplication())
  end)
end

M.watcher = hs.application.watcher.new(function(_, event, app)
  if event == hs.application.watcher.deactivated and app:bundleID() == raycast then
    active = nil
  end
end):start()

return M
