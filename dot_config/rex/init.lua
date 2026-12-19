rex.bind("ctrl+d>ctrl+d", "pane.send_key", { key = "ctrl+d" })

rex.bind("ctrl+d>1", "client.tab.goto", { index = 1 })
rex.bind("ctrl+d>2", "client.tab.goto", { index = 2 })
rex.bind("ctrl+d>3", "client.tab.goto", { index = 3 })
rex.bind("ctrl+d>4", "client.tab.goto", { index = 4 })
rex.bind("ctrl+d>5", "client.tab.goto", { index = 5 })
rex.bind("ctrl+d>6", "client.tab.goto", { index = 6 })
rex.bind("ctrl+d>7", "client.tab.goto", { index = 7 })
rex.bind("ctrl+d>8", "client.tab.goto", { index = 8 })
rex.bind("ctrl+d>9", "client.tab.goto", { index = 9 })
rex.bind("ctrl+d>n", "client.tab.next")
rex.bind("ctrl+d>p", "client.tab.previous")
rex.bind("ctrl+d>shift+n", "client.tab.move", { direction = "forward" })
rex.bind("ctrl+d>shift+p", "client.tab.move", { direction = "backward" })
rex.bind("ctrl+d>alt+n", "client.tab.rename")
rex.bind("ctrl+d>,", "client.tab.rename")
rex.bind("ctrl+d>c", "client.tab.new")

rex.bind("ctrl+d>shift+0", "session.next")
rex.bind("ctrl+d>shift+9", "session.previous")
rex.bind("ctrl+d>alt+[", "session.rename")
rex.bind("ctrl+d>ctrl+,", "session.rename")
rex.bind("ctrl+d>shift+c", "session.new")

rex.bind("ctrl+d>shift+h", "pane.move", { direction = "left" })
rex.bind("ctrl+d>shift+j", "pane.move", { direction = "down" })
rex.bind("ctrl+d>shift+k", "pane.move", { direction = "up" })
rex.bind("ctrl+d>shift+l", "pane.move", { direction = "right" })
rex.bind("ctrl+d>alt+h", "pane.rename")
rex.bind("ctrl+d>shift+,", "pane.rename")
rex.bind("ctrl+d>h", "pane.split", { direction = "left" })
rex.bind("ctrl+d>j", "pane.split", { direction = "down" })
rex.bind("ctrl+d>k", "pane.split", { direction = "up" })
rex.bind("ctrl+d>l", "pane.split", { direction = "right" })
rex.bind("ctrl+d>shift+'", "pane.split", { direction = "down" })
rex.bind("ctrl+d>shift+5", "pane.split", { direction = "right" })
rex.bind("ctrl+d>f", "pane.new_floating")

rex.bind("ctrl+d>x", "pane.close")
rex.bind("ctrl+d>shift+x", "client.tab.close")
rex.bind("ctrl+d>ctrl+x", "session.close")
rex.bind("ctrl+d>[", "pane.copy_mode.enter")
rex.action({
  name = "enter_copy_mode_and_search",
  title = "Enter Copy Mode and Search",
  run = function()
    rex.client.queue("pane.copy_mode.enter")
    rex.client.queue("pane.copy_mode.search", { direction = "backward" })
  end,
})
rex.bind("ctrl+d>/", "enter_copy_mode_and_search")
rex.bind("ctrl+d>shift+/", "client.key_hints.show")
rex.bind("ctrl+d>shift+r", "client.config.reload")
rex.bind("ctrl+d>shift+u", "client.quick_look")

rex.mode("resize", { exclusive = true })
rex.bind("ctrl+d>r", "client.mode.enter", { name = "resize" })
rex.bind("resize/h", "pane.resize", { direction = "left" })
rex.bind("resize/j", "pane.resize", { direction = "down" })
rex.bind("resize/k", "pane.resize", { direction = "up" })
rex.bind("resize/l", "pane.resize", { direction = "right" })
rex.bind("resize/shift+h", "pane.resize", { direction = "left", amount = 15 })
rex.bind("resize/shift+j", "pane.resize", { direction = "down", amount = 15 })
rex.bind("resize/shift+k", "pane.resize", { direction = "up", amount = 15 })
rex.bind("resize/shift+l", "pane.resize", { direction = "right", amount = 15 })
rex.bind("resize/=", "pane.balance")
rex.bind("resize/enter", "client.mode.exit")

rex.bind("cmd+b", "client.sidebar.toggle")
rex.bind("cmd+shift+=", "pane.zoom")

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
rex.unbind("ctrl+shift+tab", "client.tab.previous")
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

rex.bind("shift+cmd+h", "pane.move.left")
rex.bind("shift+cmd+l", "pane.move.right")
rex.bind("shift+cmd+k", "pane.move.up")
rex.bind("shift+cmd+j", "pane.move.down")
rex.bind("cmd+o", "client.navigate.back")
rex.bind("cmd+i", "client.navigate.forward")
rex.bind("cmd+m", "pane.move_to_tab")
rex.bind("shift+cmd+m", "pane.move_to_new_tab")
rex.bind("cmd+n", "pane.split.auto")
rex.bind("shift+cmd+n", "client.tab.new")
rex.bind("cmd+f", "pane.float")
rex.bind("shift+cmd+f", "pane.new_floating")
rex.bind("shift+cmd+space", "pane.minimize_floating")
rex.bind("shift+cmd+w", "client.tab.close")
rex.bind("ctrl+cmd+[", "session.previous")
rex.bind("ctrl+cmd+]", "session.next")
rex.bind("ctrl+cmd+w", "session.close")
rex.bind("ctrl+cmd+z", "session.undo_close")
rex.bind("cmd+p", "client.palette.toggle")
rex.bind("shift+cmd+u", "client.update.install")
rex.bind("cmd+e", "client.scroll.lines", { count = 3 })
rex.bind("cmd+y", "client.scroll.lines", { count = -3 })
rex.bind("shift+cmd+e", "client.scroll.page_down")
rex.bind("shift+cmd+y", "client.scroll.page_up")
rex.bind("ctrl+cmd+y", "client.scroll.top")
rex.bind("ctrl+cmd+e", "client.scroll.bottom")
rex.bind("ctrl+cmd+space", "client.quick_terminal.toggle")
rex.bind("cmd+.", "pane.view_activity")
rex.bind("shift+cmd+.", "client.sidebar.activity.toggle")
rex.bind("cmd+d", "client.notice.dismiss")
rex.bind("ctrl+shift+cmd+space", "pane.minimize_all_floating")
rex.bind("cmd+/", "enter_copy_mode_and_search")
rex.bind("ctrl+cmd+s", "session.switch")
rex.bind("shift+cmd+p", "pane.go_to")
rex.bind("cmd+'", "pane.rename")
rex.bind("shift+cmd+'", "client.tab.rename")
rex.bind("ctrl+cmd+'", "session.rename")
rex.bind("ctrl+cmd+p", "client.prompt.previous")
rex.bind("ctrl+cmd+n", "client.prompt.next")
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
rex.bind("cmd+v", "smart_paste")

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
rex.bind("ctrl+d>s", "sesh_pick")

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
rex.bind("ctrl+d>u", "sesh_url")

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
  pwe.setup({ send_after = "ctrl+d" })
else
  print("pwe: its pane keys were not loaded: " .. tostring(pwe))
end
