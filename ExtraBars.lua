-- Grip bars (internally "extra bars"): action bars of our own for the gamepad UI, where the
-- game shows none of its bars 2-8 (MultiActionBar_Update needs its keyboard
-- main bar, and its gamepad Edit Mode layout has no place for them; showing
-- its frames anyway would run its bar code under our name).
--
-- Buttons come from LibActionButton-1.0 (Libs/): secure action buttons with the
-- game's ActionButtonTemplate look and all of an action button's behaviour
-- (cooldowns, range, usable, counts, proc glow, drag, hotkey text, its own
-- spell flyout). Not the game's ActionBarButtonTemplate, whose OnLoad joins the
-- game's shared button lists (taint, see KNOWLEDGE.md).
--
-- Slots, all kept by the server per character:
--   Grip Bar 2-8 (internal 1-7): the game's bars 2-8 (pages 6, 5, 3, 4, 13, 14, 15), so the
--     keyboard UI's bars show the same actions;
--   Grip Bar 9-12 (internal 8-11): pages 7-10, which no bar of the game shows. Some classes'
--     forms put Action Bar 1 on these pages: such a page is not offered.
--
-- Placed and set up in the game's Edit Mode (LibEditMode), bound in Key
-- Bindings, category Gripbar (Bindings.xml: CLICK GripbarExtraBar<n>Button<i>).
-- Shown as "Grip Bar N" so they read as Gripbar's, not the game's.
local _, ns = ...

local L = ns.L

local LAB = LibStub("LibActionButton-1.0")
local LibEditMode = LibStub("LibEditMode")

local BAR_COUNT = 11
local BUTTON_COUNT = 12 -- one action page
local MAX_BUTTONS = 16 -- bars 9-11 may run on into the next bar's page (4 x 4)
local BUTTON_SIZE = 45 -- ActionButtonTemplate

local BARS = {
    { page = 6, gameBar = 2 },
    { page = 5, gameBar = 3 },
    { page = 3, gameBar = 4 },
    { page = 4, gameBar = 5 },
    { page = 13, gameBar = 6 },
    { page = 14, gameBar = 7 },
    { page = 15, gameBar = 8 },
    { page = 7, extendsTo = 9 },
    { page = 8, extendsTo = 10 },
    { page = 9, extendsTo = 11 },
    { page = 10 },
}

-- Pages a class's forms or stances may swap Action Bar 1 to (bonus bars).
-- Kept wide on purpose: a page left out here would mix form actions in.
local FORM_PAGES = {
    DRUID = { [7] = true, [8] = true, [9] = true, [10] = true },
    ROGUE = { [7] = true, [8] = true },
    WARRIOR = { [7] = true, [8] = true, [9] = true },
    PRIEST = { [7] = true },
}

local LAYOUT_DEFAULTS = {
    buttons = 12,
    rows = 1,
    size = 100,
    padding = 2,
    visibility = "always",
    showEmpty = true,
    showHotkeys = true,
    showMacroNames = true,
    border = "none",
    borderPadding = 4,
    borderBackground = 50,
}

-- Frames around a bar: the game's own nine-slice art (NineSliceLayouts of
-- SharedXML, the same pieces its windows, dialogs and tooltips use; Forever
-- ships Camelot art for them). Each layout's own Center is left out: the
-- background is one dark texture of ours, its opacity a setting.
local BORDERS = {
    { key = "tooltip", layout = "TooltipDefaultLayout", name = "Tooltip" },
    { key = "dialog", layout = "Dialog", name = "Dialog" },
    { key = "metal", layout = "GenericMetal", name = "Metal" },
    { key = "panel", layout = "SimplePanelTemplate", name = "Simple panel" },
    { key = "inset", layout = "InsetFrameTemplate", name = "Inset" },
}

local VISIBILITY = {
    always = "[petbattle][vehicleui][overridebar] hide; show",
    combat = "[petbattle][vehicleui][overridebar] hide; [combat] show; hide",
    nocombat = "[petbattle][vehicleui][overridebar] hide; [combat] hide; show",
}

local bars = {}
local editing = false
local pending = false

local function IsPageFree(page)
    local _, class = UnitClass("player")
    local taken = FORM_PAGES[class]
    return not (taken and taken[page])
end

-- Numbered like the game's bars: the bar on the game's bar 8 slots is Extra
-- Bar 8, the four of our own follow as 9-12. Frame names (and so key
-- bindings) keep the internal index 1-11.
local function DisplayNumber(index)
    return index + 1
end

