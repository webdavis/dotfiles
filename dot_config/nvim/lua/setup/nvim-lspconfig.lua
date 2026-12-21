return function()
  -- Configured before mason-lspconfig, which loads after this plugin and starts the servers.
  vim.lsp.config("clangd", {
    root_markers = {
      "compile_commands.json",
      "compile_flags.txt",
      "configure.ac",
      "Makefile",
      "configure.in",
      "config.h.in",
      "meson.build",
      "meson_options.txt",
      "build.ninja",
      ".git",
    },
    capabilities = {
      offsetEncoding = { "utf-16" },
    },
    cmd = {
      "clangd",
      "--background-index",
      "--clang-tidy",
      "--header-insertion=iwyu",
      "--completion-style=detailed",
      "--function-arg-placeholders",
      "--fallback-style=llvm",
    },
    init_options = {
      usePlaceholders = true,
      completeUnimported = true,
      clangdFileStatus = true,
    },
  })

  vim.lsp.config("lua_ls", {
    settings = {
      Lua = {
        workspace = {
          checkThirdParty = false,
        },
        codeLens = {
          enable = true,
        },
        completion = {
          callSnippet = "Replace",
        },
        doc = {
          privateName = { "^_" },
        },
        hint = {
          enable = true,
          setType = false,
          paramType = true,
          paramName = "Disable",
          semicolon = "Disable",
          arrayIndex = "Disable",
        },
      },
    },
  })

  vim.diagnostic.config({
    severity_sort = true,
    signs = {
      text = {
        [vim.diagnostic.severity.ERROR] = "",
        [vim.diagnostic.severity.WARN] = "",
        [vim.diagnostic.severity.INFO] = "",
        [vim.diagnostic.severity.HINT] = "",
      },
    },
    underline = true,
    update_in_insert = false,
    virtual_text = { source = "if_many" },
    virtual_lines = { current_line = true },
  })

  vim.lsp.codelens.enable()
  vim.lsp.inlay_hint.enable()

  -- java-debug runs inside jdtls, which then starts the Java debug sessions nvim-dap asks for.
  local java_debug = vim.fn.stdpath("data") .. "/mason/packages/java-debug-adapter/extension/server"
  vim.lsp.config("jdtls", {
    init_options = { bundles = vim.fn.glob(java_debug .. "/com.microsoft.java.debug.plugin-*.jar", true, true) },
  })

  -- sourcekit-lsp comes with Xcode, so Mason does not install it.
  if vim.fn.has("mac") == 1 then
    vim.lsp.config("sourcekit", {
      cmd = { "sourcekit-lsp" },
      root_markers = {
        "buildServer.json",
        ".bsp",
        "*.xcodeproj",
        "*.xcworkspace",
        "compile_commands.json",
        "Package.swift",
        ".git",
      },
    })
    vim.lsp.enable("sourcekit")

    -- jdtls needs a newer Java than the system one, and that Java is not on PATH.
    -- Setting JAVA_HOME for jdtls alone leaves every other program's Java unchanged.
    local jdk_home = "/opt/homebrew/opt/openjdk/libexec/openjdk.jdk/Contents/Home"
    if vim.fn.isdirectory(jdk_home) == 1 then
      vim.lsp.config("jdtls", { cmd_env = { JAVA_HOME = jdk_home } })
    end
  end
end
