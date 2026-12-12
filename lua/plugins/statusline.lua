-- 状态栏:lualine + trouble.nvim 扩展
return {
  {
    "nvim-lualine/lualine.nvim",
    dependencies = {
      "nvim-tree/nvim-web-devicons",
      "lewis6991/gitsigns.nvim",
    },
    config = function()
      require("lualine").setup({
        options = {
          theme = "tokyonight",
          globalstatus = true,
          component_separators = "|",
          section_separators = { left = "", right = "" },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = {
            {
              "branch",
              fmt = function(s)
                return "󰘬 " .. s
              end,
            },
            "diff",
            "diagnostics",
          },
          -- 路径显示: 0=仅文件名 1=相对 cwd(项目根) 2=绝对路径 3=绝对路径(home 记为 ~) 4=父目录/文件名
          -- shorting_target: 路径超过该宽度时中段以 … 截断, 保证状态栏不被撑爆
          lualine_c = {
            { "filename", path = 1, shorting_target = 40 },
          },
          lualine_x = {
            {
              function()
                local ok, sl = pcall(require, "pi.statusline")
                if not ok then
                  return ""
                end
                return sl.lualine()
              end,
              cond = function()
                local ok, sl = pcall(require, "pi.statusline")
                return ok and sl.lualine() ~= ""
              end,
              color = { fg = "#e0af68", gui = "bold" },
            },
            "encoding",
            "fileformat",
            "filetype",
            {
              "lsp",
              fmt = function()
                local clients = vim.lsp.get_clients()
                if #clients == 0 then
                  return ""
                end
                return "󰘦 " .. clients[1].name
              end,
            },
          },
          lualine_y = { "progress" },
          lualine_z = {
            "location",
            function()
              return vim.g.readonly_enabled and "󰈵 READONLY" or ""
            end,
          },
        },
        inactive_sections = {
          lualine_a = {},
          lualine_b = {},
          lualine_c = { { "filename", path = 1, shorting_target = 40 } },
          lualine_x = { "location" },
          lualine_y = {},
          lualine_z = {},
        },
        tabline = {},
        extensions = { "nvim-tree", "toggleterm", "trouble" },
      })
    end,
  },
}
