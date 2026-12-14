-- The operator keys are upstream's own with `g` in front, because Vim's `s` and `S` stay in use here.
-- The range family is on `<leader>S`, because `<leader>s` is the snacks picker group.
-- `on_substitute` sends substituted text to yanky, which owns `y` and `p` here.

return function()
  require("substitute").setup({
    on_substitute = require("yanky.integration").substitute(),
  })
end
