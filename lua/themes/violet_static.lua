-- ═══════════════════════════════════════════════════════════════
-- VIOLET STATIC — violet-black canvas, warm yellow keywords, lime names
-- Third variant of the same syntax idea: the interface cools down to violet
-- while `class` / `def` / `if` stay yellow and the names they bind stay green.
-- ═══════════════════════════════════════════════════════════════

local M = {}

local TRANSPARENT = false

M.base_30 = {
    white = "#F5F1FF",
    darker_black = "#090611",
    black = "#130F1E",
    black2 = "#1B162B",
    one_bg = "#171223",
    one_bg2 = "#221A35",
    one_bg3 = "#2E2446",

    grey = "#847C9C",
    grey_fg = "#A79EBF",
    grey_fg2 = "#C4BCD8",
    light_grey = "#D6CFE6",

    red = "#FF7A93",
    baby_pink = "#FFA8BE",
    pink = "#FF9BB5",
    line = "#221A35",
    green = "#9EF0A8",
    vibrant_green = "#74E58A",
    nord_blue = "#9DB4FF",
    blue = "#8FB4FF",
    yellow = "#FFCF6B",
    sun = "#FFE39B",
    purple = "#C8A8FF",
    dark_purple = "#A585E6",
    teal = "#6FE7CE",
    orange = "#FFA86B",
    cyan = "#7FDCF0",

    statusline_bg = "#0D0A16",
    lightbg = "#221A35",
    pmenu_bg = "#33284F",
    folder_bg = "#9DB4FF",
}

M.base_16 = {
    base00 = "#130F1E",
    base01 = "#1B162B",
    base02 = "#2E2446",
    base03 = "#A79EBF",
    base04 = "#C4BCD8",
    base05 = "#F5F1FF",
    base06 = "#F5F1FF",
    base07 = "#FFFFFF",
    base08 = "#9EF0A8", -- identifiers: lime
    base09 = "#F7CE87", -- numbers: honey
    base0A = "#BCF5BE", -- types: pale lime
    base0B = "#FFA86B", -- strings: peach
    base0C = "#6FE7CE", -- support and regex: mint
    base0D = "#8FB4FF", -- functions: periwinkle
    base0E = "#FFCF6B", -- keywords: yellow
    base0F = "#C8A8FF", -- tags and deprecated: orchid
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

    ["DiagnosticWarn"] = { fg = "#F7CE87" },
    ["DiagnosticUnderlineWarn"] = { undercurl = true, sp = "#F7CE87" },

    ["Search"] = { bg = "#3A2A55", fg = M.base_30.white },
    ["CurSearch"] = { bg = M.base_30.purple, fg = M.base_30.black, bold = true },
    ["IncSearch"] = { bg = M.base_30.purple, fg = M.base_30.black, bold = true },
    ["Visual"] = { bg = "#352A52", fg = M.base_30.white },
    ["Whitespace"] = { fg = "#453A5E" },
    ["MatchParen"] = { bg = "#453463", fg = M.base_30.white, bold = true },
    ["MatchWord"] = { bg = "#453463", fg = M.base_30.white, bold = true },
}

M.polish_hl = {
    defaults = {
        -- Selected completion row: a dark violet surface with body text, so the
        -- lime, yellow and peach accents stay readable on it.
        PmenuSel = { bg = "#2A2140", fg = M.base_30.white, bold = true },
        Search = { bg = "#3A2A55", fg = M.base_30.white },
        CurSearch = { bg = M.base_30.purple, fg = M.base_30.black, bold = true },
        IncSearch = { bg = M.base_30.purple, fg = M.base_30.black, bold = true },
        Visual = { bg = "#352A52", fg = M.base_30.white },
        Whitespace = { fg = "#453A5E" },
    },
}

M = require("base46").override_theme(M, "violet_static")
return M
