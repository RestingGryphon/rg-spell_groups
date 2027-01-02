local _, ns = ...

local pcall = pcall
local ipairs = ipairs
local type = type
local string_lower = string.lower

local CreateFrame = CreateFrame
local UIParent = UIParent
local InCombatLockdown = InCombatLockdown
local GetCVarBool = GetCVarBool
local C_Timer = C_Timer
local GameTooltip = GameTooltip

local Flyout = {}
ns.Flyout = Flyout

local groupFrames = {}

local function UseKeyDown()
    if GetCVarBool then
        local ok, v = pcall(GetCVarBool, "ActionButtonUseKeyDown")
        if ok and not ns.IsSecret(v) then
            return v and true or false
        end
    end
    return true
end

local function GetDirectionOffsets(dir, size, index)
    local step = size + 4
    if dir == "DOWN" then
        return 0, -(step * index)
    elseif dir == "LEFT" then
        return -(step * index), 0
    elseif dir == "RIGHT" then
        return step * index, 0
    end
    return 0, step * index -- UP
end

local function HideAllPopups(except)
    for i = 1, #groupFrames do
        local gf = groupFrames[i]
        if gf and gf ~= except and gf.popup and not (InCombatLockdown and InCombatLockdown()) then
            gf.popup:Hide()
        end
    end
end

