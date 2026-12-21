return function()
  require("trouble").setup({
    modes = {
      lsp = {
        win = { position = "right" },
      },
    },
  })
end
