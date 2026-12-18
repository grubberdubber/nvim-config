-- ── RAINBOW DELIMITERS ───────────────────────────────────────────
-- Treesitter-context copies only extmarks from namespaces whose names start
-- with "nvim." into its sticky window. rainbow-delimiters creates anonymous
-- namespaces, so its colors never reached the sticky context. Register its
-- namespaces with a "nvim." prefix so the sticky context copies them too.
local M = {}

function M.setup(opts)
    require("rainbow-delimiters.setup").setup(opts)

    local ok, lib = pcall(require, "rainbow-delimiters.lib")
    if not ok then
        return
    end

    lib.nsids = setmetatable({}, {
        __index = function(t, lang)
            local id = vim.api.nvim_create_namespace("nvim.rainbow-delimiters." .. tostring(lang))
            rawset(t, lang, id)
            return id
        end,
    })
end

return M
