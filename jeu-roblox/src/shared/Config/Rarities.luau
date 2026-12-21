--!strict
-- Raretés des créatures. Order sert au tri (1 = la plus commune).

export type Rarity = {
	Order: number,
	Color: Color3,
	Income: number, -- argent par seconde de base d'une créature de cette rareté
	CaptureTime: number, -- secondes à maintenir E (avec le filet de base)
	SpawnWeight: number, -- chance relative d'apparaître dans une zone
	FleeChance: number, -- chance de s'enfuir quand un joueur s'approche
	Announce: boolean, -- annoncer son apparition à tout le serveur
}

local Rarities: { [string]: Rarity } = {
	["Commun"] = {
		Order = 1,
		Color = Color3.fromRGB(200, 200, 200),
		Income = 1,
		CaptureTime = 1,
		SpawnWeight = 60,
		FleeChance = 0,
		Announce = false,
	},
	["Rare"] = {
		Order = 2,
		Color = Color3.fromRGB(80, 160, 255),
		Income = 6,
		CaptureTime = 2,
		SpawnWeight = 25,
		FleeChance = 0.3,
		Announce = false,
	},
	["Épique"] = {
		Order = 3,
		Color = Color3.fromRGB(180, 90, 255),
		Income = 30,
		CaptureTime = 3,
		SpawnWeight = 10,
		FleeChance = 0.5,
		Announce = false,
	},
	["Légendaire"] = {
		Order = 4,
		Color = Color3.fromRGB(255, 200, 40),
		Income = 150,
		CaptureTime = 4.5,
		SpawnWeight = 4,
		FleeChance = 0.65,
		Announce = true,
	},
	["Mythique"] = {
		Order = 5,
		Color = Color3.fromRGB(255, 60, 90),
		Income = 800,
		CaptureTime = 6,
		SpawnWeight = 1,
		FleeChance = 0.8,
		Announce = true,
	},
	-- Un seul gardien par zone élémentaire : très rare, annoncé à tout le serveur.
	["Gardien"] = {
		Order = 6,
		Color = Color3.fromRGB(120, 255, 230),
		Income = 4000,
		CaptureTime = 9,
		SpawnWeight = 0.4,
		FleeChance = 0.85,
		Announce = true,
	},
}

return Rarities
