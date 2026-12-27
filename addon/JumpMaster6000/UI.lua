local addonName, addon = ...
local fullWidth, fullHeight = 268, 186
local compactRightInset, compactBottomInset = 22, 8
local columnGap, rowGap = 10, 3
local lightPanes = {
    ["Paladin-Holy"] = { side = true, footer = true },
    ["Paladin-Retribution"] = { side = true },
    ["Priest-Holy"] = { side = true, footer = true },
}

local function FormatDuration(seconds)
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor(seconds / 60) % 60
    if hours > 0 then
        return ("%02d:%02d:%02d"):format(hours, minutes, seconds % 60)
    end
    return ("%02d:%02d"):format(minutes, seconds % 60)
end

local function TextButton(parent, label)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(18, 20)
    button:SetNormalFontObject(GameFontHighlight)
    button:SetHighlightFontObject(GameFontNormal)
    button:SetText(label)
    return button
end

local function FitText(field, text, maxWidth)
    if field:GetText() == text then
        return
    end
    field:SetTextScale(1)
    field:SetText(text)
    local width = field:GetStringWidth()
    if width > maxWidth then
        field:SetTextScale(maxWidth / width)
    end
end

local function FormatAirtime(seconds)
    if seconds >= 60 then
        return FormatDuration(math.floor(seconds))
    end
    return ("%.2f s"):format(seconds)
end

function addon.CreateAirtimeBar(db, stats)
    local bar = CreateFrame("Frame", nil, UIParent)
    bar:Hide()
    bar:SetSize(298, 58)
    bar:SetFrameStrata("HIGH")
    bar:SetClampedToScreen(true)
    bar:SetMovable(true)

    local function AnchorBar()
        bar:ClearAllPoints()
        bar:SetPoint("CENTER", UIParent, "CENTER", db.airtimeX or 0, db.airtimeY or 0)
    end
    AnchorBar()

    local ornament = "Interface\\AddOns\\" .. addonName .. "\\Media\\AirtimeOrnament.tga"
    local trackWidth, trackHeight = 264, 34
    local track = bar:CreateTexture(nil, "ARTWORK", nil, 0)
    track:SetTexture(ornament)
    track:SetPoint("CENTER", 0, -18)
    track:SetSize(trackWidth, trackHeight)
    track:SetVertexColor(0.65, 0.54, 0.74, 0.65)

    local fill = bar:CreateTexture(nil, "ARTWORK", nil, 1)
    fill:SetTexture(ornament)
    fill:SetPoint("LEFT", track, "LEFT")
    fill:SetHeight(trackHeight)
    fill:SetVertexColor(1, 0.84, 1)

    local tip = bar:CreateTexture(nil, "ARTWORK", nil, 2)
    tip:SetTexture(ornament)
    -- Sample the center diamond to highlight the moving end of the fill.
    tip:SetTexCoord(0.47, 0.53, 0.37, 0.63)
    tip:SetSize(7, 8)
    tip:SetVertexColor(1, 0.77, 1)
    tip:SetBlendMode("ADD")

    local function Readout(x, y, size, r, g, b, label)
        local field = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        field:SetPoint("CENTER", bar, "CENTER", x, y)
        field:SetFontHeight(size)
        field:SetTextColor(r, g, b)
        field:SetShadowColor(0.025, 0.012, 0.04, 0.92)
        field:SetShadowOffset(1, -1)
        if label then
            field:SetText(label)
        end
        return field
    end

    Readout(0, 24, 11, 0.99, 0.85, 0.68, "Air Time")
    local timer = Readout(0, 6, 24, 0.93, 0.81, 1)
    Readout(-99, 16, 11, 0.88, 0.79, 0.93, "Longest Air Time")
    Readout(99, 16, 11, 0.88, 0.79, 0.93, "Total Air Time")
    local longest = Readout(-99, 1, 14, 0.98, 0.94, 0.91)
    local total = Readout(99, 1, 14, 0.98, 0.94, 0.91)

    local function Render(duration, longestDuration, totalDuration, progress)
        if not duration then
            bar:Hide()
            return
        end

        FitText(timer, FormatAirtime(duration), 100)
        FitText(longest, FormatAirtime(longestDuration), 94)
        FitText(total, FormatAirtime(totalDuration), 94)

        local filledWidth = trackWidth * progress
        if progress > 0 then
            fill:SetWidth(filledWidth)
            fill:SetTexCoord(0, progress, 0, 1)
            tip:SetPoint("CENTER", track, "LEFT", filledWidth, 0)
        end
        fill:SetShown(progress > 0)
        tip:SetShown(progress > 0 and progress < 1)
        bar:Show()
    end

    local selection, editing, dragging
    local liveDuration, liveLongest, liveTotal, liveProgress
    local function FinishDrag()
        if dragging then
            dragging = false
            bar:StopMovingOrSizing()
            local x, y = bar:GetCenter()
            local centerX, centerY = UIParent:GetCenter()
            db.airtimeX, db.airtimeY = x - centerX, y - centerY
            bar:SetUserPlaced(false)
            AnchorBar()
        end
    end

    EventRegistry:RegisterCallback("EditMode.Enter", function()
        if not selection then
            selection = CreateFrame("Frame", nil, bar, "EditModeSystemSelectionTemplate")
            selection.system = {GetSystemName = function() return "Air Time" end}
            selection:SetAllPoints()
            selection:SetFrameStrata("HIGH")
            selection:SetScript("OnMouseDown", nil)
            selection:SetScript("OnEnter", nil)
            selection:SetScript("OnLeave", nil)
            selection:SetScript("OnDragStart", function()
                if not InCombatLockdown() then
                    dragging = true
                    bar:StartMoving()
                end
            end)
            selection:SetScript("OnDragStop", FinishDrag)
        end
        editing = true
        Render(0, stats.longest, stats.total, 0)
        selection:ShowHighlighted()
    end)

    EventRegistry:RegisterCallback("EditMode.Exit", function()
        if editing then
            FinishDrag()
            editing = false
            selection:Hide()
            Render(liveDuration, liveLongest, liveTotal, liveProgress)
        end
    end)

    return function(duration, longestDuration, totalDuration, progress)
        liveDuration, liveLongest, liveTotal, liveProgress = duration, longestDuration, totalDuration, progress
        if not editing then
            Render(duration, longestDuration, totalDuration, progress)
        end
    end
