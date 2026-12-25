-- Server side: shows that an upgrade or a hammer undo worked, with animations,
-- effects and sounds the game already has. Each plays once per upgrade.
local M = {}

local HAMMER_SOUND = "dontstarve/wilson/hit"
local RATTLE_SOUND = "dontstarve/common/together/chest_retrap"

-- Effects are { prefab, scale, frames to wait }. No two containers share one:
-- a chest with the Elastispacer adds the moon's to what it already has. None is
-- fire, ash, a shock or a shadow creature, which mean danger or loss here.
local DUST = { { "sand_puff_large_back", 0.7 }, { "sand_puff_large_front", 0.7 } }
local SPLINTERS = { { "wood_splinter_jump", 1.3 } }
local CHIPS = { { "wood_splinter_drill", 2.2 } }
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
        upfx = { { "uc_moon_burst", 0.8 } }, downfx = SPLINTERS,
    },
    dragonfly_chest = {
        up = "place", from = 4, down = "hit",
        sound = "dontstarve/common/dragonfly_chest_craft",
        upfx = { { "uc_gold_sparkle", 1.3, 2 } }, downfx = CHIPS,
    },
    dragonfly_chest_upgraded = {
        up = "rebuild", from = 4, down = "hit",
        sound = "dontstarve/common/dragonfly_chest_craft",
        upfx = { { "uc_moon_burst", 1 } }, downfx = CHIPS,
    },
    icebox = {
        up = "place", from = 9, down = "hit",
        sound = "dontstarve/common/icebox_craft",
        upfx = { { "splash_snow_fx", 0.8 } }, downfx = { { "mining_ice_fx", 1.35 } },
    },
    saltbox = {
        up = "place", from = 14, down = "hit",
        sound = "saltydog/common/saltbox/place",
        upfx = { { "quagmire_salting_plate_fx", 1.3 }, { "icing_splash_fx_low", 1, 4 } },
        downfx = { { "mining_fx", 1.25 } },
    },
    fish_box = {
        up = "place", from = 6, down = "hit_closed",
        sound = "hookline/common/fishbox/place",
        upfx = { { "frogsplash", 1.5, 4 } },
        downfx = { { "crab_king_bubble1", 1.4 } },
    },
}
local HIT_FRAMES = 13 -- of "hit", in the banks that rattle

-- Backpacks have a single pose, so theirs is effects, where they land.
--   swell, shrink: the pack itself grows or shrinks to this and back.
--   sound: with the upgrade.
local PACKS = {
    backpack = { upfx = DUST, downfx = { { "fx_grass_boat_fluff", 1.3 } } },
    piggyback = {
        swell = 1.35, upfx = { { "mudpuddle_splash", 0.5 } }, sound = "dontstarve/pig/oink",
        shrink = 0.75, downfx = { { "bundle_unwrap", 0.7 } },
    },
    icepack = { -- the flakes take a while to show
        upfx = { { "uc_cold_puff", 0.8 }, { "crab_king_icefx", 0.8 } },
        downfx = { { "mining_moonglass_fx", 1.3 } },
    },
    spicepack = {
        upfx = { { "uc_spice_cloud", 0.35 } }, sound = "dontstarve/common/together/portable/spicer/lid_close",
        downfx = { { "red_leaves_chop", 1.2 } },
    },
    krampus_sack = {
        upfx = { { "shadow_puff_large_back", 0.75 }, { "uc_haze_front", 0.75 } },
        sound = "dontstarve/creatures/krampus/bag_drop",
        downfx = { { "pandorachest_reset", 0.8 } },
    },
}

