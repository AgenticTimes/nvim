-- Markdown 浏览器预览：markdown-preview.nvim 为主路径，纯 Lua HTML 导出为兜底
-- 本模块只提供动作，不改动第三方插件源码。
local M = {}

--------------------------------------------------------------- 环境探测

--- 平台标识，命名规则与 markdown-preview.nvim 的 mkdp#util#get_platform 一致
function M.platform()
  if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
    return "win"
  end
  if vim.fn.has("mac") == 1 or vim.fn.has("macunix") == 1 then
    local arch = (vim.fn.systemlist({ "arch" })[1] or ""):lower()
    if arch:find("arm64", 1, true) then
      return "macos-arm64"
    end
    return "macos"
  end
  return "linux"
end

--- 已编译的预览二进制路径；nil 表示未编译
function M.binary()
  local want = "markdown-preview-" .. M.platform()
  local files = vim.api.nvim_get_runtime_file("app/bin/markdown-preview-*", true)
  for _, f in ipairs(files) do
    local base = vim.fn.fnamemodify(f, ":t")
    if (base == want or base == want .. ".exe") and vim.fn.executable(f) == 1 then
      return f
    end
  end
  return nil
end

function M.has_node()
  return vim.fn.executable("node") == 1
end

--- markdown-preview.nvim 的运行条件：有二进制或有 node
function M.can_use_mkdp()
  return M.binary() ~= nil or M.has_node()
end

--- 服务状态：1 = 运行中，-1 = 未启动
function M.server_status()
  if vim.fn.exists("*mkdp#rpc#get_server_status") == 1 then
    local ok, st = pcall(vim.fn["mkdp#rpc#get_server_status"])
    if ok then
      return st
    end
  end
  return -1
end

