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

-- Backpack slowdown per page: first upgrade, each later one.
local SLOW = {
    off = { first = 0, step = 0 },
    light = { first = 0.05, step = 0.02 },
    normal = { first = 0.10, step = 0.04 },
    heavy = { first = 0.10, step = 0.06 },
}
local piggyback_step = GetModConfigData("piggyback_slow")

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
    max_pages = GetModConfigData("max_pages"),
    hammer_downgrade = GetModConfigData("hammer_downgrade"),
    refund = {
        staff = GetModConfigData("refund_staff"),
        hammer = GetModConfigData("refund_hammer"),
        fire = GetModConfigData("refund_fire"),
    },
    raw = RAW[GetModConfigData("raw")] or RAW.normal,
    smolder = GetModConfigData("smolder"),
    krampus_staff = GetModConfigData("krampus_staff"),
    krampus_factor = GetModConfigData("krampus_factor"),
    slow = {
        pack = SLOW[GetModConfigData("pack_slow")] or SLOW.normal,
        piggyback = { first = piggyback_step, step = piggyback_step },
    },
    wortox_no_hop = GetModConfigData("wortox_no_hop"),
    heavy_lines = GetModConfigData("heavy_lines"),
}
G.TUNING.UPGRADEABLECONTAINERS = cfg

local Strings = AllStrings[G.LOC.GetLocaleCode()] or AllStrings.en
pages.strings = Strings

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
            for _, key in ipairs({ "border", "top", "center", "line_first" }) do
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
    if self.classified ~= nil then
        -- Attached inside the constructor, before the net values were read.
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

-- Lines live in STRINGS in each client's language, the same count per
-- language; players speak them by index (talker chatter), so every client
-- reads them in its own language.
G.STRINGS.UPGRADEABLECONTAINERS = { HEAVY = Strings.HEAVY, WORTOX = Strings.WORTOX }

local function Chatter(player, list)
    local talker = player.components.talker
    if talker ~= nil and talker.chatter ~= nil then
        talker:Chatter("UPGRADEABLECONTAINERS." .. list, math.random(#Strings[list]))
    end
end

-- A backpack with extra pages, except the Krampus Sack, weighs a Wortox down.
local function WeighsWortoxDown(item)
    return item ~= nil and item:HasTag("uc_paged") and item.prefab ~= "krampus_sack"
end

local function WearsHeavyPack(inst)
    local inventory = inst.replica.inventory
    if inventory == nil then
        return false
    end
    for _, slot in pairs(G.EQUIPSLOTS) do
        if WeighsWortoxDown(inventory:GetEquippedItem(slot)) then
            return true
        end
    end
    return false
end

-- Chatter needs its net vars on every player, on server and clients alike.
AddPlayerPostInit(function(inst)
    if inst.components.talker ~= nil then
        inst.components.talker:MakeChatter()
    end
end)

if cfg.wortox_no_hop then
    AddPrefabPostInit("wortox", function(inst)
        -- CanSoulhop decides on both sides whether the hop (and map hop)
        -- action shows up; TryToPortalHop is the server's last word.
        local CanSoulhop = inst.CanSoulhop
        if CanSoulhop ~= nil then
            inst.CanSoulhop = function(inst, ...)
                return not WearsHeavyPack(inst) and CanSoulhop(inst, ...)
            end
        end
        local TryToPortalHop = inst.TryToPortalHop
        if TryToPortalHop ~= nil then
            inst.TryToPortalHop = function(inst, ...)
                return not WearsHeavyPack(inst) and TryToPortalHop(inst, ...)
            end
        end
    end)
end

-- Said once, half a second after putting the pack on, if it's still on.
local function OnPackEquipped(inst, data)
    local owner = data ~= nil and data.owner or nil
    -- Not when a player loads in (login, shard migration) already wearing it.
    if owner == nil or not owner:HasTag("player") or owner.components.inventory == nil or owner.components.inventory.isloading then
        return
    end
    local list
    if cfg.wortox_no_hop and owner.prefab == "wortox" and WeighsWortoxDown(inst) then
        list = "WORTOX"
    else
        local equippable = inst.components.equippable
        if #inst.components.upgradeablecontainer.steps > 0
            and rules.feels_heavy(1, equippable.walkspeedmult or 1, cfg.heavy_lines) then
            list = "HEAVY"
        end
    end
    if list ~= nil then
        owner:DoTaskInTime(0.5, function()
            if inst.components.equippable:IsEquipped() and inst.components.inventoryitem.owner == owner then
                Chatter(owner, list)
            end
        end)
    end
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
