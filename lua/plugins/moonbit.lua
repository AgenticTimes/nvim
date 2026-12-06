-- MoonBit 语言支持：官方社区插件（LSP + ftdetect + jsonls schema + mooncakes）。
-- LSP 走原生 moon-lsp（~/.moon/bin/moon-lsp --stdio）。
-- 旧版 nvim-treesitter 没有新版 require('nvim-treesitter').install，这里 shim 一下，
-- 避免 moonbit.setup 在 treesitter 阶段报错中断（parser 已在 editor.lua 注册并手动装好）。
return {
  "moonbit-community/moonbit.nvim",
  ft = { "moonbit" },
  opts = {
    lsp = { native = true },
    treesitter = { enabled = true },
    mooncakes = { use_local = true, virtual_text = false },
  },
  config = function(_, opts)
    local ok, nt = pcall(require, "nvim-treesitter")
    if ok and type(nt.install) ~= "function" then
      nt.install = function(list)
        local parsers = require("nvim-treesitter.parsers")
        for _, p in ipairs(list) do
          if not (parsers.has_parser and parsers.has_parser(p)) then
            pcall(vim.cmd, "TSInstallSync " .. p)
          end
        end
      end
    end
    require("moonbit").setup(opts)
  end,
}