--- 诊断信息（<Leader>mD）
function M.doctor()
  local out = {}
  local ft = vim.bo.filetype
  out[#out + 1] = "filetype: " .. (ft == "" and "<none>" or ft)
  out[#out + 1] = "platform: " .. M.platform()
  out[#out + 1] = "binary:   " .. (M.binary() or "<未编译，执行 <Leader>mb>")
  local bins = vim.api.nvim_get_runtime_file("app/bin/markdown-preview-*", true)
  if #bins == 0 then
    out[#out + 1] = "app/bin:  <empty>"
  else
    for _, f in ipairs(bins) do
      out[#out + 1] = "app/bin:  " .. vim.fn.fnamemodify(f, ":t")
    end
  end
  if M.has_node() then
    out[#out + 1] = "node:     " .. ((vim.fn.systemlist({ "node", "-v" })[1]) or "?")
  else
    out[#out + 1] = "node:     <未安装>"
  end
  out[#out + 1] = "server:   " .. (M.server_status() == 1 and "running" or "stopped")
  out[#out + 1] = "mkdp 可用: " .. (M.can_use_mkdp() and "yes" or "no（用兜底渲染）")
  return table.concat(out, "\n")
end

--------------------------------------------------------------- 打开浏览器

local function open_path(path)
  if vim.ui and vim.ui.open then
    local ok, res = pcall(vim.ui.open, path)
    if ok and res then
      return true
    end
  end
  local cmd
  if vim.fn.has("win32") == 1 or vim.fn.has("win64") == 1 then
    cmd = { "cmd.exe", "/c", "start", "", path }
  elseif vim.fn.has("mac") == 1 then
    cmd = { "open", path }
  else
    cmd = { "xdg-open", path }
  end
  local ok = pcall(vim.fn.jobstart, cmd, { detach = true })
  return ok
end
M.open_path = open_path

--------------------------------------------------------------- 兜底：HTML 导出

local function esc(s)
  s = s:gsub("&", "&amp;")
  s = s:gsub("<", "&lt;")
  s = s:gsub(">", "&gt;")
  return s
end

--- 相对图片/链接转成 file:// 绝对地址，浏览器才能显示本地图片
local function abs_src(src, base)
  local s = vim.trim(src)
  if s:match("^%a[%w+.-]*://") or s:match("^data:") or s:match("^//") then
    return s
  end
  if not s:match("^%a:[/\\]") and not s:match("^/") then
    s = base .. "/" .. s
  end
  s = vim.fn.fnamemodify(s, ":p"):gsub("\\", "/")
  return "file:///" .. s
end

local function inline(text, base)
  local s = esc(text)
  s = s:gsub("`([^`]+)`", "<code>%1</code>")
  s = s:gsub("!%[([^%]]*)%]%((.-)%)", function(alt, src)
    return string.format('<img alt="%s" src="%s">', alt, abs_src(src, base))
  end)
  s = s:gsub("%[([^%]]*)%]%((.-)%)", '<a href="%2">%1</a>')
  s = s:gsub("%*%*([^*]+)%*%*", "<strong>%1</strong>")
  s = s:gsub("__([^_]+)__", "<strong>%1</strong>")
  s = s:gsub("%*([^*]+)%*", "<em>%1</em>")
  return s
end

local function is_table_row(line)
  return line:match("^%s*|") ~= nil
end

local function is_table_sep(line)
  return line:match("^%s*|?[%s:%-|]+$") ~= nil and line:find("%-") ~= nil
end

local function split_row(line)
  local cells = {}
  local body = vim.trim(line):gsub("^|", ""):gsub("|$", "")
  for cell in (body .. "|"):gmatch("(.-)|") do
    cells[#cells + 1] = vim.trim(cell)
  end
  return cells
end

--- 块级渲染：标题 / 列表 / 表格 / 代码 / 引用 / 分隔线 / 段落
local function render(lines, base)
  local out, i, n = {}, 1, #lines
  local buf = {}

  local function flush()
    if #buf > 0 then
      out[#out + 1] = "<p>" .. inline(table.concat(buf, " "), base) .. "</p>"
      buf = {}
    end
  end

  while i <= n do
    local line = lines[i]
    local fence = line:match("^```(%w*)")

    if fence then
      flush()
      local code, i0 = {}, i + 1
      i = i + 1
      while i <= n and not lines[i]:match("^```") do
        code[#code + 1] = lines[i]
        i = i + 1
      end
      i = math.min(i + 1, n + 1)
      local cls = (i0 > 0 and fence ~= "") and (' class="language-' .. fence .. '"') or ""
      out[#out + 1] = "<pre><code" .. cls .. ">" .. esc(table.concat(code, "\n")) .. "</code></pre>"
    elseif line:match("^%s*$") then
      flush()
      i = i + 1
    elseif line:match("^#+") then
      flush()
      local hashes, text = line:match("^(#+)%s*(.*)$")
      local lv = math.min(#hashes, 6)
      out[#out + 1] = string.format("<h%d>%s</h%d>", lv, inline(text, base), lv)
      i = i + 1
    elseif line:match("^%s*[-*_][-*_][-*_]+%s*$") then
      flush()
      out[#out + 1] = "<hr>"
      i = i + 1
    elseif line:match("^%s*>") then
      flush()
      local quote = {}
      while i <= n and lines[i]:match("^%s*>") do
        quote[#quote + 1] = (lines[i]:gsub("^%s*>%s?", ""))
        i = i + 1
      end
      out[#out + 1] = "<blockquote>" .. inline(table.concat(quote, " "), base) .. "</blockquote>"
    elseif is_table_row(line) then
      flush()
      local rows = {}
      while i <= n and is_table_row(lines[i]) do
        if not is_table_sep(lines[i]) then
          rows[#rows + 1] = split_row(lines[i])
        end
        i = i + 1
      end
      local html = { "<table>" }
      for r, cells in ipairs(rows) do
        local tag = (r == 1) and "th" or "td"
        local tr = {}
        for _, cell in ipairs(cells) do
          tr[#tr + 1] = "<" .. tag .. ">" .. inline(cell, base) .. "</" .. tag .. ">"
        end
        html[#html + 1] = "<tr>" .. table.concat(tr) .. "</tr>"
      end
      html[#html + 1] = "</table>"
      out[#out + 1] = table.concat(html, "\n")
    elseif line:match("^%s*[-*+]%s") then
      flush()
      local items = {}
      while i <= n and lines[i]:match("^%s*[-*+]%s") do
        items[#items + 1] = inline((lines[i]:gsub("^%s*[-*+]%s+", "")), base)
        i = i + 1
      end
      out[#out + 1] = "<ul><li>" .. table.concat(items, "</li><li>") .. "</li></ul>"
    elseif line:match("^%s*%d+[%.%)]%s") then
      flush()
      local items = {}
      while i <= n and lines[i]:match("^%s*%d+[%.%)]%s") do
        items[#items + 1] = inline((lines[i]:gsub("^%s*%d+[%.%)]%s+", "")), base)
        i = i + 1
      end
      out[#out + 1] = "<ol><li>" .. table.concat(items, "</li><li>") .. "</li></ol>"
    else
      buf[#buf + 1] = vim.trim(line)
      i = i + 1
    end
  end

  flush()
  return table.concat(out, "\n")
end

local CSS = table.concat({
  "body{max-width:960px;margin:0 auto;padding:24px 32px;font:16px/1.65 -apple-system,'Segoe UI',"
    .. "'Microsoft YaHei',sans-serif;color:#1f2328;background:#fff}",
  "h1,h2,h3,h4,h5,h6{margin:1.6em 0 .6em;line-height:1.3}",
  "h1{border-bottom:1px solid #e5e7eb;padding-bottom:.3em}",
  "h2{border-bottom:1px solid #f0f1f3;padding-bottom:.25em}",
  "table{border-collapse:collapse;margin:1em 0;display:block;overflow:auto}",
  "th,td{border:1px solid #d0d7de;padding:6px 12px;vertical-align:top}",
  "th{background:#f6f8fa}",
  "tr:nth-child(2n) td{background:#fbfcfd}",
  "code{background:#f6f8fa;padding:.15em .35em;border-radius:4px;font-size:88%}",
  "pre{background:#f6f8fa;padding:14px;border-radius:6px;overflow:auto}",
  "pre code{background:none;padding:0}",
  "blockquote{margin:1em 0;padding:.2em 1em;color:#57606a;border-left:4px solid #d0d7de}",
  "img{max-width:100%}",
  "a{color:#0969da;text-decoration:none}",
  "a:hover{text-decoration:underline}",
}, "\n")

--- 把当前缓冲区导出为 HTML；返回路径，失败返回 nil + 原因
function M.export_html()
  local path = vim.fn.expand("%:p")
  if path == "" then
    return nil, "缓冲区没有文件名，无法解析相对图片路径"
  end
  local base = vim.fn.fnamemodify(path, ":h")
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local title = vim.fn.fnamemodify(path, ":t")

  local html = table.concat({
    "<!doctype html>",
    '<html lang="zh-CN"><head><meta charset="utf-8">',
    '<meta name="viewport" content="width=device-width,initial-scale=1">',
    "<title>" .. esc(title) .. "</title>",
    "<style>",
    CSS,
    "</style></head><body>",
    render(lines, base),
    "</body></html>",
  }, "\n")

  local dir = vim.fn.stdpath("cache") .. "/md-preview"
  vim.fn.mkdir(dir, "p")
  local stem = vim.fn.fnamemodify(path, ":t:r"):gsub("[^%w%-_%.]", "_")
  local out_path = dir .. "/" .. stem .. "-" .. tostring(vim.fn.getpid()) .. ".html"
  local ok = pcall(vim.fn.writefile, vim.split(html, "\n", { plain = true }), out_path)
  if not ok then
    return nil, "写入失败：" .. out_path
  end
  return out_path
end

--- 兜底预览：导出 HTML 并用默认浏览器打开
function M.fallback(reason)
  local out_path, err = M.export_html()
  if not out_path then
    vim.notify("Markdown 预览失败：" .. reason .. "\n" .. err, vim.log.levels.ERROR)
    return false
  end
  open_path(out_path)
  vim.notify(
    "已用兜底渲染在浏览器打开（快照，不跟随编辑）：\n"
      .. out_path
      .. "\n原因："
      .. reason
      .. "\n完整渲染（含 mermaid）请执行 <Leader>mb 编译后重试",
    vim.log.levels.WARN,
    { title = "Markdown 预览" }
  )
  return true
end

--------------------------------------------------------------- 主入口

--- 切换浏览器预览：优先 markdown-preview.nvim，条件不满足时兜底导出 HTML
function M.toggle()
  pcall(vim.cmd, "Lazy load markdown-preview.nvim")

  if M.server_status() == 1 then
    pcall(vim.fn["mkdp#util#stop_preview"])
    vim.notify("Markdown 预览：已停止", vim.log.levels.INFO, { title = "Markdown 预览" })
    return
  end

  if not M.can_use_mkdp() then
    M.fallback("未编译 markdown-preview 二进制，且未找到 node")
    return
  end

  -- 首次调用只启动服务，服务就绪后必须再请求一次，浏览器才会打开
  pcall(vim.fn["mkdp#util#open_preview_page"])
  local tries = 0
  local function attempt()
    tries = tries + 1
    if M.server_status() == 1 then
      pcall(vim.fn["mkdp#util#open_preview_page"])
      return
    end
    if tries < 4 then
      vim.defer_fn(attempt, 800)
    else
      M.fallback("预览服务未能启动")
    end
  end
  vim.defer_fn(attempt, 800)
end

--- 停止预览
function M.stop()
  if M.server_status() == 1 then
    pcall(vim.fn["mkdp#util#stop_preview"])
    vim.notify("Markdown 预览：已停止", vim.log.levels.INFO, { title = "Markdown 预览" })
  else
    vim.notify("Markdown 预览未在运行", vim.log.levels.INFO, { title = "Markdown 预览" })
  end
end

return M
