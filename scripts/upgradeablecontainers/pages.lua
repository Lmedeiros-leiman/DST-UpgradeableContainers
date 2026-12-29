-- Client view of backpack pages. A backpack with p pages has n * p real slots;
-- its panel (or the integrated inventory bar) keeps n slot widgets and points
-- them at the slots of the page on view. Changing pages asks nothing of the server.
local Image = require("widgets/image")
local ImageButton = require("widgets/imagebutton")
local ItemTile = require("widgets/itemtile")
local Text = require("widgets/text")
local Widget = require("widgets/widget")
local rules = require("upgradeablecontainers/rules")
local widgets = require("upgradeablecontainers/widgets")

local M = {}
M.strings = { PREV = "Previous page", NEXT = "Next page" }

-- Pages of a backpack entity (1 when not paged), and its definition, with
-- the server's slots per page when it sent them.
function M.Pages(inst)
    local def = inst ~= nil and widgets.pager_def(inst.prefab) or nil
    if def == nil or def.kind ~= "pack" or inst._uc_a == nil then
        return 1, def
    end
    local n = inst._uc_b:value()
    if n > 0 and n ~= def.n then
        local own = {}
        for k, v in pairs(def) do
            own[k] = v
        end
        own.n = n
        def = own
    end
    return math.max(1, inst._uc_a:value()), def
end

-- The game's own page arrow (the crafting menu's pinned pages), so that mods
-- which reskin the HUD reskin these too. It points right; turned for the rest.
local function Arrow(root, hover, onclick, scale)
    local arrow = root:AddChild(ImageButton("images/crafting_menu.xml", "page_arrow.tex", "page_arrow_hl.tex"))
    arrow:SetScale(scale)
    arrow:SetHoverText(hover)
    arrow:SetOnClick(onclick)
    return arrow
end

-- bar: the integrated bar's pager, one slot tall: "< 1/3 >". Otherwise the
-- panel's: up and down arrows the caller places above and below it.
-- The mouse wheel over the number or an arrow turns the page too.
local hovered -- the pager under the mouse

local function Controls(parent, onstep, bar)
    local root = parent:AddChild(Widget("upgradeablecontainers_pages"))
    -- What the mouse feels: the number alone is a thin target. Its caller places it.
    root.pad = root:AddChild(Image("images/ui.xml", "blank.tex"))
    root.pad:SetSize(bar and 150 or 90, bar and 60 or 80)
    local scale = bar and 0.75 or 0.9
    root.prev = Arrow(root, M.strings.PREV, function() onstep(-1) end, scale)
    root.label = root:AddChild(Text(NUMBERFONT, bar and 34 or 30, ""))
    root.next = Arrow(root, M.strings.NEXT, function() onstep(1) end, scale)
    if bar then
        root.prev:SetScale(-scale, scale)
        root.prev:SetPosition(-52, 0)
        root.next:SetPosition(52, 0)
    else
        root.prev:SetRotation(-90)
        root.next:SetRotation(90)
    end
    -- The controller's buttons, shown in place of the arrows (see Shoulders).
    root.prevkey = root:AddChild(Text(DEFAULTFONT, 30))
    root.nextkey = root:AddChild(Text(DEFAULTFONT, 30))
    root.prevkey:Hide()
    root.nextkey:Hide()
    function root:ShowButtons(prev, next)
        local on = prev ~= nil and next ~= nil
        for _, v in ipairs({ { self.prev, self.prevkey, prev }, { self.next, self.nextkey, next } }) do
            local arrow, key, name = unpack(v)
            if on then
                key:SetString(name)
                key:SetPosition(arrow:GetPosition())
                key:Show()
                arrow:Hide()
            else
                key:Hide()
                arrow:Show()
            end
        end
    end
    function root:OnGainFocus()
        hovered = self
    end
    local OnControl = root.OnControl
    function root:OnControl(control, down, ...)
        if OnControl(self, control, down, ...) then
            return true
        end
        local step = control == CONTROL_SCROLLBACK and -1 or control == CONTROL_SCROLLFWD and 1 or nil
        if step == nil or not down or TheInput:ControllerAttached() then
            return false
        end
        if self.page + step == rules.clamp_page(self.page + step, self.pages) then
            onstep(step)
            TheFrontEnd:GetSound():PlaySound("dontstarve/HUD/click_move")
        end
        return true
    end
    function root:Set(page, pages)
        self.page, self.pages = page, pages
        self.label:SetString(page .. "/" .. pages)
        if page > 1 then self.prev:Enable() else self.prev:Disable() end
        if page < pages then self.next:Enable() else self.next:Disable() end
        -- The arrows have no disabled texture: fade the one that leads nowhere.
        local prev, next = page > 1 and 1 or 0.45, page < pages and 1 or 0.45
        self.prev.image:SetTint(1, 1, 1, prev)
        self.next.image:SetTint(1, 1, 1, next)
        self.prevkey:SetColour(1, 1, 1, prev)
        self.nextkey:SetColour(1, 1, 1, next)
    end
    return root
