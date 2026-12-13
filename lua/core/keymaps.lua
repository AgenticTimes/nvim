-- Doom Emacs风格快捷键 for Neovim
-- 基于Doom Emacs快捷键表的统一方案
-- Leader 为 Space，localleader 为逗号
--
-- 注意：
-- - mapleader/maplocalleader 在 init.lua 中设置（lazy.setup 之前）
-- - updatetime/timeoutlen 在 core/options.lua 中设置
-- - opencode 终端子系统在 core/keymaps/opencode.lua（require 时自动注册键位）

local map = require("core.keymaps.util").map
local safe_cmd = require("core.keymaps.util").safe_cmd
local fzf_lua = require("core.keymaps.util").fzf_lua

-- opencode 终端子系统（浮窗 toggle / t 模式转义 / 选区提取 / @file）
require("core.keymaps.opencode")

-- pi.nvim（pi coding agent 前端浮窗 / 模型 / 思考级别）
require("core.keymaps.pi")

-- ============================================================================
-- Doom Emacs风格快捷键 (SPC为Leader)
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Batch 1: SPC 根菜单（对齐 Doom +evil-bindings.el <leader> 顶层）
-- 冲突保留：SPC u* = Lazy/plugins（Doom 的 universal-argument 不覆盖）
-- ---------------------------------------------------------------------------
map("n", "<Leader>;", function()
  vim.ui.input({ prompt = "Eval: " }, function(expr)
    if not expr or expr == "" then
      return
    end
    local ok, result = pcall(vim.api.nvim_eval, expr)
    if not ok then
      local fn, err = load("return " .. expr)
      if not fn then
        ok, result = false, err
      else
        ok, result = pcall(fn)
      end
    end
    if ok then
      vim.notify(vim.inspect(result), vim.log.levels.INFO, { title = "Eval" })
    else
      vim.notify(tostring(result), vim.log.levels.ERROR, { title = "Eval" })
    end
  end)
end, { desc = "Eval expression" })

map("n", "<Leader>:", function()
  vim.ui.input({ prompt = "M-x " }, function(cmd)
    if cmd and cmd ~= "" then
      vim.cmd(cmd)
    end
  end)
end, { desc = "M-x" })

map("n", "<Leader>x", function()
  vim.cmd("enew")
  vim.bo.buftype = "nofile"
  vim.bo.bufhidden = "hide"
  vim.bo.swapfile = false
  vim.bo.filetype = "markdown"
  vim.api.nvim_buf_set_name(0, "scratch://" .. tostring(vim.api.nvim_get_current_buf()))
end, { desc = "Pop up scratch buffer" })

map("n", "<Leader>X", function()
  -- Org Capture 近似：追加到 data/doom-capture.md
  local path = vim.fn.stdpath("data") .. "/doom-capture.md"
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  local stamp = os.date("%Y-%m-%d %H:%M")
  vim.api.nvim_buf_set_lines(0, -1, -1, false, { "", "## " .. stamp, "" })
  vim.cmd("normal! G")
end, { desc = "Org Capture (notes file)" })

-- SPC w / SPC h 为前缀（window / help），具体子键在后续 batch；根级无需 leaf
map("n", "<Leader>~", function()
  local closed = false
  for _, win in ipairs(vim.api.nvim_list_wins()) do
    local cfg = vim.api.nvim_win_get_config(win)
    if cfg.relative ~= "" then
      pcall(vim.api.nvim_win_close, win, false)
      closed = true
    end
  end
  if not closed then
    pcall(vim.cmd, "ToggleTerm")
  end
end, { desc = "Toggle last popup" })

