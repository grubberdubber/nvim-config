-- Headless tests for the EditorConfig integration.
-- The built-in plugin applies .editorconfig on BufRead; these checks make sure
-- the CSS and HTML autocmds stop forcing their own indentation when a project
-- file already declares one.
local H = dofile "tests/helpers.lua"
local ec = require "utils.editorconfig"

-- ── Pure decisions ──────────────────────────────────────────────
H.check("no properties do not declare anything", ec.declares_indent(nil) == false)
H.check("a non-table does not declare anything", ec.declares_indent "indent_size=2" == false)
H.check("indent_size declares the width", ec.declares_indent { indent_size = "2" } == true)
H.check("indent_style declares the style", ec.declares_indent { indent_style = "tab" } == true)
H.check("tab_width declares the width", ec.declares_indent { tab_width = "4" } == true)
H.check("indent_size = unset pins nothing", ec.declares_indent { indent_size = "unset" } == false)
H.check("an unrelated property is ignored", ec.declares_indent { end_of_line = "lf" } == false)
H.check("an empty table is ignored", ec.declares_indent {} == false)

-- ── Real files ──────────────────────────────────────────────────
local dir = vim.fn.tempname()
vim.fn.mkdir(dir, "p")

local function write(name, lines)
    local path = dir .. "/" .. name
    vim.fn.writefile(lines, path)
    return path
end

local with_ec = write(
    ".editorconfig",
    { "root = true", "", "[*]", "indent_style = space", "indent_size = 3", "", "[*.html]", "indent_size = 2" }
)
local css_project = write("a.css", { "a {", "   color: red;", "}" })
local html_project = write("b.html", { "<div>", "  <p>x</p>", "</div>" })
-- A second folder outside the first one, so no .editorconfig covers it: the
-- built-in defaults must come back there.
local plain = vim.fn.tempname()
vim.fn.mkdir(plain, "p")
local css_plain = plain .. "/a.css"
local html_plain = plain .. "/b.html"
vim.fn.writefile({ "a {}", "" }, css_plain)
vim.fn.writefile({ "<div></div>", "" }, html_plain)

H.check("the fixture .editorconfig exists", vim.fn.filereadable(with_ec) == 1)

vim.cmd("edit " .. vim.fn.fnameescape(css_project))
H.check("the CSS buffer gets the project width", vim.bo.shiftwidth == 3, tostring(vim.bo.shiftwidth))
H.check("the CSS buffer gets the project tabstop", vim.bo.tabstop == 3, tostring(vim.bo.tabstop))
H.check("the properties are stored on the buffer", ec.buffer_declares_indent(0) == true)

vim.cmd("edit " .. vim.fn.fnameescape(css_plain))
H.check("a CSS file without .editorconfig keeps two spaces", vim.bo.shiftwidth == 2, tostring(vim.bo.shiftwidth))
H.check("a CSS file without .editorconfig declares nothing", ec.buffer_declares_indent(0) == false)

vim.cmd("edit " .. vim.fn.fnameescape(html_project))
H.check("the HTML buffer gets the project width", vim.bo.shiftwidth == 2, tostring(vim.bo.shiftwidth))

vim.cmd("edit " .. vim.fn.fnameescape(html_plain))
H.check("an HTML file without .editorconfig keeps four spaces", vim.bo.shiftwidth == 4, tostring(vim.bo.shiftwidth))

-- The smart Enter mapping is independent of the width and must still be there.
local has_enter = false
for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(0, "i")) do
    if mapping.lhs == "<CR>" then
        has_enter = true
    end
end
H.check("HTML keeps its smart Enter", has_enter)

vim.fn.delete(dir, "rf")
vim.fn.delete(plain, "rf")
H.finish()
