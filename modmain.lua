local G = GLOBAL
local containers = G.require("containers")
local rules = G.require("upgradeablecontainers/rules")
local widgets = G.require("upgradeablecontainers/widgets")
local UpgradeableContainer = G.require("components/upgradeablecontainer")
local pages = G.require("upgradeablecontainers/pages")
local AllStrings = G.require("upgradeablecontainers/strings")
local effects = G.require("upgradeablecontainers/effects")
local craters = G.require("upgradeablecontainers/craters")
local mount = G.require("upgradeablecontainers/mount")

-- What effects.lua and craters.lua show, in case nothing else in the world loads it.
Assets = {
    Asset("ANIM", "anim/antlion_sinkhole.zip"),
    Asset("ANIM", "anim/attune_fx.zip"),
    Asset("ANIM", "anim/carnival_sparkle.zip"),
    Asset("ANIM", "anim/cavein_dust_fx.zip"),
    Asset("ANIM", "anim/cookiecutter_fx.zip"),
    Asset("ANIM", "anim/crab_king_bubble_fx.zip"),
    Asset("ANIM", "anim/fx_portal_items.zip"),
    Asset("ANIM", "anim/grass.zip"),
    Asset("ANIM", "anim/grass1.zip"),
    Asset("ANIM", "anim/mining_fx.zip"),
    Asset("ANIM", "anim/mining_ice_fx.zip"),
    Asset("ANIM", "anim/moon_tea_fx.zip"),
    Asset("ANIM", "anim/mudsplash.zip"),
    Asset("ANIM", "anim/pillow_equipment_fx.zip"),
    Asset("ANIM", "anim/rose_petals_fx.zip"),
    Asset("ANIM", "anim/sinkhole_spawn_fx.zip"),
    Asset("ANIM", "anim/slide_puff.zip"),
    Asset("ANIM", "anim/snowball.zip"),
    Asset("ANIM", "anim/splash.zip"),
    Asset("ANIM", "anim/splash_snow.zip"),
    Asset("ANIM", "anim/tree_petal_fx.zip"),
    Asset("ANIM", "anim/wagpunk_fx.zip"),
    Asset("ANIM", "anim/warg_gingerbread_splash.zip"),
    Asset("ANIM", "anim/wetpouch.zip"),
}

