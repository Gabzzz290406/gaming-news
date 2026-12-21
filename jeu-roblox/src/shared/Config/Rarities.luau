--!strict
-- Raretés des créatures. Order sert au tri (1 = la plus commune).

export type Rarity = {
	Order: number,
	Color: Color3,
	Income: number, -- argent par seconde de base d'une créature de cette rareté
	PickTime: number, -- secondes à maintenir E pour ramasser l'œuf
	SpawnWeight: number, -- chance relative qu'un œuf de cette rareté apparaisse
	Weight: number, -- poids de l'œuf dans le sac (plus c'est lourd, plus on ralentit)
	HatchTime: number, -- secondes avant l'éclosion, une fois l'œuf posé dans l'enclos
	Announce: boolean, -- annoncer son apparition à tout le serveur
}

local Rarities: { [string]: Rarity } = {
	["Commun"] = {
		Order = 1,
		Color = Color3.fromRGB(200, 200, 200),
		Income = 1,
		PickTime = 0.5,
		SpawnWeight = 60,
		Weight = 1,
		HatchTime = 5,
		Announce = false,
	},
	["Rare"] = {
		Order = 2,
		Color = Color3.fromRGB(80, 160, 255),
		Income = 6,
		PickTime = 1,
		SpawnWeight = 25,
		Weight = 1.5,
		HatchTime = 12,
		Announce = false,
	},
	["Épique"] = {
		Order = 3,
		Color = Color3.fromRGB(180, 90, 255),
		Income = 30,
		PickTime = 1.5,
		SpawnWeight = 10,
		Weight = 2,
		HatchTime = 25,
		Announce = false,
	},
	["Légendaire"] = {
		Order = 4,
		Color = Color3.fromRGB(255, 200, 40),
		Income = 150,
		PickTime = 2.5,
		SpawnWeight = 4,
		Weight = 3,
		HatchTime = 45,
		Announce = true,
	},
	["Mythique"] = {
		Order = 5,
		Color = Color3.fromRGB(255, 60, 90),
		Income = 800,
		PickTime = 3.5,
		SpawnWeight = 1,
		Weight = 4,
		HatchTime = 90,
		Announce = true,
	},
	-- Un seul gardien par zone élémentaire : très rare, annoncé à tout le serveur.
	["Gardien"] = {
		Order = 6,
		Color = Color3.fromRGB(120, 255, 230),
		Income = 4000,
		PickTime = 5,
		SpawnWeight = 0.4,
		Weight = 6,
		HatchTime = 180,
		Announce = true,
	},
}

return Rarities
