-- harpoon2 sizes the quick menu from the `toggle_quick_menu` argument, so a `menu` table here has no effect.
return function()
  require("harpoon").setup({
    settings = {
      save_on_toggle = false,
    },
  })
end