end

-- The wheel also zooms the camera, straight from the player controller: hold the
-- zoom while the mouse is on a pager, as the game does over its crafting menu.
function M.HookPlayerController(self)
    local DoCameraControl = self.DoCameraControl
    function self:DoCameraControl(...)
        if hovered ~= nil and not (hovered.inst:IsValid() and hovered.focus) then
            hovered = nil
        end
        if hovered ~= nil and (self.zoomin_same_as_scrollup and TheInput:IsControlPressed(CONTROL_ZOOM_IN)
            or self.zoomout_same_as_scrolldown and TheInput:IsControlPressed(CONTROL_ZOOM_OUT)) then
            local last = self.lastzoomtime
            self.lastzoomtime = GetStaticTime() -- as if it had just zoomed
            DoCameraControl(self, ...)
            self.lastzoomtime = last
            return
        end
        return DoCameraControl(self, ...)
    end
end

-- Controller: with the inventory open the camera is locked, so the buttons that
-- rotate it (L1 and R1 unless remapped) are free to turn pages. Returns their
-- names, or nil when they can't: one is unbound, or doubles as the modifier
-- button of the player's control scheme, held to move the cursor.
local function Shoulders()
    if not TheInput:ControllerAttached() then
        return
    end
    local id = TheInput:GetControllerID()
    local prev = TheInput:GetLocalizedControl(id, CONTROL_ROTATE_LEFT)
    local next = TheInput:GetLocalizedControl(id, CONTROL_ROTATE_RIGHT)
    if prev == "" or next == "" then
        return
    end
    if TheInput:ResolveVirtualControls(CONTROL_CAM_AND_INV_MODIFIER) ~= nil then
        local modifier = TheInput:GetLocalizedControl(id, CONTROL_CAM_AND_INV_MODIFIER)
        if modifier == prev or modifier == next then
            return
        end
    end
    return prev, next
end

local function InventoryBar()
    local hud = ThePlayer ~= nil and ThePlayer.HUD or nil
    return hud ~= nil and hud.controls ~= nil and hud.controls.inv or nil
end

-- Slot looks: a faded "ghost" of the material the next upgrade needs in each
-- empty slot it needs (option "Show upgrade materials"), and a cold blue tint
-- on the Insulated Pack's page 1, the only page that keeps food cold.
-- A slot that needs more than one says so ("x2"), and counts them once one is in
-- ("1/2", as the crafting menu does) until it has enough.
-- slots: { [container slot] = slot widget }.
local GHOST_TINT = { 1, 1, 1, 0.4 }
local COLD_TINT = { 0.62, 0.82, 1, 1 }
local PLAIN_TINT = { 1, 1, 1, 1 }
local COUNT_COLOUR = { 1, 1, 1, 0.6 }
local SHORT_COLOUR = { 1, 155 / 255, 155 / 255, 1 }

-- quantity: what the tile is about to show, which previews may change.
local function ShowCount(slot, quantity)
    local need = slot._uc_need
    local item = slot.tile ~= nil and slot.tile.item or nil
    local have = 0
    if need ~= nil and item ~= nil then
        local stackable = item.replica.stackable
        have = item.prefab ~= need.prefab and need.count -- something else is there: nothing to count
            or quantity or stackable ~= nil and stackable:StackSize() or 1
    end
    if need == nil or have >= need.count then
        if slot._uc_count ~= nil then
            slot._uc_count:Kill()
            slot._uc_count = nil
        end
        return
    end
    if slot._uc_count == nil then
        slot._uc_count = slot:AddChild(Text(SMALLNUMBERFONT, 24))
        slot._uc_count:SetPosition(7, -24)
        slot._uc_count:SetClickable(false)
    end
    slot._uc_count:SetString(have == 0 and "x" .. need.count or have .. "/" .. need.count)
    slot._uc_count:SetColour(have == 0 and COUNT_COLOUR or SHORT_COLOUR)
    slot._uc_count:MoveToFront()
