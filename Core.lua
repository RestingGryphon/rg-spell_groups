local ADDON_NAME, ns = ...

local pcall = pcall
local pairs = pairs
local ipairs = ipairs
local type = type
local tostring = tostring
local string_lower = string.lower
local string_match = string.match
local string_upper = string.upper
local string_gsub = string.gsub

local CreateFrame = CreateFrame
local UnitClass = UnitClass
local UnitName = UnitName
local GetRealmName = GetRealmName
local C_Spell = C_Spell
local C_SpellBook = C_SpellBook
local DEFAULT_CHAT_FRAME = DEFAULT_CHAT_FRAME
local issecretvalue = issecretvalue

ns.ADDON_NAME = ADDON_NAME
ns.VERSION = "0.2.2"
ns.PRINT_PREFIX = "|cffb589ff[RG's Simple Spell Groups]|r "

ns.DEFAULTS = {
    enabled = true,
    locked = false,
    buttonSize = 36,
    showOnHover = true,
}

function ns.IsSecret(value)
    return value ~= nil and issecretvalue and issecretvalue(value) or false
end

function ns.SafeString(v)
    if v == nil or ns.IsSecret(v) or type(v) ~= "string" then return nil end
    return v
end

function ns.SafeNumber(v)
    if v == nil or ns.IsSecret(v) or type(v) ~= "number" then return nil end
    return v
end

local ACTION_BAR_PREFIXES = {
    "ActionButton",
    "MultiBarBottomLeftButton",
    "MultiBarBottomRightButton",
    "MultiBarRightButton",
    "MultiBarLeftButton",
}

-- Picks the flyout direction that opens toward the center of the screen.
function ns.PickCenterDirection(screenX, screenY)
    local sw = UIParent and UIParent:GetWidth() or 1920
    local sh = UIParent and UIParent:GetHeight() or 1080
    local dx = (sw * 0.5) - screenX
    local dy = (sh * 0.5) - screenY
    if math.abs(dx) > math.abs(dy) * 1.15 then
        return (dx > 0) and "RIGHT" or "LEFT"
    end
    return (dy >= 0) and "UP" or "DOWN"
end

-- If dropped within snapDist px of a visible action bar slot, returns that slot frame.
function ns.FindNearestActionBarSlot(screenX, screenY, snapDist)
    snapDist = snapDist or 38
    local bestBtn, bestDistSq = nil, snapDist * snapDist
    for _, prefix in ipairs(ACTION_BAR_PREFIXES) do
        for i = 1, 12 do
            local btn = _G[prefix .. i]
            if btn and btn.IsShown and btn:IsShown() and btn.GetCenter then
                local ok, bx, by = pcall(btn.GetCenter, btn)
                if ok and type(bx) == "number" and type(by) == "number" then
                    local dx = bx - screenX
                    local dy = by - screenY
                    local dSq = dx * dx + dy * dy
                    if dSq <= bestDistSq then
                        bestDistSq = dSq
                        bestBtn = btn
                    end
                end
            end
        end
    end
    return bestBtn
end

function ns.Print(msg)
    if DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage then
        DEFAULT_CHAT_FRAME:AddMessage(ns.PRINT_PREFIX .. tostring(msg))
    end
end

function ns.GetCharKey()
    local name = ns.SafeString(UnitName and UnitName("player")) or "Unknown"
    local realm = ns.SafeString(GetRealmName and GetRealmName())
    if realm and realm ~= "" then
        return name .. "-" .. realm
    end
    return name
end

function ns.GetPlayerClass()
    if UnitClass then
        local ok, _, cf = pcall(UnitClass, "player")
        if ok then return ns.SafeString(cf) or "WARRIOR" end
    end
    return "WARRIOR"
end

