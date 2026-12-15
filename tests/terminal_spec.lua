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

-- ── Per-slot memory ────────────────────────────────────────────
vim.g.TermLastDir = nil
vim.g.TermLastSize = nil
term.reset()
H.check("a fresh slot 2 defaults to bottom", term.remembered_dir(2) == "bottom")
term.remember_values(2, "top", 22)
H.check("slot 2 remembers its direction", term.remembered_dir(2) == "top")
H.check("slot 2 remembers its size", term.remembered_size(2) == 22)
H.check("slot 2 writes no session global", vim.g.TermLastDir == nil)
H.check("slot 1 keeps its own default", term.remembered_dir(1) == "bottom")
term.remember_values(1, "left", 70)
H.check("slot 1 keeps its own direction", term.remembered_dir(1) == "left")
H.check("slot 2 keeps top after slot 1 changed", term.remembered_dir(2) == "top")
H.check("slot 1 mirrors its direction to the global", vim.g.TermLastDir == "left")
H.check("slot 1 mirrors its size to the global", vim.g.TermLastSize == 70)
term.remember_values(2, "float", nil)
H.check("an invalid direction keeps the previous one", term.remembered_dir(2) == "top")
H.check("a nil size keeps the previous one", term.remembered_size(2) == 22)
term.reset()
H.check("reset forgets the slot memory", term.remembered_dir(2) == "bottom")

-- ── Session globals ─────────────────────────────────────────────
vim.g.TermLastDir = "left"
vim.g.TermLastSize = 77
H.check("the session global keeps the direction", vim.g.TermLastDir == "left")
H.check("the session global keeps the size", vim.g.TermLastSize == 77)
H.check("a session restore value is used by pick_dir", term.pick_dir(vim.g.TermLastDir, nil) == "left")
H.check("sessionoptions has globals", vim.o.sessionoptions:find "globals" ~= nil, vim.o.sessionoptions)
H.check("sessionoptions has no terminal", vim.o.sessionoptions:find "terminal" == nil, vim.o.sessionoptions)
vim.g.TermLastDir = nil
vim.g.TermLastSize = nil

-- ── Two independent shells (real windows) ───────────────────────
-- Needs windows and a shell, but headless Neovim has both; only the visuals
-- and the key presses need a real UI.
term.setup()
term.reset()

local dir_left, shown_left = term.toggle("left", 1)
local dir_top, shown_top = term.toggle("top", 2)
H.check("each slot opens in its own direction", dir_left == "left" and dir_top == "top")
H.check("both slots are visible at once", shown_left and shown_top)

local left_buf, top_buf = term.buf_for(1), term.buf_for(2)
H.check("slots do not share a buffer", left_buf ~= nil and top_buf ~= nil and left_buf ~= top_buf)
H.check(
    "each slot has its own window",
    term.win_for(1) ~= -1 and term.win_for(2) ~= -1 and term.win_for(1) ~= term.win_for(2)
)
H.check(
    "both slots hold a terminal buffer",
    left_buf ~= nil
        and top_buf ~= nil
        and vim.bo[left_buf].buftype == "terminal"
        and vim.bo[top_buf].buftype == "terminal"
)

term.toggle("left", 1)
H.check("hiding slot 1 closes only its window", term.win_for(1) == -1 and term.win_for(2) ~= -1)
H.check("hiding slot 1 keeps its shell alive", term.buf_for(1) == left_buf and vim.api.nvim_buf_is_valid(left_buf))

-- The shell exits: only that slot and that buffer go away.
if left_buf then
    pcall(vim.fn.jobstop, vim.b[left_buf].terminal_job_id)
end
vim.wait(1000, function()
    return term.buf_for(1) == nil
end)
H.check("a closed shell drops its slot handle", term.buf_for(1) == nil)
H.check("a closed shell deletes its buffer", left_buf ~= nil and not vim.api.nvim_buf_is_valid(left_buf))
H.check("slot 2 survives slot 1 closing", term.buf_for(2) == top_buf and vim.api.nvim_buf_is_valid(top_buf))
H.check("slot 2 stays visible", term.win_for(2) ~= -1)

if top_buf and vim.api.nvim_buf_is_valid(top_buf) then
    pcall(vim.fn.jobstop, vim.b[top_buf].terminal_job_id)
    vim.wait(1000, function()
        return term.buf_for(2) == nil
    end)
end
H.check("closing slot 2 leaves no handle behind", term.buf_for(2) == nil)

-- ── Commands in a slot (serial monitor, log follower) ───────────
term.reset()

H.check("a string command is kept as is", term.command_text "echo hi" == "echo hi")
H.check("a list command joins its parts", term.command_text { "sh", "-c", "echo hi" } == "sh -c echo hi")

local plain = vim.api.nvim_create_buf(false, true)
H.check("a buffer without a command runs nothing", term.buffer_runs(plain, "echo hi") == false)
vim.b[plain].term_cmd = "echo hi"
H.check("buffer_runs matches the stored command", term.buffer_runs(plain, { "echo", "hi" }))
H.check("buffer_runs rejects another command", term.buffer_runs(plain, "echo bye") == false)
vim.api.nvim_buf_delete(plain, { force = true })

local win = term.run(5, { "sleep", "5" })
local cmd_buf = term.buf_for(5)
H.check("a command opens a window", win ~= nil and vim.api.nvim_win_is_valid(win))
H.check("the slot holds a terminal", cmd_buf ~= nil and vim.bo[cmd_buf].buftype == "terminal")
H.check("the slot remembers its command", cmd_buf ~= nil and term.buffer_runs(cmd_buf, { "sleep", "5" }))
H.check("toggle hides a running command", term.toggle_command(5, { "sleep", "5" }) == false)
H.check("the command keeps running while hidden", term.buf_for(5) == cmd_buf)
H.check("toggle shows the same command again", term.toggle_command(5, { "sleep", "5" }) == true)

local replaced = term.run(5, { "sleep", "6" })
H.check("a different command replaces the slot", term.buf_for(5) ~= cmd_buf and replaced ~= nil)

H.check("stop drops the handle", term.stop(5) == true)
vim.wait(1000, function()
    return term.buf_for(5) == nil
end)
H.check("stop deletes the buffer", term.buf_for(5) == nil)
H.check("stopping an empty slot is harmless", term.stop(9) == false)

H.finish()
