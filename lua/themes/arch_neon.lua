-- ═══════════════════════════════════════════════════════════════
-- ARCH NEON — navy canvas, yellow keywords, green identifiers
-- Built to match the reference screenshot: `class` / `def` / `if` in warm
-- yellow and the names they introduce (class names, variables, members) in a
-- green that reads as the second voice of the code.
-- ═══════════════════════════════════════════════════════════════

local M = {}

local TRANSPARENT = false

M.base_30 = {
    white = "#F4F8FF",
    darker_black = "#05080F",
    black = "#0A1020",
    black2 = "#111A2E",
    one_bg = "#0D1526",
    one_bg2 = "#16203A",
    one_bg3 = "#1F2C4A",

    grey = "#7F8FA8",
    grey_fg = "#9AAAC2",
    grey_fg2 = "#BBC8DA",
    light_grey = "#C8D6E8", -- line numbers

    red = "#FF6B81",
    baby_pink = "#FFA3B8",
    pink = "#FF8FB0",
    line = "#16203A",
    green = "#85F2A8",
    vibrant_green = "#63E68F",
    nord_blue = "#7FB2FF",
    blue = "#6EC1FF",
    yellow = "#FFD166", -- keywords
    sun = "#FFE08A",
    purple = "#C9A7FF",
    dark_purple = "#A47BE0",
    teal = "#5EEAD4",
    orange = "#FFA657",
    cyan = "#67E8F9",

    statusline_bg = "#070C17",
    lightbg = "#16203A",
    pmenu_bg = "#243A5C",
    folder_bg = "#7FB2FF",
}

-- base08 = identifiers, base0A = types, base0E = keywords.
M.base_16 = {
    base00 = "#0A1020",
    base01 = "#111A2E",
    base02 = "#1F2C4A",
    base03 = "#9AAAC2",
    base04 = "#BBC8DA",
    base05 = "#F4F8FF",
    base06 = "#F4F8FF",
    base07 = "#FFFFFF",
    base08 = "#85F2A8", -- variables and members: green
    base09 = "#F0C674", -- numbers and constants: amber
    base0A = "#A8F0C0", -- types and class names: light green
    base0B = "#FFA657", -- strings: warm orange
    base0C = "#5EEAD4", -- support and regex: teal
    base0D = "#6EC1FF", -- functions: sky blue
    base0E = "#FFD166", -- keywords: yellow
    base0F = "#C9A7FF", -- tags and deprecated: violet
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

    -- Warnings stay amber even though base0A now carries the green types.
    ["DiagnosticWarn"] = { fg = "#F0C674" },
    ["DiagnosticUnderlineWarn"] = { undercurl = true, sp = "#F0C674" },

    ["Search"] = { bg = "#164A3D", fg = M.base_30.white },
    ["CurSearch"] = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
    ["IncSearch"] = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
    ["Visual"] = { bg = "#203655", fg = M.base_30.white },
    ["Whitespace"] = { fg = "#3B4A66" },
    ["MatchParen"] = { bg = "#24466B", fg = M.base_30.white, bold = true },
    ["MatchWord"] = { bg = "#24466B", fg = M.base_30.white, bold = true },
}

M.polish_hl = {
    defaults = {
        -- The selected completion row is the one place where syntax colors sit
        -- on a colored surface. base46 paints PmenuSel with the pmenu_bg accent
        -- and black text, which fails against the bright accents; a dark navy
        -- surface with body text keeps every syntax color above 4.5:1.
        PmenuSel = { bg = "#1E3450", fg = M.base_30.white, bold = true },
        Search = { bg = "#164A3D", fg = M.base_30.white },
        CurSearch = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
        IncSearch = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
        Visual = { bg = "#203655", fg = M.base_30.white },
        Whitespace = { fg = "#3B4A66" },
    },
}

M = require("base46").override_theme(M, "arch_neon")
return M
