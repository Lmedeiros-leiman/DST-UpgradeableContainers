-- Pure rules: no game globals. Loaded by the mod and by tests/run.lua.
-- Grids count slots from the top left, row by row, like vanilla containers.
local M = {}

-- kind "chest": base grid, spacing between slot centers (widget units), materials.
--   border: material for border slots; top: overrides border on the top row (ring);
--   center: one extra slot in the middle (ring); line_first: first slot of a
--   column or row in row/column mode (the rest take border); col_first and
--   row_first override it per direction; counts: items per slot by material (1 if absent).
-- kind "pack": n slots per page, material for each of them; weight curve:
--   speed approaches `full` by a factor `r` per extra page (see pack_speed);
--   round_up: the last page may pass the slot cap (Krampus Sack).
M.DEFS = {
    treasurechest  = { kind = "chest", cols = 3, rows = 3, spacing = 80, border = "boards" },
    dragonflychest = { kind = "chest", cols = 3, rows = 4, spacing = 75, border = "boards" },
    icebox         = { kind = "chest", cols = 3, rows = 3, spacing = 80, border = "cutstone", top = "gears", center = "bluegem", line_first = "gears" },
    saltbox        = { kind = "chest", cols = 3, rows = 3, spacing = 80, border = "saltrock", center = "bluegem", line_first = "bluegem" },
    fish_box       = { kind = "chest", cols = 5, rows = 4, spacing = 75, border = "rope" },
    backpack       = { kind = "pack", n = 8, material = "rope", full = 0.50, r = 0.72 },
    icepack        = { kind = "pack", n = 8, material = "transistor", full = 0.50, r = 0.72 },
    spicepack      = { kind = "pack", n = 6, material = "nitre", full = 0.46, r = 0.78 },
    piggyback      = { kind = "pack", n = 12, material = "pigskin", full = 0.66, r = 0.63 },
    krampus_sack   = { kind = "pack", n = 14, material = "rope", full = 0.58, r = 0.60, round_up = true },
}

-- Server options that make two chests dearer (modmain applies them to DEFS at load,
-- on server and clients alike).
function M.salt_two_per_slot(defs)
    defs.saltbox.counts = { saltrock = 2 }
end
function M.scale_in_center(defs)
    defs.dragonflychest.center = "dragon_scales"
    defs.dragonflychest.row_first = "dragon_scales"
end

-- One level of each material's recipe, for raw returns.
M.RAW = {
    boards = { log = 4 },
    rope = { cutgrass = 3 },
    cutstone = { rocks = 3 },
    transistor = { goldnugget = 2, cutstone = 1 },
}

-- Largest slot count anything can reach: the Tin Fishbin at 11 by 10. Clients
-- and servers must agree on it, so it never depends on options.
M.MAX_SLOTS = 110

-- Backpack slot caps the options offer; the last one is "as many as fit".
M.PACK_CAPS = { 32, 48, 64, M.MAX_SLOTS }

-- Pages a backpack can reach under a slot cap, counting the first. Never past
-- MAX_SLOTS, even when the Krampus Sack rounds up.
function M.max_pages(def, cap)
    local pages = def.round_up and math.ceil(cap / def.n) or math.floor(cap / def.n)
    return math.min(pages, math.floor(M.MAX_SLOTS / def.n))
end

function M.slot(cols, r, c)
    return (r - 1) * cols + c
end

function M.center(cols, rows)
    return math.ceil(rows / 2), math.ceil(cols / 2)
end

-- Size after a list of steps ("ring", "col", "row", "page").
-- Chests return cols, rows; packs return pages.
function M.size(def, steps)
    if def.kind == "pack" then
        return 1 + #steps
    end
    local cols, rows = def.cols, def.rows
    for _, s in ipairs(steps) do
        if s == "ring" then
            cols, rows = cols + 2, rows + 2
        elseif s == "col" then
            cols = cols + 1
        elseif s == "row" then
            rows = rows + 1
        end
    end
    return cols, rows
