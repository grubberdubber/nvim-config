-- ── EDITORCONFIG HELPERS ─────────────────────────────────────────
-- Neovim ships its own editorconfig plugin. It applies the project properties
-- on BufRead and stores them in `b:editorconfig`, but our FileType autocmds run
-- later and force an indentation (2 spaces in CSS, 4 in HTML/XML). Those
-- autocmds must step aside when the project already says how it wants its files
-- indented, otherwise the team's .editorconfig never wins.
local M = {}

-- Properties that decide the indentation of a file.
local INDENT_KEYS = { "indent_style", "indent_size", "tab_width" }

---Does this property table pin the indentation of the file?
---`unset` is editorconfig's word for "remove the setting", so it does not pin
---anything.
---@param props table|nil `b:editorconfig`
---@return boolean
function M.declares_indent(props)
    if type(props) ~= "table" then
        return false
    end
    for _, key in ipairs(INDENT_KEYS) do
        local value = props[key]
        if value ~= nil and value ~= "unset" then
            return true
        end
    end
    return false
end

---Does the buffer live in a project that pins its indentation?
---@param buf integer|nil buffer handle, the current buffer by default
---@return boolean
function M.buffer_declares_indent(buf)
    return M.declares_indent(vim.b[buf or 0].editorconfig)
end

return M
