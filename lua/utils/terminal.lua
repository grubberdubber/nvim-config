-- ── TERMINAL SLOTS ───────────────────────────────────────────────
-- A small window manager for the shell terminals. One buffer per slot, kept
-- alive while its window is hidden, so the same shell (history, running job)
-- comes back when the window is toggled in again. Slots are independent: the
-- left terminal and the top terminal are two different shells.
--
-- The state lives in the module tables (slot -> buffer, slot -> direction and
-- size). Only the main slot is written to the two uppercase globals that a
-- session keeps: vim.g.TermLastDir and vim.g.TermLastSize.
local M = {}

-- "sp" is a horizontal split (height), "vsp" a vertical one (width).
local SPLIT = {
    bottom = "sp",
    top = "sp",
    left = "vsp",
    right = "vsp",
}

local HORIZONTAL = { top = true, bottom = true }
local MIN_SIZE = { horizontal = 5, vertical = 40 }
local DEFAULT_SIZE = { horizontal = 18, vertical = 100 }
local ROOM_MARGIN = 10

local DEFAULT_DIR = "bottom"
-- The slot that <C-/> toggles, and the only one a session remembers.
local MAIN_SLOT = 1

M.slots = {}
M.memory = {}

-- ── PURE HELPERS ─────────────────────────────────────────────────
-- Everything below is a plain function: no window, no buffer, no option. The
-- keymaps and the tests both rely on these decisions.

---Is this a direction this module understands?
---@param dir any
---@return boolean
function M.valid_dir(dir)
    return SPLIT[dir] ~= nil
end

---The direction to use: an explicit one wins, then the last one, then bottom.
---@param last string|nil
---@param explicit string|nil direction asked by the keymap
---@return string
function M.pick_dir(last, explicit)
    if M.valid_dir(explicit) then
        return explicit
    end
    if M.valid_dir(last) then
        return last
    end
    return DEFAULT_DIR
end

---Normalize a slot number. `2<C-/>` passes 2; anything odd becomes 1.
---@param count any vim.v.count1
---@return integer
function M.slot_from(count)
    local slot = math.floor(tonumber(count) or 1)
    if slot < 1 then
        slot = 1
    end
    return slot
end

---Does this direction split the height (true) or the width (false)?
---@param dir string
---@return boolean
function M.is_horizontal(dir)
    return HORIZONTAL[dir] == true
end

---Size used when nothing was remembered yet.
---@param dir string
---@return integer
function M.default_size(dir)
    return M.is_horizontal(dir) and DEFAULT_SIZE.horizontal or DEFAULT_SIZE.vertical
end

---Fit a size into the screen. Never below the minimum for its axis, never so
---large that the edited window loses all its room.
---@param size any remembered size
---@param total integer screen height or width
---@param dir string
---@return integer
function M.clamp_size(size, total, dir)
    local min = M.is_horizontal(dir) and MIN_SIZE.horizontal or MIN_SIZE.vertical
    local room = (tonumber(total) or 0) - ROOM_MARGIN
    if room < min then
        room = min
    end

    local wanted = math.floor(tonumber(size) or 0)
    if wanted < min then
        wanted = min
    end
    if wanted > room then
        wanted = room
    end
    return wanted
end

-- ── PER-SLOT MEMORY ──────────────────────────────────────────────
-- Each slot remembers its own direction and size. A global "last direction"
-- would make <C-/> move the main shell to wherever the top shell sat, so the
-- memory is per slot and only the main one is persisted.

---Direction remembered for a slot.
---@param slot integer
---@return string
function M.remembered_dir(slot)
    slot = M.slot_from(slot)
    local mem = M.memory[slot]
    if mem and M.valid_dir(mem.dir) then
        return mem.dir
    end
    if slot == MAIN_SLOT then
        return M.pick_dir(vim.g.TermLastDir, nil)
    end
    return DEFAULT_DIR
end

---Size remembered for a slot, or nil when the default must be used.
---@param slot integer
---@return integer|nil
function M.remembered_size(slot)
    slot = M.slot_from(slot)
    local mem = M.memory[slot]
    if mem and mem.size then
        return mem.size
    end
    if slot == MAIN_SLOT then
        return vim.g.TermLastSize
    end
    return nil
end

---Store a direction and a size for one slot, without touching any window.
---Only the main slot is mirrored to the session globals.
---@param slot integer
---@param dir string|nil
---@param size integer|nil
---@return table memory entry
function M.remember_values(slot, dir, size)
    slot = M.slot_from(slot)
    local current = M.memory[slot] or {}

    local chosen = M.valid_dir(dir) and dir or (current.dir or M.remembered_dir(slot))
    local kept = tonumber(size) or current.size

    M.memory[slot] = { dir = chosen, size = kept }
    if slot == MAIN_SLOT then
        vim.g.TermLastDir = chosen
        if kept then
            vim.g.TermLastSize = kept
        end
    end
    return M.memory[slot]
end

-- ── STATE ────────────────────────────────────────────────────────

