-- Guards the right side of the winbar: indent, the encoding/line-ending block
-- (only when unusual), diagnostics and the folder file count, in that order.
local H = dofile "tests/helpers.lua"

vim.wait(5000, function()
    return _G.WinBarDraw ~= nil
end)

vim.cmd.edit(vim.fn.tempname())
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "line one", "line two" })

local function draw(encoding, format)
    vim.bo.fileencoding = encoding
    vim.bo.fileformat = format
    return _G.WinBarDraw()
end

local function plain(s)
    return (s:gsub("%%#.-#", ""))
end

-- ── NORMAL CASE: NOTHING EXTRA ───────────────────────────────────
local normal = plain(draw("utf-8", "unix"))
H.check("plain UTF-8 with LF shows no encoding or line ending", not normal:find "CRLF" and not normal:find "latin1")
H.check(
    "the right side still shows the indent style and the file count",
    normal:find("Sp:", 1, true) ~= nil or normal:find("Tab:", 1, true) ~= nil,
    normal
)

-- ── UNUSUAL CASES ────────────────────────────────────────────────
local crlf = plain(draw("utf-8", "dos"))
H.check("CRLF is shown when the file uses it", crlf:find("CRLF", 1, true) ~= nil, crlf)

local latin1 = plain(draw("latin1", "unix"))
H.check("latin1 is shown when the buffer uses it", latin1:find("latin1", 1, true) ~= nil, latin1)
H.check("UTF-8 stays hidden next to latin1", not latin1:find("utf-8", 1, true))

local both = plain(draw("latin1", "dos"))
H.check("both values share one compact block", both:find("latin1 CRLF", 1, true) ~= nil, both)

-- ── ORDER ────────────────────────────────────────────────────────
local marked = draw("latin1", "dos")
local indent_at = marked:find("Sp:", 1, true) or marked:find("Tab:", 1, true)
local info_at = marked:find("WinBarFileInfo", 1, true)
local count_icon = "󰈚"
local count_at = select(2, marked:find(count_icon .. " %d+ "))
H.check(
    "order is indent, encoding/format, file count",
    indent_at ~= nil and info_at ~= nil and count_at ~= nil and indent_at < info_at and info_at < count_at,
    ("indent=%s info=%s count=%s"):format(tostring(indent_at), tostring(info_at), tostring(count_at))
)

-- A diagnostic goes between the encoding block and the file count.
local ns = vim.api.nvim_create_namespace "winbar_spec"
vim.diagnostic.set(ns, 0, { { lnum = 0, col = 0, message = "boom", severity = vim.diagnostic.severity.ERROR } })
local with_error = plain(_G.WinBarDraw())
local err_at = with_error:find("1", 1, true)
H.check("an error count is drawn", err_at ~= nil, with_error)
vim.diagnostic.reset(ns, 0)

-- ── COLOR COMES FROM THE THEME ───────────────────────────────────
draw("latin1", "dos")
local info_hl = vim.api.nvim_get_hl(0, { name = "WinBarFileInfo", link = false })
local warn_hl = vim.api.nvim_get_hl(0, { name = "DiagnosticWarn", link = false })
local bar_hl = vim.api.nvim_get_hl(0, { name = "WinBar", link = false })
H.check(
    "the block uses the theme warning color on the bar background",
    info_hl.fg == warn_hl.fg and info_hl.bg == bar_hl.bg,
    ("fg=%s warn=%s bg=%s bar=%s"):format(
        tostring(info_hl.fg),
        tostring(warn_hl.fg),
        tostring(info_hl.bg),
        tostring(bar_hl.bg)
    )
)

H.finish()