end

function addon.CreatePanel(db, readStats, history, readCharacterPace, airtime)
    local panel = CreateFrame("Frame", nil, UIParent)
    panel:Hide()
    panel:SetFrameStrata("MEDIUM")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)

    local OpenThemeMenu
    local function OnThemeMouseUp(_, button, isInside)
        if button == "RightButton" and isInside then
            OpenThemeMenu(panel)
        end
    end
    local passThroughFrames = {panel}
    local function PassOtherClicksThrough()
        for _, frame in ipairs(passThroughFrames) do
            frame:SetPassThroughButtons("LeftButton", "MiddleButton", "Button4", "Button5")
        end
    end
    panel:SetMouseClickEnabled(true)
    panel:SetScript("OnMouseUp", OnThemeMouseUp)

    local compactWidth, compactHeight
    local function ExpansionOffset(left, top)
        -- A large font can make the minimal panel wider or taller than the artwork.
        local x = left + compactWidth / 2 > 0 and math.min(0, compactWidth - compactRightInset - fullWidth) or 0
        local y = top - compactHeight / 2 < 0 and math.max(0, fullHeight - compactHeight + compactBottomInset) or 0
        return x, y
    end

    local offsetX, offsetY = 0, 0
    local function AnchorAtSavedPosition()
        offsetX, offsetY = 0, 0
        panel:ClearAllPoints()
        if type(db.x) == "number" and type(db.y) == "number" then
            -- Preserve the compact position encoded by existing saves.
            local left, top = db.x - fullWidth / 2, db.y + fullHeight / 2
            if not db.minimal then
                offsetX, offsetY = ExpansionOffset(left, top)
                left, top = left + offsetX, top + offsetY
            end
            panel:SetPoint("TOPLEFT", UIParent, "CENTER", left, top)
        else
            panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 24, -132)
        end
    end

    local header = CreateFrame("Frame", nil, panel)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnMouseUp", OnThemeMouseUp)
    header:SetScript("OnDragStart", function()
        panel:StartMoving()
    end)
    header:SetScript("OnDragStop", function()
        panel:StopMovingOrSizing()
        local screenX, screenY = UIParent:GetCenter()
        local left, top = panel:GetLeft() - screenX, panel:GetTop() - screenY
        if not db.minimal then
            -- Keep the current expansion direction while it still maps to a valid compact position.
            local x, y = ExpansionOffset(left - offsetX, top - offsetY)
            left, top = left - x, top - y
        end
        db.x, db.y = left + fullWidth / 2, top - fullHeight / 2
        AnchorAtSavedPosition()
    end)

    local function Close()
        db.hidden = true
        panel:Hide()
    end

    local full = CreateFrame("Frame", nil, panel)
    full:SetAllPoints()
    local artwork = full:CreateTexture(nil, "BACKGROUND")
    artwork:SetAllPoints()
    local media = "Interface\\AddOns\\" .. addonName .. "\\Media\\"

    local close = TextButton(full, "×")
    close:SetPoint("CENTER", full, "TOPLEFT", 250, -19)
    close:SetScript("OnClick", Close)
    close:SetScript("OnMouseUp", OnThemeMouseUp)

    local function AccountTooltip(tooltip)
        local rows = {}
        for guid, jumps in pairs(db.jumps) do
            local name = db.names[guid]
            if not name and type(guid) == "string" and guid:match("^Player%-") then
                local _, _, _, _, _, cachedName, realm = GetPlayerInfoByGUID(guid)
                name = addon.FormatCharacterName(cachedName, realm)
                db.names[guid] = name
            end
            rows[#rows + 1] = {name = name or "Unknown character", jumps = jumps}
        end
        table.sort(rows, function(a, b)
            if a.jumps == b.jumps then
                return a.name < b.name
            end
            return a.jumps > b.jumps
        end)
        tooltip:SetText("Account jumps")
        if #rows == 0 then
            tooltip:AddLine("No jumps recorded yet", 1, 1, 1)
        end
        for _, row in ipairs(rows) do
            tooltip:AddDoubleLine(row.name, BreakUpLargeNumbers(row.jumps), 1, 1, 1, 1, 1, 1)
        end
    end

    local function SessionTooltip(tooltip)
        tooltip:SetText("Past sessions")
        if #history == 0 then
            tooltip:AddLine("No completed sessions yet", 1, 1, 1)
            return
        end
        tooltip:AddDoubleLine("Session ended", "Jumps")
        for _, session in ipairs(history) do
            tooltip:AddDoubleLine(date("%Y-%m-%d %H:%M", session.time), BreakUpLargeNumbers(session.jumps),
                1, 1, 1, 1, 1, 1)
        end
    end

    local function PaceTooltip(tooltip)
        tooltip:SetText("Character average")
        tooltip:AddDoubleLine("Jumps per hour", BreakUpLargeNumbers(readCharacterPace()), 1, 1, 1, 1, 1, 1)
        if not db.minimal then
            tooltip:AddLine(" ")
            tooltip:AddLine("Air Time", 1, 0.82, 0)
            tooltip:AddDoubleLine("Total", FormatAirtime(airtime.total), 1, 1, 1, 1, 1, 1)
            tooltip:AddDoubleLine("Longest", FormatAirtime(airtime.longest), 1, 1, 1, 1, 1, 1)
        end
    end

    local tooltipOwner
    local function CreateTooltipTarget(parent, fill)
        local target = CreateFrame("Frame", nil, parent)
        table.insert(passThroughFrames, target)
        target:EnableMouse(true)
        target:SetScript("OnMouseUp", OnThemeMouseUp)
        target.fillTooltip = fill
        target:SetScript("OnEnter", function(self)
            tooltipOwner = self
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            fill(GameTooltip)
            GameTooltip:Show()
        end)
        local function HideTooltip(self)
            if tooltipOwner == self then
                tooltipOwner = nil
                if GameTooltip:IsOwned(self) then
                    GameTooltip:Hide()
                end
            end
        end
        target:SetScript("OnLeave", HideTooltip)
        target:SetScript("OnHide", HideTooltip)
        return target
    end

    local function Readout(point, x, y, size, label)
        local field = full:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        field:SetPoint(point, full, "TOPLEFT", x, y)
        field:SetFontHeight(size)
        field:SetTextColor(0.98, 0.94, 0.86)
        if label then
            field:SetText(label)
        end
        return field
    end

    local title = Readout("LEFT", 43, -18, 16)
    FitText(title, "JumpMaster6000", 122)
    title:SetTextColor(0.99, 0.85, 0.59)
    local character = Readout("CENTER", 79, -93, 40)
    character:SetShadowColor(0, 0, 0, 1)
    character:SetShadowOffset(2, -2)
    local characterLabel = Readout("CENTER", 79, -123, 12, "Character jumps")
    local account = Readout("CENTER", 210, -70, 25)
    account:SetShadowOffset(1.5, -1.5)
    local accountLabel = Readout("CENTER", 210, -51, 10, "Account jumps")
    local session = Readout("CENTER", 210, -119, 25)
    local sessionLabel = Readout("CENTER", 210, -101, 10, "Session jumps")
    local pace = Readout("RIGHT", 126, -162, 16)
    local paceLabel = Readout("LEFT", 19, -162, 10)
    FitText(paceLabel, "Jumps per hour", 60)
    local idle = Readout("RIGHT", 254, -162, 13)
    local idleLabel = Readout("LEFT", 144, -162, 9)
    FitText(idleLabel, "Since last jump", 56)

    local preview, paused
    local paneReadouts = {
        side = {account, accountLabel, session, sessionLabel},
        footer = {pace, paceLabel, idle, idleLabel},
    }
    local function ApplyTheme()
        local original = addon.ThemeTextures.original
        local theme = preview or addon.AutomaticTheme() or original
        artwork:SetTexture(media .. theme .. ".blp")
        if theme ~= original and not artwork:GetTexture() then
            theme = original
            artwork:SetTexture(media .. original .. ".blp")
        end
        local pale = lightPanes[theme]
        for _, field in ipairs({character, characterLabel}) do
            if paused then field:SetTextColor(1, 0.15, 0.15) else field:SetTextColor(0.98, 0.94, 0.86) end
        end
        for pane, fields in pairs(paneReadouts) do
            for _, field in ipairs(fields) do
                if paused then
                    field:SetTextColor(1, 0.15, 0.15)
                    field:SetShadowColor(0, 0, 0, 1)
                elseif pale and pale[pane] then
                    field:SetTextColor(0.22, 0.13, 0.08)
                    field:SetShadowColor(1, 0.93, 0.78, field == account and 0.85 or 0.5)
                else
                    if field == idle then
                        field:SetTextColor(0.87, 0.72, 1)
                    else
                        field:SetTextColor(0.98, 0.94, 0.86)
                    end
                    field:SetShadowColor(0, 0, 0, 1)
                end
            end
        end
    end
    panel:RegisterEvent("ACTIVE_COMBAT_CONFIG_CHANGED")
    panel:RegisterEvent("TRAIT_CONFIG_UPDATED")
    panel:SetScript("OnEvent", function(_, event, configID)
        if event == "PLAYER_REGEN_ENABLED" then
            PassOtherClicksThrough()
            panel:UnregisterEvent(event)
            return
        end
        if not preview and (event ~= "TRAIT_CONFIG_UPDATED"
            or (C_ClassTalents and configID == C_ClassTalents.GetActiveConfigID())) then
            ApplyTheme()
        end
    end)
    ApplyTheme()

    local accountTarget = CreateTooltipTarget(full, AccountTooltip)
    accountTarget:SetPoint("TOPLEFT", 164, -42)
    accountTarget:SetSize(92, 46)
    local sessionTarget = CreateTooltipTarget(full, SessionTooltip)
    sessionTarget:SetPoint("TOPLEFT", 164, -92)
    sessionTarget:SetSize(92, 46)
    local paceTarget = CreateTooltipTarget(full, PaceTooltip)
    paceTarget:SetPoint("TOPLEFT", 19, -151)
    paceTarget:SetSize(110, 22)

    local compact = CreateFrame("Frame", nil, panel)
    compact:SetAllPoints()

    local compactClose = TextButton(compact, "x")
    compactClose:SetPoint("TOPRIGHT", 0, 0)
    compactClose:SetScript("OnClick", Close)
    compactClose:SetScript("OnMouseUp", OnThemeMouseUp)

    local compactLabels, compactValues, compactColors = {}, {}, {}
    local tooltips = { [2] = AccountTooltip, [3] = SessionTooltip, [4] = PaceTooltip }
    for index, name in ipairs({
        "Character jumps", "Account jumps", "Session jumps", "Jumps per hour", "Since last jump",
        "Total Air Time", "Longest Air Time",
    }) do
        local label = compact:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        local value = compact:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetText(name)
        if index == 1 then
            label:SetPoint("TOPLEFT", 4, -4)
            value:SetPoint("TOPRIGHT", -compactRightInset, -4)
        else
            label:SetPoint("TOPLEFT", compactLabels[index - 1], "BOTTOMLEFT", 0, -rowGap)
            value:SetPoint("TOPRIGHT", compactValues[index - 1], "BOTTOMRIGHT", 0, -rowGap)
        end
        compactLabels[index] = label
        compactValues[index] = value
        compactColors[#compactColors + 1] = {label, label:GetTextColor()}
        compactColors[#compactColors + 1] = {value, value:GetTextColor()}

        if tooltips[index] then
            local target = CreateTooltipTarget(compact, tooltips[index])
            target:SetPoint("TOPLEFT", label, "TOPLEFT")
            target:SetPoint("BOTTOMRIGHT", value, "BOTTOMRIGHT")
        end
    end

    local _, defaultSize = compactLabels[1]:GetFont()
    local function ApplyCompactFont()
        local size = db.minimalFontSize
        if type(size) ~= "number" or size < 7 or size > 22 or size % 1 ~= 0 then
            size = nil
        end
        db.minimalFontSize = size
        for _, entry in ipairs(compactColors) do
            entry[1]:SetFontHeight(size or defaultSize)
        end
        local lineHeight = compactLabels[1]:GetStringHeight()
        compactHeight = math.ceil(4 + #compactLabels * (lineHeight + rowGap) - rowGap + compactBottomInset)
        header:SetHeight(4 + lineHeight)
    end

    local function UpdateCompact(...)
        local widest = 0
        for i, value in ipairs(compactValues) do
            local text = select(i, ...)
            if value:GetText() ~= text then
                value:SetText(text)
            end
            widest = math.max(widest, compactLabels[i]:GetStringWidth() + value:GetStringWidth())
        end
        compactWidth = 4 + math.ceil(widest) + columnGap + compactRightInset
        if db.minimal and (panel:GetWidth() ~= compactWidth or panel:GetHeight() ~= compactHeight) then
            panel:SetSize(compactWidth, compactHeight)
        end
    end

    if InCombatLockdown() then
        panel:RegisterEvent("PLAYER_REGEN_ENABLED")
    else
        PassOtherClicksThrough()
    end

    local toggle = TextButton(panel, "-")
    toggle:SetScript("OnMouseUp", OnThemeMouseUp)

    local function Refresh()
        -- A saved full panel also needs the minimal dimensions for its initial anchor.
        if panel:IsVisible() or not compactWidth then
            local characterJumps, accountJumps, sessionJumps, jumpsPerHour, seconds, isPaused = readStats()
            if paused ~= isPaused then
                paused = isPaused
                ApplyTheme()
                for _, entry in ipairs(compactColors) do
                    if paused then entry[1]:SetTextColor(1, 0.15, 0.15)
                    else entry[1]:SetTextColor(unpack(entry, 2)) end
                end
            end
            local characterText = BreakUpLargeNumbers(characterJumps)
            local accountText = BreakUpLargeNumbers(accountJumps)
            local sessionText = BreakUpLargeNumbers(sessionJumps)
            local paceText = BreakUpLargeNumbers(jumpsPerHour)
            local idleText = FormatDuration(seconds)
            if db.minimal or not compactWidth then
                UpdateCompact(characterText, accountText, sessionText, paceText, idleText,
                    FormatAirtime(airtime.total), FormatAirtime(airtime.longest))
            end
            if not db.minimal then
                FitText(character, characterText, 128)
                FitText(account, accountText, 89)
                FitText(session, sessionText, 89)
                FitText(pace, paceText, 43)
                FitText(idle, idleText, 51)
            end
            if tooltipOwner and GameTooltip:IsOwned(tooltipOwner) then
                tooltipOwner.fillTooltip(GameTooltip)
                GameTooltip:Show()
            end
        end
    end

    local function ApplyMode()
        local minimal = not not db.minimal
        header:ClearAllPoints()
        toggle:ClearAllPoints()
        if minimal or not compactWidth then
            ApplyCompactFont()
        end
        if minimal then
            header:SetPoint("TOPLEFT", 0, 0)
            header:SetPoint("TOPRIGHT", -compactRightInset, 0)
            toggle:SetPoint("TOP", compactClose, "BOTTOM", 0, 0)
        else
            panel:SetSize(fullWidth, fullHeight)
            header:SetPoint("TOPLEFT", 12, -7)
            header:SetPoint("TOPRIGHT", -53, -7)
            header:SetHeight(25)
            toggle:SetPoint("CENTER", full, "TOPLEFT", 229, -19)
        end
        full:SetShown(not minimal)
        compact:SetShown(minimal)
        toggle:SetText(minimal and "+" or "-")
        Refresh()
        AnchorAtSavedPosition()
    end

    toggle:SetScript("OnClick", function()
        db.minimal = not db.minimal
        ApplyMode()
    end)
    toggle:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(db.minimal and "Show full panel" or "Show minimal panel")
        GameTooltip:Show()
    end)
    toggle:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    local ticker
    panel:SetScript("OnShow", function()
        Refresh()
        ticker = C_Timer.NewTicker(1, Refresh)
    end)
    panel:SetScript("OnHide", function()
        if ticker then
            ticker:Cancel()
            ticker = nil
        end
    end)

    local function IsThemeSelected(theme)
        return preview == theme
    end
    local function SelectTheme(theme)
        preview = theme
        ApplyTheme()
    end
    local function IsSizeSelected(size)
        return db.minimalFontSize == size
    end
    local function SelectSize(size)
        db.minimalFontSize = size
        if db.minimal then
            ApplyMode()
        end
    end
    OpenThemeMenu = function(owner)
        MenuUtil.CreateContextMenu(owner or UIParent, function(_, root)
            local sizes = root:CreateButton("Minimal font size")
            sizes:CreateRadio("Default", IsSizeSelected, SelectSize)
            for size = 7, 22 do
                sizes:CreateRadio(tostring(size), IsSizeSelected, SelectSize, size)
            end
            root:CreateDivider()
            root:CreateTitle("JumpMaster6000 Themes")
            root:CreateRadio("Automatic (follow talents)", IsThemeSelected, SelectTheme)
            root:CreateRadio("Original Shadow Priest", IsThemeSelected, SelectTheme, addon.ThemeTextures.original)
            root:CreateDivider()

            local lastClass, submenu
            for _, name in ipairs(addon.ThemeNames) do
                local class, spec = name:match("^([^-]+)-(.+)$")
                if class ~= lastClass then
                    lastClass = class
                    submenu = root:CreateButton(class)
                end
                submenu:CreateRadio((spec:gsub("-", " ")), IsThemeSelected, SelectTheme, addon.ThemeTextures[name:lower()])
            end
        end)
    end

    SLASH_JUMPMASTER60001 = "/jumpmaster6000"
    SLASH_JUMPMASTER60002 = "/jm6k"
    SlashCmdList.JUMPMASTER6000 = function(message)
        local command = (message or ""):lower():match("^%s*(%S+)")
        if command == "themes" or command == "theme" then
            OpenThemeMenu()
            return
        end
        db.hidden = panel:IsShown()
        panel:SetShown(not db.hidden)
    end

    ApplyMode()
    panel:SetShown(not db.hidden)
    return Refresh
end
