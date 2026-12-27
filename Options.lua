local _, ns = ...

local pcall = pcall
local math_floor = math.floor
local string_format = string.format

local Settings = Settings
local MinimalSliderWithSteppersMixin = MinimalSliderWithSteppersMixin

local Options = {}
ns.Options = Options

local settingsCategory = nil

local function GetRGParentCategory()
    local parentName = "RG's Simple Suite"
    if _G.RGSimpleSuiteOptionsCategory then
        return _G.RGSimpleSuiteOptionsCategory
    end
    if Settings and Settings.GetCategory then
        local ok, existing = pcall(Settings.GetCategory, parentName)
        if ok and existing then
            _G.RGSimpleSuiteOptionsCategory = existing
            return existing
        end
    end
    if Settings and Settings.RegisterVerticalLayoutCategory and Settings.RegisterAddOnCategory then
        local ok, parent = pcall(Settings.RegisterVerticalLayoutCategory, parentName)
        if ok and parent then
            Settings.RegisterAddOnCategory(parent)
            _G.RGSimpleSuiteOptionsCategory = parent
            return parent
        end
    end
    return nil
end

local function AddCheckbox(cat, var, name, tip, def, getter, setter)
    if not Settings or not Settings.RegisterProxySetting then return end
    local fn = Settings.CreateCheckbox or Settings.CreateCheckBox
    if not fn then return end
    local s = Settings.RegisterProxySetting(cat, var, Settings.VarType.Boolean, name, def, getter, setter)
    if s then fn(cat, s, tip) end
end

local function AddSlider(cat, var, name, tip, def, mn, mx, step, fmt, getter, setter)
    if not Settings or not Settings.RegisterProxySetting or not Settings.CreateSlider or not Settings.CreateSliderOptions then return end
    local s = Settings.RegisterProxySetting(cat, var, Settings.VarType.Number, name, def, getter, setter)
    if s then
        local opts = Settings.CreateSliderOptions(mn, mx, step)
        if opts and opts.SetLabelFormatter and MinimalSliderWithSteppersMixin and MinimalSliderWithSteppersMixin.Label then
            opts:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, fmt)
        end
        Settings.CreateSlider(cat, s, opts, tip)
    end
end

function Options.Open()
    if settingsCategory and Settings and Settings.OpenToCategory and settingsCategory.GetID then
        pcall(Settings.OpenToCategory, settingsCategory:GetID())
    end
end

function Options.Init()
    if settingsCategory or not Settings or not Settings.RegisterVerticalLayoutCategory then return end
    local rgParent = GetRGParentCategory()
    local cat = (rgParent and Settings.RegisterVerticalLayoutSubcategory)
        and Settings.RegisterVerticalLayoutSubcategory(rgParent, "Simple Spell Groups")
        or Settings.RegisterVerticalLayoutCategory("RG's Simple Spell Groups")
    if not cat then return end
    settingsCategory = cat

    AddCheckbox(cat, "RSG_ENABLED", "Enable RG's Simple Spell Groups", "Show collapsible spell group flyout buttons.", ns.DEFAULTS.enabled,
        function() return ns.db.enabled end,
        function(v) ns.db.enabled = not not v; if ns.Flyout then ns.Flyout.RebuildAll() end end)

    AddCheckbox(cat, "RSG_LOCKED", "Lock Button Positions", "Prevent accidentally dragging group buttons.", ns.DEFAULTS.locked,
        function() return ns.db.locked end,
        function(v) ns.db.locked = not not v end)

    AddCheckbox(cat, "RSG_HOVER", "Expand on Hover", "Open the spell flyout when hovering the button (in addition to clicking).", ns.DEFAULTS.showOnHover,
        function() return ns.db.showOnHover end,
        function(v) ns.db.showOnHover = not not v end)

    AddSlider(cat, "RSG_SIZE", "Button Size", "Size of each group and spell button in pixels.", ns.DEFAULTS.buttonSize, 24, 52, 2,
        function(v) return string_format("%d px", math_floor((v or 36) + 0.5)) end,
        function() return ns.db.buttonSize end,
        function(v) ns.db.buttonSize = v; if ns.Flyout then ns.Flyout.RebuildAll() end end)

    if not rgParent then
        Settings.RegisterAddOnCategory(cat)
    end
end
