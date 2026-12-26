-- Server side of an upgradeable container: its steps, size, and refunds.
local rules = require("upgradeablecontainers/rules")
local widgets = require("upgradeablecontainers/widgets")

local CONTAINER_PROPS = {
    "numslots", "acceptsstacks", "usespecificslotsforitems", "issidewidget",
    "type", "widget", "itemtestfn", "priorityfn", "openlimit",
}

local function Cfg()
    return TUNING.UPGRADEABLECONTAINERS
end

local UpgradeableContainer = Class(function(self, inst)
    self.inst = inst
    self.def = rules.DEFS[inst.prefab]
    self.steps = {}
    -- The pack's vanilla speed (Piggyback 0.9) that the page curve starts from.
    self.basespeed = inst.prefab == "piggyback" and TUNING.PIGGYBACK_SPEED_MULT or 1
end)

function UpgradeableContainer:Size(steps)
    return rules.size(self.def, steps or self.steps)
end

-- Chests publish absolute dimensions; zeroes mean the resolved base layout.
-- Packs publish their absolute page count (zero: one base page) and their
-- slots per page, so a client whose own layout differs still agrees.
function UpgradeableContainer:NetValues(steps)
    steps = steps or self.steps
    if self.def.kind == "pack" then
        if #steps == 0 then
            return 0, 0
        end
        return rules.size(self.def, steps), self.def.n
    elseif #steps == 0 then
        return 0, 0
    end
    return rules.size(self.def, steps)
end

local function SetNet(inst, a, b)
    if inst._uc_a ~= nil and inst:IsValid() then
        inst._uc_a:set(a)
        inst._uc_b:set(b)
    end
end

local function DropInStacks(item, inst)
    local x, y, z = inst.Transform:GetWorldPosition()
    local stackable = item.components.stackable
    while stackable ~= nil and stackable:StackSize() > stackable.maxsize do
        local part = stackable:Get(stackable.maxsize)
        part.Transform:SetPosition(x, y, z)
        part.components.inventoryitem:OnDropped(true)
    end
    item.Transform:SetPosition(x, y, z)
    item.components.inventoryitem:OnDropped(true)
end

local function Snapshot(container)
    local props = {}
    for _, name in ipairs(CONTAINER_PROPS) do
        props[name] = container[name]
    end
    return props
end

local function SetupWidget(container, key, data)
    removesetter(container, "numslots")
    container.numslots = 0
    container:WidgetSetup(key, data)
end

local function RestoreWidget(container, props, key, data)
    if data ~= nil then
        pcall(SetupWidget, container, key, data)
    end
    for _, name in ipairs(CONTAINER_PROPS) do
        removesetter(container, name)
        container[name] = props[name]
    end
    for _, name in ipairs(CONTAINER_PROPS) do
        makereadonly(container, name)
    end
    local replica = container.inst.replica ~= nil and container.inst.replica.container or nil
    if replica ~= nil and data ~= nil then
        pcall(replica.WidgetSetup, replica, key, data)
    end
end

local function CanRepresent(def, a, b, slots)
    return slots ~= nil and slots <= rules.MAX_SLOTS
        and a >= 0 and a <= 255 and b >= 0 and b <= 255
        and (def.kind ~= "pack" or a == 0 or a * def.n == slots)
end

local logged = {}
local function LogOnce(prefab, reason)
    if not logged[prefab .. reason] then
        logged[prefab .. reason] = true
        print("[Upgradeable Containers] " .. prefab .. ": resize refused (" .. reason .. ")")
    end
end

