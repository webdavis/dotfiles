return function()
  -- Must match setup/early.lua, which puts Mason's tools first on PATH.
  require("mason").setup({ PATH = "prepend" })
end