function ns.GetSpellTextureSafe(spellName)
    if not spellName then return nil end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, tex = pcall(C_Spell.GetSpellTexture, spellName)
        if ok and tex and not ns.IsSecret(tex) then
            return tex
        end
    end
    if GetSpellTexture then
        local ok, tex = pcall(GetSpellTexture, spellName)
        if ok and tex and not ns.IsSecret(tex) then
            return tex
        end
    end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end

function ns.IsSpellKnownSafe(spellName)
    if not spellName or spellName == "" then return false end
    local spellID = nil
    if C_Spell and C_Spell.GetSpellIDForSpellIdentifier then
        local ok, id = pcall(C_Spell.GetSpellIDForSpellIdentifier, spellName)
        if ok then spellID = ns.SafeNumber(id) end
    end
    if spellID then
        local fn = (C_SpellBook and C_SpellBook.IsSpellKnown) or IsSpellKnown or IsPlayerSpell
        if fn then
            local okK, known = pcall(fn, spellID)
            if okK and not ns.IsSecret(known) and known == true then
                return true
            end
        end
    end
    -- Fallback: check texture/info exists in spellbook via C_SpellBook scan.
    if C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and C_SpellBook.GetSpellBookSkillLineInfo and C_SpellBook.GetSpellBookItemName then
        local target = string_lower(spellName)
        local bank = (Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player) or 0
        local okN, numLines = pcall(C_SpellBook.GetNumSpellBookSkillLines)
        if okN then
            numLines = ns.SafeNumber(numLines) or 0
            for i = 1, numLines do
                local okL, info = pcall(C_SpellBook.GetSpellBookSkillLineInfo, i)
                if okL and type(info) == "table" and not info.isGuild then
                    local offset = ns.SafeNumber(info.itemIndexOffset) or 0
                    local count = ns.SafeNumber(info.numSpellBookItems) or 0
                    for slot = offset + 1, offset + count do
                        local okS, nm = pcall(C_SpellBook.GetSpellBookItemName, slot, bank)
                        if okS then
                            nm = ns.SafeString(nm)
                            if nm and string_lower(nm) == target then
                                return true
                            end
                        end
                    end
                end
            end
        end
    end
    return false
end

function ns.InitDB()
    if type(RGSpellGroupsDB) ~= "table" then
        RGSpellGroupsDB = {}
    end
    for k, v in pairs(ns.DEFAULTS) do
        if RGSpellGroupsDB[k] == nil then
            RGSpellGroupsDB[k] = v
        end
    end
    if type(RGSpellGroupsDB.chars) ~= "table" then
        RGSpellGroupsDB.chars = {}
    end
    local key = ns.GetCharKey()
    if type(RGSpellGroupsDB.chars[key]) ~= "table" then
        local classFile = ns.GetPlayerClass()
        local presets = ns.CLASS_PRESETS and ns.CLASS_PRESETS[classFile] or {}
        local groups = {}
        for i = 1, #presets do
            local p = presets[i]
            local spCopy = {}
            for j = 1, #p.spells do spCopy[j] = p.spells[j] end
            groups[#groups + 1] = {
                id = p.id,
                name = p.name,
                dir = p.dir or "UP",
                x = p.x or (-60 + (i - 1) * 44),
                y = p.y or -180,
                point = "CENTER",
                relPoint = "CENTER",
                spells = spCopy,
            }
        end
        RGSpellGroupsDB.chars[key] = { groups = groups }
    end
    ns.db = RGSpellGroupsDB
    ns.charDB = RGSpellGroupsDB.chars[key]
end

local function Trim(s)
    return (string_gsub(string_gsub(s or "", "^%s+", ""), "%s+$", ""))
end

