local _, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- Look and layout
----------------------------------------------------------------------

local WIDTH, HEIGHT = 400, 600
local PAD = 14
local INNER = WIDTH - PAD * 2
local ROW_HEIGHT = 26
local WHITE = "Interface\\Buttons\\WHITE8X8"
local LOGO = "Interface\\AddOns\\TalentPath\\Media\\Logo"
ns.OPTIONS = { logo = LOGO, angle = 215,
    checks = {
        { "OPT_CHAT", function() return ns.db.chat end, function(v) ns.db.chat = v end },
        { "OPT_SOUND", function() return ns.db.sound end, function(v) ns.db.sound = v end },
        { "OPT_HIGHLIGHT", function() return ns.db.highlight ~= false end, function(v) ns.SetHighlight(v) end },
    },
    steppers = {
        { "OPT_VOLUME", function() return (ns.db.volume or 70) .. " %" end,
          function(dir) ns.db.volume = math.min(100, math.max(10, (ns.db.volume or 70) + dir * 10)) end,
          "OPT_TEST", function() ns.PlayReminderSound(true) end },
    },
}
local QUESTION = "Interface\\Icons\\INV_Misc_QuestionMark"

-- Night-sky palette with gold accents.
local C = {
    bg         = { 0.055, 0.065, 0.095, 0.97 },
    border     = { 0.33, 0.40, 0.55, 1 },
    header     = { 0.095, 0.115, 0.165, 1 },
    card       = { 0.090, 0.110, 0.155, 0.92 },
    cardBorder = { 0.21, 0.26, 0.36, 1 },
    gold       = { 1.00, 0.82, 0.40 },
    text       = { 0.92, 0.93, 0.96 },
    muted      = { 0.60, 0.65, 0.74 },
    accent     = { 0.40, 0.64, 0.98 },
    current    = { 0.40, 0.64, 0.98, 0.20 },
    tabOn      = { 0.16, 0.20, 0.28, 1 },
    tabOff     = { 0.075, 0.090, 0.130, 1 },
}
for key, value in pairs(ns.THEME.colors) do
    C[key] = value
end

local frame, popup
local popupToken = 0
local ui = {}

----------------------------------------------------------------------
-- Building blocks
----------------------------------------------------------------------

local function Paint(f, bg, border)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(unpack(bg))
    f:SetBackdropBorderColor(unpack(border or bg))
end

local function Box(parent, bg, border)
    local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    Paint(f, bg, border)
    return f
end

local function Text(parent, font, color, wrapWidth)
    local t = parent:CreateFontString(nil, "OVERLAY", font)
    ns.ThemeFont(t, font)
    t:SetJustifyH("LEFT")
    t:SetTextColor(unpack(color or C.text))
    if wrapWidth then
        t:SetWidth(wrapWidth)
        t:SetWordWrap(true)
    else
        t:SetWordWrap(false)
    end
    return t
end

local function Icon(parent, size)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(size, size)
    local edge = holder:CreateTexture(nil, "BACKGROUND")
    edge:SetAllPoints()
    edge:SetColorTexture(unpack(C.cardBorder))
    local tex = holder:CreateTexture(nil, "ARTWORK")
    tex:SetPoint("TOPLEFT", 1, -1)
    tex:SetPoint("BOTTOMRIGHT", -1, 1)
    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    holder.texture = tex
    return holder
end

local function SpellTooltip(owner)
    if not owner.spell then
        return
    end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetSpellByID(owner.spell)
    GameTooltip:Show()
end

local function HideTooltip()
    GameTooltip:Hide()
end

local function FlatButton(parent, width, height, label)
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, height)
    Paint(b, C.tabOff, C.cardBorder)
    b.label = Text(b, "GameFontNormal", C.gold)
    b.label:SetPoint("CENTER")
    b.label:SetText(label or "")
    b:SetScript("OnEnter", function(self) self:SetBackdropColor(unpack(C.tabOn)) end)
    b:SetScript("OnLeave", function(self)
        if not self.selected then
            self:SetBackdropColor(unpack(C.tabOff))
        end
    end)
    return b
end