end

local function CountTile(slot, tile)
    if tile ~= nil then
        tile:SetOnQuantityChangedFn(function(_, quantity)
            if slot.tile == tile then
                ShowCount(slot, quantity)
            end
        end)
    end
    ShowCount(slot)
end

local function SetNeed(slot, prefab, count)
    if count > 1 then
        slot._uc_need = { prefab = prefab, count = count }
        slot:SetOnTileChangedFn(CountTile)
        CountTile(slot, slot.tile)
    elseif slot._uc_need ~= nil then
        slot._uc_need = nil
        slot:SetOnTileChangedFn(nil)
        ShowCount(slot)
    end
end

function M.Decorate(slots, inst)
    local cfg = TUNING.UPGRADEABLECONTAINERS
    local def = inst ~= nil and rules.DEFS[inst.prefab] or nil
    if def == nil or cfg == nil or inst._uc_a == nil then
        return
    end
    local need, cols, rows
    local enabled
    if cfg.enabled_for ~= nil then
        enabled = cfg.enabled_for(inst.prefab)
    else
        enabled = cfg.enabled[inst.prefab]
    end
    if cfg.hints and enabled then
        if def.kind == "pack" then
            -- The page size the server sent, when it differs from this side's.
            local pages, paged = M.Pages(inst)
            if paged ~= nil and paged.material ~= nil then
                def = paged
            end
            need = rules.hint(def, cfg.mode, pages, nil, cfg.max_extra, rules.max_pages(def, cfg.pack_cap))
        else
            local replica = inst.replica.container
            -- A kitted chest shows none, even when the Elastispacer rule is off.
            if not (replica ~= nil and replica:IsInfiniteStackSize()) then
                cols, rows = inst._uc_a:value(), inst._uc_b:value()
                cols, rows = cols > 0 and cols or def.cols, rows > 0 and rows or def.rows
                need = rules.hint(def, cfg.mode, cols, rows, cfg.max_extra)
            end
        end
    end
    local cold = inst.prefab == "icepack" and cfg.insulated_first_page
    for k, slot in pairs(slots) do
        local prefab = need ~= nil and need[k] or nil
        if prefab ~= nil then
            local image = prefab .. ".tex"
            slot:SetBGImage2(GetInventoryItemAtlas(image), image, GHOST_TINT)
            slot._uc_ghost = true
        elseif slot._uc_ghost then
            slot:SetBGImage2(nil)
            slot._uc_ghost = nil
        end
        SetNeed(slot, prefab, prefab ~= nil and rules.count(def, prefab, cols, rows) or 0)
        if cold and slot.bgimage ~= nil then
            slot.bgimage:SetTint(unpack(k <= def.n and COLD_TINT or PLAIN_TINT))
        end
    end
end

-- Backpack panel (ContainerWidget) -------------------------------------------------

local function SetPanelPage(w, page)
    local uc = w._uc
    page = rules.clamp_page(page, uc.pages)
    uc.container._uc_page = page
    uc.page = page
    local inv = {}
    for i, slot in ipairs(uc.slots) do
        local k = rules.page_slot(uc.n, page, i)
        slot.num = k
        inv[k] = slot
    end
    w.inv = inv
    w:Refresh()
    M.Decorate(inv, uc.container)
    uc.ctl:Set(page, uc.pages)
end

local function AttachPanel(w, container)
    local pages, def = M.Pages(container)
    if pages <= 1 or w.inv[def.n] == nil then
        return
    end
    local slots = {}
    local top, bottom, left, right = -math.huge, math.huge, math.huge, -math.huge
    for i = 1, def.n do
        slots[i] = w.inv[i]
        local p = slots[i]:GetPosition()
        top, bottom = math.max(top, p.y), math.min(bottom, p.y)
        left, right = math.min(left, p.x), math.max(right, p.x)
    end
    w._uc = { slots = slots, n = def.n, pages = pages, container = container }
    w._uc.ctl = Controls(w, function(step)
        if w._uc ~= nil then
            SetPanelPage(w, container._uc_page + step)
        end
    end)
    -- The page number and the up arrow above the frame, the down arrow below it.
    local ctl = w._uc.ctl
    ctl:SetPosition((left + right) / 2, 0)
    ctl.label:SetPosition(0, top + 72)
    ctl.pad:SetPosition(0, top + 90)
    ctl.prev:SetPosition(0, top + 108)
    ctl.next:SetPosition(0, bottom - 118)
    local bar = InventoryBar()
    if bar ~= nil and bar.open then
        ctl:ShowButtons(Shoulders())
    end
    SetPanelPage(w, container._uc_page or 1)
