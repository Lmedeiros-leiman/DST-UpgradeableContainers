-- Server side: shows that an upgrade or a hammer undo worked, with animations,
-- effects and sounds the game already has. Each plays once per upgrade.
--
-- Each container has its own gesture for both, a list of cues at 30 frames a
-- second:
--   { frame,
--     anim, from, speed: one of the container's animations, from a frame, at a
--       speed. Then it sits closed.
--     squash = { x, y, frames }: stretches it to these factors and back.
--     sound, volume: an event or a list; built: the container's own build sound
--       if it has one (skins do), else this.
--     fx = { { prefab, scale, frames to wait } } }
-- No two of the game's containers share an effect or a sound. None is fire, ash,
-- a shock, a shadow creature or a death's puff, which mean danger or loss here.
-- The container never disappears: "place" starts where it's whole again, or it
-- would look like losing a chest that holds your things. Volumes even out the
-- events' own, which run from 0.04 to 1.
local M = {}

local TAP = "turnoftides/common/together/boat/repair_with_wood"
local KNOT = "rifts4/rope_bridge/place"
local CHAIN = "dontstarve/creatures/together/klaus/chain_foley"
local PAT = "aqol/new_test/cloth"

-- Shaken harder and harder by the hammering, then the lid pops and drops shut.
-- The build sound's knocks fall on the last shake, the pop and the landing.
local function Chest(...)
    return {
        up = {
            { 0, anim = "hit", from = 1, sound = TAP, volume = 0.8, squash = { 1.03, 0.97, 5 } },
            { 9, anim = "hit", from = 1, sound = TAP, squash = { 1.05, 0.94, 5 } },
            { 14, sound = "dontstarve/common/chest_craft", built = true, volume = 0.7 },
            { 16, anim = "hit", from = 1, squash = { 1.08, 0.9, 4 } },
            ...
        },
        -- A knock, the lid hops and clatters shut.
        down = {
            { 0, anim = "hit", from = 1, sound = "dontstarve/wilson/hit_wood", volume = 0.8, fx = { { "wood_splinter_jump", 1.2 } } },
            { 3, anim = "open", from = 1 },
            { 7, anim = "close", from = 3 },
            { 8, sound = "aqol/new_test/wood", volume = 0.6, squash = { 0.94, 0.9, 9 } },
        },
    }
end

-- A sleepy dragon: breathes in, yawns, and its jaw drops shut.
local function ScaledChest(...)
    return {
        up = {
            ...
        },
        -- Sags, and loses a few scales.
        down = {
            { 0, anim = "hit", from = 2, speed = 0.8, sound = "dontstarve/wilson/hit_scalemail", fx = { { "uc_scale_fall", 1.25, 1 } } },
            { 5, squash = { 1.07, 0.83, 15 } },
        },
    }
end
local SNORE = "dontstarve_DLC001/creatures/dragonfly/sleep_pre"
local SCALED = "dontstarve/common/dragonfly_chest_craft"

