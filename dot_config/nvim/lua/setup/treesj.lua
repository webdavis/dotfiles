-- treesj creates `TSJJoin`, `TSJSplit` and `TSJToggle` in `setup()`.
return function()
  require("treesj").setup({
    use_default_keymaps = false,
    max_join_length = 500,
  })
end
