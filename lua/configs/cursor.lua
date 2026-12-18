-- ── THEME CURSOR ─────────────────────────────────────────────────
-- The real block cursor in the terminal is painted by the terminal emulator,
-- not by Neovim highlights, so it used to keep the shell cursor color. Derive
-- one accent from the active theme, paint the extra multi-cursors with the same
-- solid block, and tell kitty (OSC 12) to use it for the real cursor too.
local M = {}

local sent_cursor_color = false
local osc_supported = false

local function to_hex(color)
    if type(color) == "number" then
        return string.format("#%06x", color)
    end
    if type(color) == "string" and color:match "^#%x%x%x%x%x%x$" then
        return color
    end
    return nil
end

local function can_set_terminal_cursor()
    if #vim.api.nvim_list_uis() == 0 then
        return false
    end
    local term = vim.env.TERM or ""
    return vim.env.KITTY_WINDOW_ID ~= nil or term:match "kitty" ~= nil
end

local function osc(payload, force)
    if not force and not can_set_terminal_cursor() then
        return
    end
    io.stdout:write("\27]" .. payload .. "\7")
    io.stdout:flush()
end

function M.apply()
    local ok, base46 = pcall(require, "base46")
    local colors = ok and base46.get_theme_tb "base_30" or nil
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    local bg = to_hex(colors and colors.black) or to_hex(normal.bg)
    local accent = to_hex(colors and (colors.cyan or colors.blue or colors.pink or colors.white))
    if not accent then
        local current = vim.api.nvim_get_hl(0, { name = "Cursor", link = false })
        accent = to_hex(current.bg)
    end
    if not accent then
        return
    end
    if not bg then
        bg = "#000000"
    end

    vim.api.nvim_set_hl(0, "Cursor", { fg = bg, bg = accent, force = true })
    vim.api.nvim_set_hl(0, "CursorIM", { fg = bg, bg = accent, force = true })
    -- Solid block with a fixed background, never "reverse" of the character
    -- under the cursor. Enabled and disabled cursors share the same color.
    vim.api.nvim_set_hl(0, "MultiCursorCursor", { fg = bg, bg = accent, reverse = false, force = true })
    vim.api.nvim_set_hl(0, "MultiCursorDisabledCursor", { fg = bg, bg = accent, reverse = false, force = true })

    if can_set_terminal_cursor() then
        osc_supported = true
        osc("12;" .. accent)
    end
    sent_cursor_color = true
end

function M.setup()
    local group = vim.api.nvim_create_augroup("ThemeCursor", { clear = true })
    local function refresh()
        vim.schedule(M.apply)
    end
    vim.api.nvim_create_autocmd("ColorScheme", { group = group, pattern = "*", callback = refresh })
    vim.api.nvim_create_autocmd("User", { group = group, pattern = "NvThemeReload", callback = refresh })
    vim.api.nvim_create_autocmd("VimEnter", { group = group, callback = refresh })
    vim.api.nvim_create_autocmd("VimLeavePre", {
        group = group,
        callback = function()
            if sent_cursor_color and osc_supported then
                osc("112", true)
                sent_cursor_color = false
            end
        end,
    })
    M.apply()
end

return M
