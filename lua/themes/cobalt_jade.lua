-- ═══════════════════════════════════════════════════════════════
-- COBALT JADE — cold teal canvas, same yellow/green syntax split
-- A darker, bluer sibling of arch_neon: the identifiers lean mint and the
-- strings lean coral, so `class Carrito:` keeps its yellow/green contrast.
-- ═══════════════════════════════════════════════════════════════

local M = {}

local TRANSPARENT = false

M.base_30 = {
    white = "#EEF6F8",
    darker_black = "#02090D",
    black = "#05171C",
    black2 = "#0A2028",
    one_bg = "#081B22",
    one_bg2 = "#0F2831",
    one_bg3 = "#163743",

    grey = "#6F8A93",
    grey_fg = "#93AEB6",
    grey_fg2 = "#B4CBD2",
    light_grey = "#C2D9DF",

    red = "#FF7187",
    baby_pink = "#FFA6B4",
    pink = "#FF92A6",
    line = "#0F2831",
    green = "#7BEFB0",
    vibrant_green = "#54E39B",
    nord_blue = "#7FC4FF",
    blue = "#63C8E8",
    yellow = "#FFD166",
    sun = "#FFE08A",
    purple = "#BFA8FF",
    dark_purple = "#9A85E0",
    teal = "#4FE3D0",
    orange = "#FF9A76",
    cyan = "#66E0E6",

    statusline_bg = "#031014",
    lightbg = "#0F2831",
    pmenu_bg = "#1B4A57",
    folder_bg = "#7FC4FF",
}

M.base_16 = {
    base00 = "#05171C",
    base01 = "#0A2028",
    base02 = "#163743",
    base03 = "#93AEB6",
    base04 = "#B4CBD2",
    base05 = "#EEF6F8",
    base06 = "#EEF6F8",
    base07 = "#FFFFFF",
    base08 = "#7BEFB0", -- identifiers: mint
    base09 = "#F5C878", -- numbers: sand
    base0A = "#A6F5C8", -- types: pale mint
    base0B = "#FF9A76", -- strings: coral
    base0C = "#4FE3D0", -- support and regex: aqua
    base0D = "#7FC4FF", -- functions: ice blue
    base0E = "#FFD166", -- keywords: yellow
    base0F = "#BFA8FF", -- tags and deprecated: lilac
}

M.type = "dark"
vim.opt.bg = "dark"

if TRANSPARENT then
    M.transparency = true
end

M.hl_add = {
    ["@keyword"] = { fg = M.base_16.base0E },
    ["@keyword.function"] = { fg = M.base_16.base0E },
    ["@keyword.conditional"] = { fg = M.base_16.base0E },
    ["@keyword.repeat"] = { fg = M.base_16.base0E },
    ["@keyword.return"] = { fg = M.base_16.base0E },
    ["@keyword.operator"] = { fg = M.base_16.base0E },
    ["@keyword.type"] = { fg = M.base_16.base0E },
    ["@type"] = { fg = M.base_16.base0A },
    ["@type.builtin"] = { fg = M.base_16.base0A },
    ["@type.definition"] = { fg = M.base_16.base0A },
    ["@constructor"] = { fg = M.base_16.base0A },
    ["@variable"] = { fg = M.base_16.base08 },
    ["@variable.parameter"] = { fg = M.base_16.base08 },
    ["@variable.member"] = { fg = M.base_16.base08 },
    ["@property"] = { fg = M.base_16.base08 },
    ["@function"] = { fg = M.base_16.base0D },
    ["@function.call"] = { fg = M.base_16.base0D, bold = true },
    ["@function.method"] = { fg = M.base_16.base0D },
    ["@function.method.call"] = { fg = M.base_16.base0D, bold = true },
    ["@punctuation.bracket"] = { fg = M.base_30.white },
    ["@punctuation.delimiter"] = { fg = M.base_30.white },

    ["DiagnosticWarn"] = { fg = "#F5C878" },
    ["DiagnosticUnderlineWarn"] = { undercurl = true, sp = "#F5C878" },

    ["Search"] = { bg = "#12685F", fg = M.base_30.white },
    ["CurSearch"] = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
    ["IncSearch"] = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
    ["Visual"] = { bg = "#14414D", fg = M.base_30.white },
    ["Whitespace"] = { fg = "#2F4F58" },
    ["MatchParen"] = { bg = "#1B5A66", fg = M.base_30.white, bold = true },
    ["MatchWord"] = { bg = "#1B5A66", fg = M.base_30.white, bold = true },
}

M.polish_hl = {
    defaults = {
        -- Selected completion row: a deep teal surface with body text, so the
        -- coral, mint and yellow accents stay readable on it.
        PmenuSel = { bg = "#123A43", fg = M.base_30.white, bold = true },
        Search = { bg = "#12685F", fg = M.base_30.white },
        CurSearch = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
        IncSearch = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
        Visual = { bg = "#14414D", fg = M.base_30.white },
        Whitespace = { fg = "#2F4F58" },
    },
}

M = require("base46").override_theme(M, "cobalt_jade")
return M
