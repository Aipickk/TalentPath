local _, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- Look and layout
----------------------------------------------------------------------

local WIDTH, HEIGHT = 400, 600
local PAD = 14
local INNER = WIDTH - PAD * 2
local ROW_HEIGHT = 24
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

local SHAPES = "Interface\\AddOns\\TalentPath\\Media\\Shapes\\"
local RAIL = 64
local MAIN_LEFT = RAIL + 12
local MAIN_WIDTH = WIDTH - MAIN_LEFT - PAD
local HEADER = 58
local FOOTER = 54
local NODE_X = 10

local function Shape(parent, name, size, color, layer, sub)
    local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
    t:SetTexture(SHAPES .. name)
    t:SetSize(size, size)
    t:SetVertexColor(unpack(color))
    return t
end

local function Fill(parent, color, layer)
    local t = parent:CreateTexture(nil, layer or "BACKGROUND")
    t:SetColorTexture(unpack(color))
    return t
end

local function Centered(t)
    t:SetJustifyH("CENTER")
    return t
end

----------------------------------------------------------------------
-- Window shell: banner header, a column of pennant tabs on the left,
-- the points bar along the bottom.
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

local TAB_ICONS = {
    path = "Interface\\Icons\\INV_Misc_Book_11",
    choose = "Interface\\Icons\\INV_Misc_Note_01",
}

local function RailTab(key, label)
    local b = CreateFrame("Button", nil, frame)
    b:SetSize(RAIL, 62)
    b.key = key
    b.bg = Fill(b, C.current)
    b.bg:SetAllPoints()
    b.bar = b:CreateTexture(nil, "ARTWORK")
    b.bar:SetColorTexture(unpack(C.border))
    b.bar:SetPoint("TOPLEFT")
    b.bar:SetPoint("BOTTOMLEFT")
    b.bar:SetWidth(3)
    b.icon = Icon(b, 24)
    b.icon:SetPoint("TOP", 1, -10)
    b.icon.texture:SetTexture(TAB_ICONS[key])
    b.label = Centered(Text(b, "GameFontHighlightSmall", C.muted))
    b.label:SetPoint("TOP", b.icon, "BOTTOM", 0, -5)
    b.label:SetWidth(RAIL - 4)
    b.label:SetText(label)
    b:SetScript("OnClick", function(self)
        ns.SelectTab(self.key)
    end)
    b:SetScript("OnEnter", function(self)
        if not self.selected then
            self.bg:SetColorTexture(1, 1, 1, 0.05)
            self.bg:Show()
        end
    end)
    b:SetScript("OnLeave", function(self)
        if not self.selected then
            self.bg:Hide()
        end
    end)
    return b
end

local function SetRailSelected(b, on)
    b.selected = on
    b.bg:SetColorTexture(unpack(C.current))
    b.bg:SetShown(on)
    b.bar:SetShown(on)
    b.label:SetTextColor(unpack(on and C.gold or C.muted))
    b.icon:SetAlpha(on and 1 or 0.6)
end

