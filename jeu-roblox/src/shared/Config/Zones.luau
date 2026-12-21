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
		Name = "Vallée de Braise",
		Price = 25000,
		Ground = Color3.fromRGB(110, 70, 60),
		Decor = Color3.fromRGB(60, 40, 40),
		MaxWild = 9,
		Spawns = { "Caillouc", "Fumerolle", "Braisille", "Grondoc" },
	},
	{
		Name = "Cimes Étoilées",
		Price = 400000,
		Ground = Color3.fromRGB(90, 90, 150),
		Decor = Color3.fromRGB(170, 200, 255),
		MaxWild = 8,
		Spawns = { "Ventouffe", "Braisille", "Astrelame", "Solenne", "Houlegrand" },
	},
}

return Zones
