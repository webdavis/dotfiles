return function()
  require("mason")
  require("mason-tool-installer").setup({
    ensure_installed = {
      "ansible-lint",
      "yamllint",
      "jq",
      "yq",
      "json-to-struct",
      "bash-debug-adapter",
      "codelldb",
      "debugpy",
      "delve",
      "java-debug-adapter",
      "js-debug-adapter",
      "kotlin-debug-adapter",
      {
        "netcoredbg",
        condition = function()
          return not (vim.fn.has("mac") == 1 and vim.uv.os_uname().machine == "arm64")
        end,
      },
      "perl-debug-adapter",
      "php-debug-adapter",
      "dotenv-linter",
      "editorconfig-checker",
      "gofumpt",
      "golines",
      "gomodifytags",
      "gotests",
      "staticcheck",
      "docker-language-server",
      "hadolint",
      "impl",
      "markdown-toc",
      "markdownlint-cli2",
      "nil",
      "prettierd",
      "revive",
      "shellcheck",
      "shfmt",
      "taplo",
      "tree-sitter-cli",
      "lua-language-server",
      "stylua",
      "swiftlint",
      "yamlfmt",
      "vim-language-server",
      "vint",
      "terraform",
    },

    auto_update = false,

    -- A setup script runs `:MasonToolsInstallSync`, so Neovim skips installing at startup.
    run_on_start = false,

    start_delay = 2000,

    integrations = {
      ["mason-lspconfig"] = true,
      ["mason-nvim-dap"] = true,
    },
  })
end