map("n", "<Leader>.", fzf_lua("files"), { desc = "Find file" })
map("n", "<Leader>,", fzf_lua("buffers"), { desc = "Switch workspace buffer" })
map("n", "<Leader><", fzf_lua("buffers"), { desc = "Switch buffer" })
map("n", "<Leader>`", "<cmd>buffer #<cr>", { desc = "Switch to last buffer" })
-- SPC TAB → workspace（batch 5）；last buffer 只用 SPC `

map("n", "<Leader>'", fzf_lua("resume"), { desc = "Resume last search" })
map("n", "<Leader>*", fzf_lua("grep_cword"), { desc = "Search for symbol in project" })
map("n", "<Leader>/", fzf_lua("grep"), { desc = "Search project" })
map("n", "<Leader><Leader>", fzf_lua("files"), { desc = "Find file in project" })
-- SPC RET：Arrow 工作集（见 plugins/editor.lua）；vim marks 仍用 SPC sm / SPC bm

map("n", "<Leader>?", function()
  local ok = pcall(vim.cmd, "Legendary")
  if not ok then
    local wk_ok, which_key = pcall(require, "which-key")
    if wk_ok then
      which_key.show("", { mode = "n" })
    end
  end
end, { desc = "Search all keybindings (legendary)" })

-- help 前缀起步（Doom SPC h）
map("n", "<Leader>hh", fzf_lua("help_tags"), { desc = "Help tags" })
map("n", "<Leader>hk", fzf_lua("keymaps"), { desc = "Describe keybindings" })

-- ============================================================================
-- Batch 2: SPC f / b / w / p（对齐 Doom file/buffer/window/project）
-- ============================================================================

local function open_scratch()
  vim.cmd("enew")
  vim.bo.buftype = "nofile"
  vim.bo.bufhidden = "hide"
  vim.bo.swapfile = false
  vim.bo.filetype = "markdown"
  pcall(vim.api.nvim_buf_set_name, 0, "scratch://" .. tostring(vim.api.nvim_get_current_buf()))
end

local function config_dir()
  return vim.fn.stdpath("config")
end

local function project_root()
  local ok, root = pcall(vim.fn.getcwd)
  if ok and root and root ~= "" then
    return root
  end
  return vim.fn.expand("%:p:h")
end

-- ---------- file (SPC f) ----------
map("n", "<Leader>ff", fzf_lua("files"), { desc = "Find file" })
map("n", "<Leader>fF", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.files({ cwd = vim.fn.expand("%:p:h") })
  end
end, { desc = "Find file from here" })
map("n", "<Leader>fd", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.files then
    fzf.files({ cwd = vim.fn.expand("%:p:h"), fd_opts = "--type d" })
  else
    vim.cmd("Explore")
  end
end, { desc = "Find directory" })
map("n", "<Leader>fr", fzf_lua("oldfiles"), { desc = "Recent files" })
map("n", "<Leader>fn", function()
  -- 默认前缀取当前文件所在目录（空 buffer 则取 cwd），可改成任意路径；
  -- 输入时有文件名补全；父目录不存在会自动逐级创建。
  local base = vim.fn.expand("%:p:h")
  if base == "" then
    base = vim.fn.getcwd()
  end
  local rel = vim.fn.input({ prompt = "新建文件: ", default = base .. "/", completion = "file" })
  if rel == "" then
    return
  end
  local path = vim.fn.expand(rel)
  if vim.uv.fs_stat(path) then
    vim.notify("文件已存在: " .. path, vim.log.levels.WARN)
    vim.cmd("edit " .. vim.fn.fnameescape(path))
    return
  end
  local dir = vim.fn.fnamemodify(path, ":h")
  if dir ~= "" and not vim.uv.fs_stat(dir) then
    local ok = pcall(vim.fn.mkdir, vim.fn.fnamemodify(dir, ":p"), "p")
    if not ok then
      vim.notify("无法创建目录: " .. dir, vim.log.levels.ERROR)
      return
    end
  end
  vim.cmd("edit " .. vim.fn.fnameescape(path))
end, { desc = "New file (mkdir parents)" })
map("n", "<Leader>fs", "<cmd>w<cr>", { desc = "Save file" })
map("n", "<Leader>fS", function()
  vim.ui.input({ prompt = "Save as: ", default = vim.fn.expand("%:p") }, function(path)
    if path and path ~= "" then
      vim.cmd("saveas " .. vim.fn.fnameescape(path))
    end
  end)
end, { desc = "Save file as..." })
map("n", "<Leader>fR", function()
  local old_name = vim.fn.expand("%:p")
  if old_name == "" then
    vim.notify("Buffer has no file name", vim.log.levels.WARN)
    return
  end
  vim.ui.input({ prompt = "Rename/move to: ", default = old_name }, function(new_name)
    if not new_name or new_name == "" or new_name == old_name then
      return
    end
    local ok, err = os.rename(old_name, new_name)
    if not ok then
      vim.notify("Rename failed: " .. tostring(err), vim.log.levels.ERROR)
      return
    end
    vim.cmd("edit " .. vim.fn.fnameescape(new_name))
    vim.cmd("bdelete! " .. vim.fn.bufnr(old_name))
  end)
end, { desc = "Rename/move file" })
map("n", "<Leader>fD", function()
  local path = vim.fn.expand("%:p")
  if path == "" then
    vim.notify("No file to delete", vim.log.levels.WARN)
    return
  end
  vim.ui.input({ prompt = "Delete " .. path .. "? [y/N] " }, function(ans)
    if ans and ans:lower() == "y" then
      vim.fn.delete(path)
      vim.cmd("bdelete!")
      vim.notify("Deleted " .. path, vim.log.levels.INFO)
    end
  end)
end, { desc = "Delete this file" })
map("n", "<Leader>fC", function()
  local src = vim.fn.expand("%:p")
  if src == "" then
    vim.notify("No file to copy", vim.log.levels.WARN)
    return
  end
  vim.ui.input({ prompt = "Copy to: ", default = src }, function(dst)
    if not dst or dst == "" then
      return
    end
    vim.cmd("saveas " .. vim.fn.fnameescape(dst))
  end)
end, { desc = "Copy this file" })
map("n", "<Leader>fy", function()
  local path = vim.fn.expand("%:p")
  vim.fn.setreg("+", path)
  vim.notify("Yanked: " .. path, vim.log.levels.INFO)
end, { desc = "Yank file path" })
map("n", "<Leader>fY", function()
  local path = vim.fn.fnamemodify(vim.fn.expand("%:p"), ":.")
  vim.fn.setreg("+", path)
  vim.notify("Yanked: " .. path, vim.log.levels.INFO)
end, { desc = "Yank file path from project" })
map("n", "<Leader>fe", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.files({ cwd = config_dir() })
  end
end, { desc = "Find file in emacs.d" })
map("n", "<Leader>fE", function()
  vim.cmd("edit " .. vim.fn.fnameescape(config_dir()))
end, { desc = "Browse emacs.d" })
map("n", "<Leader>fp", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.files({ cwd = config_dir() })
  end
end, { desc = "Find file in private config" })
map("n", "<Leader>fP", function()
  vim.cmd("edit " .. vim.fn.fnameescape(config_dir() .. "/init.lua"))
end, { desc = "Browse private config" })
map("n", "<Leader>fl", fzf_lua("files"), { desc = "Locate file" })
map("n", "<Leader>fc", function()
  local root = project_root()
  for _, name in ipairs({ ".editorconfig", "editorconfig" }) do
    local p = root .. "/" .. name
    if vim.fn.filereadable(p) == 1 then
      vim.cmd("edit " .. vim.fn.fnameescape(p))
      return
    end
  end
  vim.notify("No .editorconfig in " .. root, vim.log.levels.WARN)
end, { desc = "Open project editorconfig" })
map("n", "<Leader>fu", function()
  vim.ui.input({ prompt = "Sudo find file: " }, function(path)
    if path and path ~= "" then
      vim.cmd("edit sudo://" .. path)
    end
  end)
end, { desc = "Sudo find file" })
map("n", "<Leader>fU", function()
  local path = vim.fn.expand("%:p")
  if path ~= "" then
    vim.cmd("edit sudo://" .. path)
  end
end, { desc = "Sudo this file" })

-- ---------- buffer (SPC b) ----------
map("n", "<Leader>bb", fzf_lua("buffers"), { desc = "Switch workspace buffer" })
map("n", "<Leader>bB", fzf_lua("buffers"), { desc = "Switch buffer" })
map("n", "<Leader>b[", "<cmd>bprevious<cr>", { desc = "Previous buffer" })
map("n", "<Leader>b]", "<cmd>bnext<cr>", { desc = "Next buffer" })
map("n", "<Leader>bp", "<cmd>bprevious<cr>", { desc = "Previous buffer" })
map("n", "<Leader>bn", "<cmd>bnext<cr>", { desc = "Next buffer" })
map("n", "<Leader>bk", "<cmd>bdelete<cr>", { desc = "Kill buffer" })
map("n", "<Leader>bd", "<cmd>bdelete<cr>", { desc = "Kill buffer" })
map("n", "<Leader>bK", "<cmd>bufdo bdelete<cr>", { desc = "Kill all buffers" })
map("n", "<Leader>bO", function()
  local cur = vim.api.nvim_get_current_buf()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if buf ~= cur and vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buflisted then
      pcall(vim.api.nvim_buf_delete, buf, { force = false })
    end
  end
end, { desc = "Kill other buffers" })
map("n", "<Leader>bl", "<cmd>buffer #<cr>", { desc = "Switch to last buffer" })
map("n", "<Leader>bN", "<cmd>enew<cr>", { desc = "New empty buffer" })
map("n", "<Leader>br", "<cmd>edit!<cr>", { desc = "Revert buffer" })
-- 所有 buffer 同步磁盘: checktime 全 buffer——干净的自动重载(autoread),
-- 有未保存改动的不动、由 disk-changed 标注 ⟳ CHANGED 让你决定(r 采纳/k 覆盖)
map("n", "<Leader>ba", function()
  vim.cmd("checktime")
  require("disk_changed").adopt_all()
end, { desc = "Reload all buffers from disk" })
map("n", "<Leader>bR", function()
  vim.ui.input({ prompt = "Rename buffer: ", default = vim.api.nvim_buf_get_name(0) }, function(name)
    if name and name ~= "" then
      vim.api.nvim_buf_set_name(0, name)
    end
  end)
end, { desc = "Rename buffer" })
map("n", "<Leader>bs", "<cmd>w<cr>", { desc = "Save buffer" })
map("n", "<Leader>bS", "<cmd>wa<cr>", { desc = "Save all buffers" })
map("n", "<Leader>bx", open_scratch, { desc = "Pop up scratch buffer" })
map("n", "<Leader>bX", function()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if name:match("^scratch://") then
      vim.api.nvim_set_current_buf(buf)
      return
    end
  end
  open_scratch()
end, { desc = "Switch to scratch buffer" })
map("n", "<Leader>by", function()
  vim.cmd("%y+")
  vim.notify("Yanked buffer contents", vim.log.levels.INFO)
end, { desc = "Yank buffer" })
map("n", "<Leader>bz", "<cmd>bprevious<cr><cmd>bdelete #<cr>", { desc = "Bury buffer" })
map("n", "<Leader>bZ", function()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and not vim.bo[buf].buflisted then
      pcall(vim.api.nvim_buf_delete, buf, { force = true })
    end
  end
end, { desc = "Kill buried buffers" })
map("n", "<Leader>bi", fzf_lua("buffers"), { desc = "ibuffer" })
map("n", "<Leader>bm", function()
  vim.ui.input({ prompt = "Mark name: " }, function(m)
    if m and #m == 1 then
      vim.cmd("mark " .. m)
    end
  end)
end, { desc = "Set bookmark" })
map("n", "<Leader>bM", function()
  vim.ui.input({ prompt = "Delete mark: " }, function(m)
    if m and #m == 1 then
      vim.cmd("delmarks " .. m)
    end
  end)
end, { desc = "Delete bookmark" })
map("n", "<Leader>b-", function()
  vim.cmd("normal! zn") -- open folds / crude narrow toggle offline
  vim.notify("Narrowing: use visual + :'<,'>fold or treesitter (approx)", vim.log.levels.INFO)
end, { desc = "Toggle narrowing (approx)" })
map("n", "<Leader>bc", "<cmd>vsplit<cr>", { desc = "Clone buffer" })
map("n", "<Leader>bC", "<cmd>split<cr>", { desc = "Clone buffer other window" })
map("n", "<Leader>bu", function()
  local path = vim.fn.expand("%:p")
  if path ~= "" then
    vim.cmd("write sudo://" .. path)
  end
end, { desc = "Save buffer as root" })

-- ---------- window (SPC w) — Doom evil-window-map 近似 ----------
map("n", "<Leader>ws", "<C-w>s", { desc = "Split below" })
map("n", "<Leader>wv", "<C-w>v", { desc = "Split right" })
map("n", "<Leader>wd", "<C-w>c", { desc = "Delete window" })
map("n", "<Leader>wc", "<C-w>c", { desc = "Close window" })
map("n", "<Leader>wo", "<C-w>o", { desc = "Delete other windows" })
map("n", "<Leader>ww", "<C-w>w", { desc = "Other window" })
map("n", "<Leader>wp", "<C-w>p", { desc = "Previous window" })
map("n", "<Leader>wh", "<C-w>h", { desc = "Window left" })
map("n", "<Leader>wj", "<C-w>j", { desc = "Window down" })
map("n", "<Leader>wk", "<C-w>k", { desc = "Window up" })
map("n", "<Leader>wl", "<C-w>l", { desc = "Window right" })
map("n", "<Leader>wH", "<C-w>H", { desc = "Move window left" })
map("n", "<Leader>wJ", "<C-w>J", { desc = "Move window down" })
map("n", "<Leader>wK", "<C-w>K", { desc = "Move window up" })
map("n", "<Leader>wL", "<C-w>L", { desc = "Move window right" })
map("n", "<Leader>w=", "<C-w>=", { desc = "Balance windows" })
map("n", "<Leader>w+", "<cmd>resize +5<cr>", { desc = "Increase height" })
map("n", "<Leader>w-", "<cmd>resize -5<cr>", { desc = "Decrease height" })
map("n", "<Leader>w>", "<cmd>vertical resize +5<cr>", { desc = "Increase width" })
map("n", "<Leader>w<", "<cmd>vertical resize -5<cr>", { desc = "Decrease width" })
map("n", "<Leader>wm", "<C-w>_<C-w>|", { desc = "Maximize window" })
map("n", "<Leader>w_", "<C-w>_", { desc = "Maximize height" })
map("n", "<Leader>w|", "<C-w>|", { desc = "Maximize width" })
map("n", "<Leader>wr", "<C-w>r", { desc = "Rotate windows" })
map("n", "<Leader>wR", "<C-w>R", { desc = "Rotate windows reverse" })
map("n", "<Leader>wT", "<C-w>T", { desc = "Break out into tab" })
map("n", "<Leader>wq", "<C-w>q", { desc = "Quit window" })

-- ---------- project (SPC p) ----------
-- 注意：不再把 SPC p 映射为 paste（与 Doom +project 冲突）；粘贴见 SPC yp
map("n", "<Leader>pp", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.files then
    -- 无 project.nvim：用目录选择近似「切换项目」
    fzf.files({
      cwd = vim.fn.expand("~"),
      fd_opts = "--type d --max-depth 3",
      actions = {
        ["default"] = function(selected)
          local dir = selected[1]
          if dir then
            vim.cmd("cd " .. vim.fn.fnameescape(dir))
            vim.notify("Project cwd: " .. dir, vim.log.levels.INFO)
          end
        end,
      },
    })
  else
    vim.ui.input({ prompt = "cd to project: ", default = vim.fn.getcwd() }, function(dir)
      if dir and dir ~= "" then
        vim.cmd("cd " .. vim.fn.fnameescape(dir))
      end
    end)
  end
end, { desc = "Switch project" })
map("n", "<Leader>pf", fzf_lua("files"), { desc = "Find file in project" })
map("n", "<Leader>pF", fzf_lua("files"), { desc = "Find file in other project" })
map("n", "<Leader>pb", fzf_lua("buffers"), { desc = "Switch to project buffer" })
map("n", "<Leader>pr", fzf_lua("oldfiles"), { desc = "Find recent project files" })
map("n", "<Leader>p.", function()
  vim.cmd("edit " .. vim.fn.fnameescape(project_root()))
end, { desc = "Browse project" })
map("n", "<Leader>p/", fzf_lua("grep"), { desc = "Search in project" })
map("n", "<Leader>pt", "<cmd>NvimTreeToggle<cr>", { desc = "Project file tree" })
map("n", "<Leader>pc", "<cmd>make<cr>", { desc = "Compile in project" })
map("n", "<Leader>ps", "<cmd>wa<cr>", { desc = "Save project files" })
map("n", "<Leader>pk", function()
  local cur = vim.api.nvim_get_current_buf()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buflisted then
      pcall(vim.api.nvim_buf_delete, buf, { force = false })
    end
  end
  if vim.api.nvim_buf_is_valid(cur) then
    vim.api.nvim_set_current_buf(cur)
  end
end, { desc = "Kill project buffers" })
map("n", "<Leader>p!", function()
  vim.ui.input({ prompt = "Project cmd: " }, function(cmd)
    if cmd and cmd ~= "" then
      vim.cmd("!" .. cmd)
    end
  end)
end, { desc = "Run cmd in project root" })
map("n", "<Leader>p&", function()
  vim.ui.input({ prompt = "Async project cmd: " }, function(cmd)
    if cmd and cmd ~= "" then
      vim.fn.jobstart(cmd, { cwd = project_root(), detach = true })
      vim.notify("Started: " .. cmd, vim.log.levels.INFO)
    end
  end)
end, { desc = "Async cmd in project root" })
map("n", "<Leader>px", open_scratch, { desc = "Pop up scratch buffer" })
map("n", "<Leader>pX", function()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    local name = vim.api.nvim_buf_get_name(buf)
    if name:match("^scratch://") then
      vim.api.nvim_set_current_buf(buf)
      return
    end
  end
  open_scratch()
end, { desc = "Switch to scratch buffer" })

-- ============================================================================
-- Batch 3: SPC s / g / c（对齐 Doom search / git / code）
-- ============================================================================

-- ---------- search (SPC s) ----------
map("n", "<Leader>sb", fzf_lua("blines"), { desc = "Search buffer" })
map("n", "<Leader>ss", fzf_lua("blines"), { desc = "Search buffer" })
map("n", "<Leader>sS", fzf_lua("grep_cword"), { desc = "Search buffer for thing at point" })
map("n", "<Leader>sB", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.lines then
    fzf.lines()
  elseif ok then
    fzf.grep({ search = "", fzf_opts = { ["--multi"] = true } })
  end
end, { desc = "Search all open buffers" })
map("n", "<Leader>sd", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.grep({ cwd = vim.fn.expand("%:p:h") })
  end
end, { desc = "Search current directory" })
map("n", "<Leader>sD", function()
  vim.ui.input({ prompt = "Search directory: ", default = vim.fn.getcwd() }, function(dir)
    if not dir or dir == "" then
      return
    end
    local ok, fzf = pcall(require, "fzf-lua")
    if ok then
      fzf.grep({ cwd = dir })
    end
  end)
end, { desc = "Search other directory" })
map("n", "<Leader>se", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.grep({ cwd = vim.fn.stdpath("config") })
  end
end, { desc = "Search .emacs.d" })
map("n", "<Leader>sf", fzf_lua("files"), { desc = "Locate file" })
map("n", "<Leader>si", fzf_lua("lsp_document_symbols"), { desc = "Jump to symbol" })
map("n", "<Leader>sI", fzf_lua("lsp_workspace_symbols"), { desc = "Jump to symbol in open buffers" })
-- 函数导航（treesitter）: [F 跳当前函数名 / [f ]f 上/下一个函数定义
map("n", "[F", function()
  require("core.func-nav").jump_current()
end, { desc = "Jump to current function name" })
map("n", "[f", function()
  require("core.func-nav").jump_prev()
end, { desc = "Jump to previous function" })
map("n", "]f", function()
  require("core.func-nav").jump_next()
end, { desc = "Jump to next function" })
-- live_grep:popup 内实时过滤(查询即 rg 模式),与 <Leader>ff 体验一致;
-- Doom 的 search-project 本来就是 swiper 式实时搜索。旧的固定模式 grep
-- 仍可用 :FzfLua grep(适合已知精确词,大仓库更快)。
map("n", "<Leader>sp", fzf_lua("live_grep"), { desc = "Search project" })
-- <Leader>s8: 用光标所在词直接开 live_grep(查询预填、仍可实时改写过滤)
map("n", "<Leader>s8", function()
  require("fzf-lua").live_grep({
    query = vim.fn.expand("<cword>"),
  })
end, { desc = "Search cword in project" })
map("n", "<Leader>sP", function()
  vim.ui.input({ prompt = "Search dir: ", completion = "dir", default = vim.fn.getcwd() }, function(dir)
    if not dir or dir == "" then
      return
    end
    local ok, fzf = pcall(require, "fzf-lua")
    if ok and fzf.live_grep then
      fzf.live_grep({ cwd = vim.fn.expand(dir) })
    else
      vim.notify("fzf-lua not available", vim.log.levels.WARN)
    end
  end)
end, { desc = "Search other project" })
map("n", "<Leader>sm", fzf_lua("marks"), { desc = "Jump to bookmark" })
map("n", "<Leader>sr", fzf_lua("marks"), { desc = "Jump to mark" })
map("n", "<Leader>sj", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.jumps then
    fzf.jumps()
  else
    vim.cmd("jumps")
  end
end, { desc = "Jump list" })
map("n", "<Leader>so", function()
  local word = vim.fn.expand("<cword>")
  if word == "" then
    return
  end
  local url = "https://duckduckgo.com/?q=" .. vim.fn.escape(word, " ")
  vim.fn.jobstart({ "open", url }, { detach = true })
end, { desc = "Look up online" })
map("n", "<Leader>sO", function()
  vim.ui.input({ prompt = "Search online: ", default = vim.fn.expand("<cword>") }, function(q)
    if not q or q == "" then
      return
    end
    local url = "https://duckduckgo.com/?q=" .. vim.fn.escape(q, " ")
    vim.fn.jobstart({ "open", url }, { detach = true })
  end)
end, { desc = "Look up online (w/ prompt)" })
map("n", "<Leader>su", function()
  if vim.fn.exists(":UndotreeToggle") == 2 then
    vim.cmd("UndotreeToggle")
  else
    vim.cmd("undolist")
  end
end, { desc = "Undo history" })
map("n", "<Leader>sh", fzf_lua("help_tags"), { desc = "Search help tags" })
-- 保留非 Doom 但常用的 resume（Doom resume 在 SPC '）
map("n", "<Leader>s.", fzf_lua("resume"), { desc = "Resume last search" })

map("n", "*", "*", { desc = "Search word under cursor forward" })
map("n", "#", "#", { desc = "Search word under cursor backward" })

-- ---------- code (SPC c) ----------
-- 注意：SPC co / cO 留给 opencode（见 keymaps/opencode.lua）
-- 无客户端时给出可行动提示，替代含糊的 "no locations found" 报错
local function lsp_guard(fn)
  return function()
    if #vim.lsp.get_clients({ bufnr = 0 }) == 0 then
      vim.notify(
        ("无 LSP 客户端附加（filetype=%s）：该语言未配置服务器；:LspInfo 查看详情"):format(vim.bo.filetype),
        vim.log.levels.WARN
      )
      return
    end
    fn()
  end
end
map("n", "<Leader>ca", lsp_guard(vim.lsp.buf.code_action), { desc = "LSP Execute code action" })
map("n", "<Leader>cr", lsp_guard(vim.lsp.buf.rename), { desc = "LSP Rename" })
map("n", "<Leader>cd", lsp_guard(vim.lsp.buf.definition), { desc = "Jump to definition" })
map("n", "<Leader>cD", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.lsp_references then
    fzf.lsp_references()
  else
    lsp_guard(vim.lsp.buf.references)()
  end
end, { desc = "Jump to references" })
map("n", "<Leader>ci", lsp_guard(vim.lsp.buf.implementation), { desc = "Find implementations" })
map("n", "<Leader>ct", lsp_guard(vim.lsp.buf.type_definition), { desc = "Find type definition" })
map("n", "<Leader>ck", lsp_guard(vim.lsp.buf.hover), { desc = "Jump to documentation" })
map("n", "<Leader>cj", fzf_lua("lsp_workspace_symbols"), { desc = "Jump to symbol in current workspace" })
map("n", "<Leader>cJ", fzf_lua("lsp_workspace_symbols"), { desc = "Jump to symbol in any workspace" })
map("n", "<Leader>cf", function()
  local ok, conform = pcall(require, "conform")
  if ok then
    conform.format({ async = true, lsp_format = "fallback" })
  else
    vim.lsp.buf.format({ async = true })
  end
end, { desc = "Format buffer/region" })
map("n", "<Leader>cx", function()
  local ok = pcall(vim.cmd, "Trouble diagnostics toggle")
  if not ok then
    vim.diagnostic.setqflist()
  end
end, { desc = "List errors" })
map("n", "<Leader>cc", "<cmd>make<cr>", { desc = "Compile" })
map("n", "<Leader>cC", "<cmd>make!<cr>", { desc = "Recompile" })
map("n", "<Leader>ce", function()
  if vim.bo.filetype == "lua" then
    vim.cmd("source %")
    vim.notify("Buffer evaluated", vim.log.levels.INFO)
  else
    vim.cmd("make")
  end
end, { desc = "Evaluate buffer/region" })
map("n", "<Leader>cE", function()
  local mode = vim.fn.mode()
  if mode == "v" or mode == "V" then
    vim.cmd("normal! y")
    local expr = vim.fn.getreg('"')
    local fn, err = load("return " .. expr)
    if not fn then
      vim.notify(tostring(err), vim.log.levels.ERROR)
      return
    end
    local ok, result = pcall(fn)
    if ok then
      vim.notify(vim.inspect(result), vim.log.levels.INFO)
    else
      vim.notify(tostring(result), vim.log.levels.ERROR)
    end
  else
    vim.notify("Select a region first", vim.log.levels.WARN)
  end
end, { desc = "Evaluate & replace region" })
map("n", "<Leader>cs", "<cmd>ToggleTerm<cr>", { desc = "Send to repl" })
map("n", "<Leader>cw", function()
  local view = vim.fn.winsaveview()
  vim.cmd([[%s/\s\+$//e]])
  vim.fn.winrestview(view)
end, { desc = "Delete trailing whitespace" })
map("n", "<Leader>cW", function()
  local view = vim.fn.winsaveview()
  vim.cmd([[%s/\n\+\%$//e]])
  vim.fn.winrestview(view)
end, { desc = "Delete trailing newlines" })
map("n", "<Leader>cl", "<cmd>LspInfo<cr>", { desc = "LSP" })

-- ---------- git (SPC g) — gitsigns + fzf-lua / git CLI（无 Magit） ----------
map("n", "<Leader>gg", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.git_status then
    fzf.git_status()
  else
    vim.cmd("!git status")
  end
end, { desc = "Git status" })
map("n", "<Leader>gG", function()
  if vim.fn.executable("lazygit") == 0 then
    vim.notify("lazygit not on PATH (brew install lazygit)", vim.log.levels.WARN)
    return
  end
  local ok, term = pcall(require, "toggleterm.terminal")
  if not ok then
    vim.cmd("terminal lazygit")
    return
  end
  local Terminal = term.Terminal
  Terminal:new({
    cmd = "lazygit",
    dir = "git_dir",
    direction = "float",
    float_opts = { border = "rounded" },
    hidden = true,
  }):toggle()
end, { desc = "LazyGit" })
map("n", "<Leader>gb", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.git_branches then
    fzf.git_branches()
  end
end, { desc = "Switch branch" })
map("n", "<Leader>gB", function()
  local ok = pcall(vim.cmd, "Gitsigns blame_line")
  if not ok then
    vim.cmd("!git blame %")
  end
end, { desc = "Git blame" })
map("n", "<Leader>g]", function()
  pcall(vim.cmd, "Gitsigns next_hunk")
end, { desc = "Jump to next hunk" })
map("n", "<Leader>g[", function()
  pcall(vim.cmd, "Gitsigns prev_hunk")
end, { desc = "Jump to previous hunk" })
map("n", "<Leader>gs", function()
  pcall(vim.cmd, "Gitsigns stage_hunk")
end, { desc = "Stage hunk at point" })
map("n", "<Leader>gr", function()
  pcall(vim.cmd, "Gitsigns reset_hunk")
end, { desc = "Revert hunk at point" })
map("n", "<Leader>gS", function()
  pcall(vim.cmd, "Gitsigns stage_buffer")
end, { desc = "Git stage this file" })
map("n", "<Leader>gU", function()
  pcall(vim.cmd, "Gitsigns undo_stage_hunk")
end, { desc = "Git unstage this file" })
map("n", "<Leader>gR", function()
  pcall(vim.cmd, "Gitsigns reset_buffer")
end, { desc = "Revert file" })
-- gitsigns 比较基准档位切换：g- 往老、g+ 往新、g0 回默认（工作区 vs index）
local function git_base_shift(delta, force_reset)
  local depth = force_reset and 0 or math.max(0, (vim.b.gitsigns_base_depth or 0) + delta)
  vim.b.gitsigns_base_depth = depth
  if depth == 0 then
    pcall(vim.cmd, "Gitsigns reset_base")
    vim.notify("gitsigns: 基准恢复默认（工作区未提交改动）", vim.log.levels.INFO)
  else
    pcall(vim.cmd, "Gitsigns change_base HEAD~" .. depth)
    vim.notify("gitsigns: 基准 = HEAD~" .. depth .. "（最近 " .. depth .. " 个 commit 的改动）", vim.log.levels.INFO)
  end
end
map("n", "<Leader>g-", function()
  git_base_shift(1)
end, { desc = "Git base older (HEAD~N)" })
map("n", "<Leader>g+", function()
  git_base_shift(-1)
end, { desc = "Git base newer" })
map("n", "<Leader>g0", function()
  git_base_shift(0, true)
end, { desc = "Git base reset (working tree)" })
map("n", "<Leader>cn", function()
  vim.ui.input({ prompt = "Commit message: " }, function(msg)
    if not msg or msg == "" then
      return
    end
    vim.fn.system({ "git", "commit", "-m", msg })
    vim.notify(vim.v.shell_error == 0 and "Committed" or "Commit failed", vim.log.levels.INFO)
  end)
end, { desc = "Commit" })
map("n", "<Leader>gL", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.git_bcommits then
    fzf.git_bcommits()
  elseif ok and fzf.git_commits then
    fzf.git_commits()
  end
end, { desc = "Git buffer log" })
-- 当前 gV 调用用的仓库根(支持从非仓库 cwd 打开;按当前 buffer 定位仓库)。
local gv_root
-- 单缓冲区 unified diff(git show; -/+ 行,filetype=diff 自动高亮,类似 opencode)。
-- q 关闭。
local function git_unified_diff(sha, file)
  if not sha or sha == "" then
    return
  end
  local cmd = { "git" }
  if gv_root and gv_root ~= "" then
    vim.list_extend(cmd, { "-C", gv_root })
  end
  vim.list_extend(cmd, { "--no-pager", "show", "--format=medium", "--find-renames", "-m", sha })
  if file and file ~= "" then
    vim.list_extend(cmd, { "--", file })
  end
  local out = vim.fn.systemlist(cmd)
  if vim.v.shell_error ~= 0 or #out == 0 then
    vim.notify("git show failed: " .. tostring(sha), vim.log.levels.WARN)
    return
  end
  vim.cmd("tabnew")
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = true
  local sep = string.rep("━", math.max(40, vim.api.nvim_win_get_width(0)))

  local function diff_path(l)
    local a, b = l:match("^diff %-%-git a/(.-) b/(.+)$")
    if a and b then
      return b
    end
    local qa, qb = l:match('^diff %-%-git "a/(.-)" "b/(.+)"$')
    if qa and qb then
      return qb
    end
    return nil
  end

  local render, line_file, line_tgt = {}, {}, {}
  local function push(l, f, tgt)
    render[#render + 1] = l
    line_file[#render] = f
    line_tgt[#render] = tgt
  end

  local cur_file, new_ln, in_hunk = nil, 1, false
  for _, l in ipairs(out) do
    if l:match("^diff %-%-git ") then
      cur_file = diff_path(l)
      in_hunk, new_ln = false, 1
      push(sep, cur_file, 1)
      push(l, cur_file, 1)
    elseif l:match("^@@ ") then
      new_ln = tonumber(l:match("^@@ %-%d+,?%d* %+(%d+)")) or 1
      in_hunk = true
      push(l, cur_file, new_ln)
    elseif in_hunk then
      local c = l:sub(1, 1)
      push(l, cur_file, new_ln)
      if c == "+" or (c ~= "-" and c ~= "\\") then
        new_ln = new_ln + 1
      end
    else
      push(l, cur_file, 1)
    end
  end

  vim.api.nvim_buf_set_lines(buf, 0, -1, false, render)
  vim.bo[buf].modifiable = false
  vim.bo[buf].filetype = "diff"
  pcall(vim.api.nvim_buf_set_name, buf, "git://show/" .. sha .. (file and ("/" .. file) or ""))

  -- gf / <CR>: 打开光标所在 diff 段对应的文件(工作区版本),跳到对应行
  local function open_at_cursor()
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local f = line_file[row]
    if not f or f == "" then
      vim.notify("光标不在某个文件的 diff 段内", vim.log.levels.WARN)
      return
    end
    local abs = f
    if gv_root and gv_root ~= "" and not f:match("^/") then
      abs = gv_root .. "/" .. f
    end
    if vim.fn.filereadable(abs) ~= 1 then
      vim.notify("文件不存在(可能在该 commit 中被删除): " .. f, vim.log.levels.WARN)
      return
    end
    vim.cmd("botright split " .. vim.fn.fnameescape(abs))
    pcall(function()
      vim.api.nvim_win_set_cursor(0, { math.max(1, line_tgt[row] or 1), 0 })
    end)
    pcall(vim.cmd, "normal! zz")
  end
  vim.keymap.set("n", "gf", open_at_cursor, { buffer = buf, desc = "open file at cursor" })
  vim.keymap.set("n", "<CR>", open_at_cursor, { buffer = buf, desc = "open file at cursor" })

  vim.keymap.set("n", "q", function()
    pcall(vim.cmd, "tabclose")
  end, { buffer = buf, desc = "close git diff" })
end

local function git_commit_changed_files(sha)
  local cmd = { "git" }
  if gv_root and gv_root ~= "" then
    vim.list_extend(cmd, { "-C", gv_root })
  end
  vim.list_extend(cmd, { "show", "--pretty=format:", "--name-only", "--find-renames", "-m", sha, "--" })
  local out = vim.fn.systemlist(cmd)
  local files, seen = {}, {}
  for _, f in ipairs(out) do
    f = f:gsub("%s+$", "")
    if f ~= "" and not seen[f] then
      seen[f] = true
      files[#files + 1] = f
    end
  end
  return files
end

-- 某 commit 的改动文件列表:<CR> 单文件 unified diff,<C-a> 整个 commit unified diff
local function git_commit_file_picker(sha)
  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
  local files = git_commit_changed_files(sha)
  if #files == 0 then
    vim.notify("no file changes (或 merge commit)", vim.log.levels.WARN)
    return
  end
  pickers.new({}, {
    prompt_title = ("commit %s · <CR> file diff · <C-a> whole diff"):format(sha),
    finder = finders.new_table({
      results = files,
      entry_maker = function(f)
        return { value = f, display = f, ordinal = f }
      end,
    }),
    sorter = conf.generic_sorter({}),
    attach_mappings = function(prompt_bufnr, map)
      actions.select_default:replace(function()
        local sel = action_state.get_selected_entry()
        actions.close(prompt_bufnr)
        if sel then
          git_unified_diff(sha, sel.value)
        end
      end)
      map({ "i", "n" }, "<C-a>", function()
        actions.close(prompt_bufnr)
        git_unified_diff(sha)
      end)
      return true
    end,
  }):find()
end

-- 先出 commit 列表(telescope,带时间,倒序)。
-- <CR> = 整个 commit 的 unified diff(单 buffer,-/+);<C-f> = 先列改动文件再选文件看 diff。
-- 覆盖 telescope 默认的“回车 = git checkout”;按当前 buffer 定位仓库根(不再依赖 cwd)。
map("n", "<Leader>gV", function()
  local ok, pickers = pcall(require, "telescope.pickers")
  if not ok then
    vim.notify("telescope not available", vim.log.levels.WARN)
    return
  end
  local function repo_root()
    local dirs = {}
    local f = vim.api.nvim_buf_get_name(0)
    if f ~= "" then
      dirs[#dirs + 1] = vim.fn.fnamemodify(f, ":p:h")
    end
    dirs[#dirs + 1] = vim.fn.getcwd()
    for _, d in ipairs(dirs) do
      local out = vim.fn.systemlist({ "git", "-C", d, "rev-parse", "--show-toplevel" })
      if vim.v.shell_error == 0 and out[1] and out[1] ~= "" then
        return out[1]
      end
    end
    return nil
  end
  local root = repo_root()
  if not root then
    vim.notify("当前文件/目录不在 git 仓库里", vim.log.levels.WARN)
    return
  end
  gv_root = root

  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local previewers = require("telescope.previewers")
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  -- 同步取 git log:避免 telescope 异步 oneshot job 偶发的
  -- "Oneshot channel can only send once"(会导致结果列表为空)。
  local raw = vim.fn.systemlist({
    "git",
    "-C",
    root,
    "log",
    "--date=format:%Y-%m-%d %H:%M",
    "--pretty=format:%h%x09%cd%x09%s",
    "--name-only",
    "--",
    ".",
  })
  if vim.v.shell_error ~= 0 then
    vim.notify("git log 失败 (root=" .. root .. ")", vim.log.levels.WARN)
    return
  end
  local entries = {}
  local cur
  for _, line in ipairs(raw) do
    line = line:gsub("\r$", "")
    if line ~= "" then
      -- 头行 = sha \t 日期 时间 \t 标题；其余非空行 = 该 commit 的改动文件
      local sha, date, msg = line:match("^(%x+)\t(%d%d%d%d%-%d%d%-%d%d %d%d:%d%d)\t(.*)$")
      if sha then
        cur = { value = sha, date = date, msg = msg, files = 0 }
        entries[#entries + 1] = cur
      elseif cur then
        cur.files = cur.files + 1
      end
    end
  end
  for _, e in ipairs(entries) do
    -- [N] = 该 commit 改动的文件数
    e.display = string.format("%s  %s  [%d]  %s", e.date, e.value, e.files, e.msg)
    e.ordinal = e.date .. " " .. e.value .. " " .. e.msg
  end
  if #entries == 0 then
    vim.notify("仓库里没有提交记录 (root=" .. root .. ")", vim.log.levels.WARN)
    return
  end

  pickers.new({ sorting_strategy = "ascending", default_selection_index = 1 }, {
    prompt_title = "Git Commits (newest first) · <CR> diff · <C-f> files",
    finder = finders.new_table({
      results = entries,
      entry_maker = function(e)
        return e
      end,
    }),
    sorter = conf.generic_sorter({}),
    previewer = previewers.git_commit_diff_to_parent.new({ cwd = root }),
    attach_mappings = function(prompt_bufnr, map)
      local function selected_sha()
        local sel = action_state.get_selected_entry()
        local sha = sel and sel.value
        if type(sha) ~= "string" or sha == "" then
          -- 兜底:没有选中项时取第一条(也便于无 UI 场景/测试)
          local picker = action_state.get_current_picker(prompt_bufnr)
          local res = picker and picker.finder and picker.finder.results
          sha = res and res[1] and res[1].value
        end
        return type(sha) == "string" and sha ~= "" and sha or nil
      end
      actions.select_default:replace(function()
        local sha = selected_sha()
        actions.close(prompt_bufnr)
        if sha then
          vim.defer_fn(function()
            git_unified_diff(sha)
          end, 20)
        end
      end)
      map({ "i", "n" }, "<C-f>", function()
        local sha = selected_sha()
        actions.close(prompt_bufnr)
        if sha then
          vim.defer_fn(function()
            git_commit_file_picker(sha)
          end, 40)
        end
      end)
      return true
    end,
  }):find()
end, { desc = "Git commit list (time) → unified diff (single buffer)" })
map("n", "<Leader>gF", function()
  vim.fn.jobstart({ "git", "fetch", "--all" }, {
    detach = false,
    on_exit = function(_, code)
      vim.schedule(function()
        vim.notify(code == 0 and "Fetched" or "Fetch failed", vim.log.levels.INFO)
      end)
    end,
  })
end, { desc = "Git fetch" })
map("n", "<Leader>gf", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.git_files then
    fzf.git_files()
  end
end, { desc = "Find file" })
map("n", "<Leader>gy", function()
  local path = vim.fn.expand("%:p")
  local line = vim.fn.line(".")
  local remote = vim.fn.systemlist("git config --get remote.origin.url")[1] or ""
  vim.fn.setreg("+", string.format("%s#L%d", path, line))
  vim.notify("Yanked path (remote: " .. remote .. ")", vim.log.levels.INFO)
end, { desc = "Copy link to remote (approx path)" })

-- ============================================================================
-- 上一项/下一项 (SPC [ / SPC ])
-- ============================================================================
map("n", "<Leader>[e", "<cmd>lprev<cr>", { desc = "Previous error" })
map("n", "<Leader>]e", "<cmd>lnext<cr>", { desc = "Next error" })
map("n", "<Leader>[b", "<cmd>bprevious<cr>", { desc = "Previous buffer" })
map("n", "<Leader>]b", "<cmd>bnext<cr>", { desc = "Next buffer" })
map("n", "<Leader>[s", "<cmd>lua vim.diagnostic.goto_prev({severity = vim.diagnostic.severity.WARN})<cr>", { desc = "Previous spelling error" })
map("n", "<Leader>]s", "<cmd>lua vim.diagnostic.goto_next({severity = vim.diagnostic.severity.WARN})<cr>", { desc = "Next spelling error" })

-- ============================================================================
-- Batch 4: SPC t / o（对齐 Doom toggle / open）
-- ============================================================================

-- ---------- toggle (SPC t) ----------
map("n", "<Leader>tl", function()
  if vim.wo.number and vim.wo.relativenumber then
    vim.wo.relativenumber = false
  elseif vim.wo.number then
    vim.wo.number = false
  else
    vim.wo.number = true
    vim.wo.relativenumber = true
  end
end, { desc = "Line numbers" })
map("n", "<Leader>ts", "<cmd>set spell!<cr>", { desc = "Spell checker" })
map("n", "<Leader>tr", function()
  local ok, readonly = pcall(require, "core.readonly")
  if ok then
    readonly.toggle()
  else
    vim.wo.readonly = not vim.wo.readonly
  end
end, { desc = "Read-only mode" })
map("n", "<Leader>tR", function()
  local ok, readonly = pcall(require, "core.readonly")
  if ok then
    if readonly.enabled then
      readonly.disable_all()
    else
      readonly.enable_all()
    end
  end
end, { desc = "Read-only mode for all buffers" })
map("n", "<Leader>tc", function()
  if vim.wo.colorcolumn == "" or vim.wo.colorcolumn == "0" then
    vim.wo.colorcolumn = "80"
  else
    vim.wo.colorcolumn = ""
  end
end, { desc = "Fill Column Indicator" })
map("n", "<Leader>td", function()
  pcall(vim.cmd, "Gitsigns toggle_signs")
end, { desc = "Diff Highlights (Git Gutter)" })
map("n", "<Leader>tf", function()
  local enabled = vim.diagnostic.is_enabled and vim.diagnostic.is_enabled()
  if enabled == nil then
    -- older API
    vim.diagnostic.enable(not vim.g._doom_diag_off)
    vim.g._doom_diag_off = not vim.g._doom_diag_off
  else
    vim.diagnostic.enable(not enabled)
  end
end, { desc = "Flycheck" })
map("n", "<Leader>tF", function()
  if vim.fn.exists("+fullscreen") == 1 then
    vim.cmd("set fullscreen!")
  elseif vim.fn.has("gui_running") == 1 then
    vim.notify("Fullscreen toggle depends on GUI", vim.log.levels.INFO)
  else
    vim.notify("Fullscreen not available in TUI", vim.log.levels.INFO)
  end
end, { desc = "Frame fullscreen" })
map("n", "<Leader>tw", "<cmd>set wrap!<cr>", { desc = "Soft line wrapping" })
map("n", "<Leader>tb", function()
  if vim.fn.has("gui_running") ~= 1 then
    vim.notify("Big mode needs GUI font", vim.log.levels.WARN)
    return
  end
  local current = vim.opt.guifont:get()[1] or "Menlo:h14"
  local size = tonumber(current:match("h(%d+)")) or 14
  local big = size >= 20
  local new_size = big and 14 or 22
  vim.opt.guifont = current:gsub("h%d+", "h" .. new_size)
end, { desc = "Big mode" })
map("n", "<Leader>tv", "<cmd>set list!<cr>", { desc = "Visible mode" })
map("n", "<Leader>tI", function()
  if vim.bo.expandtab then
    vim.bo.expandtab = false
    vim.notify("Indent: tabs", vim.log.levels.INFO)
  else
    vim.bo.expandtab = true
    vim.notify("Indent: spaces", vim.log.levels.INFO)
  end
end, { desc = "Indent style" })

-- ---------- open (SPC o) ----------
map("n", "<Leader>o-", "<cmd>Oil<cr>", { desc = "Oil (edit directory)" })
map("n", "<Leader>ot", "<cmd>ToggleTerm<cr>", { desc = "Toggle terminal popup" })
map("n", "<Leader>oT", function()
  local ok, term = pcall(require, "toggleterm.terminal")
  if ok then
    local Terminal = require("toggleterm.terminal").Terminal
    Terminal:new({ dir = vim.fn.expand("%:p:h"), direction = "float" }):toggle()
  else
    vim.cmd("terminal")
  end
end, { desc = "Open terminal here" })
map("n", "<Leader>op", "<cmd>NvimTreeToggle<cr>", { desc = "Project sidebar" })
map("n", "<Leader>oP", "<cmd>NvimTreeFindFileToggle<cr>", { desc = "Find file in project sidebar" })
map("n", "<Leader>of", "<cmd>tabnew<cr>", { desc = "New frame" })
map("n", "<Leader>oF", "<cmd>tabs<cr>", { desc = "Select frame" })
map("n", "<Leader>or", "<cmd>ToggleTerm<cr>", { desc = "REPL" })
map("n", "<Leader>oR", "<cmd>terminal<cr>", { desc = "REPL (same window)" })
map("n", "<Leader>ob", function()
  local path = vim.fn.expand("%:p")
  if path == "" then
    vim.notify("No file", vim.log.levels.WARN)
    return
  end
  vim.fn.jobstart({ "open", path }, { detach = true })
end, { desc = "Default browser" })
map("n", "<Leader>oo", function()
  local path = vim.fn.expand("%:p")
  if path == "" then
    path = vim.fn.getcwd()
  end
  vim.fn.jobstart({ "open", "-R", path }, { detach = true })
end, { desc = "Reveal in Finder" })
map("n", "<Leader>oO", function()
  vim.fn.jobstart({ "open", vim.fn.getcwd() }, { detach = true })
end, { desc = "Reveal project in Finder" })
map("n", "<Leader>oi", function()
  vim.fn.jobstart({ "open", "-a", "iTerm", vim.fn.getcwd() }, { detach = true })
end, { desc = "Open in iTerm" })
map("n", "<Leader>oI", function()
  vim.fn.jobstart({ "open", "-na", "iTerm", vim.fn.getcwd() }, { detach = true })
end, { desc = "Open in new iTerm window" })
map("n", "<Leader>oa", function()
  local path = vim.fn.stdpath("data") .. "/doom-capture.md"
  vim.cmd("edit " .. vim.fn.fnameescape(path))
end, { desc = "Agenda (capture notes)" })
map("n", "<Leader>oA", function()
  local path = vim.fn.stdpath("data") .. "/doom-capture.md"
  vim.cmd("edit " .. vim.fn.fnameescape(path))
end, { desc = "Org agenda" })

-- ============================================================================
-- Batch 5: SPC i / n / TAB（insert / notes / workspace≈tabs）
-- ============================================================================

local function notes_dir()
  local dir = vim.fn.stdpath("data") .. "/doom-notes"
  vim.fn.mkdir(dir, "p")
  return dir
end

-- ---------- insert (SPC i) ----------
map("n", "<Leader>if", function()
  local name = vim.fn.expand("%:t")
  vim.api.nvim_put({ name }, "c", true, true)
end, { desc = "Current file name" })
map("n", "<Leader>iF", function()
  local path = vim.fn.expand("%:p")
  vim.api.nvim_put({ path }, "c", true, true)
end, { desc = "Current file path" })
map("n", "<Leader>iu", function()
  vim.ui.input({ prompt = "Unicode codepoint / char: " }, function(s)
    if not s or s == "" then
      return
    end
    if s:match("^%d+$") or s:match("^U%+") or s:match("^0x") then
      local n = tonumber(s:gsub("U%+", "0x"):gsub("^0x", ""), 16) or tonumber(s)
      if n then
        vim.api.nvim_put({ vim.fn.nr2char(n) }, "c", true, true)
      end
    else
      vim.api.nvim_put({ s }, "c", true, true)
    end
  end)
end, { desc = "Unicode" })
map("n", "<Leader>iy", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.registers then
    fzf.registers()
  else
    vim.cmd('normal! "+p')
  end
end, { desc = "From clipboard" })
map("n", "<Leader>ir", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.registers then
    fzf.registers()
  else
    vim.cmd("registers")
  end
end, { desc = "From evil register" })
map("n", "<Leader>is", function()
  if vim.fn.exists(":LuaSnipListAvailable") == 2 or pcall(require, "luasnip") then
    local ok = pcall(vim.cmd, "LuaSnipListAvailable")
    if not ok then
      vim.notify("Trigger snippet via completion", vim.log.levels.INFO)
    end
  else
    vim.notify("No snippet engine bound; use completion", vim.log.levels.INFO)
  end
end, { desc = "Snippet" })
map("n", "<Leader>ie", function()
  vim.ui.input({ prompt = "Emoji / text: " }, function(s)
    if s and s ~= "" then
      vim.api.nvim_put({ s }, "c", true, true)
    end
  end)
end, { desc = "Emoji" })
map("n", "<Leader>ip", function()
  local path = vim.fn.expand("%:p:h")
  vim.fn.setreg(":", path)
  vim.notify("Path in cmdline register: " .. path, vim.log.levels.INFO)
end, { desc = "Evil ex path" })

-- ---------- notes (SPC n) — markdown 近似 Org notes ----------
map("n", "<Leader>nn", function()
  local path = vim.fn.stdpath("data") .. "/doom-capture.md"
  vim.cmd("edit " .. vim.fn.fnameescape(path))
  local stamp = os.date("%Y-%m-%d %H:%M")
  vim.api.nvim_buf_set_lines(0, -1, -1, false, { "", "## " .. stamp, "" })
  vim.cmd("normal! G")
end, { desc = "Org capture" })
map("n", "<Leader>nN", function()
  vim.cmd("edit " .. vim.fn.fnameescape(vim.fn.stdpath("data") .. "/doom-capture.md"))
end, { desc = "Goto capture" })
map("n", "<Leader>na", function()
  vim.cmd("edit " .. vim.fn.fnameescape(vim.fn.stdpath("data") .. "/doom-capture.md"))
end, { desc = "Org agenda" })
map("n", "<Leader>nf", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.files({ cwd = notes_dir() })
  end
end, { desc = "Find file in notes" })
map("n", "<Leader>nF", function()
  vim.cmd("edit " .. vim.fn.fnameescape(notes_dir()))
end, { desc = "Browse notes" })
map("n", "<Leader>ns", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.grep({ cwd = notes_dir() })
  end
end, { desc = "Search notes" })
map("n", "<Leader>n*", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.grep({ cwd = notes_dir(), search = vim.fn.expand("<cword>") })
  end
end, { desc = "Search notes for symbol" })
map("n", "<Leader>nt", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.grep({ cwd = notes_dir(), search = "TODO|FIXME|\\[ \\]" })
  end
end, { desc = "Todo list" })
map("n", "<Leader>nl", function()
  local path = vim.fn.expand("%:p")
  local link = string.format("[[file:%s][%s]]", path, vim.fn.expand("%:t"))
  vim.fn.setreg("+", link)
  vim.notify("Stored link: " .. link, vim.log.levels.INFO)
end, { desc = "Org store link" })

-- ---------- workspace (SPC TAB) ≈ Neovim tabpages ----------
map("n", "<Leader><Tab><Tab>", "<cmd>tabs<cr>", { desc = "Display tab bar" })
map("n", "<Leader><Tab>.", "<cmd>tabs<cr>", { desc = "Switch workspace" })
map("n", "<Leader><Tab>`", "<cmd>tabnext #<cr>", { desc = "Switch to last workspace" })
map("n", "<Leader><Tab>n", "<cmd>tabnew<cr>", { desc = "New workspace" })
map("n", "<Leader><Tab>N", function()
  vim.ui.input({ prompt = "Tab name: " }, function(name)
    vim.cmd("tabnew")
    if name and name ~= "" then
      -- tab name via tabline variable if supported
      pcall(vim.api.nvim_tabpage_set_var, 0, "name", name)
      vim.notify("Workspace: " .. name, vim.log.levels.INFO)
    end
  end)
end, { desc = "New named workspace" })
map("n", "<Leader><Tab>d", "<cmd>tabclose<cr>", { desc = "Kill this workspace" })
map("n", "<Leader><Tab>D", "<cmd>tabonly<cr>", { desc = "Delete saved workspace" })
map("n", "<Leader><Tab>]", "<cmd>tabnext<cr>", { desc = "Next workspace" })
map("n", "<Leader><Tab>[", "<cmd>tabprevious<cr>", { desc = "Previous workspace" })
map("n", "<Leader><Tab>r", function()
  vim.ui.input({ prompt = "Rename tab: " }, function(name)
    if name and name ~= "" then
      pcall(vim.api.nvim_tabpage_set_var, 0, "name", name)
    end
  end)
end, { desc = "Rename workspace" })
map("n", "<Leader><Tab>s", function()
  local path = vim.fn.stdpath("state") .. "/doom-workspace.vim"
  vim.cmd("mksession! " .. vim.fn.fnameescape(path))
  vim.notify("Workspace session saved", vim.log.levels.INFO)
end, { desc = "Save workspace to file" })
map("n", "<Leader><Tab>l", function()
  local path = vim.fn.stdpath("state") .. "/doom-workspace.vim"
  if vim.fn.filereadable(path) == 1 then
    vim.cmd("source " .. vim.fn.fnameescape(path))
  else
    vim.notify("No workspace session", vim.log.levels.WARN)
  end
end, { desc = "Load workspace from file" })
map("n", "<Leader><Tab>x", "<cmd>tabonly|tabnew|tabonly<cr>", { desc = "Kill session" })
map("n", "<Leader><Tab>R", function()
  local path = vim.fn.stdpath("state") .. "/doom-session.vim"
  if vim.fn.filereadable(path) == 1 then
    vim.cmd("source " .. vim.fn.fnameescape(path))
  end
end, { desc = "Restore last session" })
map("n", "<Leader><Tab>1", "<cmd>tabnext 1<cr>", { desc = "Switch to 1st workspace" })
map("n", "<Leader><Tab>2", "<cmd>tabnext 2<cr>", { desc = "Switch to 2nd workspace" })
map("n", "<Leader><Tab>3", "<cmd>tabnext 3<cr>", { desc = "Switch to 3rd workspace" })
map("n", "<Leader><Tab>4", "<cmd>tabnext 4<cr>", { desc = "Switch to 4th workspace" })
map("n", "<Leader><Tab>5", "<cmd>tabnext 5<cr>", { desc = "Switch to 5th workspace" })
map("n", "<Leader><Tab>6", "<cmd>tabnext 6<cr>", { desc = "Switch to 6th workspace" })
map("n", "<Leader><Tab>7", "<cmd>tabnext 7<cr>", { desc = "Switch to 7th workspace" })
map("n", "<Leader><Tab>8", "<cmd>tabnext 8<cr>", { desc = "Switch to 8th workspace" })
map("n", "<Leader><Tab>9", "<cmd>tabnext 9<cr>", { desc = "Switch to 9th workspace" })
map("n", "<Leader><Tab>0", "<cmd>tablast<cr>", { desc = "Switch to final workspace" })

