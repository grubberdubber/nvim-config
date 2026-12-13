-- Headless tests for the shared tabout module.
local H = dofile "tests/helpers.lua"
local tabout = require "utils.tabout"

local function setup(line, col, filetype)
    vim.api.nvim_buf_set_lines(0, 0, -1, false, { line })
    vim.bo.filetype = filetype or "lua"
    vim.api.nvim_win_set_cursor(0, { 1, col })
end

local function cursor()
    return vim.api.nvim_win_get_cursor(0)[2]
end

-- Nested delimiters: forward moves one closer per call.
setup('foo(bar("x"))', 11)
H.check("forward jumps the inner close", tabout.forward() == true)
H.check("forward lands after the inner close", cursor() == 12)
H.check("forward stops on the final outer close", tabout.forward() == false)
H.check("forward lands on the last character", cursor() == 12)
H.check("forward stays at end of line", tabout.forward() == false)

-- Back is the symmetric one-character jump.
setup('foo(bar("x"))', 8)
H.check("back jumps the opening delimiter", tabout.back() == true)
H.check("back lands before the delimiter", cursor() == 7)

-- Markup: a complete closing tag is one semantic step.
setup("<div><p>x</p></div>", 9, "html")
H.check("forward jumps a complete closing tag", tabout.forward() == true)
H.check("forward lands after </p>", cursor() == 13)
H.check("forward jumps the outer closing tag", tabout.forward() == true)
H.check("forward lands on the final >", cursor() == 18)

-- Markup: a complete opening tag is skipped backwards.
setup("<div><p>x</p></div>", 8, "html")
H.check("back jumps a complete opening tag", tabout.back() == true)
H.check("back lands before <p>", cursor() == 5)
H.check("back jumps the outer opening tag", tabout.back() == true)
H.check("back lands at line start", cursor() == 0)

-- Cursor edges never move.
setup("x", 0, "lua")
H.check("back at start is a no-op", tabout.back() == false)
setup("x", 1, "lua")
H.check("forward at end is a no-op", tabout.forward() == false)

-- `>` is only a pair in markup. It must not move in Lua.
setup("a > b", 2, "lua")
H.check("forward does not skip > outside markup", tabout.forward() == false)
setup("a > b", 3, "lua")
H.check("back does not skip > outside markup", tabout.back() == false)

-- `>` is a valid closer inside markup.
setup("<div>x", 4, "html")
H.check("forward skips > in markup", tabout.forward() == true)
H.check("forward lands after >", cursor() == 5)

H.finish()
