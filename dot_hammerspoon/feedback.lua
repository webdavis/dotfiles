local function feedback(event, success, failure)
  hs.urlevent.bind(event, function(_, params)
    local ok = params.status == "0"
    hs.alert.show(ok and success or failure, {
      fillColor = { hex = "#19191f", alpha = 0.96 },
      strokeColor = { hex = "#515158" },
      strokeWidth = 1,
      radius = 13,
      padding = 14,
      textSize = 17,
      textColor = { hex = ok and "#f1f1f5" or "#ff8cac" },
    }, ok and 1.2 or 3)
  end)
end

feedback("espanso-restart", "Espanso restarted", "Espanso restart failed")
feedback("aerospace-reload", "AeroSpace reloaded", "AeroSpace reload failed")