-- ============================================================================
-- Batch 6: 剩余可映射项（project extras / search links / git remote / open）
-- ============================================================================

local function projects_file()
  return vim.fn.stdpath("state") .. "/doom-known-projects.txt"
end

local function read_projects()
  local path = projects_file()
  if vim.fn.filereadable(path) ~= 1 then
    return {}
  end
  return vim.fn.readfile(path)
end

local function write_projects(list)
  vim.fn.writefile(list, projects_file())
end

local function git_remote_https()
  local url = vim.fn.systemlist("git config --get remote.origin.url")[1] or ""
  url = url:gsub("^git@", "https://"):gsub(":", "/"):gsub("%.git$", ""):gsub("https///", "https://")
  return url
end

-- project extras
map("n", "<Leader>p>", function()
  vim.ui.input({ prompt = "Browse other project: ", default = vim.fn.expand("~") }, function(dir)
    if dir and dir ~= "" then
      vim.cmd("cd " .. vim.fn.fnameescape(dir))
      vim.cmd("edit " .. vim.fn.fnameescape(dir))
    end
  end)
end, { desc = "Browse other project" })
map("n", "<Leader>pa", function()
  local root = vim.fn.getcwd()
  local list = read_projects()
  for _, p in ipairs(list) do
    if p == root then
      vim.notify("Already known: " .. root, vim.log.levels.INFO)
      return
    end
  end
  table.insert(list, root)
  write_projects(list)
  vim.notify("Added project: " .. root, vim.log.levels.INFO)
end, { desc = "Add new project" })
map("n", "<Leader>pd", function()
  local root = vim.fn.getcwd()
  local list = vim.tbl_filter(function(p)
    return p ~= root
  end, read_projects())
  write_projects(list)
  vim.notify("Removed project: " .. root, vim.log.levels.INFO)
end, { desc = "Remove known project" })
map("n", "<Leader>pD", function()
  vim.ui.input({ prompt = "Discover under: ", default = vim.fn.expand("~/src") }, function(dir)
    if not dir or dir == "" then
      return
    end
    local found = vim.fn.systemlist({ "find", dir, "-maxdepth", "3", "-name", ".git", "-type", "d" })
    local list = read_projects()
    local set = {}
    for _, p in ipairs(list) do
      set[p] = true
    end
    local n = 0
    for _, g in ipairs(found) do
      local root = vim.fn.fnamemodify(g, ":h")
      if not set[root] then
        table.insert(list, root)
        n = n + 1
      end
    end
    write_projects(list)
    vim.notify("Discovered " .. n .. " projects", vim.log.levels.INFO)
  end)
end, { desc = "Discover projects in folder" })
map("n", "<Leader>pC", function()
  local cmd = vim.g._doom_last_project_cmd
  if not cmd then
    vim.notify("No last project command", vim.log.levels.WARN)
    return
  end
  vim.cmd("!" .. cmd)
end, { desc = "Repeat last command" })
map("n", "<Leader>pe", function()
  for _, name in ipairs({ ".nvim.lua", ".editorconfig", ".dir-locals.el", "Makefile" }) do
    local p = vim.fn.getcwd() .. "/" .. name
    if vim.fn.filereadable(p) == 1 then
      vim.cmd("edit " .. vim.fn.fnameescape(p))
      return
    end
  end
  vim.notify("No project local config found", vim.log.levels.WARN)
end, { desc = "Edit project .dir-locals" })
map("n", "<Leader>pg", function()
  for _, name in ipairs({ "Makefile", "package.json", "Cargo.toml", "go.mod", "pyproject.toml" }) do
    local p = vim.fn.getcwd() .. "/" .. name
    if vim.fn.filereadable(p) == 1 then
      vim.cmd("edit " .. vim.fn.fnameescape(p))
      return
    end
  end
  vim.notify("No configure file found", vim.log.levels.WARN)
end, { desc = "Configure project" })
map("n", "<Leader>pi", function()
  vim.notify("Project cache invalidated (noop without projectile)", vim.log.levels.INFO)
end, { desc = "Invalidate project cache" })
map("n", "<Leader>po", function()
  local file = vim.fn.expand("%:p")
  if file == "" then
    return
  end
  local alts = {
    [".c"] = ".h",
    [".h"] = ".c",
    [".cpp"] = ".hpp",
    [".hpp"] = ".cpp",
    [".ts"] = ".js",
    [".js"] = ".ts",
    [".tsx"] = ".jsx",
    [".jsx"] = ".tsx",
  }
  local ext = file:match("(%.[^%.]+)$")
  local alt = ext and alts[ext]
  if not alt then
    vim.notify("No sibling mapping for " .. tostring(ext), vim.log.levels.WARN)
    return
  end
  local sibling = file:gsub(ext .. "$", alt)
  if vim.fn.filereadable(sibling) == 1 then
    vim.cmd("edit " .. vim.fn.fnameescape(sibling))
  else
    vim.notify("Sibling not found: " .. sibling, vim.log.levels.WARN)
  end
end, { desc = "Find sibling file" })
map("n", "<Leader>pR", function()
  vim.ui.input({ prompt = "Run project: ", default = "make run" }, function(cmd)
    if cmd and cmd ~= "" then
      vim.g._doom_last_project_cmd = cmd
      vim.cmd("!" .. cmd)
    end
  end)
end, { desc = "Run project" })
map("n", "<Leader>pT", function()
  vim.ui.input({ prompt = "Test project: ", default = "make test" }, function(cmd)
    if cmd and cmd ~= "" then
      vim.g._doom_last_project_cmd = cmd
      vim.cmd("!" .. cmd)
    end
  end)
end, { desc = "Test project" })