-- The game's animations in other colors or without their sound, added to its
-- own effects (fx.lua).
M.FX = {
    {
        name = "uc_haze_front", -- shadow_puff_large_front, which sounds like a death
        bank = "sand_puff",
        build = "sand_puff",
        anim = "forage_out",
        transform = Vector3(1.5, 1.5, 1.5),
        tint = Vector3(0, 0, 0),
        tintalpha = 0.5,
        fn = function(inst)
            inst.AnimState:SetFinalOffset(2)
            inst.AnimState:Hide("back")
        end,
        onrecyclefn = function(inst) inst.AnimState:Show("back") end,
    },
    {
        name = "uc_moon_burst", -- halloween_moonpuff, which sounds like fuel on a fire
        bank = "fx_moon_tea",
        build = "moon_tea_fx",
        anim = "puff",
        bloom = true,
        fn = function(inst) inst.AnimState:SetFinalOffset(3) end,
    },
    {
        name = "uc_cold_puff", -- halloween_firepuff_cold_2, the same
        bank = "halloween_embers_cold",
        build = "halloween_embers_cold",
        anim = "puff_2",
        bloom = true,
        fn = function(inst) inst.AnimState:SetFinalOffset(3) end,
    },
    {
        name = "uc_gold_sparkle",
        bank = "carnival_sparkle",
        build = "carnival_sparkle",
        anim = "sparkle",
        tint = Vector3(1, 0.8, 0.3),
        fn = function(inst) inst.AnimState:SetFinalOffset(1) end,
    },
    {
        name = "uc_spice_cloud", -- paprika
        bank = "cavein_dust_fx",
        build = "cavein_dust_fx",
        anim = "dust_low",
        tint = Vector3(1, 0.45, 0.2),
        fn = function(inst)
            inst.AnimState:SetFinalOffset(1)
            inst.AnimState:SetFrame(14) -- already a cloud, about to open
        end,
    },
}

-- A container another mod registered.
local UNKNOWN = { upfx = DUST, downfx = SMOKE }

-- A pack taken off is thrown up and lands within this many seconds. Its effect
-- waits a little more, or it would look like dust from the fall.
local LANDING = 2
local AFTER_LANDING = 5 * FRAMES
local SWELL_FRAMES = 14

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
-- to settle on the ground. Picked up before that, or never landing: nothing, and
-- nothing left for a later drop.
local function OnLanding(inst, fn)
    inst:DoTaskInTime(0, function()
        local item = inst.components.inventoryitem
        if item ~= nil and item:IsHeld() then
            return
        end
        local task, OnLanded
        local function Stop()
            if task ~= nil then
                task:Cancel()
            end
            inst:RemoveEventCallback("on_landed", OnLanded)
            inst:RemoveEventCallback("onputininventory", Stop)
        end
        OnLanded = function()
            if task ~= nil then
                task:Cancel()
            end
            inst:RemoveEventCallback("on_landed", OnLanded)
            task = inst:DoTaskInTime(AFTER_LANDING, function()
                Stop()
                fn()
            end)
        end
        inst:ListenForEvent("onputininventory", Stop)
        if item == nil or item.is_landed then
            OnLanded()
        else
            task = inst:DoTaskInTime(LANDING, Stop)
            inst:ListenForEvent("on_landed", OnLanded)
        end
    end)
end

-- The sewing kit's sound, heard only by the player who wore the pack.
local function SewSound(owner)
    local classified = owner ~= nil and owner:IsValid() and owner.player_classified or nil
    if classified ~= nil and classified.repairevent ~= nil then
        classified.repairevent:push()
    end
end

-- Grows (or shrinks) to `peak` times its size and back, or straight back if
-- someone picks it up.
local function Swell(inst, peak)
    local x, y, z = inst.Transform:GetScale()
    local frame, task = 0, nil
    local function Stop()
        task:Cancel()
        inst:RemoveEventCallback("onputininventory", Stop)
        inst.Transform:SetScale(x, y, z)
    end
    task = inst:DoPeriodicTask(FRAMES, function()
        frame = frame + 1
        if frame >= SWELL_FRAMES then
            Stop()
            return
        end
        local k = 1 + (peak - 1) * math.sin(math.pi * frame / SWELL_FRAMES)
        inst.Transform:SetScale(x * k, y * k, z * k)
    end)
    inst:ListenForEvent("onputininventory", Stop)
end

local function PlayPack(inst, entry, way, owner)
    if inst:IsInLimbo() then
        return -- hidden without being picked up
    end
    local up = way == "up"
    PlayFx(inst, up and entry.upfx or entry.downfx)
    local peak = up and entry.swell or not up and entry.shrink or nil
    if peak ~= nil then
        Swell(inst, peak)
    end
    if up then
        SewSound(owner)
    end
    local sound = not up and HAMMER_SOUND or entry.sound
    if sound ~= nil then
        -- The Krampus Sack can't make a sound: whoever dropped it is near.
        PlaySound(inst.SoundEmitter ~= nil and inst or owner ~= nil and owner:IsValid() and owner or inst, sound)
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
        local item = inst.components.inventoryitem
        local owner = item ~= nil and item.owner or nil
        OnLanding(inst, function()
            PlayPack(inst, PACKS[inst.prefab] or UNKNOWN, way, owner)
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
