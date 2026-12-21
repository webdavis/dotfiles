require("hs.ipc")
local aerospace = require("aerospace")
local workspaceNames = require("workspace")
require("resize")
require("feedback")
local raycast = require("raycast")
local shortcuts = require("shortcuts")
local rexRows = require("rex")

if not hs.autoLaunch() then
  hs.autoLaunch(true)
end

local loading, rows, previousApp, rexTask
local bridge = hs.webview.usercontent.new("shortcuts")

local function frame()
  local screen = hs.screen.mainScreen():frame()
  local w, h = math.min(1080, screen.w - 32), math.min(620, screen.h - 32)
  return { x = screen.x + (screen.w - w) / 2, y = screen.y + (screen.h - h) / 2, w = w, h = h }
end

local panel = hs.webview.new(frame(), {}, bridge)
  :windowStyle({ borderless = true })
  :level(hs.canvas.windowLevels.floating)
  :transparent(true)
  :allowTextEntry(true)

local function present()
  hs.application.applicationForPID(hs.processInfo.processID):activate()
  panel:frame(frame()):show()
end

local function close(restoreFocus)
  if loading then
    loading:setCallback(nil):terminate()
    loading = nil
  end
  if rexTask then
    rexTask:setCallback(nil):terminate()
    rexTask = nil
  end
  local app = previousApp
  previousApp = nil
  panel:hide()
  panel:evaluateJavaScript("resetDashboard()")
  if restoreFocus and app then
    app:activate()
  end
end

panel:windowCallback(function(event, _, focused)
  if event == "focusChange" and not focused and previousApp then
    close(false)
  end
end)

local function loadRex()
  local rex = os.getenv("HOME") .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
  local function unavailable()
    panel:evaluateJavaScript("showRex(null)")
  end
  if rexTask then
    return
  end
  rexTask = hs.task.new(rex, function(code, output)
    rexTask = nil
    if code ~= 0 then
      unavailable()
      return
    end
    local data = hs.json.decode(output)
    panel:evaluateJavaScript("showRex(" .. hs.json.encode(rexRows(data.bindings)) .. ")")
  end, { "--autostart=false", "keymap", "--json" })
  if not rexTask or not rexTask:start() then
    rexTask = nil
    unavailable()
  end
end

bridge:setCallback(function(message)
  if message.body == "rex" then
    loadRex()
    return
  end
  local row = rows[message.body]
  local app = previousApp
  close(true)
  if row and row.id == "mini" then
    hs.urlevent.openURL("x-fantastical-mini://show/mini")
  elseif row and raycast.commands[row.id] then
    raycast.toggle(row.id, app)
  elseif row then
    aerospace({ "trigger-binding", "--mode", "main", row.id }, function(code, _, err)
      if code ~= 0 then
        hs.alert.show(err)
      end
    end):start()
  end
end)

local function render(result)
  local changed = not rows or #rows ~= #result
  for i, row in ipairs(result) do
    if row.kind == "Workspaces" then
      row.label = row.label:gsub("(%d+):(.+)$", function(number, name)
        return number .. " · " .. (workspaceNames[name] or name)
      end)
    end
    local old = rows and rows[i]
    changed = changed or old.id ~= row.id or old.label ~= row.label or old.detail ~= row.detail
  end
  if not changed then return end
  rows = result
  local file = assert(io.open(hs.configdir .. "/shortcuts.html"))
  local html = file:read("*a")
  file:close()
  panel:html((html:gsub("%[/%*rows%*/%]", function()
    return (hs.json.encode(rows):gsub("<", "\\u003c"))
  end)))
end

local function refresh(code, output, err)
  loading = nil
  local ok, failure = pcall(function()
    if code ~= 0 then error(err, 0) end
    render(shortcuts(hs.json.decode(output)))
  end)
  if not ok and previousApp then
    hs.alert.show(failure)
    if not rows then previousApp = nil end
  elseif previousApp and not panel:isVisible() then
    present()
  end
end

local function load()
  if loading then return end
  loading = aerospace({ "config", "--get", "mode.main.binding", "--json" }, refresh)
  loading:start()
end

load()
hs.hotkey.bind({ "cmd", "ctrl", "alt", "shift" }, "i", function()
  if previousApp then
    close(true)
    return
  end
  previousApp = hs.application.frontmostApplication()
  if rows then present() end
  load()
end)

shortcutWatcher = hs.pathwatcher.new(hs.configdir, function(paths)
  for _, path in ipairs(paths) do
    if path:match("%.lua$") or path:match("/shortcuts%.html$") then
      hs.reload()
      return
    end
  end
end):start()
