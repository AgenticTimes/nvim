-- 键位使用追踪：记录你按过哪些键位（自定义 + lazy 插件键位），并找出
-- "定义了但从未用过"的功能，用于改善 nvim 使用习惯。
--
-- 原理：在 vim.keymap.set 上装透明 shim —— 定义时把 function rhs 包一层
-- 打点闭包（string rhs 无法拦截，只登记不统计）。lazy.nvim 的 keys= 同样
-- 走 vim.keymap.set，因此插件键位也在覆盖范围内。
--
-- 数据（stdpath("state") 下）：
--   keymap-usage.jsonl      每次触发一行 {"t":时间,"m":模式,"k":键,"d":描述}
--   keymap-usage-defs.json  退出时的键位注册表快照（最后一次会话的完整定义）
--
-- 命令：:KeymapUsage [天数]   查看报告（默认近 30 天），快捷键 <Leader>u
local M = {}

local installed = false
local log_path, defs_path
local defs = {} -- [mode .. "|" .. lhs] = { desc = string, tracked = boolean }

local function paths()
  if not log_path then
    local dir = vim.fn.stdpath("state")
    log_path = dir .. "/keymap-usage.jsonl"
	defs_path = dir .. "/keymap-usage-defs.json"
  end
  return log_path, defs_path
end

---打点（记录一次按键触发）。整体 pcall：日志绝不能弄坏按键本身。
function M.record(mode, lhs, desc)
  pcall(function()
    local lp = select(1, paths())
    local f = io.open(lp, "a")
    if not f then
      return
    end
    f:write(string.format(
      '{"t":%d,"m":%s,"k":%s,"d":%s}\n',
      os.time(),
      vim.json.encode(mode or ""),
      vim.json.encode(lhs or ""),
      vim.json.encode(desc or "")
    ))
    f:close()
  end)
end

local function dump_defs()
  local ok = pcall(function()
    local _, dp = paths()
    local w = io.open(dp, "w")
    if not w then
      return
    end
    w:write(vim.json.encode(defs))
    w:close()
  end)
  return ok
end

---安装 vim.keymap.set shim。必须在 core.keymaps 与 plugins 之前调用。
function M.setup()
  if installed then
    return
  end
  installed = true

  local orig = vim.keymap.set
  vim.keymap.set = function(modes, lhs, rhs, opts)
    pcall(function()
      local modes_l = type(modes) == "table" and modes or { modes }
      local desc = opts and opts.desc or ""
      if type(rhs) == "function" then
        local frhs = rhs
        rhs = function(...)
          M.record(type(modes_l[1]) == "string" and modes_l[1] or "n", lhs, desc)
          return frhs(...)
        end
      end
      for _, m in ipairs(modes_l) do
        defs[m .. "|" .. lhs] = { desc = desc, tracked = type(rhs) == "function" }
      end
    end)
    return orig(modes, lhs, rhs, opts)
  end

  vim.api.nvim_create_autocmd("VimLeavePre", {
    callback = function()
      dump_defs()
    end,
  })

  vim.api.nvim_create_user_command("KeymapUsage", function(o)
    M.report(tonumber(o.args) or 30)
  end, { nargs = "?", desc = "键位使用统计" })
end

-- ── 报告 ─────────────────────────────────────────────────────────

