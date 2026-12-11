local _, ns = ...

-- Specs of each class, in the same left-to-right order as the talent trees,
-- with their names in English and French. Tree names follow the same order.
ns.CLASSES = {
    WARRIOR = {
        specs = { "arms", "fury", "protection" },
        en = { arms = "Arms", fury = "Fury", protection = "Protection" },
        fr = { arms = "Armes", fury = "Fureur", protection = "Protection" },
        treesEn = { "Arms", "Fury", "Protection" },
        treesFr = { "Armes", "Fureur", "Protection" },
    },
    PALADIN = {
        specs = { "holy", "protection", "retribution" },
        en = { holy = "Holy", protection = "Protection", retribution = "Retribution" },
        fr = { holy = "Sacré", protection = "Protection", retribution = "Vindicte" },
        treesEn = { "Holy", "Protection", "Retribution" },
        treesFr = { "Sacré", "Protection", "Vindicte" },
    },
    HUNTER = {
        specs = { "beast-mastery", "marksmanship", "survival" },
        en = { ["beast-mastery"] = "Beast Mastery", marksmanship = "Marksmanship", survival = "Survival" },
        fr = { ["beast-mastery"] = "Maîtrise des bêtes", marksmanship = "Précision", survival = "Survie" },
        treesEn = { "Beast Mastery", "Marksmanship", "Survival" },
        treesFr = { "Maîtrise des bêtes", "Précision", "Survie" },
    },
    ROGUE = {
        specs = { "assassination", "combat", "subtlety" },
        en = { assassination = "Assassination", combat = "Combat", subtlety = "Subtlety" },
        fr = { assassination = "Assassinat", combat = "Combat", subtlety = "Finesse" },
        treesEn = { "Assassination", "Combat", "Subtlety" },
        treesFr = { "Assassinat", "Combat", "Finesse" },
    },
    PRIEST = {
        specs = { "discipline", "holy", "shadow" },
        en = { discipline = "Discipline", holy = "Holy", shadow = "Shadow" },
        fr = { discipline = "Discipline", holy = "Sacré", shadow = "Ombre" },
        treesEn = { "Discipline", "Holy", "Shadow" },
        treesFr = { "Discipline", "Sacré", "Ombre" },
    },
    SHAMAN = {
        specs = { "elemental", "enhancement", "restoration" },
        en = { elemental = "Elemental", enhancement = "Enhancement", restoration = "Restoration" },
        fr = { elemental = "Élémentaire", enhancement = "Amélioration", restoration = "Restauration" },
        treesEn = { "Elemental", "Enhancement", "Restoration" },
        treesFr = { "Élémentaire", "Amélioration", "Restauration" },
    },
    MAGE = {
        specs = { "arcane", "fire", "frost" },
        en = { arcane = "Arcane", fire = "Fire", frost = "Frost" },
        fr = { arcane = "Arcanes", fire = "Feu", frost = "Givre" },
        treesEn = { "Arcane", "Fire", "Frost" },
        treesFr = { "Arcanes", "Feu", "Givre" },
    },
    WARLOCK = {
        specs = { "affliction", "demonology", "destruction" },
        en = { affliction = "Affliction", demonology = "Demonology", destruction = "Destruction" },
        fr = { affliction = "Affliction", demonology = "Démonologie", destruction = "Destruction" },
        treesEn = { "Affliction", "Demonology", "Destruction" },
        treesFr = { "Affliction", "Démonologie", "Destruction" },
    },
    DRUID = {
        specs = { "balance", "feral", "restoration" },
        en = { balance = "Balance", feral = "Feral", restoration = "Restoration" },
        fr = { balance = "Équilibre", feral = "Combat farouche", restoration = "Restauration" },
        treesEn = { "Balance", "Feral Combat", "Restoration" },
        treesFr = { "Équilibre", "Combat farouche", "Restauration" },
    },
}

ns.FIRST_TALENT_LEVEL = 10
ns.MAX_LEVEL = 60
ns.TOTAL_POINTS = 51