local function BuildShell()
    frame = CreateFrame("Frame", "TalentPathFrame", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetFrameStrata("HIGH")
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

    -- Banner header: crest, title and the chosen build.
    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT")
    header:SetHeight(HEADER)
    local line = header:CreateTexture(nil, "ARTWORK")
    line:SetPoint("BOTTOMLEFT", 3, 0)
    line:SetPoint("BOTTOMRIGHT", -3, 0)
    line:SetHeight(1)
    line:SetColorTexture(unpack(C.border))

    local crest = header:CreateTexture(nil, "ARTWORK")
    crest:SetSize(38, 38)
    crest:SetPoint("LEFT", 14, -2)
    crest:SetTexture(LOGO)

    local title = Text(header, "GameFontNormalLarge", C.gold)
    title:SetPoint("TOPLEFT", crest, "TOPRIGHT", 10, -3)
    title:SetText(L["TITLE"])
    ui.headerSub = Text(header, "GameFontHighlightSmall", C.muted)
    ui.headerSub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    ui.headerSub:SetPoint("RIGHT", header, "RIGHT", -34, 0)
    ui.headerSub:SetText(L["SUBTITLE"])

    local close = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, -4)
    close:SetScript("OnClick", function()
        ns.HideWindow()
    end)

    -- Pennant column.
    local rail = CreateFrame("Frame", nil, frame)
    rail:SetPoint("TOPLEFT", 3, -HEADER)
    rail:SetPoint("BOTTOMLEFT", 3, FOOTER)
    rail:SetWidth(RAIL)
    local railBg = Fill(rail, { 0, 0, 0, 0.32 })
    railBg:SetAllPoints()
    local railLine = rail:CreateTexture(nil, "ARTWORK")
    railLine:SetColorTexture(unpack(C.cardBorder))
    railLine:SetPoint("TOPRIGHT")
    railLine:SetPoint("BOTTOMRIGHT")
    railLine:SetWidth(1)

    ui.tabs = {}
    ui.tabs.path = RailTab("path", L["RAIL_PATH"])
    ui.tabs.path:SetPoint("TOPLEFT", rail, "TOPLEFT", 0, -10)
    ui.tabs.choose = RailTab("choose", L["RAIL_CHOOSE"])
    ui.tabs.choose:SetPoint("TOPLEFT", ui.tabs.path, "BOTTOMLEFT", 0, -2)

    ui.pages = {}
    for _, key in ipairs({ "path", "choose" }) do
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", frame, "TOPLEFT", MAIN_LEFT, -HEADER - 12)
        page:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -PAD, FOOTER + 4)
        ui.pages[key] = page
    end

    -- Points bar along the bottom.
    local footer = CreateFrame("Frame", nil, frame)
    footer:SetPoint("BOTTOMLEFT", 3, 3)
    footer:SetPoint("BOTTOMRIGHT", -3, 3)
    footer:SetHeight(FOOTER - 3)
    footer:EnableMouse(true)
    footer:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L["CREDIT"], 1, 1, 1, true)
        GameTooltip:Show()
    end)
    footer:SetScript("OnLeave", HideTooltip)
    local fLine = footer:CreateTexture(nil, "ARTWORK")
    fLine:SetColorTexture(unpack(C.cardBorder))
    fLine:SetPoint("TOPLEFT")
    fLine:SetPoint("TOPRIGHT")
    fLine:SetHeight(1)
    ui.pointsLabel = Text(footer, "GameFontHighlightSmall", C.muted)
    ui.pointsLabel:SetPoint("TOPLEFT", 22, -12)
    ui.pointsLabel:SetText(L["POINTS"])
    ui.pointsValue = Text(footer, "GameFontHighlightSmall", C.text)
    ui.pointsValue:SetPoint("TOPRIGHT", -24, -12)
    ui.pointsValue:SetJustifyH("RIGHT")
    local track = Fill(footer, { 0, 0, 0, 0.55 }, "ARTWORK")
    track:SetPoint("LEFT", ui.pointsLabel, "RIGHT", 10, 0)
    track:SetPoint("RIGHT", ui.pointsValue, "LEFT", -10, 0)
    track:SetHeight(4)
    ui.pointsTrack = track
    ui.pointsFill = footer:CreateTexture(nil, "OVERLAY")
    ui.pointsFill:SetColorTexture(unpack(C.border))
    ui.pointsFill:SetPoint("TOPLEFT", track, "TOPLEFT")
    ui.pointsFill:SetPoint("BOTTOMLEFT", track, "BOTTOMLEFT")
end

local function RefreshFooter()
    local level = ns.PlayerLevel() or 1
    local spent = math.max(0, math.min(ns.TOTAL_POINTS, level - ns.FIRST_TALENT_LEVEL + 1))
    ui.pointsValue:SetText(spent .. " / " .. ns.TOTAL_POINTS)
    local width = ui.pointsTrack:GetWidth() or 0
    if width <= 0 then
        width = 200
    end
    ui.pointsFill:SetWidth(math.max(0.001, width * spent / ns.TOTAL_POINTS))
    ui.pointsFill:SetShown(spent > 0)
end

----------------------------------------------------------------------
-- "My build" page: the next talent in a medallion, then the march of
-- levels along a line.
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

