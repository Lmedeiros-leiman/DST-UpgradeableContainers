-- Server-side checks inside the game. Not shipped (tools/pack.sh copies only the mod).
-- Run on a local dedicated server with the mod on default options, from its console:
--   dofile("<mod root>/tests/ingame.lua")          -- phase 1, ends with c_save()
--   c_reset()  then  rawset(_G, "UCTEST_PHASE", 2) dofile(...)   -- phase 2: what loaded back
-- Each check prints "UCTEST PASS name" or "UCTEST FAIL name: why".

local function report(name, ok, why)
    print(ok and ("UCTEST PASS " .. name) or ("UCTEST FAIL " .. name .. ": " .. tostring(why)))
end
local function check(name, fn)
    local ok, err = pcall(fn)
    report(name, ok, err)
end
local function eq(a, b, what)
    if a ~= b then error((what or "value") .. ": expected " .. tostring(b) .. ", got " .. tostring(a), 2) end
end
local function within(a, lo, hi, what)
    if a == nil or a < lo or a > hi then error((what or "value") .. ": expected " .. lo .. ".." .. hi .. ", got " .. tostring(a), 2) end
end

local function stack(prefab, n)
    local item = SpawnPrefab(prefab)
    if n and n > 1 then item.components.stackable:SetStackSize(n) end
    return item
end
local function put(container, slot, prefab, n)
    assert(container:GiveItem(stack(prefab, n), slot, nil, false), "could not put " .. prefab .. " in slot " .. slot)
end
local function at(container, slot)
    local item = container.slots[slot]
    return item and item.prefab, item and item.components.stackable and item.components.stackable:StackSize() or (item and 1)
end

-- Items lying on the ground near a point, by prefab.
local function ground(x, z, r)
    local out = {}
    for _, e in ipairs(TheSim:FindEntities(x, 0, z, r or 7, { "_inventoryitem" }, { "INLIMBO" })) do
        local n = e.components.stackable and e.components.stackable:StackSize() or 1
        out[e.prefab] = (out[e.prefab] or 0) + n
    end
    return out
end

