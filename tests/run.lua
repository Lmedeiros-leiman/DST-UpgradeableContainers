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

test("ice box column: gear first, cut stone after", function()
    same(R.required(D.icebox, "col", 3, 3), { [3] = "gears", [6] = "cutstone", [9] = "cutstone" })
end)

test("salt box row: blue gem first, salt after", function()
    same(R.required(D.saltbox, "row", 3, 3), { [7] = "bluegem", [8] = "saltrock", [9] = "saltrock" })
end)

test("chest to 9x9 costs 48 boards in upgrades", function()
    same(R.total_cost(D.treasurechest, { "ring", "ring", "ring" }), { boards = 48 })
end)

test("packs need every slot full of their material", function()
    local need = R.required(D.krampus_sack, "page", 1)
    for i = 1, 14 do
        eq(need[i], "rope", "slot " .. i)
    end
    eq(need[15], nil, "slot 15")
    need = R.required(D.krampus_sack, "page", 3)
    eq(need[42], "rope", "last slot of page 3")
    eq(need[43], nil, "slot 43")
    same(R.total_cost(D.piggyback, { "page", "page" }), { pigskin = 36 })
    same(R.total_cost(D.backpack, { "page", "page", "page", "page", "page" }), { rope = 120 })
end)

test("option: packs need only page 1", function()
    R.PACK_FILL_ALL = false
    local ok, err = pcall(function()
        eq(R.required(D.krampus_sack, "page", 3)[15], nil, "slot 15")
        same(R.total_cost(D.piggyback, { "page", "page" }), { pigskin = 24 })
    end)
    R.PACK_FILL_ALL = true
    assert(ok, err)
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

local function grid_positions(cols, rows, spacing, ox, oy)
    local out = {}
    ox, oy = ox or 0, oy or 0
    for r = 1, rows do
        for c = 1, cols do
            out[#out + 1] = {
                x = ox + (c - (cols + 1) / 2) * spacing,
                y = oy + ((rows + 1) / 2 - r) * spacing,
            }
        end
    end
    return out
end

local function resolved_grid(positions)
    local grid, reason = R.detect_grid(positions)
    if grid == nil then error(reason) end
    return grid
end

test("detect_grid adopts the five vanilla chest layouts", function()
    local layouts = {
        { name = "treasurechest", cols = 3, rows = 3, spacing = 80 },
        { name = "dragonflychest", cols = 3, rows = 4, spacing = 75 },
        { name = "icebox", cols = 3, rows = 3, spacing = 80 },
        { name = "saltbox", cols = 3, rows = 3, spacing = 80 },
        { name = "fish_box", cols = 5, rows = 4, spacing = 75 },
    }
    for _, layout in ipairs(layouts) do
        local grid = resolved_grid(grid_positions(layout.cols, layout.rows, layout.spacing))
        eq(grid.cols, layout.cols, layout.name .. " cols")
        eq(grid.rows, layout.rows, layout.name .. " rows")
        eq(grid.spacing, layout.spacing, layout.name .. " spacing")
        near(grid.ox, 0, layout.name .. " ox")
        near(grid.oy, 0, layout.name .. " oy")
    end
end)

test("detect_grid accepts one row, one column and offset centers", function()
    local row = resolved_grid(grid_positions(4, 1, 80))
    eq(row.cols, 4, "row cols")
    eq(row.rows, 1, "row rows")
    local column = resolved_grid(grid_positions(1, 4, 75))
    eq(column.cols, 1, "column cols")
    eq(column.rows, 4, "column rows")
    local offset = resolved_grid(grid_positions(2, 3, 75, 25, -15))
    eq(offset.cols, 2, "offset cols")
    eq(offset.rows, 3, "offset rows")
    eq(offset.spacing, 75, "offset spacing")
    eq(offset.ox, 25, "offset ox")
    eq(offset.oy, -15, "offset oy")
end)

test("detect_grid rejects column-major, gaps, unequal spacing and empty input", function()
    local column_major = {
        { x = -40, y = 40 }, { x = -40, y = -40 },
        { x = 40, y = 40 }, { x = 40, y = -40 },
    }
    local gap = grid_positions(2, 2, 80)
    gap[4].x = gap[4].x + 8
    local unequal = grid_positions(2, 2, 80)
    unequal[3].y = unequal[3].y - 10
    for _, positions in ipairs({ column_major, gap, unequal, {} }) do
        local grid, reason = R.detect_grid(positions)
        eq(grid, nil, "unsupported grid")
        eq(type(reason), "string", "reason")
    end
end)

test("resolve adopts real geometry and retains declared vanilla geometry", function()
    local def = { kind = "chest", border = "boards", declared = { cols = 3, rows = 4 } }
    local resolved = assert(R.resolve(def, {
        positions = grid_positions(5, 5, 80), numslots = 25,
    }))
    eq(resolved.cols, 5, "adopted cols")
    eq(resolved.rows, 5, "adopted rows")
    eq(resolved.spacing, 80, "adopted spacing")
    eq(resolved.declared.cols, 3, "declared cols")
    eq(resolved.declared.rows, 4, "declared rows")
    eq(def.cols, nil, "input remains unchanged")
end)

test("resolve reads pack slot counts and applies the Backpack r default", function()
    local resolved = assert(R.resolve({ kind = "pack", material = "rope", full = 0.5 }, {
        positions = grid_positions(2, 3, 75), numslots = 6,
    }))
    eq(resolved.n, 6, "slots per page")
    eq(resolved.r, D.backpack.r, "default r")
    eq(resolved.declared.n, 6, "declared n")
end)

test("resolve works when another mod opts the Backpack out", function()
    local backpack = D.backpack
    D.backpack = nil
    local ok, err = pcall(function()
        local chest = assert(R.resolve({ kind = "chest", border = "boards" }, { positions = grid_positions(3, 3, 80), numslots = 9 }))
        eq(chest.r, nil, "chests carry no curve")
        local pack = assert(R.resolve({ kind = "pack", material = "rope", full = 0.5 }, { positions = grid_positions(2, 3, 75), numslots = 6 }))
        eq(pack.r, R.DEFAULT_R, "default r")
    end)
    D.backpack = backpack
    assert(ok, err)
end)

test("resolve rejects unsupported and malformed layouts", function()
    local chest = { kind = "chest", border = "boards" }
    local pack = { kind = "pack", material = "rope", full = 0.5 }
    local function rejected(def, layout)
        local resolved, reason = R.resolve(def, layout)
        eq(resolved, nil, "unsupported")
        eq(type(reason), "string", "unsupported reason")
    end
    local gap = grid_positions(2, 2, 80)
    gap[4].x = gap[4].x + 5
    rejected(chest, { positions = gap, numslots = 4 })
    rejected(chest, { positions = grid_positions(2, 2, 80), numslots = 4, specific = true })
    rejected(chest, { positions = grid_positions(2, 2, 80), numslots = 4, dynamic = true })
    rejected(chest, { positions = grid_positions(2, 2, 80), numslots = 3 })
    rejected(pack, { positions = {}, numslots = 0 })
    rejected(pack, { positions = {}, numslots = 56 })
    rejected({ kind = "unknown" }, { positions = {}, numslots = 0 })
    rejected({ kind = "chest" }, { positions = grid_positions(2, 2, 80), numslots = 4 })
    rejected({ kind = "pack", full = 0.5 }, { positions = {}, numslots = 2 })
    rejected({ kind = "chest", border = "boards", counts = { boards = "2" } }, { positions = grid_positions(2, 2, 80), numslots = 4 })
    rejected({ kind = "chest", border = "boards", counts = { boards = 0 } }, { positions = grid_positions(2, 2, 80), numslots = 4 })
    rejected({ kind = "chest", border = "boards", later_counts = { boards = 0 } }, { positions = grid_positions(2, 2, 80), numslots = 4 })
    rejected({ kind = "chest", border = "boards", counts = { boards = math.huge } }, { positions = grid_positions(2, 2, 80), numslots = 4 })
    rejected({ kind = "chest", border = "boards", counts = { boards = 1e308 } }, { positions = grid_positions(2, 2, 80), numslots = 4 })
    rejected({ kind = "pack", material = "rope", full = 0 }, { positions = {}, numslots = 2 })
    rejected({ kind = "pack", material = "rope", full = 0.5, r = 0 }, { positions = {}, numslots = 2 })
    rejected(nil, {})
end)

test("rules.materials includes every chest material and the pack material", function()
    same(R.materials({
        kind = "chest", border = "boards", top = "gears", center = "bluegem",
        line_first = "rocks", col_first = "rope", row_first = "cutstone",
    }), { boards = true, gears = true, bluegem = true, rocks = true, rope = true, cutstone = true })
    same(R.materials(D.spicepack), { nitre = true })
end)

test("slot ceiling stops rings at 9x9 and permits the 11x10 fishbin", function()
    local c, r = 5, 5
    eq(R.fits(D.treasurechest, "ring", c, r, 6), true, "5x5 to 7x7")
    c, r = c + 2, r + 2
    eq(R.fits(D.treasurechest, "ring", c, r, 6), true, "7x7 to 9x9")
    c, r = c + 2, r + 2
    eq(R.fits(D.treasurechest, "ring", c, r, 6), false, "121 slots refused")
    c, r = 5, 4
    for _ = 1, 6 do
        eq(R.fits(D.fish_box, "col", c, r, 6), true, "line column step")
        c = c + 1
    end
    for _ = 1, 6 do
        eq(R.fits(D.fish_box, "row", c, r, 6), true, "line row step")
        r = r + 1
    end
    eq(c * r, 110, "largest line layout")
    eq(R.fits(D.fish_box, "row", c, r, 6), false, "over ceiling")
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

test("every chest at the largest size fits MAX_SLOTS", function()
    for name, def in pairs(D) do
        if def.kind == "chest" then
            local n = (def.cols + 6) * (def.rows + 6)
            eq(n <= R.MAX_SLOTS, true, name .. " at " .. n .. " slots")
        end
    end
end)

test("pages under the slot cap: the Krampus Sack rounds up", function()
    eq(R.max_pages(D.backpack, 48), 6, "backpack")
    eq(R.max_pages(D.icepack, 48), 6, "insulated")
    eq(R.max_pages(D.spicepack, 48), 8, "spicepack")
    eq(R.max_pages(D.piggyback, 48), 4, "piggyback")
    eq(R.max_pages(D.krampus_sack, 48), 4, "krampus (56 slots)")
    eq(R.max_pages(D.krampus_sack, 32), 3, "krampus at 32 (42 slots)")
    eq(R.max_pages(D.backpack, 110), 13, "max: backpack 104 slots")
    eq(R.max_pages(D.spicepack, 110), 18, "max: spicepack 108 slots")
    eq(R.max_pages(D.krampus_sack, 110), 7, "max: krampus can't round past 110")
end)

-- Refunds --------------------------------------------------------------------------

test("decay: 15 points per ring or page before, a quarter for lines, floor 0.40", function()
    near(R.decay(0), 1)
    near(R.decay(1), 0.85)
    near(R.decay(2), 0.70)
    near(R.decay(4), 0.40)
    near(R.decay(9), 0.40)
    -- A ring after four columns (7x3, 16 border slots) has depth 1: 16 * 0.85 = 13.6.
    same(R.refund(D.treasurechest, { "col", "col", "col", "col", "ring" }, 5, 1, 0, const(0.99)), { boards = 13 })
end)

test("refund decay off: every upgrade returns the base rate", function()
    -- 48 boards at 50%: 24, no rounding left.
    same(R.refund(D.treasurechest, { "ring", "ring", "ring" }, 1, 0.5, 0, const(0.5), true), { boards = 24 })
end)

local NINE = { "ring", "ring", "ring" }

test("9x9 chest refunds: staff, hammer, fire, raw return off", function()
    -- staff: 8*0.8 + 16*0.8*0.85 + 24*0.8*0.70 = 30.72
    same(R.refund(D.treasurechest, NINE, 1, 0.8, 0.25, const(0.5)), { boards = 31, log = 17 }, "staff")
    -- hammer: 4 + 6.8 + 8.4 = 19.2; 29 lost give 29 logs
    same(R.refund(D.treasurechest, NINE, 1, 0.5, 0.25, const(0.5)), { boards = 19, log = 29 }, "hammer")
    -- fire: 1.6 + 2.72 + 3.36 = 7.68; 40 lost at 10% of 4 logs = 16
    same(R.refund(D.treasurechest, NINE, 1, 0.2, 0.10, const(0.5)), { boards = 8, log = 16 }, "fire")
    same(R.refund(D.treasurechest, NINE, 1, 0.5, 0, const(0.5)), { boards = 19 }, "raw return off")
end)

test("the hammer undo returns only the last ring", function()
    -- 24 boards at 50% * 0.70 = 8.4; 16 lost give 16 logs.
    same(R.refund(D.treasurechest, NINE, 3, 0.5, 0.25, const(0.5)), { boards = 8, log = 16 })
end)

test("ice box ring refund rounds single items", function()
    same(R.refund(D.icebox, { "ring" }, 1, 0.8, 0.25, const(0.5)), { gears = 2, bluegem = 1, cutstone = 4, rocks = 1 })
    same(R.refund(D.icebox, { "ring" }, 1, 0.8, 0.25, const(0.9)), { gears = 2, cutstone = 4 })
end)

test("doodads come back as gold and cut stone", function()
    -- 8 doodads at 50%: 4 back, 4 lost; 25% of 2 gold and 1 cut stone each.
    same(R.refund(D.icepack, { "page" }, 1, 0.5, 0.25, const(0.5)), { transistor = 4, goldnugget = 2, cutstone = 1 })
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

test("grid base offsets keep zero-offset geometry and shift an adopted grid", function()
    local zero = R.grid(D.treasurechest, 5, 4, 200, 0, 0)
    local old = R.grid(D.treasurechest, 5, 4, 200)
    eq(zero.spacing, old.spacing, "spacing")
    eq(zero.scale, old.scale, "scale")
    eq(zero.y, old.y, "panel y")
    eq(zero.positions[1].x, old.positions[1].x, "first x")
    eq(zero.positions[1].y, old.positions[1].y, "first y")
    local def = { kind = "chest", cols = 2, rows = 3, spacing = 75, ox = 25, oy = -15 }
    local shifted = R.grid(def, 4, 5, 200)
    near(shifted.positions[1].x, -87.5, "offset first x")
    near(shifted.positions[1].y, 135, "offset first y")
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

test("backpack weight: first pages cost the most, per-pack curves", function()
    local function speeds(def, base, pages)
        local out = {}
        for k = 0, pages - 1 do out[#out + 1] = R.pack_speed(def, base, k, 1) end
        return table.concat(out, " ")
    end
    eq(speeds(D.backpack, 1, 6), "1 0.86 0.76 0.69 0.63 0.6", "backpack")
    eq(speeds(D.spicepack, 1, 8), "1 0.88 0.79 0.72 0.66 0.62 0.58 0.55", "spicepack")
    eq(speeds(D.piggyback, 0.9, 4), "0.9 0.81 0.76 0.72", "piggyback")
    eq(speeds(D.krampus_sack, 1, 4), "1 0.83 0.73 0.65", "krampus: 56 slots")
    eq(speeds(D.backpack, 1, 13):sub(23), "0.6 0.55 0.48 0.41 0.34 0.25 0.16 0.15", "past 48 slots each page weighs more, down to fixed")
    near(R.pack_speed(D.backpack, 1, 5, 0), 1, "off")
    near(R.pack_speed(D.backpack, 1, 1, 0.5), 0.93, "light: half the drop")
    near(R.pack_speed(D.backpack, 1, 5, 20), 0.15, "floor: carrying a statue")
    for _, scale in ipairs({ 0.5, 1, 1.3 }) do
        for k = 0, 9 do
            local v = R.pack_speed(D.spicepack, 1, k, scale)
            eq(math.abs(v * 100 - math.floor(v * 100 + 0.5)) < 1e-6, true, "two decimals at " .. k)
        end
    end
    eq(R.feels_heavy(1, 0.82, 0.20), false, "18% slower: quiet")
    eq(R.feels_heavy(1, 0.76, 0.20), true, "24% slower: complains")
    eq(R.feels_heavy(1, 0.80, 0.20), true, "exactly 20%")
    eq(R.feels_heavy(1, 0.15, 0), false, "off")
end)

test("craters: packs that cut the speed to about half", function()
    local function first(def, base, scale) -- pages it takes, or nil within 110 slots
        for k = 1, R.max_pages(def, 110) - 1 do
            if R.crater(R.pack_speed(def, base, k, scale)) then return k + 1 end
        end
    end
    eq(first(D.backpack, 1, 1), 8, "backpack, normal: 64 slots")
    eq(first(D.spicepack, 1, 1), 9, "chef pouch, normal: 54 slots")
    eq(first(D.backpack, 1, 1.3), 5, "backpack, heavy: 40 slots")
    eq(first(D.krampus_sack, 1, 1), 6, "krampus, normal: 84 slots")
    eq(first(D.piggyback, 0.9, 1.3), 6, "piggyback, heavy: 72 slots")
    eq(first(D.backpack, 1, 0.5), nil, "backpack, light: never")
    eq(first(D.spicepack, 1, 0.5), 18, "chef pouch, light: 108 slots")
    eq(first(D.backpack, 1, 0), nil, "no slowdown")
    local function at(speed)
        local size, every = R.crater(speed)
        return string.format("%.2f %d", size, every)
    end
    eq(at(0.52), "0.35 35", "lightest")
    eq(at(0.36), "0.50 25", "heavier: bigger, more often")
    eq(at(0.20), "0.65 15", "heaviest")
    eq(at(0.15), "0.65 15", "no more past that")
end)

test("page weight uses external speed while riding and mighty carry a share", function()
    near(R.weight_multiplier(1, 0.60, "riding", 0.5, 0.25), 0.71, "riding, half: more for the weight")
    near(R.weight_multiplier(1, 0.86, "riding", 0.5, 0.25), 0.92, "riding, a light pack: about half")
    near(R.weight_multiplier(1, 0.15, "riding", 0.5, 0.25), 0, "riding, the heaviest: it won't budge")
    near(R.weight_multiplier(1, 0.34, "riding", 0.5, 0.25), 0.41, "riding, heavy: it still walks")
    near(R.weight_multiplier(1, 0.15, "mighty", 0.5, 0.25), 0.15, "mighty, the heaviest: all of it, still walking")
    near(R.weight_multiplier(1, 0.15, "riding", 0, 0.25), 1, "riding, option none")
    near(R.weight_multiplier(0.9, 0.15, "riding", 0.5, 0.25), 0, "riding, the heaviest piggyback: it won't budge")
    near(R.weight_multiplier(1, 0.60, "mighty", 0.5, 0.25), 0.71, "mighty, half")
    near(R.weight_multiplier(1, 0.60, "mighty", 0, 0.25), 1, "option none")
    near(R.weight_multiplier(0.9, 0.72, "mighty", 0.5, 0.25), 0.88, "piggyback: its vanilla 0.9 stays bypassed")
    near(R.weight_multiplier(1, 0.60, "wimpy", 0.5, 0.25), 0.90, "wimpy: 25% more")
    near(R.weight_multiplier(1, 0.60, "normal", 0.5, 0.25), 1, "normal walking: the pack's own speed carries it")
    near(R.weight_multiplier(1, 1, "riding", 0.5, 0.25), 1, "no pages")
end)

test("Wortox's hop penalty: vanilla speed over speed now, cut past 1.5", function()
    near(R.hop_penalty(1, 0.76), 1 / 0.76, "backpack, 2 pages")
    eq(R.hop_penalty(1, 0.69) <= R.HOP_LIMIT, true, "3 pages: still hops")
    eq(R.hop_penalty(1, 0.63) > R.HOP_LIMIT, true, "4 pages: no hop")
    near(R.hop_penalty(0.9, 0.72), 1.25, "piggyback from its vanilla 0.9")
    eq(R.hop_penalty(0.9, 0.9), 1, "piggyback without pages")
    eq(R.hop_penalty(1, 1), 1, "weight off")
end)

test("exploring: the weight counts 1.5x unexplored, falls fast to 0.1x", function()
    local p = 1 / 0.76
    near(R.explored_penalty(p, 0), 1 + (p - 1) * 1.5, "nothing explored")
    near(R.explored_penalty(p, 1), 1 + (p - 1) * 0.1, "whole map")
    near(R.explored_penalty(p, 0.5), 1 + (p - 1) * 0.45, "half: most of the drop already")
    near(R.explored_penalty(1, 1), 1, "no weight")
    near(R.explored_penalty(p, 2), R.explored_penalty(p, 1), "clamped")
end)

test("salt box doubles its salt after the first ring; scaled chest with a scale in the center", function()
    local defs = { saltbox = {}, dragonflychest = {} }
    for k, v in pairs(D.saltbox) do defs.saltbox[k] = v end
    for k, v in pairs(D.dragonflychest) do defs.dragonflychest[k] = v end
    R.salt_doubles_later(defs)
    R.scale_in_center(defs)
    same(R.cost(defs.saltbox, "ring", 3, 3), { saltrock = 8, bluegem = 1 }, "to 5x5")
    same(R.cost(defs.saltbox, "ring", 5, 5), { saltrock = 32, bluegem = 1 }, "to 7x7")
    same(R.total_cost(defs.saltbox, { "ring", "ring", "ring" }), { saltrock = 88, bluegem = 3 })
    -- columns and rows: 1 each until the grid is 2 longer in one direction
    same(R.cost(defs.saltbox, "col", 4, 4), { saltrock = 3, bluegem = 1 }, "to 5 wide")
    same(R.cost(defs.saltbox, "row", 5, 3), { saltrock = 8, bluegem = 1 }, "already 5 wide")
    -- each refund goes by what its own step cost
    local none = function() return 0.99 end
    same(R.refund(defs.saltbox, { "ring" }, 1, 1, 0, none, true), { saltrock = 8, bluegem = 1 }, "undo 5x5")
    same(R.refund(defs.saltbox, { "ring", "ring" }, 2, 1, 0, none, true), { saltrock = 32, bluegem = 1 }, "undo 7x7")
    same(R.cost(defs.dragonflychest, "ring", 3, 4), { boards = 10, dragon_scales = 1 })
    eq(R.required(defs.dragonflychest, "ring", 3, 4)[5], "dragon_scales", "center of 3x4")
    eq(R.required(defs.dragonflychest, "row", 3, 4)[10], "dragon_scales", "row first slot")
    eq(R.required(defs.dragonflychest, "col", 3, 4)[3], "boards", "column first slot stays boards")
    eq(R.find_upgrade(defs.saltbox, "ring", 3, 3, 6, nil, function(slot) return R.required(defs.saltbox, "ring", 3, 3)[slot] end), "ring", "1 salt per slot to 5x5")
    -- past 5x5, one salt in a slot is not enough
    local need = R.required(defs.saltbox, "ring", 5, 5)
    local function at(n) return function(slot) return need[slot], need[slot] == "saltrock" and n or 1 end end
    eq(R.find_upgrade(defs.saltbox, "ring", 5, 5, 6, nil, at(1)), nil, "1 salt per slot")
    eq(R.find_upgrade(defs.saltbox, "ring", 5, 5, 6, nil, at(2)), "ring", "2 salt per slot")
end)

test("hints: the next upgrade's slots, nothing at the limit", function()
    same(R.hint(D.treasurechest, "ring", 3, 3, 6), R.required(D.treasurechest, "ring", 3, 3), "ring")
    eq(R.hint(D.treasurechest, "ring", 9, 9, 6), nil, "at 9x9")
    local h = R.hint(D.treasurechest, "rowcol", 3, 3, 6)
    eq(h[3] and h[7] and h[9] and true, true, "right column and bottom row")
    eq(h[1], nil, "not the top left")
    local both = R.hint(D.treasurechest, "both", 3, 3, 6)
    eq(both[1], "boards", "both: the ring while it fits")
    local late = R.hint(D.treasurechest, "both", 9, 8, 6)
    eq(late ~= nil and late[9 * 8] ~= nil, true, "both: a row once rings stop fitting")
    same(R.hint(D.backpack, "ring", 1, nil, 6, 6), R.required(D.backpack, "page", 1), "page 1")
    eq(R.hint(D.backpack, "ring", 2, nil, 6, 6)[16], "rope", "every page")
    eq(R.hint(D.backpack, "ring", 6, nil, 6, 6), nil, "at the cap")
end)

test("every language has the same keys and number of spoken lines", function()
    local S = require("upgradeablecontainers/strings")
    for lang, t in pairs(S) do
        for _, lists in ipairs({ "HEAVY", "KIT" }) do
            for key, list in pairs(S.en[lists]) do
                eq(t[lists][key] ~= nil and #t[lists][key], #list, lang .. " " .. lists .. "." .. key)
            end
            for key in pairs(t[lists]) do
                eq(S.en[lists][key] ~= nil, true, lang .. " " .. lists .. "." .. key .. " exists in en")
            end
        end
        for key in pairs(S.en.HEAVY) do
            eq(S.en.KIT[key] ~= nil, true, "KIT has HEAVY's key " .. key)
        end
        eq(#t.WORTOX, #S.en.WORTOX, lang .. " WORTOX")
        eq(#t.MOUNT, #S.en.MOUNT, lang .. " MOUNT")
    end
    eq(#S.en.HEAVY.WILSON, 3, "three lines per character")
    eq(S.en.HEAVY.WES[1], "", "Wes mimes")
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
    local base = W.params("treasurechest", 0, 0)
    eq(#base.widget.slotpos, 9, "active base data")
    eq(base.widget == chestparams.widget, false, "base widget is copied")
    local packbase = W.params("backpack", 0, 0)
    eq(packbase.widget.numslots, 8, "base pack data")
    local p = W.params("treasurechest", 5, 5)
    eq(#p.widget.slotpos, 25, "5x5 slots")
    eq(p.widget.numslots, nil, "numslots from slotpos")
    eq(p.type, "chest", "keeps other params")
    eq(#chestparams.widget.slotpos, 9, "vanilla params untouched")
    local b = W.params("backpack", 3, 0)
    eq(b.widget.numslots, 24, "3 pages")
    eq(#b.widget.slotpos, 8, "one page on view")
end)

-- Controller page buttons (stub widgets) --------------------------------------------

local function fakewidget()
    local w = { shown = true }
    w.image = { SetTint = function(self, r, g, b, a) self.alpha = a end }
    function w:AddChild(c) return c end
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:SetString(t) self.text = t end
    return setmetatable(w, { __index = function() return function() end end })
end
for _, name in ipairs({ "image", "imagebutton", "itemtile", "text", "widget" }) do
    package.preload["widgets/" .. name] = function() return fakewidget end
end
DEFAULTFONT, NUMBERFONT = "d", "n"
CONTROL_ROTATE_LEFT, CONTROL_ROTATE_RIGHT, CONTROL_CAM_AND_INV_MODIFIER = 11, 12, 90
CONTROL_SCROLLBACK, CONTROL_SCROLLFWD, CONTROL_ZOOM_IN, CONTROL_ZOOM_OUT = 31, 32, 9, 10
TUNING = {}
local names, scheme = { [11] = "L1", [12] = "R1", [90] = "L1" }, 1
TheInput = {
    ControllerAttached = const(true),
    GetControllerID = const(1),
    GetLocalizedControl = function(_, _, c) return names[c] end,
    ResolveVirtualControls = function(_, c) return scheme ~= 1 and c or nil end,
}
TheFrontEnd = { GetSound = function() return { PlaySound = function() end } end }
ThePlayer = { components = { playercontroller = { CancelDeployPlacement = function() end } } }
local P = require("upgradeablecontainers/pages")

local function fakebar()
    local overflow = { GetItemInSlot = function() end, inst = { prefab = "backpack", _uc_a = { value = const(3) } } }
    overflow.inst._uc_b = { value = const(0) }
    local bar = { backpackinv = {}, inv = {}, seen = 0 }
    bar.owner = { HUD = { controls = { containers = {} } }, replica = { inventory = { GetOverflowContainer = const(overflow) } } }
    function bar:Rebuild()
        for i = 1, overflow.GetNumSlots() do
            self.backpackinv[i] = fakewidget()
        end
        self.bottomrow = fakewidget()
        self.integrated_arrow = { GetPosition = const({ x = 0 }) }
    end
    function bar:RefreshIntegratedContainer() end
    function bar:CursorNav() end
    function bar:OnControl() self.seen = self.seen + 1 end
    function bar:OpenControllerInventory() self.open = true end
    function bar:CloseControllerInventory() self.open = false end
    P.HookInventoryBar(bar)
    bar:Rebuild()
    return bar
end

test("controller: L1 and R1 turn backpack pages only with the inventory open", function()
    scheme = 1
    local bar = fakebar()
    eq(bar._uc.pages, 3, "3 pages")
    eq(bar:OnControl(12, true), nil, "closed: not handled, the camera keeps it")
    eq(bar._uc.page, 1, "closed: same page")
    bar:OpenControllerInventory()
    local ctl = bar._uc.ctl
    eq(ctl.prevkey.text .. ctl.nextkey.text, "L1R1", "button names")
    eq(ctl.nextkey.shown and not ctl.next.shown, true, "buttons replace the arrows")
    bar.active_slot = bar._uc.slots[4]
    eq(bar:OnControl(12, true), true, "R1 handled")
    eq(bar._uc.page, 2, "R1: next page")
    eq(bar:OnControl(12, false), nil, "release does nothing")
    eq(bar._uc.page, 2, "one page per press")
    eq(bar.active_slot.num, 12, "same column, slot of page 2")
    eq(bar.backpackinv[12], bar.active_slot, "the cursor's list follows")
    bar:OnControl(12, true)
    bar:OnControl(12, true)
    eq(bar._uc.page, 3, "stops at the last page")
    bar:OnControl(11, true)
    eq(bar._uc.page, 2, "L1: previous page")
    eq(bar:OnControl(5, true), nil, "other buttons untouched")
    bar:CloseControllerInventory()
    eq(ctl.next.shown and not ctl.nextkey.shown, true, "arrows back on close")
end)

test("controller: no page buttons when one is the scheme's modifier", function()
    scheme = 4
    local bar = fakebar()
    bar:OpenControllerInventory()
    eq(bar._uc.ctl.next.shown, true, "arrows stay")
    eq(bar:OnControl(12, true), nil, "not handled")
    eq(bar._uc.page, 1, "same page")
    names[90] = "L3"
    bar = fakebar()
    bar:OpenControllerInventory()
    eq(bar:OnControl(12, true), true, "works with another modifier")
    names[90], scheme = "L1", 1
end)

test("controller: the cursor's own paged panel turns, not the backpack row", function()
    local bar = fakebar()
    local slots = {}
    for i = 1, 8 do slots[i] = fakewidget() end
    local panel = { inv = slots, Refresh = function() end }
    panel._uc = { slots = slots, n = 8, pages = 2, page = 1, container = { prefab = "x" }, ctl = bar._uc.ctl }
    bar.owner.HUD.controls.containers.x = panel
    bar.open, bar.active_slot, bar.current_list = true, slots[3], slots
    eq(bar:OnControl(12, true), true, "handled")
    eq(panel._uc.page, 2, "panel turned")
    eq(bar._uc.page, 1, "backpack row did not")
    eq(bar.current_list, panel.inv, "the cursor's list follows")
    eq(slots[3].num, 11, "slot of page 2")
end)

test("mouse wheel: turns the page over the pager, and holds the camera's zoom", function()
    local bar = fakebar()
    local ctl = bar._uc.ctl
    eq(ctl:OnControl(32, true), false, "a controller's own button: not ours")
    TheInput.ControllerAttached = const(false)
    eq(ctl:OnControl(32, true), true, "wheel down handled")
    eq(bar._uc.page, 2, "next page")
    eq(ctl:OnControl(32, false), false, "release does nothing")
    ctl:OnControl(32, true)
    eq(ctl:OnControl(32, true), true, "last page: still handled")
    eq(bar._uc.page, 3, "stops at the last page")
    ctl:OnControl(31, true)
    eq(bar._uc.page, 2, "wheel up: previous page")
    eq(ctl:OnControl(5, true), false, "other buttons untouched")
    TheInput.ControllerAttached = const(true)

    GetStaticTime = const(7)
    local pressed = 9
    TheInput.IsControlPressed = function(_, c) return c == pressed end
    local seen
    local pc = { zoomin_same_as_scrollup = true, DoCameraControl = function(self) seen = self.lastzoomtime or "free" end }
    P.HookPlayerController(pc)
    ctl.focus, ctl.inst = true, { IsValid = const(true) }
    pc:DoCameraControl()
    eq(seen, "free", "mouse elsewhere: the camera zooms")
    ctl:OnGainFocus()
    pc:DoCameraControl()
    eq(seen, 7, "mouse on the pager: it doesn't")
    eq(pc.lastzoomtime, nil, "nothing left behind for the next zoom")
    pressed = 10
    pc:DoCameraControl()
    eq(seen, "free", "nor hold a zoom that isn't on the wheel")
    ctl.focus, pressed = false, 9
    pc:DoCameraControl()
    eq(seen, "free", "and does again after")
end)

test("mount: steps slow with the weight, on the state's own clock", function()
    FRAMES = 1 / 30
    State, EventHandler = function(t) return t end, function(name, fn) return { name = name, fn = fn } end
    local mount = require("upgradeablecontainers/mount")
    local rate, anim, moved = 1, 1, 0
    local run = {
        onenter = function(inst) inst.sg:SetTimeout(0.5) end,
        onupdate = function() moved = moved + 1 end,
    }
    local time = 0
    local inst = { AnimState = {
        SetDeltaTimeMultiplier = function(_, m) anim = m end,
        GetCurrentAnimationLength = const(0.5),
        GetCurrentAnimationTime = function() return time end,
    } }
    local sg = { statemem = {}, currentstate = run, ff = 0 }
    function sg:SetTimeout(t) self.timeout = t end
    function sg:FastForward(t) self.ff = self.ff + t end
    function sg:GoToState(name) self.went = name end
    inst.sg = sg
    mount.HookStates({ states = { run = run } }, function() return rate end)
    run.onenter(inst)
    run.onupdate(inst)
    eq(anim == 1 and sg.ff == 0 and sg.timeout == 0.5, true, "light: untouched")
    run.onexit(inst)
    rate = 0.4
    run.onenter(inst)
    near(anim, 0.4, "heavy: slower steps")
    run.onupdate(inst)
    eq(sg.ff < 0, true, "and a slower clock")
    run.onexit(inst)
    eq(anim, 1, "normal speed for whatever comes next")
    eq(moved, 2, "the game's own update still runs")
    for _, t in ipairs({ 1.01, 0.99 }) do -- just past, or just short of, a turn
        time, sg.statemem = t, {}
        run.onenter(inst)
        near(sg.timeinstate, t - 1, "the clock follows the animation")
    end
    rate, sg.statemem = 0, {}
    run.onenter(inst)
    eq(sg.went, mount.STUCK, "too heavy: it won't walk")
end)

-- Material hints (stub widgets) -----------------------------------------------------

test("hints: a slot that needs 2 counts them until it has enough", function()
    GetInventoryItemAtlas = const("atlas")
    SMALLNUMBERFONT = "s"
    local two = {}
    for k, v in pairs(D.saltbox) do two[k] = v end
    R.salt_doubles_later({ saltbox = two })
    local real = D.saltbox
    D.saltbox = two
    TUNING.UPGRADEABLECONTAINERS = { hints = true, enabled = { saltbox = true }, mode = "ring", max_extra = 6 }
    local slots = {}
    for i = 1, 25 do
        slots[i] = { AddChild = function(_, c) return c end, SetBGImage2 = function() end }
        slots[i].SetOnTileChangedFn = function(self, fn) self.changed = fn end
        slots[i].Put = function(self, prefab, n)
            self.tile = prefab ~= nil and {
                item = { prefab = prefab, replica = { stackable = { StackSize = const(n) } } },
                SetOnQuantityChangedFn = function(tile, fn) tile.quantity = fn end,
            } or nil
            self:changed(self.tile)
        end
        slots[i].Text = function(self) return self._uc_count ~= nil and self._uc_count.text or nil end
    end
    local grown = 0
    local inst = { prefab = "saltbox", _uc_a = { value = function() return grown end }, replica = {} }
    inst._uc_b = inst._uc_a
    P.Decorate(slots, inst)
    eq(slots[1]:Text(), nil, "one is enough at 3x3")
    grown = 5
    P.Decorate(slots, inst)
    eq(slots[1]:Text(), "x2", "empty, at 5x5")
    eq(slots[13]:Text(), nil, "the gem's slot needs one")
    slots[1]:Put("saltrock", 1)
    eq(slots[1]:Text(), "1/2", "one in")
    eq(slots[1].tile.quantity(slots[1].tile, 2), nil, "the game still draws the quantity")
    eq(slots[1]:Text(), nil, "enough")
    slots[1].tile.quantity(slots[1].tile, 1)
    eq(slots[1]:Text(), "1/2", "one taken back")
    slots[1]:Put("fish", 1)
    eq(slots[1]:Text(), nil, "something else")
    slots[1]:Put(nil)
    eq(slots[1]:Text(), "x2", "empty again")
    grown = 9
    P.Decorate(slots, inst)
    eq(slots[1]:Text(), nil, "at the size limit")
    D.saltbox = real
end)

-- modinfo.lua as the game runs it: no ipairs, no pairs, only the locale.
local function Modinfo(locale)
    local env = { locale = locale }
    local fn = assert(loadfile("modinfo.lua"))
    setfenv(fn, env)
    fn()
    return env
end

local function Letters(text)
    return select(2, text:gsub("[^\128-\191]", ""))
end

test("options: names, defaults and text lengths", function()
    for _, locale in ipairs({ "en", "br" }) do
        local seen = {}
        for _, option in ipairs(Modinfo(locale).configuration_options) do
            local what = locale .. " " .. tostring(option.name)
            assert(option.name ~= nil and not seen[option.name], what .. ": missing or repeated name")
            seen[option.name] = true
            local default, title = false, #option.options == 1 and option.options[1].description == ""
            for _, value in ipairs(option.options) do
                default = default or value.data == option.default
                assert(title or value.description ~= "", what .. ": empty choice")
                assert(Letters(value.description) <= 18, what .. ": choice too long: " .. value.description)
                assert(Letters(value.hover or "") <= 80, what .. ": choice hover too long: " .. (value.hover or ""))
            end
            assert(default, what .. ": the default is not a choice")
            assert(Letters(option.label) <= 30, what .. ": label too long")
            assert(title or Letters(option.hover or "") > 0, what .. ": no hover")
            assert(Letters(option.hover or "") <= 135, what .. ": hover too long")
        end
    end
end)

test("options: modmain.lua reads every one and no other", function()
    local file = assert(io.open("modmain.lua"))
    local source = file:read("*a")
    file:close()
    local read = {}
    for name in source:gmatch('GetModConfigData%("([%w_]+)"%)') do
        read[name] = true
    end
    for _, option in ipairs(Modinfo("en").configuration_options) do
        if option.options[1].description ~= "" then
            assert(read[option.name], option.name .. " is never read")
            read[option.name] = nil
        end
    end
    eq(next(read), nil, "read but not an option")
end)

print(string.format("%d tests, %d failed", count, failures))
os.exit(failures == 0 and 0 or 1)