SLASH_RGSPELLGROUPS1 = "/rsg"
SLASH_RGSPELLGROUPS2 = "/spellgroups"
SlashCmdList["RGSPELLGROUPS"] = function(msg)
    if not ns.db then ns.InitDB() end
    local raw = Trim(msg or "")
    local cmd, rest = string_match(raw, "^(%S+)%s*(.*)$")
    cmd = cmd and string_lower(cmd) or ""

    if cmd == "" then
        if ns.Options and ns.Options.Open then
            ns.Options.Open()
        end
    elseif cmd == "lock" then
        ns.db.locked = true
        ns.Print("Buttons locked.")
    elseif cmd == "unlock" then
        ns.db.locked = false
        ns.Print("Buttons unlocked — drag any group button to move it.")
    elseif cmd == "new" then
        local gName, dir, spellCSV = string_match(rest or "", "^(%S+)%s+(%S+)%s+(.+)$")
        if not gName or not spellCSV then
            ns.Print("Usage: /rsg new <name> <UP|DOWN|LEFT|RIGHT> <Spell 1, Spell 2, ...>")
            return
        end
        dir = string_upper(dir)
        if dir ~= "UP" and dir ~= "DOWN" and dir ~= "LEFT" and dir ~= "RIGHT" then
            dir = "UP"
        end
        local spells = {}
        for part in spellCSV:gmatch("[^,]+") do
            local sp = Trim(part)
            if sp ~= "" then spells[#spells + 1] = sp end
        end
        if #spells == 0 then
            ns.Print("Provide at least one spell name.")
            return
        end
        ns.charDB.groups[#ns.charDB.groups + 1] = {
            id = string_lower(gName),
            name = gName,
            dir = dir,
            point = "CENTER",
            relPoint = "CENTER",
            x = 0,
            y = -140,
            spells = spells,
        }
        if ns.Flyout and ns.Flyout.RebuildAll then
            ns.Flyout.RebuildAll()
        end
        ns.Print("Created group '" .. gName .. "' with " .. #spells .. " spell(s).")
    elseif cmd == "del" or cmd == "remove" then
        local target = string_lower(Trim(rest or ""))
        if target == "" then
            ns.Print("Usage: /rsg del <groupName>")
            return
        end
        local list = ns.charDB.groups
        for i = #list, 1, -1 do
            if string_lower(list[i].name or "") == target or string_lower(list[i].id or "") == target then
                table.remove(list, i)
                if ns.Flyout and ns.Flyout.RebuildAll then
                    ns.Flyout.RebuildAll()
                end
                ns.Print("Removed group '" .. rest .. "'.")
                return
            end
        end
        ns.Print("Group not found: " .. rest)
    elseif cmd == "reset" then
        local key = ns.GetCharKey()
        RGSpellGroupsDB.chars[key] = nil
        ns.InitDB()
        if ns.Flyout and ns.Flyout.RebuildAll then
            ns.Flyout.RebuildAll()
        end
        ns.Print("Reset spell groups to class defaults.")
    else
        ns.Print("Commands: /rsg, /rsg lock, /rsg unlock, /rsg new <name> <UP|DOWN|LEFT|RIGHT> <s1, s2>, /rsg del <name>, /rsg reset")
    end
end

local evFrame = CreateFrame("Frame")
evFrame:RegisterEvent("ADDON_LOADED")
evFrame:RegisterEvent("PLAYER_LOGIN")
evFrame:RegisterEvent("SPELLS_CHANGED")
evFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
evFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" then
        if ns.SafeString(arg1) == ADDON_NAME then
            ns.InitDB()
        end
    elseif event == "PLAYER_LOGIN" then
        if not ns.db then ns.InitDB() end
        if ns.Flyout and ns.Flyout.RebuildAll then
            ns.Flyout.RebuildAll()
        end
        if ns.SpellbookTab and ns.SpellbookTab.Init then
            ns.SpellbookTab.Init()
        end
        if ns.Options and ns.Options.Init then
            ns.Options.Init()
        end
    elseif event == "SPELLS_CHANGED" or event == "PLAYER_REGEN_ENABLED" then
        if ns.Flyout and ns.Flyout.RebuildAll then
            ns.Flyout.RebuildAll()
        end
    end
end)