end

-- Slots a step needs filled, as { [slot] = prefab }, for a grid of cols x rows
-- before the step. Packs ignore cols/rows. How many of each: M.count.
function M.required(def, kind, cols, rows)
    local need = {}
    if kind == "page" then
        for i = 1, def.n do
            need[i] = def.material
        end
    elseif kind == "ring" then
        for r = 1, rows do
            for c = 1, cols do
                if r == 1 or r == rows or c == 1 or c == cols then
                    need[M.slot(cols, r, c)] = (r == 1 and def.top) or def.border
                end
            end
        end
        if def.center then
            local r, c = M.center(cols, rows)
            need[M.slot(cols, r, c)] = def.center
        end
    elseif kind == "col" then
        local first = def.col_first or def.line_first
        for r = 1, rows do
            need[M.slot(cols, r, cols)] = (r == 1 and first) or def.border
        end
    elseif kind == "row" then
        local first = def.row_first or def.line_first
        for c = 1, cols do
            need[M.slot(cols, rows, c)] = (c == 1 and first) or def.border
        end
    end
    return need
end

-- Items of `prefab` one slot needs.
function M.count(def, prefab)
    return def.counts ~= nil and def.counts[prefab] or 1
end

function M.cost(def, kind, cols, rows)
    local cost = {}
    for _, prefab in pairs(M.required(def, kind, cols, rows)) do
        cost[prefab] = (cost[prefab] or 0) + M.count(def, prefab)
    end
    return cost
end

-- max_extra: how many slots a chest may grow in each direction.
function M.fits(def, kind, cols, rows, max_extra, max_pages)
    if kind == "page" then
        return cols < max_pages -- cols holds the page count for packs
    end
    local dc = (kind == "ring" and 2) or (kind == "col" and 1) or 0
    local dr = (kind == "ring" and 2) or (kind == "row" and 1) or 0
    return cols + dc - def.cols <= max_extra and rows + dr - def.rows <= max_extra
end

local MODE_STEPS = {
    ring = { "ring" },
    rowcol = { "col", "row" },
    both = { "ring", "col", "row" },
}

-- The step whose slots all hold enough of their material, or nil.
-- prefab_at(slot) returns the prefab in that slot and its stack size, or nil.
-- Chests: a = cols, b = rows. Packs: a = pages.
function M.find_upgrade(def, mode, a, b, max_extra, max_pages, prefab_at)
    local kinds = def.kind == "pack" and { "page" } or MODE_STEPS[mode]
    for _, kind in ipairs(kinds) do
        if M.fits(def, kind, a, b, max_extra, max_pages) then
            local ok = true
            for slot, prefab in pairs(M.required(def, kind, a, b)) do
                local have, n = prefab_at(slot)
                if have ~= prefab or (n or 1) < M.count(def, prefab) then
                    ok = false
                    break
                end
            end
            if ok then
                return kind
            end
        end
    end
end

-- Slots the next upgrade would need, for the client's material hints: the
-- union of every step the mode allows that still fits, or nil when none fits.
function M.hint(def, mode, a, b, max_extra, max_pages)
    local kinds = def.kind == "pack" and { "page" } or MODE_STEPS[mode]
    local need
    for _, kind in ipairs(kinds) do
        if M.fits(def, kind, a, b, max_extra, max_pages) then
            need = need or {}
            for slot, prefab in pairs(M.required(def, kind, a, b)) do
                need[slot] = need[slot] or prefab
            end
            if kind == "ring" then
                break -- in "both", columns and rows only matter once rings stop fitting
            end
        end
    end
    return need
end

-- Where an item in old slot `slot` goes after a chest step grows the grid.
function M.remap(kind, cols, slot)
    local r = math.floor((slot - 1) / cols) + 1
    local c = slot - (r - 1) * cols
    if kind == "ring" then
        return M.slot(cols + 2, r + 1, c + 1)
    elseif kind == "col" then
        return M.slot(cols + 1, r, c)
    end
    return slot
