local _, ns = ...

-- Best race of each spec, from the "Best Race" section of Wowhead's
-- WoW Forever spec overview guides (read on 11 December 2026; Frost Mage
-- read again on 16 December 2026, guide updated on 15 December).
-- In Forever, racial traits are not picked: each race has two active and
-- two passive traits of its own, so the only choice is the race itself,
-- when the character is created.
--
-- Race IDs are the third value of UnitRace: 1 Human, 2 Orc, 3 Dwarf,
-- 4 Night Elf, 5 Undead, 6 Tauren, 7 Gnome, 8 Troll, 95 High Order
-- Skyborne (Alliance), 96 Windshaper Skyborne (Horde).
-- A / H: the guide's picks for the Alliance and the Horde, best first.
-- An empty list means the guide names no best race for that faction.
-- Names are used when the game can't give them (C_CreatureInfo).

ns.RACE_NAMES = {
    [1] = { en = "Human", fr = "Humain" },
    [2] = { en = "Orc", fr = "Orc" },
    [3] = { en = "Dwarf", fr = "Nain" },
    [4] = { en = "Night Elf", fr = "Elfe de la nuit" },
    [5] = { en = "Undead", fr = "Mort-vivant" },
    [6] = { en = "Tauren", fr = "Tauren" },
    [7] = { en = "Gnome", fr = "Gnome" },
    [8] = { en = "Troll", fr = "Troll" },
    [95] = { en = "Skyborne", fr = "Éolide" },
    [96] = { en = "Skyborne", fr = "Éolide" },
}