-- Configure and verify a candidate size before its step or net values change.
-- consume runs only after WidgetSetup succeeds and returns units to destroy.
-- A refusal is about this instance, so it is logged, not a switch-off.
function UpgradeableContainer:ApplySize(steps, remap, consume)
    steps = steps or self.steps
    local container = self.inst.components.container
    if container == nil then
        return true
    elseif container.readonlycontainer then
        LogOnce(self.inst.prefab, "container is read-only")
        return false
    end

    local a, b = self:NetValues(steps)
    local data = widgets.params(self.inst.prefab, a, b)
    local newslots = widgets.expected_slots(data)
    if not CanRepresent(self.def, a, b, newslots) then
        LogOnce(self.inst.prefab, "target size is not representable")
        return false
    end

    local olda, oldb = self:NetValues(self.steps)
    local olddata = self._widgetdata or widgets.params(self.inst.prefab, olda, oldb)
    local oldkey = self._widgetkey or widgets.key(self.inst.prefab)
    local oldprops = Snapshot(container)
    local key = widgets.key(self.inst.prefab)

    -- Take out what sits past the new size before shrinking: once the slots
    -- are gone the classified can no longer clear them, and clients would keep
    -- a ghost item there if the container grows again.
    local ignore = container.ignoreoverstacked
    container.ignoreoverstacked = true
    local outside = {}
    for slot, item in pairs(container.slots) do
        if item ~= nil and slot > newslots then
            outside[#outside + 1] = { item = container:RemoveItemBySlot(slot), from = slot }
        end
    end
    local function PutBack()
        for _, m in ipairs(outside) do
            if m.item ~= nil and not container:GiveItem(m.item, m.from, nil, false) then
                DropInStacks(m.item, self.inst)
            end
        end
        container.ignoreoverstacked = ignore
    end

    local ok = pcall(SetupWidget, container, key, data)
    if not ok or container.widget ~= data.widget or container.numslots ~= newslots then
        RestoreWidget(container, oldprops, oldkey, olddata)
        PutBack()
        LogOnce(self.inst.prefab, "widget setup did not produce the expected slot count")
        return false
    end

    local consumed
    if consume ~= nil then
        consumed = consume()
        if consumed == nil then
            RestoreWidget(container, oldprops, oldkey, olddata)
            PutBack()
            return false
        end
    end

    local moving = {}
    for _, m in ipairs(outside) do
        if m.item ~= nil then
            moving[#moving + 1] = { item = m.item, slot = remap ~= nil and remap(m.from) or nil }
        end
    end
    if remap ~= nil then
        for slot, item in pairs(container.slots) do
            local moved = item ~= nil and container:RemoveItemBySlot(slot) or nil
            if moved ~= nil then
                moving[#moving + 1] = { item = moved, slot = remap(slot) }
            end
        end
    end
    for _, m in ipairs(moving) do
        local slot = m.slot ~= nil and m.slot <= newslots and m.slot or nil
        if not container:GiveItem(m.item, slot, nil, false) then
            DropInStacks(m.item, self.inst)
        end
    end
    container.ignoreoverstacked = ignore
    for _, item in ipairs(consumed or {}) do
        if item:IsValid() then
            item:Remove()
        end
    end

    self._widgetdata = data
    self._widgetkey = key
    return true
end

function UpgradeableContainer:CommitSize(steps)
    self.steps = steps
    local a, b = self:NetValues()
    SetNet(self.inst, a, b)
    if self.def.kind == "pack" then
        self.inst:AddOrRemoveTag("uc_paged", #self.steps > 0)
        if self.hammerable then
            self.inst.components.workable:SetWorkable(#self.steps > 0)
        end
        self:ApplySpeed()
    end
end

function UpgradeableContainer:ApplySpeed()
    -- The page weight lives in the pack's GetWalkSpeedMult wrapper (modmain);
    -- listeners refresh the wearer's riding/mighty/wimpy multiplier.
    self.inst:PushEvent("upgradeablecontainer_weightchanged")
end

function UpgradeableContainer:MaxPages()
    return rules.max_pages(self.def, Cfg().pack_cap)
end

local function EnabledFor(prefab)
    local cfg = Cfg()
    if cfg.enabled_for ~= nil then
        return cfg.enabled_for(prefab)
    end
    return cfg.enabled[prefab] == true
end

local function CanSpend(container, required, def)
    if container.readonlycontainer then
        return false
    end
    for slot, prefab in pairs(required) do
        local item = container.slots[slot]
        local count = item ~= nil and item.prefab == prefab
            and (item.components.stackable ~= nil and item.components.stackable:StackSize() or 1) or 0
        if count < rules.count(def, prefab) then
            return false
        end
    end
    return true
end

local function RemoveRequired(container, required, def)
    local removed = {}
    for slot, prefab in pairs(required) do
        for _ = 1, rules.count(def, prefab) do
            local item = container.slots[slot]
            local one = item ~= nil and container:RemoveItem(item, false) or nil
            if one == nil then
                for _, old in ipairs(removed) do
                    container:GiveItem(old.item, old.slot, nil, false)
                end
                return nil
            end
            removed[#removed + 1] = { item = one, slot = slot }
        end
    end
    local out = {}
    for _, entry in ipairs(removed) do
        out[#out + 1] = entry.item
    end
    return out
end

function UpgradeableContainer:TryUpgrade()
    local container = self.inst.components.container
    if container == nil or container.readonlycontainer or self.inst:HasTag("burnt") or container:IsOpen()
        or widgets.is_disabled(self.inst.prefab) then
        return
    end
    if not EnabledFor(self.inst.prefab) then
        return
    end
    -- The game closes a chest while applying the Elastispacer, before it turns
    -- infinite stacks on: the upgrade count is already up by then.
    local upgradeable = self.inst.components.upgradeable
    if self.def.kind == "chest" and Cfg().kit_exclusive
        and (container.infinitestacksize or upgradeable ~= nil
            and upgradeable.upgradetype == UPGRADETYPES.CHEST and upgradeable.numupgrades > 0) then
        return
    end

    local a, b = self:Size()
    local max_pages = self.def.kind == "pack" and self:MaxPages() or nil
    local kind = rules.find_upgrade(self.def, Cfg().mode, a, b, Cfg().max_extra, max_pages, function(slot)
        local item = container.slots[slot]
        if item == nil then
            return nil
        end
        return item.prefab, item.components.stackable ~= nil and item.components.stackable:StackSize() or 1
    end)
    if kind == nil then
        return
    end

    local required = rules.required(self.def, kind, a, b)
    if not CanSpend(container, required, self.def) then
        return
    end
    local candidate = self:GetSteps()
    candidate[#candidate + 1] = kind
    local remap = self.def.kind == "chest" and function(slot)
        return rules.remap(kind, a, slot)
    end or nil
    if not self:ApplySize(candidate, remap, function()
        return RemoveRequired(container, required, self.def)
    end) then
        return
    end
    self:CommitSize(candidate)
    self:Announce("upgradeablecontainer_upgraded", { step = kind })
end

-- A pack with pages can be hammered on the ground, one page a blow. Only by a
-- player: monsters that smash everything around them do nothing to it.
function UpgradeableContainer:MakeHammerable()
    local inst = self.inst
    if inst.components.workable ~= nil then
        return
    end
    self.hammerable = true
    local workable = inst:AddComponent("workable")
    workable:SetWorkAction(ACTIONS.HAMMER)
    workable:SetWorkLeft(1)
    workable:SetWorkMultiplierFn(function(_, worker)
        return worker:HasTag("player") and 1 or 0
    end)
    workable:SetOnFinishCallback(function()
        self:Undo()
        workable:SetWorkLeft(1)
        workable:SetWorkable(#self.steps > 0)
    end)
    workable:SetWorkable(#self.steps > 0)
end

-- Takes off the last upgrade and drops its refund. False if nothing changed.
function UpgradeableContainer:Undo()
    local container = self.inst.components.container
    if container == nil or #self.steps == 0 or widgets.is_disabled(self.inst.prefab) then
        return false
    end
    container:Close()
    local refund = rules.refund(self.def, self.steps, #self.steps, Cfg().refund.hammer, Cfg().raw.hammer, math.random, not Cfg().refund_decay)
    local candidate = self:GetSteps()
    local undone = table.remove(candidate)
    if not self:ApplySize(candidate) then
        return false
    end
    self:CommitSize(candidate)
    self:Spawn(refund, {})
    self:Announce("upgradeablecontainer_downgraded", { step = undone, refund = refund })
    return true
end

-- Drops { [prefab] = count } as full stacks at pos (the container by default).
function UpgradeableContainer:Spawn(items, opts)
    local x, y, z
    if opts.pos ~= nil then
        x, y, z = opts.pos:Get()
    else
        x, y, z = self.inst.Transform:GetWorldPosition()
    end
    for prefab, count in pairs(items) do
        while count > 0 do
            local item = SpawnPrefab(prefab)
            if item == nil then
                break
            end
            local n = 1
            if item.components.stackable ~= nil then
                n = math.min(count, item.components.stackable.maxsize)
                item.components.stackable:SetStackSize(n)
            end
            count = count - n
            item.Transform:SetPosition(x, y, z)
            if item.components.inventoryitem ~= nil then
                item.components.inventoryitem:OnDropped(true)
            end
            if opts.smolder ~= nil and opts.smolder > 0 and math.random() < opts.smolder
                and item.components.burnable ~= nil and not item:HasTag("fireimmune") then
                item.components.burnable:StartWildfire()
            end
        end
    end
end

local function ShrinkIfKept(inst)
    local uc = inst.components.upgradeablecontainer
    if inst.components.container ~= nil and #uc.steps == 0 then
        uc:ApplySize()
    end
end

function UpgradeableContainer:RefundAll(way, pos)
    if #self.steps == 0 then
        return
    end
    local base = Cfg().refund[way]
    if way == "staff" and self.inst.prefab == "krampus_sack" then
        base = base * Cfg().krampus_factor
    end
    local refund = rules.refund(self.def, self.steps, 1, base, Cfg().raw[way], math.random, not Cfg().refund_decay)
    local lost = self.steps
    self:CommitSize({})
    self:Spawn(refund, { pos = pos, smolder = way == "fire" and Cfg().smolder or nil })
    self:Announce("upgradeablecontainer_refunded", { way = way, lost = lost, refund = refund })
    if self.inst:IsValid() then
        self.inst:DoTaskInTime(0, ShrinkIfKept)
    end
end

-- Rebuild the save table so moved entries never overwrite one another.
local function RehomeSavedItems(items, slots)
    if type(items) ~= "table" then
        return {}
    end
    local kept, overflow = {}, {}
    for key, record in pairs(items) do
        local slot = tonumber(key)
        if slot ~= nil and slot >= 1 and slot <= slots and slot == math.floor(slot) then
            kept[slot] = record
        else
            overflow[#overflow + 1] = record
        end
    end
    local rest = {}
    local free = 1
    for _, record in ipairs(overflow) do
        while free <= slots and kept[free] ~= nil do
            free = free + 1
        end
        if free <= slots then
            kept[free] = record
            free = free + 1
        else
            rest[#rest + 1] = record
        end
    end
    return kept, rest
end

local function DropAt(item, target)
    local x, y, z = target.Transform:GetWorldPosition()
    item.Transform:SetPosition(x, y, z)
    if item.components.inventoryitem ~= nil then
        item.components.inventoryitem:OnDropped(true)
    end
end

local function GiveOverflow(inst, record, newents)
    local item = SpawnSaveRecord(record, newents)
    if item == nil then
        return
    end
    local inventoryitem = inst.components.inventoryitem
    local owner = inventoryitem ~= nil and inventoryitem:GetGrandOwner() or nil
    if owner ~= nil and owner.components.inventory ~= nil then
        if not owner.components.inventory:GiveItem(item, nil, nil, false) then
            DropAt(item, owner)
        end
    elseif owner ~= nil and owner.components.container ~= nil then
        if not owner.components.container:GiveItem(item, nil, nil, false) then
            DropAt(item, owner)
        end
    else
        DropAt(item, inst)
    end
end

-- Item records past the container's slot count: into free slots first, the
-- rest to the owner (or dropped by it) a tick later. Never at the world
-- origin, where a pack in an inventory would otherwise drop them.
local function RehomeOverflow(inst, entitydata, newents)
    local container = inst.components.container
    local itemdata = entitydata ~= nil and entitydata.container or nil
    if container == nil or itemdata == nil or type(itemdata.items) ~= "table" then
        return
    end
    local items, overflow = RehomeSavedItems(itemdata.items, container.numslots)
    itemdata.items = items
    if #overflow > 0 then
        inst:DoTaskInTime(0, function()
            if inst:IsValid() then
                for _, record in ipairs(overflow) do
                    GiveOverflow(inst, record, newents)
                end
            end
        end)
    end
end

-- For a prefab whose upgrades are off this session (its layout became
-- unsupported, e.g. another mod changed it): carry the saved steps through
-- untouched, so they come back if the cause goes away, and keep items that
-- no longer fit out of the void.
function UpgradeableContainer.KeepSaved(inst)
    local PreLoad, OnSave = inst.OnPreLoad, inst.OnSave
    inst.OnPreLoad = function(inst, data, newents)
        if PreLoad ~= nil then
            PreLoad(inst, data, newents)
        end
        inst._uc_saved = data ~= nil and data.upgradeablecontainer or nil
        if inst._uc_saved ~= nil then
            RehomeOverflow(inst, data, newents)
        end
    end
    inst.OnSave = function(inst, data)
        local refs = OnSave ~= nil and OnSave(inst, data) or nil
        if inst._uc_saved ~= nil then
            data.upgradeablecontainer = inst._uc_saved
        end
        return refs
    end
end

-- `base` is the layout the steps were bought on, so a later change to the
-- container's layout (another mod, an option) can be told apart. Saved steps
-- that couldn't be applied on load are written back as they were, so a
-- passing problem never costs paid upgrades.
function UpgradeableContainer:OnSave()
    if #self.steps == 0 and self._unapplied ~= nil then
        return self._unapplied
    end
    local base = self.def.kind == "pack"
        and { n = self.def.n }
        or { cols = self.def.cols, rows = self.def.rows }
    local declared = self.def.declared or {}
    if #self.steps == 0 and base.n == declared.n and base.cols == declared.cols and base.rows == declared.rows then
        return nil
    end
    return { steps = self:GetSteps(), base = base }
end

-- Called from OnPreLoad before the container loads saved items.
function UpgradeableContainer:PreLoad(data, entitydata, newents)
    local steps = data ~= nil and type(data.steps) == "table" and data.steps or {}
    self._unapplied = nil
    if not self:SetSteps(steps) and #steps > 0 then
        self._unapplied = data
    end
    if self.inst.components.container == nil then
        return
    end

    RehomeOverflow(self.inst, entitydata, newents)
end

function UpgradeableContainer:GetSteps()
    local steps = {}
    for i, step in ipairs(self.steps) do
        steps[i] = step
    end
    return steps
end

-- Set known steps in order, stopping before a size exceeds the shared ceiling.
function UpgradeableContainer:SetSteps(steps)
    local valid = self.def.kind == "pack" and { page = true } or { ring = true, col = true, row = true }
    local candidate = {}
    local max_pages = self.def.kind == "pack" and rules.max_pages(self.def, rules.MAX_SLOTS) or nil
    for _, step in ipairs(steps or {}) do
        if valid[step] then
            local a, b = rules.size(self.def, candidate)
            if rules.fits(self.def, step, a, b, nil, max_pages) then
                candidate[#candidate + 1] = step
            else
                break
            end
        end
    end
    if self:ApplySize(candidate) then
        self:CommitSize(candidate)
        return true
    end
    return false
end

function UpgradeableContainer:Announce(event, data)
    data.inst = self.inst
    data.steps = self:GetSteps()
    self.inst:PushEvent(event, data)
    TheWorld:PushEvent(event, data)
end

function UpgradeableContainer:GetDebugString()
    return table.concat(self.steps, ",")
end

return UpgradeableContainer