local function BarName(index)
    return string.format(L("Grip Bar %d"), DisplayNumber(index))
end

local function EnabledKey(index)
    return "extraBar" .. index
end

local function Layout(index)
    GripbarDB.extraBarLayouts = type(GripbarDB.extraBarLayouts) == "table" and GripbarDB.extraBarLayouts or {}
    local layout = GripbarDB.extraBarLayouts[index]
    if type(layout) ~= "table" then
        layout = {}
        GripbarDB.extraBarLayouts[index] = layout
    end
    for key, value in pairs(LAYOUT_DEFAULTS) do
        if layout[key] == nil then
            layout[key] = value
        end
    end
    layout.positions = type(layout.positions) == "table" and layout.positions or {}
    return layout
end

local function DefaultPosition(index)
    -- In the middle of the screen, each bar a little lower than the last.
    return { point = "CENTER", x = 0, y = 120 - (index - 1) * 50 }
end

local function IsWanted(index)
    return GripbarDB[EnabledKey(index)] == true and IsPageFree(BARS[index].page)
end

-- Bars 9-11 (internal 8-10) may hold up to 16 buttons: 13-16 take the next
-- bar's first slots, and that bar keeps the rest of its page (and cannot run
-- on itself). Bar 12 has no next bar.
local Count

local function Borrowed(index)
    local prev = BARS[index - 1]
    if not (prev and prev.extendsTo == index and IsWanted(index - 1)) then
        return 0
    end
    return math.max(0, Count(index - 1) - BUTTON_COUNT)
end

local function MaxButtons(index)
    local borrowed = Borrowed(index)
    if borrowed > 0 then
        return BUTTON_COUNT - borrowed
    end
    local next = BARS[index].extendsTo
    if next and IsPageFree(BARS[next].page) then
        return MAX_BUTTONS
    end
    return BUTTON_COUNT
end

function Count(index)
    return math.max(0, math.min(MaxButtons(index), tonumber(Layout(index).buttons) or BUTTON_COUNT))
end

local function Slot(index, i)
    local borrowed = Borrowed(index)
    if i <= BUTTON_COUNT - borrowed then
        return (BARS[index].page - 1) * BUTTON_COUNT + borrowed + i
    end
    return (BARS[BARS[index].extendsTo].page - 1) * BUTTON_COUNT + (i - BUTTON_COUNT)
end

-- The position saved for the active Edit Mode layout; for a layout with none yet
-- (a new one, or one another device made active) the last position the bar was
-- placed at in any layout, and only then the default in the middle.
local function SavedPosition(index)
    local layout = Layout(index)
    local name = LibEditMode:GetActiveLayoutName()
    local position = name and layout.positions[name]
    if type(position) ~= "table" then
        position = layout.lastPosition
    end
    if type(position) ~= "table" or not position.point then
        position = DefaultPosition(index)
    end
    return position
end

local function ApplyPosition(bar)
    local position = SavedPosition(bar.index)
    bar:ClearAllPoints()
    bar:SetPoint(position.point, UIParent, position.point, position.x, position.y)
end

-- Buttons fill rows left to right, top to bottom; one row is a strip, as many
-- rows as buttons a column.
local function ApplyLayout(bar)
    local layout = Layout(bar.index)
    local count = Count(bar.index)
    local rows = math.max(1, math.min(math.max(count, 1), layout.rows))
    local columns = math.max(1, math.ceil(count / rows))
    local scale = layout.size / 100
    local step = BUTTON_SIZE * scale + layout.padding
    for i, button in ipairs(bar.buttons) do
        if i <= count then
            button:SetState(0, "action", Slot(bar.index, i))
            local row, column = math.floor((i - 1) / columns), (i - 1) % columns
            button:SetScale(scale)
            button:ClearAllPoints()
            -- Offsets are in the button's own (scaled) units.
            button:SetPoint("TOPLEFT", bar, "TOPLEFT", column * step / scale, -row * step / scale)
            button:Show()
        else
            -- Empty, so its key binding cannot fire a slot another bar shows now.
            button:SetState(0, "empty")
            button:Hide()
        end
    end
    bar:SetSize(math.max(1, columns * step - layout.padding), math.max(1, math.ceil(math.max(count, 1) / columns) * step - layout.padding))
end

local function BorderInfo(key)
    for _, info in ipairs(BORDERS) do
        if info.key == key then
            return info
        end
    end
end

local function BorderLayout(info)
    local layout = info and type(NineSliceLayouts) == "table" and NineSliceLayouts[info.layout]
    if type(layout) ~= "table" then
        return nil
    end
    local copy = {}
    for key, value in pairs(layout) do
        if key ~= "Center" then
            copy[key] = value
        end
    end
    return copy
