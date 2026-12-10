-- Container params (the tables in containers.params) for an upgraded size.
-- Same result on server and client, so both agree on slot counts.
local containers = require("containers")
local rules = require("upgradeablecontainers/rules")

local M = {}
local cache = {}

local function copy(t)
    local out = {}
    for k, v in pairs(t) do
        out[k] = v
    end
    return out
end

-- Chests: a = extra columns, b = extra rows. Packs: a = pages (0 or 1 is base).
-- Returns nil for the base size: vanilla params apply.
function M.params(prefab, a, b)
    local def = rules.DEFS[prefab]
    if def == nil or (def.kind == "pack" and a <= 1) or (def.kind == "chest" and a == 0 and b == 0) then
        return nil
    end
    local key = prefab .. ":" .. a .. ":" .. b
    if cache[key] ~= nil then
        return cache[key]
    end

    local base = containers.params[prefab]
    local t = copy(base)
    local w = copy(base.widget)
    t.widget = w

    if def.kind == "pack" then
        w.numslots = def.n * a
    else
        local cols, rows = def.cols + a, def.rows + b
        local g = rules.grid(def, cols, rows, base.widget.pos.y)
        w.slotpos = {}
        for i, p in ipairs(g.positions) do
            w.slotpos[i] = Vector3(p.x, p.y, 0)
        end
        w.numslots = nil
        w.slotscale = g.scale < 1 and g.scale or nil
        w.pos = Vector3(base.widget.pos.x, g.y, 0)
        w.side_align_tip = (base.widget.side_align_tip or 0) - def.cols * def.spacing / 2 + g.half_width
        w.bganim_visualfn = function(bganim)
            bganim:SetScale(g.bg_x, g.bg_y)
        end
    end

    cache[key] = t
    return t
end

return M
