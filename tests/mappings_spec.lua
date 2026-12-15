-- Guards two failure modes found by hand: a key that silently loses its
-- mapping to a later definition, and a mapping registered without `desc`
-- (invisible label in which-key and in the keymap picker).
local H = dofile "tests/helpers.lua"

-- init.lua loads lua/mappings.lua from a scheduled callback, so the suite must
-- wait for it before reading the key map.
vim.wait(5000, function()
    return package.loaded.mappings ~= nil
end)

local MODES = { "n", "v", "x", "s", "o", "i", "t", "c" }

-- Mappings that ship with NvChad or with a plugin and have no description.
-- Keyed by mode and by the terminal codes of the left-hand side, so the test
-- does not depend on how the leader is written.
local NODESC_ALLOWED = {
    "i|<Left>",
    "i|<Right>",
    'n|"',
    "n|'",
    "n|,",
    "n|<C-O>",
    "n|<C-W>",
    "n|<Space>",
    "n|<Tab>",
    "n|`",
    "n|c",
    "n|g",
    "n|v",
}

local function termcodes(lhs)
    return vim.api.nvim_replace_termcodes(lhs, true, true, true)
end

local ALLOWED = {}
for _, entry in ipairs(NODESC_ALLOWED) do
    local mode, lhs = entry:match "^(.-)|(.*)$"
    ALLOWED[mode .. "|" .. termcodes(lhs)] = true
end

local function live_keymaps()
    local live = {}
    for _, mode in ipairs(MODES) do
        for _, km in ipairs(vim.api.nvim_get_keymap(mode)) do
            live[mode .. "|" .. termcodes(km.lhs)] = km
        end
    end
    return live
end

-- ── SOURCE PARSER ────────────────────────────────────────────────
-- Reads the `map(mode, lhs, ...)` calls of lua/mappings.lua. A left-hand side
-- computed at runtime (a loop variable) is reported as unparsed, not skipped
-- silently.
local function split_statements(text)
    local out = {}
    local pos = 1
    while true do
        local s = text:find("%f[%w_]map%(", pos)
        if not s then
            return out
        end
        local depth, i = 0, s + 3
        while i <= #text do
            local ch = text:sub(i, i)
            if ch == "(" then
                depth = depth + 1
            elseif ch == ")" then
                depth = depth - 1
                if depth == 0 then
                    break
                end
            end
            i = i + 1
        end
        table.insert(out, text:sub(s, i))
        pos = i + 1
    end
end

local function quoted(chunk)
    return chunk and chunk:match '^"(.*)"$'
end

local function parse_statement(stmt)
    local body = stmt:gsub("^map%(", ""):gsub("^%s+", "")
    local mode_arg, rest
    if body:match '^%b""' then
        mode_arg, rest = body:match '^(%b"")(.*)$'
    else
        mode_arg, rest = body:match "^(%b{})(.*)$"
        if not mode_arg then
            return nil
        end
    end

    local modes = {}
    for m in mode_arg:gmatch '"([^"]*)"' do
        modes[#modes + 1] = m
    end
    if #modes == 0 then
        return nil
    end

    local lhs_literal, after = rest:match '^%s*,%s*(%b"")(.*)$'
    -- A left-hand side built by concatenation ("<leader>wt" .. key) is not a
    -- mapping on its own.
    if not lhs_literal or after:match "^%s*%.%." then
        return nil
    end

    local desc = stmt:match 'desc%s*=%s*(%b"")'
    return { modes = modes, lhs = quoted(lhs_literal), desc = quoted(desc) }
end

local function source_mappings()
    local text = table.concat(vim.fn.readfile "lua/mappings.lua", "\n")
    local total = 0
    for _ in text:gmatch "%f[%w_]map%(" do
        total = total + 1
    end
    local parsed, unparsed, seen = {}, {}, {}
    local duplicates = {}
    for _, stmt in ipairs(split_statements(text)) do
        local entry = parse_statement(stmt)
        if not entry then
            unparsed[#unparsed + 1] = stmt:sub(1, 60):gsub("\n.*", " …")
        else
            for _, mode in ipairs(entry.modes) do
                parsed[#parsed + 1] = { mode = mode, lhs = entry.lhs, desc = entry.desc }
                local key = mode .. "|" .. termcodes(entry.lhs)
                if seen[key] then
                    duplicates[#duplicates + 1] = mode .. " " .. entry.lhs
                end
                seen[key] = true
            end
        end
    end
    return parsed, unparsed, duplicates, total
end

-- ── CHECKS ───────────────────────────────────────────────────────
local live = live_keymaps()

local missing_desc = {}
for _, mode in ipairs(MODES) do
    for _, km in ipairs(vim.api.nvim_get_keymap(mode)) do
        local desc = km.desc
        if desc == nil or desc == "" then
            local key = mode .. "|" .. termcodes(km.lhs)
            if not ALLOWED[key] then
                missing_desc[#missing_desc + 1] = mode .. " " .. km.lhs
            end
        end
    end
end
table.sort(missing_desc)
H.check(
    "every mapping has a desc (new ones must, NvChad defaults are listed)",
    #missing_desc == 0,
    table.concat(missing_desc, ", ")
)

local parsed, unparsed, duplicates, total = source_mappings()

H.check(
    "source parser reads most map() calls",
    #parsed > 0 and #unparsed * 4 < total,
    ("parsed=%d unparsed=%d total=%d"):format(#parsed, #unparsed, total)
)

table.sort(duplicates)
H.check("no key is mapped twice in mappings.lua", #duplicates == 0, table.concat(duplicates, ", "))

local missing, wrong_desc = {}, {}
for _, entry in ipairs(parsed) do
    local km = live[entry.mode .. "|" .. termcodes(entry.lhs)]
    if not km then
        missing[#missing + 1] = entry.mode .. " " .. entry.lhs
    elseif entry.desc and km.desc ~= entry.desc then
        wrong_desc[#wrong_desc + 1] = ("%s %s: want %q, got %q"):format(
            entry.mode,
            entry.lhs,
            entry.desc,
            tostring(km.desc)
        )
    end
end
table.sort(missing)
table.sort(wrong_desc)

H.check("every mapping declared in mappings.lua is still active", #missing == 0, table.concat(missing, ", "))
H.check("no later definition steals a mapping from mappings.lua", #wrong_desc == 0, table.concat(wrong_desc, " | "))

-- ── HELPER ───────────────────────────────────────────────────────
-- The helper is the guard that keeps a new mapping from reaching the config
-- without a description.
local keymap = require "utils.keymap"
local ok_no_desc = pcall(keymap.map, "n", "<Plug>(no-desc)", "<cmd>echo<CR>", {})
H.check("the helper refuses a mapping without desc", ok_no_desc == false)
local ok_empty_desc = pcall(keymap.map, "n", "<Plug>(empty-desc)", "<cmd>echo<CR>", { desc = "" })
H.check("the helper refuses an empty desc", ok_empty_desc == false)
local ok_with_desc = pcall(keymap.map, "n", "<Plug>(with-desc)", "<cmd>echo<CR>", { desc = "Test: has a desc" })
H.check("the helper accepts a mapping with desc", ok_with_desc == true)
pcall(vim.keymap.del, "n", "<Plug>(with-desc)")

H.finish()
