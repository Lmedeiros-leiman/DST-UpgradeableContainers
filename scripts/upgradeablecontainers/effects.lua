-- Server side: shows that an upgrade or a hammer undo worked, with animations,
-- effects and sounds the game already has. Each plays once per upgrade.
local M = {}

-- By animation bank, since skins keep the bank and a missing animation would
-- hide the chest.
--   up, from: the animation it plays when built (or rebuilt, for a chest with
--     the Elastispacer), from the frame where it's whole again: before that it
--     isn't there, which looks like losing a chest that holds your things.
--   down: when hit. sound: when built, for chests that don't carry their own.
--   dust, settles: these move little and have no sparkle, so they get the dust
--     at this scale, this many frames after `from`, as the lid or tap settles,
--     and the undo's smoke.
local BANKS = {
    chest = { up = "place", from = 9, down = "hit", sound = "dontstarve/common/chest_craft" },
    chest_upgraded = { up = "rebuild", from = 4, down = "hit", sound = "dontstarve/common/chest_craft" },
    dragonfly_chest = { up = "place", from = 4, down = "hit", sound = "dontstarve/common/dragonfly_chest_craft" },
    dragonfly_chest_upgraded = { up = "rebuild", from = 4, down = "hit", sound = "dontstarve/common/dragonfly_chest_craft" },
    icebox = { up = "place", from = 9, dust = 0.67, settles = 0, down = "hit", sound = "dontstarve/common/icebox_craft" },
    saltbox = { up = "place", from = 14, dust = 0.67, settles = 8, down = "hit", sound = "saltydog/common/saltbox/place" },
    fish_box = { up = "place", from = 6, dust = 0.45, settles = 8, down = "hit_closed", sound = "hookline/common/fishbox/place" },
}
local HAMMER_SOUND = "dontstarve/wilson/hit"

-- Sand-colored dust that wraps the container and opens; dark smoke for the
-- undo, small enough that a backpack shows around it instead of seeming gone.
local PUFFS = {
    up = { "sand_puff_large_back", "sand_puff_large_front" },
    down = { "small_puff" },
}
local SMOKE = 0.45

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

-- Attached to the container, so it moves with it on a boat.
local function Puff(inst, way, scale)
    if not inst:IsValid() or inst:IsInLimbo() then
        return
    end
    for _, prefab in ipairs(PUFFS[way]) do
        local fx = SpawnPrefab(prefab)
        if fx ~= nil then
            fx.entity:SetParent(inst.entity)
            fx.Transform:SetScale(scale, scale, scale)
        end
    end
end

-- The upgrade happens as the pack comes off, before it's dropped: wait for it
-- to touch the ground.
local function PuffOnLanding(inst, way, scale)
    inst:DoTaskInTime(0, function()
        local item = inst.components.inventoryitem
        if item == nil or item.is_landed then
            Puff(inst, way, scale)
            return
        end
        if item:IsHeld() then
            return
        end
        -- Picked up in the air, or never landing: no dust left for a later drop.
        local task, OnLanded
        local function Stop()
            task:Cancel()
            inst:RemoveEventCallback("on_landed", OnLanded)
            inst:RemoveEventCallback("onputininventory", Stop)
        end
        OnLanded = function()
            Stop()
            Puff(inst, way, scale)
        end
        task = inst:DoTaskInTime(LANDING, Stop)
        inst:ListenForEvent("on_landed", OnLanded)
        inst:ListenForEvent("onputininventory", Stop)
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
        PuffOnLanding(inst, way, way == "up" and 1 or SMOKE)
        return
    end

    local upgradeable = inst.components.upgradeable
    if upgradeable ~= nil and upgradeable.upgradetype == UPGRADETYPES.CHEST and upgradeable.numupgrades > 0
        and not inst.components.container.infinitestacksize then
        -- Closed by the Elastispacer going on: the game plays its own dust.
        return
    end
    local anims = BankOf(inst)
    if anims == nil then
        Puff(inst, way, way == "up" and 1 or SMOKE)
        return
    end
    inst.AnimState:PlayAnimation(anims[way])
    if way == "up" then
        inst.AnimState:SetFrame(anims.from)
    end
    inst.AnimState:PushAnimation("closed", false)
    if anims.dust ~= nil then
        if way == "up" then
            inst:DoTaskInTime(anims.settles * FRAMES, Puff, way, anims.dust)
        else
            Puff(inst, way, SMOKE)
        end
    end
    if inst.SoundEmitter ~= nil then
        inst.SoundEmitter:PlaySound(way == "down" and HAMMER_SOUND
            or inst.skin_place_sound
            or type(inst.sounds) == "table" and inst.sounds.built
            or anims.sound)
    end
end

return M
