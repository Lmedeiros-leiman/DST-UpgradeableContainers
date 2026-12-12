local G = GLOBAL
local containers = G.require("containers")
local rules = G.require("upgradeablecontainers/rules")
local widgets = G.require("upgradeablecontainers/widgets")
local pages = G.require("upgradeablecontainers/pages")
local AllStrings = G.require("upgradeablecontainers/strings")

local RAW = {
    off = { staff = 0, hammer = 0, fire = 0 },
    normal = { staff = 0.25, hammer = 0.25, fire = 0.10 },
    high = { staff = 0.50, hammer = 0.50, fire = 0.20 },
}

-- Backpack slowdown option: how much of the page weight curve applies.
local SLOW_SCALE = { off = 0, light = 0.5, normal = 1, heavy = 1.3 }

local packs = GetModConfigData("packs")
local cfg = {
    enabled = {
        treasurechest = GetModConfigData("chest"),
        dragonflychest = GetModConfigData("dragonflychest"),
        icebox = GetModConfigData("icebox"),
        saltbox = GetModConfigData("saltbox"),
        fish_box = GetModConfigData("fish_box"),
        backpack = packs, icepack = packs, spicepack = packs, piggyback = packs, krampus_sack = packs,
    },
    max_extra = GetModConfigData("max_size"),
    mode = GetModConfigData("mode"),
    pack_cap = GetModConfigData("pack_cap"),
    hammer_downgrade = GetModConfigData("hammer_downgrade"),
    refund = {
        staff = GetModConfigData("refund_staff"),
        hammer = GetModConfigData("refund_hammer"),
        fire = GetModConfigData("refund_fire"),
    },
    raw = RAW[GetModConfigData("raw")] or RAW.normal,
    refund_decay = GetModConfigData("refund_decay"),
    smolder = GetModConfigData("smolder"),
    krampus_staff = GetModConfigData("krampus_staff"),
    krampus_factor = GetModConfigData("krampus_factor"),
    slow_scale = SLOW_SCALE[GetModConfigData("pack_slow")] or SLOW_SCALE.normal,
    mount_share = GetModConfigData("mount_weight"),
    wimpy_extra = GetModConfigData("wimpy_wolfgang") and 0.25 or 0,
    insulated_first_page = GetModConfigData("insulated_first_page"),
    kit_exclusive = GetModConfigData("kit_exclusive"),
    hints = GetModConfigData("hints"),
    wortox_no_hop = GetModConfigData("wortox_no_hop"),
    wortox_explore = GetModConfigData("wortox_explore"),
    heavy_lines = GetModConfigData("heavy_lines"),
}
if GetModConfigData("salt_two_per_slot") then
    rules.salt_two_per_slot(rules.DEFS)
end
if GetModConfigData("scale_in_center") then
    rules.scale_in_center(rules.DEFS)
end
G.TUNING.UPGRADEABLECONTAINERS = cfg

