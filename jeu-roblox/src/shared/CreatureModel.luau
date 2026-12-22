--!strict
-- Construit le modèle 3D d'une créature avec des pièces Roblox, à partir de sa
-- fiche dans Config.Creatures. Le pivot du modèle est au sol, sous la créature,
-- et la créature regarde vers -Z (l'avant d'un CFrame).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local GuardianModels = require(ReplicatedStorage.Shared.GuardianModels)
local ZoneCreatureModels = require(ReplicatedStorage.Shared.ZoneCreatureModels)

local CreatureModel = {}

local function newPart(model: Model, name: string, shape: Enum.PartType, size: Vector3, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	local stretched = shape == Enum.PartType.Ball and (size.X ~= size.Y or size.Y ~= size.Z)
	if stretched then
		-- Une pièce Ball est toujours une sphère parfaite : pour une forme ovale,
		-- on prend un bloc et on lui met un maillage sphère qui suit sa taille.
		part.Shape = Enum.PartType.Block
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	else
		part.Shape = shape
	end
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CastShadow = true
	part.Parent = model
	return part
end

-- Place une pièce à une position relative au centre du corps.
local function at(part: BasePart, body: BasePart, offset: CFrame)
	part.CFrame = body.CFrame * offset
end

local function addEyes(
	model: Model,
	body: BasePart,
	front: number,
	height: number,
	spread: number,
	size: number
)
	for _, side in { -1, 1 } do
		local eye = newPart(model, "Eye", Enum.PartType.Ball, Vector3.one * size, Color3.new(1, 1, 1))
		at(eye, body, CFrame.new(side * spread, height, -front))
		local pupil =
			newPart(model, "Pupil", Enum.PartType.Ball, Vector3.one * size * 0.55, Color3.fromRGB(25, 25, 35))
		at(pupil, body, CFrame.new(side * spread, height, -front - size * 0.3))
		local shine =
			newPart(model, "Shine", Enum.PartType.Ball, Vector3.one * size * 0.2, Color3.new(1, 1, 1))
		shine.Material = Enum.Material.Neon
		at(shine, body, CFrame.new(side * spread + size * 0.12, height + size * 0.15, -front - size * 0.45))
	end
end

local builders: { [string]: (Model, BasePart, any, Vector3) -> () } = {}

builders.Ears = function(model: Model, body: BasePart, def: any, s: Vector3)
	for _, side in { -1, 1 } do
		local ear = newPart(
			model,
			"Ear",
			Enum.PartType.Block,
			Vector3.new(s.X * 0.22, s.Y * 0.4, s.X * 0.12),
			def.Body
		)
		at(
			ear,
			body,
			CFrame.new(side * s.X * 0.25, s.Y * 0.55, -s.Z * 0.25) * CFrame.Angles(0, 0, side * -0.35)
		)
		local tip = newPart(
			model,
			"EarTip",
			Enum.PartType.Block,
			Vector3.new(s.X * 0.12, s.Y * 0.18, s.X * 0.13),
			def.Accent
		)
		at(tip, ear, CFrame.new(0, s.Y * 0.14, 0))
	end
end

builders.Horns = function(model: Model, body: BasePart, def: any, s: Vector3)
	for _, side in { -1, 1 } do
		local horn = newPart(
			model,
			"Horn",
			Enum.PartType.Cylinder,
			Vector3.new(s.Y * 0.4, s.X * 0.12, s.X * 0.12),
			def.Accent
		)
		at(
			horn,
			body,
			CFrame.new(side * s.X * 0.22, s.Y * 0.5, -s.Z * 0.15)
				* CFrame.Angles(0, 0, math.rad(90 - side * 25))
		)
	end
end

builders.Antlers = function(model: Model, body: BasePart, def: any, s: Vector3)
	for _, side in { -1, 1 } do
		local base = newPart(
			model,
			"Antler",
			Enum.PartType.Block,
			Vector3.new(s.X * 0.08, s.Y * 0.8, s.X * 0.08),
			def.Accent
		)
		base.Material = Enum.Material.Glass
		base.Transparency = 0.15
		at(
			base,
			body,
			CFrame.new(side * s.X * 0.2, s.Y * 0.85, -s.Z * 0.3) * CFrame.Angles(0, 0, side * -0.4)
		)
		for i = 1, 2 do
			local branch = newPart(
				model,
				"Antler",
				Enum.PartType.Block,
				Vector3.new(s.X * 0.07, s.Y * 0.4, s.X * 0.07),
				def.Accent
			)
			branch.Material = Enum.Material.Glass
			branch.Transparency = 0.15
			at(
				branch,
				base,
				CFrame.new(side * s.X * 0.1, s.Y * (0.1 * i), 0) * CFrame.Angles(0, 0, side * -0.9)
			)
		end
	end
end

builders.Leaves = function(model: Model, body: BasePart, def: any, s: Vector3)
	for i = 1, 3 do
		local angle = (i - 2) * 0.6
		local leaf = newPart(
			model,
			"Leaf",
			Enum.PartType.Block,
			Vector3.new(s.X * 0.35, s.Y * 0.08, s.X * 0.18),
			def.Accent
		)
		leaf.Material = Enum.Material.Grass
		at(leaf, body, CFrame.Angles(0, angle, 0) * CFrame.new(0, s.Y * 0.5, 0) * CFrame.Angles(0, 0, 0.5))
	end
end

builders.Petals = function(model: Model, body: BasePart, def: any, s: Vector3)
	for i = 1, 6 do
		local angle = i * math.pi / 3
		local petal = newPart(
			model,
			"Petal",
			Enum.PartType.Ball,
			Vector3.new(s.X * 0.45, s.Y * 0.15, s.X * 0.3),
			def.Accent
		)
		at(
			petal,
			body,
			CFrame.new(0, s.Y * 0.35, 0) * CFrame.Angles(0, angle, 0) * CFrame.new(s.X * 0.45, 0, 0)
		)
	end
end

builders.Wings = function(model: Model, body: BasePart, def: any, s: Vector3)
	for _, side in { -1, 1 } do
		local wing = newPart(
			model,
			"Wing",
			Enum.PartType.Block,
			Vector3.new(s.X * 0.9, s.Y * 0.06, s.Z * 0.5),
			def.Accent
		)
		wing.Transparency = 0.2
		at(wing, body, CFrame.new(side * s.X * 0.7, s.Y * 0.25, s.Z * 0.1) * CFrame.Angles(0, 0, side * 0.35))
	end
end

builders.Tail = function(model: Model, body: BasePart, def: any, s: Vector3)
	local tail =
		newPart(model, "Tail", Enum.PartType.Ball, Vector3.new(s.X * 0.3, s.X * 0.3, s.Z * 0.6), def.Accent)
	at(tail, body, CFrame.new(0, s.Y * 0.1, s.Z * 0.6) * CFrame.Angles(0.5, 0, 0))
end

builders.Mane = function(model: Model, body: BasePart, def: any, s: Vector3)
	for i = 1, 5 do
		local tuft = newPart(model, "Mane", Enum.PartType.Ball, Vector3.one * s.X * 0.3, def.Accent)
		tuft.Material = Enum.Material.Neon
		at(tuft, body, CFrame.new(0, s.Y * 0.5, -s.Z * 0.35 + (i - 1) * s.Z * 0.15))
	end
end

builders.Fins = function(model: Model, body: BasePart, def: any, s: Vector3)
	for _, side in { -1, 1 } do
		local fin = newPart(
			model,
			"Fin",
			Enum.PartType.Block,
			Vector3.new(s.X * 0.6, s.Y * 0.06, s.Z * 0.25),
			def.Accent
		)
		at(
			fin,
			body,
			CFrame.new(side * s.X * 0.55, -s.Y * 0.1, -s.Z * 0.05) * CFrame.Angles(0, side * 0.3, side * -0.3)
		)
	end
end

builders.Legs = function(model: Model, body: BasePart, def: any, s: Vector3)
	local legHeight = s.Y * 0.35
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local leg = newPart(
				model,
				"Leg",
				Enum.PartType.Block,
				Vector3.new(s.X * 0.18, legHeight, s.X * 0.18),
				def.Accent
			)
			at(leg, body, CFrame.new(x * s.X * 0.28, -s.Y * 0.8 + legHeight * 0.5, z * s.Z * 0.28))
		end
	end
end

builders.Crystals = function(model: Model, body: BasePart, def: any, s: Vector3)
	for i = 1, 4 do
		local crystal = newPart(
			model,
			"Crystal",
			Enum.PartType.Block,
			Vector3.new(s.X * 0.15, s.Y * 0.4, s.X * 0.15),
			def.Accent
		)
		crystal.Material = Enum.Material.Neon
		at(
			crystal,
			body,
			CFrame.new((i - 2.5) * s.X * 0.2, s.Y * 0.45, s.Z * 0.1)
				* CFrame.Angles(0.3 * (i % 2 - 0.5), 0, 0.4)
		)
	end
end

builders.Antennae = function(model: Model, body: BasePart, def: any, s: Vector3)
	for _, side in { -1, 1 } do
		local stalk = newPart(
			model,
			"Antenna",
			Enum.PartType.Block,
			Vector3.new(s.X * 0.06, s.Y * 0.45, s.X * 0.06),
			def.Body
		)
		at(
			stalk,
			body,
			CFrame.new(side * s.X * 0.18, s.Y * 0.65, -s.Z * 0.2) * CFrame.Angles(0, 0, side * -0.3)
		)
		local bulb = newPart(model, "AntennaTip", Enum.PartType.Ball, Vector3.one * s.X * 0.16, def.Accent)
		bulb.Material = Enum.Material.Neon
		at(bulb, stalk, CFrame.new(0, s.Y * 0.25, 0))
	end
end

local CORAL = Color3.fromRGB(255, 120, 110)
local PEARL = Color3.fromRGB(235, 245, 240)

-- Géant des océans (Houlegrand) : silhouette complète de baleine-raie faite
-- d'ovales lisses. Le corps (Body) sert de torse, tout le reste est construit ici.
builders.OceanGiant = function(model: Model, body: BasePart, def: any, s: Vector3)
	local dark = def.Body:Lerp(Color3.fromRGB(10, 40, 60), 0.25)
	local light = def.Body:Lerp(Color3.new(1, 1, 1), 0.25)

	local function oval(name: string, size: Vector3, color: Color3, offset: CFrame, parent: BasePart?): Part
		local piece = newPart(model, name, Enum.PartType.Ball, size, color)
		at(piece, parent or body, offset)
		return piece
	end

	-- Tête arrondie et museau.
	local head = oval(
		"Head",
		Vector3.new(s.X * 0.92, s.Y * 0.88, s.Z * 0.55),
		def.Body,
		CFrame.new(0, s.Y * 0.04, -s.Z * 0.38)
	)
	oval(
		"Snout",
		Vector3.new(s.X * 0.6, s.Y * 0.38, s.Z * 0.24),
		light,
		CFrame.new(0, -s.Y * 0.2, -s.Z * 0.17),
		head
	)
	oval(
		"Mouth",
		Vector3.new(s.X * 0.62, s.Y * 0.06, s.Z * 0.12),
		dark,
		CFrame.new(0, -s.Y * 0.08, -s.Z * 0.24),
		head
	)

	-- Dos plus sombre et ventre nacré.
	oval("Back", Vector3.new(s.X * 0.8, s.Y * 0.5, s.Z * 0.85), dark, CFrame.new(0, s.Y * 0.24, s.Z * 0.02))
	oval(
		"Belly",
		Vector3.new(s.X * 0.82, s.Y * 0.55, s.Z * 1.05),
		PEARL,
		CFrame.new(0, -s.Y * 0.2, -s.Z * 0.12)
	)

	-- Yeux sur les côtés de la tête, avec paupière.
	for _, side in { -1, 1 } do
		local eyeSize = s.X * 0.26
		local eyeCF = CFrame.new(side * s.X * 0.36, s.Y * 0.08, -s.Z * 0.12)
			* CFrame.Angles(0, side * -0.6, 0)
		local eye = oval("Eye", Vector3.one * eyeSize, Color3.new(1, 1, 1), eyeCF, head)
		oval("Iris", Vector3.one * eyeSize * 0.62, def.Accent, CFrame.new(0, 0, -eyeSize * 0.24), eye)
		oval(
			"Pupil",
			Vector3.one * eyeSize * 0.36,
			Color3.fromRGB(20, 25, 40),
			CFrame.new(0, 0, -eyeSize * 0.36),
			eye
		)
		local shine = oval(
			"Shine",
			Vector3.one * eyeSize * 0.14,
			Color3.new(1, 1, 1),
			CFrame.new(eyeSize * 0.1, eyeSize * 0.12, -eyeSize * 0.45),
			eye
		)
		shine.Material = Enum.Material.Neon
		oval(
			"Lid",
			Vector3.new(eyeSize * 1.05, eyeSize * 0.32, eyeSize * 1.0),
			dark,
			CFrame.new(0, eyeSize * 0.5, -eyeSize * 0.02) * CFrame.Angles(-0.1, 0, 0),
			eye
		)
	end

	-- Queue en trois segments qui s'affinent et remontent, puis nageoire en croissant.
	local previous = body
	local segments = {
		{ size = Vector3.new(0.72, 0.62, 0.5), offset = Vector3.new(0, 0.04, 0.5) },
		{ size = Vector3.new(0.48, 0.42, 0.42), offset = Vector3.new(0, 0.06, 0.32) },
		{ size = Vector3.new(0.3, 0.28, 0.34), offset = Vector3.new(0, 0.07, 0.24) },
	}
	for index, segment in segments do
		local piece = oval(
			"Tail",
			Vector3.new(s.X * segment.size.X, s.Y * segment.size.Y, s.Z * segment.size.Z),
			def.Body:Lerp(dark, index * 0.15),
			CFrame.new(s.X * segment.offset.X, s.Y * segment.offset.Y, s.Z * segment.offset.Z)
				* CFrame.Angles(0.12, 0, 0),
			previous
		)
		previous = piece
	end
	for _, side in { -1, 1 } do
		local fluke = oval(
			"Fluke",
			Vector3.new(s.X * 0.95, s.Y * 0.1, s.Z * 0.32),
			def.Body,
			CFrame.new(side * s.X * 0.36, 0, s.Z * 0.1) * CFrame.Angles(0, side * -0.4, side * -0.06),
			previous
		)
		local tip = oval(
			"FlukeTip",
			Vector3.new(s.X * 0.3, s.Y * 0.08, s.Z * 0.08),
			def.Accent,
			CFrame.new(side * s.X * 0.4, 0, s.Z * 0.03),
			fluke
		)
		tip.Material = Enum.Material.Neon
	end

	-- Grandes nageoires de raie : deux ovales plats par côté, avec des points lumineux.
	for _, side in { -1, 1 } do
		local inner = oval(
			"Wing",
			Vector3.new(s.X * 1.25, s.Y * 0.1, s.Z * 0.55),
			def.Body,
			CFrame.new(side * s.X * 0.75, -s.Y * 0.08, -s.Z * 0.02)
				* CFrame.Angles(0, side * 0.3, side * -0.18)
		)
		local outer = oval(
			"Wing",
			Vector3.new(s.X * 1.05, s.Y * 0.08, s.Z * 0.32),
			def.Body:Lerp(dark, 0.3),
			CFrame.new(side * s.X * 0.6, s.Y * 0.03, s.Z * 0.1) * CFrame.Angles(0, side * 0.45, side * -0.12),
			inner
		)
		for i = 1, 3 do
			local dot = oval(
				"WingSpot",
				Vector3.new(s.X * 0.1, s.Y * 0.04, s.X * 0.1),
				def.Accent,
				CFrame.new(side * s.X * (0.02 + i * 0.12), s.Y * 0.045, 0),
				outer
			)
			dot.Material = Enum.Material.Neon
		end
	end
end

-- Crête de corail sur le dos : troncs arrondis et branches avec boutons.
builders.Crest = function(model: Model, body: BasePart, _def: any, s: Vector3)
	for i = 1, 3 do
		local height = s.Y * (0.62 - (i - 1) * 0.14)
		local z = -s.Z * 0.12 + (i - 1) * s.Z * 0.15
		local trunk =
			newPart(model, "Coral", Enum.PartType.Cylinder, Vector3.new(height, s.X * 0.1, s.X * 0.1), CORAL)
		at(trunk, body, CFrame.new(0, s.Y * 0.42 + height * 0.45, z) * CFrame.Angles(0.45, 0, math.rad(90)))
		for _, side in { -1, 1 } do
			local length = height * 0.55
			local branch = newPart(
				model,
				"Coral",
				Enum.PartType.Cylinder,
				Vector3.new(length, s.X * 0.07, s.X * 0.07),
				CORAL
			)
			at(
				branch,
				trunk,
				CFrame.new(height * 0.12, side * length * 0.35, 0) * CFrame.Angles(0, 0, side * 0.75)
			)
			local bud = newPart(
				model,
				"CoralBud",
				Enum.PartType.Ball,
				Vector3.one * s.X * 0.11,
				CORAL:Lerp(Color3.new(1, 1, 1), 0.45)
			)
			at(bud, branch, CFrame.new(length * 0.5, 0, 0))
		end
		local top = newPart(
			model,
			"CoralBud",
			Enum.PartType.Ball,
			Vector3.one * s.X * 0.13,
			CORAL:Lerp(Color3.new(1, 1, 1), 0.45)
		)
		at(top, trunk, CFrame.new(height * 0.5, 0, 0))
	end
end

-- Rangées de taches lumineuses sur les flancs.
builders.Spots = function(model: Model, body: BasePart, def: any, s: Vector3)
	for _, side in { -1, 1 } do
		for i = 1, 5 do
			local size = s.X * (0.15 - i * 0.017)
			local spot =
				newPart(model, "Spot", Enum.PartType.Ball, Vector3.new(size * 0.4, size, size), def.Accent)
			spot.Material = Enum.Material.Neon
			at(
				spot,
				body,
				CFrame.new(side * s.X * 0.47, s.Y * (0.18 - i * 0.02), -s.Z * 0.25 + i * s.Z * 0.12)
			)
		end
	end
end

GuardianModels.register(builders, { newPart = newPart, at = at })
ZoneCreatureModels.register(builders, { newPart = newPart, at = at, addEyes = addEyes })

local function bodySize(def: Config.Creature): Vector3
	local size: number = def.Size
	if def.Shape == "Long" then
		return Vector3.new(size * 0.75, size * 0.7, size * 1.3)
	elseif def.Shape == "Rock" then
		return Vector3.new(size, size * 0.8, size)
	end
	return Vector3.one * size
end

-- Hauteur entre le sol et le centre du corps.
function CreatureModel.BodyHeight(name: string): number
	local def = Config.Creatures[name]
	local s = bodySize(def)
	local hasLegs = table.find(def.Features, "Legs") ~= nil
	return s.Y * 0.5
		+ (if hasLegs then s.Y * 0.3 else 0)
		+ (def.Lift or 0) * s.Y
		+ (if def.Float then 3 else 0)
end

function CreatureModel.Build(name: string): Model
	local def = Config.Creatures[name]
	assert(def, `Créature inconnue : {name}`)
	local rarity = Config.Rarities[def.Rarity]

	local model = Instance.new("Model")
	model.Name = name
	model:SetAttribute("Creature", name)

	local s = bodySize(def)
	local shape = if def.Shape == "Rock" then Enum.PartType.Block else Enum.PartType.Ball
	local body = newPart(model, "Body", shape, s, def.Body)
	if def.Shape == "Rock" then
		body.Material = Enum.Material.Slate
	end
	body.CFrame = CFrame.new(0, CreatureModel.BodyHeight(name), 0)
	model.PrimaryPart = body

	if not def.CustomEyes then
		addEyes(model, body, s.Z * 0.45, s.Y * 0.12, s.X * 0.2, math.max(s.X * 0.24, 0.5))
	end

	for _, feature in def.Features do
		local builder = builders[feature]
		if builder then
			builder(model, body, def, s)
		else
			warn(`[CreatureModel] Morceau inconnu "{feature}" pour {name}`)
		end
	end

	if def.Glow or rarity.Order >= 4 then
		local light = Instance.new("PointLight")
		light.Color = def.Accent
		light.Range = 10 + rarity.Order * 2
		light.Brightness = 1.5
		light.Parent = body
	end

	if rarity.Order >= 5 then
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkles.Color = ColorSequence.new(rarity.Color, def.Accent)
		sparkles.Size = NumberSequence.new(0.4, 0)
		sparkles.Lifetime = NumberRange.new(0.8, 1.4)
		sparkles.Rate = 12
		sparkles.Speed = NumberRange.new(1, 3)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Parent = body
	end

	-- Seul le corps est ancré : les autres pièces y sont soudées. Déplacer la
	-- créature ne réplique alors qu'une seule pièce.
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child ~= body then
			child.Anchored = false
			child.Massless = true
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = body
			weld.Part1 = child
			weld.Parent = child
		end
	end

	model.WorldPivot = CFrame.new()
	return model
end

-- Étiquette au-dessus d'une créature : nom, rareté, et une ligne libre.
function CreatureModel.AddLabel(model: Model, extra: string?)
	local name = model:GetAttribute("Creature") :: string
	local def = Config.Creatures[name]
	local rarity = Config.Rarities[def.Rarity]
	local body = model.PrimaryPart :: BasePart

	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(160, if extra then 54 else 38)
	gui.StudsOffsetWorldSpace = Vector3.new(0, body.Size.Y * 0.5 + 2.2, 0)
	gui.MaxDistance = 70
	gui.AlwaysOnTop = false
	gui.Parent = body

	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui

	local function line(text: string, color: Color3, height: number)
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, 0, 0, height)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeTransparency = 0.3
		label.Text = text
		label.Parent = gui
		return label
	end

	line(name, Color3.new(1, 1, 1), 20)
	line(def.Rarity, rarity.Color, 16)
	if extra then
		line(extra, Color3.fromRGB(120, 230, 120), 16).Name = "Extra"
	end
end

return CreatureModel
