local names = { main = "🖥️ Main", broccoli = "🥦 Broccoli", iosle = "📱 iOSLE" }
local height = 64
local overlay = hs.canvas.new({ x = 0, y = 0, w = 240, h = height })
overlay[1] = {
  type = "rectangle",
  action = "strokeAndFill",
  strokeWidth = 1,
  strokeColor = { hex = "#515158" },
  fillColor = { hex = "#19191f", alpha = 0.93 },
  roundedRectRadii = { xRadius = 15, yRadius = 15 },
}
overlay[2] = { type = "text", textSize = 25, textColor = { hex = "#f1f1f5" } }
overlay[3] = {
  type = "rectangle",
  action = "fill",
  fillColor = { hex = "#462334" },
  roundedRectRadii = { xRadius = 7, yRadius = 7 },
}
overlay[4] = { type = "text", textSize = 18, textAlignment = "center", textColor = { hex = "#ff8cac" } }

local dismiss = hs.timer.delayed.new(0.8, function()
  overlay:hide(0.12)
end)

hs.urlevent.bind("workspace", function(_, params)
  if not params.name then
    return
  end
  local number, name = params.name:match("^(%d+):(.+)$")
  local label = names[name] or name or "Workspace"
  local badge = number or params.name
  local text = overlay:minimumTextSize(2, label)
  local digit = overlay:minimumTextSize(4, badge)
  local badgeWidth = math.max(32, digit.w + 12)
  local badgeX = 18 + text.w + 20
  local width = badgeX + badgeWidth + 16
  local screen = hs.screen.mainScreen():frame()
  overlay:frame({ x = screen.x + (screen.w - width) / 2, y = screen.y + (screen.h - height) / 2, w = width, h = height })
  overlay[2].frame = { x = 18, y = (height - text.h) / 2, w = text.w + 2, h = text.h + 2 }
  overlay[2].text = label
  overlay[3].frame = { x = badgeX, y = 16, w = badgeWidth, h = 32 }
  overlay[4].frame = { x = badgeX, y = (height - digit.h) / 2, w = badgeWidth, h = digit.h + 2 }
  overlay[4].text = badge
  overlay:show()
  dismiss:start()
end)

return names