-- The client's language: a language pack's code (LanguageTranslator.defaultlang,
-- set by LoadPOFile; the game's own languages set it too), else the game's locale.
local function StringsFor(code)
    return type(code) == "string" and AllStrings[string.lower(code)] or nil
end

local function PickStrings()
    local translator = G.LanguageTranslator
    return StringsFor(translator ~= nil and translator.defaultlang or nil)
        or StringsFor(G.LOC.GetLocaleCode())
        or AllStrings.en
end

local Strings
local function UseLanguage()
    Strings = PickStrings()
    pages.strings = Strings
    G.STRINGS.UPGRADEABLECONTAINERS = { HEAVY = Strings.HEAVY, KIT = Strings.KIT, WORTOX = Strings.WORTOX }
end
UseLanguage()
-- Again once every mod has loaded, in case a language pack loads after this one.
AddGamePostInit(UseLanguage)

-- Every container's classified entity holds one net var per possible slot.
-- The count is fixed, so server and clients agree whatever the options say.
containers.MAXITEMSLOTS = math.max(containers.MAXITEMSLOTS, rules.MAX_SLOTS)

-- Ice Box, Salt Box and Tin Fishbin refuse their upgrade materials, and the
-- hammer that undoes an upgrade, in vanilla.
for prefab, def in pairs(rules.DEFS) do
    local params = containers.params[prefab]
    if def.kind == "chest" and params.itemtestfn ~= nil and (cfg.enabled[prefab] or cfg.hammer_downgrade) then
        local materials = {}
        if cfg.enabled[prefab] then
            for _, key in ipairs({ "border", "top", "center", "line_first", "col_first", "row_first" }) do
                if def[key] ~= nil then
                    materials[def[key]] = true
                end
            end
        end
        local hammer = cfg.hammer_downgrade
        local itemtestfn = params.itemtestfn
        params.itemtestfn = function(container, item, slot)
            return materials[item.prefab] == true or (hammer and item:HasTag("HAMMER_tool")) or itemtestfn(container, item, slot)
        end
    end
end

--------------------------------------------------------------------------
-- Client: build the container's size from the net values
--------------------------------------------------------------------------

local function ApplyClientSize(replica)
    local inst = replica.inst
    containers.widgetsetup(replica, inst.prefab, widgets.params(inst.prefab, inst._uc_a:value(), inst._uc_b:value()))
end

-- A classified's slot count is fixed once its net listeners start, the frame
-- after it attaches; it's created anew each time the container opens.
AddClassPostConstruct("components/container_replica", function(self)
    local inst = self.inst
    if G.TheWorld.ismastersim or inst._uc_a == nil then
        return
    end
    ApplyClientSize(self)
    if self.classified ~= nil and self.classified._slottasks == nil then
        -- Attached inside the constructor, before the net values were read,
        -- and not listening yet (its slots are fixed once it listens).
        self.classified:InitializeSlots(self:GetNumSlots())
    end
    local AttachClassified = self.AttachClassified
    function self:AttachClassified(classified)
        ApplyClientSize(self)
        return AttachClassified(self, classified)
    end
end)

local function OnSizeDirty(inst)
    local replica = inst.replica.container
    if replica == nil then
        return
    end
    local classified = replica.classified
    if classified == nil then
        ApplyClientSize(replica)
    elseif classified._slottasks == nil then
        -- Attached this frame and not listening yet: its slots can still change.
        ApplyClientSize(replica)
        classified:InitializeSlots(replica:GetNumSlots())
    end
end

AddClassPostConstruct("widgets/containerwidget", pages.HookContainerWidget)
AddClassPostConstruct("widgets/inventorybar", pages.HookInventoryBar)

--------------------------------------------------------------------------
-- Heavy backpacks: Wortox can't hop, everyone complains
--------------------------------------------------------------------------

-- Lines live in STRINGS in each client's language, the same keys and count
-- per language; players speak them by index (talker chatter), so every client
-- reads them in its own language. HEAVY and KIT have one list per character
-- (key: the prefab in capitals) and GENERIC for characters from other mods.
local function Chatter(player, path, list)
    local talker = player.components.talker
    if talker ~= nil and talker.chatter ~= nil then
        talker:Chatter("UPGRADEABLECONTAINERS." .. path, math.random(#list))
    end
end

-- Mimes (Wes) get WES: empty lines, so the game plays his mime instead of text.
local function LineKey(player, lists)
    if player:HasTag("mime") then
        return "WES"
    end
    local key = string.upper(player.prefab or "")
    return lists[key] ~= nil and key or "GENERIC"
end

-- Elastispacer and rings exclude each other: on a chest that grew by rings
-- the kit does nothing and the player says why. The chest keeps the kit's
-- upgrade tag, so the action is still offered and the line can be heard.
if cfg.kit_exclusive then
    local Upgrade = G.ACTIONS.UPGRADE.fn
    G.ACTIONS.UPGRADE.fn = function(act)
        local target, kit, doer = act.target, act.invobject, act.doer
        local uc = target ~= nil and target.components.upgradeablecontainer or nil
        if uc ~= nil and #uc.steps > 0 and doer ~= nil and kit ~= nil
            and kit.components.upgrader ~= nil and target.components.upgradeable ~= nil
            and kit.components.upgrader:CanUpgrade(target, doer) and target.components.upgradeable:CanUpgrade() then
            local key = LineKey(doer, Strings.KIT)
            Chatter(doer, "KIT." .. key, Strings.KIT[key])
            return true -- handled: nothing consumed, no generic "can't do that"
        end
        return Upgrade(act)
    end
end

-- A backpack with extra pages, except the Krampus Sack, weighs a Wortox down:
-- his hop penalty is the pack's vanilla speed over its speed now. Both sides
-- know it (the walk speed replicates), so they agree on the hop range.
local function PackHopPenalty(item)
    if item == nil or not item:HasTag("uc_paged") or item.prefab == "krampus_sack" then
        return 1
    end
    local base = item.prefab == "piggyback" and G.TUNING.PIGGYBACK_SPEED_MULT or 1
    return rules.hop_penalty(base, item.replica.inventoryitem:GetWalkSpeedMult())
end

local function HopPenalty(inst)
    local inventory = inst.replica.inventory
    local penalty = 1
    if inventory ~= nil then
        for _, slot in pairs(G.EQUIPSLOTS) do
            penalty = math.max(penalty, PackHopPenalty(inventory:GetEquippedItem(slot)))
        end
    end
    return penalty
end

local function TooHeavyToHop(inst)
    return HopPenalty(inst) > rules.HOP_LIMIT
end

-- The penalty on his reach, shaped by how much of the map he has explored
-- (option). Vanilla reads the same share on both sides for Capricious
-- Movement; until his classified arrives (client, briefly) the plain penalty.
local function RangePenalty(inst)
    local penalty = HopPenalty(inst)
    if penalty <= 1 or not cfg.wortox_explore or inst.player_classified == nil or inst.GetSeeableTilePercent == nil then
        return penalty
    end
    return rules.explored_penalty(penalty, inst:GetSeeableTilePercent())
end

-- Chatter needs its net vars on every player, on server and clients alike.
AddPlayerPostInit(function(inst)
    if inst.components.talker ~= nil then
        inst.components.talker:MakeChatter()
    end
end)

-- Controller hop: pull the reticule's spot (vanilla: 12 away, up to 20) in to
-- 1/penalty of its distance along the same line, to the farthest spot he
-- could land on (vanilla's own tests: CanBlinkTo).
local function ShortenReticule(reticule)
    local TargetFn = reticule.targetfn
    reticule.targetfn = function(inst, ...)
        local pos = TargetFn(inst, ...)
        local penalty = RangePenalty(inst)
        if pos == nil or penalty <= 1 then
            return pos
        end
        local x, _, z = inst.Transform:GetWorldPosition()
        local dx, dz = pos.x - x, pos.z - z
        local dist = math.sqrt(dx * dx + dz * dz)
        if dist < 1 then
            return pos
        end
        for r = dist / penalty, 0.5, -0.5 do
            local spot = G.Vector3(x + dx * r / dist, 0, z + dz * r / dist)
            if inst:CanBlinkTo(spot) then
                return spot
            end
        end
        return pos
    end
end

if cfg.wortox_no_hop then
    AddPrefabPostInit("wortox", function(inst)
        if inst.components.reticule ~= nil and inst.components.reticule.targetfn ~= nil then
            ShortenReticule(inst.components.reticule)
        end
        -- CanSoulhop decides on both sides whether the hop (and map hop)
        -- action shows up; TryToPortalHop is the server's last word.
        local CanSoulhop = inst.CanSoulhop
        if CanSoulhop ~= nil then
            inst.CanSoulhop = function(inst, ...)
                return not TooHeavyToHop(inst) and CanSoulhop(inst, ...)
            end
        end
        local TryToPortalHop = inst.TryToPortalHop
        if TryToPortalHop ~= nil then
            inst.TryToPortalHop = function(inst, ...)
                return not TooHeavyToHop(inst) and TryToPortalHop(inst, ...)
            end
        end
    end)

    -- Ground hop: the action's reach (vanilla 36) shrinks by the penalty, so
    -- he walks closer before hopping. The picker runs on both sides.
    AddComponentPostInit("playeractionpicker", function(self)
        local SortActionList = self.SortActionList
        self.SortActionList = function(self, actions, target, useitem)
            local list = SortActionList(self, actions, target, useitem)
            if useitem == nil and self.inst.prefab == "wortox" then
                for _, act in ipairs(list) do
                    if act.action == G.ACTIONS.BLINK then
                        act.distance = G.ACTIONS.BLINK.distance / RangePenalty(self.inst)
                    end
                end
            end
            return list
        end
    end)

    -- Map hop needs nothing more: the map action is built from this same
    -- BLINK action, and vanilla prices its souls by act.distance.
end

local function PackLineReady(owner)
    return owner.uc_pack_line_time == nil or G.GetTime() - owner.uc_pack_line_time >= rules.PACK_LINE_COOLDOWN
end

-- Said once, half a second after putting the pack on, if it's still on, and
-- at most once per PACK_LINE_COOLDOWN per player (server only, not saved).
local function OnPackEquipped(inst, data)
    local owner = data ~= nil and data.owner or nil
    -- Not when a player loads in (login, shard migration) already wearing it.
    if owner == nil or not owner:HasTag("player") or owner.components.inventory.isloading then
        return
    end
    if not PackLineReady(owner) then
        return
    end
    local path, list
    if cfg.wortox_no_hop and owner.prefab == "wortox" and PackHopPenalty(inst) > rules.HOP_LIMIT then
        path, list = "WORTOX", Strings.WORTOX
    else
        local equippable = inst.components.equippable
        if #inst.components.upgradeablecontainer.steps > 0
            and rules.feels_heavy(1, equippable.walkspeedmult or 1, cfg.heavy_lines) then
            local key = LineKey(owner, Strings.HEAVY)
            path, list = "HEAVY." .. key, Strings.HEAVY[key]
        end
    end
    if list ~= nil then
        owner:DoTaskInTime(0.5, function()
            -- Checked again: a quick off-and-on queues a second task.
            if inst.components.equippable:IsEquipped() and inst.components.inventoryitem.owner == owner
                and PackLineReady(owner) then
                owner.uc_pack_line_time = G.GetTime()
                Chatter(owner, path, list)
            end
        end)
    end
end

-- Riding skips equipment speed and mighty Wolfgang ignores slow gear, so there
-- an external multiplier on the wearer charges part of the page weight
-- (option "Weight while riding or mighty"); wimpy Wolfgang pays extra.
local function WeightState(owner)
    if owner.components.rider ~= nil and owner.components.rider:IsRiding() then
        return "riding"
    end
    local mightiness = owner.components.mightiness
    return mightiness ~= nil and mightiness:GetState() or nil
end

local function UpdateWeight(pack)
    local owner = pack._uc_wearer
    local locomotor = owner ~= nil and owner:IsValid() and owner.components.locomotor or nil
    if locomotor == nil then
        return
    end
    local base = pack.components.upgradeablecontainer.basespeed or 1
    local speed = pack.components.equippable.walkspeedmult or base
    local m = rules.weight_multiplier(base, speed, WeightState(owner), cfg.mount_share, cfg.wimpy_extra)
    if m < 1 then
        locomotor:SetExternalSpeedMultiplier(pack, "uc_weight", m)
    else
        locomotor:RemoveExternalSpeedMultiplier(pack, "uc_weight")
    end
end

local WEARER_EVENTS = { "mounted", "dismounted", "mightiness_statechange" }

local function OnPackWorn(pack, data)
    local owner = data ~= nil and data.owner or nil
    if owner == nil or owner.components.locomotor == nil then
        return
    end
    pack._uc_wearer = owner
    pack._uc_onwearer = pack._uc_onwearer or function() UpdateWeight(pack) end
    for _, event in ipairs(WEARER_EVENTS) do
        pack:ListenForEvent(event, pack._uc_onwearer, owner)
    end
    UpdateWeight(pack)
end

local function OnPackOff(pack)
    local owner = pack._uc_wearer
    if owner == nil then
        return
    end
    for _, event in ipairs(WEARER_EVENTS) do
        pack:RemoveEventCallback(event, pack._uc_onwearer, owner)
    end
    if owner:IsValid() and owner.components.locomotor ~= nil then
        owner.components.locomotor:RemoveExternalSpeedMultiplier(pack, "uc_weight")
    end
    pack._uc_wearer = nil
end

--------------------------------------------------------------------------
-- Server
--------------------------------------------------------------------------

local function OnClose(inst)
    inst.components.upgradeablecontainer:TryUpgrade()
end

local function OnBurnt(inst)
    inst.components.upgradeablecontainer:RefundAll("fire")
end

local function OnDeconstruct(inst)
    local uc = inst.components.upgradeablecontainer
    uc:RefundAll("staff")
    if inst.prefab == "krampus_sack" then
        -- The sack stays (no_delete_on_deconstruct); only its pages go.
        uc:ApplySize()
    end
end

-- Hammer and explosions both finish `workable`. Upgraded chests swap the
-- callback later (chest upgrade kit), so every callback set gets wrapped.
local function WrapFinish(fn)
    if fn == nil then
        return nil
    end
    return function(inst, worker, ...)
        local uc = inst.components.upgradeablecontainer
        local pos = inst:GetPosition()
        fn(inst, worker, ...)
        -- Removed, or collapsed into a pile (chests with the vanilla upgrade kit).
        if not inst:IsValid() or inst:IsInLimbo() then
            uc:RefundAll("hammer", pos)
        end
    end
end

local function OnPreLoad(inst, data)
    if data ~= nil and data.upgradeablecontainer ~= nil then
        inst.components.upgradeablecontainer:PreLoad(data.upgradeablecontainer)
    end
end

for prefab, def in pairs(rules.DEFS) do
    AddPrefabPostInit(prefab, function(inst)
        inst._uc_a = G.net_smallbyte(inst.GUID, "upgradeablecontainers._a", "upgradeablecontainers_dirty")
        inst._uc_b = G.net_smallbyte(inst.GUID, "upgradeablecontainers._b", "upgradeablecontainers_dirty")
        if not G.TheWorld.ismastersim then
            inst:ListenForEvent("upgradeablecontainers_dirty", OnSizeDirty)
            return
        end
        if inst.components.container == nil then
            return
        end
        inst:AddComponent("upgradeablecontainer")
        if def.kind == "pack" then
            inst:ListenForEvent("equipped", OnPackEquipped)
            inst:ListenForEvent("equipped", OnPackWorn)
            inst:ListenForEvent("unequipped", OnPackOff)
            inst:ListenForEvent("upgradeablecontainer_weightchanged", UpdateWeight)
        end
        if prefab == "icepack" and cfg.insulated_first_page then
            -- Only page 1 keeps food cold; extra pages are plain storage. The
            -- preserver takes precedence over the pack's fridge tag (perishable.lua).
            local n = def.n
            inst:AddComponent("preserver")
            inst.components.preserver:SetPerishRateMultiplier(function(pack, item)
                local slot = pack.components.container ~= nil and pack.components.container:GetItemSlot(item) or nil
                return (slot ~= nil and slot > n) and 1 or G.TUNING.PERISH_FRIDGE_MULT
            end)
        end

        local PreLoad = inst.OnPreLoad
        inst.OnPreLoad = function(inst, data, newents)
            if PreLoad ~= nil then
                PreLoad(inst, data, newents)
            end
            OnPreLoad(inst, data)
        end

        inst:ListenForEvent(def.kind == "pack" and "unequipped" or "onclose", OnClose)
        inst:ListenForEvent("onburnt", OnBurnt)
        inst:ListenForEvent("burntup", OnBurnt) -- also on load, for a chest saved while burning
        inst:ListenForEvent("ondeconstructstructure", OnDeconstruct)

        local workable = inst.components.workable
        if workable ~= nil then
            workable.onfinish = WrapFinish(workable.onfinish)
            local SetOnFinishCallback = workable.SetOnFinishCallback
            function workable:SetOnFinishCallback(fn)
                SetOnFinishCallback(self, WrapFinish(fn))
            end
        end

        if prefab == "krampus_sack" and cfg.krampus_staff then
            inst.no_delete_on_deconstruct = true
        end
    end)
end

--------------------------------------------------------------------------
-- Deconstruction Staff on a Krampus Sack with pages
--------------------------------------------------------------------------

-- The staff only targets things with a recipe. This one returns nothing and
-- can't be crafted; the staff can use it only while the sack has extra pages
-- (the tag is set on the server and replicates).
if cfg.krampus_staff then
    local recipe = AddDeconstructRecipe("krampus_sack", {})
    recipe.no_deconstruction = function(target)
        return not target:HasTag("uc_paged")
    end
end
