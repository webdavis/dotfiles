-- Labels for mini.ai's text objects, which have no mappings of their own: mini.ai reads the id after `i` and `a`.
-- Neovim's own text objects are labelled already right after `i` and `a`, so they are named here only after
-- mini.ai's next and last keys.
local mini_only = {
  b = "any bracket",
  q = "any quote",
  a = "argument",
  f = "function",
  u = "function call",
  ["?"] = "ask for left and right edges",
}
local builtin = {
  ["("] = "parentheses",
  ["["] = "brackets",
  ["{"] = "braces",
  ["<"] = "angle brackets",
  ['"'] = "double quotes",
  ["'"] = "single quotes",
  ["`"] = "backticks",
  t = "tag",
}

local labels = {}
for _, prefix in ipairs({ "i", "a" }) do
  for id, label in pairs(mini_only) do
    labels[prefix .. id] = label
  end
end
for _, prefix in ipairs({ "iN", "aN", "iL", "aL" }) do
  for _, list in ipairs({ mini_only, builtin }) do
    for id, label in pairs(list) do
      labels[prefix .. id] = label
    end
  end
end
return labels