-- Chests, by animation bank, since skins keep the bank and a missing animation
-- would hide the chest. The *_upgraded ones have the Elastispacer.
local BANKS = {
    chest = Chest(
        { 21, anim = "place", from = 9, speed = 0.72, squash = { 1.04, 1.14, 7 } },
        { 28, anim = "place", from = 14, squash = { 1.15, 1.03, 8 } }
    ),
    chest_upgraded = Chest(
        { 21, anim = "rebuild", from = 4, speed = 1.58, squash = { 1.03, 1.08, 7 }, fx = { { "uc_moon_burst", 0.8 } } },
        { 28, anim = "rebuild", from = 15, squash = { 1.11, 1.03, 8 } }
    ),
    dragonfly_chest = ScaledChest(
        { 0, sound = SNORE, squash = { 1.06, 1.22, 28 } },
        { 18, anim = "open", from = 1, speed = 0.5, sound = SCALED, built = true, volume = 0.45 },
        { 25, anim = "close", from = 3 },
        { 27, squash = { 1.14, 0.86, 16 }, fx = { { "slide_puff", 1.3 }, { "uc_gold_sparkle", 1, 2 } } }
    ),
    dragonfly_chest_upgraded = ScaledChest(
        { 0, sound = SNORE, squash = { 1.05, 1.16, 28 } },
        { 17, anim = "rebuild", from = 7, sound = SCALED, built = true, volume = 0.45 },
        { 26, squash = { 1.06, 0.92, 16 }, fx = { { "uc_moon_burst", 1.2 }, { "uc_gold_sparkle", 1, 8 } } }
    ),
    -- Both start with the door closing, on the thud the game plays for it.
    icebox = {
        -- The door springs open crackling, two knocks, and it slams: snow.
        up = {
            { 0, anim = "close", speed = 0.8 },
            { 8, anim = "open", from = 1, speed = 0.5, sound = "dontstarve/winter/pondfreeze" },
            { 17, sound = "dontstarve/common/icebox_craft", built = true, volume = 0.6, squash = { 1.1, 0.9, 4 } },
            { 20, anim = "open", from = 6, speed = 0.1 },
            { 21, squash = { 1.1, 0.9, 4 } },
            { 23, anim = "close", from = 1 },
            { 26, anim = "close", from = 4, speed = 0.5, fx = { { "uc_snow_burst", 0.9 } } },
            { 29, squash = { 1.12, 1.12, 13 } },
        },
        -- Shut too hard: ice breaks off, the gears clink.
        down = {
            { 0, anim = "close", speed = 0.7 },
            { 6, anim = "close", from = 4, sound = "dontstarve_DLC001/common/iceboulder_hit", fx = { { "mining_ice_fx", 1.35 } } },
            { 8, anim = "hit", from = 2, speed = 0.7, squash = { 0.92, 0.9, 13 } },
            { 10, sound = "rifts5/generic_metal/mult_small_misc" },
        },
    },
    -- Both let the lid land first, as it closes.
    saltbox = {
        -- Too full: pops its lid in a spray of salt.
        up = {
            { 0, anim = "close", from = 3 },
            { 10, anim = "open", from = 1 },
            { 16, sound = "meta4/fancy_saltlick/repair", volume = 0.7 },
            { 18, anim = "place", from = 14, speed = 0.7, fx = { { "icing_splash_fx_full", 0.9 } } },
            { 24, sound = "dontstarve/common/repair_stonefurniture", volume = 0.8 },
            { 30, squash = { 1.12, 1.1, 9 } },
        },
        -- Lumps of salt crack off.
        down = {
            { 0, anim = "close", from = 3 },
            { 11, anim = "hit", from = 1, sound = "dontstarve/common/salt_lick_hit", squash = { 0.92, 0.9, 11 }, fx = { { "snowball_shatter_fx", 0.75 } } },
        },
    },
    fish_box = {
        -- The rope hauls it wider, a fish splashes, the lid rolls shut.
        up = {
            { 0, anim = "open", from = 3, speed = 1.3, sound = "turnoftides/common/together/boat/mast/sail_up", squash = { 1.16, 0.9, 10 } },
            { 10, anim = "splash", sound = "turnoftides/common/together/water/splash/jump_small", squash = { 0.97, 1.14, 8 }, fx = { { "uc_fish_splash", 1.2 } } },
            { 19, anim = "close", from = 1, speed = 0.9, sound = "hookline/common/fishbox/close" },
        },
        -- The rope slips: it draws in and drops back with a gulp.
        down = {
            { 0, anim = "hit_closed", sound = "turnoftides/common/together/boat/mast/sail_down", squash = { 0.84, 1.12, 9 } },
            { 8, anim = "hit_closed", from = 2, sound = { "dontstarve/wilson/hit_metal", "turnoftides/common/together/water/submerge/small" }, volume = 0.65, squash = { 1.09, 0.9, 8 }, fx = { { "uc_tub_bubbles", 0.95 } } },
        },
    },
}

