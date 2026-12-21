require("hs.ipc")
local aerospace = require("aerospace")
local workspaceNames = require("workspace")
require("resize")
require("feedback")
require("raycast")
local shortcuts = require("shortcuts")
local rexRows = require("rex")

if not hs.autoLaunch() then
  hs.autoLaunch(true)
end

local panel, loading, rows, previousApp
local bridge = hs.webview.usercontent.new("shortcuts")

local function close(restoreFocus)
  if loading then
    loading:setCallback(nil):terminate()
    loading = nil
  end
  if panel then
    local old = panel
    panel = nil
    old:delete()
    if restoreFocus and previousApp then
      previousApp:activate()
    end
    previousApp = nil
  end
end

local function loadRex(view)
  local rex = os.getenv("HOME") .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
  local function unavailable()
    view:evaluateJavaScript("showRex(null)")
  end
  local task = hs.task.new(rex, function(code, output)
    if view ~= panel then
      return
    end
    if code ~= 0 then
      unavailable()
      return
    end
    local data = hs.json.decode(output)
    view:evaluateJavaScript("showRex(" .. hs.json.encode(rexRows(data.bindings)) .. ")")
  end, { "--autostart=false", "keymap", "--json" })
  if not task or not task:start() then
    unavailable()
  end
end

bridge:setCallback(function(message)
  if message.body == "rex" then
    loadRex(panel)
    return
  end
  local row = rows[message.body]
  close(true)
  if row and row.id == "mini" then
    hs.urlevent.openURL("x-fantastical-mini://show/mini")
  elseif row then
    aerospace({ "trigger-binding", "--mode", "main", row.id }, function(code, _, err)
      if code ~= 0 then
        hs.alert.show(err)
      end
    end):start()
  end
end)

local function show(code, output, err)
  if not loading then
    return
  end
  loading = nil
  if code ~= 0 then
    hs.alert.show(err)
    return
  end
  local ok, result = pcall(function()
    return shortcuts(hs.json.decode(output))
  end)
  if not ok then
    hs.alert.show(result)
    return
  end
  rows = result
  for _, row in ipairs(rows) do
    if row.kind == "Workspaces" then
      row.label = row.label:gsub("(%d+):(.+)$", function(number, name)
        return number .. " · " .. (workspaceNames[name] or name)
      end)
    end
  end
  local file = assert(io.open(hs.configdir .. "/shortcuts.html"))
  local html = file:read("*a")
  file:close()
  local screen = hs.screen.mainScreen():frame()
  local w, h = math.min(1080, screen.w - 32), math.min(620, screen.h - 32)
  local frame = { x = screen.x + (screen.w - w) / 2, y = screen.y + (screen.h - h) / 2, w = w, h = h }
  panel = hs.webview.new(frame, {}, bridge)
    :windowStyle({ borderless = true })
    :level(hs.canvas.windowLevels.floating)
    :transparent(true)
    :allowTextEntry(true)
    :windowCallback(function(event, view, focused)
      if event == "focusChange" and not focused and view == panel then
        close(false)
      end
    end)
  panel:html((html:gsub("%[/%*rows%*/%]", function()
    return (hs.json.encode(rows):gsub("<", "\\u003c"))
  end)))
  previousApp = hs.application.frontmostApplication()
  hs.application.applicationForPID(hs.processInfo.processID):activate()
  panel:show()
end

hs.urlevent.bind("tab-shortcuts", function()
  if panel or loading then
    close(true)
    return
  end
  loading = aerospace({ "config", "--get", "mode.main.binding", "--json" }, show)
  loading:start()
end)

shortcutWatcher = hs.pathwatcher.new(hs.configdir, function(paths)
  for _, path in ipairs(paths) do
    if path:match("%.lua$") then
      hs.reload()
      return
    end
  end
end):start()
