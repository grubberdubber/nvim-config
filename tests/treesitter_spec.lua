local H = dofile "tests/helpers.lua"

local cases = {
    { "sample.swift", "swift", "swift", "let answer = 42" },
    { "sample.jsx", "javascriptreact", "javascript", "const App = () => <div />;" },
    { "sample.tsx", "typescriptreact", "tsx", "const App = () => <div />;" },
    { "sample.html", "html", "html", "<div>text</div>" },
    { "sample.xml", "xml", "xml", "<root>text</root>" },
}
local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")

for _, case in ipairs(cases) do
    local name, ft, lang, source = unpack(case)
    local file = dir .. "/" .. name
    vim.fn.writefile({ source }, file)
    vim.cmd.edit(vim.fn.fnameescape(file))
    local buf = vim.api.nvim_get_current_buf()
    H.check(name .. " detects filetype", vim.bo[buf].filetype == ft, vim.bo[buf].filetype)
    local hl = vim.treesitter.highlighter.active[buf]
    H.check(name .. " starts the right highlighter", hl ~= nil and hl.tree:lang() == lang)
    local indentexpr = (ft == "html" or ft == "xml") and "" or "v:lua.require'nvim-treesitter'.indentexpr()"
    H.check(name .. " preserves configured indentation", vim.bo[buf].indentexpr == indentexpr, vim.bo[buf].indentexpr)
    vim.cmd.bwipeout()
end

vim.fn.delete(dir, "rf")
H.finish()
