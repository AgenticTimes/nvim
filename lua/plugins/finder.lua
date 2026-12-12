-- 模糊搜索:telescope + fzf 扩展
return {
  {
    "nvim-telescope/telescope.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      require("telescope").setup({
        defaults = {
          -- 让搜索结果显示文件路径
          path_display = { "smart" },
          -- above pi ask popup (zindex=60) so vim.ui.select / @picker is never covered
          zindex = 100,
          -- 文件搜索时忽略的目录/模式
          file_ignore_patterns = {
            "^%.git/",
            "^node_modules/",
          },
        },
        pickers = {
          find_files = {
            -- 包含隐藏文件，但排除 .git 及 node_modules
            hidden = true,
            find_command = {
              "rg", "--files", "--hidden", "--glob=!**/.git/**",
              "--glob=!**/node_modules/**",
            },
          },
        },
        extensions = {
          ["ui-select"] = require("telescope.themes").get_dropdown({
            -- above typical plugin floats (pi ask uses zindex 60)
            layout_config = { width = 0.6, height = 0.4 },
          }),
        },
      })
    end,
  },

  -- 更好的搜索界面 (fzf native)
  {
    "nvim-telescope/telescope-fzf-native.nvim",
    build = "make",
    config = function()
      require("telescope").load_extension("fzf")
    end,
  },

  -- 用 telescope 接管 vim.ui.select（legendary 快捷键面板、LSP 选择等支持模糊搜索）
  {
    "nvim-telescope/telescope-ui-select.nvim",
    dependencies = { "nvim-telescope/telescope.nvim" },
    config = function()
      -- ensure extension config applied even if telescope loaded first
      pcall(function()
        require("telescope").setup({
          extensions = {
            ["ui-select"] = require("telescope.themes").get_dropdown({
              layout_config = { width = 0.6, height = 0.4 },
            }),
          },
        })
      end)
      require("telescope").load_extension("ui-select")
    end,
  },

  -- 基于原生 fzf 的 picker（更快，大仓库优势明显）
  {
    "ibhagwan/fzf-lua",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      require("fzf-lua").setup({
        -- 文件搜索后端：rg --files，排除 .git 与 node_modules
        -- 注意(Windows): 不要用单引号包 glob。cmd.exe 不剥单引号,
        -- rg 会把 "'!**/.git/**'" 当成「正向包含」glob → 一个文件都不匹配 → 列表显示 0。
        -- 用 --glob=xxx 的等号形式,值里没有空格,任何 shell 都不需要引号。
        files = {
          cmd = "rg --files --hidden --glob=!**/.git/** --glob=!**/node_modules/**",
        },
        -- grep 使用系统 rg
        grep = {
          -- 保留 fzf-lua 默认参数: --column/--line-number 是 entry 行号解析的关键,
          -- 丢了它们 rg 输出没有 file:line:col: 前缀 → 跳转永远落在文件头部。
          -- 在默认参数基础上追加 --hidden 与 .git/node_modules 排除。
          rg_opts = "--column --line-number --no-heading --color=always --ignore-case "
            .. "--max-columns=4096 "
            .. "--hidden --glob=!**/.git/** --glob=!**/node_modules/** "
            .. "-e",
          -- live_grep(<Leader>sp) 打开时不要跑空 query 的 rg:
          -- 默认 exec_empty_query=true 会在输入前把全项目每一行都灌进候选列表,
          -- 换词后旧流还要滚一会儿才被新结果替换 → 大量无关行混入。
          -- (provider normalize 走 "grep" 段, 顶层 live_grep 段读不到)
          exec_empty_query = false,
        },
        winopts = {
          -- bat 未安装时回退到 fzf-lua 内置预览
          preview = { default = "builtin" },
        },
      })
    end,
  },
}