local function MarchRow(parent, width)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, ROW_HEIGHT)
    row:EnableMouse(true)

    row.bg = row:CreateTexture(nil, "BACKGROUND")
    row.bg:SetPoint("TOPLEFT", NODE_X + 10, 0)
    row.bg:SetPoint("BOTTOMRIGHT")
    row.bg:SetColorTexture(1, 1, 1, 0.05)
    row.bg:Hide()

    row.past = Shape(row, "Disc", 10, C.border)
    row.past:SetPoint("CENTER", row, "LEFT", NODE_X, 0)
    row.now = Shape(row, "Ring", 18, C.accent, "ARTWORK", 2)
    row.now:SetPoint("CENTER", row, "LEFT", NODE_X, 0)
    row.nowCore = Shape(row, "Disc", 12, C.bg, "ARTWORK", 1)
    row.nowCore:SetPoint("CENTER", row, "LEFT", NODE_X, 0)
    row.future = Shape(row, "RingThin", 11, C.cardBorder, "ARTWORK", 1)
    row.future:SetPoint("CENTER", row, "LEFT", NODE_X, 0)
    row.futureCore = Shape(row, "Disc", 8, C.bg)
    row.futureCore:SetPoint("CENTER", row, "LEFT", NODE_X, 0)

    row.rank = Text(row, "GameFontHighlightSmall", C.muted)
    row.rank:SetPoint("RIGHT", -8, 0)
    row.rank:SetJustifyH("RIGHT")
    row.name = Text(row, "GameFontHighlight", C.text)
    row.name:SetPoint("LEFT", NODE_X + 14, 0)
    row.name:SetPoint("RIGHT", row.rank, "LEFT", -8, 0)

    row:SetScript("OnEnter", function(self)
        self.bg:Show()
        SpellTooltip(self)
    end)
    row:SetScript("OnLeave", function(self)
        self.bg:Hide()
        HideTooltip()
    end)
    return row
end

local function SetNode(row, state)
    row.past:SetShown(state == "past")
    row.now:SetShown(state == "now")
    row.nowCore:SetShown(state == "now")
    row.future:SetShown(state == "future")
    row.futureCore:SetShown(state == "future")
end