end

function M.HookContainerWidget(w)
    local Open, Close = w.Open, w.Close
    function w:Open(container, doer)
        Open(self, container, doer)
        AttachPanel(self, container)
        if self._uc == nil then
            M.Decorate(self.inv, container)
        end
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
    M.Decorate(inv, uc.inst)
    uc.ctl:Set(page, uc.pages)
end

local function Panels(bar)
    local controls = bar.owner.HUD ~= nil and bar.owner.HUD.controls or nil
    return controls ~= nil and controls.containers or {}
end

local function RefreshButtons(bar)
    local prev, next
    if bar.open then
        prev, next = Shoulders()
    end
    if bar._uc ~= nil then
        bar._uc.ctl:ShowButtons(prev, next)
    end
    for _, panel in pairs(Panels(bar)) do
        if panel._uc ~= nil then
            panel._uc.ctl:ShowButtons(prev, next)
        end
    end
end

-- Turns the paged panel the cursor is in; else the backpack row; else any
-- paged panel. The cursor stays on its slot widget. False with nothing paged.
local function StepPage(bar, step)
    local target
    for _, panel in pairs(Panels(bar)) do
        if panel._uc ~= nil then
            for _, slot in ipairs(panel._uc.slots) do
                if slot == bar.active_slot then
                    target = panel
                end
            end
            if target == nil and bar._uc == nil then
                target = panel
            end
        end
    end
    local uc = (target or bar)._uc
    if uc == nil then
        return false
    end
    local page = rules.clamp_page(uc.page + step, uc.pages)
    if page ~= uc.page then
        ThePlayer.components.playercontroller:CancelDeployPlacement() -- as vanilla CursorNav does
        if target ~= nil then
            local inside = bar.current_list == target.inv
            SetPanelPage(target, page)
            if inside then
                bar.current_list = target.inv
            end
        else
            SetBarPage(bar, page)
        end
        TheFrontEnd:GetSound():PlaySound("dontstarve/HUD/click_move")
    end
    return true
end

function M.HookInventoryBar(bar)
    local OnControl = bar.OnControl
    function bar:OnControl(control, down, ...)
        if OnControl(self, control, down, ...) then
            return true
        end
        return self.open and down and (control == CONTROL_ROTATE_LEFT or control == CONTROL_ROTATE_RIGHT)
            and Shoulders() ~= nil and StepPage(self, control == CONTROL_ROTATE_LEFT and -1 or 1) or nil
    end

    local OpenInv, CloseInv = bar.OpenControllerInventory, bar.CloseControllerInventory
    function bar:OpenControllerInventory(...)
        OpenInv(self, ...)
        RefreshButtons(self)
    end
    function bar:CloseControllerInventory(...)
        CloseInv(self, ...)
        RefreshButtons(self)
    end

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
            local result = Rebuild(self, ...)
            if def ~= nil and next(self.backpackinv) ~= nil then
                M.Decorate(self.backpackinv, overflow.inst)
            end
            return result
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
        end, true)
        -- Right of the bar's own arrow, centred on the slot row.
        uc.ctl:SetPosition(self.integrated_arrow:GetPosition().x + 150, 0)
        if self.open then
            uc.ctl:ShowButtons(Shoulders())
        end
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
        local controls = self.owner.HUD ~= nil and self.owner.HUD.controls or nil
        local panels = controls ~= nil and controls.containers or nil
        if panels ~= nil then
            for _, panel in pairs(panels) do
                local puc = panel._uc
                if puc ~= nil then
                    for i, slot in ipairs(puc.slots) do
                        if slot == self.active_slot then
                            local old = puc.page or 1
                            local page = rules.page_turn(i, puc.n, dir.x, old, puc.pages)
                            if page ~= nil then
                                ThePlayer.components.playercontroller:CancelDeployPlacement()
                                SetPanelPage(panel, page)
                                self.current_list = panel.inv
                                self:SelectSlot(puc.slots[page > old and 1 or puc.n])
                                return true
                            end
                            break
                        end
                    end
                end
            end
        end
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
