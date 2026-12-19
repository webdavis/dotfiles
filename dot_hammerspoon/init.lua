require("hs.ipc")
local workspaceNames = require("workspace")
require("resize")

if not hs.autoLaunch() then
  hs.autoLaunch(true)
end

shortcutWatcher = hs.pathwatcher.new(hs.configdir, function(paths)
  for _, path in ipairs(paths) do
    if path:match("%.lua$") then
      hs.reload()
      return
    end
  end
end):start()