local function BuildPathPage()
    local page = ui.pages.path

    ui.message = Text(page, "GameFontHighlight", C.text, MAIN_WIDTH - 8)
    ui.message:SetPoint("TOPLEFT", 4, -4)

    -- Medallion.
    ui.nextLabel = Centered(Text(page, "GameFontHighlightSmall", C.muted))
    ui.nextLabel:SetPoint("TOP", 0, -2)
    ui.nextLabel:SetWidth(MAIN_WIDTH)

    local medal = CreateFrame("Frame", nil, page)
    medal:SetSize(80, 80)
    medal:SetPoint("TOP", ui.nextLabel, "BOTTOM", 0, -10)
    medal:EnableMouse(true)
    medal:SetScript("OnEnter", SpellTooltip)
    medal:SetScript("OnLeave", HideTooltip)
    ui.medal = medal
    local glow = Shape(medal, "Glow", 128, { C.accent[1], C.accent[2], C.accent[3], 0.35 }, "BACKGROUND")
    glow:SetPoint("CENTER")
    local base = Shape(medal, "Disc", 76, C.bg, "BORDER")
    base:SetPoint("CENTER")
    ui.medalIcon = medal:CreateTexture(nil, "ARTWORK")
    ui.medalIcon:SetSize(58, 58)
    ui.medalIcon:SetPoint("CENTER")
    if ui.medalIcon.SetMask then
        ui.medalIcon:SetMask("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    else
        ui.medalIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    local ring = Shape(medal, "Ring", 80, C.border, "OVERLAY")
    ring:SetPoint("CENTER")
    local outer = Shape(medal, "RingThin", 90, C.cardBorder, "BORDER", -1)
    outer:SetPoint("CENTER")

    ui.nextName = Centered(Text(page, "GameFontHighlightLarge", C.gold))
    ui.nextName:SetPoint("TOP", medal, "BOTTOM", 0, -10)
    ui.nextName:SetWidth(MAIN_WIDTH)
    ui.nextDetail = Centered(Text(page, "GameFontHighlightSmall", C.muted))
    ui.nextDetail:SetPoint("TOP", ui.nextName, "BOTTOM", 0, -5)
    ui.nextDetail:SetWidth(MAIN_WIDTH)

    ui.done = Centered(Text(page, "GameFontHighlight", C.text, MAIN_WIDTH - 20))
    ui.done:SetPoint("TOP", medal, "BOTTOM", 0, -10)

    ui.autoNote = Centered(Text(page, "GameFontHighlightSmall", C.muted, MAIN_WIDTH - 12))

    -- The march of levels.
    local march = CreateFrame("Frame", nil, page)
    march:SetPoint("BOTTOMRIGHT", 0, 0)
    ui.march = march

    local scroll = CreateFrame("ScrollFrame", nil, march)
    scroll:SetPoint("TOPLEFT", 0, 0)
    scroll:SetPoint("BOTTOMRIGHT", -8, 0)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        ScrollTo(self:GetVerticalScroll() - delta * ROW_HEIGHT * 3)
    end)
    ui.scroll = scroll

    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(MAIN_WIDTH - 10, ns.TOTAL_POINTS * ROW_HEIGHT)
    scroll:SetScrollChild(child)
    ui.scrollChild = child

    local spine = child:CreateTexture(nil, "BACKGROUND")
    spine:SetColorTexture(unpack(C.cardBorder))
    spine:SetWidth(2)
    spine:SetPoint("TOP", child, "TOPLEFT", NODE_X, -ROW_HEIGHT / 2)
    spine:SetPoint("BOTTOM", child, "BOTTOMLEFT", NODE_X, ROW_HEIGHT / 2)
    ui.spineDone = child:CreateTexture(nil, "BACKGROUND", nil, 1)
    ui.spineDone:SetColorTexture(unpack(C.border))
    ui.spineDone:SetWidth(2)
    ui.spineDone:SetPoint("TOP", child, "TOPLEFT", NODE_X, -ROW_HEIGHT / 2)

    ui.thumb = march:CreateTexture(nil, "OVERLAY")
    ui.thumb:SetWidth(3)
    ui.thumb:SetColorTexture(unpack(C.accent))

    ui.rows = {}
    for i = 1, ns.TOTAL_POINTS do
        local row = MarchRow(child, MAIN_WIDTH - 10)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
        ui.rows[i] = row
    end
end

