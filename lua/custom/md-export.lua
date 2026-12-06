-- Markdown → HTML 导出（纯 Lua，无外部依赖）
-- 用途：<Leader>mp 的降级路径。markdown-preview.nvim 未构建（缺 node 或预编译包）时，
--       把当前 buffer 渲染为自包含 HTML，再用系统默认浏览器打开。
-- 覆盖：标题 / 段落 / 围栏代码（含 mermaid）/ 行内代码 / 粗体斜体删除线 /
--       链接 / 图片（相对路径转 file:// 绝对路径）/ 有序无序列表 / 引用 /
--       GFM 表格 / 分隔线。
-- 不改源文件：HTML 写到 stdpath("cache")/md-preview/<sha256 前缀>.html

local M = {}

local CSS = [[
:root { color-scheme: light dark; }
body { margin: 0 auto; max-width: 980px; padding: 2rem 1.5rem 6rem;
  font: 16px/1.65 -apple-system, "Segoe UI", Roboto, "Helvetica Neue", "PingFang SC", "Microsoft YaHei", sans-serif;
  color: #24292f; background: #ffffff; }
@media (prefers-color-scheme: dark) {
  body { color: #d4d4d4; background: #1e1e1e; }
  a { color: #58a6ff; }
  h1, h2 { border-bottom-color: #3c3c3c; }
  th, td { border-color: #3c3c3c; }
  blockquote { color: #9da5b4; border-left-color: #3c3c3c; }
}
h1, h2, h3, h4, h5, h6 { line-height: 1.25; margin: 1.6em 0 0.6em; }
h1 { font-size: 1.9em; border-bottom: 1px solid #d0d7de; padding-bottom: 0.3em; }
h2 { font-size: 1.5em; border-bottom: 1px solid #d0d7de; padding-bottom: 0.3em; }
h3 { font-size: 1.25em; }
a { color: #0969da; }
code { font-family: ui-monospace, SFMono-Regular, Consolas, "Liberation Mono", monospace;
  font-size: 0.9em; background: rgba(175,184,193,0.2); padding: 0.15em 0.35em; border-radius: 4px; }
pre { background: rgba(175,184,193,0.15); padding: 0.9rem 1rem; border-radius: 6px; overflow: auto; }
pre code { background: none; padding: 0; }
blockquote { margin: 0 0 1em; padding: 0 1em; color: #57606a; border-left: 0.25em solid #d0d7de; }
table { border-collapse: collapse; margin: 1em 0; display: block; overflow: auto; }
th, td { border: 1px solid #d0d7de; padding: 0.4em 0.7em; text-align: left; vertical-align: top; }
th { background: rgba(175,184,193,0.2); }
img { max-width: 100%; }
hr { border: 0; border-top: 1px solid #d0d7de; margin: 2em 0; }
.mermaid { background: rgba(175,184,193,0.1); }
]]

local function esc(s)
  s = tostring(s or "")
  s = s:gsub("&", "&amp;")
  s = s:gsub("<", "&lt;")
  s = s:gsub(">", "&gt;")
  s = s:gsub('"', "&quot;")
  return s
end

--- 绝对路径转 file:// URL（%20 处理空格，正斜杠）
local function file_url(path)
  local abs = vim.fn.fnamemodify(path, ":p")
  abs = abs:gsub("\\", "/")
  abs = abs:gsub(" ", "%%20")
  return "file:///" .. abs
end

--- 把 markdown 里的相对路径解析为可点击的 URL
local function resolve(basedir, target)
  if target:match("^%a[%w+.-]*:") then
    return target
  end
  if target:match("^#") then
    return target
  end
  if target:match("^[/\\]") or target:match("^%a:[/\\]") then
    return file_url(target)
  end
  return file_url(basedir .. "/" .. target)
end

--- 行内渲染：先抽出 `code`，避免其中的 * _ [ ] 被后续规则改写
local function inline(text, basedir)
  local codes = {}
  local out = text:gsub("`([^`]+)`", function(code)
    codes[#codes + 1] = code
    return "\1" .. #codes .. "\1"
  end)
  out = esc(out)
  out = out:gsub("!%[([^%]]*)%]%(([^%s%)]+)[^%)]*%)", function(alt, src)
    return string.format('<img src="%s" alt="%s">', resolve(basedir, src), alt)
  end)
  out = out:gsub("%[([^%]]*)%]%(([^%s%)]+)[^%)]*%)", function(txt, href)
    return string.format('<a href="%s">%s</a>', resolve(basedir, href), txt)
  end)
  out = out:gsub("%*%*([^%*]+)%*%*", "<strong>%1</strong>")
  out = out:gsub("__([^_]+)__", "<strong>%1</strong>")
  out = out:gsub("%*([^%*]+)%*", "<em>%1</em>")
  out = out:gsub("~~([^~]+)~~", "<del>%1</del>")
  out = out:gsub("\1(%d+)\1", function(n)
    return "<code>" .. esc(codes[tonumber(n)] or "") .. "</code>"
  end)
  return out
end

--- 把 markdown 文本渲染为 HTML 片段
---@param md string
---@param basedir string 源文件所在目录（解析相对图片/链接）
---@return string
function M.body(md, basedir)
  local lines = vim.split(md, "\n", { plain = true })
  local out = {}
  local para = {}
  local lists = {}
  local i = 1

  local function flush_para()
    if #para > 0 then
      out[#out + 1] = "<p>" .. inline(table.concat(para, "\n"), basedir) .. "</p>"
      para = {}
    end
  end

  local function close_lists()
    while #lists > 0 do
      out[#out + 1] = "</" .. table.remove(lists) .. ">"
    end
  end

  local function open_list(kind)
    if lists[#lists] == kind then
      return
    end
    close_lists()
    lists[#lists + 1] = kind
    out[#out + 1] = "<" .. kind .. ">"
  end

  local function split_row(row)
    row = row:gsub("^%s*|", ""):gsub("|%s*$", "")
    local cells = {}
    for cell in (row .. "|"):gmatch("(.-)|") do
      cells[#cells + 1] = vim.trim(cell)
    end
    return cells
  end

  while i <= #lines do
    local line = vim.trim(lines[i])
    local fence = line:match("^```(.*)$") or line:match("^~~~(.*)$")
    local level, heading = line:match("^(#+)%s+(.*)$")

    if fence then
      -- 围栏代码块
      local lang = vim.trim(fence)
      local body = {}
      i = i + 1
      while i <= #lines do
        local cur = vim.trim(lines[i])
        if cur:match("^```%s*$") or cur:match("^~~~%s*$") then
          break
        end
        body[#body + 1] = lines[i]
        i = i + 1
      end
      i = i + 1
      flush_para()
      close_lists()
      local code = table.concat(body, "\n")
      if lang == "mermaid" then
        out[#out + 1] = '<pre class="mermaid">' .. esc(code) .. "</pre>"
      else
        out[#out + 1] = string.format('<pre><code class="language-%s">%s</code></pre>', esc(lang), esc(code))
      end
    elseif line == "" then
      flush_para()
      close_lists()
      i = i + 1
    elseif level then
      flush_para()
      close_lists()
      local n = math.min(#level, 6)
      out[#out + 1] = string.format("<h%d>%s</h%d>", n, inline(heading, basedir), n)
      i = i + 1
    elseif line:match("^%-%-%-+$") or line:match("^%*%*%*+$") or line:match("^___+$") then
      flush_para()
      close_lists()
      out[#out + 1] = "<hr>"
      i = i + 1
    elseif line:match("^>") then
      flush_para()
      close_lists()
      local quoted = {}
      while i <= #lines and vim.trim(lines[i]):match("^>") do
        quoted[#quoted + 1] = vim.trim((vim.trim(lines[i]):gsub("^>%s?", "")))
        i = i + 1
      end
      out[#out + 1] = "<blockquote><p>" .. inline(table.concat(quoted, "\n"), basedir) .. "</p></blockquote>"
    elseif line:match("^|") and (function()
        local nxt = lines[i + 1] and vim.trim(lines[i + 1]) or ""
        return nxt ~= "" and nxt:find("%-") ~= nil and nxt:match("^|?[%s:%-|]+$") ~= nil
      end)() then
      flush_para()
      close_lists()
      local header = split_row(line)
      i = i + 2
      local rows = {}
      while i <= #lines and vim.trim(lines[i]):match("^|") do
        rows[#rows + 1] = split_row(vim.trim(lines[i]))
        i = i + 1
      end
      local t = { "<table><thead><tr>" }
      for _, cell in ipairs(header) do
        t[#t + 1] = "<th>" .. inline(cell, basedir) .. "</th>"
      end
      t[#t + 1] = "</tr></thead><tbody>"
      for _, row in ipairs(rows) do
        t[#t + 1] = "<tr>"
        for _, cell in ipairs(row) do
          t[#t + 1] = "<td>" .. inline(cell, basedir) .. "</td>"
        end
        t[#t + 1] = "</tr>"
      end
      t[#t + 1] = "</tbody></table>"
      out[#out + 1] = table.concat(t)
    elseif line:match("^[%-%+%*]%s+") then
      flush_para()
      open_list("ul")
      out[#out + 1] = "<li>" .. inline(line:gsub("^[%-%+%*]%s+", ""), basedir) .. "</li>"
      i = i + 1
    elseif line:match("^%d+[%.%)]%s+") then
      flush_para()
      open_list("ol")
      out[#out + 1] = "<li>" .. inline(line:gsub("^%d+[%.%)]%s+", ""), basedir) .. "</li>"
      i = i + 1
    else
      para[#para + 1] = line
      i = i + 1
    end
  end

  flush_para()
  close_lists()
  return table.concat(out, "\n")
end

--- 拼完整 HTML 文档
---@return string
function M.html(md, basedir, title)
  local parts = {
    "<!DOCTYPE html>",
    '<html lang="zh-CN"><head><meta charset="utf-8">',
    '<meta name="viewport" content="width=device-width, initial-scale=1">',
    "<title>" .. esc(title or "Markdown") .. "</title>",
    "<style>" .. CSS .. "</style>",
    "</head><body>",
    M.body(md, basedir),
    '<script type="module">',
    "import mermaid from 'https://cdn.jsdelivr.net/npm/mermaid@10/dist/mermaid.esm.min.mjs';",
    "mermaid.initialize({ startOnLoad: true });",
    "</script>",
    "</body></html>",
  }
  return table.concat(parts, "\n")
end

--- 用系统默认浏览器打开文件
function M.open(path)
  local url = file_url(path)
  local cmd
  if vim.fn.has("win32") == 1 then
    cmd = { "cmd.exe", "/c", "start", "", url }
  elseif vim.fn.has("mac") == 1 then
    cmd = { "open", url }
  else
    cmd = { "xdg-open", url }
  end
  vim.fn.jobstart(cmd, { detach = true })
end

--- 渲染当前 buffer（含未保存内容）并（可选）打开浏览器
---@param opts table|nil { open: boolean }
---@return string html 路径
function M.preview(opts)
  opts = opts or {}
  local src = vim.api.nvim_buf_get_name(0)
  if src == "" then
    src = vim.fn.getcwd() .. "/untitled.md"
  end
  local basedir = vim.fn.fnamemodify(src, ":h")
  local title = vim.fn.fnamemodify(src, ":t")
  local md = table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), "\n")
  local page = M.html(md, basedir, title)

  local dir = vim.fn.stdpath("cache") .. "/md-preview"
  vim.fn.mkdir(dir, "p")
  local out = dir .. "/" .. vim.fn.sha256(src):sub(1, 12) .. ".html"
  vim.fn.writefile(vim.split(page, "\n", { plain = true }), out)

  if opts.open ~= false then
    M.open(out)
  end
  return out
end

return M

