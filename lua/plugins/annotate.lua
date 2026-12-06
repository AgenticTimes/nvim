-- annotate — 代码内 AI 问答注释（受 punchlist.nvim 启发）
-- 在代码行/选区上提问（,za），pi 的回答渲染为 virtual text 注释，
-- 持久化在项目 .annotate/qa.json，重开文件依然可见；支持多轮追问
-- 优化（,za 再问 / ,zo ,zO 切换轮次 / ,zp 查看全部）。
return {
  dir = vim.fn.expand("~/source/nvim-plugin/annotate"),
  name = "annotate",
  lazy = false,
    config = function()
      require("annotate").setup({
        data_dir = ".annotate",
        keymaps = true,
        wrap_width_max = 88,
        -- model = "glm-5.3", -- 留空用 pi 全局默认模型
      })
      -- 本家键位习惯是空格 leader: 注册 <Leader>z 家族
      -- (util.map 会自动把空格版镜像到 ,z 逗号版, 与插件内置注册等价)
      local map = require("core.keymaps.util").map
      local A = require("annotate")
      map("n", "<Leader>za", function() A.ask(nil) end, { desc = "annotate: AI 提问/追问" })
      map("v", "<Leader>za", function() A.ask(nil) end, { desc = "annotate: AI 提问/追问" })
      map("n", "<Leader>zd", A.trace, { desc = "annotate: 函数 trace mock 数据" })
      map("n", "<Leader>zp", A.peek, { desc = "annotate: 查看问答" })
      map("n", "<Leader>zy", A.copy, { desc = "annotate: 复制问答内容到剪贴板" })
      map("n", "<Leader>ze", function()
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
      end, { desc = "annotate: 打开 pi 并把当前注释填入输入框" })
      map("n", "<Leader>zx", A.delete, { desc = "annotate: 删除注释" })
      map("n", "<Leader>zr", function() A.reanchor(nil) end, { desc = "annotate: 重新锚定" })
      map("v", "<Leader>zr", function() A.reanchor(nil) end, { desc = "annotate: 重新锚定" })
      map("n", "<Leader>zt", A.toggle, { desc = "annotate: 展开或折叠" })
      map("n", "<Leader>z]", A.next, { desc = "annotate: 下一个注释" })
      map("n", "<Leader>z[", A.prev, { desc = "annotate: 上一个注释" })
      map("n", "<Leader>zo", function() A.cycle(1) end, { desc = "annotate: 下一轮回答" })
      map("n", "<Leader>zO", function() A.cycle(-1) end, { desc = "annotate: 上一轮回答" })
      map("n", "<Leader>zl", function() A.list("buffer") end, { desc = "annotate: 注释列表并跳转" })
      map("n", "<Leader>zL", function() A.list("project") end, { desc = "annotate: 项目全部注释列表" })
    end,
}
