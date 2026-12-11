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
    wortox_krampus_only = GetModConfigData("wortox_krampus_only"),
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
-- Wortox wears no upgraded backpack except the Krampus Sack
--------------------------------------------------------------------------

-- Wraps IsRestricted of an equippable or its replica: both sides ask it
-- (server to equip, client to offer the action). uc_paged replicates.
-- On load the server asks through IsRestricted_FromLoad: a Wortox who logged
-- out wearing one keeps it on until he takes it off, instead of the game
-- leaving it on the ground.
local function KeepFromWortox(equippable, item)
    local IsRestricted = equippable.IsRestricted
    function equippable:IsRestricted(target)
        return (not self._uc_loading and target ~= nil and target.prefab == "wortox" and item:HasTag("uc_paged"))
            or IsRestricted(self, target)
    end
    local IsRestricted_FromLoad = equippable.IsRestricted_FromLoad
    if IsRestricted_FromLoad ~= nil then
        function equippable:IsRestricted_FromLoad(target)
            self._uc_loading = true
            local restricted = IsRestricted_FromLoad(self, target)
            self._uc_loading = nil
            return restricted
        end
    end
end

local function WortoxBlockable(prefab)
    local def = prefab ~= nil and rules.DEFS[prefab] or nil
    return cfg.wortox_krampus_only and def ~= nil and def.kind == "pack" and prefab ~= "krampus_sack"
end

-- Clients: the replica is built after the prefab name is set. On the server
-- it is built inside the prefab function (no name yet) and wrapped below.
AddClassPostConstruct("components/equippable_replica", function(self)
    if not G.TheWorld.ismastersim and WortoxBlockable(self.inst.prefab) then
        KeepFromWortox(self, self.inst)
    end
end)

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
        if WortoxBlockable(prefab) then
            KeepFromWortox(inst.components.equippable, inst)
            KeepFromWortox(inst.replica.equippable, inst)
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
