-- Gripbar's layout sliders inside the game's Edit Mode window of the gamepad
-- crossbar ("Gamepad Action Bar"), through LibEditMode (Libs/). The library
-- draws extra settings in a panel of its own under the game's dialog; like
-- Lucky's Actionbars we dock that panel's column inside the dialog. When
-- Lucky's Actionbars is loaded it docks the same shared panel, so we leave it.
--
-- The sliders group the full settings page's values: top paddles, bottom
-- paddles, the side (LT / RT) badges as a mirrored pair, the bottom (LT + RT)
-- badge. The full page (Settings.lua) keeps every value on its own.
local _, ns = ...

local L = ns.L

local ICON = "|TInterface\\AddOns\\Gripbar\\Media\\Icon.tga:16:16|t "
local DIALOG_GAP = 12

local function Apply()
    ns.ApplyAppearance()
    if ns.RefreshSettingsKeyRows then
        ns.RefreshSettingsKeyRows()
    end
end

local function Num(key, fallback)
    return tonumber(GripbarDB and GripbarDB[key]) or fallback
end

-- A slider on one saved value; scale turns it into whole percents.
local function ValueSlider(name, desc, key, minValue, maxValue, step, default, scale)
    scale = scale or 1
    return {
        kind = nil, -- set in Register (needs the library)
        name = name,
        desc = desc,
        default = default * scale,
        minValue = minValue * scale,
        maxValue = maxValue * scale,
        valueStep = step * scale,
        get = function()
            return math.floor(Num(key, default) * scale + 0.5)
        end,
        set = function(_, value)
            GripbarDB[key] = value / scale
            Apply()
        end,
    }
end

-- Every value the sliders write, with its default. The game's "Revert
-- changes" only covers its own settings; ours are saved at once, so Edit Mode
-- keeps a copy of them from when it opened.
local function LayoutDefaults()
    local layout = ns.LAYOUT
    return {
        hudScale = layout.DEFAULT_HUD_SCALE,
        inactiveOpacity = 1.0,
        spreadTopX = layout.SPREAD_TOP_X,
        spreadTopY = layout.SPREAD_TOP_Y,
        spreadBottomX = layout.SPREAD_BOTTOM_X,
        spreadBottomY = layout.SPREAD_BOTTOM_Y,
        badge_lt_x = 0, badge_lt_y = 0,
        badge_rt_x = 0, badge_rt_y = 0,
        badge_both_x = 0, badge_both_y = -22,
        petButtonsY = 0,
    }
end

local snapshot

local function TakeSnapshot()
    snapshot = {}
    for key, default in pairs(LayoutDefaults()) do
        snapshot[key] = Num(key, default)
    end
end

local function RedrawSliders()
    local lib = LibStub and LibStub("LibEditMode", true)
    local extension = lib and lib.internal and lib.internal.extension
    if extension and extension:IsShown() and extension.systemID then
        extension:Update(extension.systemID, extension.subSystemID)
    end
end

local function SetValues(values)
    for key, value in pairs(values) do
        GripbarDB[key] = value
    end
    Apply()
    RedrawSliders()
end

local function BuildSettings()
    local layout = ns.LAYOUT
    local max = layout.PADDLE_SPREAD_MAX
    local settings = {
        { divider = true, name = ICON .. "Gripbar" },
        ValueSlider(L("Size"), L("Size of every paddle slot, in percent of the native crossbar slots. Positions do not move."),
            "hudScale", 0.65, 1.50, 0.05, layout.DEFAULT_HUD_SCALE, 100),
        ValueSlider(L("Inactive opacity"), L("Opacity of the three unfocused paddle panels, in percent."),
            "inactiveOpacity", 0.10, 1.0, 0.05, 1.0, 100),
        ValueSlider(L("Top paddles spacing"), L("How far the top paddle slots (L4 / R4) sit left and right of their bar's centre."),
            "spreadTopX", 0, max, 1, layout.SPREAD_TOP_X),
        ValueSlider(L("Top paddles height"), L("How far above their bar's centre the top paddle slots sit."),
            "spreadTopY", 0, max, 1, layout.SPREAD_TOP_Y),
        ValueSlider(L("Bottom paddles spacing"), L("How far the bottom paddle slots (L5 / R5) sit left and right of their bar's centre."),
            "spreadBottomX", 0, max, 1, layout.SPREAD_BOTTOM_X),
        ValueSlider(L("Bottom paddles height"), L("How far below their bar's centre the bottom paddle slots sit."),
            "spreadBottomY", 0, max, 1, layout.SPREAD_BOTTOM_Y),
        {
            name = L("Side badges spacing"),
            desc = L("Moves the native LT and RT prompts under the side bars apart, or closer with a negative value (0 = where the game puts them)."),
            default = 0, minValue = -100, maxValue = 100, valueStep = 1,
            get = function()
                return math.floor((Num("badge_rt_x", 0) - Num("badge_lt_x", 0)) / 2 + 0.5)
            end,
            set = function(_, value)
                GripbarDB.badge_lt_x, GripbarDB.badge_rt_x = -value, value
                Apply()
            end,
        },
        {
            name = L("Side badges height"),
            desc = L("Raises the native LT and RT prompts under the side bars, or lowers them with a negative value (0 = where the game puts them)."),
            default = 0, minValue = -100, maxValue = 100, valueStep = 1,
            get = function()
                return Num("badge_rt_y", 0)
            end,
            set = function(_, value)
                GripbarDB.badge_lt_y, GripbarDB.badge_rt_y = value, value
                Apply()
            end,
        },
        ValueSlider(L("Bottom badge height"), L("Raises the native LT + RT prompt under the bottom bar, or lowers it with a negative value."),
            "badge_both_y", -100, 100, 1, -22),
        ValueSlider(L("Pet buttons height"), L("Raises the game's pet buttons (LB + LT, RB + RT) with their prompts, or lowers them with a negative value; the bottom bar stays. Not in the compact layout."),
            "petButtonsY", -150, 150, 1, 0),
    }
    return settings