function Flyout.RebuildAll()
    if InCombatLockdown and InCombatLockdown() then
        return
    end
    for i = 1, #groupFrames do
        if groupFrames[i] then
            groupFrames[i]:Hide()
        end
    end

    if not ns.db or not ns.db.enabled or not ns.charDB or not ns.charDB.groups then
        return
    end

    local size = ns.db.buttonSize or 36
    local clickType = UseKeyDown() and "LeftButtonDown" or "LeftButtonUp"

    for gi = 1, #ns.charDB.groups do
        local cfg = ns.charDB.groups[gi]
        local knownSpells = {}
        for si = 1, #(cfg.spells or {}) do
            local sp = cfg.spells[si]
            if ns.IsSpellKnownSafe(sp) then
                knownSpells[#knownSpells + 1] = sp
            end
        end

        if #knownSpells > 0 then
            local gf = groupFrames[gi]
            if not gf then
                gf = CreateFrame("Button", "RGSpellGroupBtn" .. gi, UIParent, "SecureHandlerClickTemplate")
                gf:SetClampedToScreen(true)
                gf:SetMovable(true)
                gf:EnableMouse(true)
                gf:RegisterForDrag("LeftButton")

                local bg = gf:CreateTexture(nil, "BACKGROUND")
                bg:SetAllPoints(gf)
                bg:SetColorTexture(0.05, 0.06, 0.08, 0.90)
                gf.bg = bg

                local icon = gf:CreateTexture(nil, "ARTWORK")
                icon:SetPoint("TOPLEFT", gf, "TOPLEFT", 2, -2)
                icon:SetPoint("BOTTOMRIGHT", gf, "BOTTOMRIGHT", -2, 2)
                icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                gf.icon = icon

                local border = gf:CreateTexture(nil, "OVERLAY")
                border:SetAllPoints(gf)
                border:SetTexture("Interface\\Buttons\\UI-Quickslot2")
                border:SetTexCoord(0.18, 0.82, 0.18, 0.82)
                gf.border = border

                local arrow = gf:CreateFontString(nil, "OVERLAY")
                arrow:SetFont("Fonts\\FRIZQT__.TTF", 10, "OUTLINE")
                arrow:SetPoint("TOPRIGHT", gf, "TOPRIGHT", -2, -1)
                arrow:SetTextColor(1, 0.85, 0.25, 1)
                arrow:SetText("+")
                gf.arrow = arrow

                local popup = CreateFrame("Frame", "RGSpellGroupPopup" .. gi, gf, "SecureHandlerBaseTemplate")
                popup:SetAllPoints(gf)
                popup:SetFrameLevel((gf:GetFrameLevel() or 1) + 10)
                popup:Hide()
                gf.popup = popup
                gf.children = {}
                gf:SetFrameRef("popup", popup)
                gf:SetAttribute("_onclick", [=[
                    local p = self:GetFrameRef("popup")
                    if p then
                        if p:IsShown() then
                            p:Hide()
                        else
                            p:Show()
                        end
                    end
                ]=])
                if RegisterAutoHide and AddToAutoHide then
                    pcall(RegisterAutoHide, popup, 0.4)
                    pcall(AddToAutoHide, popup, gf)
                end

                gf:SetScript("OnDragStart", function(self)
                    if ns.db and not ns.db.locked and not (InCombatLockdown and InCombatLockdown()) then
                        self:StartMoving()
                    end
                end)
                gf:SetScript("OnDragStop", function(self)
                    self:StopMovingOrSizing()
                    local cfg = self.groupCfg
                    if not cfg then return end
                    local cx, cy = self:GetCenter()
                    if cx and cy then
                        local snapBtn = ns.FindNearestActionBarSlot and ns.FindNearestActionBarSlot(cx, cy, 38) or nil
                        local sw = UIParent:GetWidth() or 1920
                        local sh = UIParent:GetHeight() or 1080
                        if snapBtn then
                            local bx, by = snapBtn:GetCenter()
                            if bx and by then cx, cy = bx, by end
                            cfg.anchorSlot = snapBtn.GetName and snapBtn:GetName() or nil
                        else
                            cfg.anchorSlot = nil
                        end
                        cfg.point = "CENTER"
                        cfg.relPoint = "CENTER"
                        cfg.x = cx - (sw * 0.5)
                        cfg.y = cy - (sh * 0.5)
                        cfg.dir = ns.PickCenterDirection and ns.PickCenterDirection(cx, cy) or cfg.dir or "UP"
                        Flyout.RebuildAll()
                    end
                end)
                -- Click expand/collapse is now handled by SecureHandlerClickTemplate _onclick (works in combat!).
                gf:SetScript("OnEnter", function(self)
                    if GameTooltip and self.groupCfg then
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:ClearLines()
                        GameTooltip:AddLine(self.groupCfg.name or "Spell Group", 0.72, 0.55, 1.0)
                        GameTooltip:AddLine("Click or hover to expand", 0.8, 0.8, 0.8)
                        if ns.db and not ns.db.locked then
                            GameTooltip:AddLine("Drag to move (/rsg lock to lock)", 0.6, 0.6, 0.6)
                        end
                        GameTooltip:Show()
                    end
                    if ns.db and ns.db.showOnHover and not (InCombatLockdown and InCombatLockdown()) then
                        HideAllPopups(self)
                        self.popup:Show()
                    end
                end)
                gf:SetScript("OnLeave", function(self)
                    if GameTooltip then GameTooltip:Hide() end
                    if C_Timer and C_Timer.After then
                        C_Timer.After(0.25, function()
                            if not self:IsMouseOver() and not self.popup:IsMouseOver() and not (InCombatLockdown and InCombatLockdown()) then
                                local overChild = false
                                for ci = 1, #self.children do
                                    if self.children[ci] and self.children[ci]:IsShown() and self.children[ci]:IsMouseOver() then
                                        overChild = true
                                        break
                                    end
                                end
                                if not overChild then
                                    self.popup:Hide()
                                end
                            end
                        end)
                    end
                end)

                groupFrames[gi] = gf
            end

            gf.groupCfg = cfg
            gf:SetSize(size, size)
            gf:ClearAllPoints()
            gf:SetPoint(cfg.point or "CENTER", UIParent, cfg.relPoint or "CENTER", cfg.x or 0, cfg.y or -180)
            gf.icon:SetTexture(ns.GetSpellTextureSafe(knownSpells[1]))
            gf:Show()

            -- Build secure child spell buttons
            for si = 1, #knownSpells do
                local sp = knownSpells[si]
                local cb = gf.children[si]
                if not cb then
                    cb = CreateFrame("Button", "RGSpellGroupBtn" .. gi .. "Sub" .. si, gf.popup, "SecureActionButtonTemplate")
                    if AddToAutoHide then pcall(AddToAutoHide, gf.popup, cb) end
                    if SecureHandlerWrapScript then
                        pcall(SecureHandlerWrapScript, cb, "OnClick", gf.popup, nil, [=[ owner:Hide() ]=])
                    end
                    cb:SetClampedToScreen(true)
                    local cbg = cb:CreateTexture(nil, "BACKGROUND")
                    cbg:SetAllPoints(cb)
                    cbg:SetColorTexture(0.05, 0.06, 0.08, 0.92)
                    local ci = cb:CreateTexture(nil, "ARTWORK")
                    ci:SetPoint("TOPLEFT", cb, "TOPLEFT", 2, -2)
                    ci:SetPoint("BOTTOMRIGHT", cb, "BOTTOMRIGHT", -2, 2)
                    ci:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                    cb.icon = ci
                    local ch = cb:CreateTexture(nil, "HIGHLIGHT")
                    ch:SetAllPoints(cb)
                    ch:SetColorTexture(1, 1, 1, 0.25)
                    cb:SetScript("OnEnter", function(self)
                        if GameTooltip and self.spellName then
                            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                            GameTooltip:ClearLines()
                            GameTooltip:AddLine(self.spellName, 1, 1, 1)
                            GameTooltip:Show()
                        end
                    end)
                    cb:SetScript("OnLeave", function(self)
                        if GameTooltip then GameTooltip:Hide() end
                        if C_Timer and C_Timer.After then
                            C_Timer.After(0.25, function()
                                if not gf:IsMouseOver() and not (InCombatLockdown and InCombatLockdown()) then
                                    local overAny = false
                                    for k = 1, #gf.children do
                                        if gf.children[k] and gf.children[k]:IsShown() and gf.children[k]:IsMouseOver() then
                                            overAny = true
                                            break
                                        end
                                    end
                                    if not overAny then
                                        gf.popup:Hide()
                                    end
                                end
                            end)
                        end
                    end)
                    cb:SetScript("PostClick", function(self)
                        if self.spellName then
                            gf.icon:SetTexture(ns.GetSpellTextureSafe(self.spellName))
                        end
                        if not (InCombatLockdown and InCombatLockdown()) then
                            gf.popup:Hide()
                        end
                    end)
                    gf.children[si] = cb
                end
                cb.spellName = sp
                cb:SetSize(size, size)
                cb:SetAttribute("type", "spell")
                cb:SetAttribute("spell", sp)
                cb:RegisterForClicks(clickType)
                cb.icon:SetTexture(ns.GetSpellTextureSafe(sp))
                local ox, oy = GetDirectionOffsets(cfg.dir or "UP", size, si)
                cb:ClearAllPoints()
                cb:SetPoint("CENTER", gf, "CENTER", ox, oy)
                cb:Show()
            end
            for si = #knownSpells + 1, #gf.children do
                gf.children[si]:Hide()
            end
        end
    end
end
