return function()
  require("nvim-treesitter-textobjects").setup({
    select = {
      -- Jumps forward to the next text object when the cursor is not on one.
      lookahead = true,
      selection_modes = {
        ["@parameter.outer"] = "v",
        ["@function.outer"] = "V",
      },
      include_surrounding_whitespace = false,
    },
    move = {
      set_jumps = true,
    },
  })

  local select = require("nvim-treesitter-textobjects.select")

  -- stylua: ignore start
  map({ mode = { "x", "o" }, lhs = "ac", rhs = function() select.select_textobject("@class.outer", "textobjects") end, desc = "outer class" })
  map({ mode = { "x", "o" }, lhs = "ic", rhs = function() select.select_textobject("@class.inner", "textobjects") end, desc = "inner class" })

  map({ mode = { "x", "o" }, lhs = "al", rhs = function() select.select_textobject("@loop.outer", "textobjects") end, desc = "outer loop" })
  map({ mode = { "x", "o" }, lhs = "il", rhs = function() select.select_textobject("@loop.inner", "textobjects") end, desc = "inner loop" })

  map({ mode = { "x", "o" }, lhs = "as", rhs = function() select.select_textobject("@local.scope", "locals") end, desc = "local scope" })

  local ts_repeat_move = require("nvim-treesitter-textobjects.repeatable_move")

  -- `;` repeats in the direction of the last move.
  map({ mode = { "n", "x", "o" }, lhs = ";", rhs = ts_repeat_move.repeat_last_move, desc = "treesitter-textobjects: repeat last move" })
  map({ mode = { "n", "x", "o" }, lhs = ",", rhs = ts_repeat_move.repeat_last_move_opposite, desc = "treesitter-textobjects: repeat last move (opposite)" })

  -- Make f, F, t and T repeatable with ; and ,.
  map({ mode = { "n", "x", "o" }, lhs = "f", rhs = ts_repeat_move.builtin_f_expr, expr = true, desc = "treesitter-textobjects: f (with repeat)" })
  map({ mode = { "n", "x", "o" }, lhs = "F", rhs = ts_repeat_move.builtin_F_expr, expr = true, desc = "treesitter-textobjects: F (with repeat)" })
  map({ mode = { "n", "x", "o" }, lhs = "t", rhs = ts_repeat_move.builtin_t_expr, expr = true, desc = "treesitter-textobjects: t (with repeat)" })
  map({ mode = { "n", "x", "o" }, lhs = "T", rhs = ts_repeat_move.builtin_T_expr, expr = true, desc = "treesitter-textobjects: T (with repeat)" })
end
