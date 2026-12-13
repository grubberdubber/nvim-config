-- ═══════════════════════════════════════════════════════════════
-- AURORA VOID — deep navy background with controlled neon syntax
-- Inspired by the reference screenshot, tuned for long coding sessions.
-- ═══════════════════════════════════════════════════════════════

local M = {}

-- Keep the real background: the screenshot's dark field is part of the look.
local TRANSPARENT = false

M.base_30 = {
    white = "#F2F6FF", -- body text
    darker_black = "#04070F", -- deepest panels
    black = "#070B18", -- editor background
    black2 = "#0D1424", -- cursor line
    one_bg = "#0B1220", -- statusline
    one_bg2 = "#111B2E", -- inactive tabs
    one_bg3 = "#1A2740", -- borders and separators

    -- Neutrals: comments stay quiet but above 4.5:1 on the background.
    grey = "#7183A3",
    grey_fg = "#91A4C4",
    grey_fg2 = "#B0C0D8",
    light_grey = "#5EE7FF", -- line numbers

    -- Syntax: bright accents without pure-channel glare.
    red = "#FF6B8A",
    baby_pink = "#FF9BB8",
    pink = "#FF8FC7",
    line = "#16233B",
    green = "#8CFFC1",
    vibrant_green = "#6EF2AA",
    nord_blue = "#79B8FF",
    blue = "#7DE3FF",
    yellow = "#FFD98A",
    sun = "#FFE3A3",
    purple = "#C4A7FF",
    dark_purple = "#9B7BEA",
    teal = "#64FFDA",
    orange = "#FFB86C",
    cyan = "#67E8F9",

    -- Interface
    statusline_bg = "#050912",
    lightbg = "#111B2E",
    pmenu_bg = "#243A5C",
    folder_bg = "#79B8FF",
}

M.base_16 = {
    base00 = "#070B18",
    base01 = "#0D1424",
    base02 = "#1A2740",
    base03 = "#91A4C4",
    base04 = "#B0C0D8",
    base05 = "#F2F6FF",
    base06 = "#F2F6FF",
    base07 = "#FFFFFF",
    base08 = "#FF6B8A", -- variables / errors
    base09 = "#FFB86C", -- numbers / constants
    base0A = "#FFD98A", -- types / warnings
    base0B = "#8CFFC1", -- strings
    base0C = "#67E8F9", -- support / regex
    base0D = "#79B8FF", -- functions
    base0E = "#FF8FC7", -- keywords
    base0F = "#C4A7FF", -- tags / deprecated
}

M.type = "dark"
vim.opt.bg = "dark"

if TRANSPARENT then
    M.transparency = true
end

M.hl_add = {
    ["@variable"] = { fg = M.base_16.base08 },
    ["@variable.parameter"] = { fg = M.base_16.base08 },
    ["@variable.builtin"] = { fg = M.base_16.base09, italic = true },
    ["@punctuation.delimiter"] = { fg = M.base_30.white },
    ["@punctuation.bracket"] = { fg = M.base_30.white },
    ["@function.call"] = { fg = M.base_16.base0D, bold = true },
    ["@method.call"] = { fg = M.base_16.base0D, bold = true },
    ["@property"] = { fg = M.base_30.baby_pink },

    -- Search and selection are readable surfaces, not another syntax color.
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
        Search = { bg = "#164A3D", fg = M.base_30.white },
        CurSearch = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
        IncSearch = { bg = M.base_30.teal, fg = M.base_30.black, bold = true },
        Visual = { bg = "#203655", fg = M.base_30.white },
        Whitespace = { fg = "#3B4A66" },
    },
}

M = require("base46").override_theme(M, "aurora_void")
return M
