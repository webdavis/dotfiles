-- urlview binds `[u` and `]u` itself.
return function()
  require("urlview").setup({})
  -- vim.pack has no urlview source, so `pack` lists every installed plugin's address.
  require("urlview.search").pack = function()
    return vim.tbl_map(function(plugin)
      return plugin.spec.src
    end, vim.pack.get(nil, { info = false }))
  end
end
