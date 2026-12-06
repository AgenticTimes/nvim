-- rsi — 仓库本地、人审的工作流记忆（record/stop/show/hirl/relearn）
-- 记录你在 nvim 里的命令与编辑 -> stop 分析成 intent/action/result -> hirl 人工调整
-- -> 成熟 workflow 写入 .rsi/ 与 AGENTS.md，供 pi/opencode 读取。
return {
  dir = vim.fn.expand("~/source/nvim-plugin/rsi.nvim"),
  name = "rsi.nvim",
  lazy = false,
  config = function()
    require("rsi").setup({
      keymaps = true,
      keymap_prefix = "<Leader>R",
      -- 不需要 pi 自动提议时：agent = { provider = "none" }
    })
  end,
}