---Clear one slot handle. The buffer may still be alive; this only drops it.
---@param slot integer
function M.forget_slot(slot)
    M.slots[M.slot_from(slot)] = nil
end

---Drop every slot handle and every memory entry. Used by the tests.
function M.reset()
    M.slots = {}
    M.memory = {}
end

---Buffer registered for a slot, or nil when the shell is gone.
---@param slot integer
---@return integer|nil
function M.buf_for(slot)
    local buf = M.slots[M.slot_from(slot)]
    if buf and vim.api.nvim_buf_is_valid(buf) then
        return buf
    end
    return nil
end

---Window that shows the slot, or -1 when it is hidden.
---@param slot integer
---@return integer
function M.win_for(slot)
    local buf = M.buf_for(slot)
    return buf and vim.fn.bufwinid(buf) or -1
end

-- ── WINDOW HELPERS ───────────────────────────────────────────────

---Repository root of the current buffer, else the working directory.
---@return string
function M.cwd()
    return vim.fs.root(vim.fn.expand "%:p:h", { ".git" }) or vim.fn.getcwd()
end

---The shell to run, always an interactive login shell.
---@return string
function M.shell()
    return vim.o.shell ~= "" and vim.o.shell or "sh"
end

---No numbers, no signs: a terminal is not a source file. `number` stays off on
---purpose: the HybridNumbering autocmd re-enables `relativenumber` on BufEnter
---only when `number` is on, so this keeps both off.
---@param win integer
function M.apply_window_options(win)
    if not vim.api.nvim_win_is_valid(win) then
        return
    end
    local function set(name, value)
        vim.api.nvim_set_option_value(name, value, { win = win })
    end
    set("number", false)
    set("relativenumber", false)
    set("signcolumn", "no")
    set("foldcolumn", "0")
end

---Resize the window to the remembered size for its axis.
---@param win integer
---@param dir string
---@param size integer|nil
---@return integer applied size
function M.resize(win, dir, size)
    local total = M.is_horizontal(dir) and vim.o.lines or vim.o.columns
    local applied = M.clamp_size(size or M.default_size(dir), total, dir)
    if M.is_horizontal(dir) then
        vim.api.nvim_win_set_height(win, applied)
    else
        vim.api.nvim_win_set_width(win, applied)
    end
    return applied
end

---Read the direction and the size of a visible terminal and store them for its
---slot. The direction always comes from the buffer, never from the keymap, so
---hiding a window cannot rewrite where it was.
---@param slot integer
---@param win integer
function M.remember(slot, win)
    if not (win and vim.api.nvim_win_is_valid(win)) then
        return
    end

    local buf = vim.api.nvim_win_get_buf(win)
    local dir = vim.b[buf].term_dir
    if not M.valid_dir(dir) then
        return
    end

    local size = M.is_horizontal(dir) and vim.api.nvim_win_get_height(win) or vim.api.nvim_win_get_width(win)
    M.remember_values(slot, dir, size)
end

-- ── OPEN / HIDE ──────────────────────────────────────────────────

---Command stored for a slot, in the form used to compare it. A slot without
---one runs a shell.
---@param cmd string|string[] a command line or an argument list
---@return string
function M.command_text(cmd)
    if type(cmd) == "table" then
        return table.concat(cmd, " ")
    end
    return tostring(cmd)
end

---Does this buffer already run that command?
---@param buf integer
---@param cmd string|string[]
---@return boolean
function M.buffer_runs(buf, cmd)
    local stored = vim.b[buf].term_cmd
    return stored ~= nil and stored == M.command_text(cmd)
end

---Start the slot program: the stored command, else the shell.
---@param buf integer
local function start_program(buf)
    if vim.bo[buf].buftype == "terminal" then
        return
    end
    local cmd = vim.b[buf].term_cmd or M.shell()
    vim.api.nvim_buf_call(buf, function()
        vim.fn.termopen(cmd, { cwd = M.cwd() })
    end)
end

---Show the slot in a new window at `dir`.
---@param slot integer
---@param dir string
---@return integer win
local function show(slot, dir)
    local buf = M.buf_for(slot)
    if not buf then
        buf = vim.api.nvim_create_buf(false, true)
        vim.bo[buf].bufhidden = "hide"
        vim.bo[buf].swapfile = false
        vim.b[buf].term_slot = slot
        M.slots[slot] = buf
    end
    vim.b[buf].term_dir = dir

    -- top/left are placed above-left of the current window, bottom/right
    -- below-right, so the edited file keeps its position.
    local where = (dir == "top" or dir == "left") and "topleft" or "botright"
    vim.cmd(where .. " " .. SPLIT[dir])

    local win = vim.api.nvim_get_current_win()
    vim.api.nvim_win_set_buf(win, buf)
    start_program(buf)

    M.apply_window_options(win)
    M.resize(win, dir, M.remembered_size(slot))
    return win
end

---Close the window and keep the shell running in its hidden buffer.
---@param win integer
---@return boolean hidden
local function hide(win)
    if not vim.api.nvim_win_is_valid(win) then
        return false
    end
    -- Closing the last window would quit the tab; keep it visible instead.
    if #vim.api.nvim_tabpage_list_wins(0) <= 1 then
        return false
    end
    pcall(vim.api.nvim_win_close, win, false)
    return true