local function load_defs()
  local list = {}
  local ok = pcall(function()
    local _, dp = paths()
    local f = io.open(dp, "r")
    if f then
      local data = f:read("*a")
      f:close()
      local decoded = vim.json.decode(data)
      for id, d in pairs(decoded) do
        list[#list + 1] = {
          id = id,
          desc = d.desc or "",
          tracked = d.tracked,
        }
      end
    end
  end)
  -- 本会话新定义的也并进来（defs 优先）
  for id, d in pairs(defs) do
    local found
    for _, it in ipairs(list) do
      if it.id == id then
        it.desc, it.tracked = d.desc, d.tracked
        found = true
        break
      end
    end
    if not found then
      list[#list + 1] = { id = id, desc = d.desc, tracked = d.tracked }
    end
  end
  return ok and list or list
end

local function load_usage(days)
  -- 返回 { [id] = { n=次数, last=最近时间, desc=描述 } }（近 N 天）
  local counts = {}
  local cutoff = os.time() - days * 86400
  local total = 0
  pcall(function()
    local lp = paths()
    local f = io.open(lp, "r")
    if not f then
      return
    end
    for line in f:lines() do
      local ok, ev = pcall(vim.json.decode, line)
      if ok and type(ev) == "table" and (ev.t or 0) >= cutoff then
        local id = (ev.m or "") .. "|" .. (ev.k or "")
        local c = counts[id]
        if not c then
          c = { n = 0, last = 0, desc = ev.d or "" }
          counts[id] = c
        end
        c.n = c.n + 1
        c.last = math.max(c.last, ev.t or 0)
        total = total + 1
      end
    end
    f:close()
  end)
  return counts, total
end

local function fmt_last(t)
  if t == 0 then
    return "从未"
  end
  local d = math.floor((os.time() - t) / 86400)
  if d == 0 then
    return "今天"
  elseif d == 1 then
    return "昨天"
  end
  return d .. " 天前"
end

---展示报告：🔥 常用 TOP + 💤 定义了但从未用过（可追踪的）。
function M.report(days)
  days = days or 30
  local usage, total = load_usage(days)
  local defs_list = load_defs()

  -- 常用 TOP：按次数排序
  local hot = {}
  for id, c in pairs(usage) do
    hot[#hot + 1] = { id = id, n = c.n, last = c.last, desc = c.desc }
  end
  table.sort(hot, function(a, b)
    return a.n > b.n
  end)

  -- 从未用过：本会话/快照里 tracked=true 但 0 次的
  local cold = {}
  for _, d in ipairs(defs_list) do
    if d.tracked and not usage[d.id] then
      cold[#cold + 1] = d
    end
  end
  table.sort(cold, function(a, b)
    return a.id < b.id
  end)

  local lines = {
    "📊 键位使用统计（近 " .. days .. " 天，共 " .. total .. " 次触发）",
    string.rep("─", 66),
    "🔥 最常用 TOP 20",
  }
  if #hot == 0 then
    lines[#lines + 1] = "  （暂无记录 —— 打点只对 function 型键位生效，先用几天再来）"
  end
  for i, h in ipairs(hot) do
    if i > 20 then
      break
    end
    local mode, key = h.id:match("^(.-)|(.*)$")
    lines[#lines + 1] = string.format(
      "  %4d×  %-4s %-18s %s",
      h.n,
      "[" .. mode .. "]",
      key,
      h.desc ~= "" and h.desc or ""
    )
  end
  lines[#lines + 1] = ""
  lines[#lines + 1] = "💤 定义了但从未用过（前 40，可能藏着被你遗忘的好功能）"
  if #cold == 0 then
    lines[#lines + 1] = "  （无 —— 每个可追踪键位都按过）"
  end
  for i, d in ipairs(cold) do
    if i > 40 then
      lines[#lines + 1] = "  … 还有 " .. (#cold - 40) .. " 个"
      break
    end
    local mode, key = d.id:match("^(.-)|(.*)$")
    lines[#lines + 1] = string.format(
      "  %-4s %-22s %s",
      "[" .. mode .. "]",
      key,
      d.desc ~= "" and d.desc or ""
    )
  end

  -- 浮窗
  local width = 70
  local height = math.min(#lines + 1, vim.o.lines - 6)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    row = math.floor((vim.o.lines - height) / 2),
    col = math.floor((vim.o.columns - width) / 2),
    border = "rounded",
    style = "minimal",
    title = " KeymapUsage ",
    title_pos = "center",
  })
  local opts = { buffer = buf, silent = true }
  vim.keymap.set("n", "q", function()
    vim.api.nvim_win_close(win, true)
  end, opts)
  vim.keymap.set("n", "<Esc>", function()
    vim.api.nvim_win_close(win, true)
  end, opts)
end

return M
