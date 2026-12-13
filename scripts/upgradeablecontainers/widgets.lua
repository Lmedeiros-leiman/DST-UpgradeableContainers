-- Container params per prefab and size (one cached table per prefab:a:b,
-- shared by instances of that size). Shared entries in containers.params
-- stay untouched because several vanilla containers and other mods share them.
local containers = require("containers")
local rules = require("upgradeablecontainers/rules")

local M = {}
local cache = {}
local unresolved = {} -- prefab -> { kind, params } for layouts this side cannot use
local resolver
local enabled
local hammer_downgrade = false
local disabled = {}

local function copy(t)
    local out = {}
    for k, v in pairs(t or {}) do
        out[k] = v
    end
    return out
end

-- The resolved definition, or nil when this side has none for the prefab.
local function candidate(prefab)
    if resolver ~= nil then
        resolver(prefab)
    end
    return rules.DEFS[prefab]
end

local function base_params(prefab, def)
    local params = def ~= nil and def.params or nil
    if type(params) == "table" then
        return params
    elseif type(params) == "string" then
        return containers.params[params]
    end
    return containers.params[prefab]
end

local function base_count(params)
    local widget = params ~= nil and params.widget or nil
    return widget ~= nil and (widget.numslots or (widget.slotpos ~= nil and #widget.slotpos)) or nil
end

local function call_visualfn(fn, bganim, ...)
    if fn ~= nil then
        fn(bganim, ...)
    end
end

local function scale_widget(widget, sx, sy)
    if widget._uc_base_scale == nil then
        local x, y, z = widget:GetLooseScale() -- its own scale; GetScale folds in the parents' as a Vector3
        widget._uc_base_scale = { x = x, y = y, z = z }
    end
    local scale = widget._uc_base_scale
    widget:SetScale(scale.x * sx, scale.y * sy, scale.z)
end

local function grid_data(data, base, def, cols, rows)
    local oldwidget = base.widget
    local pos = oldwidget.pos or Vector3(0, 0, 0)
    local g = rules.grid(def, cols, rows, pos.y or 0, def.ox, def.oy)
    local widget = data.widget
    widget.slotpos = {}
    for i, p in ipairs(g.positions) do
        widget.slotpos[i] = Vector3(p.x, p.y, 0)
    end
    widget.numslots = nil
    local base_scale = oldwidget.slotscale or 1
    local scale = base_scale * g.scale
    widget.slotscale = scale ~= 1 and scale or nil
    if oldwidget.posfn == nil then
        widget.pos = Vector3(pos.x or 0, g.y, pos.z or 0)
    end
    widget.side_align_tip = (oldwidget.side_align_tip or 0) + g.side_align_delta

    local visualfn = oldwidget.bganim_visualfn
    widget.bganim_visualfn = function(bganim, ...)
        call_visualfn(visualfn, bganim, ...)
        scale_widget(bganim, g.bg_x, g.bg_y)
        local parent = bganim.GetParent ~= nil and bganim:GetParent() or nil
        if parent ~= nil and parent.bgimage ~= nil then
            scale_widget(parent.bgimage, g.bg_x, g.bg_y)
        end
    end
end

local function itemtest(data, prefab, def)
    local base = base_params(prefab, def)
    local original = base ~= nil and base.itemtestfn or nil
    if original == nil then
        return
    end
    local allow_materials = enabled ~= nil and enabled(prefab) or false
    local materials = allow_materials and rules.materials(def) or {}
    local allow_hammer = hammer_downgrade
    if not allow_materials and not allow_hammer then
        return
    end
    data.itemtestfn = function(container, item, slot)
        return materials[item.prefab] == true
            or (allow_hammer and item:HasTag("HAMMER_tool"))
            or original(container, item, slot)
    end
end

function M.set_resolver(fn)
    resolver = fn
end

function M.set_options(enabledfn, allow_hammer)
    enabled = enabledfn
    hammer_downgrade = allow_hammer == true
end

-- A def whose layout this side can't use. If the server still sends a size
-- (its side resolved it), a plain layout keeps every slot reachable.
function M.set_unresolved(prefab, kind, params)
    unresolved[prefab] = { kind = kind, params = params }
end

function M.definition(prefab)
    return candidate(prefab)
end

-- What the pager needs: the active def, or for an unresolved pack the page
-- size read from its own params.
function M.pager_def(prefab)
    local def = candidate(prefab)
    if def ~= nil or unresolved[prefab] == nil or unresolved[prefab].kind ~= "pack" then
        return def
    end
    local n = base_count(unresolved[prefab].params)
    return n ~= nil and n > 0 and { kind = "pack", n = n } or nil
end

function M.key(prefab)
    local def = candidate(prefab)
    return def ~= nil and def.params ~= nil and "upgradeablecontainers" or prefab
end

function M.expected_slots(data)
    local widget = data ~= nil and data.widget or nil
    return widget ~= nil and (widget.numslots or (widget.slotpos ~= nil and #widget.slotpos)) or nil
end

function M.base(prefab)
    local def = candidate(prefab)
    return base_params(prefab, def)
end

-- A page needs one slot widget per slot. When the server's page is wider than
-- this side's own layout, lay the page out as a plain grid so none is hidden.
local function fit_page(widget, n)
    if widget.slotpos ~= nil and #widget.slotpos == n then
        return
    end
    local cols = math.ceil(math.sqrt(n))
    local rows = math.ceil(n / cols)
    widget.slotpos = {}
    for i = 1, n do
        local r, c = math.floor((i - 1) / cols), (i - 1) % cols
        widget.slotpos[i] = Vector3((c - (cols - 1) / 2) * 75, ((rows - 1) / 2 - r) * 75, 0)
    end
end

-- A plain layout for a size this side can't build properly: chests get a
-- centered grid at the vanilla chest spacing, packs n slots per page.
local function plain_data(prefab, a, b)
    local shape = unresolved[prefab]
    local base = shape ~= nil and shape.params or containers.params[prefab]
    if shape == nil or base == nil or base.widget == nil then
        return nil
    end
    local data = copy(base)
    data.widget = copy(base.widget)
    data.widget.slotposfn = nil
    data.widget.slotscalefn = nil
    if shape.kind == "pack" then
        local n = base_count(base)
        if n == nil or n < 1 then
            return nil
        end
        fit_page(data.widget, b > 0 and b or n)
        data.widget.numslots = (b > 0 and b or n) * math.max(1, a)
        return data
    end
    local cols, rows = math.max(1, a), math.max(1, b)
    local pos = base.widget.pos or Vector3(0, 0, 0)
    local g = rules.grid({ cols = cols, rows = rows, spacing = 80 }, cols, rows, pos.y or 0, 0, 0)
    data.widget.slotpos = {}
    for i, p in ipairs(g.positions) do
        data.widget.slotpos[i] = Vector3(p.x, p.y, 0)
    end
    data.widget.numslots = nil
    data.widget.slotscale = g.scale ~= 1 and g.scale or nil
    return data
end

-- Chests receive absolute cols/rows; (0, 0) means base size. Packs receive
-- the absolute page count; 0 means base size. Every active def gets data at
-- base size too, so each instance carries the filter that lets materials in.
function M.params(prefab, a, b)
    a, b = a or 0, b or 0
    local active = candidate(prefab)
    local key = prefab .. ":" .. a .. ":" .. b
    if cache[key] ~= nil then
        return cache[key]
    end
    local data
    -- Packs: b carries the server's slots per page, so a side whose own
    -- layout differs still opens every slot.
    if active == nil then
        if a == 0 and b == 0 then
            return nil
        end
        data = plain_data(prefab, a, b)
    else
        local base = base_params(prefab, active)
        if base == nil or base.widget == nil then
            return nil
        end
        data = copy(base)
        data.widget = copy(base.widget)
        itemtest(data, prefab, active)
        if active.kind == "pack" then
            fit_page(data.widget, b > 0 and b or active.n)
            data.widget.numslots = (b > 0 and b or active.n) * math.max(1, a)
        else
            local cols, rows = a > 0 and a or active.cols, b > 0 and b or active.rows
            if cols ~= active.cols or rows ~= active.rows then
                grid_data(data, base, active, cols, rows)
            end
        end
    end
    cache[key] = data
    return data
end

function M.disable(prefab, reason)
    if not disabled[prefab] then
        disabled[prefab] = true
        print("[Upgradeable Containers] " .. prefab .. ": upgrades off (" .. reason .. ")")
    end
end

function M.is_disabled(prefab)
    return disabled[prefab] == true
end

return M