-- search leftovers
map("n", "<Leader>sl", function()
  vim.cmd("normal! gx")
end, { desc = "Jump to visible link" })
map("n", "<Leader>sL", function()
  local word = vim.fn.expand("<cfile>")
  if word ~= "" and vim.fn.filereadable(word) == 1 then
    vim.cmd("edit " .. vim.fn.fnameescape(word))
  else
    local ok, fzf = pcall(require, "fzf-lua")
    if ok then
      fzf.files({ query = word })
    end
  end
end, { desc = "Jump to link" })
map("n", "<Leader>sk", fzf_lua("help_tags"), { desc = "Look up in local docsets" })
map("n", "<Leader>sK", fzf_lua("help_tags"), { desc = "Look up in all docsets" })
map("n", "<Leader>st", function()
  local w = vim.fn.expand("<cword>")
  vim.fn.jobstart({ "open", "https://duckduckgo.com/?q=define+" .. vim.fn.escape(w, " ") }, { detach = true })
end, { desc = "Dictionary" })
map("n", "<Leader>sT", function()
  local w = vim.fn.expand("<cword>")
  vim.fn.jobstart({ "open", "https://duckduckgo.com/?q=synonym+" .. vim.fn.escape(w, " ") }, { detach = true })
end, { desc = "Thesaurus" })

