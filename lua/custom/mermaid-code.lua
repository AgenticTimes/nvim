-- Mermaid 代码块优化渲染：将 ```mermaid 渲染为 ASCII 图形
-- 继承默认 code 渲染器，仅对 mermaid 类型的代码块追加 ASCII 渲染
local Code = require('render-markdown.render.markdown.code')

---@class render.md.render.CodeMermaid: render.md.render.Code
local M = setmetatable({}, { __index = Code })
-- 关键：必须显式设置 M.__index = M，否则 instance:setup() 解析到 nil（继承模式与插件自身一致）
M.__index = M

---有效 mermaid 语言标识（可在此追加别名）
local MERMAID_LANGS = { ['mermaid'] = true, ['mmd'] = true }

---@protected
---@return boolean
function M:setup()
    -- 记录是否为 mermaid 块（基于语言名判断）
    self._is_mermaid = false
    local info = self.node:child('info_string')
    local language = info and info:child('language')
    if language and MERMAID_LANGS[language.text] then
        self._is_mermaid = true
    end
    -- 仍执行父类 setup，保留边框/背景/语言标签等默认行为
    return Code.setup(self)
end

---@protected
function M:run()
    Code.run(self)
    if not self._is_mermaid then
        return
    end
    local ok, ascii = pcall(function()
        return self:render_ascii()
    end)
    if not ok or not ascii or #ascii == 0 then
        return
    end
    self:display(ascii)
end

---运行 `mermaid-ascii` 将块内源码转为 ASCII 行列表
---@return string[]
function M:render_ascii()
    -- fenced_code_block: 首行 ```mermaid，末行 ```
    local start_row = self.node.start_row
    local end_row = self.node.end_row - 1
    if end_row - start_row < 2 then
        return {}
    end
    local lines = {}
    for row = start_row + 1, end_row - 1 do
        local buffer_line = vim.fn.getbufline(self.context.buf, row + 1)
        lines[#lines + 1] = buffer_line[1] or ''
    end
    local source = table.concat(lines, '\n')
    if source:match('^%s*$') then
        return {}
    end
    -- systemlist 第二参数作为 stdin 内容传入
    local out = vim.fn.systemlist({ 'mermaid-ascii' }, source, 0)
    if vim.v.shell_error ~= 0 or type(out) ~= 'table' then
        return {}
    end
    local ascii = {}
    for _, line in ipairs(out) do
        local trimmed_end = line:gsub('%s+$', '')
        if trimmed_end ~= '' then
            ascii[#ascii + 1] = trimmed_end
        end
    end
    return ascii
end

---在代码块上方显示 ASCII，并隐藏原始源码
---@param ascii string[]
function M:display(ascii)
    local highlight = 'Comment'
    -- 上方虚拟行：每条 ASCII 行缩进到与代码块一致的起始列
    local virt_lines = {}
    local indent = self:indent():line(true):get()
    for _, line in ipairs(ascii) do
        local row = {}
        for _, part in ipairs(indent) do
            row[#row + 1] = part
        end
        row[#row + 1] = { line, highlight }
        virt_lines[#virt_lines + 1] = row
    end

    local start_row = self.node.start_row
    local end_row = self.node.end_row - 1

    -- 1) 在代码块上方渲染 ASCII（虚拟行）
    self.marks:add(self.config, false, start_row, 0, {
        priority = (self.config.priority or 0) + 10,
        virt_lines = virt_lines,
        virt_lines_above = true,
    })

    -- 2) 隐藏原始 mermaid 源码（光标移入时 render-markdown 的 anti_conceal 会自动显示）
    for row = start_row, end_row do
        local buffer_line = vim.fn.getbufline(self.context.buf, row + 1)
        local text = buffer_line[1] or ''
        self.marks:add(self.config, true, row, 0, {
            end_row = row + 1,
            end_col = math.max(#text, 1),
            conceal = '',
        })
    end
end

return M
