local height = 60
local overlay = hs.canvas.new({ x = 0, y = 0, w = 300, h = height })
overlay[1] = {
  type = "rectangle",
  action = "strokeAndFill",
  strokeWidth = 1,
  strokeColor = { hex = "#515158" },
  fillColor = { hex = "#19191f", alpha = 0.96 },
  roundedRectRadii = { xRadius = 15, yRadius = 15 },
}
overlay[2] = { type = "text", textSize = 18, textColor = { hex = "#f1f1f5" } }
overlay[3] = {
  type = "rectangle",
  frame = { x = 14, y = 14, w = 32, h = 32 },
  roundedRectRadii = { xRadius = 9, yRadius = 9 },
  strokeWidth = 1,
  strokeColor = { hex = "#ff9db9", alpha = 0.24 },
  fillColor = { hex = "#462334" },
}
overlay[4] = {
  type = "text", text = "!", textSize = 21, textAlignment = "center",
  textColor = { hex = "#ff8cac" }, frame = { x = 14, y = 17, w = 32, h = 28 },
}

local dismiss = hs.timer.delayed.new(1.2, function()
  overlay:hide(0.12)
end)

local function show(message, failed)
  local left = failed and 58 or 20
  local size = overlay:minimumTextSize(2, message)
  local width = left + size.w + 20
  local screen = hs.screen.mainScreen():frame()
  overlay:frame({ x = screen.x + (screen.w - width) / 2, y = screen.y + (screen.h - height) / 2, w = width, h = height })
  overlay[2].frame = { x = left, y = (height - size.h) / 2, w = size.w + 2, h = size.h + 2 }
  overlay[2].text = message
  overlay[3].action = failed and "strokeAndFill" or "skip"
  overlay[4].action = failed and "stroke" or "skip"
  overlay:show()
  dismiss:start(failed and 3 or 1.2)
end

local function feedback(event, success, failure)
  hs.urlevent.bind(event, function(_, params)
    local ok = params.status == "0"
    show(ok and success or failure, not ok)
  end)
end

feedback("espanso-restart", "Espanso restarted", "Espanso restart failed")
feedback("aerospace-reload", "AeroSpace reloaded", "AeroSpace reload failed")
hs.urlevent.bind("resize-width-failed", function() show("Can’t resize horizontally here", true) end)
hs.urlevent.bind("resize-height-failed", function() show("Can’t resize vertically here", true) end)
