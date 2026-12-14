-- mini.ai: `a`/`i` text objects that search forward when the cursor is not
-- inside one.
--
-- Keys other plugins map win over mini.ai's, so this spec fills only the gaps.
-- `f` is a function definition from tree-sitter, and `u` is mini.ai's own
-- function call. Next and last sit on `N` and `L`, because `n` and `l` belong to
-- Neovim's grow/shrink selection and treesitter's loop.

return function()
  local opts = (function()
    local ai = require("mini.ai")
    local function_definition = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" })
    return {
      n_lines = 500,
      custom_textobjects = {
        -- `af` is linewise, so `daf` takes the function's lines with it instead
        -- of leaving a blank one behind.
        f = function(ai_type, id, opts)
          local regions = function_definition(ai_type, id, opts)
          if ai_type == "a" then
            for _, region in ipairs(regions) do
              region.vis_mode = "V"
            end
          end
          return regions
        end,
        u = ai.gen_spec.function_call(),
      },
      mappings = {
        around_next = "aN",
        inside_next = "iN",
        around_last = "aL",
        inside_last = "iL",
      },
    }
  end)()
  require("mini.ai").setup(opts)
end
