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
