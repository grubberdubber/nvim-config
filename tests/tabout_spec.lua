-- Headless tests for the shared tabout module.
-- They only exercise the pure `plan` decision plus the mode guard; the actual
-- cursor jump uses feedkeys and needs a real insert session.
local H = dofile "tests/helpers.lua"
local tabout = require "utils.tabout"

local function plan(...)
    return tabout.plan(...)
end

-- ── Required cases ───────────────────────────────────────────────
H.check("forward jumps the closer", plan("foo(bar)", 8, "lua", "forward") == 1)
H.check("forward jumps the closing quote", plan('x = "hi"', 8, "lua", "forward") == 1)

-- ── Quote parity ────────────────────────────────────────────────
-- Only a quote that closes a string is jumped, so an opening quote stays put.
H.check("forward leaves the opening quote", plan('x = "hi"', 5, "lua", "forward") == nil)
H.check("back steps over the closing quote", plan('x = "hi"', 9, "lua", "back") == 1)
H.check("back leaves the opening quote", plan('x = "hi"', 7, "lua", "back") == nil)
H.check("backtick pairs count too", plan("x = `a`", 7, "lua", "forward") == 1)
H.check("single quotes pair in code", plan("f('a')", 5, "lua", "forward") == 1)

-- An apostrophe in prose is not a pair: never jumped there.
H.check("apostrophe is skipped in markdown", plan("the 'quote' here", 11, "markdown", "forward") == nil)
H.check("the same quote jumps in code", plan("the 'quote' here", 11, "lua", "forward") == 1)
H.check("apostrophe is skipped backwards in markdown", plan("the 'quote' here", 12, "markdown", "back") == nil)
H.check("the same quote goes back in code", plan("the 'quote' here", 12, "lua", "back") == 1)
H.check("gitcommit is prose too", plan("it's 'x'", 7, "gitcommit", "forward") == nil)
H.check("forward jumps a whole closing tag", plan("<div>x</div>", 7, "html", "forward") == 6)
H.check("back jumps a whole opening tag", plan("<div>x", 6, "html", "back") == 5)
H.check("back jumps an opening bracket", plan("foo(", 5, "lua", "back") == 1)
H.check("indentation is not a jump", plan("}", 1, "lua", "forward") == nil)
H.check("> is not a closer outside markup", plan("a > b", 3, "lua", "forward") == nil)

-- Multibyte attributes: the count is characters, never bytes.
local wide = '<p class="ñandú">x'
H.check("multibyte fixture has more bytes than chars", #wide > vim.fn.strchars(wide), #wide .. " bytes")
H.check("back counts characters, not bytes", plan(wide, 18, "html", "back") == 17)
H.check("forward counts tag characters", plan('<p class="ñ">x</p>', 15, "html", "forward") == 4)

-- ── Acceptance walk: foo(bar("x")) ───────────────────────────────
-- Typing leaves the cursor on the inner quote; each Tab steps one closer.
local nested = 'foo(bar("x"))'
H.check("acceptance: first jump leaves the quoted string", plan(nested, 11, "lua", "forward") == 1)
H.check("acceptance: second jump leaves the call", plan(nested, 12, "lua", "forward") == 1)
H.check("acceptance: third jump leaves the outer call", plan(nested, 13, "lua", "forward") == 1)
H.check("acceptance: nothing left to jump", plan(nested, 14, "lua", "forward") == nil)
H.check("acceptance: S-Tab reverses one step", plan(nested, 12, "lua", "back") == 1)
H.check("acceptance: S-Tab reaches the opening bracket", plan(nested, 9, "lua", "back") == 1)

-- ── Markup details ───────────────────────────────────────────────
H.check("forward steps over a lone >", plan("<div>x", 5, "html", "forward") == 1)
H.check("forward nests: inner tag first", plan("<div><p>hi</p></div>", 11, "html", "forward") == 4)
H.check("forward nests: outer tag next", plan("<div><p>hi</p></div>", 15, "html", "forward") == 6)
H.check("back skips a self-closing tag", plan("<br>x", 5, "html", "back") == 4)
H.check("back never treats </x> as an opening tag", plan("</div>", 7, "html", "back") == nil)
H.check("markup names accept dots and colons", plan("<xsl:template>", 15, "xml", "back") == 14)
H.check("javascriptreact is markup", plan("<div>x</div>", 7, "javascriptreact", "forward") == 6)

-- ── Guards ───────────────────────────────────────────────────────
H.check("lua never treats > as a pair", plan("Foo<Bar> = 1", 8, "lua", "forward") == nil)
H.check("top-level } does not jump after indent", plan("    }", 5, "lua", "forward") == nil)
H.check("a lone } after code still jumps", plan("if x then end}", 14, "lua", "forward") == 1)

-- ── Never jumped ────────────────────────────────────────────────
-- Punctuation is what the user types; Tab must keep its normal meaning.
H.check("comma is not a pair", plan("a, b", 2, "lua", "forward") == nil)
H.check("semicolon is not a pair", plan("a; b", 2, "lua", "forward") == nil)
H.check("colon is not a pair", plan("a: b", 2, "lua", "forward") == nil)
H.check("dot is not a pair", plan("a.b", 2, "lua", "forward") == nil)
H.check("equals is not a pair", plan("a = b", 2, "lua", "forward") == nil)
H.check("arrow is not a pair", plan("x -> y", 4, "lua", "forward") == nil)
H.check("tex $ is not implemented", plan("$x$", 3, "tex", "forward") == nil)
H.check("empty line is not a jump", plan("", 1, "lua", "forward") == nil)
H.check("col 0 is rejected", plan("foo)", 0, "lua", "forward") == nil)
H.check("unknown direction is rejected", plan("foo)", 4, "lua", "sideways") == nil)
H.check("nil filetype is not markup", plan("<div>x</div>", 7, nil, "forward") == nil)
H.check("filetype comparison ignores case", plan("<div>x</div>", 7, "HTML", "forward") == 6)

-- ── Purity ───────────────────────────────────────────────────────
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "keep me", "and me" })
plan("foo(bar)", 8, "lua", "forward")
plan("<div>x</div>", 7, "html", "forward")
H.check(
    "plan never edits the buffer",
    vim.deep_equal(vim.api.nvim_buf_get_lines(0, 0, -1, false), { "keep me", "and me" })
)
H.check("plan never moves the cursor", vim.api.nvim_win_get_cursor(0)[2] == 0)

-- ── Mode guard ───────────────────────────────────────────────────
vim.bo.filetype = "lua"
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "foo(bar)" })
vim.api.nvim_win_set_cursor(0, { 1, 7 })
H.check("forward is inert outside insert mode", tabout.forward() == false)
H.check("back is inert outside insert mode", tabout.back() == false)
H.check("the cursor kept its place", vim.api.nvim_win_get_cursor(0)[2] == 7)

-- ── Undo-safe jump keys ─────────────────────────────────────────
-- <C-g>U must come before every motion, otherwise the jump splits the undo
-- block and `u` loses part of what was typed.
local right = "\7U" .. vim.keycode "<Right>"
local left = "\7U" .. vim.keycode "<Left>"
H.check("forward key is <C-g>U + <Right>", vim.keycode "<C-g>U<Right>" == right)
H.check("back key is <C-g>U + <Left>", vim.keycode "<C-g>U<Left>" == left)
H.check(
    "a two-character jump repeats the prefix",
    right:rep(2) == "\7U" .. vim.keycode "<Right>" .. "\7U" .. vim.keycode "<Right>"
)

H.finish()