-- git remote / clone extras
map("n", "<Leader>gY", function()
  local url = git_remote_https()
  if url == "" then
    vim.notify("No remote", vim.log.levels.WARN)
    return
  end
  vim.fn.setreg("+", url)
  vim.notify("Yanked homepage: " .. url, vim.log.levels.INFO)
end, { desc = "Copy link to homepage" })
map("n", "<Leader>go", function()
  local url = git_remote_https()
  local file = vim.fn.fnamemodify(vim.fn.expand("%:p"), ":.")
  local line = vim.fn.line(".")
  if url ~= "" then
    local full = string.format("%s/blob/HEAD/%s#L%d", url, file, line)
    vim.fn.jobstart({ "open", full }, { detach = true })
  end
end, { desc = "Browse file or region" })
map("n", "<Leader>gh", function()
  local url = git_remote_https()
  if url ~= "" then
    vim.fn.jobstart({ "open", url }, { detach = true })
  end
end, { desc = "Browse homepage" })
map("n", "<Leader>cN", function()
  vim.ui.input({ prompt = "git clone URL: " }, function(url)
    if url and url ~= "" then
      vim.fn.jobstart({ "git", "clone", url }, { detach = true })
      vim.notify("Cloning " .. url, vim.log.levels.INFO)
    end
  end)
end, { desc = "Magit clone" })
map("n", "<Leader>gD", function()
  local file = vim.fn.expand("%:p")
  if file == "" then
    return
  end
  vim.fn.system({ "git", "rm", "-f", "--", file })
  vim.cmd("bdelete!")
  vim.notify("git rm " .. file, vim.log.levels.INFO)
end, { desc = "Magit file delete" })
map("n", "<Leader>g/", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.git_status then
    fzf.git_status()
  end
end, { desc = "Magit dispatch" })
map("n", "<Leader>g.", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok and fzf.git_bcommits then
    fzf.git_bcommits()
  end
end, { desc = "Magit file dispatch" })