local function SetSelected(button, on)
    button.selected = on
    button:SetBackdropColor(unpack(on and C.tabOn or C.tabOff))
    button:SetBackdropBorderColor(unpack(on and C.gold or C.cardBorder))
    button.label:SetTextColor(unpack(on and C.gold or C.muted))
end

----------------------------------------------------------------------
-- Window shell
----------------------------------------------------------------------

local function SavePosition()
    local point, _, relativePoint, x, y = frame:GetPoint()
    ns.db.position = { point, relativePoint, x, y }
end

local function RestorePosition()
    frame:ClearAllPoints()
    local pos = ns.db.position
    if pos then
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", -300, 0)
    end
end

function ns.ResetPosition()
    ns.db.position = nil
    if frame then
        RestorePosition()
    end
end

local function BuildShell()
    frame = CreateFrame("Frame", "TalentPathFrame", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    Paint(frame, C.bg, C.border)
    ns.ThemeDecorate(frame)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SavePosition()
    end)
    frame:Hide()

    local header = Box(frame, C.header, C.header)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(58)
    local line = header:CreateTexture(nil, "ARTWORK")
    line:SetPoint("BOTTOMLEFT")
    line:SetPoint("BOTTOMRIGHT")
    line:SetHeight(1)
    line:SetColorTexture(unpack(C.border))

    local logo = header:CreateTexture(nil, "ARTWORK")
    logo:SetSize(42, 42)
    logo:SetPoint("LEFT", 10, 0)
    logo:SetTexture(LOGO)

    local title = Text(header, "GameFontNormalLarge", C.gold)
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -4)
    title:SetText(L["TITLE"])
    local subtitle = Text(header, "GameFontHighlightSmall", C.muted)
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    subtitle:SetText(L["SUBTITLE"])

    local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    close:SetScript("OnClick", function()
        ns.HideWindow()
    end)

    ui.tabs = {}
    local tabWidth = (INNER - 6) / 2
    local labels = { path = L["TAB_PATH"], choose = L["TAB_CHOOSE"] }
    for i, key in ipairs({ "path", "choose" }) do
        local tab = FlatButton(frame, tabWidth, 26, labels[key])
        tab.key = key
        tab:SetScript("OnClick", function(self)
            ns.SelectTab(self.key)
        end)
        if i == 1 then
            tab:SetPoint("TOPLEFT", header, "BOTTOMLEFT", PAD - 1, -12)
        else
            tab:SetPoint("LEFT", ui.tabs.path, "RIGHT", 6, 0)
        end
        ui.tabs[key] = tab
    end

    ui.pages = {}
    for _, key in ipairs({ "path", "choose" }) do
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", ui.tabs.path, "BOTTOMLEFT", 0, -10)
        page:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, PAD)
        ui.pages[key] = page
    end
end

----------------------------------------------------------------------
-- "My build" page
----------------------------------------------------------------------

local function UpdateThumb()
    local scroll, child = ui.scroll, ui.scrollChild
    local visible, total = scroll:GetHeight(), child:GetHeight()
    if total <= visible then
        ui.thumb:Hide()
        return
    end
    local thumbHeight = math.max(24, visible * visible / total)
    local offset = (visible - thumbHeight) * (scroll:GetVerticalScroll() / (total - visible))
    ui.thumb:SetHeight(thumbHeight)
    ui.thumb:ClearAllPoints()
    ui.thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", 6, -offset)
    ui.thumb:Show()
end

local function ScrollTo(value)
    local maxScroll = math.max(0, ui.scrollChild:GetHeight() - ui.scroll:GetHeight())
    ui.scroll:SetVerticalScroll(math.max(0, math.min(value, maxScroll)))
    UpdateThumb()
end

