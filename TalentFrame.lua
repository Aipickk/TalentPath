local _, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- Highlight of the next talent in the game's talent window
--
-- Forever's talent window (PlayerSpellsFrame.TalentsFrame, from the
-- load-on-demand Blizzard_PlayerSpells addon) shows the three trees as
-- trait nodes. While it is open, the addon reads the ranks the player has
-- (points waiting to be applied included), walks the chosen build in order
-- and marks the first talent the player still lacks: a pulsing gold frame
-- when a point is free, a quiet frame otherwise. A thin bar under the
-- window says which talent it is, and the talent tooltips get a line.
----------------------------------------------------------------------

local GOLD = { 1.00, 0.82, 0.40 }
local GLOW = "Interface\\Buttons\\UI-ActionButton-Border"
local WHITE = "Interface\\Buttons\\WHITE8X8"
local TICK = 0.3

local marker, bar, ticker
local hooked = false
local state = {} -- result of the last scan, used by the tooltip line

local function Enabled()
    return ns.db and ns.db.highlight ~= false
end

local function TalentsFrame()
    return PlayerSpellsFrame and PlayerSpellsFrame.TalentsFrame
end

local function SpellName(spellID)
    if not spellID or spellID == 0 then
        return nil
    end
    if C_Spell and C_Spell.GetSpellName then
        return C_Spell.GetSpellName(spellID)
    elseif GetSpellInfo then
        return (GetSpellInfo(spellID))
    end
end

-- Every spell a button stands for (all entries of a choice node too).
local function ButtonSpells(talentFrame, button)
    local spells = {}
    local ok, id = pcall(button.GetSpellID, button)
    if ok and id and id ~= 0 then
        spells[#spells + 1] = id
    end
    local info = button.GetNodeInfo and button:GetNodeInfo()
    if info and info.entryIDs and talentFrame.GetAndCacheEntryInfo then
        for _, entryID in ipairs(info.entryIDs) do
            local entry = talentFrame:GetAndCacheEntryInfo(entryID)
            local def = entry and entry.definitionID and talentFrame:GetAndCacheDefinitionInfo(entry.definitionID)
            if def and def.spellID and def.spellID ~= 0 then
                spells[#spells + 1] = def.spellID
            end
        end
    end
    return spells
end

-- Reads the tree as shown: spellID -> button, name -> button, ranks per button.
local function ReadTree(talentFrame)
    local bySpell, byName, nodes = {}, {}, {}
    for button in talentFrame:EnumerateAllTalentButtons() do
        local info = button.GetNodeInfo and button:GetNodeInfo()
        if info and info.isVisible ~= false and button:IsShown() then
            local node = { button = button, ranks = info.ranksPurchased or 0, max = info.maxRanks or 1 }
            nodes[#nodes + 1] = node
            for _, spell in ipairs(ButtonSpells(talentFrame, button)) do
                bySpell[spell] = node
                local name = SpellName(spell)
                if name and not byName[name] then
                    byName[name] = node
                end
            end
        end
    end
    return bySpell, byName, nodes
end

local function FindNode(bySpell, byName, spellID)
    local node = bySpell[spellID]
    if node then
        return node
    end
    local name = SpellName(spellID)
    return name and byName[name]
end

-- Works out the next talent of the build on the tree shown.
-- Returns a table: { pick, index, node, free, spent, extra, missing }
function ns.ScanTalents(talentFrame, build)
    local bySpell, byName, nodes = ReadTree(talentFrame)
    local result = { spent = 0, extra = 0, planned = {} }
    for _, node in ipairs(nodes) do
        result.spent = result.spent + node.ranks
    end

    local picks = ns.GetPicks(build)
    local need = {}
    for index, pick in ipairs(picks) do
        local node = FindNode(bySpell, byName, pick.spell)
        if not node then
            -- A talent of the build is not on the tree: never guess past it.
            if not result.pick then
                result.missing = pick
                result.index = index
                break
            end
            result.laterMissing = true
        else
            need[node] = (need[node] or 0) + 1
            result.planned[node.button] = result.planned[node.button] or { total = 0 }
            local plan = result.planned[node.button]
            plan.total = plan.total + 1
            if not result.pick and need[node] > node.ranks then
                result.pick, result.index, result.node = pick, index, node
                plan.next = index
            end
        end
    end

    -- Points spent outside the build.
    for _, node in ipairs(nodes) do
        local planned = need[node] or 0
        if node.ranks > planned then
            result.extra = result.extra + node.ranks - planned
        end
    end

    local level = ns.PlayerLevel and ns.PlayerLevel() or UnitLevel("player") or 1
    local earned = math.max(0, math.min(ns.TOTAL_POINTS, level - ns.FIRST_TALENT_LEVEL + 1))
    result.free = math.max(0, earned - result.spent)
    return result
end

----------------------------------------------------------------------
-- Marker on the talent button
----------------------------------------------------------------------

local function CreateMarker()
    marker = CreateFrame("Frame")
    marker:Hide()
    marker:EnableMouse(false)

    marker.glow = marker:CreateTexture(nil, "OVERLAY")
    marker.glow:SetTexture(GLOW)
    marker.glow:SetBlendMode("ADD")
    marker.glow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3])
    marker.glow:SetPoint("CENTER")

    marker.badgeBg = marker:CreateTexture(nil, "OVERLAY", nil, 6)
    marker.badgeBg:SetTexture(WHITE)
    marker.badgeBg:SetVertexColor(0.07, 0.08, 0.12, 0.92)
    marker.badge = marker:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    marker.badge:SetDrawLayer("OVERLAY", 7)
    marker.badge:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
    marker.badge:SetPoint("BOTTOM", marker, "TOP", 0, -6)
    marker.badgeBg:SetPoint("TOPLEFT", marker.badge, "TOPLEFT", -3, 2)
    marker.badgeBg:SetPoint("BOTTOMRIGHT", marker.badge, "BOTTOMRIGHT", 3, -2)

    local group = marker.glow:CreateAnimationGroup()
    group:SetLooping("BOUNCE")
    local fade = group:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0.35)
    fade:SetDuration(0.7)
    marker.pulse = group
