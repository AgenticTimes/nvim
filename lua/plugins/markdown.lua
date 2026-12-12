-- Markdown 预览:render-markdown(buffer 内美化) + markdown-preview(浏览器,含 mermaid 渲染)
return {
  {
    "iamcco/markdown-preview.nvim",
    cmd = { "MarkdownPreview", "MarkdownPreviewToggle", "MarkdownPreviewStop" },
    ft = "markdown",
    build = function()
      -- lazy 的 build 阶段未必已把插件目录加进 rtp，autoload 解析不到会 E117；
      -- 显式补 rtp 后用 install_sync 同步下载预编译二进制
      vim.opt.rtp:append(vim.fn.stdpath("data") .. "/lazy/markdown-preview.nvim")
      vim.fn["mkdp#util#install_sync"]()
    end,
    init = function()
      -- g: 变量必须在插件加载前设置
      vim.g.mkdp_filetypes = { "markdown", "markdown.pandoc", "rmd", "quarto" }
      vim.g.mkdp_auto_start = 0          -- 打开 .md 不自动开预览（用 <Leader>mp 手动开）
      vim.g.mkdp_auto_close = 1          -- 离开 markdown buffer 时自动停预览
      vim.g.mkdp_refresh_slow = 0        -- 0 = 实时刷新（含未保存内容）
      vim.g.mkdp_command_for_global = 0  -- 仅 markdown buffer 可用命令
      vim.g.mkdp_open_to_the_world = 0   -- 仅本机可访问
      vim.g.mkdp_open_ip = ""
      vim.g.mkdp_browser = ""            -- 空 = 系统默认浏览器
      vim.g.mkdp_echo_preview_url = 1    -- 命令行回显预览地址
      vim.g.mkdp_port = ""
      vim.g.mkdp_page_title = "${name}"
      vim.g.mkdp_preview_options = {
        mkit = {},
        katex = {},
        uml = {},
        maid = {},
        disable_sync_scroll = 0,
        sync_scroll_type = "middle",    -- 双向同步滚动
        hide_yaml_meta = 1,
        sequence_diagrams = {},
        flowchart_diagrams = {},
        content_editable = false,
        disable_filename = 1,
        toc = {},
      }
    end,
  },
  {
    "MeanderingProgrammer/render-markdown.nvim",
    event = "VeryLazy",
    config = function()
       require("render-markdown").setup({
        -- 光标所在行暂时隐藏插件的渲染（overlay/conceal），显示原文，便于左右移动和编辑
        anti_conceal = {
          enabled = true,
        },
        -- pi.nvim 聊天缓冲区也用 markdown 渲染（agent_end 后自动开启，见其 markdown_preview）
        file_types = { "markdown", "pi-chat" },
        overrides = {
          filetype = {
            -- 聊天区默认关闭：流式期间和框线不打架；pi.nvim 在每次响应完成后
            -- 按缓冲区自动打开（render.lua 的 chat_preview）。
            ["pi-chat"] = {
              enabled = false,
              anti_conceal = { enabled = false },
              sign = { enabled = false },
            },
          },
        },
        win_options = {
          concealcursor = { rendered = "" },
        },
        pipe_table = {
          enabled = true,
          style = "normal",
          cell = "raw",
          padding = 0,
          min_width = 0,
          border_enabled = false,
          -- 行与行之间浅色分割线的高亮（虚拟行之间无分割线）
          row_divider_hl = "Comment",
        },
         link = {
           wiki = {
             body = function(ctx)
               -- 从完整路径中提取文件名
               local path = ctx.destination or ctx.text or ""
               local filename = path:match("([^/\\]+)$") or path
               return filename
             end,
           },
         },
         custom_handlers = {
           markdown = require('custom.markdown-handler'),
           markdown_inline = require('custom.markdown-inline-handler'),
         },
      })
    end,
  },
}