local function OrderRow(parent, width)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, ROW_HEIGHT)
    row:EnableMouse(true)

    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetAllPoints()
    row.bg:SetColorTexture(unpack(C.current))
    row.bg:Hide()

    row.level = Text(row, "GameFontHighlightSmall", C.muted)
    row.level:SetPoint("LEFT", 6, 0)
    row.level:SetWidth(52)

    row.icon = Icon(row, 20)
    row.icon:SetPoint("LEFT", 60, 0)

    row.rank = Text(row, "GameFontHighlightSmall", C.muted)
    row.rank:SetPoint("RIGHT", -6, 0)
    row.rank:SetJustifyH("RIGHT")

    row.name = Text(row, "GameFontHighlight", C.text)
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 8, 0)
    row.name:SetPoint("RIGHT", row.rank, "LEFT", -8, 0)

    row:SetScript("OnEnter", function(self)
        if not self.isCurrent then
            self.bg:SetColorTexture(1, 1, 1, 0.05)
            self.bg:Show()
        end
        SpellTooltip(self)
    end)
    row:SetScript("OnLeave", function(self)
        if not self.isCurrent then
            self.bg:Hide()
        end
        HideTooltip()
    end)
    return row
end

local function BuildPathPage()
    local page = ui.pages.path

    ui.message = Text(page, "GameFontHighlight", C.text, INNER - 8)
    ui.message:SetPoint("TOPLEFT", 4, -4)

    ui.buildLine = Text(page, "GameFontNormal", C.gold, INNER)
    ui.buildLine:SetPoint("TOPLEFT", 2, -2)

    ui.autoNote = Text(page, "GameFontHighlightSmall", C.muted, INNER - 4)

    -- Card: next talent
    local card = Box(page, C.card, C.cardBorder)
    card:SetWidth(INNER)
    card:SetHeight(78)
    card:EnableMouse(true)
    card:SetScript("OnEnter", SpellTooltip)
    card:SetScript("OnLeave", HideTooltip)
    ui.nextCard = card

    ui.nextLabel = Text(card, "GameFontNormalSmall", C.gold)
    ui.nextLabel:SetPoint("TOPLEFT", 10, -9)
    ui.nextIcon = Icon(card, 40)
    ui.nextIcon:SetPoint("TOPLEFT", 10, -27)
    ui.nextName = Text(card, "GameFontHighlightLarge", C.text)
    ui.nextName:SetPoint("TOPLEFT", ui.nextIcon, "TOPRIGHT", 10, -2)
    ui.nextName:SetPoint("RIGHT", card, "RIGHT", -10, 0)
    ui.nextDetail = Text(card, "GameFontHighlightSmall", C.muted)
    ui.nextDetail:SetPoint("BOTTOMLEFT", ui.nextIcon, "BOTTOMRIGHT", 10, 2)

    ui.done = Text(card, "GameFontHighlight", C.text, INNER - 20)
    ui.done:SetPoint("LEFT", 10, 0)

    -- Full order list
    ui.orderHeader = Text(page, "GameFontNormalSmall", C.gold)
    ui.orderHeader:SetText(L["ORDER_HEADER"])

    local list = Box(page, C.card, C.cardBorder)
    list:SetPoint("BOTTOMRIGHT", 0, 18)
    ui.orderBox = list

    local scroll = CreateFrame("ScrollFrame", nil, list)
    scroll:SetPoint("TOPLEFT", 4, -4)
    scroll:SetPoint("BOTTOMRIGHT", -10, 4)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        ScrollTo(self:GetVerticalScroll() - delta * ROW_HEIGHT * 3)
    end)
    ui.scroll = scroll

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(INNER - 18, ns.TOTAL_POINTS * ROW_HEIGHT)
    scroll:SetScrollChild(child)
    ui.scrollChild = child

    ui.thumb = list:CreateTexture(nil, "OVERLAY")
    ui.thumb:SetWidth(3)
    ui.thumb:SetColorTexture(unpack(C.accent))

    ui.rows = {}
    for i = 1, ns.TOTAL_POINTS do
        local row = OrderRow(child, INNER - 18)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
        ui.rows[i] = row
    end

    ui.credit = Text(page, "GameFontDisableSmall", C.muted, INNER)
    ui.credit:SetPoint("BOTTOMLEFT", 2, 2)
    ui.credit:SetText(L["CREDIT"])
end