local function RefreshPathPage()
    local build, classFile = ns.GetSelectedBuild()
    local hasData = ns.BUILDS[classFile] ~= nil
    local medalParts = { ui.nextLabel, ui.medal, ui.nextName, ui.nextDetail }

    if not build then
        ui.headerSub:SetText(L["SUBTITLE"])
        ui.message:SetText(hasData and L["NO_BUILD"] or L["NO_CLASS"])
        ui.message:Show()
        for _, w in ipairs(medalParts) do w:Hide() end
        for _, w in ipairs({ ui.done, ui.autoNote, ui.march }) do w:Hide() end
        return
    end
    ui.message:Hide()
    ui.headerSub:SetText(string.format(L["BUILD_LINE"], ns.SpecName(classFile, build.spec), ns.BuildName(build)))

    local level = ns.PlayerLevel()
    local nextLevel = ns.NextLevel(level)
    local pick = nextLevel and ns.PickForLevel(build, nextLevel)

    ui.medal:Show()
    local below
    if pick then
        ui.done:Hide()
        ui.nextLabel:SetText(string.format(L["NEXT_TAG"], nextLevel))
        ui.medalIcon:SetTexture(ns.GetSpellIcon(pick.spell) or QUESTION)
        ui.nextName:SetText(ns.GetSpellName(pick.spell))
        ui.nextDetail:SetText(string.format(L["TREE"], ns.TreeName(classFile, pick.tree)) .. "  ·  " ..
            string.format(L["RANK"], pick.rank))
        ui.medal.spell = pick.spell
        for _, w in ipairs(medalParts) do w:Show() end
        below = ui.nextDetail
    else
        ui.nextLabel:SetText(L["BUILD_DONE_TAG"])
        ui.nextLabel:Show()
        ui.medalIcon:SetTexture(LOGO)
        ui.medal.spell = nil
        ui.nextName:Hide()
        ui.nextDetail:Hide()
        ui.done:SetText(L["DONE"])
        ui.done:Show()
        below = ui.done
    end

    if build.auto then
        ui.autoNote:SetText(L["AUTO_NOTE"])
        ui.autoNote:ClearAllPoints()
        ui.autoNote:SetPoint("TOP", below, "BOTTOM", 0, -6)
        ui.autoNote:Show()
        below = ui.autoNote
    else
        ui.autoNote:Hide()
    end
    ui.march:ClearAllPoints()
    ui.march:SetPoint("TOP", below, "BOTTOM", 0, -12)
    ui.march:SetPoint("LEFT", ui.pages.path, "LEFT", 0, 0)
    ui.march:SetPoint("BOTTOMRIGHT", ui.pages.path, "BOTTOMRIGHT", 0, 0)
    ui.march:Show()

    local picks = ns.GetPicks(build)
    local currentIndex = nextLevel and (nextLevel - ns.FIRST_TALENT_LEVEL + 1) or (ns.TOTAL_POINTS + 1)
    for i, row in ipairs(ui.rows) do
        local p = picks[i]
        if p then
            row.name:SetText((ns.FIRST_TALENT_LEVEL + i - 1) .. "  ·  " .. ns.GetSpellName(p.spell))
            row.rank:SetText(string.format(L["RANK"], p.rank))
            row.spell = p.spell
            local state = (i < currentIndex and "past") or (i == currentIndex and "now") or "future"
            SetNode(row, state)
            row:SetAlpha(state == "past" and 0.55 or 1)
            row.name:SetTextColor(unpack(state == "now" and C.gold or C.text))
            row:Show()
        else
            row:Hide()
        end
    end
    local doneRows = math.min(currentIndex, ns.TOTAL_POINTS) - 1
    ui.spineDone:SetHeight(math.max(0.001, doneRows * ROW_HEIGHT))
    ui.spineDone:SetShown(doneRows > 0)

    -- Keep the next point in view, a few rows from the top. Sizes are only
    -- final after layout, so scroll again on the next frame.
    local target = (currentIndex - 3) * ROW_HEIGHT
    ScrollTo(target)
    C_Timer.After(0, function()
        ScrollTo(target)
    end)
end

----------------------------------------------------------------------
-- "Choose a build" page: specializations as pennants, builds as stops
-- on a line, the chosen one filled in.
----------------------------------------------------------------------

local MAX_BUILDS = 10

local function Pennant(parent, width)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 34)
    b.bg = Fill(b, C.tabOff)
    b.bg:SetAllPoints()
    b.bar = b:CreateTexture(nil, "ARTWORK")
    b.bar:SetColorTexture(unpack(C.border))
    b.bar:SetPoint("BOTTOMLEFT")
    b.bar:SetPoint("BOTTOMRIGHT")
    b.bar:SetHeight(3)
    b.label = Centered(Text(b, "GameFontNormalSmall", C.muted))
    b.label:SetPoint("CENTER", 0, 1)
    b.label:SetWidth(width - 6)
    -- Long names ("Beast Mastery") go on two lines instead of being cut.
    b.label:SetWordWrap(true)
    b.label:SetMaxLines(2)
    b:SetScript("OnEnter", function(self) if not self.selected then self.bg:SetColorTexture(1, 1, 1, 0.06) end end)
    b:SetScript("OnLeave", function(self) if not self.selected then self.bg:SetColorTexture(unpack(C.tabOff)) end end)
    return b
end

local function SetPennant(b, on)
    b.selected = on
    b.bg:SetColorTexture(unpack(on and C.tabOn or C.tabOff))
    b.bar:SetShown(on)
    b.label:SetTextColor(unpack(on and C.gold or C.muted))
end

