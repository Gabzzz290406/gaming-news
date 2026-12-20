--!strict
-- Les créatures du jeu. Pour en ajouter une : copie un bloc, change le nom,
-- et ajoute-la dans la table Spawns d'une zone (Zones.luau).
--
-- Shape : "Ball" (boule), "Long" (corps allongé), "Rock" (bloc arrondi)
-- Size : taille du corps en studs
-- Features : morceaux ajoutés sur le corps (voir CreatureModel.luau)
--   Ears, Horns, Antlers, Leaves, Petals, Wings, Tail, Mane, Fins, Legs, Crystals, Antennae
-- Float : la créature flotte au-dessus du sol
-- IncomeFactor : multiplie le gain de base de sa rareté

export type Creature = {
	Rarity: string,
	Description: string,
	Shape: string,
	Size: number,
	Body: Color3,
	Accent: Color3,
	Features: { string },
	Float: boolean?,
	Glow: boolean?,
	IncomeFactor: number?,
}

local Creatures: { [string]: Creature } = {
	["Mousselin"] = {
		Rarity = "Commun",
		Description = "Une petite boule de mousse qui roule dans l'herbe.",
		Shape = "Ball",
		Size = 2.4,
		Body = Color3.fromRGB(110, 170, 70),
		Accent = Color3.fromRGB(70, 120, 45),
		Features = { "Leaves" },
	},
	["Gloupi"] = {
		Rarity = "Commun",
		Description = "Une goutte d'eau qui saute partout.",
		Shape = "Ball",
		Size = 2.2,
		Body = Color3.fromRGB(90, 180, 255),
		Accent = Color3.fromRGB(200, 240, 255),
		Features = { "Antennae" },
		IncomeFactor = 1.1,
	},
	["Pétalou"] = {
		Rarity = "Commun",
		Description = "Une fleur qui a décidé de marcher.",
		Shape = "Ball",
		Size = 2.3,
		Body = Color3.fromRGB(255, 220, 120),
		Accent = Color3.fromRGB(255, 120, 170),
		Features = { "Petals", "Legs" },
		IncomeFactor = 1.2,
	},
	["Caillouc"] = {
		Rarity = "Commun",
		Description = "Un caillou têtu qui roule où il veut.",
		Shape = "Rock",
		Size = 2.6,
		Body = Color3.fromRGB(140, 135, 130),
		Accent = Color3.fromRGB(95, 90, 88),
		Features = { "Legs" },
		IncomeFactor = 1.3,
	},
	["Brindelune"] = {
		Rarity = "Rare",
		Description = "Un renard fait de brindilles qui brille la nuit.",
		Shape = "Long",
		Size = 3,
		Body = Color3.fromRGB(150, 105, 65),
		Accent = Color3.fromRGB(170, 230, 255),
		Features = { "Ears", "Tail", "Legs" },
		Glow = true,
	},
	["Fumerolle"] = {
		Rarity = "Rare",
		Description = "Une chenille faite de fumée tiède.",
		Shape = "Long",
		Size = 2.8,
		Body = Color3.fromRGB(120, 115, 125),
		Accent = Color3.fromRGB(255, 150, 80),
		Features = { "Antennae" },
		IncomeFactor = 1.15,
	},
	["Cornichou"] = {
		Rarity = "Rare",
		Description = "Un bébé dragon en feuilles de chou.",
		Shape = "Ball",
		Size = 3,
		Body = Color3.fromRGB(150, 210, 110),
		Accent = Color3.fromRGB(90, 160, 70),
		Features = { "Horns", "Wings", "Tail", "Legs" },
		IncomeFactor = 1.3,
	},
	["Ventouffe"] = {
		Rarity = "Épique",
		Description = "Une baleine-nuage qui flotte doucement.",
		Shape = "Long",
		Size = 4,
		Body = Color3.fromRGB(240, 245, 255),
		Accent = Color3.fromRGB(150, 190, 255),
		Features = { "Fins", "Tail" },
		Float = true,
	},
	["Braisille"] = {
		Rarity = "Épique",
		Description = "Une salamandre à crinière de braise.",
		Shape = "Long",
		Size = 3.4,
		Body = Color3.fromRGB(200, 60, 40),
		Accent = Color3.fromRGB(255, 180, 40),
		Features = { "Mane", "Tail", "Legs" },
		Glow = true,
		IncomeFactor = 1.2,
	},
	["Astrelame"] = {
		Rarity = "Légendaire",
		Description = "Un cerf de cristal couvert d'étoiles.",
		Shape = "Long",
		Size = 4,
		Body = Color3.fromRGB(70, 80, 160),
		Accent = Color3.fromRGB(170, 240, 255),
		Features = { "Antlers", "Legs", "Crystals" },
		Glow = true,
	},
	["Grondoc"] = {
		Rarity = "Légendaire",
		Description = "Un géant de roche et de mousse, très calme.",
		Shape = "Rock",
		Size = 5,
		Body = Color3.fromRGB(105, 100, 95),
		Accent = Color3.fromRGB(100, 160, 70),
		Features = { "Leaves", "Legs", "Crystals" },
		IncomeFactor = 1.2,
	},
	["Solenne"] = {
		Rarity = "Mythique",
		Description = "Un papillon-phénix fait de lumière du soleil.",
		Shape = "Ball",
		Size = 3.2,
		Body = Color3.fromRGB(255, 200, 60),
		Accent = Color3.fromRGB(255, 100, 40),
		Features = { "Wings", "Antennae", "Tail" },
		Float = true,
		Glow = true,
	},
}

return Creatures
