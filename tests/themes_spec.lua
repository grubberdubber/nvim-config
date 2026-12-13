-- Headless palette and contrast checks for the screenshot-style themes.
-- The required look is: yellow keywords (base0E) and green names (base08 /
-- base0A), on a dark canvas with readable syntax.
local H = dofile "tests/helpers.lua"

local THEMES = { "arch_neon", "cobalt_jade", "violet_static" }

local REQUIRED_30 = {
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

local REQUIRED_16 = {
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

local function is_yellow(hex)
    local r, g, b = rgb(hex)
    return r >= 200 and g >= 170 and b <= 170 and r >= g
end

local function is_green(hex)
    local r, g, b = rgb(hex)
    return g > r + 40 and g >= b
end

local backgrounds = {}

for _, name in ipairs(THEMES) do
    local ok, theme = pcall(dofile, "lua/themes/" .. name .. ".lua")
    H.check(name .. ": loads", ok, not ok and tostring(theme) or nil)
    if ok then
        local missing_30 = {}
        for _, key in ipairs(REQUIRED_30) do
            if type(theme.base_30[key]) ~= "string" then
                table.insert(missing_30, key)
            end
        end
        H.check(name .. ": base_30 complete", #missing_30 == 0, table.concat(missing_30, ", "))

        local missing_16 = {}
        for _, key in ipairs(REQUIRED_16) do
            if type(theme.base_16[key]) ~= "string" then
                table.insert(missing_16, key)
            end
        end
        H.check(name .. ": base_16 complete", #missing_16 == 0, table.concat(missing_16, ", "))

        local bg = theme.base_30.black
        H.check(name .. ": dark canvas", luminance(bg) < 0.05)
        H.check(name .. ": body text contrast >= 7:1", contrast(theme.base_30.white, bg) >= 7)
        H.check(name .. ": comment contrast >= 4.5:1", contrast(theme.base_30.grey_fg, bg) >= 4.5)
        H.check(name .. ": line number contrast >= 4.5:1", contrast(theme.base_30.light_grey, bg) >= 4.5)
        H.check(name .. ": strings contrast >= 4.5:1", contrast(theme.base_16.base0B, bg) >= 4.5)
        H.check(name .. ": functions contrast >= 4.5:1", contrast(theme.base_16.base0D, bg) >= 4.5)

        -- The requested look: yellow keywords, green identifiers and names.
        H.check(name .. ": keywords are yellow", is_yellow(theme.base_16.base0E), theme.base_16.base0E)
        H.check(name .. ": identifiers are green", is_green(theme.base_16.base08), theme.base_16.base08)
        H.check(name .. ": class names are green", is_green(theme.base_16.base0A), theme.base_16.base0A)
        H.check(name .. ": keywords use the base_30 yellow", theme.base_30.yellow == theme.base_16.base0E)
        H.check(name .. ": bold call rules exist", theme.hl_add["@function.call"].bold == true)

        backgrounds[name] = bg
    end
end

H.check(
    "each theme has a different background",
    not (
            backgrounds.arch_neon == backgrounds.cobalt_jade
            or backgrounds.cobalt_jade == backgrounds.violet_static
            or backgrounds.arch_neon == backgrounds.violet_static
        )
)

H.finish()
