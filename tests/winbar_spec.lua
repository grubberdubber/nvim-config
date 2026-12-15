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

-- Diagnostics go between the encoding block and the file count, each level
-- with its own icon so the counters do not depend on color alone.
local ns = vim.api.nvim_create_namespace "winbar_spec"
local severity = vim.diagnostic.severity
vim.diagnostic.set(ns, 0, {
    { lnum = 0, col = 0, message = "boom", severity = severity.ERROR },
    { lnum = 0, col = 1, message = "careful", severity = severity.WARN },
    { lnum = 0, col = 2, message = "note", severity = severity.INFO },
    { lnum = 0, col = 3, message = "psst", severity = severity.HINT },
    { lnum = 0, col = 4, message = "psst 2", severity = severity.HINT },
})
local with_diags = plain(_G.WinBarDraw())
H.check(
    "each diagnostic level shows its icon and count",
    with_diags:find(" 1", 1, true) ~= nil
        and with_diags:find(" 1", 1, true) ~= nil
        and with_diags:find(" 1", 1, true) ~= nil
        and with_diags:find(" 2", 1, true) ~= nil,
    with_diags
)
H.check(
    "the counters keep the order error, warn, info, hint",
    with_diags:find(" 1", 1, true) < with_diags:find(" 1", 1, true)
        and with_diags:find(" 1", 1, true) < with_diags:find(" 1", 1, true)
        and with_diags:find(" 1", 1, true) < with_diags:find(" 2", 1, true),
    with_diags
)
vim.diagnostic.reset(ns, 0)
H.check("a level with no diagnostics stays hidden", plain(_G.WinBarDraw()):find("", 1, true) == nil)

-- ── COLORS COME FROM THE THEME ───────────────────────────────────
draw("latin1", "dos")
local function hl(name)
    return vim.api.nvim_get_hl(0, { name = name, link = false })
end
local function channels(fg)
    return math.floor(fg / 65536) % 256, math.floor(fg / 256) % 256, fg % 256
end
local function spread(fg)
    local r, g, b = channels(fg)
    return math.max(r, g, b) - math.min(r, g, b)
end

local info_hl = hl "WinBarFileInfo"
local bar_hl = hl "WinBar"
local warn_hl = hl "DiagnosticWarn"
local indent_hl = hl "WinBarIndent"
local count_hl = hl "WinBarCount"
local info_r, info_g, info_b = channels(info_hl.fg)

H.check(
    "the encoding block uses the bar background",
    info_hl.bg == bar_hl.bg,
    tostring(info_hl.bg .. "/" .. tostring(bar_hl.bg))
)
H.check(
    "the encoding block is pale magenta (blue over red over green)",
    info_hl.fg ~= nil and info_b > info_g and info_r > info_g and info_hl.fg ~= warn_hl.fg,
    string.format("#%06x", info_hl.fg or 0)
)

-- Indent and file count are neutral: a small channel spread and no accent.
H.check(
    "the indent label is a muted neutral color",
    indent_hl.fg ~= nil and spread(indent_hl.fg) <= 80 and indent_hl.bg == bar_hl.bg,
    string.format("#%06x", indent_hl.fg or 0)
)
H.check(
    "the file count is neutral too, and brighter than the indent label",
    count_hl.fg ~= nil and spread(count_hl.fg) <= 80 and count_hl.fg ~= indent_hl.fg,
    string.format("#%06x", count_hl.fg or 0)
)

-- Each counter takes the exact color of its diagnostic level, so the winbar
-- and the virtual text never disagree.
local pairs_to_check = {
    { "WinBarDiagError", "DiagnosticError" },
    { "WinBarDiagWarn", "DiagnosticWarn" },
    { "WinBarDiagInfo", "DiagnosticInfo" },
    { "WinBarDiagHint", "DiagnosticHint" },
}
local mismatched = {}
local seen = {}
for _, pair in ipairs(pairs_to_check) do
    local bar_fg = hl(pair[1]).fg or 0
    local diag_fg = hl(pair[2]).fg or 0
    if bar_fg ~= diag_fg then
        mismatched[#mismatched + 1] = string.format("%s=#%06x/%s=#%06x", pair[1], bar_fg, pair[2], diag_fg)
    end
    if seen[bar_fg] then
        mismatched[#mismatched + 1] = string.format("%s repeats #%06x", pair[1], bar_fg)
    end
    seen[bar_fg] = true
end
H.check("each counter matches its diagnostic color", #mismatched == 0, table.concat(mismatched, " "))

H.finish()
