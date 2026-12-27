local _, ns = ...

local pcall = pcall
local ipairs = ipairs
local type = type
local string_format = string.format

local CreateFrame = CreateFrame
local UIParent = UIParent
local GetCursorPosition = GetCursorPosition
local InCombatLockdown = InCombatLockdown
local GameTooltip = GameTooltip

local SpellbookTab = {}
ns.SpellbookTab = SpellbookTab

local tabBtn = nil
local panel = nil
local attachedTo = nil
local itemButtons = {}
local dragGhost = nil

local function ShowDragGhost(preset)
    if not dragGhost then
        dragGhost = CreateFrame("Frame", nil, UIParent)
        dragGhost:SetSize(36, 36)
        dragGhost:SetFrameStrata("TOOLTIP")
        local tex = dragGhost:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints(dragGhost)
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        dragGhost.tex = tex
    end
    dragGhost.tex:SetTexture(FindPresetIcon(preset))
    dragGhost:SetScript("OnUpdate", function(self)
        local cx, cy = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale() or 1
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", cx / scale, cy / scale)
    end)
    dragGhost:Show()
end

local function HideDragGhost()
    if dragGhost then
        dragGhost:SetScript("OnUpdate", nil)
        dragGhost:Hide()
    end
end

local function FindSpellbookFrame()
    return (_G.PlayerSpellsFrame and _G.PlayerSpellsFrame.SpellBookFrame) or _G.PlayerSpellsFrame or _G.SpellBookFrame
end

local function FindPresetIcon(preset)
    if not preset or not preset.spells then
        return "Interface\\Icons\\Spell_Nature_RavenForm"
    end
    for i = 1, #preset.spells do
        local sp = preset.spells[i]
        if ns.IsSpellKnownSafe(sp) then
            return ns.GetSpellTextureSafe(sp)
        end
    end
    return ns.GetSpellTextureSafe(preset.spells[1])
end

local function EnsureGroupAtCursor(preset)
    if InCombatLockdown and InCombatLockdown() then
        ns.Print("Cannot place spell groups during combat.")
        return
    end
    if not ns.charDB then return end
    local cx, cy = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale() or 1
    cx = cx / scale
    cy = cy / scale
    local sw = UIParent:GetWidth() or 1920
    local sh = UIParent:GetHeight() or 1080
    local snapBtn = ns.FindNearestActionBarSlot and ns.FindNearestActionBarSlot(cx, cy, 40) or nil
    local targetX, targetY = cx, cy
    local anchorName = nil
    if snapBtn then
        local bx, by = snapBtn:GetCenter()
        if bx and by then targetX, targetY = bx, by end
        anchorName = snapBtn.GetName and snapBtn:GetName() or nil
    end
    local offX = targetX - (sw * 0.5)
    local offY = targetY - (sh * 0.5)
    local autoDir = ns.PickCenterDirection and ns.PickCenterDirection(targetX, targetY) or (preset.dir or "UP")

    -- Update existing group with same id or create a new one.
    local found = nil
    for i = 1, #ns.charDB.groups do
        local g = ns.charDB.groups[i]
        if g.id == preset.id then
            found = g
            break
        end
    end
    if found then
        found.point = "CENTER"
        found.relPoint = "CENTER"
        found.x = offX
        found.y = offY
        found.dir = autoDir
        found.anchorSlot = anchorName
        found.enabled = true
    else
        local spCopy = {}
        for j = 1, #preset.spells do spCopy[j] = preset.spells[j] end
        ns.charDB.groups[#ns.charDB.groups + 1] = {
            id = preset.id,
            name = preset.name,
            dir = autoDir,
            point = "CENTER",
            relPoint = "CENTER",
            x = offX,
            y = offY,
            anchorSlot = anchorName,
            spells = spCopy,
        }
    end
    if ns.Flyout and ns.Flyout.RebuildAll then
        ns.Flyout.RebuildAll()
    end
    ns.Print(string_format("Placed '%s' group on screen. (/rsg lock to lock)", preset.name))
end

