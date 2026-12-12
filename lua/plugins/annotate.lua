-- annotate — 代码内 AI 问答注释（受 punchlist.nvim 启发）
-- 在代码行/选区上提问，pi 的回答渲染为 virtual text 注释，
-- 持久化在项目 .annotate/qa.json，重开文件依然可见；支持多轮追问
-- 优化与函数 trace mock 数据（,zd）。
--
-- 键位：q 家族（question）与 z 家族（本机肌肉记忆）都注册；
-- util.map 自动镜像空格版与逗号版。内置 ,z 注册关闭避免重复。
--
-- 插件目录双机自适应：桌面 bundle 机用 ~/桌面/nvim/annotate，
-- 插件集中机用 ~/source/nvim-plugin/annotate。
local annotate_dir = vim.fn.isdirectory(vim.fn.expand("~/桌面/nvim/annotate")) == 1
    and "~/桌面/nvim/annotate"
    or "~/source/nvim-plugin/annotate"

return {
  dir = vim.fn.expand(annotate_dir),
  name = "annotate",
  lazy = false,
  config = function()
    require("annotate").setup({
      data_dir = ".annotate",
      keymaps = false, -- 键位统一在这里注册
      wrap_width_max = 88,
      -- model = "glm-5.3", -- 留空用 pi 全局默认模型
    })
    local map = require("core.keymaps.util").map
    local A = require("annotate")

    local function edit_in_pi()
      local text = A.text()
      if not text then
        vim.notify("annotate: 此行没有注释", vim.log.levels.WARN)
        return
      end
      local ui = require("pi.ui")
      if not ui.is_open() then
        ui.open()
      end
      ui.open_input({ no_yank = true })
      local b = ui.input_buf()
      if b and vim.api.nvim_buf_is_valid(b) then
        vim.api.nvim_buf_set_lines(b, 0, -1, false, vim.split(text, "\n", { plain = true }))
        local n = vim.api.nvim_buf_line_count(b)
        local last = vim.api.nvim_buf_get_lines(b, n - 1, n, false)[1] or ""
        vim.api.nvim_win_set_cursor(0, { n, #last })
        vim.cmd("startinsert!")
      end
    end

    local function bind(prefix)
      map("n", prefix .. "a", function() A.ask(nil) end, { desc = "annotate: AI 提问/追问" })
      map("v", prefix .. "a", function() A.ask(nil) end, { desc = "annotate: AI 提问/追问" })
      map("n", prefix .. "d", A.trace, { desc = "annotate: 函数 trace mock 数据" })
      map("n", prefix .. "p", A.peek, { desc = "annotate: 查看问答" })
      map("n", prefix .. "y", A.copy, { desc = "annotate: 复制问答内容到剪贴板" })
      map("n", prefix .. "w", A.deepseek, { desc = "annotate: 复制代码+问答并打开 DeepSeek" })
      map("n", prefix .. "e", edit_in_pi, { desc = "annotate: 打开 pi 并把当前注释填入输入框" })
      map("n", prefix .. "x", A.delete, { desc = "annotate: 删除注释" })
      map("n", prefix .. "r", function() A.reanchor(nil) end, { desc = "annotate: 重新锚定" })
      map("v", prefix .. "r", function() A.reanchor(nil) end, { desc = "annotate: 重新锚定" })
      map("n", prefix .. "t", A.toggle, { desc = "annotate: 展开或折叠" })
      map("n", prefix .. "]", A.next, { desc = "annotate: 下一个注释" })
      map("n", prefix .. "[", A.prev, { desc = "annotate: 上一个注释" })
      map("n", prefix .. "o", function() A.cycle(1) end, { desc = "annotate: 下一轮回答" })
      map("n", prefix .. "O", function() A.cycle(-1) end, { desc = "annotate: 上一轮回答" })
      map("n", prefix .. "l", function() A.list("buffer") end, { desc = "annotate: 注释列表并跳转" })
      map("n", prefix .. "L", function() A.list("project") end, { desc = "annotate: 项目全部注释列表" })
    end

    bind("<Leader>q") -- 小写 q = question
    bind("<Leader>z") -- z 家族 = 本机肌肉记忆（等价键位）
  end,
}