local function BuildStop(parent, width)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 36)
    b.hover = Fill(b, { 1, 1, 1, 0.05 })
    b.hover:SetPoint("TOPLEFT", NODE_X + 10, 0)
    b.hover:SetPoint("BOTTOMRIGHT")
    b.hover:Hide()
    b.ring = Shape(b, "RingThin", 14, C.border, "ARTWORK", 1)
    b.ring:SetPoint("CENTER", b, "LEFT", NODE_X, 0)
    b.dot = Shape(b, "Disc", 8, C.accent, "ARTWORK", 2)
    b.dot:SetPoint("CENTER", b, "LEFT", NODE_X, 0)
    b.label = Text(b, "GameFontHighlight", C.text)
    b.label:SetPoint("TOPLEFT", NODE_X + 16, -5)
    b.label:SetPoint("RIGHT", -8, 0)
    b.tag = Text(b, "GameFontHighlightSmall", C.muted)
    b.tag:SetPoint("TOPLEFT", b.label, "BOTTOMLEFT", 0, -2)
    b.tag:SetPoint("RIGHT", -8, 0)
    b:SetScript("OnEnter", function(self)
        self.hover:Show()
        local build = self.build
        if not build then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(ns.BuildName(build), C.gold[1], C.gold[2], C.gold[3], 1, true)
        if build.best then
            GameTooltip:AddLine(L["BEST_BUILD_TIP"], C.accent[1], C.accent[2], C.accent[3], true)
        end
        local note = ns.BuildNote(build)
        if note then
            GameTooltip:AddLine(note, 1, 1, 1, true)
        end
        GameTooltip:AddLine(string.format(L["SPLIT_TIP"], ns.BuildSplitText(self.classFile, build)),
            C.muted[1], C.muted[2], C.muted[3], true)
        if build.auto then
            GameTooltip:AddLine(L["AUTO_NOTE"], C.muted[1], C.muted[2], C.muted[3], true)
        end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self)
        self.hover:Hide()
        GameTooltip:Hide()
    end)
    return b
end

-- Best race helpers (Data/Races.lua). Race names come from the game
-- when it can give them, so they match the player's language.
function ns.PlayerFaction()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    return faction == "Alliance" and "Alliance" or "Horde"
end

function ns.RaceName(id)
    if C_CreatureInfo and C_CreatureInfo.GetRaceInfo then
        local ok, info = pcall(C_CreatureInfo.GetRaceInfo, id)
        if ok and type(info) == "table" and info.raceName and info.raceName ~= "" then
            return info.raceName
        end
    end
    local names = ns.RACE_NAMES and ns.RACE_NAMES[id]
    if names then
        return ns.LANG == "fr" and names.fr or names.en
    end
    return tostring(id)
end

