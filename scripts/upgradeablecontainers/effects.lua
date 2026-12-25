-- Server side: shows that an upgrade or a hammer undo worked, with animations,
-- effects and sounds the game already has. Each plays once per upgrade.
local M = {}

-- By animation bank, since skins keep the bank and a missing animation would
-- hide the chest: the one it plays when built (or rebuilt, for a chest with the
-- Elastispacer), when hit, and the build sound for chests that don't carry it.
local BANKS = {
    chest = { up = "place", down = "hit", sound = "dontstarve/common/chest_craft" },
    chest_upgraded = { up = "rebuild", down = "hit", sound = "dontstarve/common/chest_craft" },
    dragonfly_chest = { up = "place", down = "hit", sound = "dontstarve/common/dragonfly_chest_craft" },
    dragonfly_chest_upgraded = { up = "rebuild", down = "hit", sound = "dontstarve/common/dragonfly_chest_craft" },
    icebox = { up = "place", down = "hit", sound = "dontstarve/common/icebox_craft" },
    saltbox = { up = "place", down = "hit", sound = "saltydog/common/saltbox/place" },
    fish_box = { up = "place", down = "hit_closed", sound = "hookline/common/fishbox/place" },
}
local HAMMER_SOUND = "dontstarve/wilson/hit"

-- Sand-colored dust that wraps the container and opens; dark smoke for the undo.
local PUFFS = {
    up = { "sand_puff_large_back", "sand_puff_large_front" },
    down = { "small_puff" },
}

-- A pack taken off is thrown up and lands within this many seconds.
local LANDING = 2

local byhash
local function BankOf(inst)
    if inst.AnimState == nil then
        return nil
    end
    if byhash == nil then
        byhash = {}
        for bank, entry in pairs(BANKS) do
            byhash[hash(bank)] = entry
        end
    end
    return byhash[inst.AnimState:GetBankHash()]
end

local function Puff(inst, way)
    if not inst:IsValid() or inst:IsInLimbo() then
        return
    end
    local x, _, z = inst.Transform:GetWorldPosition()
    for _, prefab in ipairs(PUFFS[way]) do
        local fx = SpawnPrefab(prefab)
        if fx ~= nil then
            fx.Transform:SetPosition(x, 0, z)
        end
    end
end

-- The upgrade happens as the pack comes off, before it's dropped: wait for it
-- to touch the ground.
local function PuffOnLanding(inst, way)
    inst:DoTaskInTime(0, function()
        local item = inst.components.inventoryitem
        if item == nil or item.is_landed then
            Puff(inst, way)
            return
        end
        if item:IsHeld() then
            return
        end
        local start = GetTime()
        local function OnLanded()
            inst:RemoveEventCallback("on_landed", OnLanded)
            if GetTime() - start < LANDING then
                Puff(inst, way)
            end
        end
        inst:ListenForEvent("on_landed", OnLanded)
    end)
end

-- The sewing kit's sound, heard only by the player who wore the pack.
local function SewSound(inst)
    local item = inst.components.inventoryitem
    local owner = item ~= nil and item.owner or nil
    local classified = owner ~= nil and owner.player_classified or nil
    if classified ~= nil and classified.repairevent ~= nil then
        classified.repairevent:push()
    end
end

-- way: "up" for an upgrade, "down" for the hammer undo.
function M.Play(inst, kind, way)
    if kind == "pack" then
        if way == "up" then
            SewSound(inst)
        end
        PuffOnLanding(inst, way)
        return
    end

    local upgradeable = inst.components.upgradeable
    if upgradeable ~= nil and upgradeable.numupgrades > 0 and not inst.components.container.infinitestacksize then
        -- Closed by the Elastispacer going on: the game plays its own dust.
        return
    end
    local anims = BankOf(inst)
    if anims == nil then
        Puff(inst, way)
        return
    end
    inst.AnimState:PlayAnimation(anims[way])
    inst.AnimState:PushAnimation("closed", false)
    if inst.SoundEmitter ~= nil then
        inst.SoundEmitter:PlaySound(way == "down" and HAMMER_SOUND
            or inst.skin_place_sound
            or type(inst.sounds) == "table" and inst.sounds.built
            or anims.sound)
    end
end

return M
