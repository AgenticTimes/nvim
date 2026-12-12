-- logic-graph.nvim: 本地逻辑图库(不进 git), 光标函数 ↔ mermaid 图
-- internal = 函数内部逻辑图; context = 所在大流程调用链图(链上函数公用)
-- 键位: gc/gC 看图(git commit/clone 已迁至 cn/cN), ge/gE 生成, gl 列表, gt 切换
return {
  dir = vim.fn.expand("~/source/nvim-plugin/logic-graph.nvim"),
  name = "logic-graph",
  lazy = true,
  cmd = { "LogicGraphShow", "LogicGraphGen", "LogicGraphList" },
  keys = {
    { "<Leader>gc", function() require("logic-graph").show_at_cursor("internal") end, desc = "函数内部逻辑图" },
    { "<Leader>gC", function() require("logic-graph").show_at_cursor("context") end, desc = "函数所在大流程图" },
    { "<Leader>gt", function()
        local flip = require("logic-graph.state").flip
        require("logic-graph").show_at_cursor(flip())
      end, desc = "internal/context 图切换" },
    { "<Leader>gl", function() require("logic-graph").list() end, desc = "逻辑图库列表" },
    { "<Leader>ge", function() require("logic-graph").generate("internal") end, desc = "AI 生成内部逻辑图" },
    { "<Leader>gE", function() require("logic-graph").generate("context") end, desc = "AI 生成大流程图" },
  },
  config = function()
    require("logic-graph").setup()
  end,
}
