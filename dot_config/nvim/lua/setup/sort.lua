-- sort.nvim binds its keys itself from `mappings`, once it is set up right after the first screen.
return function()
  require("sort").setup({
    ignore_case = true,
    -- `as`, `]s` and `[s` belong to the treesitter scope textobjects, so sort.nvim's textobject
    -- and motions use free keys.
    mappings = {
      textobject = { inner = "ir", around = "ar" },
      motion = { next_delimiter = "]o", prev_delimiter = "[o" },
    },
  })
end