local function RefreshPanel()
    if not panel then return end
    local classFile = ns.GetPlayerClass()
    local presets = (ns.CLASS_PRESETS and ns.CLASS_PRESETS[classFile]) or {}

    for i = 1, #itemButtons do
        itemButtons[i]:Hide()
    end

    local y = -34
    for i = 1, #presets do
        local p = presets[i]
        local btn = itemButtons[i]
        if not btn then
            local tmpl = BackdropTemplateMixin and "BackdropTemplate" or nil
            btn = CreateFrame("Button", nil, panel, tmpl)
            btn:SetSize(180, 42)
            btn:EnableMouse(true)
            btn:RegisterForDrag("LeftButton")
            if btn.SetBackdrop then
                btn:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
                btn:SetBackdropColor(0.10, 0.12, 0.17, 0.95)
                btn:SetBackdropBorderColor(0.32, 0.36, 0.48, 0.9)
            end

            local icon = btn:CreateTexture(nil, "ARTWORK")
            icon:SetSize(30, 30)
            icon:SetPoint("LEFT", btn, "LEFT", 6, 0)
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            btn.icon = icon

            local title = btn:CreateFontString(nil, "OVERLAY")
            title:SetFont("Fonts\\FRIZQT__.TTF", 12, "OUTLINE")
            title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 8, -2)
            title:SetTextColor(1, 0.86, 0.25, 1)
            btn.title = title

            local sub = btn:CreateFontString(nil, "OVERLAY")
            sub:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
            sub:SetPoint("BOTTOMLEFT", icon, "BOTTOMRIGHT", 8, 2)
            sub:SetTextColor(0.75, 0.82, 0.90, 1)
            btn.sub = sub

            local hl = btn:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints(btn)
            hl:SetColorTexture(1, 1, 1, 0.08)

            btn:SetScript("OnDragStart", function(self)
                if self.preset then
                    ShowDragGhost(self.preset)
                end
            end)
            btn:SetScript("OnDragStop", function(self)
                HideDragGhost()
                if self.preset then
                    EnsureGroupAtCursor(self.preset)
                end
            end)
            btn:SetScript("OnClick", function(self)
                if self.preset then
                    EnsureGroupAtCursor(self.preset)
                end
            end)
            btn:SetScript("OnEnter", function(self)
                if not GameTooltip or not self.preset then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:ClearLines()
                GameTooltip:AddLine(self.preset.name, 0.72, 0.55, 1.0)
                for j = 1, #(self.preset.spells or {}) do
                    local sp = self.preset.spells[j]
                    local known = ns.IsSpellKnownSafe(sp)
                    GameTooltip:AddLine("  " .. sp, known and 0.45 or 0.5, known and 0.95 or 0.5, known and 0.55 or 0.5)
                end
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine("Drag onto screen to place!", 1, 0.86, 0.25)
                GameTooltip:Show()
            end)
            btn:SetScript("OnLeave", function()
                if GameTooltip then GameTooltip:Hide() end
            end)
            itemButtons[i] = btn
        end

        local knownCount = 0
        for j = 1, #(p.spells or {}) do
            if ns.IsSpellKnownSafe(p.spells[j]) then
                knownCount = knownCount + 1
            end
        end

        btn.preset = p
        btn.icon:SetTexture(FindPresetIcon(p))
        btn.title:SetText(p.name)
        btn.sub:SetText(string_format("%d/%d known  —  drag out", knownCount, #(p.spells or {})))
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, y)
        btn:Show()
        y = y - 48
    end

    local totalH = (#presets * 48) + 52
    if totalH < 120 then totalH = 120 end
    panel:SetHeight(totalH)
end

local function AttachToSpellbook()
    local sb = FindSpellbookFrame()
    if not sb or attachedTo == sb then return end
    attachedTo = sb

    local tmpl = BackdropTemplateMixin and "BackdropTemplate" or nil
    tabBtn = CreateFrame("Button", "RGSpellGroupsSpellbookTab", sb, tmpl)
    tabBtn:SetSize(74, 24)
    tabBtn:SetPoint("TOPLEFT", sb, "TOPRIGHT", 2, -62)
    tabBtn:SetFrameStrata("HIGH")
    if tabBtn.SetBackdrop then
        tabBtn:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        tabBtn:SetBackdropColor(0.10, 0.08, 0.16, 0.95)
        tabBtn:SetBackdropBorderColor(0.65, 0.45, 0.95, 0.95)
    end
    local lbl = tabBtn:CreateFontString(nil, "OVERLAY")
    lbl:SetFont("Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
    lbl:SetPoint("CENTER")
    lbl:SetTextColor(0.86, 0.72, 1.0, 1)
    lbl:SetText("Groups")

    panel = CreateFrame("Frame", "RGSpellGroupsSpellbookPanel", sb, tmpl)
    panel:SetSize(200, 180)
    panel:SetPoint("TOPLEFT", tabBtn, "BOTTOMLEFT", 0, -4)
    panel:SetFrameStrata("HIGH")
    if panel.SetBackdrop then
        panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        panel:SetBackdropColor(0.05, 0.06, 0.09, 0.95)
        panel:SetBackdropBorderColor(0.45, 0.36, 0.65, 0.95)
    end
    panel:Hide()

    local header = panel:CreateFontString(nil, "OVERLAY")
    header:SetFont("Fonts\\FRIZQT__.TTF", 11, "OUTLINE")
    header:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -10)
    header:SetTextColor(0.82, 0.68, 1.0, 1)
    header:SetText("RG's Simple Spell Groups")

    tabBtn:SetScript("OnClick", function()
        if panel:IsShown() then
            panel:Hide()
        else
            RefreshPanel()
            panel:Show()
        end
    end)

    sb:HookScript("OnHide", function()
        if panel then panel:Hide() end
    end)
end

function SpellbookTab.Init()
    AttachToSpellbook()
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("ADDON_LOADED")
    ev:SetScript("OnEvent", function(_, _, addonName)
        if addonName == "Blizzard_PlayerSpells" then
            AttachToSpellbook()
        end
    end)
end