-- open leftovers
map("n", "<Leader>o/", "<cmd>Oil<cr>", { desc = "Open directory (oil)" })
map("n", "<Leader>od", function()
  vim.notify("Debugger: install nvim-dap to enable", vim.log.levels.INFO)
end, { desc = "Start debugger" })
map("n", "<Leader>om", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.grep({ cwd = notes_dir(), search = ":" })
  end
end, { desc = "Tags search" })
map("n", "<Leader>ov", function()
  local ok, fzf = pcall(require, "fzf-lua")
  if ok then
    fzf.grep({ cwd = notes_dir() })
  end
end, { desc = "View search" })
map("n", "<Leader>bI", fzf_lua("buffers"), { desc = "ibuffer workspace" })

-- ============================================================================
-- 折叠 (Evil z) - 使用Vim原生折叠命令
-- ============================================================================
map("n", "za", "za", { desc = "Toggle fold" })
map("n", "zc", "zc", { desc = "Close fold" })
map("n", "zr", "zr", { desc = "Open all folds" })
map("n", "zm", "zm", { desc = "Close all folds" })

-- ============================================================================
-- 列表/补全内操作 (使用Telescope默认键位)
-- ============================================================================
-- 已在Telescope映射中设置

-- 传统Vim快捷键保留
map("n", "gd", vim.lsp.buf.definition, { desc = "Go to definition" })
map("n", "gr", function()
  local ok, builtin = pcall(require, "telescope.builtin")
  if ok then
    builtin.lsp_references()
  else
    vim.lsp.buf.references()
  end
end, { desc = "Find references with preview" })
map("n", "gi", vim.lsp.buf.implementation, { desc = "Go to implementation" })
map("n", "K", vim.lsp.buf.hover, { desc = "Show documentation" })

