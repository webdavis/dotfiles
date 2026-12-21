---@class markdown_plus_keymap
---@field mode string
---@field lhs string
---@field rhs string The `<Plug>` target markdown-plus registers globally.

---Buffer-local, because many of these shadow Vim built-ins such as `gd`, `]]`, `o` and insert-mode `<CR>`.
---@type markdown_plus_keymap[]
local markdown_plus_keymaps = {
  { mode = "n", lhs = "<localleader>mb", rhs = "<Plug>(MarkdownPlusBold)" },
  { mode = "n", lhs = "<localleader>mi", rhs = "<Plug>(MarkdownPlusItalic)" },
  { mode = "n", lhs = "<localleader>ms", rhs = "<Plug>(MarkdownPlusStrikethrough)" },
  { mode = "n", lhs = "<localleader>mc", rhs = "<Plug>(MarkdownPlusCode)" },
  { mode = "n", lhs = "<localleader>mw", rhs = "<Plug>(MarkdownPlusCodeBlock)" },
  { mode = "n", lhs = "<localleader>mC", rhs = "<Plug>(MarkdownPlusClearFormatting)" },

  { mode = "x", lhs = "<localleader>mb", rhs = "<Plug>(MarkdownPlusBold)" },
  { mode = "x", lhs = "<localleader>mi", rhs = "<Plug>(MarkdownPlusItalic)" },
  { mode = "x", lhs = "<localleader>ms", rhs = "<Plug>(MarkdownPlusStrikethrough)" },
  { mode = "x", lhs = "<localleader>mc", rhs = "<Plug>(MarkdownPlusCode)" },
  { mode = "x", lhs = "<localleader>mw", rhs = "<Plug>(MarkdownPlusCodeBlock)" },
  { mode = "x", lhs = "<localleader>mC", rhs = "<Plug>(MarkdownPlusClearFormatting)" },

  { mode = "n", lhs = "]]", rhs = "<Plug>(MarkdownPlusNextHeader)" },
  { mode = "n", lhs = "[[", rhs = "<Plug>(MarkdownPlusPrevHeader)" },
  { mode = "n", lhs = "<localleader>h+", rhs = "<Plug>(MarkdownPlusPromoteHeader)" },
  { mode = "n", lhs = "<localleader>h-", rhs = "<Plug>(MarkdownPlusDemoteHeader)" },
  { mode = "n", lhs = "<localleader>hT", rhs = "<Plug>(MarkdownPlusOpenTocWindow)" },
  { mode = "n", lhs = "gd", rhs = "<Plug>(MarkdownPlusFollowLink)" },

  { mode = "n", lhs = "<localleader>ht", rhs = "<Plug>(MarkdownPlusGenerateTOC)" },
  { mode = "n", lhs = "<localleader>hu", rhs = "<Plug>(MarkdownPlusUpdateTOC)" },

  { mode = "n", lhs = "<localleader>l", rhs = "<Plug>(MarkdownPlusInsertLink)" },
  { mode = "v", lhs = "<localleader>l", rhs = "<Plug>(MarkdownPlusSelectionToLink)" },
  { mode = "n", lhs = "<localleader>e", rhs = "<Plug>(MarkdownPlusEditLink)" },
  { mode = "n", lhs = "<localleader>a", rhs = "<Plug>(MarkdownPlusAutoLinkURL)" },
  { mode = "n", lhs = "<localleader>R", rhs = "<Plug>(MarkdownPlusConvertToReference)" },
  { mode = "n", lhs = "<localleader>I", rhs = "<Plug>(MarkdownPlusConvertToInline)" },

  { mode = "n", lhs = "<localleader>L", rhs = "<Plug>(MarkdownPlusInsertImage)" },
  { mode = "v", lhs = "<localleader>L", rhs = "<Plug>(MarkdownPlusSelectionToImage)" },
  { mode = "n", lhs = "<localleader>E", rhs = "<Plug>(MarkdownPlusEditImage)" },
  { mode = "n", lhs = "<localleader>A", rhs = "<Plug>(MarkdownPlusToggleImageLink)" },

  { mode = "i", lhs = "<CR>", rhs = "<Plug>(MarkdownPlusListEnter)" },
  { mode = "i", lhs = "<A-CR>", rhs = "<Plug>(MarkdownPlusListShiftEnter)" },
  { mode = "i", lhs = "<Tab>", rhs = "<Plug>(MarkdownPlusListIndent)" },
  { mode = "i", lhs = "<S-Tab>", rhs = "<Plug>(MarkdownPlusListOutdent)" },
  { mode = "i", lhs = "<BS>", rhs = "<Plug>(MarkdownPlusListBackspace)" },

  { mode = "n", lhs = "o", rhs = "<Plug>(MarkdownPlusNewListItemBelow)" },
  { mode = "n", lhs = "O", rhs = "<Plug>(MarkdownPlusNewListItemAbove)" },
  { mode = "n", lhs = "<localleader>r", rhs = "<Plug>(MarkdownPlusRenumberLists)" },
  { mode = "n", lhs = "<localleader>d", rhs = "<Plug>(MarkdownPlusDebugLists)" },

  { mode = "n", lhs = "<localleader>mq", rhs = "<Plug>(MarkdownPlusToggleQuote)" },
  { mode = "x", lhs = "<localleader>mq", rhs = "<Plug>(MarkdownPlusToggleQuote)" },

  { mode = "n", lhs = "<localleader>mQi", rhs = "<Plug>(MarkdownPlusInsertCallout)" },
  { mode = "x", lhs = "<localleader>mQi", rhs = "<Plug>(MarkdownPlusInsertCallout)" },
  { mode = "n", lhs = "<localleader>mQt", rhs = "<Plug>(MarkdownPlusToggleCalloutType)" },
  { mode = "n", lhs = "<localleader>mQc", rhs = "<Plug>(MarkdownPlusConvertToCallout)" },
  { mode = "n", lhs = "<localleader>mQb", rhs = "<Plug>(MarkdownPlusConvertToBlockquote)" },

  { mode = "n", lhs = "<localleader>fi", rhs = "<Plug>(MarkdownPlusFootnoteInsert)" },
  { mode = "n", lhs = "<localleader>fe", rhs = "<Plug>(MarkdownPlusFootnoteEdit)" },
  { mode = "n", lhs = "<localleader>fd", rhs = "<Plug>(MarkdownPlusFootnoteDelete)" },
  { mode = "n", lhs = "<localleader>fg", rhs = "<Plug>(MarkdownPlusFootnoteGotoDefinition)" },
  { mode = "n", lhs = "<localleader>fr", rhs = "<Plug>(MarkdownPlusFootnoteGotoReference)" },
  { mode = "n", lhs = "<localleader>fn", rhs = "<Plug>(MarkdownPlusFootnoteNext)" },
  { mode = "n", lhs = "<localleader>fp", rhs = "<Plug>(MarkdownPlusFootnotePrev)" },
  { mode = "n", lhs = "<localleader>fl", rhs = "<Plug>(MarkdownPlusFootnoteList)" },
}

