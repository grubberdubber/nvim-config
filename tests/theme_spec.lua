-- Headless palette and contrast checks for aurora_void.
local H = dofile "tests/helpers.lua"

local ok, theme = pcall(dofile, "lua/themes/aurora_void.lua")
H.check("theme loads", ok, not ok and tostring(theme) or nil)
if not ok then
    H.finish()
end

local required_30 = {
    "white",
    "darker_black",
    "black",
    "black2",
    "one_bg",
    "one_bg2",
    "one_bg3",
    "grey",
    "grey_fg",
    "grey_fg2",
    "light_grey",
    "red",
    "baby_pink",
    "pink",
    "line",
    "green",
    "vibrant_green",
    "nord_blue",
    "blue",
    "yellow",
    "sun",
    "purple",
    "dark_purple",
    "teal",
    "orange",
    "cyan",
    "statusline_bg",
    "lightbg",
    "pmenu_bg",
    "folder_bg",
}

local missing_30 = {}
for _, key in ipairs(required_30) do
    if type(theme.base_30[key]) ~= "string" then
        table.insert(missing_30, key)
    end
end
H.check("base_30 is complete", #missing_30 == 0, table.concat(missing_30, ", "))

local required_16 = {
    "base00",
    "base01",
    "base02",
    "base03",
    "base04",
    "base05",
    "base06",
    "base07",
    "base08",
    "base09",
    "base0A",
    "base0B",
    "base0C",
    "base0D",
    "base0E",
    "base0F",
}

local missing_16 = {}
for _, key in ipairs(required_16) do
    if type(theme.base_16[key]) ~= "string" then
        table.insert(missing_16, key)
    end
end
H.check("base_16 is complete", #missing_16 == 0, table.concat(missing_16, ", "))

local function rgb(hex)
    local r, g, b = hex:match "^#(%x%x)(%x%x)(%x%x)$"
    return tonumber(r, 16), tonumber(g, 16), tonumber(b, 16)
end

local function luminance(hex)
    local function channel(value)
        value = value / 255
        return value <= 0.03928 and value / 12.92 or ((value + 0.055) / 1.055) ^ 2.4
    end
    local r, g, b = rgb(hex)
    return 0.2126 * channel(r) + 0.7152 * channel(g) + 0.0722 * channel(b)
end

local function contrast(a, b)
    local la, lb = luminance(a), luminance(b)
    if la < lb then
        la, lb = lb, la
    end
    return (la + 0.05) / (lb + 0.05)
end

local bg = theme.base_30.black
H.check("body text contrast >= 7:1", contrast(theme.base_30.white, bg) >= 7)
H.check("comment contrast >= 4.5:1", contrast(theme.base_30.grey_fg, bg) >= 4.5)
H.check("keyword contrast >= 4.5:1", contrast(theme.base_30.pink, bg) >= 4.5)
H.check("string contrast >= 4.5:1", contrast(theme.base_30.green, bg) >= 4.5)
H.check("function contrast >= 4.5:1", contrast(theme.base_30.blue, bg) >= 4.5)
H.check("line number contrast >= 4.5:1", contrast(theme.base_30.light_grey, bg) >= 4.5)
H.check("visual selection contrast >= 7:1", contrast(theme.base_30.white, "#203655") >= 7)

H.finish()