end

-- ── PROGRAMS IN A SLOT ─────────────────────────────────────────
-- A slot normally runs a shell. A serial monitor or a log follower is also a
-- long-running program that wants a window, so `run` starts it in the slot and
-- keeps one buffer per command: the same command reopens the same output, and
-- a different one replaces it.

---Stop a slot for real: close its window and delete its buffer, killing the
---program. Used before another one needs the same device or port.
---@param slot integer
---@return boolean stopped
function M.stop(slot)
    slot = M.slot_from(slot)
    local buf = M.buf_for(slot)
    if not buf then
        return false
    end

    local win = vim.fn.bufwinid(buf)
    if win ~= -1 and #vim.api.nvim_tabpage_list_wins(0) > 1 then
        pcall(vim.api.nvim_win_close, win, true)
    end
    M.forget_slot(slot)

    -- A job cannot be killed from its own callback; delete on the next tick.
    vim.schedule(function()
        if vim.api.nvim_buf_is_valid(buf) then
            pcall(vim.api.nvim_buf_delete, buf, { force = true })
        end
    end)
    return true
end

---Run a command in a slot and show it.
---@param slot integer
---@param cmd string|string[]
---@param dir string|nil direction for a new window
---@return integer win
function M.run(slot, cmd, dir)
    slot = M.slot_from(slot)
    local text = M.command_text(cmd)

    local buf = M.buf_for(slot)
    if buf and vim.b[buf].term_cmd ~= text then
        -- The slot holds another program: it is not wanted any more.
        M.stop(slot)
        buf = nil
    end

    if not buf then
        buf = vim.api.nvim_create_buf(false, true)
        vim.bo[buf].bufhidden = "hide"
        vim.bo[buf].swapfile = false
        vim.b[buf].term_slot = slot
        vim.b[buf].term_cmd = text
        M.slots[slot] = buf
    end

    local win = vim.fn.bufwinid(buf)
    if win ~= -1 then
        vim.api.nvim_set_current_win(win)
        return win
    end

    local chosen = M.valid_dir(dir) and dir or M.remembered_dir(slot)
    local shown = show(slot, chosen)
    M.remember(slot, shown)
    return shown
end

---Open, hide or restart a command in a slot with the same key.
---@param slot integer
---@param cmd string|string[]
---@param dir string|nil
---@return boolean visible
function M.toggle_command(slot, cmd, dir)
    slot = M.slot_from(slot)

    local buf = M.buf_for(slot)
    if buf and M.buffer_runs(buf, cmd) then
        local win = vim.fn.bufwinid(buf)
        if win ~= -1 then
            M.remember(slot, win)
            return not hide(win)
        end
        M.run(slot, cmd, dir)
        return true
    end

    M.run(slot, cmd, dir)
    return true
end

---Toggle one terminal. Same key opens and closes it, and its shell survives.
---Only the window of this slot is touched.
---@param dir string|nil explicit direction; nil reuses the slot's own memory
---@param slot integer|nil slot number, 1 by default
---@return string direction, boolean visible
function M.toggle(dir, slot)
    slot = M.slot_from(slot)

    local win = M.win_for(slot)
    if win ~= -1 then
        M.remember(slot, win)
        local visible = not hide(win)
        return M.remembered_dir(slot), visible
    end

    local chosen = M.valid_dir(dir) and dir or M.remembered_dir(slot)
    local shown = show(slot, chosen)
    M.remember(slot, shown)
    return chosen, true
end

-- ── LIFECYCLE ────────────────────────────────────────────────────

---The shell exited: drop the slot handle and delete the dead buffer. The other
---slots and their memory are left untouched.
---@param buf integer
function M.forget(buf)
    if type(buf) ~= "number" or not vim.api.nvim_buf_is_valid(buf) then
        return
    end

    local slot = vim.b[buf].term_slot
    if slot and M.slots[M.slot_from(slot)] == buf then
        M.forget_slot(slot)
    end

    -- Deleting inside TermClose is not allowed; do it on the next tick.
    vim.schedule(function()
        if vim.api.nvim_buf_is_valid(buf) then
            pcall(vim.api.nvim_buf_delete, buf, { force = true })
        end
    end)
end

---Install the autocmds. Safe to call more than once.
function M.setup()
    local group = vim.api.nvim_create_augroup("TerminalSlots", { clear = true })

    vim.api.nvim_create_autocmd("TermClose", {
        group = group,
        desc = "Terminal: drop the dead slot and its buffer",
        callback = function(args)
            M.forget(args.buf)
        end,
    })

    vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = "terminal",
        desc = "Terminal: no numbers or signs in a managed terminal",
        callback = function(args)
            if not vim.b[args.buf].term_slot then
                return
            end
            local win = vim.fn.bufwinid(args.buf)
            if win ~= -1 then
                M.apply_window_options(win)
            end
        end,
    })
end

return M
