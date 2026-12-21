local raycast = "com.raycast.macos"
local active, previous

local function toggle(event, command)
  hs.urlevent.bind(event, function()
    local app = hs.application.frontmostApplication()
    if app:bundleID() ~= raycast then
      previous = app
    elseif active == event and previous and previous:activate() then
      active = nil
      return
    end
    active = event
    hs.urlevent.openURL("raycast://extensions/" .. command)
  end)
end

toggle("keepassxc-search", "pabroux/keepassxc/search")
toggle("clipboard-history", "raycast/clipboard-history/clipboard-history")
toggle("switch-windows", "raycast/navigation/switch-windows")

return hs.application.watcher.new(function(_, event, app)
  if event == hs.application.watcher.deactivated and app:bundleID() == raycast then
    active = nil
  end
end):start()
