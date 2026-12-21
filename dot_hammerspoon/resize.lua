local width = 493
local bar = hs.webview.new({ x = 0, y = 0, w = width, h = 46 })
  :windowStyle({ borderless = true, nonactivating = true })
  :level(hs.canvas.windowLevels.floating)
  :transparent(true)
  :allowTextEntry(false)

bar:html([[
<!doctype html>
<meta charset="utf-8">
<style>
  body { margin:0; color:#f1f1f5; font:14px -apple-system,system-ui; user-select:none }
  article {
    display:flex; align-items:center; justify-content:space-between; height:46px;
    box-sizing:border-box; padding:0 18px 0 10px; border-radius:13px;
    background:#19191ff5; border:1px solid #515158;
  }
  b {
    display:flex; align-items:center; justify-content:center; gap:6px;
    width:83px; height:28px; border-radius:6px; font-size:13px; font-weight:600; letter-spacing:.05px;
    background:radial-gradient(ellipse at 25% 0%,#ffffff1a,transparent 68%),linear-gradient(#ffffff0b,transparent 58%,#ff719509),#462334;
    box-shadow:inset 0 0 0 1px #ff9db93c,inset 0 1px 0 #ffffff47,inset 0 -1px 1px #ffaace19,0 1px 3px #0006;
    text-shadow:0 1px 1px #220514;
  }
  article > span { font-size:13px }
  svg, kbd { color:#ff8cac }
  kbd { font:14px Menlo,monospace; margin-right:6px }
</style>
<article>
  <b><svg width="15" height="15" viewBox="0 0 16 16" fill="none" stroke="currentColor" stroke-width="1.55" stroke-linecap="round" stroke-linejoin="round">
    <path d="M3 9v4h4M9 3h4v4M3 13l10-10"/>
  </svg>Resize</b>
  <span><kbd>H/J/K/L</kbd>Change size</span>
  <span><kbd>B</kbd>Balance windows</span>
  <span><kbd>Esc</kbd>Exit</span>
</article>
]])

local subscription, retry
local function subscribe()
  local buffer = ""
  local function receive(task, output)
    if not task then return false end
    buffer = buffer .. output
    local mode
    for line in buffer:gmatch("([^\n]+)\n") do
      mode = hs.json.decode(line).mode
    end
    buffer = buffer:match("[^\n]*$")
    if mode == "resize" then
      local screen = hs.screen.mainScreen():frame()
      bar:frame({ x = screen.x + (screen.w - width) / 2, y = screen.y + screen.h - 70, w = width, h = 46 })
      bar:show()
    elseif mode then
      bar:hide()
    end
    return true
  end

  local function disconnected()
    bar:hide()
    retry:start()
  end
  subscription = hs.task.new("/opt/homebrew/bin/aerospace", disconnected, receive, { "subscribe", "mode-changed" })
  if not subscription or not subscription:start() then disconnected() end
end

retry = hs.timer.delayed.new(3, subscribe)
subscribe()
hs.shutdownCallback = function()
  retry:stop()
  if subscription then subscription:setCallback(nil):terminate() end
end
