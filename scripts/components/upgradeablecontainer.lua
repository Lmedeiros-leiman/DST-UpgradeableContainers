-- Server side of an upgradeable container: its upgrade steps, its size, and what
-- comes back when it loses them. Options live in TUNING.UPGRADEABLECONTAINERS.
local rules = require("upgradeablecontainers/rules")
local widgets = require("upgradeablecontainers/widgets")

local HAMMER_USES = 5

local function Cfg()
    return TUNING.UPGRADEABLECONTAINERS
end

local function IsHammer(item)
    return item.components.tool ~= nil
        and item.components.tool:CanDoAction(ACTIONS.HAMMER)
        and item.components.finiteuses ~= nil
end

local UpgradeableContainer = Class(function(self, inst)
    self.inst = inst
    self.def = rules.DEFS[inst.prefab]
    self.steps = {}
    -- Vanilla walk speed of a backpack (piggyback 0.9), before pages slow it.
    local equippable = inst.components.equippable
    self.basespeed = equippable ~= nil and equippable.walkspeedmult or nil
end)

-- Size ---------------------------------------------------------------------------

function UpgradeableContainer:Size()
    return rules.size(self.def, self.steps)
end

-- Net values the clients build the same widget params from.
function UpgradeableContainer:NetValues()
    if self.def.kind == "pack" then
        return #self.steps > 0 and self:Size() or 0, 0
    end
    local cols, rows = self:Size()
    return cols - self.def.cols, rows - self.def.rows
end

local function SetNet(inst, a, b)
    if inst._uc_a ~= nil and inst:IsValid() then
        inst._uc_a:set(a)
        inst._uc_b:set(b)
    end
end

-- Drops an item next to inst; an overstack (from an infinite-stack chest)
-- splits into normal stacks first.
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

