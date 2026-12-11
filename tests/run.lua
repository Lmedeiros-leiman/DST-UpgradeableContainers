-- Tests outside the game: lua5.1 tests/run.lua (from the mod root).
package.path = "scripts/?.lua;" .. package.path

local failures, count = 0, 0
local function test(name, fn)
    count = count + 1
    local ok, err = pcall(fn)
    if not ok then
        failures = failures + 1
        print("FAIL " .. name .. ": " .. tostring(err))
    end
end
local function eq(actual, expected, what)
    if actual ~= expected then
        error((what or "value") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
    end
end
local function near(actual, expected, what)
    if math.abs(actual - expected) > 1e-6 then
        error((what or "value") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
    end
end
local function same(actual, expected, what)
    for k, v in pairs(expected) do
        eq(actual[k], v, (what or "table") .. "[" .. tostring(k) .. "]")
    end
    for k, v in pairs(actual) do
        eq(expected[k], v, (what or "table") .. "[" .. tostring(k) .. "] (unexpected)")
    end
end
local function const(x)
    return function() return x end
end

local R = require("upgradeablecontainers/rules")
local D = R.DEFS

-- Slots each step needs -----------------------------------------------------------

test("chest ring 3x3 needs the 8 border slots, not the center", function()
    same(R.required(D.treasurechest, "ring", 3, 3),
        { [1] = "boards", [2] = "boards", [3] = "boards", [4] = "boards", [6] = "boards", [7] = "boards", [8] = "boards", [9] = "boards" })
end)

test("ice box ring 3x3: gears on top, blue gem in the center, cut stone elsewhere", function()
    same(R.required(D.icebox, "ring", 3, 3),
        { [1] = "gears", [2] = "gears", [3] = "gears", [4] = "cutstone", [5] = "bluegem", [6] = "cutstone", [7] = "cutstone", [8] = "cutstone", [9] = "cutstone" })
end)

test("ice box ring 5x5 cost", function()
    same(R.cost(D.icebox, "ring", 5, 5), { gears = 5, bluegem = 1, cutstone = 11 })
    eq(R.required(D.icebox, "ring", 5, 5)[13], "bluegem", "center slot")
end)

test("salt box ring 3x3 cost", function()
    same(R.cost(D.saltbox, "ring", 3, 3), { saltrock = 8, bluegem = 1 })
end)

test("scaled chest and fishbin ring cost their border", function()
    same(R.cost(D.dragonflychest, "ring", 3, 4), { boards = 10 })
    same(R.cost(D.fish_box, "ring", 5, 4), { rope = 14 })
end)

test("even grid center rounds up", function()
    local r, c = R.center(4, 4)
    eq(r, 2, "row")
    eq(c, 2, "col")
end)

test("ice box column: gear first, cut stone after", function()
    same(R.required(D.icebox, "col", 3, 3), { [3] = "gears", [6] = "cutstone", [9] = "cutstone" })
end)

test("salt box row: blue gem first, salt after", function()
    same(R.required(D.saltbox, "row", 3, 3), { [7] = "bluegem", [8] = "saltrock", [9] = "saltrock" })
end)

test("chest to 9x9 costs 48 boards in upgrades", function()
    same(R.total_cost(D.treasurechest, { "ring", "ring", "ring" }), { boards = 48 })
end)

test("packs need page 1 full of their material", function()
    local need = R.required(D.krampus_sack, "page")
    for i = 1, 14 do
        eq(need[i], "rope", "slot " .. i)
    end
    eq(need[15], nil, "slot 15")
    same(R.total_cost(D.piggyback, { "page", "page" }), { pigskin = 24 })
end)

-- Sizes and limits --------------------------------------------------------------------

test("size follows steps", function()
    local c, r = R.size(D.treasurechest, { "ring", "col", "row", "row" })
    eq(c, 6, "cols")
    eq(r, 7, "rows")
    eq(R.size(D.backpack, { "page", "page" }), 3, "pages")
end)

test("limits per side", function()
    eq(R.fits(D.treasurechest, "ring", 7, 7, 6), true, "7x7 to 9x9")
    eq(R.fits(D.treasurechest, "ring", 9, 9, 6), false, "past 9x9")
    eq(R.fits(D.treasurechest, "ring", 8, 3, 6), false, "ring would pass the width")
    eq(R.fits(D.treasurechest, "col", 8, 3, 6), true, "col to 9")
    eq(R.fits(D.treasurechest, "row", 3, 9, 6), false, "row past 9")
    eq(R.fits(D.treasurechest, "ring", 3, 3, 2), true, "5x5 max")
    eq(R.fits(D.treasurechest, "ring", 5, 5, 2), false, "past 5x5 max")
    eq(R.fits(D.backpack, "page", 9, nil, 6, 10), true, "page 10")
    eq(R.fits(D.backpack, "page", 10, nil, 6, 10), false, "page 11")
end)

local function grid_with(cols, rows, fill)
    return function(slot)
        return fill[slot]
    end
end

test("find_upgrade ring", function()
    local full = R.required(D.treasurechest, "ring", 3, 3)
    eq(R.find_upgrade(D.treasurechest, "ring", 3, 3, 6, 10, grid_with(3, 3, full)), "ring", "full border")
    full[4] = "log"
    eq(R.find_upgrade(D.treasurechest, "ring", 3, 3, 6, 10, grid_with(3, 3, full)), nil, "one wrong")
    local at_max = R.required(D.treasurechest, "ring", 9, 9)
    eq(R.find_upgrade(D.treasurechest, "ring", 9, 9, 6, 10, grid_with(9, 9, at_max)), nil, "at max")
end)

test("find_upgrade both: ring first, then column, then row", function()
    local ring = R.required(D.treasurechest, "ring", 3, 3)
    eq(R.find_upgrade(D.treasurechest, "both", 3, 3, 6, 10, grid_with(3, 3, ring)), "ring", "ring")
    local colrow = { [3] = "boards", [6] = "boards", [7] = "boards", [8] = "boards", [9] = "boards" }
    eq(R.find_upgrade(D.treasurechest, "both", 3, 3, 6, 10, grid_with(3, 3, colrow)), "col", "col over row")
    local row = { [7] = "boards", [8] = "boards", [9] = "boards" }
    eq(R.find_upgrade(D.treasurechest, "both", 3, 3, 6, 10, grid_with(3, 3, row)), "row", "row")
    eq(R.find_upgrade(D.treasurechest, "rowcol", 3, 3, 6, 10, grid_with(3, 3, ring)), "col", "rowcol ignores rings")
    eq(R.find_upgrade(D.treasurechest, "ring", 3, 3, 6, 10, grid_with(3, 3, row)), nil, "ring mode ignores rows")
end)

test("find_upgrade page respects max pages", function()
    local full = R.required(D.backpack, "page")
    eq(R.find_upgrade(D.backpack, "ring", 1, nil, 6, 10, grid_with(0, 0, full)), "page", "page 2")
    eq(R.find_upgrade(D.backpack, "ring", 10, nil, 6, 10, grid_with(0, 0, full)), nil, "at 10")
    eq(R.find_upgrade(D.backpack, "ring", 2, nil, 6, 2, grid_with(0, 0, full)), nil, "max 2")
end)

test("remap keeps items in place relative to each other", function()
    eq(R.remap("ring", 3, 5), 13, "3x3 center to 5x5 center")
    eq(R.remap("ring", 3, 1), 7, "corner")
    eq(R.remap("ring", 3, 9), 19, "last")
    eq(R.remap("col", 3, 4), 5, "row 2 col 1 in a 4-wide grid")
    eq(R.remap("col", 3, 3), 3, "row 1 col 3")
    eq(R.remap("row", 3, 9), 9, "row growth keeps slots")
end)

test("every reachable size fits MAX_SLOTS", function()
    local most = 0
    for _, def in pairs(D) do
        local n = def.kind == "pack" and def.n * R.MAX_PAGES or (def.cols + 6) * (def.rows + 6)
        most = math.max(most, n)
    end
    eq(most <= R.MAX_SLOTS, true, "max " .. most)
    eq(R.MAX_SLOTS, 140, "Krampus Sack, 10 pages")
end)

-- Refunds --------------------------------------------------------------------------

test("decay steps down to half", function()
    near(R.decay(1), 1)
    near(R.decay(2), 0.9375)
    near(R.decay(9), 0.5)
    near(R.decay(12), 0.5)
end)

test("random rounding", function()
    eq(R.round(4.3, const(0.29)), 5, "under the fraction")
    eq(R.round(4.3, const(0.31)), 4, "over the fraction")
    eq(R.round(4, const(0)), 4, "whole")
end)

local NINE = { "ring", "ring", "ring" }

test("9x9 chest, staff", function()
    same(R.refund(D.treasurechest, NINE, 1, 0.8, 0.25, const(0.5)), { boards = 35, log = 13 })
end)

test("9x9 chest, hammer", function()
    same(R.refund(D.treasurechest, NINE, 1, 0.5, 0.25, const(0.5)), { boards = 22, log = 26 })
end)

test("9x9 chest, fire", function()
    same(R.refund(D.treasurechest, NINE, 1, 0.2, 0.10, const(0.5)), { boards = 9, log = 16 })
end)

test("hammer inside returns only the last ring", function()
    -- 24 boards at 50% * 0.875 = 10.5, rounded down by rng 0.5; 14 lost give 14 logs.
    same(R.refund(D.treasurechest, NINE, 3, 0.5, 0.25, const(0.5)), { boards = 10, log = 14 })
end)

test("ice box ring refund rounds single items", function()
    same(R.refund(D.icebox, { "ring" }, 1, 0.8, 0.25, const(0.5)), { gears = 2, bluegem = 1, cutstone = 4, rocks = 1 })
    same(R.refund(D.icebox, { "ring" }, 1, 0.8, 0.25, const(0.9)), { gears = 2, cutstone = 4 })
end)

test("no raw return when off", function()
    same(R.refund(D.treasurechest, NINE, 1, 0.5, 0, const(0.5)), { boards = 22 })
end)

test("doodads come back as gold and cut stone", function()
    -- 8 doodads at 50%: 4 back, 4 lost; 25% of 2 gold and 1 cut stone each.
    same(R.refund(D.icepack, { "page" }, 1, 0.5, 0.25, const(0.5)), { transistor = 4, goldnugget = 2, cutstone = 1 })
end)

test("refund never exceeds cost", function()
    same(R.refund(D.treasurechest, { "ring" }, 1, 1, 0.5, const(0)), { boards = 8 })
end)

test("nothing for no steps", function()
    same(R.refund(D.treasurechest, {}, 1, 0.8, 0.25, const(0.5)), {})
end)

-- Layout --------------------------------------------------------------------------

test("base-size grid matches vanilla chest", function()
    local g = R.grid(D.treasurechest, 3, 3, 200)
    near(g.spacing, 80)
    near(g.positions[1].x, -80, "x1")
    near(g.positions[1].y, 80, "y1")
    near(g.positions[9].x, 80, "x9")
    near(g.positions[9].y, -80, "y9")
    near(g.y, 200, "pos.y")
    near(g.bg_x, 1, "bg")
end)

test("9x9 chest shrinks to fit, top edge stays", function()
    local g = R.grid(D.treasurechest, 9, 9, 200)
    near(g.spacing, 600 / 9)
    near(g.scale, 600 / 9 / 80)
    near(g.y, 272 - 0.6 * 300, "pos.y")
    eq(#g.positions, 81, "slots")
end)

test("fishbin 11x10", function()
    local g = R.grid(D.fish_box, 11, 10, 220)
    near(g.spacing, 60)
    near(g.positions[1].x, -300, "left")
end)

test("page slots", function()
    eq(R.page_slot(14, 1, 1), 1)
    eq(R.page_slot(14, 3, 2), 30)
    eq(R.clamp_page(0, 5), 1)
    eq(R.clamp_page(7, 5), 5)
    eq(R.clamp_page(nil, 5), 1)
end)

test("controller turns pages only past the ends of the row", function()
    eq(R.page_turn(8, 8, 1, 1, 3), 2, "right at the last slot")
    eq(R.page_turn(8, 8, 1, 3, 3), nil, "right on the last page")
    eq(R.page_turn(1, 8, -1, 2, 3), 1, "left at the first slot")
    eq(R.page_turn(1, 8, -1, 1, 3), nil, "left on page 1")
    eq(R.page_turn(4, 8, 1, 1, 3), nil, "middle of the row")
    eq(R.page_turn(8, 8, 0, 1, 3), nil, "up or down")
end)

test("backpack speed: 10% then 4% per page, piggyback from 0.9 by 2%", function()
    near(R.pack_speed(1, 0, 0.10, 0.04), 1, "no pages")
    near(R.pack_speed(1, 1, 0.10, 0.04), 0.90, "2 pages")
    near(R.pack_speed(1, 5, 0.10, 0.04), 0.74, "6 pages")
    near(R.pack_speed(1, 9, 0.10, 0.04), 0.58, "10 pages")
    near(R.pack_speed(0.9, 0, 0.02, 0.02), 0.9, "piggyback base")
    near(R.pack_speed(0.9, 1, 0.02, 0.02), 0.88, "piggyback 2 pages")
    near(R.pack_speed(0.9, 9, 0.02, 0.02), 0.72, "piggyback 10 pages")
    near(R.pack_speed(1, 9, 0, 0), 1, "off")
    near(R.pack_speed(1, 30, 0.10, 0.10), 0.15, "floor: carrying a statue")
    eq(R.feels_heavy(1, 0.82, 0.20), false, "18% slower: quiet")
    eq(R.feels_heavy(1, 0.78, 0.20), true, "22% slower: complains")
    eq(R.feels_heavy(1, 0.80, 0.20), true, "piggyback at 6 pages: 20% slower than walking free")
    eq(R.feels_heavy(1, 0.80, 0.20), true, "exactly 20%")
    eq(R.feels_heavy(1, 0.15, 0), false, "off")
    for k = 0, 9 do
        local v = R.pack_speed(1, k, 0.10, 0.06)
        eq(math.abs(v * 100 - math.floor(v * 100 + 0.5)) < 1e-6, true, "two decimals at " .. k)
    end
end)

test("every language has the same number of spoken lines", function()
    local S = require("upgradeablecontainers/strings")
    for _, list in ipairs({ "HEAVY", "WORTOX" }) do
        for lang, t in pairs(S) do
            eq(#t[list], #S.en[list], lang .. " " .. list)
        end
    end
end)

-- Widget params -------------------------------------------------------------------

Vector3 = function(x, y, z) return { x = x, y = y, z = z } end
local function slots(n)
    local t = {}
    for i = 1, n do t[i] = Vector3(0, 0, 0) end
    return t
end
local chestparams = { widget = { slotpos = slots(9), pos = Vector3(0, 200, 0), side_align_tip = 160 }, type = "chest" }
package.loaded["containers"] = {
    params = {
        treasurechest = chestparams,
        backpack = { widget = { slotpos = slots(8), pos = Vector3(-5, -80, 0) }, issidewidget = true, type = "pack" },
    },
}
local W = require("upgradeablecontainers/widgets")

test("widget params", function()
    eq(W.params("treasurechest", 0, 0), nil, "base size uses vanilla")
    eq(W.params("backpack", 1, 0), nil, "one page uses vanilla")
    local p = W.params("treasurechest", 2, 2)
    eq(#p.widget.slotpos, 25, "5x5 slots")
    eq(p.widget.numslots, nil, "numslots from slotpos")
    eq(p.type, "chest", "keeps other params")
    eq(#chestparams.widget.slotpos, 9, "vanilla params untouched")
    eq(W.params("treasurechest", 2, 2), p, "cached")
    local b = W.params("backpack", 3, 0)
    eq(b.widget.numslots, 24, "3 pages")
    eq(#b.widget.slotpos, 8, "one page on view")
end)

print(string.format("%d tests, %d failed", count, failures))
os.exit(failures == 0 and 0 or 1)
