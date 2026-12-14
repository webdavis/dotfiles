return function()
  require("pns").setup({
    binary = "~/.cargo/bin/pns",
    producer = "nvim",
    project = nil,
    pane = nil,
  })
end