-- Best specs of each class, shown on the "Choose a build" page.
-- PvE: Wowhead's WoW Forever tier lists (DPS and tanks 9 December 2026,
-- healers 10 December 2026),
-- best spec of the class in each role it can play, with its tier.
-- PvP: level 60 battlegrounds and world PvP, from wowforeverclasses.com (v3,
-- 26 November 2026, built from the Icy Veins and ConquestCapped PvP lists).
ns.BEST_SPECS = {
    WARRIOR = {
        pveEn = "Fury (DPS, A) · Protection (tank, A)",
        pveFr = "Fureur (DPS, A) · Protection (tank, A)",
        pvp = "arms",
        pvpEn = "Wins with a healer behind it; weaker alone against casters.",
        pvpFr = "Fort avec un soigneur derrière lui, plus faible seul contre les lanceurs de sorts.",
    },
    PALADIN = {
        pveEn = "Retribution (DPS, A) · Protection (tank, A) · Holy (healer, C)",
        pveFr = "Vindicte (DPS, A) · Protection (tank, A) · Sacré (soins, C)",
        pvp = "retribution",
        pvpEn = "Plate armor, Divine Shield and Hammer of Justice.",
        pvpFr = "Armure en plaques, Bouclier divin et Marteau de la justice.",
    },
    HUNTER = {
        pveEn = "Survival (DPS, S)",
        pveFr = "Survie (DPS, S)",
        pvp = "survival",
        pvpEn = "Hunters are very strong at level 60.",
        pvpFr = "Les Chasseurs sont très forts au niveau 60.",
    },
    ROGUE = {
        pveEn = "Subtlety (DPS, S)",
        pveFr = "Finesse (DPS, S)",
        pvp = "subtlety",
        pvpEn = "Chains Cheap Shot, Kidney Shot, Blind and Vanish on one target.",
        pvpFr = "Enchaîne Coup bas, Aiguillon perfide, Cécité et Disparition sur une cible.",
    },
    PRIEST = {
        pveEn = "Holy (healer, S) · Shadow (DPS, B)",
        pveFr = "Sacré (soins, S) · Ombre (DPS, B)",
        pvp = "discipline",
        pvpEn = "Shields, Penance, Psychic Scream and Mana Burn.",
        pvpFr = "Boucliers, Pénitence, Cri psychique et Brûlure de mana.",
    },
    SHAMAN = {
        pveEn = "Enhancement (DPS, S) · Restoration (healer, A)",
        pveFr = "Amélioration (DPS, S) · Restauration (soins, A)",
        pvp = "enhancement",
        pvpEn = "Grounding Totem, Purge and Earth Shock counter casters.",
        pvpFr = "Totem de glèbe, Purge et Horion de terre contre les lanceurs de sorts.",
    },
    MAGE = {
        pveEn = "Fire or Arcane (DPS, A)",
        pveFr = "Feu ou Arcanes (DPS, A)",
        pvp = "frost",
        pvpEn = "Frost Nova, Cone of Cold and Blink keep melee away.",
        pvpFr = "Nova de givre, Cône de froid et Transfert tiennent les mêlées à distance.",
    },
    WARLOCK = {
        pveEn = "Affliction or Demonology (DPS, A)",
        pveFr = "Affliction ou Démonologie (DPS, A)",
        pvp = "demonology",
        pvpEn = "Fear, Howl of Terror, Death Coil, and Soul Link to soak hits.",
        pvpFr = "Peur, Hurlement de terreur, Voile mortel, et Lien spirituel pour encaisser.",
    },
    DRUID = {
        pveEn = "Feral (tank, S; DPS, A) · Restoration (healer, S)",
        pveFr = "Combat farouche (tank, S ; DPS, A) · Restauration (soins, S)",
        pvp = "feral",
        pvpEn = "Best flag carrier, with Travel Form and Feral Charge.",
        pvpFr = "Le meilleur porteur de drapeau, avec la forme de voyage et Charge farouche.",
    },
}
