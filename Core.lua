local addonName, ns = ...
local L = ns.L

----------------------------------------------------------------------
-- Spell helpers (modern C_Spell API, with the older globals as fallback)
----------------------------------------------------------------------

function ns.GetSpellName(spellID)
    local name
    if C_Spell and C_Spell.GetSpellName then
        name = C_Spell.GetSpellName(spellID)
    elseif GetSpellInfo then
        name = GetSpellInfo(spellID)
    end
    return name or string.format(L["UNKNOWN_TALENT"], spellID)
end

function ns.GetSpellIcon(spellID)
    if C_Spell and C_Spell.GetSpellTexture then
        return C_Spell.GetSpellTexture(spellID)
    elseif GetSpellTexture then
        return GetSpellTexture(spellID)
    end
end

----------------------------------------------------------------------
-- Build data
----------------------------------------------------------------------

-- "2:24293*5,2:19159*2" -> { {tree=2, spell=24293, rank=1}, ... }
-- tree is returned 1-based. Results are cached on the build table.
function ns.GetPicks(build)
    if build.parsed then
        return build.parsed
    end
    local picks, ranks = {}, {}
    for tree, spell, count in string.gmatch(build.picks, "(%d+):(%d+)%*?(%d*)") do
        tree, spell = tonumber(tree) + 1, tonumber(spell)
        for _ = 1, tonumber(count) or 1 do
            ranks[spell] = (ranks[spell] or 0) + 1
            picks[#picks + 1] = { tree = tree, spell = spell, rank = ranks[spell] }
        end
    end
    build.parsed = picks
    return picks
end

function ns.GetPlayerClass()
    local _, classFile = UnitClass("player")
    return classFile
end

function ns.ClassInfo(classFile)
    return ns.CLASSES[classFile or ns.GetPlayerClass()]
end

-- Builds of one spec: { {index=i, build=b}, ... }, in data order unless a
-- build has a `sort` value (used to show a build added at the end of the
-- data next to the build it belongs with).
function ns.BuildsForSpec(classFile, spec)
    local list = {}
    for i, build in ipairs(ns.BUILDS[classFile] or {}) do
        if build.spec == spec then
            list[#list + 1] = { index = i, build = build, sort = build.sort or i }
        end
    end
    table.sort(list, function(a, b)
        if a.sort ~= b.sort then
            return a.sort < b.sort
        end
        return a.index < b.index
    end)
    return list
end

-- Stable name of a build, saved with its index so the choice survives
-- builds being added or moved in the data.
function ns.BuildKey(build)
    return build.spec .. "|" .. build.en
end

function ns.BuildName(build)
    return ns.LANG == "fr" and build.fr or build.en
end

-- Short description of what a build is for, or nil.
function ns.BuildNote(build)
    local note = ns.LANG == "fr" and build.noteFr or build.noteEn
    if note and note ~= "" then
        return note
    end
end

-- Points per talent tree, left to right: "32/16/3".
function ns.BuildSplitText(classFile, build)
    if not build.split then
        local counts = { 0, 0, 0 }
        for tree, rest in build.picks:gmatch("(%d):([^,]+)") do
            local times = tonumber(rest:match("%*(%d+)$")) or 1
            local i = tonumber(tree) + 1
            counts[i] = counts[i] + times
        end
        build.split = table.concat(counts, "/")
    end
    return build.split
end

function ns.SpecName(classFile, spec)
    local info = ns.CLASSES[classFile]
    return info and (ns.LANG == "fr" and info.fr[spec] or info.en[spec]) or spec
end

function ns.TreeName(classFile, tree)
    local info = ns.CLASSES[classFile]
    if not info then
        return "?"
    end
    return (ns.LANG == "fr" and info.treesFr or info.treesEn)[tree] or "?"
end

-- The build chosen on this character, or nil.
function ns.GetSelectedBuild()
    local classFile = ns.GetPlayerClass()
    local db = ns.charDB
    local index = db and db.buildIndex
    local builds = ns.BUILDS[classFile]
    if not (index and builds) then
        return nil, classFile
    end
    local key = db.buildKey
    if key and not (builds[index] and ns.BuildKey(builds[index]) == key) then
        -- The data moved: find the saved build by its name.
        for i, build in ipairs(builds) do
            if ns.BuildKey(build) == key then
                index = i
                db.buildIndex = i
                break
            end
        end
    end
    local build = builds[index]
    if build then
        db.buildKey = ns.BuildKey(build)
        return build, classFile
    end
    return nil, classFile
end

function ns.SelectBuild(index)
    ns.charDB.buildIndex = index
    local builds = ns.BUILDS[ns.GetPlayerClass()]
    ns.charDB.buildKey = builds and builds[index] and ns.BuildKey(builds[index]) or nil
    if ns.SelectTab then
        ns.SelectTab("path")
    end
end

-- Pick spent at a given level: level 10 is the 1st point, 60 the 51st.
function ns.PickForLevel(build, level)
    local index = level - ns.FIRST_TALENT_LEVEL + 1
    if index < 1 or index > ns.TOTAL_POINTS then
        return nil
    end
    return ns.GetPicks(build)[index], index
end

-- Level of the next point to spend for a character at `level`.
-- At level 32 the point of level 32 has just arrived, so it is "next".
function ns.NextLevel(level)
    if level > ns.MAX_LEVEL then
        return nil
    end
    return math.max(level, ns.FIRST_TALENT_LEVEL)
end

----------------------------------------------------------------------
-- Saved settings
----------------------------------------------------------------------

local function InitDB()
    TalentPathDB = TalentPathDB or {}
    TalentPathCharDB = TalentPathCharDB or {}
    if TalentPathDB.tab == nil then
        TalentPathDB.tab = "path"
    end
    if TalentPathDB.shown == nil then
        TalentPathDB.shown = false
    end
    if TalentPathDB.chat == nil then
        TalentPathDB.chat = true
    end
    if TalentPathDB.sound == nil then
        TalentPathDB.sound = true
    end
    if TalentPathDB.highlight == nil then
        TalentPathDB.highlight = true
    end
    if TalentPathDB.volume == nil then
        TalentPathDB.volume = 70
    end
    ns.db = TalentPathDB
    ns.charDB = TalentPathCharDB
end

----------------------------------------------------------------------
-- Level-up reminder
----------------------------------------------------------------------

function ns.Print(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd166" .. L["TITLE"] .. "|r: " .. text)
end

local SOUND_PATH = "Interface\\AddOns\\TalentPath\\Media\\Sounds\\LevelUp_%d.ogg"

-- Plays the addon's own chime at the chosen volume (0 = silent). The game
-- gives addons no volume setting, so each level is its own file.
function ns.PlayReminderSound(force)
    if not force and not ns.db.sound then
        return
    end
    local level = math.floor((ns.db.volume or 70) / 10 + 0.5) * 10
    if level <= 0 or not PlaySoundFile then
        return
    end
    pcall(PlaySoundFile, SOUND_PATH:format(math.min(100, level)), "Master")
end

function ns.RemindLevel(level)
    local build, classFile = ns.GetSelectedBuild()
    if not build then
        return
    end
    local pick = ns.PickForLevel(build, level)
    if not pick then
        return
    end
    if ns.db.chat then
        ns.Print(string.format(L["CHAT_LEVEL"], level, ns.GetSpellName(pick.spell), pick.rank,
            ns.TreeName(classFile, pick.tree)))
    end
    ns.PlayReminderSound()
    if ns.ShowPopup then
        ns.ShowPopup(level, pick, classFile)
    end
    if ns.Refresh then
        ns.Refresh()
    end
end

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")

eventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        InitDB()
    elseif event == "PLAYER_LOGIN" then
        ns.CreateUI()
        if ns.db.shown then
            ns.ShowWindow()
        end
    elseif event == "PLAYER_LEVEL_UP" then
        -- arg1 is the new level; UnitLevel can still return the old one here.
        local level = tonumber(arg1)
        if level then
            ns.currentLevel = level
            ns.RemindLevel(level)
        end
    end
end)

function ns.PlayerLevel()
    local level = UnitLevel("player") or 1
    if ns.currentLevel and ns.currentLevel > level then
        return ns.currentLevel
    end
    return level
end

----------------------------------------------------------------------
-- Slash commands and addon compartment
----------------------------------------------------------------------

SLASH_TALENTPATH1 = "/tpath"
SLASH_TALENTPATH2 = "/chemin"
SlashCmdList["TALENTPATH"] = function(msg)
    msg = strlower(strtrim(msg or ""))
    if msg == "test" then
        local level = ns.NextLevel(ns.PlayerLevel()) or ns.MAX_LEVEL
        ns.RemindLevel(math.min(level, ns.MAX_LEVEL))
    elseif msg == "sound" or msg == "son" then
        ns.db.sound = not ns.db.sound
        ns.Print(ns.db.sound and L["SOUND_ON"] or L["SOUND_OFF"])
        ns.PlayReminderSound()
    elseif msg == "glow" or msg == "surbrillance" then
        ns.SetHighlight(ns.db.highlight == false)
        ns.Print(ns.db.highlight and L["HIGHLIGHT_ON"] or L["HIGHLIGHT_OFF"])
    elseif msg == "reset" then
        ns.ResetPosition()
        if ns.ResetNewsPosition then
            ns.ResetNewsPosition()
        end
        ns.Print(L["RESET_DONE"])
    elseif msg == "minimap" or msg == "minicarte" then
        local m = ns.db.minimap or {}
        ns.SetMinimapButtonShown(m.hide == true)
    elseif msg == "news" or msg == "nouveautes" or msg == "nouveautés" then
        ns.ToggleNews()
    elseif msg == "help" or msg == "aide" or msg == "?" then
        ns.Print(L["HELP"])
    else
        ns.ToggleWindow()
    end
end

function TalentPath_OnAddonCompartmentClick()
    ns.ToggleWindow()
end
