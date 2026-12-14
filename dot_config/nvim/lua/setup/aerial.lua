return function()
  local opts = {
    layout = {
      min_width = 20,
    },
    on_attach = function(bufnr)
      map({
        mode = "n",
        lhs = "<M-P>",
        rhs = function()
          require("aerial").prev(vim.v.count1)
        end,
        desc = "Aerial: jump to previous code object",
        buffer = bufnr,
      })
      map({
        mode = "n",
        lhs = "<M-N>",
        rhs = function()
          require("aerial").next(vim.v.count1)
        end,
        desc = "Aerial: jump to next code object",
        buffer = bufnr,
      })

      map({
        mode = "n",
        lhs = "<leader>is",
        rhs = function()
          require("aerial").snacks_picker({
            layout = {},
          })
        end,
        desc = "Aerial: Snacks picker",
      })
    end,
  }

  require("aerial").setup(opts)
end
