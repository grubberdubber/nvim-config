-- Guards the flash setup: it must load from its keys only, every key must
-- carry a `desc`, and the visual `S` must stay with nvim-surround.
local H = dofile "tests/helpers.lua"

-- init.lua loads lua/mappings.lua from a scheduled callback.
vim.wait(5000, function()
    return package.loaded.mappings ~= nil
end)

local function termcodes(lhs)
    return vim.api.nvim_replace_termcodes(lhs, true, true, true)
end

local function map(mode, lhs)
    return vim.fn.maparg(termcodes(lhs), mode, false, true)
end

-- ── NOTHING LOADS BEFORE A KEY ───────────────────────────────────
H.check("flash is not loaded before its first key", package.loaded["flash"] == nil)

local plugin = require("lazy.core.config").plugins["flash.nvim"]
H.check("flash is registered with lazy.nvim", plugin ~= nil)
H.check("flash is lazy", plugin ~= nil and plugin.lazy == true)
H.check(
    "flash has no event, cmd or ft trigger (keys only)",
    plugin ~= nil and plugin.event == nil and plugin.cmd == nil and plugin.ft == nil,
    plugin and ("event=" .. tostring(plugin.event) .. " cmd=" .. tostring(plugin.cmd))
)

local source = table.concat(vim.fn.readfile "lua/plugins/flash.lua", "\n")
H.check("the flash spec has no eager trigger in its source", not source:find "event =" and not source:find "ft =")
H.check("every flash key is declared in the spec", source:find "keys = {" ~= nil)

-- ── KEYS BEFORE THE PLUGIN LOADS ─────────────────────────────────
local expected = {
    { mode = "n", lhs = "s", desc = "Flash: jump to a visible match" },
    { mode = "x", lhs = "s", desc = "Flash: jump to a visible match" },
    { mode = "o", lhs = "s", desc = "Flash: jump to a visible match" },
    { mode = "n", lhs = "<leader>j", desc = "Flash: jump to a visible match" },
    { mode = "n", lhs = "S", desc = "Flash: select a Treesitter node" },
    { mode = "o", lhs = "S", desc = "Flash: select a Treesitter node" },
    { mode = "o", lhs = "r", desc = "Flash: remote operator" },
    { mode = "o", lhs = "R", desc = "Flash: Treesitter search" },
    { mode = "x", lhs = "R", desc = "Flash: Treesitter search" },
    { mode = "c", lhs = "<C-s>", desc = "Flash: toggle labels on the command line" },
}

local missing, wrong_desc, string_rhs = {}, {}, {}
for _, entry in ipairs(expected) do
    local km = map(entry.mode, entry.lhs)
    if not km or km.desc == nil then
        missing[#missing + 1] = entry.mode .. " " .. entry.lhs
    else
        if km.desc ~= entry.desc then
            wrong_desc[#wrong_desc + 1] = ("%s %s: %q"):format(entry.mode, entry.lhs, km.desc)
        end
        -- A Lua callback keeps dot-repeat working; `:lua` does not.
        if km.callback == nil then
            string_rhs[#string_rhs + 1] = entry.mode .. " " .. entry.lhs
        end
    end
end
H.check("every flash key has a mapping", #missing == 0, table.concat(missing, ", "))
H.check("every flash mapping has the expected desc", #wrong_desc == 0, table.concat(wrong_desc, " | "))
H.check("flash keys use a Lua function, not a `:lua` string", #string_rhs == 0, table.concat(string_rhs, ", "))

-- ── SURROUND KEEPS THE VISUAL S ──────────────────────────────────
-- nvim-surround defines its mappings when a file is read.
vim.cmd.edit(vim.fn.tempname())
vim.wait(5000, function()
    return package.loaded["nvim-surround"] ~= nil
end)
local visual_s = map("x", "S")
H.check(
    "visual S is still nvim-surround",
    visual_s.rhs == "<Plug>(nvim-surround-visual)",
    tostring(visual_s.rhs) .. " / " .. tostring(visual_s.desc)
)

-- ── LOADING FLASH KEEPS THE CONFIG AND THE KEYS ──────────────────
require("lazy").load { plugins = { "flash.nvim" } }
H.check("flash loads when lazy loads the plugin", package.loaded["flash"] ~= nil)

local ok, config = pcall(function()
    return require("flash.config").get()
end)
H.check("flash exposes its options", ok and type(config) == "table", tostring(config))
if ok and type(config) == "table" then
    H.check("search mode is off: / and ? stay native", config.modes.search.enabled == false)
    H.check("char mode is off: f/t/F/T and ; keep their meaning", config.modes.char.enabled == false)
    H.check("the jump keeps the search highlight", config.jump.nohlsearch == true)
    H.check("the label keeps the default overlay style", config.label.style == "overlay")
    H.check("rainbow labels stay off", config.label.rainbow.enabled == false)
end

local still_there = map("n", "s")
H.check(
    "the flash keys survive the load",
    still_there.desc == "Flash: jump to a visible match",
    tostring(still_there.desc)
)
H.check("visual S is still nvim-surround after flash loads", map("x", "S").rhs == "<Plug>(nvim-surround-visual)")

-- ── THE OTHER PLUGINS KEEP THEIR KEYS ────────────────────────────
local kept = {
    { mode = "n", lhs = "<C-s>", rhs = "<cmd>w<CR>" },
    { mode = "v", lhs = "<leader>rv" },
    { mode = "n", lhs = "<leader>mj" },
    { mode = "n", lhs = "<leader>mk" },
}
local broken = {}
for _, entry in ipairs(kept) do
    local km = map(entry.mode, entry.lhs)
    if not km or km.desc == nil then
        broken[#broken + 1] = entry.mode .. " " .. entry.lhs
    elseif entry.rhs and km.rhs:lower() ~= entry.rhs:lower() then
        broken[#broken + 1] = ("%s %s -> %q"):format(entry.mode, entry.lhs, km.rhs)
    end
end
H.check("the existing keys keep their owner and desc", #broken == 0, table.concat(broken, ", "))

-- `;` repeats the last f/t/F/T search, so the config must leave it alone.
H.check("`;` keeps its native meaning", vim.tbl_isempty(map("n", ";")))

local native = { { "n", "f" }, { "n", "t" }, { "n", "F" }, { "n", "T" }, { "n", "," } }
local stolen = {}
for _, entry in ipairs(native) do
    local km = map(entry[1], entry[2])
    if km and km.desc and km.desc:find "Flash" then
        stolen[#stolen + 1] = entry[1] .. " " .. entry[2]
    end
end
H.check("flash does not take f/F/t/T or `,`", #stolen == 0, table.concat(stolen, ", "))

H.finish()
