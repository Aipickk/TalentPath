local addonName, ns = ...

----------------------------------------------------------------------
-- Look of the window: "Faction banner". Red and black for the Horde,
-- blue and gold for the Alliance, picked from the character's faction.
--
-- Window art: Media\Art-<faction> (background) and Media\Frame-<faction>
-- (border and banner band). Fonts: Cinzel and Inter (SIL Open Font
-- License, see Media\Fonts). If a font can't be loaded, the game's font
-- is kept.
----------------------------------------------------------------------

local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"

local VARIANTS = {
    Horde = {
        art = MEDIA .. "Art-Horde",
        frame = MEDIA .. "Frame-Horde",
        colors = {
            bg = { 0.122, 0.039, 0.031, 0.97 },
            border = { 0.91, 0.627, 0.251, 1.0 },
            header = { 0.541, 0.102, 0.071, 0 },
            card = { 0.541, 0.102, 0.071, 0.18 },
            cardBorder = { 0.353, 0.071, 0.047, 1.0 },
            gold = { 1.0, 0.851, 0.627, 1.0 },
            text = { 0.965, 0.902, 0.863, 1.0 },
            muted = { 0.788, 0.627, 0.565, 1.0 },
            accent = { 1.0, 0.69, 0.314, 1.0 },
            current = { 0.91, 0.627, 0.251, 0.2 },
            tabOn = { 0.478, 0.102, 0.063, 1.0 },
            tabOff = { 0.0, 0.0, 0.0, 0.3 },
        },
    },
    Alliance = {
        art = MEDIA .. "Art-Alliance",
        frame = MEDIA .. "Frame-Alliance",
        colors = {
            bg = { 0.047, 0.078, 0.188, 0.97 },
            border = { 0.91, 0.753, 0.376, 1.0 },
            header = { 0.11, 0.227, 0.478, 0 },
            card = { 0.11, 0.227, 0.478, 0.22 },
            cardBorder = { 0.133, 0.251, 0.478, 1.0 },
            gold = { 1.0, 0.902, 0.627, 1.0 },
            text = { 0.91, 0.933, 0.98, 1.0 },
            muted = { 0.627, 0.698, 0.831, 1.0 },
            accent = { 1.0, 0.816, 0.376, 1.0 },
            current = { 0.91, 0.753, 0.376, 0.2 },
            tabOn = { 0.11, 0.227, 0.478, 1.0 },
            tabOff = { 0.0, 0.0, 0.0, 0.3 },
        },
    },
}

ns.THEME = {
    name = "Faction banner",
    titleFont = MEDIA .. "Fonts\\Cinzel-Bold.ttf",
    bodyFont = MEDIA .. "Fonts\\Inter-Regular.ttf",
    titleScale = 1,
    bodyScale = 0.95,
    colors = {},
}

local textures = setmetatable({}, { __mode = "k" })

local function Faction()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    if VARIANTS[faction] then
        return faction
    end
    return "Horde"
end

-- Colours are changed in place, so the window palette that points to
-- these tables follows the faction too.
local function Apply(faction)
    local variant = VARIANTS[faction]
    local theme = ns.THEME
    theme.faction = faction
    theme.art = variant.art
    theme.frame = variant.frame
    for key, c in pairs(variant.colors) do
        local target = theme.colors[key]
        if target then
            target[1], target[2], target[3], target[4] = c[1], c[2], c[3], c[4]
        else
            theme.colors[key] = { c[1], c[2], c[3], c[4] }
        end
    end
    for texture, kind in pairs(textures) do
        texture:SetTexture(kind == "art" and variant.art or variant.frame)
    end
end

Apply(Faction())

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:SetScript("OnEvent", function()
    local faction = Faction()
    if faction ~= ns.THEME.faction then
        Apply(faction)
    end
end)

-- Game font objects that become the title font; every other one
-- becomes the body font. Sizes follow the game's font objects.
local TITLE = {
    GameFontNormalHuge = true, GameFontNormalLarge = true, GameFontHighlightLarge = true,
    GameFontNormal = true, GameFontNormalSmall = true,
}

function ns.ThemeFont(fs, template)
    if not (fs and fs.GetFont and fs.SetFont) then
        return
    end
    local _, size, flags = fs:GetFont()
    if not size then
        return
    end
    local theme = ns.THEME
    local isTitle = TITLE[template]
    local path = isTitle and theme.titleFont or theme.bodyFont
    local scale = isTitle and theme.titleScale or theme.bodyScale
    local ok, done = pcall(fs.SetFont, fs, path, math.floor(size * scale + 0.5), flags or "")
    if not ok or done == false then
        if template then
            fs:SetFontObject(template)
        end
    end
end

local decorated = setmetatable({}, { __mode = "k" })

-- Puts the window art behind the content and the border over it.
function ns.ThemeDecorate(frame)
    if not frame or decorated[frame] then
        return
    end
    decorated[frame] = true
    if frame.SetBackdropColor then
        frame:SetBackdropColor(0, 0, 0, 0)
        frame:SetBackdropBorderColor(0, 0, 0, 0)
    end
    local art = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    art:SetAllPoints()
    art:SetTexture(ns.THEME.art)
    textures[art] = "art"
    local holder = CreateFrame("Frame", nil, frame)
    holder:SetAllPoints()
    holder:SetFrameLevel((frame:GetFrameLevel() or 1) + 40)
    if holder.EnableMouse then
        holder:EnableMouse(false)
    end
    local border = holder:CreateTexture(nil, "OVERLAY")
    border:SetAllPoints()
    border:SetTexture(ns.THEME.frame)
    textures[border] = "frame"
end
