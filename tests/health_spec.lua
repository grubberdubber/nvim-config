-- The health module must not break `:checkhealth`, and it must cover the
-- external tools the config actually calls.
local H = dofile "tests/helpers.lua"

local health = require "config.health"
H.check("health module exposes check()", type(health.check) == "function")

local ok, err = pcall(health.check)
H.check("check() runs outside :checkhealth without error", ok, tostring(err))

local source = table.concat(vim.fn.readfile "lua/config/health.lua", "\n")
for _, command in ipairs { "rg", "fd", "git", "node", "lazygit", "hurl", "jq", "stylua", "arduino-cli" } do
    H.check("health lists " .. command, source:find('"' .. command .. '"', 1, true) ~= nil)
end

H.finish()
