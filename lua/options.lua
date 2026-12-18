require "nvchad.options"

local o = vim.o
local opt = vim.opt

-- Blend two 0xRRGGBB colors: t=0 -> a, t=1 -> b.
local function mix(a, b, t)
    local function ch(c, s)
        return math.floor(c / s) % 256
    end
    local function lerp(x, y)
        return math.floor(x + (y - x) * t + 0.5)
    end
    return lerp(ch(a, 65536), ch(b, 65536)) * 65536 + lerp(ch(a, 256), ch(b, 256)) * 256 + lerp(ch(a, 1), ch(b, 1))
end

-- EditorConfig stays on (Neovim applies .editorconfig by itself). autocmds.lua
-- makes the CSS and HTML indentation yield to it.

-- ── SPELLING ─────────────────────────────────────────────────────
-- Spanish prose with English identifiers. "camel" keeps camelCase and acronyms
-- out of the list. The checker is only switched on for prose filetypes.
opt.spelllang = { "es", "en" }
opt.spelloptions = "camel"

-- ── LINE NUMBERS AND VISUAL SETTINGS ─────────────────────────────
o.number = true
o.relativenumber = false
o.cursorline = true
o.cursorlineopt = "both"

-- ── COLOR ENGINE (fixes blink.cmp and diagnostics contrast) ──────
local function apply_custom_colors()
    -- Base UI
    vim.api.nvim_set_hl(0, "Comment", { fg = "#6272a4", italic = true, bold = false })

    -- Split boundaries are structural, not a third statusline. Keep their
    -- glyph but use the editor background so a new terminal/DAP/Aerial window
    -- does not paint a full-width statusline strip between panes.
    local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
    -- Indent guides, whitespace dots and the active-scope guide: three
    -- separate opacity levels of the editor foreground over the background.
    -- 15% is barely visible, 25% marks the blanks; the active-scope mark keeps
    -- the owner's fixed opaque #69686B so a theme switch or base46's blankline
    -- cache (which paints IblScope blue/grey) can never recolor it.
    if normal.fg and normal.bg then
        local function translucency(percent)
            return mix(normal.bg, normal.fg, percent)
        end
        vim.api.nvim_set_hl(0, "IblIndentOpaque", { fg = translucency(0.15) })
        vim.api.nvim_set_hl(0, "Whitespace", { fg = translucency(0.25) })
        vim.api.nvim_set_hl(0, "NonText", { fg = translucency(0.25) })
    end
    vim.api.nvim_set_hl(0, "IblScopeOpaque", { fg = "#69686B" })
    -- Keep base46's default IblScope neutral too, in case any fallback setup
    -- still points at it (its blankline cache uses theme grey/blue).
    vim.api.nvim_set_hl(0, "IblScope", { fg = "#69686B" })
    -- ibl copies highlight groups into @ibl.* names only when its highlights
    -- are set up. base46 reloads its blankline cache before NvThemeReload, so
    -- re-copy our groups after this function to avoid stale colors.
    if package.loaded["ibl.highlights"] then
        pcall(require("ibl.highlights").setup)
    end
    -- The current line number must stay readable in every mode. Derive it
    -- from the theme's body text instead of hardcoding a hex value.
    vim.api.nvim_set_hl(0, "CursorLineNr", { fg = normal.fg, bg = "NONE" })
    local separator = vim.api.nvim_get_hl(0, { name = "WinSeparator", link = false })
    vim.api.nvim_set_hl(0, "WinSeparator", { fg = separator.fg, bg = normal.bg })
    vim.api.nvim_set_hl(0, "StatusLineNC", { fg = normal.fg, bg = normal.bg })
    -- The one-row separator above a scrolled message is linked to StatusLine
    -- by default and looked like an empty dark bar over the swap dialog.
    -- It must be applied eagerly, before the first message is displayed.
    vim.api.nvim_set_hl(0, "MsgSeparator", { fg = normal.bg, bg = normal.bg })
    -- Avante's visual-selection hint is UI text, not a keyword. Link it to the
    -- muted comment color so it no longer flashes magenta over a selection.
    vim.api.nvim_set_hl(0, "AvanteInlineHint", { link = "Comment", force = true })

    -- Diagnostic palette from one shared module, so the virtual text, the
    -- underline and the winbar counter never show two colors for a level.
    local diag = require "configs.diagnostic_palette"
    local err, warn, info, hint = diag.error, diag.warn, diag.info, diag.hint
    vim.api.nvim_set_hl(0, "DiagnosticError", { fg = err })
    vim.api.nvim_set_hl(0, "DiagnosticWarn", { fg = warn })
    vim.api.nvim_set_hl(0, "DiagnosticInfo", { fg = info })
    vim.api.nvim_set_hl(0, "DiagnosticHint", { fg = hint })

    vim.api.nvim_set_hl(0, "DiagnosticVirtualTextError", { fg = err, bg = "NONE", bold = true })
    vim.api.nvim_set_hl(0, "DiagnosticVirtualTextWarn", { fg = warn, bg = "NONE", bold = true })
    vim.api.nvim_set_hl(0, "DiagnosticVirtualTextInfo", { fg = info, bg = "NONE" })
    vim.api.nvim_set_hl(0, "DiagnosticVirtualTextHint", { fg = hint, bg = "NONE" })

    vim.api.nvim_set_hl(0, "DiagnosticUnderlineError", { undercurl = true, sp = err })
    vim.api.nvim_set_hl(0, "DiagnosticUnderlineWarn", { undercurl = true, sp = warn })
    vim.api.nvim_set_hl(0, "DiagnosticUnderlineInfo", { undercurl = true, sp = info })
    -- "Unnecessary" hints (unused locals, functions, imports) are dimmed text
    -- only: no italic, no squiggle, so they never compete with real errors.
    vim.api.nvim_set_hl(0, "DiagnosticUnnecessary", { fg = "#6272a4" })
    vim.api.nvim_set_hl(0, "Error", { fg = err, bg = "NONE", bold = true })

    -- Pin blink.cmp colors to the NvChad palette
    vim.api.nvim_set_hl(0, "BlinkCmpMenu", { link = "Pmenu", force = true })
    vim.api.nvim_set_hl(0, "BlinkCmpMenuBorder", { link = "FloatBorder", force = true })
    vim.api.nvim_set_hl(0, "BlinkCmpMenuSelection", { link = "PmenuSel", force = true })
    vim.api.nvim_set_hl(0, "BlinkCmpScrollBarThumb", { link = "PmenuThumb", force = true })
    vim.api.nvim_set_hl(0, "BlinkCmpDoc", { link = "NormalFloat", force = true })
    vim.api.nvim_set_hl(0, "BlinkCmpDocBorder", { link = "FloatBorder", force = true })
    vim.api.nvim_set_hl(0, "BlinkCmpLabel", { link = "Pmenu", force = true })