-- Backpacks have a single pose. Theirs start where they land.
local PACKS = {
    backpack = {
        -- Grass pulled in, cinched with two knots.
        up = {
            { 0, sound = "dontstarve/wilson/pickup_reeds", squash = { 1.14, 0.84, 11 }, fx = { { "uc_grass_pull", 0.7 } } },
            { 11, squash = { 0.87, 1.17, 7 } },
            { 14, sound = KNOT, volume = 0.8 },
            { 18, squash = { 0.85, 1.27, 7 } },
            { 21, sound = KNOT },
            { 25, squash = { 1.16, 1, 9 } },
        },
        -- A knot gives, and it slumps.
        down = {
            { 0, sound = "aqol/new_test/vegetation_grassy", volume = 0.4, squash = { 0.92, 1.12, 6 }, fx = { { "fx_grass_boat_fluff", 1.3 } } },
            { 6, sound = "dontstarve/wilson/hit_straw", volume = 0.8, squash = { 1.2, 0.8, 13 } },
        },
    },
    piggyback = {
        -- Crouches, swells, and flops back into its own mud.
        up = {
            { 0, squash = { 1.1, 0.86, 6 } },
            { 6, squash = { 1.35, 1.4, 14 } },
            { 9, sound = "dontstarve/pig/oink" },
            { 20, sound = "aqol/new_test/squidgy", volume = 0.7, squash = { 1.2, 0.84, 8 }, fx = { { "uc_mud_splash", 0.5, 1 } } },
            { 28, squash = { 0.96, 1.06, 6 } },
        },
        -- A hiccup, and a layer of hide peels off.
        down = {
            { 0, squash = { 0.92, 1.1, 5 } },
            { 2, sound = "dontstarve/pig/grunt" },
            { 5, squash = { 0.85, 0.72, 12 }, fx = { { "uc_hide_peel", 0.8 } } },
            { 17, squash = { 0.97, 1.04, 5 } },
        },
    },
    icepack = {
        -- The gears catch, it shivers, fluffs up and vents cold air.
        up = {
            { 0, sound = "rifts5/generic_metal/ratchet", volume = 0.8, squash = { 1.09, 0.94, 4 } },
            { 4, squash = { 0.92, 1.07, 4 } },
            { 8, squash = { 1.12, 0.9, 4 } },
            { 12, squash = { 1.2, 1.22, 14 } },
            { 17, sound = "rifts5/wagstaff_boss/steam_burst", volume = 0.35, fx = { { "uc_cold_vent", 0.5 } } },
            { 26, squash = { 1.08, 0.92, 8 } },
        },
        -- A part clunks loose, and it sheds.
        down = {
            { 0, squash = { 1.15, 0.78, 10 } },
            { 3, sound = "rifts5/generic_metal/clunk", volume = 0.8, fx = { { "uc_fur_tufts", 0.7 } } },
            { 4, sound = "yotr_2023/common/pillow_hit_beefalowool", volume = 0.3 },
            { 10, squash = { 0.95, 1.06, 7 } },
        },
    },
    spicepack = {
        -- Patted, plumps up in turmeric and paprika, a lid closes.
        up = {
            { 0, sound = PAT, volume = 0.7, squash = { 1.15, 0.82, 7 } },
            { 7, sound = "aqol/new_test/grainy", volume = 0.6, squash = { 0.9, 1.22, 11 }, fx = { { "uc_turmeric_puff", 0.36, 1 }, { "uc_paprika_puff", 0.24, 4 } } },
            { 17, sound = "dontstarve/common/together/portable/spicer/lid_close", volume = 0.55 },
            { 18, squash = { 1.1, 0.92, 9 } },
        },
        -- Pressed flat: dried pepper jumps out.
        down = {
            { 0, sound = PAT, volume = 0.7, squash = { 1.14, 0.76, 12 }, fx = { { "uc_pepper_flakes", 0.8, 3 } } },
            { 3, sound = "aqol/new_test/vegetation_firm" },
            { 12, squash = { 1.05, 0.94, 8 } },
        },
    },
    krampus_sack = {
        -- Slurps the rope down and swells against its chains. Then shifts once
        -- more, by itself.
        up = {
            { 0, sound = "dontstarve/creatures/together/antlion/swallow", volume = 0.8, squash = { 0.87, 1.2, 10 }, fx = { { "uc_rope_in", 0.8 } } },
            { 10, squash = { 1.3, 1.08, 12 } },
            { 14, sound = CHAIN },
            { 26, sound = CHAIN, volume = 0.7, squash = { 1.1, 0.91, 7 } },
        },
        -- Coughs it back up.
        down = {
            { 0, sound = "dontstarve/creatures/krampus/bag_foley", squash = { 1.15, 0.82, 7 }, fx = { { "uc_rope_out", 0.8, 2 } } },
            { 7, squash = { 0.9, 1.16, 8 } },
            { 8, sound = "dontstarve/creatures/krampus/bag_swing", volume = 0.7 },
            { 15, squash = { 1.07, 0.92, 7 } },
        },
    },
}

-- A container another mod registered.
local UNKNOWN = {
    up = { { 0, sound = PAT, volume = 0.7, squash = { 1.1, 1.1, 12 }, fx = { { "slide_puff", 1 } } } },
    down = { { 0, sound = PAT, volume = 0.5, squash = { 0.93, 0.9, 12 }, fx = { { "slide_puff", 0.6 } } } },
}

