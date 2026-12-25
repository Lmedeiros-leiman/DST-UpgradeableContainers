-- Server side: shows that an upgrade or a hammer undo worked, with animations,
-- effects and sounds the game already has. Each plays once per upgrade.
local M = {}

local HAMMER_SOUND = "dontstarve/wilson/hit"
local RATTLE_SOUND = "dontstarve/common/together/chest_retrap"

-- Effects are { prefab, scale, frames to wait }. No two containers share one,
-- except a chest with the Elastispacer: any of those gets the moon's.
local DUST = { { "sand_puff_large_back", 0.7 }, { "sand_puff_large_front", 0.7 } }
local SPLINTERS = { { "wood_splinter_jump", 1.5 } }
local ASH = { { "erode_ash", 1.5 } }
-- The undo of a container this mod doesn't know, small enough not to hide it.
local SMOKE = { { "small_puff", 0.45 } }

-- Chests, by animation bank, since skins keep the bank and a missing animation
-- would hide the chest.
--   up, from: the animation it plays when built (or rebuilt, for a chest with
--     the Elastispacer), from the frame where it's whole again: before that it
--     isn't there, which looks like losing a chest that holds your things.
--   rattle: first shakes this many times, like the chests of the ruins.
--   down: when hit. sound: when built, for chests that don't carry their own.
--   upfx, downfx: effects on top.
local BANKS = {
    chest = {
        up = "place", from = 9, rattle = 2, down = "hit",
        sound = "dontstarve/common/chest_craft",
        downfx = SPLINTERS,
    },
    chest_upgraded = {
        up = "rebuild", from = 4, rattle = 2, down = "hit",
        sound = "dontstarve/common/chest_craft",
        upfx = { { "halloween_moonpuff", 0.8 } }, downfx = SPLINTERS,
    },
    dragonfly_chest = {
        up = "place", from = 4, down = "hit",
        sound = "dontstarve/common/dragonfly_chest_craft",
        upfx = { { "halloween_firepuff_1", 0.9 } }, downfx = ASH,
    },
    dragonfly_chest_upgraded = {
        up = "rebuild", from = 4, down = "hit",
        sound = "dontstarve/common/dragonfly_chest_craft",
        upfx = { { "halloween_moonpuff", 1 } }, downfx = ASH,
    },
    icebox = {
        up = "place", from = 9, down = "hit",
        sound = "dontstarve/common/icebox_craft",
        upfx = { { "splash_snow_fx", 0.8 } }, downfx = { { "mining_ice_fx", 1 } },
    },
    saltbox = {
        up = "place", from = 14, down = "hit",
        sound = "saltydog/common/saltbox/place",
        upfx = { { "quagmire_salting_plate_fx", 1.3 }, { "icing_splash_fx_low", 1, 4 } },
        downfx = { { "mining_fx", 1 } },
    },
    fish_box = {
        up = "place", from = 6, down = "hit_closed",
        sound = "hookline/common/fishbox/place",
        upfx = { { "frogsplash", 1.5, 4 }, { "crab_king_bubble1", 1, 6 } },
        downfx = { { "frogsplash", 0.8 } },
    },
}
local HIT_FRAMES = 13 -- of "hit", in the banks that rattle

-- Backpacks have a single pose, so all of it is effects, where they land.
--   sound: with the upgrade's.
local PACKS = {
    backpack = { upfx = DUST, downfx = { { "fx_grass_boat_fluff", 1.3 } } },
    piggyback = {
        upfx = { { "mudpuddle_splash", 0.9 } }, downfx = { { "slide_puff", 1 } },
        sound = "dontstarve/pig/oink",
    },
    icepack = { -- the flakes take a while to show
        upfx = { { "halloween_firepuff_cold_2", 0.8 }, { "crab_king_icefx", 0.8 } }, downfx = { { "shock_fx", 0.8 } },
    },
    spicepack = {
        upfx = { { "red_leaves_chop", 1 } }, downfx = { { "sugarwood_leaf_withered_fx_chop", 0.9 } },
    },
    krampus_sack = {
        upfx = { { "statue_transition", 0.7 } }, downfx = { { "pandorachest_reset", 0.8 } },
        sound = "dontstarve/creatures/krampus/growlshort",
    },
}

-- A container another mod registered.
local UNKNOWN = { upfx = DUST, downfx = SMOKE }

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
local function SpawnOn(inst, prefab, scale)
    if not inst:IsValid() or inst:IsInLimbo() then
        return
    end
    local fx = SpawnPrefab(prefab)
    if fx ~= nil then
        fx.entity:SetParent(inst.entity)
        fx.Transform:SetScale(scale, scale, scale)
    end
end

