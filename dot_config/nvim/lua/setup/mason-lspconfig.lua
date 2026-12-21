return function()
  -- Wakes mason first, because mason-lspconfig warns when mason is not set up.
  require("mason")
  require("mason-lspconfig").setup({
    ensure_installed = {
      "ansiblels",
      "basedpyright",
      "bashls",
      "clangd",
      "cssls",
      "docker_compose_language_service",
      "dockerls",
      "elixirls",
      "eslint",
      "gopls",
      "graphql",
      "html",
      "jdtls",
      "lua_ls",
      "marksman",
      "nil_ls",
      "pyright",
      "ruff",
      "rust_analyzer",
      "terraformls",
      "tflint",
      "vtsls",
      "zls",
    },
    -- rustaceanvim starts rust-analyzer itself, so starting it here too would attach a second server.
    automatic_enable = { exclude = { "rust_analyzer" } },
  })
end
