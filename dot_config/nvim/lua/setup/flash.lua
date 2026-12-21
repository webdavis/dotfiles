return function()
  require("flash").setup({
    modes = {
      search = {
        enabled = false,
      },
      char = {
        enabled = false,
        jump_labels = true,
      },
    },
    label = {
      uppercase = true,
    },
  })
end
