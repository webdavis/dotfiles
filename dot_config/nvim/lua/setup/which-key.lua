-- mini.ai's labels, which its own spec used to merge in through `opts_extend`.
-- which-key lists mini.ai's ids after `i` and `a`; mini.ai reads the id itself,
-- so these rows are labels only. Its own text-object preset already labels the
-- built-in ids (`i(`, `i"`, `it`, ...) right after `i` and `a`.
local mini_only = {
  { "b", "any bracket" },
  { "q", "any quote" },
  { "a", "argument" },
  { "f", "function" },
  { "u", "function call" },
  { "?", "ask for left and right edges" },
}
local builtin = {
  { "(", "parentheses" },
  { "[", "brackets" },
  { "{", "braces" },
  { "<", "angle brackets" },
  { '"', "double quotes" },
  { "'", "single quotes" },
  { "`", "backticks" },
  { "t", "tag" },
}

local function which_key_spec()
  local spec = { mode = { "o", "x" } }
  for _, prefix in ipairs({ "i", "a" }) do
    for _, label in ipairs(mini_only) do
      table.insert(spec, { prefix .. label[1], desc = label[2] })
    end
  end
  for _, prefix in ipairs({
    { "iN", "inside next" },
    { "aN", "around next" },
    { "iL", "inside last" },
    { "aL", "around last" },
  }) do
    table.insert(spec, { prefix[1], group = prefix[2] })
    for _, list in ipairs({ mini_only, builtin }) do
      for _, label in ipairs(list) do
        table.insert(spec, { prefix[1] .. label[1], desc = label[2] })
      end
    end
  end
  return spec
end

return function()
  require("which-key").setup({
    preset = "helix",
    defaults = {},
    spec = {
      which_key_spec(),
      {
        mode = { "n", "v" },
        { "<C-g>", group = "git operations" },
        { "<C-g>b", group = "branch" },
        { "<C-g>B", group = "blame" },
        { "<C-g>c", group = "commit" },
        { "<C-g>C", group = "checkout" },
        { "<C-g>d", group = "diff" },
        { "<C-g>dh", group = "HEAD (latest commit)" },
        { "<C-g>di", group = "index (staging)" },
        { "<C-g>F", group = "fetch／pull" },
        { "<C-g>l", group = "log" },
        { "<C-g>ls", group = "since origin/main" },
        { "<C-g>o", group = "browse" },
        { "<C-g>p", group = "push" },
        { "<C-g>r", group = "remote" },
        { "<C-g>S", group = "stash" },
        { "<C-g>s", group = "status" },
        { "<C-g>w", group = "whatchanged" },
        { "<leader>/", group = "grep" },
        { "<leader>0", group = "quit" },
        { "<leader>i", group = "aerial" },
        { "<leader>c", group = "format" },
        { "<leader>C", group = "claude" },
        { "<leader>d", group = "docker" },
        { "<leader>D", group = "debug" },
        { "<leader>Dp", group = "profiler" },
        { "<leader>e", group = "file" },
        { "<leader>f", group = "find" },
        { "<leader>g", group = "git" },
        { "<leader>gh", group = "GitHub" },
        { "<leader>ghf", group = "find (pickers)" },
        { "<leader>h", group = "harpoon" },
        { "<leader>j", group = "split／join" },
        { "<leader>P", group = "plugins" },
        { "<leader>l", group = "LSP" },
        { "<leader>n", group = "messages" },
        { "<leader>o", group = "overseer" },
        { "<leader>r", group = "rename" },
        { "<leader>R", group = "rest (kulala)" },
        { "<leader>s", group = "search" },
        { "<leader>T", group = "dam" },
        { "<leader>u", group = "toggle" },
        { "<leader>U", group = "urlview" },
        { "<leader>v", group = "avante" },
        { "<leader>x", group = "xcode" },
        { "<leader>X", group = "diagnostics／quickfix" },
        { "<leader>y", group = "yank" },
        { "[", group = "prev" },
        { "]", group = "next" },
        { "gc", group = "comments" },
        { "gr", group = "LSP (built-in)" },
        { "gx", desc = "Open with system app" },
        { "z", group = "fold／spelling" },
        {
          "<leader>b",
          group = "buffer",
          expand = function()
            return require("which-key.extras").expand.buf()
          end,
        },
        {
          "<leader>w",
          group = "windows",
          proxy = "<c-w>",
          expand = function()
            return require("which-key.extras").expand.win()
          end,
        },
      },
    },
  })
end
