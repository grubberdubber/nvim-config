-- Headless tests for the terminal window manager.
-- Only the pure decisions and the state table are checked here: opening a
-- window and running a shell need a real UI session.
local H = dofile "tests/helpers.lua"
local term = require "utils.terminal"

-- ── Direction selection ─────────────────────────────────────────
H.check("valid_dir accepts the four directions", term.valid_dir "left" and term.valid_dir "right")
H.check("valid_dir accepts top and bottom", term.valid_dir "top" and term.valid_dir "bottom")
H.check("valid_dir rejects an unknown direction", term.valid_dir "float" == false)
H.check("valid_dir rejects nil", term.valid_dir(nil) == false)

H.check("no last and no explicit falls back to bottom", term.pick_dir(nil, nil) == "bottom")
H.check("the last direction is reused", term.pick_dir("left", nil) == "left")
H.check("an explicit direction wins over the last one", term.pick_dir("left", "top") == "top")
H.check("an invalid explicit falls back to the last one", term.pick_dir("right", "float") == "right")
H.check("an invalid last falls back to bottom", term.pick_dir("float", nil) == "bottom")
H.check("both invalid fall back to bottom", term.pick_dir("float", "nope") == "bottom")

-- ── Slots ───────────────────────────────────────────────────────
H.check("count 1 is slot 1", term.slot_from(1) == 1)
H.check("count 2 is slot 2", term.slot_from(2) == 2)
H.check("count 12 is slot 12", term.slot_from(12) == 12)
H.check("count 0 is slot 1", term.slot_from(0) == 1)
H.check("a negative count is slot 1", term.slot_from(-3) == 1)
H.check("nil count is slot 1", term.slot_from(nil) == 1)
H.check("a float count is rounded down", term.slot_from(2.9) == 2)
H.check("a string count is accepted", term.slot_from "3" == 3)

-- ── Axis and sizes ──────────────────────────────────────────────
H.check("top and bottom split the height", term.is_horizontal "top" and term.is_horizontal "bottom")
H.check("left and right split the width", not term.is_horizontal "left" and not term.is_horizontal "right")
H.check("horizontal default is 18", term.default_size "bottom" == 18)
H.check("vertical default is 100", term.default_size "left" == 100)

H.check("a normal size is kept", term.clamp_size(30, 60, "bottom") == 30)
H.check("a tiny size is raised to the horizontal minimum", term.clamp_size(1, 60, "bottom") == 5)
H.check("a tiny size is raised to the vertical minimum", term.clamp_size(1, 200, "left") == 40)
H.check("a huge size keeps room for the file", term.clamp_size(500, 60, "bottom") == 50)
H.check("a huge width keeps room for the file", term.clamp_size(500, 200, "right") == 190)
H.check("size 0 becomes the minimum", term.clamp_size(0, 60, "top") == 5)
H.check("nil size becomes the minimum", term.clamp_size(nil, 60, "top") == 5)
H.check("a size equal to the room is kept", term.clamp_size(50, 60, "top") == 50)
H.check("a screen smaller than the minimum still gives the minimum", term.clamp_size(10, 8, "top") == 5)
H.check("a float size is rounded down", term.clamp_size(20.9, 60, "bottom") == 20)

-- ── State cleanup ───────────────────────────────────────────────
term.reset()
term.slots[1] = 101
term.slots[2] = 102
H.check("two slots are registered", term.slots[1] == 101 and term.slots[2] == 102)

term.forget_slot(1)
H.check("forget_slot drops only that slot", term.slots[1] == nil and term.slots[2] == 102)
H.check(
    "forget_slot accepts a count-like slot",
    (function()
        term.forget_slot(2.0)
        return term.slots[2] == nil
    end)()
)

term.slots[3] = 103
term.reset()
H.check("reset drops every slot", next(term.slots) == nil)

-- A dead buffer must not be returned as a live slot.
term.slots[4] = 99999
H.check("an invalid buffer is not returned", term.buf_for(4) == nil)
H.check("a hidden slot has no window", term.win_for(4) == -1)

-- ── Lifecycle guards ────────────────────────────────────────────
term.reset()
H.check("forget ignores a nil buffer", pcall(term.forget, nil) == true)
H.check("forget ignores an invalid buffer", pcall(term.forget, 99999) == true)
H.check("forget ignores a non-number", pcall(term.forget, "12") == true)

-- ── Session globals ─────────────────────────────────────────────
term.setup()
vim.g.TermLastDir = "left"
vim.g.TermLastSize = 77
H.check("the session global keeps the direction", vim.g.TermLastDir == "left")
H.check("the session global keeps the size", vim.g.TermLastSize == 77)
H.check("a session restore value is used by pick_dir", term.pick_dir(vim.g.TermLastDir, nil) == "left")
H.check("sessionoptions has globals", vim.o.sessionoptions:find "globals" ~= nil, vim.o.sessionoptions)
H.check("sessionoptions has no terminal", vim.o.sessionoptions:find "terminal" == nil, vim.o.sessionoptions)
vim.g.TermLastDir = nil
vim.g.TermLastSize = nil

H.finish()
