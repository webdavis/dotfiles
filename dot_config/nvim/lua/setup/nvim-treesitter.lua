local ensure_installed = {
  "bash",
  "c",
  "clojure",
  "cpp",
  "css",
  "diff",
  "dockerfile",
  "ecma",
  "eex",
  "elixir",
  "git_config",
  "git_rebase",
  "gitattributes",
  "gitcommit",
  "gitignore",
  "go",
  "gpg",
  "graphql",
  "haskell",
  "hcl",
  "heex",
  "html",
  "html_tags",
  "http",
  "ini",
  "java",
  "javascript",
  "jq",
  "json",
  "jsx",
  "just",
  "latex",
  "lua",
  "markdown",
  "markdown_inline",
  "ninja",
  "nix",
  "nu",
  "python",
  "query",
  "regex",
  "ron",
  "rst",
  "rust",
  "swift",
  "terraform",
  "toml",
  "tsx",
  "typescript",
  "typst",
  "vim",
  "vimdoc",
  "xml",
  "yaml",
  "zig",
  "zsh",
}

return function()
  local treesitter = require("nvim-treesitter")

  -- Buffers waiting for a parser, keyed by language and then by buffer.
  local waiting_buffers = {}

  -- Languages being installed, so each installs once.
  local installing_languages = {}

  local treesitter_setup_group = vim.api.nvim_create_augroup("TreesitterSetup", { clear = true })

  local function enable_treesitter(buffer, language)
    if not vim.api.nvim_buf_is_valid(buffer) then
      return false
    end

    local ok = pcall(vim.treesitter.start, buffer, language)
    if ok then
      vim.api.nvim_set_option_value("indentexpr", "v:lua.require'nvim-treesitter'.indentexpr()", { buf = buffer })

      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.api.nvim_win_get_buf(win) == buffer and vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_set_option_value("foldmethod", "expr", { win = win })
          vim.api.nvim_set_option_value("foldexpr", "v:lua.vim.treesitter.foldexpr()", { win = win })
        end
      end
    end
    return ok
  end

  -- `checkhealth` resolves to the `vimdoc` grammar, which would highlight a health report as help.
  local ignore_filetypes = {
    checkhealth = true,
  }

  -- nvim-treesitter skips a language missing from its parser table, so the poll below would wait
  -- for nothing. The table is checked on every call, because `:TSUpdate` and `:TSInstall` change it.
  ---@param language string
  ---@return boolean
  local function is_installable(language)
    return vim.list_contains(require("nvim-treesitter.config").get_available(), language)
  end

  vim.api.nvim_create_autocmd("FileType", {
    group = treesitter_setup_group,
    desc = "Enable treesitter highlighting and indentation",
    callback = function(event)
      local filetype = event.match

      if ignore_filetypes[filetype] then
        return
      end

      local language = vim.treesitter.language.get_lang(filetype) or filetype
      local buffer = event.buf

      if not enable_treesitter(buffer, language) then
        -- Checked after the highlight attempt, so a filetype that already has a parser
        -- is always highlighted.
        if not is_installable(language) then
          return
        end

        waiting_buffers[language] = waiting_buffers[language] or {}
        waiting_buffers[language][buffer] = true

        if not installing_languages[language] then
          installing_languages[language] = true
          treesitter.install({ language })

          local attempts = 0
          local max_attempts = 60 -- polls every half second, so this gives up after about 30 seconds
          local function poll_parser()
            attempts = attempts + 1
            local ok, result = pcall(vim.treesitter.language.add, language)

            if ok and result then
              installing_languages[language] = nil
              local buffers = waiting_buffers[language]
              if buffers then
                for b in pairs(buffers) do
                  enable_treesitter(b, language)
                end
                waiting_buffers[language] = nil
              end
            elseif attempts < max_attempts then
              vim.defer_fn(poll_parser, 500)
            else
              installing_languages[language] = nil
              waiting_buffers[language] = nil
            end
          end

          vim.defer_fn(poll_parser, 1000)
        end
      end
    end,
  })

  vim.api.nvim_create_autocmd("BufDelete", {
    group = treesitter_setup_group,
    desc = "Clean up treesitter waiting buffers",
    callback = function(event)
      for lang, buffers in pairs(waiting_buffers) do
        buffers[event.buf] = nil
        if next(buffers) == nil then
          waiting_buffers[lang] = nil
        end
      end
    end,
  })

  -- Installs the core parsers at startup.
  treesitter.install(ensure_installed)
end