function ns.RaceListText(list, max)
    if not list or #list == 0 then
        return L["RACE_NONE"]
    end
    local names = {}
    for i, id in ipairs(list) do
        if max and i > max then
            names[#names + 1] = "..."
            break
        end
        names[#names + 1] = ns.RaceName(id)
    end
    return table.concat(names, ", ")
end

local function BuildChoosePage()
    local page = ui.pages.choose

    ui.chooseMessage = Text(page, "GameFontHighlight", C.text, MAIN_WIDTH - 8)
    ui.chooseMessage:SetPoint("TOPLEFT", 4, -4)

    ui.specLabel = Text(page, "GameFontNormalSmall", C.gold)
    ui.specLabel:SetPoint("TOPLEFT", 2, -2)
    ui.specLabel:SetText(L["CHOOSE_SPEC"])

    ui.specButtons = {}
    local specWidth = (MAIN_WIDTH - 8) / 3
    for i = 1, 3 do
        local b = Pennant(page, specWidth)
        if i == 1 then
            b:SetPoint("TOPLEFT", ui.specLabel, "BOTTOMLEFT", -2, -8)
        else
            b:SetPoint("LEFT", ui.specButtons[i - 1], "RIGHT", 4, 0)
        end
        b:SetScript("OnClick", function(self)
            ui.chooseSpec = self.spec
            ns.Refresh()
        end)
        ui.specButtons[i] = b
    end

    ui.buildLabel = Text(page, "GameFontNormalSmall", C.gold)
    ui.buildLabel:SetPoint("TOPLEFT", ui.specButtons[1], "BOTTOMLEFT", 2, -18)
    ui.buildLabel:SetText(L["CHOOSE_BUILD"])

    ui.buildSpine = page:CreateTexture(nil, "BACKGROUND")
    ui.buildSpine:SetColorTexture(unpack(C.cardBorder))
    ui.buildSpine:SetWidth(2)

    ui.buildButtons = {}
    for i = 1, MAX_BUILDS do
        local b = BuildStop(page, MAIN_WIDTH)
        if i == 1 then
            b:SetPoint("TOPLEFT", ui.buildLabel, "BOTTOMLEFT", -2, -8)
        else
            b:SetPoint("TOPLEFT", ui.buildButtons[i - 1], "BOTTOMLEFT", 0, -2)
        end
        b:SetScript("OnClick", function(self)
            ns.SelectBuild(self.index)
        end)
        ui.buildButtons[i] = b
    end

    -- Best specs of the class, along the bottom of the page.
    local best = CreateFrame("Frame", nil, page)
    best:SetPoint("BOTTOMLEFT", 0, 0)
    best:SetPoint("BOTTOMRIGHT", 0, 0)
    best:SetHeight(84)
    best.line = best:CreateTexture(nil, "ARTWORK")
    best.line:SetColorTexture(unpack(C.cardBorder))
    best.line:SetPoint("TOPLEFT", 2, 0)
    best.line:SetPoint("TOPRIGHT", -2, 0)
    best.line:SetHeight(1)
    best.title = Text(best, "GameFontNormalSmall", C.gold)
    best.title:SetPoint("TOPLEFT", 2, -8)
    best.title:SetText(L["BEST_SPECS"])
    best.pve = Text(best, "GameFontHighlightSmall", C.text, MAIN_WIDTH - 6)
    best.pve:SetPoint("TOPLEFT", best.title, "BOTTOMLEFT", 0, -5)
    best.pvp = Text(best, "GameFontHighlightSmall", C.text, MAIN_WIDTH - 6)
    best.pvp:SetPoint("TOPLEFT", best.pve, "BOTTOMLEFT", 0, -3)
    best.race = Text(best, "GameFontHighlightSmall", C.text, MAIN_WIDTH - 6)
    best.race:SetPoint("TOPLEFT", best.pvp, "BOTTOMLEFT", 0, -3)
    best:EnableMouse(true)
    best:SetScript("OnEnter", function(self)
        local data = self.data
        if not data then
            return
        end
        local fr = ns.LANG == "fr"
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["BEST_SPECS"], C.gold[1], C.gold[2], C.gold[3], 1, true)
        GameTooltip:AddLine(L["BEST_PVE_TIP"], 1, 1, 1, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(string.format(L["BEST_PVP_LINE"], ns.SpecName(self.classFile, data.pvp)),
            C.gold[1], C.gold[2], C.gold[3], true)
        GameTooltip:AddLine(fr and data.pvpFr or data.pvpEn, 1, 1, 1, true)
        GameTooltip:AddLine(L["BEST_PVP_TIP"], C.muted[1], C.muted[2], C.muted[3], true)
        local races = self.races
        if races then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine(string.format(L["BEST_RACE_TITLE"], ns.SpecName(self.classFile, self.spec)),
                C.gold[1], C.gold[2], C.gold[3], true)
            GameTooltip:AddLine(string.format(L["BEST_RACE_A"], ns.RaceListText(races.A)), 1, 1, 1, true)
            GameTooltip:AddLine(string.format(L["BEST_RACE_H"], ns.RaceListText(races.H)), 1, 1, 1, true)
            GameTooltip:AddLine(fr and races.fr or races.en, 1, 1, 1, true)
            GameTooltip:AddLine(L["BEST_RACE_TIP"], C.muted[1], C.muted[2], C.muted[3], true)
        end
        GameTooltip:Show()
    end)
    best:SetScript("OnLeave", HideTooltip)
    ui.bestSpecs = best
end

local function RefreshChoosePage()
    local classFile = ns.GetPlayerClass()
    local info = ns.CLASSES[classFile]
    if not info or not ns.BUILDS[classFile] then
        ui.chooseMessage:SetText(L["NO_CLASS"])
        ui.chooseMessage:Show()
        ui.bestSpecs:Hide()
        ui.specLabel:Hide()
        ui.buildLabel:Hide()
        ui.buildSpine:Hide()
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
        SetPennant(b, spec == ui.chooseSpec)
        b:Show()
    end

    local list = ns.BuildsForSpec(classFile, ui.chooseSpec)
    -- Up to 8 builds use full-height rows; more builds get tighter rows so
    -- the list never runs under the "Best specs" box.
    -- (the box grew by one line in 1.8.0 for the best race).
    local rowHeight = #list > 8 and 30 or (#list > 6 and 32 or 36)
    local last
    for i, b in ipairs(ui.buildButtons) do
        local entry = list[i]
        b:SetHeight(rowHeight)
        if entry then
            local build = entry.build
            b.index = entry.index
            b.build = build
            b.classFile = classFile
            local name = ns.BuildName(build)
            if build.best then
                name = name .. "  |cff66a3fa" .. L["BEST_BUILD"] .. "|r"
            end
            b.label:SetText(name)
            local isSelected = ns.charDB.buildIndex == entry.index
            b.dot:SetShown(isSelected)
            b.label:SetTextColor(unpack(isSelected and C.gold or C.text))
            -- Second line: points per tree, then what the build is for.
            local parts = { ns.BuildSplitText(classFile, build) }
            if isSelected then
                table.insert(parts, 1, L["SELECTED"])
            end
            local note = ns.BuildNote(build)
            if note then
                parts[#parts + 1] = note
            elseif build.auto then
                parts[#parts + 1] = L["AUTO_TAG"]
            end
            b.tag:SetText(table.concat(parts, "  ·  "))
            b.tag:SetTextColor(unpack(isSelected and C.accent or C.muted))
            b:Show()
            last = b
        else
            b:Hide()
        end
    end
    local best = ns.BEST_SPECS[classFile]
    if best then
        local fr = ns.LANG == "fr"
        ui.bestSpecs.data = best
        ui.bestSpecs.classFile = classFile
        ui.bestSpecs.pve:SetText(string.format(L["BEST_PVE"], fr and best.pveFr or best.pveEn))
        ui.bestSpecs.pvp:SetText(string.format(L["BEST_PVP"], ns.SpecName(classFile, best.pvp)))
        local races = ns.BEST_RACES and ns.BEST_RACES[classFile] and ns.BEST_RACES[classFile][ui.chooseSpec]
        ui.bestSpecs.races = races
        ui.bestSpecs.spec = ui.chooseSpec
        if races then
            local picks = ns.PlayerFaction() == "Alliance" and races.A or races.H
            local text = string.format(L["BEST_RACE"],
                #picks > 0 and ns.RaceListText(picks, 2) or L["RACE_NONE_SHORT"])
            local _, _, raceID = UnitRace("player")
            for _, id in ipairs(picks) do
                if id == raceID then
                    text = text .. "  |cff66a3fa" .. L["RACE_YOURS"] .. "|r"
                    break
                end
            end
            ui.bestSpecs.race:SetText(text)
            ui.bestSpecs.race:Show()
        else
            ui.bestSpecs.race:Hide()
        end
        ui.bestSpecs:Show()
    else
        ui.bestSpecs:Hide()
    end

    ui.buildSpine:ClearAllPoints()
    if last then
        ui.buildSpine:SetPoint("TOP", ui.buildButtons[1], "LEFT", NODE_X, 0)
        ui.buildSpine:SetPoint("BOTTOM", last, "LEFT", NODE_X, 0)
        ui.buildSpine:Show()
    else
        ui.buildSpine:Hide()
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
        SetRailSelected(tab, on)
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
        frame:SetFrameStrata("HIGH")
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
    RefreshFooter()
    if ns.db.tab == "choose" then
        RefreshChoosePage()
    else
        RefreshPathPage()
    end
end
