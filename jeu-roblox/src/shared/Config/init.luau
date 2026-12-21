--!strict
-- Réglages globaux du jeu. Chaque système a son propre module dans ce dossier.

local Creatures = require(script.Creatures)
local Economy = require(script.Economy)
local Rarities = require(script.Rarities)
local Zones = require(script.Zones)

export type Creature = Creatures.Creature
export type Rarity = Rarities.Rarity
export type Zone = Zones.Zone
export type Monster = Zones.Monster

local Config = {}

Config.GameName = "Jeu de farm" -- nom provisoire
Config.SaveName = "Farm_v2" -- changer ce nom remet toutes les sauvegardes à zéro

Config.Creatures = Creatures
Config.Economy = Economy
Config.Rarities = Rarities
Config.Zones = Zones

-- Argent par seconde d'une créature.
function Config.IncomeOf(creatureName: string): number
	local creature = Creatures[creatureName]
	if not creature then
		return 0
	end
	local rarity = Rarities[creature.Rarity]
	return math.floor(rarity.Income * (creature.IncomeFactor or 1) * 10 + 0.5) / 10
end

-- Poids d'un œuf dans le sac.
function Config.WeightOf(creatureName: string): number
	local creature = Creatures[creatureName]
	return if creature then Rarities[creature.Rarity].Weight else 1
end

function Config.ZoneIndex(zoneName: string): number?
	for index, zone in Zones do
		if zone.Name == zoneName then
			return index
		end
	end
	return nil
end

-- 1234567 -> "1,2 M"
function Config.FormatMoney(value: number): string
	local steps: { { value: number, suffix: string } } = {
		{ value = 1e12, suffix = " B" },
		{ value = 1e9, suffix = " Md" },
		{ value = 1e6, suffix = " M" },
		{ value = 1e3, suffix = " k" },
	}
	for _, step in steps do
		if value >= step.value * 10 then
			local short = math.floor(value / step.value * 10) / 10
			return (tostring(short):gsub("%.", ",")) .. step.suffix .. " $"
		end
	end
	return tostring(math.floor(value)) .. " $"
end

return Config
