rex.action({
  name = "enter_copy_mode_and_search",
  title = "Enter Copy Mode and Search",
  run = function()
    rex.client.queue("pane.copy_mode.enter")
    rex.client.queue("pane.copy_mode.search", { direction = "backward" })
  end,
})

rex.mode("resize", { exclusive = true })
rex.bind("resize/h", "pane.resize", { direction = "left" })
rex.bind("resize/j", "pane.resize", { direction = "down" })
rex.bind("resize/k", "pane.resize", { direction = "up" })
rex.bind("resize/l", "pane.resize", { direction = "right" })
rex.bind("resize/shift+h", "pane.resize", { direction = "left", amount = 15 })
rex.bind("resize/shift+j", "pane.resize", { direction = "down", amount = 15 })
rex.bind("resize/shift+k", "pane.resize", { direction = "up", amount = 15 })
rex.bind("resize/shift+l", "pane.resize", { direction = "right", amount = 15 })
rex.bind("resize/=", "pane.balance")
rex.bind("resize/b", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")
rex.bind("resize/escape", "client.mode.exit")

rex.unbind("alt+cmd+enter", "pane.float")
rex.unbind("cmd+f", "client.find.open")
rex.unbind("shift+cmd+enter", "pane.zoom")
rex.unbind("alt+shift+cmd+enter", "pane.minimize_all_floating")
rex.unbind("alt+cmd+m", "pane.minimize_floating")
rex.unbind("shift+cmd+n", "client.window.new")
rex.unbind("cmd+t", "client.tab.new")
rex.unbind("shift+cmd+left", "pane.split.left")
rex.unbind("shift+cmd+up", "pane.split.up")
rex.unbind("shift+cmd+down", "pane.split.down")
rex.unbind("shift+cmd+d", "pane.split.down")
rex.unbind("cmd+end", "client.scroll.bottom")
rex.unbind("alt+shift+cmd+right", "pane.move.right")
rex.unbind("alt+shift+cmd+up", "pane.move.up")
rex.unbind("alt+shift+cmd+down", "pane.move.down")
rex.unbind("alt+shift+cmd+left", "pane.move.left")
rex.unbind("cmd+k", "session.switch")
rex.unbind("cmd+d", "pane.split.right")
rex.unbind("shift+cmd+right", "pane.split.right")
rex.unbind("alt+cmd+[", "client.navigate.back")
rex.unbind("alt+cmd+]", "client.navigate.forward")
rex.unbind("alt+cmd+w", "client.tab.close")
rex.unbind("shift+cmd+w", "client.window.close")
rex.unbind("cmd+/", "client.sidebar.toggle")
rex.unbind("ctrl+tab", "client.tab.next")
rex.unbind("shift+cmd+]", "client.tab.next")
rex.unbind("ctrl+shift+tab", "client.tab.previous")
rex.unbind("shift+cmd+[", "client.tab.previous")
rex.unbind("cmd+w", "client.close")
rex.unbind("shift+cmd+t", "session.undo_close")
rex.unbind("shift+cmd+p", "client.palette.toggle")
rex.unbind("cmd+p", "pane.go_to")
rex.unbind("shift+cmd+u", "client.update.accept")
rex.unbind("cmd+up", "client.prompt.previous")
rex.unbind("cmd+home", "client.scroll.top")
rex.unbind("cmd+pageup", "client.scroll.page_up")
rex.unbind("cmd+pagedown", "client.scroll.page_down")
rex.unbind("cmd+y", "client.quick_look")
rex.unbind("cmd+down", "client.prompt.next")
rex.unbind("cmd+.", "client.sidebar.activity.toggle")
rex.unbind("shift+cmd+.", "client.notice.dismiss")
rex.unbind("cmd+n", "session.new")
rex.unbind("shift+cmd+=", "client.font.increase")
rex.unbind("ctrl+cmd+f", "client.window.fullscreen.toggle")

rex.action({
  name = "smart_paste",
  title = "Paste (raw text in omp)",
  run = function(ctx)
    local found, process = pcall(rex.block.call, "com.superlogical.terminal", "process", { block_id = ctx.block_id })
    local program = found and process.foreground and process.foreground.name
    if program == "omp" then
      rex.client.queue("pane.send_key", { key = "ctrl+shift+v" })
    else
      rex.client.queue("pane.paste")
    end
  end,
})

local sesh = "/opt/homebrew/bin/sesh"
local rex_folder = os.getenv("HOME")
  .. "/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS"
local sesh_path = "/opt/homebrew/bin:/usr/bin:/bin:" .. rex_folder

local function sesh_popup(ctx, args, bounds)
  local opened, failure = rex.session.new_layer({
    bounds = bounds,
    focus = true,
    layout = rex.layout.block({
      flavor = "com.superlogical.terminal.shell",
      options = {
        command = {
          "/usr/bin/env",
          "PATH=" .. sesh_path,
          "SESH_REX_CLIENT=" .. (ctx.client_id or ""),
          sesh,
          unpack(args),
        },
        shell = "none",
      },
    }),
  })
  if opened == nil then
    error(failure, 0)
  end
end

rex.action({
  name = "sesh_pick",
  title = "Sesh Picker",
  run = function(ctx)
    sesh_popup(ctx, { "picker" }, { 0.1, 0.1, 0.8, 0.8 })
  end,
})

local function sesh_output(ctx, args)
  local result = rex.exec({ sesh, unpack(args) }, {
    env = {
      HOME = os.getenv("HOME"),
      PATH = sesh_path,
      REX_BLOCK = ctx.block_id or "rex",
      SESH_REX_CLIENT = ctx.client_id or "",
    },
    timeout = 10,
  })
  if result == nil or not result.ok then
    error(result and result.stderr or ("sesh " .. args[1] .. " failed"), 0)
  end
  return result.stdout
end

rex.action({
  name = "sesh_url",
  title = "Sesh Open URLs",
  run = function(ctx)
    if sesh_output(ctx, { "url", "--list", "--history", "2000" }):match("^%s*$") then
      error("No URLs in this pane", 0)
    end
    sesh_popup(ctx, { "url", "--history", "2000" }, { 0.25, 0.1, 0.5, 0.8 })
  end,
})

local function move_session(step)
  return function(ctx)
    local result, err = rex.call("session.list", {})
    if not result then
      error(err, 0)
    end
    local sessions = result.sessions
    for i, session in ipairs(sessions) do
      if session.session_id == ctx.session_id then
        if not sessions[i + step] then
          return
        end
        local before = sessions[step < 0 and i - 1 or i + 2]
        local moved, failure = rex.call("session.move", {
          session_id = ctx.session_id,
          before_session_id = before and before.session_id,
        })
        if not moved then
          error(failure, 0)
        end
        return
      end
    end
  end
end

rex.action({ name = "move_session_back", title = "Move Session Backward", run = move_session(-1) })
rex.action({ name = "move_session_forward", title = "Move Session Forward", run = move_session(1) })

local prefix = "ctrl+d>"

-- Each row: action, prefix key(s), direct key(s), arguments.
-- A key cell is one string or a list of strings; nil leaves that side unbound.
local keys = {
  { "pane.send_key", "ctrl+d", nil, { key = "ctrl+d" } },

  { "client.tab.next", "n", "cmd+n" },
  { "client.tab.previous", "p", "cmd+p" },
  { "client.tab.move", "shift+n", "shift+cmd+n", { direction = "forward" } },
  { "client.tab.move", "shift+p", "shift+cmd+p", { direction = "backward" } },
  { "client.tab.new", "c", "shift+cmd+;" },
  { "client.tab.rename", ",", "shift+cmd+," },
  { "client.tab.close", "shift+x", "shift+cmd+w" },

  { "session.next", "shift+0", "shift+cmd+0" },
  { "session.previous", "shift+9", "shift+cmd+9" },
  { "move_session_back", "ctrl+9", "ctrl+cmd+9" },
  { "move_session_forward", "ctrl+0", "ctrl+cmd+0" },
  { "session.new", "shift+c", "ctrl+cmd+;" },
  { "session.new.on_host", "alt+;", "alt+cmd+;" },
  { "session.rename", "ctrl+,", "ctrl+cmd+," },
  { "session.close", "ctrl+x", "ctrl+cmd+w" },
  { "session.undo_close", "shift+z", "ctrl+cmd+z" },
  { "session.switch", "ctrl+s", "ctrl+cmd+s" },
  { "sesh_pick", "s", "cmd+s" },
  { "sesh_url", "u", "cmd+u" },

  { "pane.split", "h", "shift+cmd+h", { direction = "left" } },
  { "pane.split", { "j", "shift+'" }, "shift+cmd+j", { direction = "down" } },
  { "pane.split", "k", "shift+cmd+k", { direction = "up" } },
  { "pane.split", { "l", "shift+5" }, "shift+cmd+l", { direction = "right" } },
  { "pane.split.auto", ";", "cmd+;" },
  { "pane.move", "shift+h", "ctrl+cmd+h", { direction = "left" } },
  { "pane.move", "shift+j", "ctrl+cmd+j", { direction = "down" } },
  { "pane.move", "shift+k", "ctrl+cmd+k", { direction = "up" } },
  { "pane.move", "shift+l", "ctrl+cmd+l", { direction = "right" } },
  { "pane.move.left", nil },
  { "pane.move.right", nil },
  { "pane.move.up", nil },
  { "pane.move.down", nil },
  { "pane.move_to_tab", "shift+m", "shift+cmd+m" },
  { "pane.move_to_new_tab", "m", "cmd+m" },
  { "pane.rename", "shift+,", "ctrl+shift+," },
  { "pane.close", "x", "cmd+w" },
  { "pane.zoom", "=", "shift+cmd+=" },
  { "pane.float", "shift+f", "shift+cmd+f" },
  { "pane.new_floating", "f", "cmd+f" },
  { "pane.minimize_floating", "space", "shift+cmd+space" },
  { "pane.minimize_all_floating", "ctrl+space", "ctrl+cmd+space" },
  { "pane.view_activity", ".", "cmd+." },
  { "pane.go_to", "a", "cmd+j" },
  { "pane.copy_mode.enter", "[", "cmd+[" },
  { "enter_copy_mode_and_search", "/", "cmd+/" },
  { "client.mode.enter", "r", "cmd+r", { name = "resize" } },

  { "client.scroll.lines", nil, "cmd+e", { count = 3 } },
  { "client.scroll.lines", nil, "cmd+y", { count = -3 } },
  { "client.scroll.page_down", nil, "shift+cmd+e" },
  { "client.scroll.page_up", nil, "shift+cmd+y" },
  { "client.scroll.bottom", "ctrl+e", "ctrl+cmd+e" },
  { "client.scroll.top", "ctrl+y", "ctrl+cmd+y" },
  { "client.prompt.previous", "ctrl+p", "ctrl+cmd+p" },
  { "client.prompt.next", "ctrl+n", "ctrl+cmd+n" },
  { "client.navigate.back", nil, "cmd+o" },
  { "client.navigate.forward", nil, "cmd+i" },

  { "client.sidebar.toggle", "b", "cmd+b" },
  { "client.sidebar.activity.toggle", "shift+.", "shift+cmd+." },
  { "client.notice.dismiss", "d", "cmd+d" },
  { "client.palette.toggle", "shift+;", "cmd+k" },
  { "client.quick_terminal.toggle", nil },
  { "client.key_hints.show", "shift+/", "shift+cmd+/" },
  { "client.config.reload", "shift+r", "shift+cmd+r" },
  { "client.quick_look", "alt+l", "alt+cmd+l" },
  { "client.update.install", "ctrl+u", "ctrl+cmd+u" },
  { "smart_paste", "v", "cmd+v" },
}

for index = 1, 9 do
  keys[#keys + 1] = { "client.tab.goto", tostring(index), nil, { index = index } }
end

local function each_key(cell, apply)
  if type(cell) == "string" then
    apply(cell)
  elseif cell then
    for _, key in ipairs(cell) do
      apply(key)
    end
  end
end

local function signature(action, args)
  local parts = { action }
  for name, value in pairs(args or {}) do
    parts[#parts + 1] = name .. "=" .. tostring(value)
  end
  table.sort(parts)
  return table.concat(parts, " ")
end

local claimed = {}
local function claim(key, action, args)
  local current = signature(action, args)
  if claimed[key] and claimed[key] ~= current then
    print("keys: " .. key .. " is claimed by both " .. claimed[key] .. " and " .. current)
  end
  claimed[key] = current
end

for _, row in ipairs(keys) do
  local action, prefixed, direct, args = row[1], row[2], row[3], row[4]
  each_key(prefixed, function(key)
    claim(prefix .. key, action, args)
    rex.bind(prefix .. key, action, args)
  end)
  each_key(direct, function(key)
    claim(key, action, args)
    rex.bind(key, action, args)
  end)
end

local omp = "/opt/homebrew/bin/omp"
local omp_flags = {
  ["--profile"] = { "keep", values = 1 },
  ["--plugin-dir"] = { "keep", values = 1 },
  ["--config"] = { "keep", values = 1 },
  ["--skills"] = { "keep", values = 1 },
  ["--model"] = { "keep", values = 1 },
  ["--thinking"] = { "keep", values = 1 },
  ["--resume"] = { "drop", values = "optional" },
  ["-r"] = { "drop", values = "optional" },
  ["--continue"] = "drop",
  ["-c"] = "drop",
}
rex.set("resume.trust.omp", {
  command = { omp, "--restore", rex.match.under("~/.omp") },
  flags = omp_flags,
})
rex.set("resume.trust.omp_new", { command = { omp }, flags = omp_flags })

local pwe_loaded, pwe = pcall(require, "pwe")
if pwe_loaded then
  pwe.setup({ send_after = "ctrl+d", paste_keys = { "cmd+v", "ctrl+d>v" } })
else
  print("pwe: its pane keys were not loaded: " .. tostring(pwe))
end
