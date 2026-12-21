-- Settings that must exist before the first vim.pack.add, the old `init` functions.

-- Mason's tools come first on PATH, so they win over other copies of `shfmt` and `stylua`, and a
-- treesitter build run by vim.pack finds Mason's `tree-sitter`.
-- Rebuilding the list keeps Mason's folder from being added twice.
do
  local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
  -- `vim.env.PATH` is nil when the process PATH is unset or empty.
  local path = vim.env.PATH
  if not path then
    vim.env.PATH = mason_bin
  else
    local entries = { mason_bin }
    for _, entry in ipairs(vim.split(path, ":", { plain = true })) do
      -- An empty entry means the current directory, so only Mason's own entry is dropped.
      if entry ~= mason_bin then
        table.insert(entries, entry)
      end
    end
    vim.env.PATH = table.concat(entries, ":")
  end
end

-- Turns off the mappings that built-in ftplugins add, so they cannot shadow treesitter's text objects or pantry's jump keys.
vim.g.no_plugin_maps = true

-- Holds the status line's place until lualine draws, right after the first screen.
vim.o.statusline = " "

-- rustaceanvim debugs Rust. Its configurations come from `:RustLsp debuggables`, not from a cargo
-- build of every target each time rust-analyzer attaches.
vim.g.rustaceanvim = { dap = { autoload_configurations = false } }

-- rustaceanvim looks for nvim-dap only when its debug module first loads, and a `require` does not
-- load nvim-dap, so nvim-dap loads just before that module.
package.preload["rustaceanvim.dap"] = function(name)
  require("pantry.packtools").load("nvim-dap")
  return assert(loadfile(vim.api.nvim_get_runtime_file("lua/rustaceanvim/dap.lua", false)[1]))(name)
end