end

-- Mirrors Lucky's Actionbars (EditModePanel.lua DockExtension): the library's
-- settings column goes between the dialog's own settings and its buttons.
local function DockExtension(extension)
    local dialog = EditModeSystemSettingsDialog
    local hasGameSettings = dialog.Settings:IsShown()
    local column, buttons = extension.Settings, extension.Buttons
    dialog.Buttons:ClearAllPoints()
    if extension:IsShown() then
        column:ClearAllPoints()
        if hasGameSettings then
            column:SetPoint("TOPLEFT", dialog.Settings, "BOTTOMLEFT", 0, -dialog.Settings.spacing)
        else
            column:SetPoint("TOP", dialog.Title, "BOTTOM", 0, -DIALOG_GAP)
        end
        local last = column
        if not buttons.ignoreInLayout then
            buttons:ClearAllPoints()
            buttons:SetPoint("TOPLEFT", column, "BOTTOMLEFT", 0, -column.spacing)
            last = buttons
        end
        column:Layout()
        buttons:Layout()
        dialog.Buttons:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -DIALOG_GAP)
    elseif hasGameSettings then
        dialog.Buttons:SetPoint("TOPLEFT", dialog.Settings, "BOTTOMLEFT", 0, -DIALOG_GAP)
    else
        dialog.Buttons:SetPoint("TOP", dialog.Title, "BOTTOM", 0, -DIALOG_GAP)
    end
    dialog:Layout()
end

local function DockIntoDialog(lib)
    local extension = lib.internal and lib.internal.extension
    if not extension or not extension.Settings or not extension.Buttons then
        ns.Log("[editmode] LibEditMode has no extension panel; settings stay in their own panel")
        return
    end
    extension.Border:Hide()
    extension.ignoreInLayout = true
    extension:EnableMouse(false)
    -- Its reset sets every addon's settings here to default, not only ours.
    extension.Settings.ResetButton:Hide()
    local dock = ns.Guard(function() DockExtension(extension) end)
    hooksecurefunc(extension, "Layout", dock)
    extension:HookScript("OnHide", dock)
    hooksecurefunc(EditModeSystemSettingsDialog, "UpdateSettings", function()
        if extension:IsShown() then dock() end
    end)
end

local registered = false
local function RegisterEditModeSettings()
    if registered then
        return
    end
    registered = true
    local lib = LibStub and LibStub("LibEditMode", true)
    local system = Enum and Enum.EditModeSystem and Enum.EditModeSystem.GamepadMainActionBar
    if not lib or not system or not EditModeSystemSettingsDialog then
        ns.Log("[editmode] Edit Mode or LibEditMode missing; no sliders in the crossbar's Edit Mode window")
        return
    end
    local settings = BuildSettings()
    for _, setting in ipairs(settings) do
        if setting.divider then
            setting.divider = nil
            setting.kind = lib.SettingType.Divider
        else
            setting.kind = lib.SettingType.Slider
        end
    end
    lib:AddSystemSettings(system, settings)
    lib:AddSystemSettingsButtons(system, {
        { text = L("Undo Gripbar changes"), click = function()
            if snapshot then SetValues(snapshot) end
        end },
        { text = L("Reset Gripbar layout"), click = function() SetValues(LayoutDefaults()) end },
        { text = L("All Gripbar settings"), click = function() ns.OpenSettings() end },
    })
    lib:RegisterCallback("enter", ns.Guard(TakeSnapshot))
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then
        TakeSnapshot()
    end
    local lucky = C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("Luckys_Actionbars")
    if not lucky then
        DockIntoDialog(lib)
    end
end

-- After PLAYER_LOGIN handlers (Lucky's Actionbars adds its sliders there), so
-- ours come below theirs.
local loader = CreateFrame("Frame")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function()
    C_Timer.After(0, ns.Guard(RegisterEditModeSettings))
end)
