-- Keeps the startup budget honest. A plugin that loads on start instead of on
-- an event shows up here as a jump in startuptime, which is how aerial slipped
-- in unnoticed.
local H = dofile "tests/helpers.lua"

-- The config alone needs ~35 ms headless. The budget leaves room for a slower
-- machine and still catches a plugin that loads eagerly. Override it with
-- NVIM_STARTUP_BUDGET_MS.
local BUDGET_MS = tonumber(vim.env.NVIM_STARTUP_BUDGET_MS) or 250

-- Plugins allowed to load before the first keystroke. Adding a name here is a
-- conscious decision about startup cost.
local EAGER_ALLOWED = {
    NvChad = true,
    ui = true,
}

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")

-- ── MEASUREMENT ─────────────────────────────────────────────────
-- ShaDa is left out (`-i NONE`): it is not code of this config, and another
-- Neovim holding its lock adds hundreds of milliseconds.
local function time_startup(args, runs)
    local results = {}
    local proc = { code = 0 }
    for _ = 1, runs do
        local log = vim.fn.tempname()
        proc = vim.system(
            vim.list_extend({ "nvim", "--headless", "--startuptime", log, "-i", "NONE" }, args),
            { cwd = root }
        )
            :wait(120000)
        for _, line in ipairs(vim.fn.readfile(log)) do
            local elapsed = line:match "^%s*(%d+%.%d+)%s+%d+%.%d+:%s+%-%-%- NVIM STARTED"
            if elapsed then
                results[#results + 1] = tonumber(elapsed)
            end
        end
    end
    return results, proc
end

local function fastest(results)
    local best = math.huge
    for _, value in ipairs(results) do
        best = math.min(best, value)
    end
    return best
end

local RUNS = 3
local measured, proc = time_startup({ "-u", "init.lua", "-c", "qa" }, RUNS)
H.check("a headless instance starts and exits cleanly", proc.code == 0, proc.stderr and proc.stderr:sub(1, 300))
H.check(("all %d runs report a startuptime total"):format(RUNS), #measured == RUNS, #measured .. " runs")

-- A loaded machine inflates the number beyond anything the config controls, so
-- one bare Neovim is timed too. When even that is slow, the budget is reported
-- and not enforced: a busy laptop must not fail the suite.
local bare = fastest((time_startup({ "-u", "NONE", "-c", "qa" }, 1)))
local total = fastest(measured)
if #measured == RUNS then
    if bare > BUDGET_MS / 2 then
        H.check("startup budget skipped: this machine is busy", true, ("bare Neovim needs %.0f ms"):format(bare))
    else
        H.check(
            ("startup stays under %d ms (fastest of %d: %.0f ms)"):format(BUDGET_MS, RUNS, total),
            total <= BUDGET_MS,
            (vim.inspect(measured):gsub("\n", " "))
        )
    end
end

-- ── NOTHING LOADS BEFORE IT IS NEEDED ───────────────────────────
local eager = {}
for name, plugin in pairs(require("lazy.core.config").plugins) do
    if plugin.lazy == false and not EAGER_ALLOWED[name] then
        eager[#eager + 1] = name
    end
end
table.sort(eager)
H.check("every plugin but the two known ones loads lazily", #eager == 0, table.concat(eager, ", "))

H.finish()
