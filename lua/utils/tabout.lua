-- ── TABOUT ───────────────────────────────────────────────────────
-- One implementation for <Tab>/<S-Tab> outside blink's menu. It only moves
-- the cursor; it never edits the buffer, so it composes safely with snippets.
local M = {}

local MARKUP = {
    html = true,
    xml = true,
    xhtml = true,
    htmldjango = true,
    eruby = true,
    php = true,
    vue = true,
    svelte = true,
    javascriptreact = true,
    typescriptreact = true,
}

local CLOSERS = {
    [")"] = true,
    ["]"] = true,
    ["}"] = true,
    ['"'] = true,
    ["'"] = true,
    ["`"] = true,
}

local OPENERS = {
    ["("] = true,
    ["["] = true,
    ["{"] = true,
    ['"'] = true,
    ["'"] = true,
    ["`"] = true,
}

local function is_markup()
    return MARKUP[(vim.bo.filetype or ""):lower()] == true
end

local function move(delta)
    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    local line = vim.api.nvim_get_current_line()
    local target = col + delta
    -- Normal mode cannot place the cursor one byte past the last character.
    -- Insert mode can, so keep that position reachable while typing.
    local max = vim.fn.mode():sub(1, 1) == "i" and #line or math.max(#line - 1, 0)
    target = math.max(0, math.min(target, max))
    if target == col then
        return false
    end
    vim.api.nvim_win_set_cursor(0, { row, target })
    return true
end

--- Jump over the closing delimiter at the cursor, or over a complete closing
--- tag / `>` in markup filetypes.
---@return boolean jumped
function M.forward()
    local line = vim.api.nvim_get_current_line()
    local col = vim.api.nvim_win_get_cursor(0)[2]
    local rest = line:sub(col + 1)
    local size = 0

    if is_markup() then
        local closing_tag = rest:match "^</[%w%-%._:]+>"
        if closing_tag then
            size = #closing_tag
        elseif rest:sub(1, 1) == ">" then
            size = 1
        end
    end

    if size == 0 and CLOSERS[rest:sub(1, 1)] then
        size = 1
    end
    if size == 0 then
        return false
    end
    return move(size)
end

--- Jump back over the opening delimiter before the cursor, or over a complete
--- opening tag in markup filetypes.
---@return boolean jumped
function M.back()
    local line = vim.api.nvim_get_current_line()
    local col = vim.api.nvim_win_get_cursor(0)[2]
    local before = line:sub(1, col)
    local size = 0

    if is_markup() then
        local opening_tag = before:match "<[%w%-%._:]+[^<>]->$"
        if opening_tag then
            size = #opening_tag
        end
    end

    if size == 0 and OPENERS[before:sub(-1)] then
        size = 1
    end
    if size == 0 then
        return false
    end
    return move(-size)
end

return M
