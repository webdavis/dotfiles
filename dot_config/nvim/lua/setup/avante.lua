-- Uses the `claude` CLI's own login through the ACP provider, so no API key is needed.
-- `build = "make"` needs `cargo` on PATH.
-- `auto_set_keymaps = false` leaves `keys` as the only global mappings.
-- They sit on `<leader>v`.

return function()
  require("avante").setup({
    provider = "claude-code",
    behaviour = {
      auto_set_keymaps = false,
    },
  })
end