local function PlayFx(inst, list)
    for _, fx in ipairs(list or {}) do
        if fx[3] ~= nil then
            inst:DoTaskInTime(fx[3] * FRAMES, SpawnOn, fx[1], fx[2])
        else
            SpawnOn(inst, fx[1], fx[2])
        end
    end
end

local function PlaySound(inst, sound)
    if inst.SoundEmitter ~= nil then
        inst.SoundEmitter:PlaySound(sound)
    end
end

-- The upgrade happens as the pack comes off, before it's dropped: wait for it
-- to touch the ground.
local function OnLanding(inst, fn)
    inst:DoTaskInTime(0, function()
        local item = inst.components.inventoryitem
        if item == nil or item.is_landed then
            fn()
            return
        end
        if item:IsHeld() then
            return
        end
        -- Picked up in the air, or never landing: nothing left for a later drop.
        local task, OnLanded
        local function Stop()
            task:Cancel()
            inst:RemoveEventCallback("on_landed", OnLanded)
            inst:RemoveEventCallback("onputininventory", Stop)
        end
        OnLanded = function()
            Stop()
            fn()
        end
        task = inst:DoTaskInTime(LANDING, Stop)
        inst:ListenForEvent("on_landed", OnLanded)
        inst:ListenForEvent("onputininventory", Stop)
    end)
end

-- The sewing kit's sound, heard only by the player who wore the pack.
local function SewSound(owner)
    local classified = owner ~= nil and owner.player_classified or nil
    if classified ~= nil and classified.repairevent ~= nil then
        classified.repairevent:push()
    end
end

-- The end of the build animation, with its sound and effects.
local function Rebuild(inst, entry)
    inst.AnimState:PlayAnimation(entry.up)
    inst.AnimState:SetFrame(entry.from)
    inst.AnimState:PushAnimation("closed", false)
    PlayFx(inst, entry.upfx)
    PlaySound(inst, inst.skin_place_sound
        or type(inst.sounds) == "table" and inst.sounds.built
        or entry.sound)
end

-- Shakes, then rebuilds. Opening the chest or another upgrade or undo calls the
-- rest off, and so does whatever else changed it: burnt (which also takes its
-- container away), or the Elastispacer.
local function StopRattle(inst)
    if inst._uc_rattle ~= nil then
        inst._uc_rattle:Cancel()
        inst._uc_rattle = nil
        inst:RemoveEventCallback("onopen", StopRattle)
    end
end

local function EndRattle(inst, entry)
    StopRattle(inst)
    local anim = inst.AnimState
    if BankOf(inst) == entry and inst.components.container ~= nil
        and (anim:IsCurrentAnimation("hit") or anim:IsCurrentAnimation("closed")) then
        Rebuild(inst, entry)
    end
end

local function Rattle(inst, entry)
    inst.AnimState:PlayAnimation("hit")
    for _ = 2, entry.rattle do
        inst.AnimState:PushAnimation("hit", false)
    end
    inst.AnimState:PushAnimation("closed", false)
    PlaySound(inst, RATTLE_SOUND)
    inst:ListenForEvent("onopen", StopRattle)
    inst._uc_rattle = inst:DoTaskInTime(entry.rattle * HIT_FRAMES * FRAMES, EndRattle, entry)
end

-- way: "up" for an upgrade, "down" for the hammer undo.
function M.Play(inst, kind, way)
    if kind == "pack" then
        local entry = PACKS[inst.prefab] or UNKNOWN
        local item = inst.components.inventoryitem
        local owner = item ~= nil and item.owner or nil
        if way == "up" then
            SewSound(owner)
        end
        OnLanding(inst, function()
            PlayFx(inst, way == "up" and entry.upfx or entry.downfx)
            if way == "up" and entry.sound ~= nil then
                -- The Krampus Sack can't make a sound: whoever dropped it is near.
                PlaySound(inst.SoundEmitter ~= nil and inst or owner ~= nil and owner:IsValid() and owner or inst, entry.sound)
            end
        end)
        return
    end

    local upgradeable = inst.components.upgradeable
    if upgradeable ~= nil and upgradeable.upgradetype == UPGRADETYPES.CHEST and upgradeable.numupgrades > 0
        and not inst.components.container.infinitestacksize then
        -- Closed by the Elastispacer going on: the game plays its own dust.
        return
    end
    StopRattle(inst)
    local entry = BankOf(inst)
    if entry == nil then
        PlayFx(inst, way == "up" and UNKNOWN.upfx or UNKNOWN.downfx)
    elseif way == "down" then
        inst.AnimState:PlayAnimation(entry.down)
        inst.AnimState:PushAnimation("closed", false)
        PlayFx(inst, entry.downfx)
        PlaySound(inst, HAMMER_SOUND)
    elseif entry.rattle ~= nil then
        Rattle(inst, entry)
    else
        Rebuild(inst, entry)
    end
end

return M