local function RefreshPathPage()
    local build, classFile = ns.GetSelectedBuild()
    local hasData = ns.BUILDS[classFile] ~= nil

    if not build then
        ui.message:SetText(hasData and L["NO_BUILD"] or L["NO_CLASS"])
        ui.message:Show()
        for _, w in ipairs({ ui.buildLine, ui.autoNote, ui.nextCard, ui.orderHeader, ui.orderBox }) do
            w:Hide()
        end
        return
    end
    ui.message:Hide()

    ui.buildLine:SetText(string.format(L["BUILD_LINE"], ns.SpecName(classFile, build.spec), ns.BuildName(build)))
    ui.buildLine:Show()

    -- Stack: build line, optional auto note, next card, order header, list.
    local anchor, gap = ui.buildLine, 8
    if build.auto then
        ui.autoNote:SetText(L["AUTO_NOTE"])
        ui.autoNote:ClearAllPoints()
        ui.autoNote:SetPoint("TOPLEFT", ui.buildLine, "BOTTOMLEFT", 0, -6)
        ui.autoNote:Show()
        anchor = ui.autoNote
    else
        ui.autoNote:Hide()
    end
    ui.nextCard:ClearAllPoints()
    ui.nextCard:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -2, -gap)
    ui.nextCard:Show()
    ui.orderHeader:ClearAllPoints()
    ui.orderHeader:SetPoint("TOPLEFT", ui.nextCard, "BOTTOMLEFT", 2, -12)
    ui.orderHeader:Show()
    ui.orderBox:ClearAllPoints()
    ui.orderBox:SetPoint("TOPLEFT", ui.orderHeader, "BOTTOMLEFT", -2, -6)
    ui.orderBox:SetPoint("BOTTOMRIGHT", ui.pages.path, "BOTTOMRIGHT", 0, 18)
    ui.orderBox:Show()

    local level = ns.PlayerLevel()
    local nextLevel = ns.NextLevel(level)
    local pick = nextLevel and ns.PickForLevel(build, nextLevel)

    if pick then
        ui.done:Hide()
        ui.nextLabel:SetText(string.format(L["NEXT_LABEL"], nextLevel))
        ui.nextIcon.texture:SetTexture(ns.GetSpellIcon(pick.spell) or QUESTION)
        ui.nextName:SetText(ns.GetSpellName(pick.spell))
        ui.nextDetail:SetText(string.format(L["RANK"], pick.rank) .. "  ·  " ..
            string.format(L["TREE"], ns.TreeName(classFile, pick.tree)))
        ui.nextCard.spell = pick.spell
        for _, w in ipairs({ ui.nextLabel, ui.nextIcon, ui.nextName, ui.nextDetail }) do
            w:Show()
        end
    else
        for _, w in ipairs({ ui.nextLabel, ui.nextIcon, ui.nextName, ui.nextDetail }) do
            w:Hide()
        end
        ui.nextCard.spell = nil
        ui.done:SetText(L["DONE"])
        ui.done:Show()
    end

    local picks = ns.GetPicks(build)
    local currentIndex = nextLevel and (nextLevel - ns.FIRST_TALENT_LEVEL + 1) or (ns.TOTAL_POINTS + 1)
    for i, row in ipairs(ui.rows) do
        local p = picks[i]
        if p then
            row.level:SetText(string.format(L["LEVEL_SHORT"], ns.FIRST_TALENT_LEVEL + i - 1))
            row.icon.texture:SetTexture(ns.GetSpellIcon(p.spell) or QUESTION)
            row.name:SetText(ns.GetSpellName(p.spell))
            row.rank:SetText(string.format(L["RANK"], p.rank))
            row.spell = p.spell
            row.isCurrent = (i == currentIndex)
            row.bg:SetColorTexture(unpack(C.current))
            row.bg:SetShown(row.isCurrent)
            row:SetAlpha(i < currentIndex and 0.45 or 1)
            row.name:SetTextColor(unpack(row.isCurrent and C.gold or C.text))
            row:Show()
        else
            row:Hide()
        end
    end

    -- Keep the next point in view, a few rows from the top. Sizes are only
    -- final after layout, so scroll again on the next frame.
    local target = (currentIndex - 4) * ROW_HEIGHT
    ScrollTo(target)
    C_Timer.After(0, function()
        ScrollTo(target)
    end)
end

----------------------------------------------------------------------
-- "Choose a build" page
----------------------------------------------------------------------