-- 插件管理快捷键保留
map("n", "<Leader>uu", function() vim.cmd("Lazy update") end, { desc = "Update all plugins" })
map("n", "<Leader>uc", function() vim.cmd("Lazy check") end, { desc = "Check for updates" })
map("n", "<Leader>us", function() vim.cmd("Lazy sync") end, { desc = "Sync plugins" })
map("n", "<Leader>uh", function() vim.cmd("Lazy home") end, { desc = "Open Lazy home" })
map("n", "<Leader>U", function()
  require("core.keymap-usage").report(vim.v.count1 > 1 and vim.v.count1 or 30)
end, { desc = "键位使用统计 (可带 count 指定天数)" })
map("n", "<Leader>ul", function() vim.cmd("Lazy clean") end, { desc = "Clean unused plugins" })
map("n", "<Leader>ui", function() vim.cmd("Lazy install") end, { desc = "Install missing plugins" })

-- 复制粘贴（不用 SPC p，避免与 Doom +project 冲突）
map("v", "<Leader>y", '"+y', { desc = "Yank to system clipboard" })
map("n", "<Leader>yy", '"+yy', { desc = "Yank line to system clipboard" })
map("n", "<Leader>yp", '"+p', { desc = "Paste from system clipboard" })
map("n", "<Leader>yP", '"+P', { desc = "Paste before cursor from system clipboard" })
map("v", "<Leader>yp", '"+p', { desc = "Paste from system clipboard" })
map("n", "<Leader>ya", 'gg"+yG', { desc = "Yank entire file to clipboard" })

