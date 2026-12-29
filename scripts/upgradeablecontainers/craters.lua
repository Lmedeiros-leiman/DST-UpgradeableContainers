-- Server side, a joke: a backpack heavy enough to halve its wearer's speed
-- cracks the ground now and then as they walk. Only the look of the Antlion's
-- sinkholes, smaller: nothing is broken, hurt, thrown, slowed or kept from being built.
local rules = require("upgradeablecontainers/rules")

local M = {}

local CHECK = 2 -- seconds between looks at how far the wearer got, only while such a pack is worn
local STEP = 1 -- less than this since the last look: standing around
local PACE = 6 -- the most one look counts, about the walk of half speed: riding fast, a hop or a
    -- wormhole opens them no sooner
local BLOCKERS = { "antlion_sinkhole_blocker", "uc_crater" }

local function NextDistance(gap)
    return gap * (0.6 + 0.8 * math.random())
end

-- Where the Antlion could open one: solid ground all around, no boat or dock,
-- and nothing it keeps clear of (ponds, the portal, another crater).
local function Fits(x, z, size)
    local map = TheWorld.Map
    if map:IsTemporaryTileAtPoint(x, 0, z) and map:GetTileAtPoint(x, 0, z) ~= WORLD_TILES.FARMING_SOIL then
        return false
    end
    local r = TUNING.ANTLION_SINKHOLE.RADIUS * size
    for dx = -r, r, r do
        for dz = -r, r, r do
            if not map:IsPassableAtPoint(x + dx, 0, z + dz, false, true) then
                return false
            end
        end
    end
    return #TheSim:FindEntities(x, 0, z, TUNING.ANTLION_SINKHOLE.RADIUS + r, nil, nil, BLOCKERS) == 0
end

local function Dust(x, z, scale)
    local fx = SpawnPrefab("sinkhole_spawn_fx_" .. math.random(3))
    fx.Transform:SetPosition(x, 0, z)
    fx.Transform:SetScale(math.random() < 0.5 and -scale or scale, scale, scale)
end

local function Open(x, z, size)
    -- The Antlion's crater without a map icon. Its damage waits for
    -- "docollapse", never sent here; its own closing has the full-size dust
    -- and sound, so it just fades away instead.
    local crater = SpawnPrefab("bearger_sinkhole")
    crater.persists = false
    for _, tag in ipairs({ "antlion_sinkhole", "antlion_sinkhole_blocker", "toughworker" }) do
        crater:RemoveTag(tag) -- the blocker one would keep Lunar Altars and bosses off
    end
    for _, tag in ipairs({ "FX", "DECOR", "NOBLOCK", "uc_crater" }) do
        crater:AddTag(tag) -- only a picture: can be built on, and nothing takes it for an obstacle
    end
    crater.components.unevenground:Disable()
    crater.Transform:SetPosition(x, 0, z)
    local scale = math.sqrt(size) -- the game applies it twice to what lies on the ground
    crater.Transform:SetScale(scale, scale, scale)
    crater:DoTaskInTime(rules.CRATERS.lasts, function() ErodeAway(crater) end)

    Dust(x, z, size)
    local turn = math.random() * TWOPI
    for i = 1, 7 do
        local angle = turn + i * TWOPI / 7
        Dust(x + math.cos(angle) * 1.6 * size, z + math.sin(angle) * 1.6 * size, size * (0.8 + math.random() * 0.2))
    end
    crater.SoundEmitter:PlaySoundWithParams("dontstarve/creatures/together/antlion/sfx/ground_break", { size = size })
    ShakeAllCameras(CAMERASHAKE.FULL, 0.6, 0.02, 0.15 * size, crater, 12)
end

local function Look(pack, owner, speaks)
    if not owner:IsValid() then
        M.Stop(pack)
        return
    end
    local state = pack._uc_craters
    local x, _, z = owner.Transform:GetWorldPosition()
    local walked = math.sqrt((x - state.x) ^ 2 + (z - state.z) ^ 2)
    state.x, state.z = x, z
    if walked < STEP or owner:HasTag("playerghost") or owner:GetCurrentPlatform() ~= nil then
        return
    end
    state.left = state.left - math.min(walked, PACE)
    -- No room here: the next look tries again, further on.
    if state.left <= 0 and Fits(x, z, state.size) then
        state.left = NextDistance(state.gap)
        Open(x, z, state.size)
        if speaks and not state.spoke and owner.components.talker ~= nil then
            state.spoke = true
            owner.components.talker:Say(GetString(owner, "ANNOUNCE_ANTLION_SINKHOLE"))
        end
    end
end

-- speaks: the wearer says their Antlion tremor line at the first crater.
function M.Start(pack, owner, size, gap, speaks)
    local state = pack._uc_craters
    if state ~= nil then
        state.size, state.gap = size, gap
        return
    end
    local x, _, z = owner.Transform:GetWorldPosition()
    pack._uc_craters = {
        x = x, z = z, size = size, gap = gap, left = NextDistance(gap),
        task = pack:DoPeriodicTask(CHECK, Look, nil, owner, speaks),
    }
end

function M.Stop(pack)
    if pack._uc_craters ~= nil then
        pack._uc_craters.task:Cancel()
        pack._uc_craters = nil
    end
end

return M
