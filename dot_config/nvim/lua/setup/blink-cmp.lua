-- colorful-menu and lazydev are woken by the `require` calls in these options.
return function()
  require("blink.cmp").setup({
    keymap = {
      preset = "default",
      ["<C-k>"] = {},
      ["<C-l>"] = { "show_signature", "hide_signature", "fallback" },
    },

    appearance = {
      nerd_font_variant = "mono",
    },

    completion = {
      accept = {
        auto_brackets = {
          enabled = true,
        },
      },
      documentation = {
        auto_show = true,
      },
      menu = {
        draw = {
          columns = { { "kind_icon" }, { "label", gap = 1 } },
          components = {
            label = {
              text = function(ctx)
                return require("colorful-menu").blink_components_text(ctx)
              end,
              highlight = function(ctx)
                return require("colorful-menu").blink_components_highlight(ctx)
              end,
            },
          },
        },
      },
      ghost_text = {
        enabled = true,
      },
    },

    sources = {
      providers = {
        lazydev = {
          name = "LazyDev",
          module = "lazydev.integrations.blink",
          score_offset = 100,
        },
        lsp = {
          name = "LSP",
          enabled = true,
          module = "blink.cmp.sources.lsp",
          score_offset = 1,
          fallbacks = {},
        },
        snippets = {
          name = "Snippets",
          module = "blink.cmp.sources.snippets",
          score_offset = -1,
        },
        ripgrep = {
          module = "blink-ripgrep",
          name = "Ripgrep",
          ---@module "blink-ripgrep"
          ---@type blink-ripgrep.Options
          opts = {},
        },
        env = {
          name = "Env",
          module = "blink-cmp-env",
          --- @type blink-cmp-env.Options
          opts = {
            show_braces = false,
            show_documentation_window = true,
          },
        },
        git = {
          module = "blink-cmp-git",
          name = "Git",
          enabled = function()
            return vim.tbl_contains({ "gitcommit", "markdown" }, vim.bo.filetype)
          end,
          --- @module 'blink-cmp-git'
          --- @type blink-cmp-git.Options
          opts = {},
        },
        calc = {
          name = "Calc",
          module = "blink-calc",
        },
        emoji = {
          module = "blink-emoji",
          name = "Emoji",
          score_offset = 15,
          opts = {
            insert = true,
            ---@type string|table|fun():table
            trigger = function()
              return { ":" }
            end,
          },
        },
      },
      default = {
        "lazydev",
        "snippets",
        "buffer",
        "lsp",
        "env",
        "git",
        "path",
        "ripgrep",
        "emoji",
        "calc",
      },
    },

    cmdline = {
      enabled = true,
      keymap = {
        preset = "cmdline",
        ["<Right>"] = false,
        ["<Left>"] = false,
      },
      completion = {
        list = { selection = { preselect = false } },
        menu = {
          auto_show = function(_ctx)
            return vim.fn.getcmdtype() == ":"
          end,
        },
        ghost_text = { enabled = true },
      },
    },

    fuzzy = {
      implementation = "prefer_rust",
      sorts = {
        "exact",
        "score",
        "sort_text",
        "label",
      },
    },

    signature = {
      enabled = true,
    },
  })
end