-- 字体大小调整保留
if vim.fn.has("gui_running") == 1 then
  map("n", "<Leader>=", function()
    local current_font = vim.opt.guifont:get()[1] or "PTMono-Regular:h12"
    local size = current_font:match("h(%d+)") or 12
    local new_size = math.min(tonumber(size) + 1, 24)  -- 最大 24
    local new_font = current_font:gsub("h%d+", "h" .. new_size)
    vim.opt.guifont = new_font
    vim.notify("Font size: " .. new_size, vim.log.levels.INFO)
  end, { desc = "Increase font size" })

  map("n", "<Leader>-", function()
    local current_font = vim.opt.guifont:get()[1] or "PTMono-Regular:h12"
    local size = current_font:match("h(%d+)") or 12
    local new_size = math.max(tonumber(size) - 1, 8)  -- 最小 8
    local new_font = current_font:gsub("h%d+", "h" .. new_size)
    vim.opt.guifont = new_font
    vim.notify("Font size: " .. new_size, vim.log.levels.INFO)
  end, { desc = "Decrease font size" })
end

-- ============================================================================
-- Batch 7: SPC m（Markdown 预览）
--   动作实现见 lua/custom/md-browser.lua；插件定义见 plugins/markdown.lua
--   SPC m p  浏览器预览（切换）  markdown-preview.nvim；不可用时自动兜底导出 HTML
--   SPC m P  停止预览服务
--   SPC m r  缓冲区内渲染（切换）render-markdown.nvim
--   SPC m b  编译预览二进制     需要 node / npm，首次使用与升级后执行
--   SPC m D  预览诊断           打印二进制 / node / 服务状态
--   SPC m h  兜底渲染到浏览器   不依赖插件，导出一份 HTML 快照
-- ============================================================================

local md = require("custom.md-browser")

local function is_markdown_buf()
  local fts = vim.g.mkdp_filetypes or { "markdown" }
  local ft = vim.bo.filetype
  for _, v in ipairs(fts) do
    if v == ft then
      return true
    end
  end
  return false
end

map("n", "<Leader>mp", function()
  if not is_markdown_buf() then
    local ft = vim.bo.filetype
    vim.notify(
      "浏览器预览只在 markdown 缓冲区可用，当前 filetype：" .. (ft == "" and "<none>" or ft),
      vim.log.levels.WARN
    )
    return
  end
  md.toggle()
end, { desc = "Markdown: 浏览器预览（切换）" })

map("n", "<Leader>mP", function()
  md.stop()
end, { desc = "Markdown: 停止预览" })

map("n", "<Leader>mr", function()
  local ok, rm = pcall(require, "render-markdown")
  if not ok then
    pcall(vim.cmd, "Lazy load render-markdown.nvim")
    ok, rm = pcall(require, "render-markdown")
  end
  if not ok then
    vim.notify("render-markdown.nvim 不可用", vim.log.levels.WARN)
    return
  end
  rm.toggle()
end, { desc = "Markdown: 缓冲区渲染（切换）" })

map("n", "<Leader>mb", function()
  vim.cmd("Lazy build markdown-preview.nvim")
end, { desc = "Markdown: 编译预览二进制" })

map("n", "<Leader>mD", function()
  pcall(vim.cmd, "Lazy load markdown-preview.nvim")
  vim.notify(md.doctor(), vim.log.levels.INFO, { title = "Markdown 预览诊断" })
end, { desc = "Markdown: 预览诊断" })

map("n", "<Leader>mh", function()
  md.fallback("手动兜底渲染")
end, { desc = "Markdown: 兜底渲染到浏览器" })

-- ---------------------------------------------------------------------------
-- 配置热重载（SPC rr 手动；保存本配置目录内 .lua 文件时自动触发）
-- ---------------------------------------------------------------------------
-- 清空 core/custom/plugins 模块缓存后按 init.lua 的顺序重新 require。
-- 这一步只覆盖 core 层（options/keymaps/theme/autosave/custom），不会重跑 lazy
-- 插件的 config —— 插件 config 只在启动时由 lazy 执行一次。所以插件级改动
-- （如在 plugins/annotate.lua 里新加的键位、which-key 分组）必须另外 reload 插件。
-- 注: pi.nvim 插件源码（~/source/nvim-plugin/pi.nvim）改动仍需重启 nvim。
local reload_config = function(quiet)
  local errors = {}
  for k in pairs(package.loaded) do
    if k:match("^core%.") or k:match("^custom%.") or k:match("^plugins%.") then
      package.loaded[k] = nil
    end
  end
  for _, mod in ipairs({ "core.env", "core.options", "core.keymaps", "core.theme", "core.autosave" }) do
    local ok, err = pcall(require, mod)
    if not ok then
      table.insert(errors, mod .. ": " .. tostring(err))
    end
  end
  if #errors > 0 then
    vim.notify("配置重载有错误:\n" .. table.concat(errors, "\n"), vim.log.levels.ERROR)
    return false
  end
  if not quiet then
    vim.notify("配置已重载 (options/keymaps/theme/autosave/custom)", vim.log.levels.INFO)
  end
  return true
end

-- 通过 lazy 重跑插件 config 并清掉插件模块缓存（无需重启）。
-- 只重载适合热更的插件；改到其它插件用 :Lazy reload <name>。
local HOT_RELOAD_PLUGINS = { "annotate", "which-key.nvim" }
local reload_plugin_configs = function(quiet)
  local ok_cfg, Config = pcall(require, "lazy.core.config")
  local ok_loader, loader = pcall(require, "lazy.core.loader")
  if not (ok_cfg and ok_loader) then
    return
  end
  local done, failed = {}, {}
  for _, name in ipairs(HOT_RELOAD_PLUGINS) do
    local plugin = Config.plugins[name]
    if plugin and plugin._ and plugin._.loaded then
      if pcall(loader.reload, plugin) then
        done[#done + 1] = name
      else
        failed[#failed + 1] = name
      end
    end
  end
  if not quiet then
    if #done > 0 then
      vim.notify("已重载插件 config: " .. table.concat(done, ", "), vim.log.levels.INFO)
    end
    if #failed > 0 then
      vim.notify("插件 reload 失败: " .. table.concat(failed, ", "), vim.log.levels.ERROR)
    end
  end
end

map("n", "<Leader>rr", function()
  if reload_config() then
    reload_plugin_configs(false)
  end
end, { desc = "重载配置 + 插件 config（不重启 nvim）" })

-- 保存配置目录内的 .lua 文件后自动热重载（写坏的代码只会报错通知，不会炸会话）
-- fnamemodify(":p") 先把 ~ 展开成绝对路径，resolve 再解掉 ~/.config/nvim 这层符号链接
local cfg_root = vim.fn.resolve(vim.fn.fnamemodify(vim.fn.stdpath("config"), ":p")):gsub("/+$", "")
vim.api.nvim_create_augroup("cfg_autoreload", { clear = true })
vim.api.nvim_create_autocmd("BufWritePost", {
  group = "cfg_autoreload",
  callback = function(args)
    local path = vim.fn.resolve(vim.api.nvim_buf_get_name(args.buf))
    if not path:match("%.lua$") or path:sub(1, #cfg_root) ~= cfg_root then
      return
    end
    -- 保存 plugins/*.lua（插件 spec/config）时顺带重跑插件 config；
    -- 其余 core 文件只重载 core 层，避免每次保存都重跑一堆插件。
    local is_plugin_spec = path:find(cfg_root .. "/lua/plugins/", 1, true) == 1
    vim.schedule(function()
      reload_config(true) -- 静默成功，出错才通知
      if is_plugin_spec then
        reload_plugin_configs(true)
      end
    end)
  end,
})
