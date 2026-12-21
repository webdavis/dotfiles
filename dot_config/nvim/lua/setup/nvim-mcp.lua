-- Loaded right after the first screen, so an agent's `nvim-mcp --connect auto` finds this Neovim's
-- socket.
return function()
  require("nvim-mcp").setup({})
end