-- The game's animations in other colors, from a later frame or without their
-- sound, added to its own effects (fx.lua).
local function Fx(name, bank, build, anim, opts)
    opts = opts or {}
    local tint = opts.tint
    return {
        name = name,
        bank = bank,
        build = build,
        anim = anim,
        bloom = opts.bloom,
        tint = tint ~= nil and Vector3(tint[1], tint[2], tint[3]) or nil,
        tintalpha = opts.alpha,
        fn = function(inst)
            inst.AnimState:SetFinalOffset(opts.behind and -1 or 1)
            if opts.from ~= nil then
                inst.AnimState:SetFrame(opts.from)
            end
            if opts.speed ~= nil then
                inst.AnimState:SetDeltaTimeMultiplier(opts.speed)
            end
        end,
        onrecyclefn = opts.speed ~= nil and function(inst)
            inst.AnimState:SetDeltaTimeMultiplier(1)
        end or nil,
    }
end
local HEMP = { 0.93, 0.86, 0.64 }
M.FX = {
    Fx("uc_moon_burst", "fx_moon_tea", "moon_tea_fx", "puff", { bloom = true }),
    Fx("uc_gold_sparkle", "carnival_sparkle", "carnival_sparkle", "sparkle", { tint = { 1, 0.8, 0.3 } }),
    Fx("uc_scale_fall", "tree_petal_fx", "tree_petal_fx", "chop", { tint = { 1, 0.5, 0.12 }, from = 6 }),
    Fx("uc_snow_burst", "splash", "splash_snow", "idle", { from = 2 }),
    Fx("uc_fish_splash", "splash", "splash", "splash"),
    Fx("uc_tub_bubbles", "Bubble_fx", "crab_king_bubble_fx", "bubbles_3", { from = 8 }),
    Fx("uc_grass_pull", "grass", "grass1", "picking", { behind = true }),
    Fx("uc_mud_splash", "mudsplash", "mudsplash", "anim"),
    Fx("uc_hide_peel", "wetpouch", "wetpouch", "unwrap", { tint = { 0.74, 0.6, 0.62 }, from = 1 }),
    Fx("uc_cold_vent", "wagpunk_fx", "wagpunk_fx", "armor_powerup", { tint = { 0.85, 0.97, 1 } }),
    Fx("uc_fur_tufts", "pillow_equipment_fx", "pillow_equipment_fx", "debris_beefalowool", { tint = { 0.93, 0.95, 1 } }),
    Fx("uc_turmeric_puff", "cavein_dust_fx", "cavein_dust_fx", "dust_high", { tint = { 0.95, 0.68, 0.2 }, alpha = 0.9, from = 23 }),
    Fx("uc_paprika_puff", "cavein_dust_fx", "cavein_dust_fx", "dust_high", { tint = { 0.85, 0.36, 0.15 }, alpha = 0.9, from = 22 }),
    Fx("uc_pepper_flakes", "rose_petals_fx", "rose_petals_fx", "fall", { speed = 1.8 }), -- drift down for 3.5 s
    Fx("uc_rope_in", "attune_fx", "attune_fx", "attune_in", { tint = HEMP, from = 3 }),
    Fx("uc_rope_out", "attune_fx", "attune_fx", "attune_out", { tint = HEMP, from = 3 }),
}

-- A pack taken off is thrown up and lands within this many seconds. Its gesture
-- waits a little more, or it would look like part of the fall.
local LANDING = 2
local AFTER_LANDING = 5 * FRAMES

-- Ends any gesture, in frames: with nobody near, animations stand still.
local LONGEST = 60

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
local function SpawnOn(inst, run, prefab, scale)
    if inst._uc_gesture ~= run or inst:IsInLimbo() then
        return
    end
    local fx = SpawnPrefab(prefab)
    if fx ~= nil then
        fx.entity:SetParent(inst.entity)
        fx.Transform:SetScale(scale, scale, scale)
    end
end

local function PlaySound(inst, cue, owner)
    -- The Krampus Sack can't make a sound: whoever dropped it is near.
    local source = inst.SoundEmitter ~= nil and inst or owner ~= nil and owner:IsValid() and owner or nil
    if source == nil or source.SoundEmitter == nil then
        return
    end
    local sound = cue.sound
    if cue.built then
        sound = inst.skin_place_sound or type(inst.sounds) == "table" and inst.sounds.built or sound
    end
    for _, event in ipairs(type(sound) == "table" and sound or { sound }) do
        source.SoundEmitter:PlaySound(event, nil, cue.volume)
    end
end

-- Puts back the size and speed a gesture changed, and drops the rest of it.
local function Stop(inst)
    local run = inst._uc_gesture
    if run == nil then
        return
    end
    inst._uc_gesture = nil
    run.task:Cancel()
    inst:RemoveEventCallback("onopen", Stop)
    inst:RemoveEventCallback("onputininventory", Stop)
    inst:RemoveEventCallback("worked", Stop)
    inst.Transform:SetScale(run.x, run.y, run.z)
    if run.anim ~= nil then
        inst.AnimState:SetDeltaTimeMultiplier(1)
    end