end

local function ShowMarker(button, pick, free)
    if not marker then
        CreateMarker()
    end
    if marker:GetParent() ~= button then
        marker:SetParent(button)
        marker:ClearAllPoints()
        marker:SetAllPoints(button)
        marker:SetFrameLevel((button:GetFrameLevel() or 1) + 10)
    end
    local w, h = button:GetSize()
    local size = math.max(w or 40, h or 40) * 1.75
    marker.glow:SetSize(size, size)

    if free > 0 then
        marker.glow:SetAlpha(1)
        marker.badge:SetText("+1")
        if not marker.pulse:IsPlaying() then
            marker.pulse:Play()
        end
    else
        marker.pulse:Stop()
        marker.glow:SetAlpha(0.45)
        local level = ns.FIRST_TALENT_LEVEL + (marker.index or 1) - 1
        marker.badge:SetText(string.format(L["LEVEL_SHORT"], level))
    end
    marker:Show()
end

local function HideMarker()
    if marker then
        marker.pulse:Stop()
        marker:Hide()
    end
end

----------------------------------------------------------------------
-- Bar under the window
----------------------------------------------------------------------

local function CreateBar(parent)
    bar = CreateFrame("Button", nil, parent)
    bar:SetHeight(26)
    bar:SetPoint("TOPLEFT", parent, "BOTTOMLEFT", 0, -2)
    bar:SetPoint("TOPRIGHT", parent, "BOTTOMRIGHT", 0, -2)
    bar:SetFrameStrata(parent:GetFrameStrata())

    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetTexture(WHITE)
    bg:SetVertexColor(0.055, 0.065, 0.095, 0.95)
    local line = bar:CreateTexture(nil, "BORDER")
    line:SetTexture(WHITE)
    line:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.6)
    line:SetPoint("TOPLEFT")
    line:SetPoint("TOPRIGHT")
    line:SetHeight(1)

    bar.icon = bar:CreateTexture(nil, "ARTWORK")
    bar.icon:SetSize(18, 18)
    bar.icon:SetPoint("LEFT", 8, 0)
    bar.icon:SetTexture(ns.OPTIONS and ns.OPTIONS.logo)

    bar.text = bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    bar.text:SetPoint("LEFT", bar.icon, "RIGHT", 6, 0)
    bar.text:SetPoint("RIGHT", -8, 0)
    bar.text:SetJustifyH("LEFT")
    bar.text:SetWordWrap(false)

    bar:SetScript("OnClick", function()
        ns.ShowWindow("path")
    end)
    bar:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(L["TITLE"])
        if state.extra and state.extra > 0 then
            GameTooltip:AddLine(string.format(L["TF_EXTRA"], state.extra), 1, 0.45, 0.35, true)
        end
        GameTooltip:AddLine(L["TF_BAR_HINT"], 0.6, 0.65, 0.74, true)
        GameTooltip:Show()
    end)
    bar:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

local function SetBar(text)
    if not bar then
        return
    end
    if text then
        bar.text:SetText(text)
        bar:Show()
    else
        bar:Hide()
    end
end

----------------------------------------------------------------------
-- Refresh
----------------------------------------------------------------------

local function Clear()
    state = {}
    HideMarker()
    SetBar(nil)
