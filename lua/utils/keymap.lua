-- ── KEYMAP HELPER ────────────────────────────────────────────────
-- One entry point for the mappings this config owns. A mapping without a
-- description is invisible in which-key and in the keymap picker, so the
-- helper refuses it instead of letting it through silently.
local M = {}

---@param mode string|string[]
---@param lhs string
---@param rhs string|function
---@param opts table|nil options for vim.keymap.set; `desc` is required
function M.map(mode, lhs, rhs, opts)
    opts = opts or {}
    if type(opts.desc) ~= "string" or opts.desc == "" then
        local modes = type(mode) == "table" and table.concat(mode, ",") or mode
        error(("mapping %s (%s) needs a desc"):format(lhs, modes), 2)
    end
    vim.keymap.set(mode, lhs, rhs, opts)
end

return M