end

-- Something else changed the chest: burnt (which also takes its container
-- away), the Elastispacer, or an animation of the game's own.
local function Changed(inst, run)
    local anim = inst.AnimState
    return BankOf(inst) ~= run.entry or inst.components.container == nil
        or not (anim:IsCurrentAnimation("closed") or anim:IsCurrentAnimation("close")
            or run.anim ~= nil and anim:IsCurrentAnimation(run.anim))
end

local function Step(inst, run)
    if run.entry ~= nil and run.frame > 0 and Changed(inst, run) then
        Stop(inst)
        return
    end
    local cue = run.cues[run.next]
    while cue ~= nil and cue[1] <= run.frame do
        if cue.anim ~= nil then
            run.anim = cue.anim
            inst.AnimState:SetDeltaTimeMultiplier(cue.speed or 1)
            inst.AnimState:PlayAnimation(cue.anim)
            inst.AnimState:SetFrame(cue.from or 0)
            inst.AnimState:PushAnimation("closed", false)
        end
        if cue.squash ~= nil then
            run.squash, run.since = cue.squash, run.frame
        end
        if cue.sound ~= nil then
            PlaySound(inst, cue, run.owner)
        end
        for _, fx in ipairs(cue.fx or {}) do
            if fx[3] ~= nil then
                inst:DoTaskInTime(fx[3] * FRAMES, SpawnOn, run, fx[1], fx[2])
            else
                SpawnOn(inst, run, fx[1], fx[2])
            end
        end
        run.next = run.next + 1
        cue = run.cues[run.next]
    end
    if run.squash ~= nil then
        local t = (run.frame - run.since) / run.squash[3]
        local k = t < 1 and math.sin(math.pi * t) or 0
        inst.Transform:SetScale(run.x * (1 + (run.squash[1] - 1) * k), run.y * (1 + (run.squash[2] - 1) * k), run.z)
        if t >= 1 then
            run.squash = nil
        end
    end
    local moving = run.anim ~= nil and inst.AnimState:IsCurrentAnimation(run.anim)
    if run.frame >= LONGEST and moving then
        inst.AnimState:PlayAnimation("closed")
        moving = false
    end
    if cue == nil and run.squash == nil and not moving then
        Stop(inst)
        return
    end
    run.frame = run.frame + 1
end

-- Opening or hitting the chest, picking the pack up, or another upgrade or undo
-- calls the rest off. entry: the chest's, which has animations to watch.
local function Start(inst, cues, entry, owner)
    Stop(inst)
    local x, y, z = inst.Transform:GetScale()
    local run = { cues = cues, entry = entry, owner = owner, x = x, y = y, z = z, frame = 0, next = 1 }
    inst._uc_gesture = run
    inst:ListenForEvent("onopen", Stop)
    inst:ListenForEvent("onputininventory", Stop)
    inst:ListenForEvent("worked", Stop)
    run.task = inst:DoPeriodicTask(FRAMES, Step, nil, run)
    Step(inst, run)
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
        local function Cancel()
            if task ~= nil then
                task:Cancel()
            end
            inst:RemoveEventCallback("on_landed", OnLanded)
            inst:RemoveEventCallback("onputininventory", Cancel)
        end
        OnLanded = function()
            if task ~= nil then
                task:Cancel()
            end
            inst:RemoveEventCallback("on_landed", OnLanded)
            task = inst:DoTaskInTime(AFTER_LANDING, function()
                Cancel()
                fn()
            end)
        end
        inst:ListenForEvent("onputininventory", Cancel)
        if item == nil or item.is_landed then
            OnLanded()
        else
            task = inst:DoTaskInTime(LANDING, Cancel)
            inst:ListenForEvent("on_landed", OnLanded)
        end
    end)
end

-- way: "up" for an upgrade, "down" for the hammer undo.
function M.Play(inst, kind, way)
    if kind == "pack" then
        local item = inst.components.inventoryitem
        local owner = item ~= nil and item.owner or nil
        OnLanding(inst, function()
            if not inst:IsInLimbo() then -- hidden without being picked up
                Start(inst, (PACKS[inst.prefab] or UNKNOWN)[way], nil, owner)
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
    local entry = BankOf(inst)
    Start(inst, (entry or UNKNOWN)[way], entry)
end

return M