local MAX_BUILDS = 8

local function BuildChoosePage()
    local page = ui.pages.choose

    ui.chooseMessage = Text(page, "GameFontHighlight", C.text, INNER - 8)
    ui.chooseMessage:SetPoint("TOPLEFT", 4, -4)

    ui.specLabel = Text(page, "GameFontNormalSmall", C.gold)
    ui.specLabel:SetPoint("TOPLEFT", 2, -2)
    ui.specLabel:SetText(L["CHOOSE_SPEC"])

    ui.specButtons = {}
    local specWidth = (INNER - 12) / 3
    for i = 1, 3 do
        local b = FlatButton(page, specWidth, 28)
        if i == 1 then
            b:SetPoint("TOPLEFT", ui.specLabel, "BOTTOMLEFT", -2, -6)
        else
            b:SetPoint("LEFT", ui.specButtons[i - 1], "RIGHT", 6, 0)
        end
        b:SetScript("OnClick", function(self)
            ui.chooseSpec = self.spec
            ns.Refresh()
        end)
        ui.specButtons[i] = b
    end

    ui.buildLabel = Text(page, "GameFontNormalSmall", C.gold)
    ui.buildLabel:SetPoint("TOPLEFT", ui.specButtons[1], "BOTTOMLEFT", 2, -16)
    ui.buildLabel:SetText(L["CHOOSE_BUILD"])

    ui.buildButtons = {}
    for i = 1, MAX_BUILDS do
        local b = FlatButton(page, INNER, 30)
        b.label:ClearAllPoints()
        b.label:SetPoint("LEFT", 12, 0)
        b.tag = Text(b, "GameFontHighlightSmall", C.muted)
        b.tag:SetPoint("RIGHT", -12, 0)
        b.tag:SetJustifyH("RIGHT")
        if i == 1 then
            b:SetPoint("TOPLEFT", ui.buildLabel, "BOTTOMLEFT", -2, -6)
        else
            b:SetPoint("TOPLEFT", ui.buildButtons[i - 1], "BOTTOMLEFT", 0, -6)
        end
        b:SetScript("OnClick", function(self)
            ns.SelectBuild(self.index)
        end)
        ui.buildButtons[i] = b
    end
end

local function RefreshChoosePage()
    local classFile = ns.GetPlayerClass()
    local info = ns.CLASSES[classFile]
    if not info or not ns.BUILDS[classFile] then
        ui.chooseMessage:SetText(L["NO_CLASS"])
        ui.chooseMessage:Show()
        ui.specLabel:Hide()
        ui.buildLabel:Hide()
        for _, b in ipairs(ui.specButtons) do b:Hide() end
        for _, b in ipairs(ui.buildButtons) do b:Hide() end
        return
    end
    ui.chooseMessage:Hide()
    ui.specLabel:Show()
    ui.buildLabel:Show()

    local selected = ns.GetSelectedBuild()
    if not ui.chooseSpec or not info.en[ui.chooseSpec] then
        ui.chooseSpec = selected and selected.spec or info.specs[1]
    end

    for i, b in ipairs(ui.specButtons) do
        local spec = info.specs[i]
        b.spec = spec
        b.label:SetText(ns.SpecName(classFile, spec))
        SetSelected(b, spec == ui.chooseSpec)
        b:Show()
    end

    local list = ns.BuildsForSpec(classFile, ui.chooseSpec)
    for i, b in ipairs(ui.buildButtons) do
        local entry = list[i]
        if entry then
            b.index = entry.index
            b.label:SetText(ns.BuildName(entry.build))
            local isSelected = ns.charDB.buildIndex == entry.index
            SetSelected(b, isSelected)
            if isSelected then
                b.tag:SetText(L["SELECTED"])
                b.tag:SetTextColor(unpack(C.gold))
            else
                b.tag:SetText(entry.build.auto and L["AUTO_TAG"] or "")
                b.tag:SetTextColor(unpack(C.muted))
            end
            b:Show()
        else
            b:Hide()
        end
    end
end

----------------------------------------------------------------------
-- Level-up popup
----------------------------------------------------------------------

