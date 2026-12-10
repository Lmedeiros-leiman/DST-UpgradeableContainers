-- Client view of backpack pages. A backpack with p pages has n * p real slots;
-- its panel (or the integrated inventory bar) keeps n slot widgets and points
-- them at the slots of the page on view. Changing pages asks nothing of the server.
local ImageButton = require("widgets/imagebutton")
local ItemTile = require("widgets/itemtile")
local Text = require("widgets/text")
local Widget = require("widgets/widget")
local rules = require("upgradeablecontainers/rules")

local M = {}
M.strings = { PREV = "Previous page", NEXT = "Next page" }

-- Pages of a backpack entity (1 when not paged), and its definition.
function M.Pages(inst)
    local def = inst ~= nil and rules.DEFS[inst.prefab] or nil
    if def == nil or def.kind ~= "pack" or inst._uc_a == nil then
        return 1, def
    end
    return math.max(1, inst._uc_a:value()), def
end

local function Controls(parent, onstep)
    local root = parent:AddChild(Widget("upgradeablecontainers_pages"))
    root.prev = root:AddChild(ImageButton("images/ui.xml", "arrow2_left.tex"))
    root.prev:SetPosition(-55, 0)
    root.prev:SetHoverText(M.strings.PREV)
    root.prev:SetOnClick(function() onstep(-1) end)
    root.label = root:AddChild(Text(NUMBERFONT, 32, ""))
    root.next = root:AddChild(ImageButton("images/ui.xml", "arrow2_right.tex"))
    root.next:SetPosition(55, 0)
    root.next:SetHoverText(M.strings.NEXT)
    root.next:SetOnClick(function() onstep(1) end)
    function root:Set(page, pages)
        self.label:SetString(page .. "/" .. pages)
        if page > 1 then self.prev:Enable() else self.prev:Disable() end
        if page < pages then self.next:Enable() else self.next:Disable() end
    end
    return root
end

-- Backpack panel (ContainerWidget) -------------------------------------------------

local function SetPanelPage(w, page)
    local uc = w._uc
    page = rules.clamp_page(page, uc.pages)
    uc.container._uc_page = page
    local inv = {}
    for i, slot in ipairs(uc.slots) do
        local k = rules.page_slot(uc.n, page, i)
        slot.num = k
        inv[k] = slot
    end
    w.inv = inv
    w:Refresh()
    uc.ctl:Set(page, uc.pages)
end

local function AttachPanel(w, container)
    local pages, def = M.Pages(container)
    if pages <= 1 or w.inv[def.n] == nil then
        return
    end
    local slots = {}
    local top, left, right = -math.huge, math.huge, -math.huge
    for i = 1, def.n do
        slots[i] = w.inv[i]
        local p = slots[i]:GetPosition()
        top, left, right = math.max(top, p.y), math.min(left, p.x), math.max(right, p.x)
    end
    w._uc = { slots = slots, n = def.n, pages = pages, container = container }
    w._uc.ctl = Controls(w, function(step)
        if w._uc ~= nil then
            SetPanelPage(w, container._uc_page + step)
        end
    end)
    w._uc.ctl:SetPosition((left + right) / 2, top + 75)
    SetPanelPage(w, container._uc_page or 1)
end

function M.HookContainerWidget(w)
    local Open, Close = w.Open, w.Close
    function w:Open(container, doer)
        Open(self, container, doer)
        AttachPanel(self, container)
    end
    function w:Close()
        if self._uc ~= nil then
            self._uc.ctl:Kill()
            self._uc = nil
        end
        Close(self)
    end
end

-- Integrated backpack (inventory bar) ----------------------------------------------

-- backpackinv is keyed by container slot, like the panel's inv: BackpackGet and
-- BackpackLose look slot widgets up by the event's slot, so updates for other
-- pages find nothing. Every other use of backpackinv goes through pairs/next,
-- except RefreshIntegratedContainer, replaced below.
local function SetBarPage(bar, page)
    local uc = bar._uc
    page = rules.clamp_page(page, uc.pages)
    uc.inst._uc_page = page
    uc.page = page
    local inv = bar.backpackinv
    for k in pairs(inv) do
        inv[k] = nil
    end
    for i, slot in ipairs(uc.slots) do
        local k = rules.page_slot(uc.n, page, i)
        slot.num = k
        inv[k] = slot
    end
    bar:RefreshIntegratedContainer()
    uc.ctl:Set(page, uc.pages)
end

function M.HookInventoryBar(bar)
    local Rebuild = bar.Rebuild
    function bar:Rebuild(...)
        if self._uc ~= nil then
            self._uc.ctl:Kill()
            self._uc = nil
        end
        local inventory = self.owner.replica.inventory
        local overflow = inventory ~= nil and inventory:GetOverflowContainer() or nil
        local pages, def = M.Pages(overflow ~= nil and overflow.inst or nil)
        if pages <= 1 then
            return Rebuild(self, ...)
        end
        -- Build one page of slots: the bar asks the backpack how many it has.
        overflow.GetNumSlots = function() return def.n end
        local ok, err = pcall(Rebuild, self, ...)
        overflow.GetNumSlots = nil
        if not ok then
            error(err, 0)
        end
        if self.backpackinv[def.n] == nil or self.integrated_arrow == nil then
            return -- not the integrated layout
        end
        local slots = {}
        for i = 1, def.n do
            slots[i] = self.backpackinv[i]
        end
        local uc = { n = def.n, pages = pages, inst = overflow.inst, page = 1, slots = slots }
        self._uc = uc
        uc.ctl = Controls(self.bottomrow, function(step)
            if self._uc == uc then
                SetBarPage(self, uc.page + step)
            end
        end)
        local arrow = self.integrated_arrow:GetPosition()
        uc.ctl:SetPosition(arrow.x + 110, arrow.y)
        SetBarPage(self, overflow.inst._uc_page or 1)
    end

    local RefreshIntegratedContainer = bar.RefreshIntegratedContainer
    function bar:RefreshIntegratedContainer()
        if self._uc == nil then
            return RefreshIntegratedContainer(self)
        end
        local overflow = self.owner.replica.inventory:GetOverflowContainer()
        if overflow == nil then
            return
        end
        for _, v in ipairs(self._uc.slots) do
            local item = overflow:GetItemInSlot(v.num)
            if item == nil then
                if v.tile ~= nil then
                    v:SetTile(nil)
                end
            elseif v.tile == nil or v.tile.item ~= item then
                v:SetTile(ItemTile(item))
            else
                v.tile:Refresh()
            end
        end
    end

    -- Controller: pushing the cursor past either end of the backpack row turns
    -- the page. The cursor lands on the opposite end of the new page.
    local CursorNav = bar.CursorNav
    function bar:CursorNav(dir, ...)
        local uc = self._uc
        if uc ~= nil and self.open and self.current_list == self.backpackinv then
            for i, slot in ipairs(uc.slots) do
                if slot == self.active_slot then
                    local old = uc.page
                    local page = rules.page_turn(i, uc.n, dir.x, old, uc.pages)
                    if page ~= nil then
                        ThePlayer.components.playercontroller:CancelDeployPlacement() -- as vanilla CursorNav does
                        SetBarPage(self, page)
                        self:SelectSlot(uc.slots[page > old and 1 or uc.n])
                        return true
                    end
                    break
                end
            end
        end
        return CursorNav(self, dir, ...)
    end
end

return M
