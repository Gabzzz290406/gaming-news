--!strict
-- Réglages globaux du jeu. Chaque système aura son propre module ici
-- (Creatures, Crops, Economy...), regroupés par ce fichier.

local Config = {}

Config.GameName = "Jeu de farm" -- nom provisoire
Config.SaveName = "Farm_v1" -- changer ce nom remet toutes les sauvegardes à zéro

Config.StartingMoney = 50

return Config
