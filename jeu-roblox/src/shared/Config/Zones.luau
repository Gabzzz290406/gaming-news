--!strict
-- Les zones de capture, dans l'ordre de déblocage.
-- Spawns : les créatures qui peuvent y apparaître (leur rareté donne la chance).

export type Zone = {
	Name: string,
	Price: number,
	Ground: Color3,
	Decor: Color3,
	MaxWild: number,
	Spawns: { string },
	Guardian: string?, -- le gardien légendaire de la zone
}

local Zones: { Zone } = {
	{
		Name = "Prairie Douce",
		Price = 0,
		Ground = Color3.fromRGB(120, 190, 90),
		Decor = Color3.fromRGB(80, 140, 60),
		MaxWild = 10,
		Spawns = { "Mousselin", "Gloupi", "Pétalou", "Caillouc", "Brindelune" },
	},
	{
		Name = "Forêt Lumineuse",
		Price = 1500,
		Ground = Color3.fromRGB(70, 130, 80),
		Decor = Color3.fromRGB(40, 90, 60),
		MaxWild = 10,
		Spawns = { "Pétalou", "Brindelune", "Cornichou", "Fumerolle", "Ventouffe" },
	},
	{
		Name = "Lagon Profond",
		Price = 12000,
		Ground = Color3.fromRGB(90, 170, 190),
		Decor = Color3.fromRGB(40, 110, 140),
		MaxWild = 10,
		Spawns = { "Gloupi", "Ventouffe", "Cornichou", "Solenne", "Houlegrand" },
		Guardian = "Houlegrand",
	},
	{
		Name = "Vallée de Braise",
		Price = 60000,
		Ground = Color3.fromRGB(110, 70, 60),
		Decor = Color3.fromRGB(60, 40, 40),
		MaxWild = 9,
		Spawns = { "Caillouc", "Fumerolle", "Braisille", "Grondoc", "Fournaise" },
		Guardian = "Fournaise",
	},
	{
		Name = "Pics Gelés",
		Price = 250000,
		Ground = Color3.fromRGB(220, 235, 245),
		Decor = Color3.fromRGB(150, 190, 220),
		MaxWild = 9,
		Spawns = { "Caillouc", "Gloupi", "Grondoc", "Astrelame", "Givrecorne" },
		Guardian = "Givrecorne",
	},
	{
		Name = "Plaines Orageuses",
		Price = 1000000,
		Ground = Color3.fromRGB(80, 85, 105),
		Decor = Color3.fromRGB(50, 55, 75),
		MaxWild = 9,
		Spawns = { "Fumerolle", "Braisille", "Astrelame", "Solenne", "Tonnebouc" },
		Guardian = "Tonnebouc",
	},
	{
		Name = "Hautes Brises",
		Price = 4000000,
		Ground = Color3.fromRGB(190, 230, 220),
		Decor = Color3.fromRGB(140, 200, 190),
		MaxWild = 8,
		Spawns = { "Ventouffe", "Solenne", "Astrelame", "Tourbillon" },
		Guardian = "Tourbillon",
	},
	{
		Name = "Cimes Étoilées",
		Price = 15000000,
		Ground = Color3.fromRGB(90, 90, 150),
		Decor = Color3.fromRGB(170, 200, 255),
		MaxWild = 8,
		Spawns = { "Ventouffe", "Braisille", "Astrelame", "Solenne", "Lumirion" },
		Guardian = "Lumirion",
	},
	{
		Name = "Faille Prismatique",
		Price = 60000000,
		Ground = Color3.fromRGB(60, 55, 80),
		Decor = Color3.fromRGB(220, 200, 255),
		MaxWild = 8,
		Spawns = { "Astrelame", "Grondoc", "Solenne", "Iridor" },
		Guardian = "Iridor",
	},
}

return Zones