ns.BEST_RACES = {
    WARRIOR = {
        arms = { A = { 4 }, H = { 8 },
            en = "All races are within about 1%. Skyborne are best against Elementals, Trolls against Beasts.",
            fr = "Toutes les races sont à environ 1 % près. Les Éolides sont les meilleurs contre les Élémentaires, les Trolls contre les Bêtes." },
        fury = { A = { 4, 95 }, H = { 96 },
            en = "All races are within a few %. Tauren are the weakest for Fury.",
            fr = "Toutes les races sont à quelques % près. Les Taurens sont les plus faibles en Fureur." },
        protection = { A = {}, H = {},
            en = "No clear best race: each one has its own use. Pick the one you like.",
            fr = "Pas de meilleure race nette : chacune a son utilité. Prends celle qui te plaît." },
    },
    PALADIN = {
        holy = { A = { 1 }, H = { 5 },
            en = "Human edges out Dwarf. Undead is the only Horde Paladin.",
            fr = "L'Humain passe devant le Nain. Le Mort-vivant est le seul Paladin de la Horde." },
        protection = { A = { 3 }, H = { 5 },
            en = "Dwarf is preferred, very close to Human. Undead is the only Horde Paladin.",
            fr = "Le Nain est préféré, très proche de l'Humain. Le Mort-vivant est le seul Paladin de la Horde." },
        retribution = { A = { 1 }, H = { 5 },
            en = "Human is a slight favourite over Dwarf. Undead is the only Horde Paladin.",
            fr = "L'Humain est un peu devant le Nain. Le Mort-vivant est le seul Paladin de la Horde." },
    },
    HUNTER = {
        ["beast-mastery"] = { A = { 4, 1, 3 }, H = { 2, 8, 6 },
            en = "Skyborne take the top spot against Elementals (both factions).",
            fr = "Les Éolides passent en tête contre les Élémentaires (dans les deux factions)." },
        marksmanship = { A = { 4, 1, 3 }, H = { 2, 8, 6 },
            en = "Skyborne take the top spot against Elementals (both factions).",
            fr = "Les Éolides passent en tête contre les Élémentaires (dans les deux factions)." },
        survival = { A = { 4, 1, 3 }, H = { 2, 8, 6 },
            en = "Skyborne take the top spot against Elementals (both factions).",
            fr = "Les Éolides passent en tête contre les Élémentaires (dans les deux factions)." },
    },
    ROGUE = {
        assassination = { A = { 4, 7 }, H = { 5, 96 },
            en = "Races are very close. Trolls are the best for levelling.",
            fr = "Les races sont très proches. Les Trolls sont les meilleurs pour monter de niveau." },
        combat = { A = { 4, 7 }, H = { 5, 96 },
            en = "All races are within 0.5%. Trolls are the best for levelling.",
            fr = "Toutes les races sont à 0,5 % près. Les Trolls sont les meilleurs pour monter de niveau." },
        subtlety = { A = { 4, 7, 95 }, H = { 5, 96 },
            en = "Races are very close; Humans and Dwarves fall a bit behind.",
            fr = "Les races sont très proches ; les Humains et les Nains sont un peu derrière." },
    },
    PRIEST = {
        discipline = { A = { 7 }, H = { 5 },
            en = "The choice is flexible; Gnome and Undead have the best Priest racials.",
            fr = "Le choix est libre ; le Gnome et le Mort-vivant ont les meilleurs sorts raciaux de Prêtre." },
        holy = { A = { 7 }, H = { 5 },
            en = "Every race heals all content fine. Human is an honourable mention.",
            fr = "Toutes les races soignent bien tout le contenu. L'Humain mérite une mention." },
        shadow = { A = {}, H = { 5 },
            en = "Alliance races all perform alike (Dwarf ahead against Beasts). Trolls are ahead against Beasts.",
            fr = "Les races de l'Alliance se valent (le Nain devant contre les Bêtes). Les Trolls sont devant contre les Bêtes." },
    },
    SHAMAN = {
        elemental = { A = { 3 }, H = { 96 },
            en = "Dwarf is the only Alliance Shaman. Horde races are close.",
            fr = "Le Nain est le seul Chaman de l'Alliance. Les races de la Horde sont proches." },
        enhancement = { A = { 3 }, H = { 96 },
            en = "Dwarf's 1% hit makes gearing easier. Skyborne bring haste for the Horde.",
            fr = "Le 1 % de toucher du Nain facilite l'équipement. Les Éolides apportent de la hâte côté Horde." },
        restoration = { A = { 3 }, H = { 2 },
            en = "Dwarf is the only Alliance Shaman. Horde races are close.",
            fr = "Le Nain est le seul Chaman de l'Alliance. Les races de la Horde sont proches." },
    },
    MAGE = {
        arcane = { A = {}, H = {},
            en = "All races are within about 0.5% in PvE. PvP: Gnome or Human, Undead or Orc.",
            fr = "Toutes les races sont à environ 0,5 % près en PvE. En PvP : Gnome ou Humain, Mort-vivant ou Orc." },
        fire = { A = {}, H = {},
            en = "All races are within about 0.5% in PvE: pick the one you like.",
            fr = "Toutes les races sont à environ 0,5 % près en PvE : prends celle qui te plaît." },
        frost = { A = {}, H = {},
            en = "No clear best race. Horde: Undead's Will of the Forsaken is the least redundant trait for a Mage. Alliance: Skyborne help while levelling.",
            fr = "Pas de meilleure race nette. Horde : Volonté des Réprouvés du Mort-vivant est le trait le moins redondant pour un Mage. Côté Alliance, les Éolides aident à monter de niveau." },
    },
    WARLOCK = {
        affliction = { A = { 1 }, H = { 2 },
            en = "Differences are small. Undead is good in PvP, Troll is best against Beasts.",
            fr = "Les écarts sont faibles. Le Mort-vivant est bon en PvP, le Troll est le meilleur contre les Bêtes." },
        demonology = { A = { 1 }, H = { 2 },
            en = "Orc stands out: your demon deals 5% more damage. Gnome keeps up too.",
            fr = "L'Orc sort du lot : ton démon fait 5 % de dégâts en plus. Le Gnome suit bien aussi." },
        destruction = { A = { 1 }, H = { 2 },
            en = "Differences are small. Troll is best against Beasts, Gnome keeps up.",
            fr = "Les écarts sont faibles. Le Troll est le meilleur contre les Bêtes, le Gnome suit bien." },
    },
    DRUID = {
        balance = { A = { 95, 4 }, H = { 96 },
            en = "Differences are minor. Tauren are the weakest in PvE but the best in PvP.",
            fr = "Les écarts sont faibles. Les Taurens sont les plus faibles en PvE mais les meilleurs en PvP." },
        feral = { A = { 4 }, H = { 96 },
            en = "From the Feral DPS guide. The Feral tank guide names no best race.",
            fr = "D'après le guide Farouche DPS. Le guide Farouche tank ne donne pas de meilleure race." },
        restoration = { A = { 95, 4 }, H = {},
            en = "Alliance Skyborne and Night Elves heal best. Tauren racials do little for healing.",
            fr = "Les Éolides de l'Alliance et les Elfes de la nuit soignent le mieux. Les traits des Taurens aident peu en soins." },
    },
}
