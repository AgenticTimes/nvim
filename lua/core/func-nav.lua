-- Func-nav: jump to the definition of the function the cursor is inside.
-- Powered by treesitter: works for Go / Python / Lua / C / Java / Rust style
-- grammars via generic node-type matching; falls back gracefully.
--
-- Keys (bound in core/keymaps.lua):
--   [F  → current function's name (cursor can be anywhere in the body)
--   [f  → previous function definition in buffer
--   ]f  → next function definition in buffer
local M = {}

--- Does this node look like a function definition/declaration?
--- Matches function_declaration / function_definition / method_declaration /
--- method_definition / func_declaration / function_item (rust) /
--- function_statement etc. Deliberately NOT func_literal / arrow_function:
--- those are anonymous, and climbing past them reaches the named function.
local function is_func_node(node)
  local t = node:type():lower()
  -- NB: "method_declaration" contains no "func" substring — match either
  -- stem, then require a definition-ish suffix (keeps method_index,
  -- func_literal and arrow_function out).
  local looks_func = t:find("func") ~= nil or t:find("method") ~= nil
  if not looks_func then
    return false
  end
  return t:find("decl") ~= nil
    or t:find("def") ~= nil
    or t:find("statement") ~= nil
    or t:find("item") ~= nil
end

--- Row (0-based) to land on for a function node: the name child when
--- possible (that's the definition point), else the node's first line.
local function func_target_row(buf, node)
  -- 1) field "name" child: Go / Python / Lua all have it.
  for child, field in node:iter_children() do
    if child:named() and field == "name" then
      return (select(1, child:start()))
    end
  end
  -- 2) shallow DFS for the first identifier (C buries the name inside
  -- declarator → function_declarator → declarator → identifier).
  local found
  local function dfs(n, depth)
    if found or depth > 4 then
      return
    end
    for c in n:iter_children() do
      if c:named() then
        if c:type() == "identifier" or c:type() == "field_identifier" then
          found = (select(1, c:start()))
          return
        end
        dfs(c, depth + 1)
        if found then
          return
        end
      end
    end
  end
  dfs(node, 0)
  if found then
    return found
  end
  -- 3) fall back to the node's own first line.
  return (select(1, node:start()))
end

local function parser_root(buf)
  buf = buf or 0
  local ok, parser = pcall(vim.treesitter.get_parser, buf)
  if not ok or not parser then
    return nil
  end
  local ok2, trees = pcall(function()
    return parser:parse()
  end)
  if not ok2 or type(trees) ~= "table" or not trees[1] then
    return nil
  end
  return trees[1]:root()
end

--- All function-like nodes in the buffer, in document order.
local function collect_funcs(buf)
  local root = parser_root(buf)
  if not root then
    return {}
  end
  local out = {}
  local function walk(n)
    for c in n:iter_children() do
      if c:named() then
        if is_func_node(c) then
          out[#out + 1] = c
        end
        walk(c)
      end
    end
  end
  walk(root)
  return out
end

local function goto_row(row)
  if row then
    vim.api.nvim_win_set_cursor(0, { row + 1, 0 })
    vim.cmd("normal! zz")
  end
end

--- [F: jump to the name of the function containing the cursor.
function M.jump_current()
  local buf = vim.api.nvim_get_current_buf()
  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  row = row - 1
  if col == 0 then
    -- Zero-width queries at column 0 (indentation whitespace) return nil;
    -- land on the first non-blank char of the line instead.
    local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
    local first = line:find("%S")
    col = first and (first - 1) or 0
  end
  -- headless / no-highlighter scenarios: get_node does not parse by itself.
  if not parser_root(buf) then
    vim.notify("func-nav: no treesitter parser for this buffer", vim.log.levels.WARN)
    return
  end
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = buf, pos = { row, col }, ignore_injections = false })
  if not ok or not node then
    vim.notify("func-nav: no treesitter parser for this buffer", vim.log.levels.WARN)
    return
  end
  while node do
    if is_func_node(node) then
      goto_row(func_target_row(0, node))
      return
    end
    node = node:parent()
  end
  vim.notify("func-nav: cursor is not inside a function", vim.log.levels.INFO)
end

local function jump_prev_next(delta)
  local funcs = collect_funcs(0)
  if #funcs == 0 then
    vim.notify("func-nav: no functions found in buffer", vim.log.levels.INFO)
    return
  end
  local row = vim.api.nvim_win_get_cursor(0)[1] - 1
  local target
  if delta < 0 then
    for i = #funcs, 1, -1 do
      if (select(1, funcs[i]:start())) < row then
        target = funcs[i]
        break
      end
    end
  else
    for i = 1, #funcs do
      if (select(1, funcs[i]:start())) > row then
        target = funcs[i]
        break
      end
    end
  end
  if not target then
    vim.notify(delta < 0 and "func-nav: already at first function" or "func-nav: already at last function", vim.log.levels.INFO)
    return
  end
  goto_row(func_target_row(0, target))
end

--- [f
function M.jump_prev()
  jump_prev_next(-1)
end

--- ]f
function M.jump_next()
  jump_prev_next(1)
end

return M