end

-- 1. Apply on startup
apply_custom_colors()

-- 2. Re-apply when the theme changes. NvChad also fires its own
-- NvThemeReload event, and base46 repaints the diagnostic groups on a theme
-- switch, so both events must restore the shared diagnostic palette.
local color_group = vim.api.nvim_create_augroup("CustomColors", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", {
    group = color_group,
    pattern = "*",
    callback = apply_custom_colors,
})
vim.api.nvim_create_autocmd("User", {
    group = color_group,
    pattern = "NvThemeReload",
    callback = apply_custom_colors,
})

-- 3. Re-apply right when lazy.nvim loads blink.cmp
vim.api.nvim_create_autocmd("User", {
    pattern = "LazyLoad",
    callback = function(args)
        if args.data == "blink.cmp" then
            apply_custom_colors()
        end
    end,
})

-- ── INDENTATION ──────────────────────────────────────────────────
o.tabstop = 4
o.shiftwidth = 4
o.expandtab = true
o.smartindent = true

-- Whitespace markers stay on by default; <leader>ul toggles them per window.
opt.list = true
opt.listchars = {
    lead = "·",
    tab = "··",
    trail = "·",
    nbsp = "␣",
}

-- Horizontal splits draw their separator with fillchars.horiz. Keep the
-- thin divider so a terminal or any other horizontal split is visually
-- bounded like a vertical split, but use a glyph with an empty background:
-- this is a separator, not a statusline. `WinSeparator` is themed above
-- with the editor background, so no full-width bar is painted.
local fillchars = vim.opt.fillchars:get()
fillchars.horiz = "─"
fillchars.vert = "│"
vim.opt.fillchars = fillchars

-- ── DIAGNOSTICS (no gutter icons, counts live in the statusline) ──
vim.diagnostic.config {
    virtual_text = { prefix = "● ", spacing = 4 },
    signs = false,
    -- Only warn and error get an underline; hints already show virtual text.
    underline = { severity = { min = vim.diagnostic.severity.WARN } },
    update_in_insert = false,
    severity_sort = true,
    float = { border = "rounded" },
}

-- ── WRITE-TIME CLEANUP: LF LINE ENDINGS AND NBSP ─────────────────
vim.api.nvim_create_autocmd({ "BufWritePre" }, {
    pattern = "*",
    desc = "Force Unix line endings and replace non-breaking spaces",
    callback = function(args)
        local buf = args.buf
        -- Changing fileformat raises E21 on a non-modifiable buffer, and the
        -- substitution below would corrupt binary files.
        if not vim.bo[buf].modifiable or vim.bo[buf].binary then
            return
        end
        vim.bo[buf].fileformat = "unix"
        vim.api.nvim_buf_call(buf, function()
            vim.cmd [[keepjumps keeppatterns %s/\%u00a0/ /ge]]
        end)
    end,
})

-- ── UI AND MISC ──────────────────────────────────────────────────
o.ignorecase = true
o.smartcase = true
-- Search count is rendered in the bottom HUD, not by the native message row.
opt.shortmess:append "S"
o.scrolloff = 3 -- Keep the cursor on its screen row when a split shrinks the window.
o.splitkeep = "topline" -- Opening a split below must not scroll the existing window.
o.signcolumn = "auto:2"
o.updatetime = 250
o.timeoutlen = 300 -- jk exits fast; which-key has its own delay, not this value
o.splitbelow = true
o.splitright = true
opt.clipboard = ""
o.undofile = true
opt.fileformats = { "unix", "dos" }

-- A session cannot restore a shell: with "terminal" in 'sessionoptions' the
-- restored tab shows dead terminal buffers. Keep terminals out of the session
-- and let "globals" carry TermLastDir and TermLastSize instead.
opt.sessionoptions = { "blank", "buffers", "curdir", "folds", "globals", "help", "tabpages", "winsize" }
opt.cmdheight = 1 -- The command-line row also hosts the bottom search/selection HUD
-- One global statusline at the bottom. Some plugins temporarily change this
-- to 2, which paints an extra bar inside every DAP panel; DAP re-asserts it
-- in configs/dap.lua as well.
o.laststatus = 3
opt.showcmd = true
opt.showcmdloc = "last" -- Pending commands stay below the statusline, never inside it

-- ── COMMAND-LINE PREVIEW AND WINDOW BEHAVIOR ────────────────────
o.inccommand = "split" -- preview substitutions in a split, never in the file
-- Ask before discarding modified buffers instead of failing the command.
o.confirm = true
-- Keep the screen position after jumps such as :tag and :cnext.
o.jumpoptions = "view"
