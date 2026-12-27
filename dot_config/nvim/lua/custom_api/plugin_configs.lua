---@class custom_api.plugin_configs
---Reads the plugin list file for where each plugin is configured.
local M = {}

---@class custom_api.plugin_configs.place
---@field file string
---@field row integer 1-based
---@field col integer 0-based

local FIELDS =
  vim.treesitter.query.parse("lua", "(table_constructor (field name: (identifier) @key value: (_) @value))")
local STRINGS = vim.treesitter.query.parse("lua", "(string content: (string_content) @content)")

---The file of setup module `setup.<module>`, when it exists.
function M.setup_file(module)
  local file = vim.fs.joinpath(vim.fn.stdpath("config"), "lua", "setup", (module:gsub("%.", "/")) .. ".lua")
  return vim.fn.filereadable(file) == 1 and file or nil
end

---The last string literal inside a node, so `stdpath("data") .. "/paired/pns"` gives `/paired/pns`.
local function last_string(node, text)
  local last
  for _, found in STRINGS:iter_captures(node, text) do
    last = vim.treesitter.get_node_text(found, text)
  end
  return last
end

---Names each plugin entry the way packtools does: `name`, else the last part of `src` or `dir`.
local function name_of(fields, text)
  local named = fields.name and last_string(fields.name, text)
  if named then
    return named
  end
  local src = fields.src and last_string(fields.src, text)
  if src then
    return (src:match("([^/:]+)/*$"):gsub("%.git$", ""))
  end
  local dir = fields.dir and last_string(fields.dir, text)
  return dir and dir:match("([^/]+)/*$")
end

local function place_of(node, file)
  local row, col = node:range()
  return { file = file, row = row + 1, col = col }
end

---Where an entry's setup lives: the setup file it requires, else the `setup` field itself, else the entry.
local function config_of(fields, text, list_file)
  local start = fields.src or fields.dir
  if not fields.setup then
    return place_of(start, list_file)
  end
  local written = vim.treesitter.get_node_text(fields.setup, text)
  local module = written:match("^setup_from%(%s*[\"']([^\"']+)[\"']%s*%)$")
    or written:match("^require%(%s*[\"']setup%.([^\"']+)[\"']%s*%)$")
  local file = module and M.setup_file(module)
  return file and { file = file, row = 1, col = 0 } or place_of(fields.setup, list_file)
end

---Each entry of the plugin list file, by plugin name, with where its configuration is.
---@param list_file string
---@return table<string, custom_api.plugin_configs.place>
function M.configs(list_file)
  local ok, lines = pcall(vim.fn.readfile, list_file)
  if not ok then
    return {}
  end
  local text = table.concat(lines, "\n")
  local root = vim.treesitter.get_string_parser(text, "lua"):parse()[1]:root()
  -- Only the returned list, so a table a helper function builds is never taken for an entry.
  local list
  for child in root:iter_children() do
    list = child:type() == "return_statement" and child or list
  end
  if not list then
    return {}
  end

  local tables = {}
  for _, match in FIELDS:iter_matches(list, text) do
    local key, value
    for id, nodes in pairs(match) do
      local node = nodes[#nodes]
      if FIELDS.captures[id] == "key" then
        key = node
      else
        value = node
      end
    end
    local owner = key:parent():parent()
    local fields = tables[owner:id()] or {}
    tables[owner:id()] = fields
    fields[vim.treesitter.get_node_text(key, text)] = value
  end

  local configs = {}
  for _, fields in pairs(tables) do
    local name = (fields.src or fields.dir) and name_of(fields, text)
    if name then
      configs[name] = config_of(fields, text, list_file)
    end
  end
  return configs
end

return M
