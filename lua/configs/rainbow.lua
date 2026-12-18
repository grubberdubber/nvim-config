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

--- Attach rainbow-delimiters to a buffer whose filetype does not match the
--- language of its content (blink.cmp docs/signature windows, rendered diffs).
---@param buf integer
---@param ft string source filetype (e.g. "lua", "python")
---@param alias_ft? string buffer filetype to register for the parser
function M.attach_lang(buf, ft, alias_ft)
    if not buf or not vim.api.nvim_buf_is_valid(buf) or not ft or ft == "" then
        return
    end
    local ok, rainbow = pcall(require, "rainbow-delimiters")
    if not ok then
        return
    end
    local lang = vim.treesitter.language.get_lang(ft)
    if not lang or not vim.treesitter.language.add(lang) then
        return
    end

    local buf_ft = vim.bo[buf].filetype
    if buf_ft == "" and alias_ft and alias_ft ~= "" then
        vim.bo[buf].filetype = alias_ft
        buf_ft = alias_ft
    end
    if buf_ft == "" then
        return
    end
    if buf_ft ~= ft and vim.treesitter.language.get_lang(buf_ft) ~= lang then
        vim.treesitter.language.register(lang, buf_ft)
    end

    if not pcall(rainbow.enable, buf) then
        return
    end
    local ok_p, parser = pcall(vim.treesitter.get_parser, buf, lang)
    if ok_p and parser then
        pcall(parser.parse, parser)
    end
end

--- Find the filetype of the real source buffer that owns a special window.
---@param special_buf integer
---@return string?
function M.source_ft_for(special_buf)
    local current_win = vim.api.nvim_get_current_win()
    local fallback
    for _, win in ipairs(vim.api.nvim_list_wins()) do
        local buf = vim.api.nvim_win_get_buf(win)
        if buf ~= special_buf then
            local ft = vim.bo[buf].filetype
            if ft ~= "" and not ft:match "^blink%-cmp" then
                if win == current_win then
                    return ft
                end
                if not fallback and vim.api.nvim_win_get_config(win).relative == "" then
                    fallback = ft
                end
                fallback = fallback or ft
            end
        end
    end
    return fallback
end

--- Register the extra buffers that render code with a synthetic filetype.
function M.setup_special()
    local group = vim.api.nvim_create_augroup("RainbowSpecialBuffers", { clear = true })
    vim.api.nvim_create_autocmd("FileType", {
        group = group,
        pattern = "blink-cmp-signature",
        callback = function(args)
            local source_ft = M.source_ft_for(args.buf)
            if source_ft then
                M.attach_lang(args.buf, source_ft, "blink-cmp-signature")
            end
        end,
        desc = "Rainbow delimiters in blink.cmp signature window",
    })
end

return M