local function BuildPopup()
    popup = CreateFrame("Button", "TalentPathPopup", UIParent, "BackdropTemplate")
    popup:SetSize(360, 84)
    popup:SetPoint("TOP", UIParent, "TOP", 0, -140)
    popup:SetFrameStrata("HIGH")
    Paint(popup, C.bg, C.gold)
    popup:Hide()

    popup.title = Text(popup, "GameFontNormal", C.gold)
    popup.title:SetPoint("TOPLEFT", 12, -10)
    popup.icon = Icon(popup, 36)
    popup.icon:SetPoint("TOPLEFT", 12, -30)
    popup.name = Text(popup, "GameFontHighlightLarge", C.text)
    popup.name:SetPoint("TOPLEFT", popup.icon, "TOPRIGHT", 10, -1)
    popup.name:SetPoint("RIGHT", popup, "RIGHT", -12, 0)
    popup.detail = Text(popup, "GameFontHighlightSmall", C.muted)
    popup.detail:SetPoint("BOTTOMLEFT", popup.icon, "BOTTOMRIGHT", 10, 1)
    popup.hint = Text(popup, "GameFontDisableSmall", C.muted)
    popup.hint:SetPoint("BOTTOMRIGHT", -10, 6)
    popup.hint:SetText(L["POPUP_HINT"])

    local close = CreateFrame("Button", nil, popup, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    close:SetScale(0.8)

    popup:SetScript("OnClick", function(self)
        self:Hide()
        ns.ShowWindow("path")
    end)
    popup:SetScript("OnEnter", SpellTooltip)
    popup:SetScript("OnLeave", HideTooltip)
end

function ns.ShowPopup(level, pick, classFile)
    if not popup then
        BuildPopup()
    end
    popup.title:SetText(string.format(L["POPUP_TITLE"], level))
    popup.icon.texture:SetTexture(ns.GetSpellIcon(pick.spell) or QUESTION)
    popup.name:SetText(ns.GetSpellName(pick.spell))
    popup.detail:SetText(string.format(L["RANK"], pick.rank) .. "  ·  " ..
        string.format(L["TREE"], ns.TreeName(classFile, pick.tree)))
    popup.spell = pick.spell
    popup:Show()

    -- Hide after 15 s, unless a newer reminder replaced this one.
    popupToken = popupToken + 1
    local token = popupToken
    C_Timer.After(15, function()
        if popupToken == token then
            popup:Hide()
        end
    end)
end

----------------------------------------------------------------------
-- Public functions
----------------------------------------------------------------------

function ns.CreateUI()
    if frame then
        return
    end
    BuildShell()
    BuildPathPage()
    BuildChoosePage()
    RestorePosition()
end

function ns.SelectTab(key)
    ns.db.tab = key
    for tabKey, tab in pairs(ui.tabs) do
        local on = tabKey == key
        SetSelected(tab, on)
        ui.pages[tabKey]:SetShown(on)
    end
    ns.Refresh()
end

-- The game's talent window sits on a higher layer than ordinary windows:
-- while it is open, Talent Path moves up one layer so it opens on top.
function ns.UpdateWindowLayer()
    if not frame then
        return
    end
    local talents = PlayerSpellsFrame
    if talents and talents:IsShown() then
        frame:SetFrameStrata("DIALOG")
    else
        frame:SetFrameStrata("MEDIUM")
    end
    frame:Raise()
end

function ns.ShowWindow(tab)
    ns.CreateUI()
    ns.db.shown = true
    ns.UpdateWindowLayer()
    frame:Show()
    local key = tab or ns.db.tab or "path"
    -- With no build chosen yet, start on the build picker.
    if not tab and not ns.GetSelectedBuild() then
        key = "choose"
    end
    ns.SelectTab(key)
end

function ns.HideWindow()
    if frame then
        frame:Hide()
    end
    ns.db.shown = false
end

function ns.ToggleWindow()
    if frame and frame:IsShown() then
        ns.HideWindow()
    else
        ns.ShowWindow()
    end
end

function ns.Refresh()
    if not frame or not frame:IsShown() then
        return
    end
    if ns.db.tab == "choose" then
        RefreshChoosePage()
    else
        RefreshPathPage()
    end
end
