local highest_tcp_port = 65535
local moshi_hook_highest_port_probed = 49151

local claudecode_nvim_safe_port_range = {
  min = moshi_hook_highest_port_probed + 1,
  max = highest_tcp_port,
}

local function argv_has_headless_flag()
  for _, arg in ipairs(vim.v.argv) do
    if arg == "--headless" or arg == "-l" then
      return true
    end
  end
  return false
end

-- Only with a UI, as `cond` did. The commands come from `setup`, so they need a UI too.
return function()
  if argv_has_headless_flag() then
    return
  end
  require("claudecode").setup({
    log_level = "info",
    port_range = claudecode_nvim_safe_port_range,
    terminal = {
      provider = "none",
    },
  })
end