end

-- Only the borders whose art this client has (the corner atlas is there).
local function AvailableBorders()
    local list = {}
    for _, info in ipairs(BORDERS) do
        local layout = BorderLayout(info)
        local corner = layout and layout.TopLeftCorner and layout.TopLeftCorner.atlas
        if corner and C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(corner) then
            list[#list + 1] = info
        end
    end
    return list
end

-- One plain frame per border style, under the buttons and not taking the
-- mouse; only the chosen one shows. Not secure, so fine to change any time.
local function BorderFrame(bar, info)
    bar.borders = bar.borders or {}
    local frame = bar.borders[info.key]
    if frame == nil then
        frame = false
        local layout = BorderLayout(info)
        if layout and NineSliceUtil and NineSliceUtil.ApplyLayout then
            frame = CreateFrame("Frame", nil, bar)
            frame:EnableMouse(false)
            local ok = pcall(NineSliceUtil.ApplyLayout, frame, layout)
            if not ok then
                frame:Hide()
                frame = false
            end
        end
        bar.borders[info.key] = frame
    end
    return frame or nil
end

local function ApplyBorder(bar)
    local layout = Layout(bar.index)
    local info = BorderInfo(layout.border)
    local shown = info and BorderFrame(bar, info)
    for _, frame in pairs(bar.borders or {}) do
        if frame and frame ~= shown then
            frame:Hide()
        end
    end
    local pad = tonumber(layout.borderPadding) or LAYOUT_DEFAULTS.borderPadding
    if not bar.borderBackground then
        local background = CreateFrame("Frame", nil, bar)
        background:EnableMouse(false)
        background.texture = background:CreateTexture(nil, "BACKGROUND")
        background.texture:SetAllPoints()
        background.texture:SetColorTexture(0, 0, 0, 1)
        bar.borderBackground = background
    end
    local background = bar.borderBackground
    local level = math.max(0, bar:GetFrameLevel())
    background:SetFrameLevel(level)
    background:ClearAllPoints()
    background:SetPoint("TOPLEFT", bar, "TOPLEFT", -pad, pad)
    background:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", pad, -pad)
    local alpha = (tonumber(layout.borderBackground) or LAYOUT_DEFAULTS.borderBackground) / 100
    background:SetShown(shown ~= nil and alpha > 0)
    background.texture:SetAlpha(alpha)
    if shown then
        shown:SetFrameLevel(level)
        shown:ClearAllPoints()
        shown:SetPoint("TOPLEFT", bar, "TOPLEFT", -pad, pad)
        shown:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", pad, -pad)
        shown:Show()
    end
end

local function ButtonConfig(bar)
    local layout = Layout(bar.index)
    return {
        showGrid = layout.showEmpty or editing,
        keyBoundTarget = false,
        hideElements = {
            hotkey = not layout.showHotkeys,
            macro = not layout.showMacroNames,
        },
    }
end

local function ApplyConfig(bar)
    local config = ButtonConfig(bar)
    for _, button in ipairs(bar.buttons) do
        button:UpdateConfig(config)
        button:SetAttribute("buttonlock", GetCVarBool("lockActionBars"))
    end
end

local function VisibilityDriver(bar)
    if not IsWanted(bar.index) then
        return "hide"
    end
    if editing then
        return "show"
    end
    if GripbarDB.gamepadOnly ~= false and ns.IsGamepadInterfaceActive and not ns.IsGamepadInterfaceActive() then
        return "hide"
    end
    return VISIBILITY[Layout(bar.index).visibility] or VISIBILITY.always
end

local function ApplyVisibility(bar)
    RegisterStateDriver(bar, "visibility", VisibilityDriver(bar))
end

local function RefreshBar(bar)
    if InCombatLockdown() then
        pending = true
        return
    end
    ApplyLayout(bar)
    ApplyBorder(bar)
    ApplyPosition(bar)
    ApplyConfig(bar)
    ApplyVisibility(bar)
end

local function LayoutSettings(bar)
    local index = bar.index
    local function Setter(key)
        return function(_, value)
            Layout(index)[key] = value
            -- A neighbour may lend or get back slots.
            ns.ApplyExtraBars()
        end
    end
    local function Getter(key)
        return function()
            return Layout(index)[key]
        end
    end
    local kinds = LibEditMode.SettingType
    local borderValues = { { text = L("None"), value = "none" } }
    for _, info in ipairs(AvailableBorders()) do
        borderValues[#borderValues + 1] = { text = L(info.name), value = info.key }
    end
    return {
        {
            kind = kinds.Slider, name = L("Buttons"), default = LAYOUT_DEFAULTS.buttons,
            desc = BARS[index].extendsTo and string.format(L("Over 12, the buttons take the first slots of %s, which keeps the rest."), BarName(BARS[index].extendsTo)) or nil,
            minValue = 1, maxValue = #bar.buttons, valueStep = 1,
            get = Getter("buttons"), set = Setter("buttons"),
        },
        {
            kind = kinds.Slider, name = L("Rows"), default = LAYOUT_DEFAULTS.rows,
            desc = L("1 is a strip; as many rows as buttons is a column."),
            minValue = 1, maxValue = #bar.buttons, valueStep = 1,
            get = Getter("rows"), set = Setter("rows"),
        },
        {
            kind = kinds.Slider, name = L("Icon size"), default = LAYOUT_DEFAULTS.size,
            minValue = 50, maxValue = 200, valueStep = 5,
            get = Getter("size"), set = Setter("size"),
        },
        {
            kind = kinds.Slider, name = L("Icon padding"), default = LAYOUT_DEFAULTS.padding,
            minValue = 0, maxValue = 20, valueStep = 1,
            get = Getter("padding"), set = Setter("padding"),
        },
        {
            kind = kinds.Dropdown, name = L("Bar visible"), default = LAYOUT_DEFAULTS.visibility,
            values = {
                { text = L("Always"), value = "always" },
                { text = L("In combat"), value = "combat" },
                { text = L("Out of combat"), value = "nocombat" },
            },
            get = Getter("visibility"), set = Setter("visibility"),
        },
        {
            kind = kinds.Checkbox, name = L("Always show buttons"), default = LAYOUT_DEFAULTS.showEmpty,
            desc = L("Shows empty slots too. Off: only slots holding an action show (empty ones still show while an action is on the cursor)."),
            get = Getter("showEmpty"), set = Setter("showEmpty"),
        },
        {
            kind = kinds.Checkbox, name = L("Show key names"), default = LAYOUT_DEFAULTS.showHotkeys,
            desc = L("Shows the bound key in the corner of each button."),
            get = Getter("showHotkeys"), set = Setter("showHotkeys"),
        },
        {
            kind = kinds.Checkbox, name = L("Show macro names"), default = LAYOUT_DEFAULTS.showMacroNames,
            desc = L("Shows the macro's name at the bottom of buttons holding a macro."),
            get = Getter("showMacroNames"), set = Setter("showMacroNames"),
        },
        {
            kind = kinds.Dropdown, name = L("Border"), default = LAYOUT_DEFAULTS.border,
            desc = L("A frame around the whole bar, in the game's own art."),
            values = borderValues,
            get = Getter("border"), set = Setter("border"),
        },
        {
            kind = kinds.Slider, name = L("Border padding"), default = LAYOUT_DEFAULTS.borderPadding,
            desc = L("Space between the buttons and the border."),
            minValue = 0, maxValue = 20, valueStep = 1,
            get = Getter("borderPadding"), set = Setter("borderPadding"),
        },
        {
            kind = kinds.Slider, name = L("Border background"), default = LAYOUT_DEFAULTS.borderBackground,
            desc = L("Darkness of the background inside the border, in percent. 0: none."),
            minValue = 0, maxValue = 100, valueStep = 5,
            get = Getter("borderBackground"), set = Setter("borderBackground"),
        },
    }
end

local function CreateBar(index)
    local info = BARS[index]
    local bar = CreateFrame("Frame", "GripbarExtraBar" .. index, UIParent, "SecureHandlerStateTemplate")
    bar.index = index
    bar.buttons = {}
    bar:SetClampedToScreen(true)
    bar:SetSize(BUTTON_SIZE, BUTTON_SIZE)
    for i = 1, info.extendsTo and MAX_BUTTONS or BUTTON_COUNT do
        local button = LAB:CreateButton(i, "GripbarExtraBar" .. index .. "Button" .. i, bar, ButtonConfig(bar))
        button:SetState(0, "action", (info.page - 1) * BUTTON_COUNT + math.min(i, BUTTON_COUNT))
        bar.buttons[i] = button
    end
    -- Known before LibEditMode hears of it: AddFrame may run the "layout"
    -- callbacks (and so ApplyAll) right inside, and a bar not yet in bars[]
    -- was made a second time there (two working Grip Bars, one of them
    -- orphaned at the default spot; moving it wrote over the saved spot).
    bars[index] = bar
    LibEditMode:AddFrame(bar, function(_, layoutName, point, x, y)
        local position = { point = point, x = x, y = y }
        local layout = Layout(index)
        if layoutName then
            layout.positions[layoutName] = position
        end
        layout.lastPosition = position
    end, DefaultPosition(index), BarName(index))
    LibEditMode:AddFrameSettings(bar, LayoutSettings(bar))
    return bar
end

-- A test build bound the keys as ":Keybind" clicks (GripbarDB.extraBarBindsKeybind);
-- move such keys back to the ":LeftButton" clicks of Bindings.xml.
local function MigrateBindings()
    if InCombatLockdown() or not GripbarDB.extraBarBindsKeybind then
        return
    end
    local moved = 0
    for index = 1, BAR_COUNT do
        for i = 1, MAX_BUTTONS do
            local name = "CLICK GripbarExtraBar" .. index .. "Button" .. i
            for _, key in ipairs({ GetBindingKey(name .. ":Keybind") }) do
                SetBinding(key, name .. ":LeftButton")
                moved = moved + 1
            end
        end
    end
    if moved > 0 then
        SaveBindings(GetCurrentBindingSet())
    end
    ns.Log(string.format("[extrabars] moved %d key binding(s) back to the LeftButton click", moved))
    GripbarDB.extraBarBindsKeybind = nil
end

local applying, applyAgain = false, false

local function ApplyAllOnce()
    for index = 1, BAR_COUNT do
        local bar = bars[index]
        if not bar and IsWanted(index) then
            local existing = _G["GripbarExtraBar" .. index]
            if existing then
                -- Never a second frame of that name: two would both work and
                -- only one would follow Edit Mode.
                ns.Log(string.format("[extrabars] GripbarExtraBar%d already exists, not made again", index))
                if existing.index == index and existing.buttons then
                    bars[index] = existing
                    bar = existing
                end
            else
                bar = CreateBar(index)
            end
        end
        if bar then
            RefreshBar(bar)
        end
    end
end

-- Not re-entered: a call from inside (LibEditMode's callbacks fire while a bar
-- registers) only asks for one more pass once this one is done.
local function ApplyAll()
    if InCombatLockdown() then
        pending = true
        return
    end
    if applying then
        applyAgain = true
        return
    end
    pending = false
    applying = true
    local ok, err
    local passes = 0
    repeat
        applyAgain = false
        passes = passes + 1
        ok, err = pcall(ApplyAllOnce)
    until not ok or not applyAgain or passes >= 3
    applying = false
    if not ok then
        error(err, 0)
    end
end

-- Only the visibility drivers (gamepad / keyboard UI switched).
local function UpdateExtraBarsVisibility()
    if InCombatLockdown() then
        pending = true
        return
    end
    for _, bar in pairs(bars) do
        ApplyVisibility(bar)
    end
end

local function SetEditing(on)
    editing = on
    ApplyAll()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("CVAR_UPDATE")
events:SetScript("OnEvent", ns.Guard(function(_, event, name)
    if event == "PLAYER_LOGIN" then
        LibEditMode:RegisterCallback("layout", ns.Guard(ApplyAll))
        LibEditMode:RegisterCallback("enter", ns.Guard(function() SetEditing(true) end))
        LibEditMode:RegisterCallback("exit", ns.Guard(function() SetEditing(false) end))
        MigrateBindings()
        ApplyAll()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pending then
            ApplyAll()
        end
    elseif event == "CVAR_UPDATE" and name == "lockActionBars" then
        ApplyAll()
    end
end, "Gripbar extra bars events"))

-- Key Bindings names (Bindings.xml).
_G.BINDING_HEADER_GRIPBAR = "Gripbar"
_G.BINDING_CATEGORY_GRIPBAR = "Gripbar"
for index = 1, BAR_COUNT do
    for i = 1, BARS[index].extendsTo and MAX_BUTTONS or BUTTON_COUNT do
        _G["BINDING_NAME_CLICK GripbarExtraBar" .. index .. "Button" .. i .. ":LeftButton"] =
            string.format(L("%s, button %d"), BarName(index), i)
    end
end

ns.EXTRA_BARS = BARS
ns.EXTRA_BAR_COUNT = BAR_COUNT
ns.ExtraBarName = BarName
ns.IsExtraBarPageFree = function(index) return IsPageFree(BARS[index].page) end
ns.ApplyExtraBars = ApplyAll
ns.UpdateExtraBarsVisibility = UpdateExtraBarsVisibility