-- The game turns this list into prefabs after the mods load.
local fxlist = G.require("fx")
for _, fx in ipairs(effects.FX) do
    fxlist[#fxlist + 1] = fx
end

local builtin_defs = {}
for prefab, def in pairs(rules.DEFS) do
    builtin_defs[prefab] = def
end
local builtin_enabled = {}

local RAW = {
    off = { staff = 0, hammer = 0, fire = 0 },
    normal = { staff = 0.25, hammer = 0.25, fire = 0.10 },
    high = { staff = 0.50, hammer = 0.50, fire = 0.20 },
}

-- Backpack slowdown option: how much of the page weight curve applies.
local SLOW_SCALE = { off = 0, light = 0.5, normal = 1, heavy = 1.3 }

-- These three also set the cost: true is on with the full cost, a string is on
-- with the cheaper one, false is off (containers already expanded keep the full
-- cost for their refunds).
local packs = GetModConfigData("packs")
local scaled = GetModConfigData("dragonflychest")
local salt = GetModConfigData("saltbox")
local hops = GetModConfigData("wortox_hops")
local packs_on = packs ~= false
local cfg = {
    enabled = {
        treasurechest = GetModConfigData("chest"),
        dragonflychest = scaled ~= false,
        icebox = GetModConfigData("icebox"),
        saltbox = salt ~= false,
        fish_box = GetModConfigData("fish_box"),
        backpack = packs_on, icepack = packs_on, spicepack = packs_on, piggyback = packs_on, krampus_sack = packs_on,
    },
    other_mods = GetModConfigData("other_mods") ~= false,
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
    krampus_staff = GetModConfigData("krampus_factor") ~= 0,
    krampus_factor = GetModConfigData("krampus_factor"),
    slow_scale = SLOW_SCALE[GetModConfigData("pack_slow")] or SLOW_SCALE.normal,
    craters = GetModConfigData("craters") ~= false,
    mount_share = GetModConfigData("mount_weight"),
    wimpy_extra = GetModConfigData("wimpy_wolfgang") and 0.25 or 0,
    insulated_first_page = GetModConfigData("insulated_first_page"),
    kit_exclusive = GetModConfigData("kit_exclusive"),
    hints = GetModConfigData("hints"),
    wortox_no_hop = hops ~= "off",
    wortox_explore = hops ~= "off" and hops ~= "weight",
    heavy_lines = GetModConfigData("heavy_lines"),
    effects = GetModConfigData("effects") ~= false,
}
rules.PACK_FILL_ALL = packs ~= "first"
if salt ~= "one" then
    rules.salt_doubles_later(rules.DEFS)
end
if scaled ~= "boards" then
    rules.scale_in_center(rules.DEFS)
end
for prefab, enabled in pairs(cfg.enabled) do
    builtin_enabled[prefab] = enabled
end
G.TUNING.UPGRADEABLECONTAINERS = cfg

local registry = G.rawget(G, "UPGRADEABLECONTAINERS_DEFS")
if type(registry) ~= "table" then
    registry = {}
    G.rawset(G, "UPGRADEABLECONTAINERS_DEFS", registry)
end
local registered = {}
local hooked = {}
local resolved = {}

local function EffectiveEnabled(prefab)
    if registered[prefab] then
        local entry = G.rawget(registry, prefab)
        return entry ~= nil and entry ~= false and cfg.other_mods
            and (builtin_defs[prefab] == nil or builtin_enabled[prefab] == true)
    end
    return builtin_enabled[prefab] == true
end

cfg.enabled_for = EffectiveEnabled
widgets.set_enabled(EffectiveEnabled)

local function ParamsFor(prefab, def)
    local params = def.params
    if type(params) == "table" then
        return params
    elseif type(params) == "string" then
        return containers.params[params]
    end
    return containers.params[prefab]
end

local function CurrentDefinition(prefab)
    local entry = G.rawget(registry, prefab)
    if entry ~= nil then
        return entry == false and nil or entry
    end
    return builtin_defs[prefab]
end

local function ResolvePrefab(prefab)
    if resolved[prefab] ~= nil then
        return resolved[prefab] ~= false and resolved[prefab] or nil
    end
    local def = CurrentDefinition(prefab)
    if type(def) ~= "table" then
        rules.DEFS[prefab] = nil
        resolved[prefab] = false
        return nil
    end

    local base = ParamsFor(prefab, def)
    if base == nil or base.widget == nil then
        -- No params: the mod that owns this prefab isn't loaded.
        rules.DEFS[prefab] = nil
        resolved[prefab] = false
        return nil
    end

    local widget = base.widget
    local positions = widget.slotpos or {}
    local slots = widget.numslots or #positions
    local layout = {
        positions = positions,
        numslots = slots,
        specific = base.usespecificslotsforitems == true or widget.usespecificslotsforitems == true,
        dynamic = base.slotposfn ~= nil or base.slotscalefn ~= nil
            or widget.slotposfn ~= nil or widget.slotscalefn ~= nil,
    }
    local adopted, reason = rules.resolve(def, layout)
    if adopted == nil then
        rules.DEFS[prefab] = nil
        widgets.set_unresolved(prefab, def.kind, base)
        widgets.disable(prefab, reason or "unsupported container layout")
        resolved[prefab] = false
        return nil
    end
    rules.DEFS[prefab] = adopted
    resolved[prefab] = adopted
    return adopted
end

widgets.set_resolver(ResolvePrefab)

local OnSizeDirty, OnPackEquipped, OnPackWorn, OnPackOff, OnPackClose, UpdateWeight, WeighPages
local OfferHammer, OnClose, OnUpgraded, OnDowngraded, OnBurnt, OnDeconstruct, WrapFinish

local function HookPrefab(prefab)
    if type(prefab) ~= "string" or hooked[prefab] then
        return
    end
    hooked[prefab] = true
    AddPrefabPostInit(prefab, function(inst)
        -- Every hooked entity gets the same network schema, even if local
        -- geometry validation or options turn upgrades off.
        inst._uc_a = G.net_byte(inst.GUID, "upgradeablecontainers._a", "upgradeablecontainers_dirty")
        inst._uc_b = G.net_byte(inst.GUID, "upgradeablecontainers._b", "upgradeablecontainers_dirty")
        if cfg.hammer_downgrade then
            OfferHammer(inst)
        end
        if not G.TheWorld.ismastersim then
            inst:ListenForEvent("upgradeablecontainers_dirty", OnSizeDirty)
            return
        end
        local def = ResolvePrefab(prefab)
        if def == nil then
            if CurrentDefinition(prefab) ~= nil then
                UpgradeableContainer.KeepSaved(inst)
            end
            return
        end
        local container = inst.components.container
        if container == nil then
            UpgradeableContainer.KeepSaved(inst)
            inst:DoTaskInTime(0, function()
                if inst:IsValid() and inst.components.container ~= nil then
                    widgets.disable(prefab, "container was added after prefab initialization")
                end
            end)
            return
        end

        local data = widgets.params(prefab, 0, 0)
        local expected = widgets.expected_slots(data)
        if data == nil then
            return
        end
        local oldnumslots, oldwidget = container.numslots, container.widget
        local key = widgets.key(prefab)
        G.removesetter(container, "numslots")
        container.numslots = 0
        local ok = G.pcall(container.WidgetSetup, container, key, data)
        if not ok or container.widget ~= data.widget or container.numslots ~= expected then
            G.removesetter(container, "numslots")
            container.numslots = oldnumslots
            G.removesetter(container, "widget")
            container.widget = oldwidget
            G.makereadonly(container, "numslots")
            G.makereadonly(container, "widget")
            widgets.disable(prefab, "base widget setup did not produce the expected slot count")
            UpgradeableContainer.KeepSaved(inst)
            return
        end

        inst:AddComponent("upgradeablecontainer")
        inst.components.upgradeablecontainer._widgetdata = data
        inst.components.upgradeablecontainer._widgetkey = key
        if def.kind == "pack" then
            if inst.components.equippable ~= nil then
                WeighPages(inst.components.equippable)
            end
            inst:ListenForEvent("equipped", OnPackEquipped)
            inst:ListenForEvent("equipped", OnPackWorn)
            inst:ListenForEvent("unequipped", OnPackOff)
            inst:ListenForEvent("onremove", OnPackOff)
            inst:ListenForEvent("upgradeablecontainer_weightchanged", UpdateWeight)
        end
        if prefab == "icepack" and cfg.insulated_first_page then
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
            local uc = inst.components.upgradeablecontainer
            if uc ~= nil then
                uc:PreLoad(data ~= nil and data.upgradeablecontainer or nil, data, newents)
            end
        end

        inst:ListenForEvent("onclose", def.kind == "pack" and OnPackClose or OnClose)
        if def.kind == "pack" then
            inst:ListenForEvent("unequipped", OnClose)
        end
        if cfg.effects then
            inst:ListenForEvent("upgradeablecontainer_upgraded", OnUpgraded)
            inst:ListenForEvent("upgradeablecontainer_downgraded", OnDowngraded)
        end
        inst:ListenForEvent("onburnt", OnBurnt)
        inst:ListenForEvent("burntup", OnBurnt)
        inst:ListenForEvent("ondeconstructstructure", OnDeconstruct)

        local workable = inst.components.workable
        if workable ~= nil then
            inst._uc_work = workable.workleft -- hits a whole one takes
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

local function RegisterDefinition(prefab, value)
    registered[prefab] = true
    resolved[prefab] = nil
    if value == false then
        rules.DEFS[prefab] = nil
    elseif type(value) == "table" then
        rules.DEFS[prefab] = value
    end
    cfg.enabled[prefab] = EffectiveEnabled(prefab)
    HookPrefab(prefab)
end

for prefab in pairs(builtin_defs) do
    HookPrefab(prefab)
end
for prefab, def in pairs(registry) do
    RegisterDefinition(prefab, def)
end

-- Mods loaded after this one add their entries later, still before prefabs
-- register: hook those as they come. (__newindex only fires for new keys; a
-- later overwrite is read lazily by CurrentDefinition.)
G.setmetatable(registry, {
    __newindex = function(t, prefab, value)
        G.rawset(t, prefab, value)
        RegisterDefinition(prefab, value)
    end,
})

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
    G.STRINGS.UPGRADEABLECONTAINERS = { HEAVY = Strings.HEAVY, KIT = Strings.KIT, WORTOX = Strings.WORTOX, MOUNT = Strings.MOUNT }
end
UseLanguage()
-- Again once every mod has loaded, in case a language pack loads after this one.
AddGamePostInit(UseLanguage)

-- Every container's classified entity holds one net var per possible slot.
-- The count is fixed, so server and clients agree whatever the options say.
containers.MAXITEMSLOTS = math.max(containers.MAXITEMSLOTS, rules.MAX_SLOTS)

--------------------------------------------------------------------------
-- Client: build the container's size from the net values
--------------------------------------------------------------------------

local function ApplyClientSize(replica)
    local inst = replica.inst
    local data = widgets.params(inst.prefab, inst._uc_a:value(), inst._uc_b:value())
    if data ~= nil then
        containers.widgetsetup(replica, widgets.key(inst.prefab), data)
    end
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

OnSizeDirty = function(inst)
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
AddComponentPostInit("playercontroller", pages.HookPlayerController)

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
            and kit.prefab == "chestupgrade_stacksize"
            and kit.components.upgrader ~= nil and target.components.upgradeable ~= nil
            and kit.components.upgrader:CanUpgrade(target, doer) and target.components.upgradeable:CanUpgrade() then
            local key = LineKey(doer, Strings.KIT)
            Chatter(doer, "KIT." .. key, Strings.KIT[key])
            return true -- handled: nothing consumed, no generic "can't do that"
        end
        return Upgrade(act)
    end
end

-- A pack's vanilla walk speed.
local function PackBase(item)
    return item.prefab == "piggyback" and G.TUNING.PIGGYBACK_SPEED_MULT or 1
end

-- Page weight of a pack, as a factor on its own walk speed: the curve's speed
-- over the pack's vanilla speed (Piggyback 0.9). Both sides know the page count
-- (net var), so they agree. 1 for anything without pages.
local function PageFactor(item)
    if item == nil or item._uc_a == nil then
        return 1
    end
    local pages_count = item._uc_a:value()
    if pages_count <= 1 then
        return 1
    end
    -- The curve doesn't depend on the layout, so a side that couldn't resolve
    -- the layout still weighs the pages like the server does.
    local def = widgets.definition(item.prefab) or CurrentDefinition(item.prefab)
    if type(def) ~= "table" or def.kind ~= "pack" or type(def.full) ~= "number" then
        return 1
    end
    local curve = { full = def.full, r = def.r or rules.DEFAULT_R, n = item._uc_b:value() }
    local base = PackBase(item)
    -- Never faster with pages, whatever `full` a rule gives.
    return math.min(1, rules.pack_speed(curve, base, pages_count - 1, cfg.slow_scale) / base)
end

-- What vanilla does to slow gear after reading its speed (Equippable:
-- GetWalkSpeedMult and its replica twin): the vigor buff and the owner's own
-- modifier (WX-78's circuit). Applied to the speed with the pages in it, so the
-- page weight softens exactly as slow gear does.
local function SoftenSlowGear(owner, speed, item)
    if speed < 1 and owner:HasTag("vigorbuff") then
        speed = math.min(1, speed + 0.25)
    end
    local modifier = owner.inventory_EquippableWalkSpeedMultModifier
    if modifier ~= nil then
        speed = modifier(owner, speed, item)
    end
    return speed
end

-- The pack's own walk speed stays as the game (or another mod) sets it; the
-- pages multiply what it reports. Server side, per instance.
WeighPages = function(equippable)
    if equippable._uc_weighed then
        return
    end
    equippable._uc_weighed = true
    local GetWalkSpeedMult = equippable.GetWalkSpeedMult
    function equippable:GetWalkSpeedMult(...)
        local factor = PageFactor(self.inst)
        if factor == 1 then
            return GetWalkSpeedMult(self, ...) -- no pages: whatever the game or other mods say
        end
        local speed = (self.walkspeedmult or 1) * factor
        local owner = self.inst.components.inventoryitem ~= nil and self.inst.components.inventoryitem.owner or nil
        if owner ~= nil and self.isequipped then
            speed = SoftenSlowGear(owner, speed, self.inst)
        end
        return speed
    end
end

-- Clients read a pack's speed from its replica; the same, from the replicated
-- base speed and page count. Patched once on the class, not per item.
do
    local InventoryItemReplica = G.require("components/inventoryitem_replica")
    local GetWalkSpeedMult = InventoryItemReplica.GetWalkSpeedMult
    function InventoryItemReplica:GetWalkSpeedMult(...)
        local factor = (self.inst.components.equippable == nil and self.classified ~= nil) and PageFactor(self.inst) or 1
        if factor == 1 then
            return GetWalkSpeedMult(self, ...)
        end
        local speed = self.classified.walkspeedmult:value() / 100 * factor
        local equippable = self.inst.replica.equippable
        if equippable ~= nil and equippable:IsEquipped() and G.ThePlayer ~= nil then
            speed = SoftenSlowGear(G.ThePlayer, speed, self.inst)
        end
        return speed
    end
end

-- A backpack with extra pages, except the Krampus Sack, weighs a Wortox down:
-- his hop penalty is the pack's vanilla speed over its speed with its pages.
local function PackHopPenalty(item)
    if item == nil or item.prefab == "krampus_sack" then
        return 1
    end
    return 1 / PageFactor(item)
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
        -- This runs every frame and each test scans for entities: six at
        -- most, evenly spread from his reach down to half a unit away.
        local far = dist / penalty
        local first
        for i = 0, far > 0.5 and 5 or 0 do
            local r = far - i * (far - 0.5) / 5
            local spot = G.Vector3(x + dx * r / dist, 0, z + dz * r / dist)
            if inst:CanBlinkTo(spot) then
                return spot
            end
            first = first or spot
        end
        return first or pos -- nowhere to land: still not past his reach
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
            inst.TryToPortalHop = function(inst, souls, consumeall, ...)
                -- Not a hop: the game settles a pending soul echo this way
                -- before he opens a Soul Jar or stores a soul in it.
                local settle = consumeall and inst.finishportalhoptask ~= nil
                    and not (inst.sg ~= nil and inst.sg.currentstate.name == "portal_jumpin_pre")
                return (settle or not TooHeavyToHop(inst)) and TryToPortalHop(inst, souls, consumeall, ...)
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
OnPackEquipped = function(inst, data)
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
        local uc = inst.components.upgradeablecontainer
        local base = uc.basespeed or 1
        local speed = rules.pack_speed(uc.def, base, #uc.steps, cfg.slow_scale)
        if #uc.steps > 0 and rules.feels_heavy(1, speed, cfg.heavy_lines) then
            local key = LineKey(owner, Strings.HEAVY)
            path, list = "HEAVY." .. key, Strings.HEAVY[key]
        end
    end
    if list ~= nil then
        owner:DoTaskInTime(0.5, function()
            -- Checked again: a quick off-and-on queues a second task.
            if inst.components.equippable ~= nil and inst.components.equippable:IsEquipped()
                and inst.components.inventoryitem.owner == owner and PackLineReady(owner) then
                owner.uc_pack_line_time = G.GetTime()
                Chatter(owner, path, list)
            end
        end)
    end
end

-- Riding skips equipment speed and mighty Wolfgang ignores slow gear, so there
-- an external multiplier on the wearer charges part of the page weight
-- (option "Weight while riding or mighty"); wimpy Wolfgang pays extra on top
-- of the pack's own (paged) speed.
local function WeightState(owner)
    if owner.components.rider ~= nil and owner.components.rider:IsRiding() then
        return "riding"
    end
    local mightiness = owner.components.mightiness
    return mightiness ~= nil and mightiness:GetState() or nil
end

-- How much of its speed the packs someone wears would leave their mount. Both
-- sides work it out alike, from the page counts.
local function RideSpeed(inst)
    local inventory = inst.replica.inventory
    local speed = 1
    if inventory ~= nil then
        for _, slot in pairs(G.EQUIPSLOTS) do
            local item = inventory:GetEquippedItem(slot)
            local factor = PageFactor(item)
            if factor < 1 then
                local base = PackBase(item)
                speed = speed * rules.weight_multiplier(base, base * factor, "riding", cfg.mount_share, 0)
            end
        end
    end
    return speed
end

local function SayTooHeavyToRide(inst)
    inst.uc_pack_line_time = G.GetTime() -- in place of the line for putting the pack on
    if inst:HasTag("mime") then
        Chatter(inst, "HEAVY.WES", Strings.HEAVY.WES)
    else
        Chatter(inst, "MOUNT", Strings.MOUNT)
    end
end

-- Put on in the saddle, a pack too heavy to ride with brings its wearer down.
-- A tick later: the pack or the mount may still be settling in.
local function CheckRider(owner)
    owner:DoTaskInTime(0, function()
        if owner.components.rider:IsRiding() and not owner.sg:HasStateTag("dismounting")
            and RideSpeed(owner) <= rules.MOUNT_LIMIT then
            owner.components.rider:Dismount()
            SayTooHeavyToRide(owner)
        end
    end)
end

UpdateWeight = function(pack)
    local owner = pack._uc_wearer
    local locomotor = owner ~= nil and owner:IsValid() and owner.components.locomotor or nil
    if locomotor == nil then
        return
    end
    if pack.components.equippable == nil then
        locomotor:RemoveExternalSpeedMultiplier(pack, "uc_weight")
        craters.Stop(pack)
        return
    end
    -- By the pack's own weight: the ground doesn't care who carries it.
    local factor, base = PageFactor(pack), pack.components.upgradeablecontainer.basespeed or 1
    local size, every = rules.crater((pack.components.equippable.walkspeedmult or 1) * factor)
    if cfg.craters and factor < 1 and size ~= nil and owner:HasTag("player") then
        craters.Start(pack, owner, size, every, cfg.heavy_lines > 0)
    else
        craters.Stop(pack)
    end
    local state = WeightState(owner)
    local m = rules.weight_multiplier(base, base * factor, state, cfg.mount_share, cfg.wimpy_extra)
    if state == "riding" and m < 1 then
        CheckRider(owner)
    end
    if m < 1 then
        locomotor:SetExternalSpeedMultiplier(pack, "uc_weight", m)
    else
        locomotor:RemoveExternalSpeedMultiplier(pack, "uc_weight")
    end
end

local WEARER_EVENTS = { "mounted", "dismounted", "mightiness_statechange" }

OnPackWorn = function(pack, data)
    local owner = data ~= nil and data.owner or nil
    if owner == nil or owner.components.locomotor == nil then
        return
    end
    if pack.components.equippable ~= nil then
        WeighPages(pack.components.equippable) -- in case it was added after our postinit
    end
    pack._uc_wearer = owner
    pack._uc_onwearer = pack._uc_onwearer or function() UpdateWeight(pack) end
    for _, event in ipairs(WEARER_EVENTS) do
        pack:ListenForEvent(event, pack._uc_onwearer, owner)
    end
    UpdateWeight(pack)
end

OnPackOff = function(pack)
    craters.Stop(pack)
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

if cfg.mount_share > 0 and cfg.slow_scale > 0 then
    -- The animation of a mount follows its speed (mount.lua).
    local function MountPace(inst)
        local rider = inst.replica.rider
        return rider ~= nil and rider:IsRiding() and RideSpeed(inst) or 1
    end
    for _, name in ipairs({ "wilson", "wilson_client" }) do
        AddStategraphPostInit(name, function(sg)
            mount.HookStates(sg, MountPace)
        end)
    end

    -- Too heavy to climb on: the action is still offered, so the player hears
    -- why. instant: loading, which CheckRider sees to.
    AddComponentPostInit("rider", function(self)
        local Mount = self.Mount
        function self:Mount(target, instant, ...)
            if not instant and RideSpeed(self.inst) <= rules.MOUNT_LIMIT then
                SayTooHeavyToRide(self.inst)
                return
            end
            return Mount(self, target, instant, ...)
        end
    end)
end

--------------------------------------------------------------------------
-- Server
--------------------------------------------------------------------------

-- What a hammer is hitting right now.
local hammered

OnClose = function(inst)
    local workable = inst.components.workable
    if workable ~= nil and workable.lastworktime == G.GetTime() then
        return -- a blow shut it: not a player closing it to upgrade
    end
    inst.components.upgradeablecontainer:TryUpgrade()
end

OnPackClose = function(inst)
    if inst.components.equippable == nil and inst ~= hammered then
        inst.components.upgradeablecontainer:TryUpgrade()
    end
end

OnUpgraded = function(inst)
    effects.Play(inst, inst.components.upgradeablecontainer.def.kind, "up")
end

OnDowngraded = function(inst)
    effects.Play(inst, inst.components.upgradeablecontainer.def.kind, "down")
end

OnBurnt = function(inst)
    inst.components.upgradeablecontainer:RefundAll("fire")
end

OnDeconstruct = function(inst)
    local uc = inst.components.upgradeablecontainer
    uc:RefundAll("staff")
    if inst.prefab == "krampus_sack" then
        -- The sack stays (no_delete_on_deconstruct); only its pages go.
        uc:ApplySize()
    end
end

-- A backpack with pages can be hammered on the ground, one page a blow. It gets
-- no `workable` and no HAMMER_workable tag: the game takes things with those for
-- structures (monsters and Woodie's charge smash them, the Pig King's games
-- won't start around them). Both sides ask IsActionValid; the server checks again.
OfferHammer = function(inst)
    local IsActionValid = inst.IsActionValid
    inst.IsActionValid = function(inst, action, right)
        if action == G.ACTIONS.HAMMER and inst:HasTag("uc_paged") then
            return right == true
        end
        return IsActionValid(inst, action, right)
    end
end

local Hammer, ValidHammer = G.ACTIONS.HAMMER.fn, G.ACTIONS.HAMMER.validfn
local function HitsPages(act)
    return cfg.hammer_downgrade and act.target ~= nil and act.target:HasTag("uc_paged")
        and act.target.components.upgradeablecontainer ~= nil
end
G.ACTIONS.HAMMER.validfn = function(act)
    if HitsPages(act) then
        return act.doer ~= nil and act.doer:HasTag("player") and not act.target:IsInLimbo()
    end
    return ValidHammer(act)
end
G.ACTIONS.HAMMER.fn = function(act)
    hammered = act.target
    local ok, reason
    if HitsPages(act) then
        ok = hammered.components.upgradeablecontainer:Undo()
    else
        ok, reason = Hammer(act)
    end
    hammered = nil
    return ok, reason
end

-- A player who hammers an upgraded chest down takes off its last upgrade, and
-- the chest is whole again. One on fire breaks as usual, which puts it out.
local function HammeredOff(inst, worker)
    if not cfg.hammer_downgrade or inst ~= hammered or worker == nil or not worker:HasTag("player")
        or inst.components.burnable ~= nil and inst.components.burnable:IsBurning()
        or not inst.components.upgradeablecontainer:Undo() then
        return false
    end
    inst.components.workable:SetWorkLeft(inst._uc_work)
    return true
end

-- Hammer and explosions both finish `workable`. Upgraded chests swap the
-- callback later (chest upgrade kit), so every callback set gets wrapped.
WrapFinish = function(fn)
    if fn == nil then
        return nil
    end
    return function(inst, worker, ...)
        if HammeredOff(inst, worker) then
            return
        end
        local uc = inst.components.upgradeablecontainer
        local pos = inst:GetPosition()
        fn(inst, worker, ...)
        -- Removed, or collapsed into a pile (chests with the vanilla upgrade kit).
        if not inst:IsValid() or inst:IsInLimbo() then
            uc:RefundAll("hammer", pos)
        end
    end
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
