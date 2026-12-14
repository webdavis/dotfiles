return function()
  require("lazydev").setup({
    library = {
      { path = "${3rd}/luv/library", words = { "vim%.uv" } },
      { path = "snacks.nvim", words = { "Snacks" } },
      { path = "pantry.nvim", words = { "pantry%.yamlect" } },
    },
  })
end