-- Resize the container to the current steps. remap(slot) moves items (chest
-- growth); without it, items keep their slot when it still exists.
function UpgradeableContainer:ApplySize(remap)
    local container = self.inst.components.container
    local a, b = self:NetValues()
    SetNet(self.inst, a, b)
    if self.def.kind == "pack" then
        self.inst:AddOrRemoveTag("uc_paged", #self.steps > 0)
        self:ApplySpeed()
    else
        self:SyncKitRule()
    end
    if container == nil then
        return
    end

    local data = widgets.params(self.inst.prefab, a, b)
    local newslots = data ~= nil and (data.widget.numslots or #data.widget.slotpos) or nil
    if newslots == nil then
        local base = require("containers").params[self.inst.prefab].widget
        newslots = base.numslots or #base.slotpos
    end

    -- Take out what has to move, so overstacked stacks stay whole.
    local moving = {}
    local ignore = container.ignoreoverstacked
    container.ignoreoverstacked = true
    for slot = 1, container.numslots do
        local item = container.slots[slot]
        if item ~= nil and (remap ~= nil or slot > newslots) then
            moving[#moving + 1] = { item = container:RemoveItemBySlot(slot), slot = remap ~= nil and remap(slot) or nil }
        end
    end

    -- Container:WidgetSetup only grows numslots; reset it first so it can shrink.
    removesetter(container, "numslots")
    container.numslots = 0
    container:WidgetSetup(self.inst.prefab, data)

    for _, m in ipairs(moving) do
        if not container:GiveItem(m.item, m.slot, nil, false) then
            DropInStacks(m.item, self.inst)
        end
    end
    container.ignoreoverstacked = ignore
end

-- Each page slows the wearer (option "Backpack slowdown").
function UpgradeableContainer:ApplySpeed()
    local equippable = self.inst.components.equippable
    if equippable == nil then
        return
    end
    local base = self.basespeed or 1
    local speed = rules.pack_speed(self.def, base, #self.steps, Cfg().slow_scale)
    equippable.walkspeedmult = speed ~= 1 and speed or self.basespeed
    self.inst:PushEvent("upgradeablecontainer_weightchanged")
end

-- The chest upgrade kit (Elastispacer) and rings exclude each other (option):
-- an upgraded chest can't take the kit (its upgrade tag goes away), a kitted
-- chest takes no rings. upgradetype itself must stay: vanilla's upgradeable
-- builds the tag name from it when it loads.
local function KitAllowed(inst)
    local uc = inst.components.upgradeablecontainer
    return uc == nil or #uc.steps == 0
end

function UpgradeableContainer:SyncKitRule()
    local upgradeable = self.inst.components.upgradeable
    if upgradeable == nil or not Cfg().kit_exclusive then
        return
    end
    if upgradeable.canupgradefn == nil then
        upgradeable:SetCanUpgradeFn(KitAllowed)
    end
    if upgradeable.upgradetype ~= nil then
        self.inst:AddOrRemoveTag(upgradeable.upgradetype .. "_upgradeable", upgradeable:CanUpgrade())
    end
end

function UpgradeableContainer:MaxPages()
    return rules.max_pages(self.def, Cfg().pack_cap)
end

-- Upgrade and downgrade ---------------------------------------------------------

local function EnabledFor(prefab)
    return Cfg().enabled[prefab] == true
end

function UpgradeableContainer:TryUpgrade()
    local container = self.inst.components.container
    if container == nil or self.inst:HasTag("burnt") or container:IsOpen() then
        return
    end
    if Cfg().hammer_downgrade and #self.steps > 0 and self:TryDowngrade() then
        return
    end
    if not EnabledFor(self.inst.prefab) then
        return
    end

    if self.def.kind == "chest" and Cfg().kit_exclusive and container.infinitestacksize then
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

    for slot, prefab in pairs(rules.required(self.def, kind, a, b)) do
        for _ = 1, rules.count(self.def, prefab) do
            local one = container.slots[slot] ~= nil and container:RemoveItem(container.slots[slot], false) or nil
            if one ~= nil then
                one:Remove()
            end
        end
    end
    table.insert(self.steps, kind)
    self:ApplySize(self.def.kind == "chest" and function(slot) return rules.remap(kind, a, slot) end or nil)
    self:Announce("upgradeablecontainer_upgraded", { step = kind })
end

-- The only item is a hammer: undo the last step.
function UpgradeableContainer:TryDowngrade()
    local container = self.inst.components.container
    local only
    for _, item in pairs(container.slots) do
        if only ~= nil then
            return false
        end
        only = item
    end
    if only == nil or not IsHammer(only) then
        return false
    end

    local refund = rules.refund(self.def, self.steps, #self.steps, Cfg().refund.hammer, Cfg().raw.hammer, math.random)
    local undone = table.remove(self.steps)
    self:ApplySize()
    only.components.finiteuses:Use(HAMMER_USES)
    self:Spawn(refund, { into = container })
    self:Announce("upgradeablecontainer_downgraded", { step = undone, refund = refund })
    return true
end

-- Refunds -------------------------------------------------------------------------

-- Spawns { [prefab] = count } as full stacks, into a container or dropped at pos.
-- smolder: chance each dropped stack that can burn starts smoldering.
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
            if opts.into ~= nil then
                opts.into:GiveItem(item) -- drops next to the container if full
            else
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
end

local function ShrinkIfKept(inst)
    local uc = inst.components.upgradeablecontainer
    if inst.components.container ~= nil and #uc.steps == 0 then
        uc:ApplySize()
    end
end

-- way: "staff", "hammer" or "fire". Clears the steps. A container that
-- survives (a chest collapsed into a pile, a Krampus Sack) goes back to its
-- base size once the vanilla code that called us is done with it.
function UpgradeableContainer:RefundAll(way, pos)
    if #self.steps == 0 then
        return
    end
    local base = Cfg().refund[way]
    if way == "staff" and self.inst.prefab == "krampus_sack" then
        base = base * Cfg().krampus_factor
    end
    local refund = rules.refund(self.def, self.steps, 1, base, Cfg().raw[way], math.random)
    local lost = self.steps
    self.steps = {}
    SetNet(self.inst, 0, 0)
    self:Spawn(refund, { pos = pos, smolder = way == "fire" and Cfg().smolder or nil })
    self:Announce("upgradeablecontainer_refunded", { way = way, lost = lost, refund = refund })
    if self.inst:IsValid() then
        self.inst:DoTaskInTime(0, ShrinkIfKept)
    end
end

-- Save and load ---------------------------------------------------------------------

function UpgradeableContainer:OnSave()
    if #self.steps > 0 then
        return { steps = self:GetSteps() }
    end
end

-- Called from the entity's OnPreLoad, before the container loads its items.
function UpgradeableContainer:PreLoad(data)
    if data ~= nil and type(data.steps) == "table" then
        self:SetSteps(data.steps)
    end
end

-- Public API --------------------------------------------------------------------------

-- A copy of the steps, oldest first: "ring", "col", "row" (chests) or "page" (backpacks).
function UpgradeableContainer:GetSteps()
    local steps = {}
    for i, s in ipairs(self.steps) do
        steps[i] = s
    end
    return steps
end

-- Sets the steps and resizes, with no cost and no refund. Unknown steps are
-- skipped. Call it while the container is closed; items that no longer fit drop.
function UpgradeableContainer:SetSteps(steps)
    local valid = self.def.kind == "pack" and { page = true } or { ring = true, col = true, row = true }
    self.steps = {}
    for _, s in ipairs(steps) do
        if valid[s] then
            table.insert(self.steps, s)
            -- Never past the slot count every client's containers can hold.
            local a, b = self:Size()
            if (self.def.kind == "pack" and a * self.def.n or a * b) > rules.MAX_SLOTS then
                table.remove(self.steps)
                break
            end
        end
    end
    self:ApplySize()
end

-- Events for other mods: pushed on the container and on TheWorld, with
-- data.inst set to the container. Nothing here knows who listens.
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