-- Land spots around the portal, far enough apart that drops don't mix.
local spots = {}
do
    local portal = c_findnext("multiplayer_portal")
    local px, _, pz = portal.Transform:GetWorldPosition()
    local map = TheWorld.Map
    for r = 20, 400, 16 do
        for a = 0, 345, 15 do
            local x, z = px + r * math.cos(math.rad(a)), pz + r * math.sin(math.rad(a))
            local ok = true
            for dx = -8, 8, 4 do
                for dz = -8, 8, 4 do
                    ok = ok and map:IsPassableAtPoint(x + dx, 0, z + dz) and not map:IsOceanAtPoint(x + dx, 0, z + dz)
                end
            end
            if ok then
                local far = true
                for _, s in ipairs(spots) do
                    far = far and (s.x - x) ^ 2 + (s.z - z) ^ 2 > 26 * 26
                end
                if far then spots[#spots + 1] = { x = x, z = z } end
            end
        end
    end
end
local nextspot = 0
local function spawn(prefab)
    nextspot = nextspot + 1
    local s = assert(spots[nextspot], "out of land spots")
    local inst = SpawnPrefab(prefab)
    inst.Transform:SetPosition(s.x, 0, s.z)
    return inst, s.x, s.z
end

local function close(inst)
    inst:PushEvent("onclose", {})
end
local function fill_ring(container, cols, rows, material)
    for r = 1, rows do
        for c = 1, cols do
            if r == 1 or r == rows or c == 1 or c == cols then
                local slot = (r - 1) * cols + c
                if container.slots[slot] == nil then put(container, slot, material) end
            end
        end
    end
end
-- One blow of a player's hammer, through the game's own action.
local function blow(inst, player, hammer)
    eq(inst:IsActionValid(ACTIONS.HAMMER, true), true, inst.prefab .. " can be hammered")
    eq(BufferedAction(player, inst, ACTIONS.HAMMER, hammer):Do(), true, inst.prefab .. " took the blow")
end
local function with_steps(inst, steps)
    inst.components.upgradeablecontainer:SetSteps(steps)
end

local rules = require("upgradeablecontainers/rules")
local function size_slots(prefab, steps)
    local def = assert(rules.DEFS[prefab], "resolved definition missing for " .. prefab)
    if def.kind == "pack" then
        return rules.size(def, steps) * def.n
    end
    local cols, rows = rules.size(def, steps)
    return cols * rows
end

-- Events seen on TheWorld, newest last.
local events = {}
for _, name in ipairs({ "upgradeablecontainer_upgraded", "upgradeablecontainer_downgraded", "upgradeablecontainer_refunded" }) do
    TheWorld:ListenForEvent(name, function(_, data)
        events[#events + 1] = { name = name, data = data }
    end)
end
local function last_event()
    return events[#events] or {}
end

if rawget(_G, "UCTEST_PHASE") ~= 2 then
    check("chest grows by rings, items keep their place, stops at 9x9", function()
        local chest = spawn("treasurechest")
        local c = chest.components.container
        for slot = 1, 9 do
            if slot == 5 then put(c, 5, "twigs", 5) else put(c, slot, "boards", 2) end
        end
        close(chest)
        eq(c.numslots, 25, "5x5")
        eq(select(1, at(c, 13)), "twigs", "center moved to 5x5 center")
        eq(select(2, at(c, 13)), 5, "twigs count")
        eq(select(2, at(c, 7)), 1, "one board left at old slot 1")
        eq(chest._uc_a:value(), 5, "absolute total cols")
        eq(chest._uc_b:value(), 5, "absolute total rows")
        fill_ring(c, 5, 5, "boards")
        close(chest)
        eq(c.numslots, 49, "7x7")
        eq(select(1, at(c, 25)), "twigs", "still in the center")
        fill_ring(c, 7, 7, "boards")
        close(chest)
        eq(c.numslots, 81, "9x9")
        fill_ring(c, 9, 9, "boards")
        close(chest)
        eq(c.numslots, 81, "no growth past 9x9")
        eq(#chest.components.upgradeablecontainer.steps, 3, "steps")
        eq(last_event().name, "upgradeablecontainer_upgraded", "event")
        eq(last_event().data.inst, chest, "event inst")
        eq(#last_event().data.steps, 3, "event steps")
    end)

    check("no upgrade with one border slot wrong", function()
        local chest = spawn("treasurechest")
        local c = chest.components.container
        for slot = 1, 9 do
            if slot ~= 5 then put(c, slot, slot == 4 and "log" or "boards") end
        end
        close(chest)
        eq(c.numslots, 9, "still 3x3")
        eq(select(1, at(c, 1)), "boards", "nothing consumed")
    end)

    check("ice box: gears on top, blue gem center, cut stone", function()
        local box = spawn("icebox")
        local c = box.components.container
        for slot = 1, 9 do
            put(c, slot, slot <= 3 and "gears" or slot == 5 and "bluegem" or "cutstone")
        end
        close(box)
        eq(c.numslots, 25, "5x5")
        eq(c:IsEmpty(), true, "all consumed")
    end)

    check("salt box takes 1 salt per border slot, then 2", function()
        local box = spawn("saltbox")
        local c = box.components.container
        for slot = 1, 9 do
            put(c, slot, slot == 5 and "bluegem" or "saltrock", 1)
        end
        close(box)
        eq(c.numslots, 25, "one per slot: 5x5")
        eq(c:IsEmpty(), true, "all consumed")
        local border = rules.required(rules.DEFS.saltbox, "ring", 5, 5)
        for slot, prefab in pairs(border) do
            put(c, slot, prefab, 1)
        end
        close(box)
        eq(c.numslots, 25, "past 5x5, one per slot is not enough")
        for slot, prefab in pairs(border) do
            if prefab == "saltrock" then c.slots[slot].components.stackable:SetStackSize(2) end
        end
        close(box)
        eq(c.numslots, 49, "two per slot: 7x7")
        eq(c:IsEmpty(), true, "all consumed")
    end)

    check("scaled chest needs a dragon scale in the center", function()
        local chest = spawn("dragonflychest")
        local c = chest.components.container
        local def = rules.DEFS.dragonflychest
        local cols, rows = def.cols, def.rows
        local required = rules.required(def, "ring", cols, rows)
        local missing, material
        for slot, prefab in pairs(required) do
            if prefab == def.center then
                missing, material = slot, prefab
                break
            end
        end
        missing = missing or next(required)
        material = material or required[missing]
        for slot, prefab in pairs(required) do
            if slot ~= missing then put(c, slot, prefab) end
        end
        close(chest)
        eq(c.numslots, cols * rows, "missing center cost leaves the base size")
        put(c, missing, material)
        close(chest)
        eq(c.numslots, size_slots("dragonflychest", { "ring" }), "resolved grid grows by a ring")
    end)

    check("Elastispacer and rings exclude each other; trying says why", function()
        local wilson = spawn("wilson")
        local function try(chest)
            local kit = SpawnPrefab("chestupgrade_stacksize")
            wilson.components.inventory:GiveItem(kit)
            local ok = ACTIONS.UPGRADE.fn(BufferedAction(wilson, chest, ACTIONS.UPGRADE, kit))
            return ok, kit:IsValid()
        end
        local ringed = spawn("treasurechest")
        with_steps(ringed, { "ring" })
        eq(ringed:HasTag("chest_upgradeable"), true, "the action is still offered")
        local ok, kept = try(ringed)
        eq(ok, true, "handled")
        eq(kept, true, "kit not used")
        eq(ringed.components.container.infinitestacksize, nil, "no infinite stacks")
        eq(wilson.components.talker.chatter.strtbl:value(), "UPGRADEABLECONTAINERS.KIT.WILSON", "Wilson says why")
        local plain = spawn("treasurechest")
        local _, used = try(plain)
        eq(used, false, "a plain chest takes the kit")
        eq(plain.components.container.infinitestacksize, true, "infinite stacks")
        local c = plain.components.container
        for slot = 1, 9 do
            if slot ~= 5 then put(c, slot, "boards") end
        end
        close(plain)
        eq(c.numslots, 9, "a kitted chest takes no rings")
        -- The kit closes the chest it lands on: a ring waiting in an open
        -- chest must not go through on that close.
        local held = spawn("treasurechest")
        c = held.components.container
        for slot = 1, 9 do
            if slot ~= 5 then put(c, slot, "boards") end
        end
        c:Open(wilson)
        local _, spent = try(held)
        eq(spent, false, "an open chest takes the kit")
        eq(c.infinitestacksize, true, "infinite stacks")
        eq(c.numslots, 9, "the kit's own close adds no ring")
        eq((at(c, 1)), "boards", "the boards stay")
        wilson:Remove()
    end)

    check("Insulated Pack: only page 1 keeps food cold", function()
        local pack = spawn("icepack")
        local c = pack.components.container
        with_steps(pack, { "page" })
        put(c, 1, "meat")
        put(c, 9, "meat")
        local preserver = pack.components.preserver
        eq(preserver:GetPerishRateMultiplier(c.slots[1]), TUNING.PERISH_FRIDGE_MULT, "page 1")
        eq(preserver:GetPerishRateMultiplier(c.slots[9]), 1, "page 2")
    end)

    check("backpack pages up to the 48-slot cap, items on page 2 stay", function()
        local pack = spawn("backpack")
        local c = pack.components.container
        for slot = 1, 8 do put(c, slot, "rope", 10) end
        pack:PushEvent("unequipped", {})
        eq(c.numslots, 16, "2 pages")
        put(c, 12, "flint")
        pack:PushEvent("unequipped", {})
        eq(c.numslots, 16, "page 2 isn't all rope: no page")
        c:RemoveItemBySlot(12):Remove()
        for _ = 2, 10 do
            for slot = 9, c.numslots do
                if c.slots[slot] == nil then put(c, slot, "rope", 10) end
            end
            pack:PushEvent("unequipped", {})
        end
        eq(c.numslots, 48, "6 pages")
        eq(select(2, at(c, 1)), 5, "one rope per slot per page, no more past the cap")
        eq(select(2, at(c, 9)), 6, "page 2 paid four times")
        for slot = 1, 48 do c:RemoveItemBySlot(slot):Remove() end
        eq(pack._uc_a:value(), 6, "net pages")
        eq(pack.components.equippable.walkspeedmult or 1, 1, "the stored speed is the pack's own")
        within(pack.components.equippable:GetWalkSpeedMult(), 0.599, 0.601, "6 pages")
        local wilson = spawn("wilson")
        wilson.components.inventory:Equip(pack)
        within(pack.components.equippable:GetWalkSpeedMult(), 0.599, 0.601, "worn: still 0.60")
        wilson:AddTag("vigorbuff")
        within(pack.components.equippable:GetWalkSpeedMult(), 0.849, 0.851, "vigor softens it like slow gear")
        wilson:Remove()
    end)

    check("a pack without equippable gains a page on close", function()
        local pack = spawn("spicepack")
        local c = pack.components.container
        if pack.components.equippable ~= nil then
            pack:RemoveComponent("equippable")
        end
        local def = rules.DEFS.spicepack
        for slot = 1, def.n do put(c, slot, def.material) end
        pack:PushEvent("onclose", {})
        eq(pack.components.equippable, nil, "not wearable")
        eq(c.numslots, def.n * 2, "page added")
        eq(pack._uc_a:value(), 2, "absolute page count")
        for slot = 1, def.n do eq(c.slots[slot], nil, "material consumed in slot " .. slot) end
        local wilson, hammer = SpawnPrefab("wilson"), SpawnPrefab("hammer")
        wilson.Transform:SetPosition(pack.Transform:GetWorldPosition())
        for slot = 1, def.n * 2 do put(c, slot, def.material) end
        c:Open(wilson)
        blow(pack, wilson, hammer)
        eq(c.numslots, def.n, "hammered open: loses its page, no upgrade first")
        wilson:Remove()
        hammer:Remove()
    end)

    -- The state is set directly: other mods (e.g. difficulty mods) move the
    -- mightiness thresholds, and only our multiplier is checked.
    check("Wolfgang: mighty carries part of the page weight, wimpy a quarter more", function()
        local wolf = spawn("wolfgang")
        local pack = spawn("backpack")
        with_steps(pack, { "page", "page", "page", "page", "page" }) -- 0.60
        wolf.components.inventory:Equip(pack)
        local loco = wolf.components.locomotor
        local state = "normal"
        wolf.components.mightiness.GetState = function() return state end
        local function weight(now)
            state = now
            wolf:PushEvent("mightiness_statechange", { state = now })
            return loco:GetExternalSpeedMultiplier(pack, "uc_weight")
        end
        within(weight("mighty"), 0.709, 0.711, "mighty: 74% of 40%")
        within(weight("wimpy"), 0.899, 0.901, "wimpy: a quarter of 40% on top of the pack")
        eq(weight("normal"), 1, "normal: the pack's own speed carries it")
        wolf.components.inventory:Unequip(EQUIPSLOTS.BODY)
        eq(loco:GetExternalSpeedMultiplier(pack, "uc_weight"), 1, "pack off: nothing")
        wolf:Remove()
    end)

    -- Two parts: one put on in the saddle brings the rider down a tick later.
    local saddled, saddled_rider
    local function mounted_wilson()
        local w, b = spawn("wilson"), spawn("beefalo")
        w.entity:SetCanSleep(false)
        b.components.domesticatable:DeltaObedience(1)
        b.components.rideable:SetSaddle(nil, SpawnPrefab("saddle_basic"))
        return w, b
    end
    local function wear(w, pages)
        local old = w.components.inventory:Unequip(EQUIPSLOTS.BODY)
        if old ~= nil then old:Remove() end
        local pack = spawn("backpack")
        local steps = {}
        for i = 1, pages - 1 do steps[i] = "page" end
        with_steps(pack, steps)
        w.components.inventory:Equip(pack)
    end
    check("beefalo: slower steps under a heavy pack, and no climbing on past the limit", function()
        local w, b = mounted_wilson()
        local function mount()
            return BufferedAction(w, b, ACTIONS.MOUNT):Do(), w.components.rider:IsRiding() == true
        end
        wear(w, 12)
        local handled, riding = mount()
        eq(handled, true, "12 pages: handled, he says why")
        eq(riding, false, "12 pages: he can't climb on")
        wear(w, 11)
        handled, riding = mount()
        eq(riding, true, "11 pages: he can")
        for _, case in ipairs({ { 1 }, { 9, 0.5 } }) do
            wear(w, case[1])
            for _, state in ipairs({ "run_start", "run" }) do
                w.sg:GoToState(state)
                eq(w.sg.currentstate.name, state, case[1] .. " pages")
                eq(w.sg.statemem.uc_rate, case[2], case[1] .. " pages: pace of " .. state)
            end
        end
        w.sg:GoToState("idle")
        eq(w.sg.statemem.uc_rate, nil, "idle: normal")
        wear(w, 12)
        saddled, saddled_rider = b, w
    end)
    TheWorld:DoTaskInTime(4, function()
        check("beefalo: a pack too heavy to ride with, put on in the saddle, brings the rider down", function()
            local w = saddled_rider
            eq(w.components.rider:IsRiding() == true, false, "on foot")
            eq(w.components.inventory:GetEquippedItem(EQUIPSLOTS.BODY) ~= nil, true, "pack still on")
            eq(saddled:IsValid() and not saddled:IsInLimbo(), true, "the beefalo is back in the world")
            w:Remove()
            saddled:Remove()
        end)
    end)

    -- The pages multiply the pack's own speed; the stored speed is left to the
    -- game (and to mods that change it, e.g. by what the pack holds).
    check("piggyback: 0.76 at 3 pages over its vanilla 0.9, nothing with no pages", function()
        local pig = spawn("piggyback")
        local wilson = spawn("wilson")
        wilson.components.inventory:Equip(pig)
        local loco = wilson.components.locomotor
        local equippable = pig.components.equippable
        local function weight() return equippable:GetWalkSpeedMult() / (equippable.walkspeedmult or 1) end
        within(weight(), 0.999, 1.001, "no pages")
        with_steps(pig, { "page", "page" })
        within(0.9 * weight(), 0.759, 0.761, "3 pages")
        with_steps(pig, {})
        within(weight(), 0.999, 1.001, "no pages again")
        wilson:Remove()
    end)

    check("Wortox: a heavier pack shortens his hops; past 1.5x no hop; the Krampus Sack is fine", function()
        local w, x, z = spawn("wortox")
        for _ = 1, 5 do
            w.components.inventory:GiveItem(SpawnPrefab("wortox_soul"))
        end
        w:AddComponent("playeractionpicker")
        local explored_share = 0
        w.GetSeeableTilePercent = function() return explored_share end
        -- Built as the game builds them: the picker, then the map remap on top.
        local function hop()
            return w.components.playeractionpicker:SortActionList({ ACTIONS.BLINK }, Vector3(x, 0, z))[1]
        end
        local function reach()
            return hop().distance
        end
        local function maphop()
            return ACTIONS_MAP_REMAP[ACTIONS.BLINK.code](hop(), Vector3(x + 6, 0, z))
        end
        local function aim()
            local p = w.components.reticule.targetfn(w)
            return p and math.sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2) or 0
        end
        eq(w:CanSoulhop(), true, "hops with nothing on")
        eq(reach(), ACTIONS.BLINK.distance, "full reach with nothing on")
        local free = assert(maphop(), "map hop with nothing on")
        local freeaim = aim()
        within(freeaim, 6, 20, "free controller aim")
        local pack = spawn("backpack")
        with_steps(pack, { "page", "page" }) -- 0.76
        w.components.inventory:Equip(pack)
        eq(pack.components.equippable:IsEquipped(), true, "he wears it")
        eq(w:CanSoulhop(), true, "hops at 0.76")
        within(reach(), 24.4, 24.5, "unexplored: reach 36 / (1 + 0.316 * 1.5)")
        local heavy = assert(maphop(), "map hop at 0.76")
        within(heavy.distancefloat / free.distancefloat, 1.46, 1.48, "unexplored: map hop souls x1.47")
        within(aim(), freeaim * 0.678 - 0.51, freeaim * 0.678 + 0.01, "controller aim pulled in to 0.68 of the free aim")
        explored_share = 1 -- whole map explored
        within(reach(), 34.8, 35.0, "explored: 36 / (1 + 0.316 * 0.1)")
        local explored = assert(maphop(), "map hop explored")
        within(explored.distancefloat / free.distancefloat, 1.02, 1.04, "explored: map hop souls x1.03")
        with_steps(pack, { "page", "page", "page", "page" }) -- 0.63: past 1.5x, explored or not
        eq(w:CanSoulhop(), false, "no hop (nor map hop) at 0.63")
        eq(w:TryToPortalHop(1), false, "server refuses the hop too")
        eq(maphop(), nil, "no map hop action")
        w.finishportalhoptask = w:DoTaskInTime(60, function() end) -- a soul echo pending
        eq(w:TryToPortalHop(1), false, "still no hop with an echo pending")
        eq(w:TryToPortalHop(1, true), true, "the Soul Jar can settle the echo")
        eq(w.finishportalhoptask, nil, "echo settled")
        local sack = spawn("krampus_sack")
        with_steps(sack, { "page", "page" })
        w.components.inventory:Equip(sack)
        eq(w:CanSoulhop(), true, "hops in a paged Krampus Sack")
        w:Remove()
    end)

    check("heavy backpack lines setup", function()
        local function spoken(prefab, steps)
            local p = spawn(prefab)
            local pack = spawn("backpack")
            with_steps(pack, steps)
            p.components.inventory:Equip(pack)
            return p
        end
        local five = { "page", "page", "page", "page", "page" }                       -- 0.60
        local wilson = spoken("wilson", five)
        local wes = spoken("wes", five)
        local light = spoken("wendy", { "page" })                                     -- 0.86: quiet
        local wortox = spoken("wortox", five)                                         -- past 1.5x: no hops
        wilson:DoTaskInTime(0.7, function()
            local function said(p) return p.components.talker.chatter.strtbl:value() end
            report("Wilson's own line", said(wilson) == "UPGRADEABLECONTAINERS.HEAVY.WILSON", said(wilson))
            report("Wes mimes", said(wes) == "UPGRADEABLECONTAINERS.HEAVY.WES", said(wes))
            report("light pack: no line", said(light) == "", said(light))
            report("Wortox line", said(wortox) == "UPGRADEABLECONTAINERS.WORTOX", said(wortox))
            wilson:Remove()
            wes:Remove()
            light:Remove()
            wortox:Remove()
        end)
    end)

    check("hammering takes off one ring at a time, then breaks the chest", function()
        local chest, x, z = spawn("treasurechest")
        local wilson, hammer = SpawnPrefab("wilson"), SpawnPrefab("hammer")
        wilson.Transform:SetPosition(x, 0, z)
        local c = chest.components.container
        with_steps(chest, { "ring", "ring" })
        put(c, 40, "goldnugget", 3)
        blow(chest, wilson, hammer)
        eq(c.numslots, 49, "one blow is not enough")
        blow(chest, wilson, hammer)
        eq(c.numslots, 25, "5x5")
        blow(chest, wilson, hammer)
        eq(c.numslots, 25, "a whole chest again")
        local before = ground(x, z)
        eq(before.goldnugget, 3, "what was inside dropped")
        blow(chest, wilson, hammer)
        eq(c.numslots, 9, "3x3")
        local g = ground(x, z)
        eq(g.boards - (before.boards or 0), 4, "8 boards at 50%")
        eq(g.log - (before.log or 0), 4, "4 lost boards at 25% of 4 logs")
        eq(#chest.components.upgradeablecontainer.steps, 0, "steps")
        eq(last_event().name, "upgradeablecontainer_downgraded", "event")
        eq(last_event().data.step, "ring", "event step")
        eq(last_event().data.refund.boards, 4, "event refund")
        blow(chest, wilson, hammer)
        eq(chest:IsValid(), true, "still standing")
        blow(chest, wilson, hammer)
        eq(chest:IsValid(), false, "a bare chest breaks")
        eq(ground(x, z).boards, g.boards + 2, "vanilla loot")
        wilson:Remove()
        hammer:Remove()
    end)

    check("every other chest is hammered down a ring too", function()
        local wilson, hammer = spawn("wilson"), SpawnPrefab("hammer")
        for _, prefab in ipairs({ "dragonflychest", "icebox", "saltbox", "fish_box" }) do
            local box = spawn(prefab)
            local c = box.components.container
            eq(c:CanTakeItemInSlot(hammer, 1), prefab == "dragonflychest", prefab .. " takes a hammer only if vanilla does")
            with_steps(box, { "ring" })
            for _ = 1, 2 do blow(box, wilson, hammer) end
            eq(c.numslots, size_slots(prefab, {}), prefab .. " back to its size")
            eq(box:IsValid(), true, prefab .. " still standing")
        end
        wilson:Remove()
        hammer:Remove()
    end)

    check("Woodie's charge breaks an upgraded chest at once", function()
        local chest, x, z = spawn("treasurechest")
        local wilson = SpawnPrefab("wilson")
        with_steps(chest, { "ring", "ring" })
        chest.components.workable:Destroy(wilson)
        eq(chest:IsValid(), false, "removed")
        eq(#last_event().data.lost, 2, "both rings refunded")
        wilson:Remove()
    end)

    check("hammering an open bin full of rope doesn't upgrade it", function()
        local bin, x, z = spawn("fish_box")
        local wilson, hammer = SpawnPrefab("wilson"), SpawnPrefab("hammer")
        wilson.Transform:SetPosition(x, 0, z)
        local c = bin.components.container
        fill_ring(c, 5, 4, "rope")
        c:Open(wilson)
        eq(c:IsOpen(), true, "open")
        blow(bin, wilson, hammer)
        eq(c:IsOpen(), false, "shut by the blow")
        eq(c.numslots, 20, "no upgrade")
        eq(c:Has("rope", 14), true, "rope still inside")
        c:Open(wilson)
        bin.components.workable:SetWorkLeft(2)
        bin.components.workable:WorkedBy(wilson, 1) -- a charge, not a hammer
        eq(c.numslots, 20, "no upgrade by a charge")
        bin.components.workable:SetWorkLeft(2)
        bin.components.workable.lastworktime = nil -- later
        c:Open(wilson)
        c:Close(wilson)
        eq(c.numslots, 42, "a player closing it does upgrade")
        wilson:Remove()
        hammer:Remove()
    end)

    check("a backpack on the ground loses a page a blow and never breaks", function()
        local pack, x, z = spawn("backpack")
        local wilson, hammer = SpawnPrefab("wilson"), SpawnPrefab("hammer")
        wilson.Transform:SetPosition(x, 0, z)
        local c = pack.components.container
        eq(pack:IsActionValid(ACTIONS.HAMMER, true), false, "nothing to take off")
        with_steps(pack, { "page", "page" })
        eq(pack:IsActionValid(ACTIONS.HAMMER, false), false, "left click still picks it up")
        put(c, 2, "flint")
        put(c, 20, "goldnugget")
        eq(pack.components.workable == nil and not pack:HasTag("HAMMER_workable"), true, "not a structure to the game")
        blow(pack, wilson, hammer)
        eq(c.numslots, 16, "2 pages")
        eq(select(1, at(c, 2)), "flint", "page 1 stays")
        eq(c:Has("goldnugget", 1), true, "page 3 moved to a free slot")
        eq((ground(x, z).rope or 0) > 0, true, "rope on the ground")
        blow(pack, wilson, hammer)
        eq(c.numslots, 8, "1 page")
        eq(pack:IsActionValid(ACTIONS.HAMMER, true), false, "nothing left to take off")
        wilson.components.inventory:Equip(pack)
        for slot = 1, 8 do if c.slots[slot] ~= nil then c:RemoveItemBySlot(slot):Remove() end put(c, slot, "rope") end
        wilson.components.inventory:DropItem(pack)
        eq(c.numslots, 16, "grows again")
        pack:Remove()
        wilson:Remove()
        hammer:Remove()
    end)

    check("a kit-upgraded chest that collapses refunds and shrinks", function()
        local chest, x, z = spawn("treasurechest")
        local c = chest.components.container
        chest.components.upgradeable:Upgrade(SpawnPrefab("chestupgrade_stacksize"))
        eq(c.infinitestacksize, true, "kit applied")
        with_steps(chest, { "ring" })
        put(c, 13, "rocks", 40)
        c.slots[13].components.stackable:SetStackSize(800)
        chest.components.workable:Destroy(TheWorld)
        eq(chest:IsValid() and chest:IsInLimbo(), true, "collapsed into a pile")
        eq(#chest.components.upgradeablecontainer.steps, 0, "steps cleared")
        local g = ground(x, z)
        eq((g.log or 0) >= 4, true, "raw refund dropped, log " .. tostring(g.log))
        chest:DoTaskInTime(0.5, function()
            local rocks = 0
            for _, item in pairs(c.slots) do
                if item.prefab == "rocks" then rocks = rocks + item.components.stackable:StackSize() end
            end
            report("collapsed chest back to 3x3, rocks kept", c.numslots == 9 and rocks > 0, "slots " .. c.numslots .. ", rocks " .. rocks)
        end)
    end)

    check("overstacks that no longer fit drop as normal stacks", function()
        local chest, x, z = spawn("treasurechest")
        local c = chest.components.container
        chest.components.upgradeable:Upgrade(SpawnPrefab("chestupgrade_stacksize"))
        with_steps(chest, { "ring" })
        for slot = 1, 9 do put(c, slot, "twigs") end
        put(c, 20, "rocks", 40)
        c.slots[20].components.stackable:SetStackSize(800)
        with_steps(chest, {})
        eq(c.numslots, 9, "3x3")
        local total, biggest = 0, 0
        for _, e in ipairs(TheSim:FindEntities(x, 0, z, 7, { "_inventoryitem" }, { "INLIMBO" })) do
            if e.prefab == "rocks" then
                local n = e.components.stackable:StackSize()
                total, biggest = total + n, math.max(biggest, n)
            end
        end
        eq(total, 800, "all rocks on the ground")
        eq(biggest <= 40, true, "largest stack " .. biggest)
    end)

    check("hammering a 9x9 chest", function()
        local chest, x, z = spawn("treasurechest")
        with_steps(chest, { "ring", "ring", "ring" })
        chest.components.workable:Destroy(TheWorld)
        eq(chest:IsValid(), false, "removed")
        local g = ground(x, z)
        within(g.boards, 2 + 19, 2 + 20, "vanilla 2 + 19.2")
        within(g.log, 28, 29, "logs")
        eq(last_event().name, "upgradeablecontainer_refunded", "event")
        eq(last_event().data.way, "hammer", "event way")
        eq(#last_event().data.lost, 3, "event lost steps")
        eq(#last_event().data.steps, 0, "event steps after")
    end)

    check("staff on a 9x9 chest", function()
        local chest, x, z = spawn("treasurechest")
        with_steps(chest, { "ring", "ring", "ring" })
        local staff = SpawnPrefab("greenstaff")
        staff.components.spellcaster.spell(staff, chest)
        eq(chest:IsValid(), false, "removed")
        local g = ground(x, z)
        within(g.boards, 3 + 30, 3 + 31, "boards")
        within(g.log, 16, 18, "logs")
        staff:Remove()
    end)

    check("staff on a Krampus Sack takes its pages, sack stays", function()
        local sack, x, z = spawn("krampus_sack")
        local c = sack.components.container
        for slot = 1, 14 do put(c, slot, "rope", 3) end
        sack:PushEvent("unequipped", {})
        for slot = 15, 28 do put(c, slot, "rope") end
        sack:PushEvent("unequipped", {})
        eq(c.numslots, 42, "3 pages")
        eq(FunctionOrValue(AllRecipes.krampus_sack.no_deconstruction, sack), false, "staff may target")
        put(c, 30, "papyrus")
        for slot = 1, 14 do c:RemoveItemBySlot(slot):Remove() end
        eq(next(c.slots), 30, "only the papyrus is left")
        local staff = SpawnPrefab("greenstaff")
        staff.components.spellcaster.spell(staff, sack)
        eq(sack:IsValid(), true, "sack stays")
        eq(c.numslots, 14, "one page")
        eq(FunctionOrValue(AllRecipes.krampus_sack.no_deconstruction, sack), true, "staff no longer targets it")
        local g = ground(x, z)
        eq(g.papyrus, 1, "page 3 item dropped")
        within(g.rope, 15, 16, "rope")
        within(g.cutgrass, 19, 21, "cut grass")
        staff:Remove()
    end)

    check("fire setup", function()
        local chest, x, z = spawn("treasurechest")
        with_steps(chest, { "ring", "ring", "ring" })
        chest:ListenForEvent("onburnt", function()
            local g = ground(x, z)
            report("fire refund amounts", (g.boards or 0) >= 7 and (g.boards or 0) <= 8 and (g.log or 0) >= 16 and (g.log or 0) <= 17,
                "boards " .. tostring(g.boards) .. ", log " .. tostring(g.log))
            chest:DoTaskInTime(0, function()
                report("burnt chest keeps no upgrades", #chest.components.upgradeablecontainer.steps == 0 and chest._uc_a:value() == 0
                    and chest.components.container == nil, "steps " .. #chest.components.upgradeablecontainer.steps)
            end)
        end)
        chest.components.burnable:Ignite()
    end)

    check("save setup", function()
        local chest = spawn("treasurechest")
        local c = chest.components.container
        with_steps(chest, { "ring", "ring" })
        put(c, 30, "goldnugget", 7)
        put(c, 49, "flint")
        local pack = spawn("piggyback")
        with_steps(pack, { "page", "page" })
        put(pack.components.container, 30, "goldnugget", 9)
        local box = spawn("icebox")
        with_steps(box, { "ring" })
        put(box.components.container, 25, "bluegem", 11)
    end)

    check("a swallowed resize keeps materials and the old layout", function()
        local chest = spawn("treasurechest")
        local c = chest.components.container
        local def = rules.DEFS.treasurechest
        for slot, prefab in pairs(rules.required(def, "ring", def.cols, def.rows)) do
            put(c, slot, prefab)
        end
        local containers = require("containers")
        local widgetsetup = containers.widgetsetup
        containers.widgetsetup = function(container, prefab, data)
            if container.inst == chest and data ~= nil then
                return widgetsetup(container, prefab, containers.params.treasurechest)
            end
            return widgetsetup(container, prefab, data)
        end
        local ok, err = pcall(close, chest)
        containers.widgetsetup = widgetsetup
        if not ok then error(err) end
        eq(c.numslots, def.cols * def.rows, "previous slot count")
        eq(#chest.components.upgradeablecontainer.steps, 0, "no recorded step")
        eq(chest._uc_a:value(), 0, "net size unchanged")
        for slot, prefab in pairs(rules.required(def, "ring", def.cols, def.rows)) do
            eq(select(1, at(c, slot)), prefab, "material retained in slot " .. slot)
        end
    end)

    check("only an upgrade or an undo starts a gesture", function()
        local wilson, hammer = spawn("wilson"), SpawnPrefab("hammer")
        for prefab in pairs({ treasurechest = true, dragonflychest = true, icebox = true, saltbox = true, fish_box = true }) do
            local chest = spawn(prefab)
            local c = chest.components.container
            close(chest)
            eq(chest._uc_gesture, nil, prefab .. " closed without an upgrade")
            local def = rules.DEFS[prefab]
            for slot, item in pairs(rules.required(def, "ring", def.cols, def.rows)) do
                put(c, slot, item, rules.count(def, item))
            end
            close(chest)
            eq(c.numslots, size_slots(prefab, { "ring" }), prefab .. " grew")
            local up = chest._uc_gesture
            eq(up ~= nil, true, prefab .. " shows it grew")
            for _ = 1, 2 do blow(chest, wilson, hammer) end
            eq(c.numslots, size_slots(prefab, {}), prefab .. " shrank")
            eq(chest._uc_gesture ~= nil and chest._uc_gesture ~= up, true, prefab .. " shows it shrank")
        end
        wilson:Remove()
        hammer:Remove()
    end)
    check("every effect and animation exists in the game", function()
        local real, playing, names, inst = SpawnPrefab, false, { uc_moon_burst = SpawnPrefab("uc_moon_burst") ~= nil }, nil
        SpawnPrefab = function(name, ...)
            local fx = real(name, ...)
            if playing then names[name] = fx ~= nil end
            return fx
        end
        local effects = require("upgradeablecontainers/effects")
        local function play(kind, way)
            local step, run
            inst.DoPeriodicTask = function(_, _, fn, _, arg)
                step, run = fn, arg
                return { Cancel = function() end }
            end
            effects.Play(inst, kind, way)
            eq(run ~= nil, true, inst.prefab .. " has a gesture " .. way)
            while inst._uc_gesture ~= nil do
                step(inst, run)
                if run.anim ~= nil then
                    -- An animation the bank lacks has no length.
                    eq(inst.AnimState:GetCurrentAnimationLength() > 0, true, inst.prefab .. " has " .. run.anim)
                end
            end
            eq(run.next, #run.cues + 1, inst.prefab .. " finished " .. way)
        end
        local ok, err = pcall(function()
            local list = { { "treasurechest", "chest_upgraded" }, { "dragonflychest", "dragonfly_chest_upgraded" } }
            for prefab in pairs(rules.DEFS) do list[#list + 1] = { prefab } end
            for _, case in ipairs(list) do
                inst = spawn(case[1])
                if case[2] ~= nil then inst.AnimState:SetBank(case[2]) end
                if inst.components.inventoryitem == nil then inst.AnimState:PlayAnimation("closed") end
                -- No waiting: neither for the landing nor between effects.
                inst.DoTaskInTime = function(self, _, fn, ...) fn(self, ...) end
                if inst.components.inventoryitem ~= nil then
                    inst.components.inventoryitem.is_landed = true
                end
                playing = true
                play(rules.DEFS[case[1]].kind, "up")
                play(rules.DEFS[case[1]].kind, "down")
                playing = false
                inst.DoTaskInTime, inst.DoPeriodicTask = nil, nil
            end
        end)
        SpawnPrefab = real
        if not ok then error(err) end
        -- Only clients draw these.
        local drawn = CreateEntity()
        drawn.entity:AddTransform()
        drawn.entity:AddAnimState()
        for _, fx in ipairs(effects.FX) do
            drawn.AnimState:SetBank(fx.bank)
            drawn.AnimState:SetBuild(fx.build)
            drawn.AnimState:PlayAnimation(fx.anim)
            eq(drawn.AnimState:IsCurrentAnimation(fx.anim) and drawn.AnimState:GetCurrentAnimationLength() > 0, true, fx.name .. " has its animation")
        end
        drawn:Remove()
        local count = 0
        for name, exists in pairs(names) do
            count = count + 1
            eq(exists, true, name)
        end
        eq(count, 22, "different effects")
    end)
    check("chest gesture setup", function()
        local function start(prefab, way, bank)
            local chest = spawn(prefab)
            chest.entity:SetCanSleep(false)
            if bank ~= nil then
                chest.AnimState:SetBank(bank)
                chest.AnimState:PlayAnimation("closed")
            end
            chest:PushEvent("upgradeablecontainer_" .. way, {})
            return chest
        end
        -- One frame in the middle of each, then closed and at its own size.
        for _, case in ipairs({
            { "treasurechest", "upgraded", 24, "place" },
            { "treasurechest", "downgraded", 5, "open" },
            { "treasurechest", "upgraded", 24, "rebuild", "chest_upgraded" },
            { "dragonflychest", "upgraded", 22, "open" },
            { "dragonflychest", "downgraded", 3, "hit" },
            { "dragonflychest", "upgraded", 22, "rebuild", "dragonfly_chest_upgraded" },
            { "icebox", "upgraded", 12, "open" },
            { "icebox", "downgraded", 10, "hit" },
            { "saltbox", "upgraded", 22, "place" },
            { "saltbox", "downgraded", 13, "hit" },
            { "fish_box", "upgraded", 14, "splash" },
            { "fish_box", "downgraded", 4, "hit_closed" },
        }) do
            local prefab, way, frame, anim, bank = unpack(case, 1, 5)
            local name = (bank or prefab) .. " " .. way
            local size = SpawnPrefab(prefab)
            local own = size.Transform:GetScale()
            size:Remove()
            local chest = start(prefab, way, bank)
            TheWorld:DoTaskInTime(frame * FRAMES, function()
                report(name .. " plays " .. anim, chest.AnimState:IsCurrentAnimation(anim), "another animation")
            end)
            TheWorld:DoTaskInTime(2, function()
                local now = chest.Transform:GetScale()
                report(name .. " ends closed, at its own size", chest._uc_gesture == nil
                    and chest.AnimState:IsCurrentAnimation("closed") and math.abs(now - own) < 0.001, now .. " of " .. own)
            end)
        end
        local cut = {}
        for _, name in ipairs({ "opened", "hit", "changed", "undone", "burnt" }) do cut[name] = start("treasurechest", "upgraded") end
        TheWorld:DoTaskInTime(3 * FRAMES, function()
            local size = cut.opened.Transform:GetScale()
            report("a chest stretches", size > 1.01, size)
            cut.opened:PushEvent("onopen", {})
            cut.hit.components.workable:WorkedBy(cut.hit, 0)
            cut.undone:PushEvent("upgradeablecontainer_downgraded", {})
            cut.burnt:RemoveComponent("container")
            cut.changed.AnimState:SetBank("chest_upgraded")
            for name, chest in pairs(cut) do
                if name ~= "undone" and name ~= "hit" then chest.AnimState:PlayAnimation("closed") end
            end
        end)
        TheWorld:DoTaskInTime(24 * FRAMES, function()
            for name, chest in pairs(cut) do
                local now = chest.Transform:GetScale()
                report("a chest " .. name .. " halfway is left alone", chest.AnimState:IsCurrentAnimation("closed")
                    and chest._uc_gesture == nil and math.abs(now - 1) < 0.001, now)
            end
        end)
    end)
    check("piggyback swell setup", function()
        local function swelling()
            local pack = spawn("piggyback")
            pack.entity:SetCanSleep(false)
            pack.components.inventoryitem.is_landed = true
            pack:PushEvent("upgradeablecontainer_upgraded", {})
            return pack
        end
        local pack, picked, early = swelling(), swelling(), swelling()
        TheWorld:DoTaskInTime(3 * FRAMES, function() early:PushEvent("onputininventory") end)
        TheWorld:DoTaskInTime(18 * FRAMES, function()
            local size = pack.Transform:GetScale()
            report("an upgraded piggyback swells", size > 1.15 and size < 1.4, size)
            report("one picked up as it lands doesn't", early.Transform:GetScale() == 1, early.Transform:GetScale())
            picked:PushEvent("onputininventory")
            report("one picked up is its own size at once", math.abs(picked.Transform:GetScale() - 1) < 0.001, picked.Transform:GetScale())
        end)
        TheWorld:DoTaskInTime(2, function()
            local a, b = pack.Transform:GetScale(), picked.Transform:GetScale()
            report("a piggyback ends at its own size", math.abs(a - 1) < 0.001 and math.abs(b - 1) < 0.001, a .. ", " .. b)
        end)
    end)
    -- Starts after the packs above have played theirs. No player is near, so the
    -- pack is kept awake: asleep, it would hang in the air.
    TheWorld:DoTaskInTime(2, function()
        local real, puffs = SpawnPrefab, {}
        TheWorld:DoTaskInTime(10, function() SpawnPrefab = real end) -- even if a stage fails
        local wilson, pack, c
        local function take_off()
            local inventory = wilson.components.inventory
            inventory:DropItem(inventory:Unequip(EQUIPSLOTS.BODY), true, true)
        end
        check("backpack effects setup", function()
            local x, z
            wilson, x, z = spawn("wilson")
            wilson.entity:SetCanSleep(false)
            pack = SpawnPrefab("backpack")
            pack.entity:SetCanSleep(false)
            pack.Transform:SetPosition(x, 0, z)
            c = pack.components.container
            wilson.components.inventory:Equip(pack)
            for slot = 1, 8 do put(c, slot, "rope") end
            SpawnPrefab = function(name, ...)
                local fx = real(name, ...)
                if name:find("grass_") then
                    -- on_landed comes a frame before the ground: under 0.75, thrown from 1 up.
                    local _, y = pack.Transform:GetWorldPosition()
                    TheWorld:DoTaskInTime(0, function()
                        if fx:IsNear(pack, 1) then
                            puffs[#puffs + 1] = name .. (y < 0.75 and "" or " in the air")
                        end
                    end)
                end
                return fx
            end
            take_off()
            eq(c.numslots, 16, "2 pages")
        end)
        TheWorld:DoTaskInTime(3, function()
            table.sort(puffs)
            local got = table.concat(puffs, ", ")
            report("backpack pulls in grass as it lands", got == "uc_grass_pull", got)
            puffs = {}
            wilson.components.inventory:Equip(pack)
            take_off()
            TheWorld:DoTaskInTime(3, function()
                report("no effect when no page is gained", #puffs == 0, table.concat(puffs, ", "))
                local hammer = SpawnPrefab("hammer")
                blow(pack, wilson, hammer)
                hammer:Remove()
                TheWorld:DoTaskInTime(3, function()
                    got = table.concat(puffs, ", ")
                    report("backpack undo sheds straw", c.numslots == 8 and got == "fx_grass_boat_fluff", c.numslots .. " slots, " .. got)
                    pack:Remove()
                    wilson:Remove()
                end)
            end)
        end)
    end)

    -- A pack at half speed cracks the ground as its wearer walks, and harms nothing.
    TheWorld:DoTaskInTime(1, function()
        local cfg, rules = TUNING.UPGRADEABLECONTAINERS, require("upgradeablecontainers/rules")
        local slow, least, most = cfg.slow_scale, rules.CRATERS.least, rules.CRATERS.most
        local every, lasts = { least.every, most.every }, rules.CRATERS.lasts
        local wilson, pack, chest, plank, x, z, health, work, walk, light
        local function craters()
            return TheSim:FindEntities(x, 0, z, 12, { "uc_crater" })
        end
        check("craters setup", function()
            wilson, x, z = spawn("wilson")
            wilson.entity:SetCanSleep(false)
            pack = SpawnPrefab("backpack")
            pack.components.upgradeablecontainer.steps = { {}, {}, {}, {}, {} }
            pack._uc_a:set(6)
            pack._uc_b:set(8)
            wilson.components.inventory:Equip(pack)
            light = pack._uc_craters == nil -- 0.60 at normal slowdown
            wilson.components.inventory:Unequip(EQUIPSLOTS.BODY)
            cfg.slow_scale, least.every, most.every, rules.CRATERS.lasts = 1.3, 2, 2, 6
            chest = SpawnPrefab("treasurechest")
            chest.Transform:SetPosition(x + 1, 0, z)
            work = chest.components.workable.workleft
            plank = SpawnPrefab("boards")
            plank.Transform:SetPosition(x, 0, z + 1)
            wilson.components.inventory:Equip(pack)
            health = wilson.components.health.currenthealth
            eq(pack._uc_craters ~= nil, true, "watches the wearer at heavy slowdown")
        end)
        report("no craters at 6 pages, normal slowdown", light == true, "watching")
        local turn = 0
        walk = TheWorld:DoPeriodicTask(1, function() -- in a circle, never back to the same spot
            turn = turn + 1
            wilson.Transform:SetPosition(x + 1.5 * math.cos(turn), 0, z + 1.5 * math.sin(turn))
        end)
        TheWorld:DoTaskInTime(7, function()
            walk:Cancel()
            check("a heavy pack cracks the ground, for show", function()
                local found = craters()
                eq(#found >= 1, true, "a crater opened")
                eq(found[1].persists, false, "not saved")
                eq(found[1].components.unevenground.enabled, false, "trips nobody")
                eq(found[1]:HasTag("NOBLOCK"), true, "can be built on")
                eq(found[1]:HasTag("FX") and not found[1]:HasAnyTag("antlion_sinkhole_blocker", "antlion_sinkhole"), true, "keeps nothing off")
                eq(wilson.components.health.currenthealth, health, "no damage")
                eq(chest:IsValid() and chest.components.workable.workleft, work, "chest untouched")
                within(plank:GetDistanceSqToPoint(x, 0, z + 1), 0, 0.01, "items stay put")
                wilson.components.inventory:Unequip(EQUIPSLOTS.BODY)
                eq(pack._uc_craters, nil, "stops when the pack comes off")
                within(found[1].Transform:GetScale() ^ 2, 0.38, 0.40, "sized by the weight")
            end)
            cfg.slow_scale, least.every, most.every, rules.CRATERS.lasts = slow, every[1], every[2], lasts
            TheWorld:DoTaskInTime(8, function()
                report("the crater closes", #craters() == 0, #craters() .. " left")
                for _, e in ipairs({ wilson, pack, chest, plank }) do e:Remove() end
            end)
        end)
    end)

    TheWorld:DoTaskInTime(20, function()
        c_save()
        print("UCTEST PHASE1 DONE")
    end)
else
    local found = {}
    for _, e in pairs(Ents) do
        local c = e.components.container
        if c ~= nil and e.components.upgradeablecontainer ~= nil then
            for slot, item in pairs(c.slots) do
                if item.prefab == "goldnugget" or item.prefab == "bluegem" then
                    found[item.components.stackable:StackSize()] = { inst = e, slot = slot }
                end
            end
        end
    end
    check("7x7 chest loads with items in place", function()
        local f = assert(found[7], "chest not found")
        eq(f.inst.components.container.numslots, 49, "slots")
        eq(f.slot, 30, "gold slot")
        eq(select(1, at(f.inst.components.container, 49)), "flint", "last slot")
        eq(f.inst._uc_a:value(), 7, "absolute cols")
    end)
    check("piggyback loads with 3 pages", function()
        local f = assert(found[9], "piggyback not found")
        eq(f.inst.components.container.numslots, 36, "slots")
        eq(f.slot, 30, "gold slot")
        eq(f.inst:IsActionValid(ACTIONS.HAMMER, true), true, "can be hammered")
    end)
    check("ice box loads at 5x5", function()
        local f = assert(found[11], "ice box not found")
        eq(f.inst.components.container.numslots, 25, "slots")
        eq(f.slot, 25, "gold slot")
    end)
    print("UCTEST PHASE2 DONE")
end
