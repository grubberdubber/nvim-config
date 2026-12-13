-- ── TABOUT ───────────────────────────────────────────────────────
-- Native stand-in for tabout.nvim: <Tab>/<S-Tab> step over closing and
-- opening delimiters and whole markup tags. `plan` is pure so the decision is
-- testable; `forward`/`back` are the only parts that move the cursor, and they
-- only feed keys, so they never edit the buffer.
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

---Split a line at a 1-based character index (never a byte offset).
---@param line string
---@param col integer
---@return string before characters left of `col`
---@return string rest characters from `col` on
local function split(line, col)
    return vim.fn.strcharpart(line, 0, col - 1), vim.fn.strcharpart(line, col - 1)
end

---Decide how far a Tab/S-Tab should jump. Pure: no cursor, no keys, no buffer.
---@param line string
---@param col integer 1-based index of the character under the cursor
---@param ft string|nil buffer filetype
---@param dir "forward"|"back"
---@return integer|nil count characters to jump, or nil to fall through
function M.plan(line, col, ft, dir)
    if type(line) ~= "string" or type(col) ~= "number" or col < 1 then
        return nil
    end

    local before, rest = split(line, col)

    -- In the indentation Tab must indent, never jump over the closing
    -- character of the code above.
    if before:match "^%s*$" then
        return nil
    end

    local markup = MARKUP[(ft or ""):lower()] == true

    if dir == "forward" then
        if markup then
            local tag = rest:match "^</[%w:%.%-]+>"
            if tag then
                return vim.fn.strchars(tag)
            end
            -- A lone `>` closes the tag the cursor is inside. Outside markup
            -- it is an operator or a generic parameter, so it never counts.
            if rest:sub(1, 1) == ">" then
                return 1
            end
        end
        if CLOSERS[rest:sub(1, 1)] then
            return 1
        end
        return nil
    end

    if dir == "back" then
        if markup then
            local tag = before:match "<[%w:%.%-]+[^<>]*>$"
            if tag then
                return vim.fn.strchars(tag)
            end
        end
        -- `</x>` does not match the opening-tag pattern above (the `/` is not
        -- part of the name class), so a closing tag is never treated as one.
        if OPENERS[before:sub(-1)] then
            return 1
        end
        return nil
    end

    return nil
end

local function in_insert_mode()
    return vim.api.nvim_get_mode().mode:sub(1, 1) == "i"
end

---Move `count` characters with <C-g>U so the jump does not split the undo
---block and `u` still undoes only what was typed.
---@param count integer
---@param key "<Right>"|"<Left>"
local function jump(count, key)
    vim.api.nvim_feedkeys(vim.keycode("<C-g>U" .. key):rep(count), "n", false)
end

---Jump over the closing delimiter / tag under the cursor in insert mode.
---@return boolean jumped
function M.forward()
    if not in_insert_mode() then
        return false
    end

    local pos = vim.api.nvim_win_get_cursor(0)
    local count = M.plan(vim.api.nvim_get_current_line(), pos[2] + 1, vim.bo.filetype, "forward")
    if not count then
        return false
    end

    jump(count, "<Right>")
    return true
end

---Jump back over the opening delimiter / tag before the cursor in insert mode.
---@return boolean jumped
function M.back()
    if not in_insert_mode() then
        return false
    end

    local pos = vim.api.nvim_win_get_cursor(0)
    local count = M.plan(vim.api.nvim_get_current_line(), pos[2] + 1, vim.bo.filetype, "back")
    if not count then
        return false
    end

    jump(count, "<Left>")
    return true
end

return M