end

function ns.RefreshTalentHighlight()
    local talentFrame = TalentsFrame()
    if not Enabled() or not talentFrame or not talentFrame:IsShown() then
        Clear()
        return
    end
    if (talentFrame.IsInspecting and talentFrame:IsInspecting())
        or (talentFrame.IsLocked and talentFrame:IsLocked()) then
        Clear()
        return
    end

    local build, classFile = ns.GetSelectedBuild()
    if not build then
        state = {}
        HideMarker()
        SetBar("|cffffd166" .. L["TITLE"] .. "|r  " .. L["TF_NO_BUILD"])
        return
    end

    local ok, result = pcall(ns.ScanTalents, talentFrame, build)
    if not ok or not result then
        Clear()
        return
    end
    state = result
    local prefix = "|cffffd166" .. L["TITLE"] .. "|r  "

    if result.missing then
        HideMarker()
        SetBar(prefix .. string.format(L["TF_MISSING"], ns.GetSpellName(result.missing.spell)))
        return
    end
    if not result.pick then
        HideMarker()
        SetBar(prefix .. L["DONE"])
        return
    end

    local pick = result.pick
    if not marker then
        CreateMarker()
    end
    marker.index = result.index
    ShowMarker(result.node.button, pick, result.free)

    local text = string.format(L["TF_NEXT"], ns.GetSpellName(pick.spell), pick.rank, result.node.max,
        ns.TreeName(classFile, pick.tree))
    if result.free > 0 then
        text = text .. "  |cff66dd88" .. string.format(L["TF_FREE"], result.free) .. "|r"
    else
        text = text .. "  |cff99a6bd" .. string.format(L["TF_AT_LEVEL"], ns.FIRST_TALENT_LEVEL + result.index - 1) .. "|r"
    end
    if result.extra > 0 then
        text = text .. "  |cffff7359" .. string.format(L["TF_EXTRA_SHORT"], result.extra) .. "|r"
    end
    SetBar(prefix .. text)
end

----------------------------------------------------------------------
-- Tooltip line on the talents of the build
----------------------------------------------------------------------

local function AddTooltipLine(_, button, tooltip)
    if not Enabled() or not state.planned or not tooltip then
        return
    end
    local plan = state.planned[button]
    if not plan then
        return
    end
    tooltip:AddLine(" ")
    if plan.next then
        tooltip:AddLine(L["TF_TIP_NEXT"], GOLD[1], GOLD[2], GOLD[3], true)
    else
        tooltip:AddLine(string.format(L["TF_TIP_PLAN"], plan.total), GOLD[1], GOLD[2], GOLD[3], true)
    end
    tooltip:Show()
end

----------------------------------------------------------------------
-- Hooks
----------------------------------------------------------------------

local function StartTicker()
    if ticker or not C_Timer or not C_Timer.NewTicker then
        return
    end
    ticker = C_Timer.NewTicker(TICK, ns.RefreshTalentHighlight)
end

local function StopTicker()
    if ticker then
        ticker:Cancel()
        ticker = nil
    end
end

local function Hook()
    local talentFrame = TalentsFrame()
    if hooked or not talentFrame or not talentFrame.EnumerateAllTalentButtons then
        return
    end
    hooked = true
    CreateBar(PlayerSpellsFrame)
    bar:Hide()
    talentFrame:HookScript("OnShow", function()
        ns.RefreshTalentHighlight()
        StartTicker()
    end)
    talentFrame:HookScript("OnHide", function()
        StopTicker()
        Clear()
    end)
    -- Talent Path's window goes back to its usual layer when the spellbook closes.
    PlayerSpellsFrame:HookScript("OnHide", function()
        if ns.UpdateWindowLayer then
            ns.UpdateWindowLayer()
        end
    end)
    if EventRegistry and EventRegistry.RegisterCallback then
        EventRegistry:RegisterCallback("TalentDisplay.TooltipCreated", AddTooltipLine, ns)
    end
    if talentFrame:IsShown() then
        ns.RefreshTalentHighlight()
        StartTicker()
    end
end

local function IsLoaded(name)
    if C_AddOns and C_AddOns.IsAddOnLoaded then
        return C_AddOns.IsAddOnLoaded(name)
    elseif IsAddOnLoaded then
        return IsAddOnLoaded(name)
    end
end

function ns.SetHighlight(on)
    ns.db.highlight = on
    ns.RefreshTalentHighlight()
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:RegisterEvent("PLAYER_LOGIN")
loader:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_LOGIN" then
        if IsLoaded("Blizzard_PlayerSpells") then
            Hook()
        end
    elseif name == "Blizzard_PlayerSpells" then
        Hook()
    end
end)
