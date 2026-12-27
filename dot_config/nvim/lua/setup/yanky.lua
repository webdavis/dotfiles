return function()
  require("yanky").setup({
    -- pantry's clipboard jar flashes pasted text, so yanky's put highlight would flash it twice.
    highlight = { on_put = false, timer = 150 },
  })
end