end

-- Refunds ---------------------------------------------------------------------

-- Refund rate factor of each step: 15 points less per ring or page before it
-- (a column or row counts a quarter of a ring), never below 0.40.
M.STEP_WEIGHT = { ring = 1, page = 1, col = 0.25, row = 0.25 }

function M.decay(depth)
    return math.max(0.40, 1 - 0.15 * depth)
end

-- 4.3 gives 4, or 5 with 30% chance. rng() returns [0, 1).
function M.round(x, rng)
    local whole = math.floor(x)
    return whole + ((rng() < x - whole) and 1 or 0)
end

-- What steps first..#steps cost, each with the depth of the steps before it.
local function step_costs(def, steps, first)
    local out = {}
    local work = {}
    local depth = 0
    for i, kind in ipairs(steps) do
        local a, b = M.size(def, work)
        if i >= first then
            out[#out + 1] = { depth = depth, cost = M.cost(def, kind, a, b) }
        end
        work[#work + 1] = kind
        depth = depth + (M.STEP_WEIGHT[kind] or 1)
    end
    return out
end

function M.total_cost(def, steps)
    local total = {}
    for _, sc in ipairs(step_costs(def, steps, 1)) do
        for prefab, n in pairs(sc.cost) do
            total[prefab] = (total[prefab] or 0) + n
        end
    end
    return total
end

-- Refund for steps first..#steps: { [prefab] = count }.
-- base: refund rate of the first upgrade (0..1); raw: share of each lost unit's
-- recipe that comes back (0..1); flat: every upgrade returns base (no decay).
function M.refund(def, steps, first, base, raw, rng, flat)
    local expected, total = {}, {}
    for _, sc in ipairs(step_costs(def, steps, first)) do
        local rate = flat and base or base * M.decay(sc.depth)
        for prefab, n in pairs(sc.cost) do
            expected[prefab] = (expected[prefab] or 0) + n * rate
            total[prefab] = (total[prefab] or 0) + n
        end
    end
    local out = {}
    local function add(prefab, n)
        if n > 0 then
            out[prefab] = (out[prefab] or 0) + n
        end
    end
    -- Sorted, so a fixed rng gives the same result every run.
    local names = {}
    for prefab in pairs(total) do
        names[#names + 1] = prefab
    end
    table.sort(names)
    for _, prefab in ipairs(names) do
        local back = math.min(total[prefab], M.round(expected[prefab], rng))
        add(prefab, back)
        local recipe = M.RAW[prefab]
        if recipe ~= nil and raw > 0 then
            local lost = total[prefab] - back
            local parts = {}
            for part in pairs(recipe) do
                parts[#parts + 1] = part
            end
            table.sort(parts)
            for _, part in ipairs(parts) do
                add(part, M.round(lost * recipe[part] * raw, rng))
            end
        end
    end
    return out
end

-- Layout ------------------------------------------------------------------------

M.WIDGET_SCALE = 0.6 -- ContainerWidget's own scale
M.MAX_TALL = 600     -- widget units
M.MAX_WIDE = 900

-- Slot positions for an upgraded chest, centered like vanilla, shrunk to fit,
-- with the panel's top edge where the vanilla panel's top is.
-- base_y: the vanilla widget pos.y.
function M.grid(def, cols, rows, base_y)
    local s = math.min(def.spacing, M.MAX_TALL / rows, M.MAX_WIDE / cols)
    local positions = {}
    for r = 1, rows do
        for c = 1, cols do
            positions[#positions + 1] = { x = (c - (cols + 1) / 2) * s, y = ((rows + 1) / 2 - r) * s }
        end
    end
    local top = base_y + M.WIDGET_SCALE * def.rows * def.spacing / 2
    return {
        positions = positions,
        spacing = s,
        scale = s / def.spacing,
        y = top - M.WIDGET_SCALE * rows * s / 2,
        bg_x = cols * s / (def.cols * def.spacing),
        bg_y = rows * s / (def.rows * def.spacing),
        half_width = cols * s / 2,
    }
end

-- Pages ------------------------------------------------------------------------

function M.clamp_page(page, pages)
    return math.max(1, math.min(page or 1, pages))
end

-- Container slot shown in view position i (1..n) on a page.
function M.page_slot(n, page, i)
    return (page - 1) * n + i
end

-- Controller page turn: the cursor at view position i (of n) pushed by dx.
-- Returns the new page, or nil to let the cursor move normally.
function M.page_turn(i, n, dx, page, pages)
    if dx > 0 and i == n and page < pages then
        return page + 1
    elseif dx < 0 and i == 1 and page > 1 then
        return page - 1
    end
end

-- Slowest a backpack can make anyone: carrying a statue (TUNING.HEAVY_SPEED_MULT).
M.MIN_SPEED = 0.15

local function round2(v)
    return math.floor(v * 100 + 0.5) / 100
end

-- Walk speed of a backpack with `upgrades` extra pages. base: its vanilla
-- multiplier (piggyback 0.9). The first extra pages cost the most: speed
-- approaches def.full, closing a share (1 - def.r) of the gap per page.
-- scale stretches the page penalty (option: off 0, light 0.5, normal 1,
-- heavy 1.3). Rounded to 0.01, the only precision the game replicates; never
-- below MIN_SPEED.
function M.pack_speed(def, base, upgrades, scale)
    if upgrades <= 0 or scale <= 0 then
        return base
    end
    local curve = def.full + (base - def.full) * def.r ^ upgrades
    return math.max(M.MIN_SPEED, round2(base - scale * (base - curve)))
end

-- Extra speed multiplier on the wearer, on top of the backpack's own, by
-- state. Riding and mighty Wolfgang skip equipment speed entirely in vanilla,
-- so there it charges `share` of the page weight; wimpy Wolfgang pays `wimpy`
-- more of it. 1 means nothing to add.
function M.weight_multiplier(base, speed, state, share, wimpy)
    local weight = 1 - speed / base -- page weight, as a fraction of the pack's vanilla speed
    if weight <= 0 then
        return 1
    end
    if state == "riding" or state == "mighty" then
        return round2(1 - share * weight)
    elseif state == "wimpy" then
        return round2(1 - wimpy * weight)
    end
    return 1
end

-- Wortox in a heavy backpack: his soul hops reach 1/penalty as far, where the
-- penalty is the pack's vanilla speed over its speed now. Past HOP_LIMIT he
-- can't hop at all.
M.HOP_LIMIT = 1.5

-- Seconds a player keeps quiet after a backpack line (HEAVY or WORTOX), so
-- swapping packs back and forth doesn't repeat it every time.
M.PACK_LINE_COOLDOWN = 30

function M.hop_penalty(base, speed)
    if speed <= 0 or speed >= base then
        return 1
    end
    return base / speed
end

-- Exploring the map shapes the range penalty (not the HOP_LIMIT cut), like
-- vanilla's Capricious Movement eases map hop cost. Unexplored, the weight
-- counts HOP_START_SHARE times; it falls fast at first (squared) down to
-- HOP_MIN_SHARE at the whole map explored. explored: 0..1.
M.HOP_START_SHARE = 1.5
M.HOP_MIN_SHARE = 0.10

function M.explored_penalty(penalty, explored)
    local left = 1 - math.min(math.max(explored or 0, 0), 1)
    return 1 + (penalty - 1) * (M.HOP_MIN_SHARE + (M.HOP_START_SHARE - M.HOP_MIN_SHARE) * left * left)
end

-- Pages slow the wearer by at least `threshold` (0 = off): time to complain.
function M.feels_heavy(base, speed, threshold)
    return threshold > 0 and base - speed >= threshold - 1e-9
end

return M
