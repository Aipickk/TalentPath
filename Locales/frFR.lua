local _, ns = ...

if GetLocale() ~= "frFR" then return end

-- Textes français. Tout texte absent ici retombe sur l'anglais.
local L = ns.L
ns.LANG = "fr"

L["TITLE"] = "Chemin de talents"
L["SUBTITLE"] = "Ton prochain talent à chaque niveau"
L["TAB_PATH"] = "Mon build"
L["TAB_CHOOSE"] = "Choisir un build"
L["NO_BUILD"] = "Aucun build choisi pour l'instant. Ouvre l'onglet « Choisir un build » et sélectionne-en un."
L["NO_CLASS"] = "Aucun build n'est disponible pour ta classe."
L["BUILD_LINE"] = "%s, %s"
L["NEXT_LABEL"] = "Prochain talent, niveau %d"
L["DONE"] = "Tes 51 points de talent sont dépensés. Ton build est complet."
L["RANK"] = "Rang %d"
L["TREE"] = "Arbre %s"
L["LEVEL_SHORT"] = "Niv. %d"
L["ORDER_HEADER"] = "Ordre complet, du niveau 10 au niveau 60"
L["AUTO_NOTE"] = "Wowhead ne donne pas d'ordre pour ce build. L'ordre affiché est un ordre valide, construit à partir du build final."
L["CHOOSE_SPEC"] = "Spécialisation"
L["CHOOSE_BUILD"] = "Build"
L["SELECTED"] = "Choisi"
L["POPUP_TITLE"] = "Niveau %d : nouveau point de talent"
L["POPUP_HINT"] = "Clique pour ouvrir Chemin de talents"
L["CHAT_LEVEL"] = "Talent du niveau %d : %s (rang %d, arbre %s)."
L["HELP"] = "Commandes : /chemin (afficher ou cacher), /chemin test (aperçu du rappel de niveau), /chemin reset (replacer la fenêtre), /chemin minicarte (afficher ou cacher le bouton de la minicarte)."
L["RESET_DONE"] = "Position de la fenêtre réinitialisée."
L["CREDIT"] = "Builds : guides de classe Wowhead pour WoW Forever (novembre 2026)"
L["UNKNOWN_TALENT"] = "Talent %d"
L["AUTO_TAG"] = "ordre automatique"
L["MINIMAP_LEFT"] = "Clic gauche : ouvrir ou fermer la fenêtre"
L["MINIMAP_RIGHT"] = "Clic droit : réglages"
L["MINIMAP_DRAG"] = "Glisser : déplacer le bouton autour de la minicarte"
L["MINIMAP_SHOW"] = "Afficher le bouton de la minicarte"
L["SETTINGS_OPEN"] = "Ouvrir la fenêtre"
L["COMBAT_LOCKED"] = "Impossible pendant un combat."