for level = 1, 6 do
  table.insert(markdown_plus_keymaps, {
    mode = "n",
    lhs = "<localleader>h" .. level,
    rhs = "<Plug>(MarkdownPlusHeader" .. level .. ")",
  })
end

---@return nil
local function set_markdown_plus_keymaps()
  for _, keymap in ipairs(markdown_plus_keymaps) do
    vim.keymap.set(keymap.mode, keymap.lhs, keymap.rhs, { buffer = true })
  end

  -- pantry's markdown jar owns the task toggle on `<C-CR>`, so the plugin's own
  -- defaults for it go: `<C-t>` belongs to another tool.
  for _, default in ipairs({ { "i", "<C-t>" }, { "n", "<localleader>mx" }, { "x", "<localleader>mx" } }) do
    pcall(vim.keymap.del, default[1], default[2], { buffer = true })
  end
end

return function()
  require("markdown-plus").setup({
    enabled = true,
    toc = {
      initial_depth = 6,
    },
  })

  -- Created after the plugin's own group, so these keys win over its defaults.
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("MarkdownPlusUserKeymaps", { clear = true }),
    pattern = "markdown",
    callback = set_markdown_plus_keymaps,
  })

  -- The autocommand above is created after this buffer's `FileType`, so open buffers get the keys here.
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].filetype == "markdown" then
      vim.api.nvim_buf_call(buf, set_markdown_plus_keymaps)
    end
  end
end
