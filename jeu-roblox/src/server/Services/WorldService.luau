--!strict
-- Construit le continent au lancement du serveur : terrain sculpté, village et
-- parcelles au centre, 9 zones tout autour (dont 2 îles volantes et un cratère),
-- chemins, abris, courants ascendants. Attribue aussi une parcelle à chaque joueur.
--
-- Vue de dessus (Z vers le bas) :
--            Plaines        Pics Gelés       Vallée de Braise
--               (île : Hautes Brises)   (île : Cimes Étoilées)
--     Forêt Lumineuse      VILLAGE                    Lagon Profond (côte)
--   Faille Prismatique      Prairie Douce

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local CONTINENT_RADIUS = 760
local SEA_LEVEL = -2
local VILLAGE_RADIUS = 130
local PLAZA_RADIUS = 36
local PLOT_RING = 84
local PLOT_SIZE = 52
local PLOT_COUNT = 6
local SLOT_COLUMNS = 6
local SLOT_SPACING = 8
local SHELTER_RADIUS = 14
local DEPOSIT_RADIUS = 30

export type ZoneArea = {
	Index: number,
	Name: string,
	Center: Vector3,
	Radius: number,
	Floating: boolean,
}

export type Plot = {
	Index: number,
	Model: Model,
	CFrame: CFrame, -- centre au sol, regard vers la place du village
	Center: Vector3,
	Owner: Player?,
	CreatureFolder: Folder,
	Sign: TextLabel,
}

local WorldService = {}

WorldService.Zones = {} :: { ZoneArea }
WorldService.Plots = {} :: { Plot }
WorldService.Shelters = {} :: { Vector3 }
WorldService.DepositRadius = DEPOSIT_RADIUS

local terrain = workspace.Terrain
local world: Folder
local decor: Folder
local random = Random.new(2026)

local MATERIAL_COLORS: { [Enum.Material]: Color3 } = {
	[Enum.Material.Grass] = Color3.fromRGB(112, 180, 82),
	[Enum.Material.LeafyGrass] = Color3.fromRGB(62, 122, 72),
	[Enum.Material.Sand] = Color3.fromRGB(236, 220, 168),
	[Enum.Material.Basalt] = Color3.fromRGB(62, 46, 42),
	[Enum.Material.CrackedLava] = Color3.fromRGB(255, 104, 30),
	[Enum.Material.Snow] = Color3.fromRGB(240, 248, 255),
	[Enum.Material.Ice] = Color3.fromRGB(165, 212, 245),
	[Enum.Material.Slate] = Color3.fromRGB(84, 90, 112),
	[Enum.Material.Limestone] = Color3.fromRGB(196, 236, 212),
	[Enum.Material.Pavement] = Color3.fromRGB(72, 70, 132),
	[Enum.Material.Salt] = Color3.fromRGB(96, 74, 138),
	[Enum.Material.Cobblestone] = Color3.fromRGB(176, 164, 150),
	[Enum.Material.Ground] = Color3.fromRGB(150, 116, 78),
	[Enum.Material.Rock] = Color3.fromRGB(118, 112, 110),
}

-- Outils ------------------------------------------------------------------

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(p :: any)[key] = value
	end
	if not props.Parent then
		p.Parent = decor
	end
	return p
end

local function sign(parent: BasePart, lines: { string }, offset: Vector3, distance: number?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(280, 80)
	gui.StudsOffsetWorldSpace = offset
	gui.MaxDistance = distance or 220
	gui.Parent = parent
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = table.concat(lines, "\n")
	label.Parent = gui
	return label
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { terrain }
rayParams.IgnoreWater = false

-- Premier point de terrain sous (x, z) en partant de fromY.
local function groundHit(x: number, z: number, fromY: number): RaycastResult?
	return workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -fromY - 200, 0), rayParams)
end

-- Rampe de terrain qui monte de `from` (bas) vers `to` (haut).
local function ramp(from: Vector3, to: Vector3, width: number, material: Enum.Material)
	local delta = to - from
	local horizontal = flat(delta)
	local length = horizontal.Magnitude
	local height = delta.Y
	local direction = horizontal.Unit
	local center = Vector3.new((from.X + to.X) / 2, from.Y + height / 2, (from.Z + to.Z) / 2)
	-- Le haut d'un coin est du côté +Z : on oriente +Z vers « to ».
	terrain:FillWedge(CFrame.lookAt(center, center - direction), Vector3.new(width, height, length), material)
end

-- Décor ------------------------------------------------------------------

local function tree(position: Vector3, leaves: Color3, scale: number, material: Enum.Material?)
	local height = random:NextNumber(10, 16) * scale
	part({
		Name = "Trunk",
		Size = Vector3.new(1.8 * scale, height, 1.8 * scale),
		Position = position + Vector3.new(0, height / 2 - 0.5, 0),
		Color = Color3.fromRGB(105, 72, 45),
		Material = Enum.Material.Wood,
	})
	for i = 1, 3 do
		local size = random:NextNumber(7, 11) * scale
		part({
			Name = "Leaves",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * size,
			Position = position + Vector3.new(
				random:NextNumber(-2, 2) * scale,
				height + (i - 1) * 2.5 * scale,
				random:NextNumber(-2, 2) * scale
			),
			Color = leaves:Lerp(Color3.new(1, 1, 1), (i - 1) * 0.06),
			Material = material or Enum.Material.Grass,
		})
	end
end

local function palm(position: Vector3)
	local height = random:NextNumber(12, 18)
	local lean = CFrame.Angles(random:NextNumber(-0.25, 0.25), 0, random:NextNumber(-0.25, 0.25))
	local trunk = part({
		Name = "PalmTrunk",
		Size = Vector3.new(1.4, height, 1.4),
		CFrame = CFrame.new(position) * lean * CFrame.new(0, height / 2, 0),
		Color = Color3.fromRGB(150, 110, 70),
		Material = Enum.Material.Wood,
	})
	local top = trunk.CFrame * CFrame.new(0, height / 2, 0)
	for i = 1, 6 do
		part({
			Name = "PalmLeaf",
			Size = Vector3.new(1.6, 0.4, 9),
			CFrame = top
				* CFrame.Angles(0, i * math.pi / 3, 0)
				* CFrame.Angles(-0.35, 0, 0)
				* CFrame.new(0, 0, -4),
			Color = Color3.fromRGB(70, 160, 70),
			Material = Enum.Material.Grass,
		})
	end
end

local function rock(position: Vector3, color: Color3, size: number)
	part({
		Name = "Rock",
		Size = Vector3.new(size, size * 0.7, size * 1.15),
		CFrame = CFrame.new(position + Vector3.new(0, size * 0.2, 0)) * CFrame.Angles(
			random:NextNumber(-0.3, 0.3),
			random:NextNumber(0, 6.28),
			random:NextNumber(-0.3, 0.3)
		),
		Color = color,
		Material = Enum.Material.Slate,
	})
end

local function crystal(position: Vector3, color: Color3, height: number)
	local p = part({
		Name = "Crystal",
		Size = Vector3.new(height * 0.3, height, height * 0.3),
		CFrame = CFrame.new(position + Vector3.new(0, height * 0.4, 0)) * CFrame.Angles(
			random:NextNumber(-0.35, 0.35),
			random:NextNumber(0, 6.28),
			random:NextNumber(-0.35, 0.35)
		),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.15,
	})
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = height * 1.5
	light.Brightness = 0.8
	light.Parent = p
end

local function flower(position: Vector3)
	local colors = {
		Color3.fromRGB(255, 120, 160),
		Color3.fromRGB(255, 230, 90),
		Color3.fromRGB(180, 140, 255),
		Color3.fromRGB(255, 255, 255),
	}
	part({
		Name = "Flower",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * 1.1,
		Position = position + Vector3.new(0, 0.6, 0),
		Color = colors[random:NextInteger(1, #colors)],
		CanCollide = false,
	})
end

local function mushroom(position: Vector3)
	local height = random:NextNumber(1.5, 3.5)
	part({
		Name = "Stem",
		Size = Vector3.new(0.6, height, 0.6),
		Position = position + Vector3.new(0, height / 2, 0),
		Color = Color3.fromRGB(235, 230, 210),
		CanCollide = false,
	})
	local cap = part({
		Name = "Cap",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.4, 2.4, 2.4) * (height / 2.5),
		Position = position + Vector3.new(0, height, 0),
		Color = Color3.fromRGB(90, 220, 255):Lerp(Color3.fromRGB(190, 120, 255), random:NextNumber()),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Color = cap.Color
	light.Range = 10
	light.Brightness = 0.6
	light.Parent = cap
end

local function cloud(position: Vector3, size: number)
	for i = 1, 4 do
		part({
			Name = "Cloud",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * size * random:NextNumber(0.6, 1),
			Position = position
				+ Vector3.new((i - 2.5) * size * 0.45, random:NextNumber(-1, 1) * size * 0.15, 0),
			Color = Color3.new(1, 1, 1),
			Transparency = 0.25,
			CanCollide = false,
			CanQuery = false,
		})
	end
end

-- Point au sol au hasard dans une zone (nil si on tombe dans l'eau ou sur une pente).
function WorldService:RandomGround(zone: ZoneArea, rng: Random?, margin: number?): Vector3?
	local r = rng or random
	for _ = 1, 12 do
		local angle = r:NextNumber(0, math.pi * 2)
		local distance = math.sqrt(r:NextNumber()) * (zone.Radius - (margin or 12))
		local x = zone.Center.X + math.cos(angle) * distance
		local z = zone.Center.Z + math.sin(angle) * distance
		local position = WorldService:GroundAt(zone, x, z)
		if position then
			return position
		end
	end
	return nil
end

-- Hauteur du sol d'une zone en (x, z), ou nil si ce n'est pas du sol praticable.
-- lenient : accepte l'eau et les pentes (pour les monstres).
function WorldService:GroundAt(zone: ZoneArea, x: number, z: number, lenient: boolean?): Vector3?
	local fromY = if zone.Floating then zone.Center.Y + 60 else 110
	local hit = groundHit(x, z, fromY)
	if not hit then
		return nil
	end
	if not lenient and (hit.Material == Enum.Material.Water or hit.Normal.Y < 0.7) then
		return nil
	end
	if zone.Floating and hit.Position.Y < zone.Center.Y - 12 then
		return nil
	end
	return hit.Position
end

-- Terrain -----------------------------------------------------------------

local function buildContinent()
	terrain:Clear()
	for material, color in MATERIAL_COLORS do
		terrain:SetMaterialColor(material, color)
	end

	-- Mer tout autour, puis plage et continent.
	terrain:FillBlock(CFrame.new(0, -36, 0), Vector3.new(2800, 8, 2800), Enum.Material.Sand)
	terrain:FillBlock(CFrame.new(0, SEA_LEVEL - 15, 0), Vector3.new(2800, 30, 2800), Enum.Material.Water)
	terrain:FillCylinder(CFrame.new(0, -15, 0), 26, CONTINENT_RADIUS + 40, Enum.Material.Sand)
	terrain:FillCylinder(CFrame.new(0, -12, 0), 24, CONTINENT_RADIUS, Enum.Material.Grass)
	-- Côte irrégulière.
	for i = 1, 30 do
		local angle = i / 30 * math.pi * 2 + random:NextNumber(-0.08, 0.08)
		local distance = CONTINENT_RADIUS + random:NextNumber(-30, 20)
		local material = if random:NextNumber() < 0.5 then Enum.Material.Sand else Enum.Material.Grass
		terrain:FillBall(
			Vector3.new(math.cos(angle) * distance, -52, math.sin(angle) * distance),
			random:NextNumber(40, 54),
			material
		)
	end
	-- Petites collines entre les zones.
	for _ = 1, 40 do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(VILLAGE_RADIUS + 30, CONTINENT_RADIUS - 60)
		terrain:FillBall(
			Vector3.new(math.cos(angle) * distance, -random:NextNumber(26, 34), math.sin(angle) * distance),
			random:NextNumber(30, 40),
			Enum.Material.Grass
		)
	end
end

local function buildVillageGround()
	terrain:FillCylinder(CFrame.new(0, -3, 0), 6, VILLAGE_RADIUS, Enum.Material.Grass)
	terrain:FillCylinder(CFrame.new(0, -3, 0), 6, PLAZA_RADIUS, Enum.Material.Cobblestone)
end

local function zoneDirection(zone: Config.Zone): Vector3
	return flat(zone.Center).Unit
end

local function buildPath(zone: Config.Zone)
	if zone.Floating then
		return
	end
	local direction = zoneDirection(zone)
	local startPoint = direction * (PLAZA_RADIUS - 4)
	local stop = zone.Radius - 20
	if zone.Center.Y > 0 then
		stop = zone.Radius - 8 + 110 -- la rampe du plateau commence ici
	elseif zone.Center.Y < 0 then
		stop = zone.Radius -- bord du cratère
	end
	local endPoint = flat(zone.Center) - direction * stop
	local length = (endPoint - startPoint).Magnitude
	local middle = (startPoint + endPoint) / 2
	terrain:FillBlock(
		CFrame.lookAt(middle + Vector3.new(0, -2, 0), endPoint + Vector3.new(0, -2, 0)),
		Vector3.new(10, 4, length),
		Enum.Material.Ground
	)
end

-- Bords irréguliers : des bosses de la même matière tout autour de la zone.
local function roughEdges(zone: Config.Zone, top: number)
	for k = 1, 22 do
		local angle = k / 22 * math.pi * 2 + random:NextNumber(-0.1, 0.1)
		local distance = zone.Radius + random:NextNumber(-12, 6)
		local radius = random:NextNumber(16, 26)
		terrain:FillBall(
			Vector3.new(
				zone.Center.X + math.cos(angle) * distance,
				top - radius + random:NextNumber(0, 1.5),
				zone.Center.Z + math.sin(angle) * distance
			),
			radius,
			zone.Material
		)
	end
end

local function zoneGround(zone: Config.Zone)
	local c = zone.Center
	if zone.Floating then
		terrain:FillCylinder(CFrame.new(c.X, c.Y - 6, c.Z), 12, zone.Radius, zone.Material)
		for k = 1, 7 do
			terrain:FillCylinder(
				CFrame.new(c.X, c.Y - 12 - k * 8, c.Z),
				8,
				zone.Radius * (1 - k * 0.13),
				Enum.Material.Rock
			)
		end
	elseif c.Y > 0 then
		-- Plateau, avec une rampe côté village.
		terrain:FillCylinder(CFrame.new(c.X, (c.Y - 10) / 2, c.Z), c.Y + 10, zone.Radius, zone.Material)
		-- Pentes arrondies autour du plateau.
		for k = 1, 26 do
			local angle = k / 26 * math.pi * 2
			terrain:FillBall(
				Vector3.new(c.X + math.cos(angle) * zone.Radius, 0, c.Z + math.sin(angle) * zone.Radius),
				c.Y + random:NextNumber(-2, 4),
				Enum.Material.Rock
			)
		end
		terrain:FillCylinder(CFrame.new(c.X, c.Y - 2, c.Z), 4, zone.Radius - 2, zone.Material)
		local direction = zoneDirection(zone)
		local top = flat(c) - direction * (zone.Radius - 8)
		ramp(top - direction * 110, top + Vector3.new(0, c.Y, 0), 24, zone.Material)
	elseif c.Y < 0 then
		-- Cratère, avec une rampe pour descendre.
		terrain:FillCylinder(CFrame.new(c.X, (c.Y + 8) / 2, c.Z), -c.Y + 8, zone.Radius, Enum.Material.Air)
		terrain:FillCylinder(CFrame.new(c.X, c.Y - 4, c.Z), 8, zone.Radius, zone.Material)
		local direction = -zoneDirection(zone) -- vers le village
		local rim = flat(c) + direction * (zone.Radius - 4)
		ramp(rim - direction * 90 + Vector3.new(0, c.Y, 0), rim, 22, Enum.Material.Rock)
	else
		terrain:FillCylinder(CFrame.new(c.X, -3, c.Z), 6, zone.Radius, zone.Material)
		roughEdges(zone, 0)
	end
end

-- Décor par thème ----------------------------------------------------------

local DECOR: { [string]: (zone: ZoneArea, def: Config.Zone) -> () } = {}

local function scatter(zone: ZoneArea, count: number, place: (Vector3) -> ())
	for _ = 1, count do
		local position = WorldService:RandomGround(zone, random, 6)
		if position then
			place(position)
		end
	end
end

DECOR.Prairie = function(zone: ZoneArea, def: Config.Zone)
	for _ = 1, 8 do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = random:NextNumber(20, zone.Radius - 30)
		terrain:FillBall(
			zone.Center
				+ Vector3.new(
					math.cos(angle) * distance,
					-random:NextNumber(18, 24),
					math.sin(angle) * distance
				),
			random:NextNumber(22, 28),
			Enum.Material.Grass
		)
	end
	scatter(zone, 160, flower)
	scatter(zone, 14, function(p)
		tree(p, def.Decor, 0.9)
	end)
	scatter(zone, 10, function(p)
		rock(p, Color3.fromRGB(150, 150, 140), random:NextNumber(2, 4))
	end)
end

DECOR.Foret = function(zone: ZoneArea, def: Config.Zone)
	scatter(zone, 70, function(p)
		tree(
			p,
			def.Decor:Lerp(Color3.fromRGB(30, 160, 120), random:NextNumber(0, 0.4)),
			random:NextNumber(1.2, 1.8)
		)
	end)
	scatter(zone, 50, mushroom)
end

DECOR.Lagon = function(zone: ZoneArea, _def: Config.Zone)
	local c = zone.Center
	-- Le lagon s'ouvre vers la mer (côté +X) ; la plage reste côté village.
	local water = c + Vector3.new(60, 0, 0)
	local radius = zone.Radius * 0.75
	terrain:FillCylinder(CFrame.new(water.X, -0.5, water.Z), 3, radius, Enum.Material.Air)
	terrain:FillCylinder(CFrame.new(water.X, -12, water.Z), 20, radius, Enum.Material.Water)
	terrain:FillBall(water + Vector3.new(20, -24, -20), 30, Enum.Material.Sand)
	palm(water + Vector3.new(20, 4, -20))
	palm(water + Vector3.new(26, 3, -12))
	scatter(zone, 22, palm)
	scatter(zone, 10, function(p)
		rock(p, Color3.fromRGB(180, 170, 140), random:NextNumber(2, 4))
	end)
end

DECOR.Volcan = function(zone: ZoneArea, _def: Config.Zone)
	local c = zone.Center
	terrain:FillBall(c + Vector3.new(0, -50, 0), 95, Enum.Material.Basalt)
	terrain:FillCylinder(CFrame.new(c.X, 40, c.Z), 8, 18, Enum.Material.CrackedLava)
	local lava = part({
		Name = "LavaGlow",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 32, 32),
		CFrame = CFrame.new(c.X, 43, c.Z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(255, 110, 30),
		Material = Enum.Material.Neon,
	})
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(70, 60, 60)
	smoke.Size = 40
	smoke.RiseVelocity = 20
	smoke.Opacity = 0.2
	smoke.Parent = lava
	-- Coulées de lave autour.
	for i = 1, 5 do
		local angle = i / 5 * math.pi * 2
		local from = c + Vector3.new(math.cos(angle) * 90, 0, math.sin(angle) * 90)
		local to = c + Vector3.new(math.cos(angle) * 170, 0, math.sin(angle) * 170)
		terrain:FillBlock(
			CFrame.lookAt((from + to) / 2 + Vector3.new(0, -1.5, 0), to + Vector3.new(0, -1.5, 0)),
			Vector3.new(6, 4, 80),
			Enum.Material.CrackedLava
		)
	end
	scatter(zone, 26, function(p)
		rock(p, Color3.fromRGB(45, 35, 32), random:NextNumber(3, 7))
	end)
	scatter(zone, 10, function(p)
		crystal(p, Color3.fromRGB(255, 120, 40), random:NextNumber(2, 4))
	end)
end

DECOR.Glace = function(zone: ZoneArea, _def: Config.Zone)
	local c = zone.Center
	for i = 1, 6 do
		local angle = i / 6 * math.pi * 2 + random:NextNumber(-0.2, 0.2)
		local distance = zone.Radius * random:NextNumber(0.6, 0.85)
		terrain:FillBall(
			c
				+ Vector3.new(
					math.cos(angle) * distance,
					-random:NextNumber(10, 30),
					math.sin(angle) * distance
				),
			random:NextNumber(45, 65),
			Enum.Material.Snow
		)
	end
	terrain:FillCylinder(CFrame.new(c.X, -1, c.Z), 2, 40, Enum.Material.Ice)
	scatter(zone, 30, function(p)
		local spike = part({
			Name = "IceSpike",
			Size = Vector3.new(2, random:NextNumber(4, 9), 2),
			CFrame = CFrame.new(p) * CFrame.Angles(random:NextNumber(-0.3, 0.3), random:NextNumber(0, 6), 0),
			Color = Color3.fromRGB(180, 225, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.25,
		})
		spike.Position += Vector3.new(0, spike.Size.Y * 0.35, 0)
	end)
	scatter(zone, 16, function(p)
		tree(p, Color3.fromRGB(230, 240, 250), 0.8, Enum.Material.Snow)
	end)
end

DECOR.Orage = function(zone: ZoneArea, def: Config.Zone)
	scatter(zone, 30, function(p)
		rock(p, Color3.fromRGB(55, 58, 75), random:NextNumber(3, 8))
	end)
	scatter(zone, 8, function(p)
		local height = random:NextNumber(14, 20)
		part({
			Name = "Rod",
			Size = Vector3.new(0.8, height, 0.8),
			Position = p + Vector3.new(0, height / 2, 0),
			Color = Color3.fromRGB(150, 150, 160),
			Material = Enum.Material.Metal,
		})
		local tip = part({
			Name = "RodTip",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 1.6,
			Position = p + Vector3.new(0, height, 0),
			Color = def.Decor,
			Material = Enum.Material.Neon,
		})
		local light = Instance.new("PointLight")
		light.Color = def.Decor
		light.Range = 18
		light.Parent = tip
	end)
end

DECOR.Brise = function(zone: ZoneArea, _def: Config.Zone)
	local c = zone.Center
	for _ = 1, 10 do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = zone.Radius + random:NextNumber(10, 60)
		cloud(
			c
				+ Vector3.new(
					math.cos(angle) * distance,
					random:NextNumber(-30, 15),
					math.sin(angle) * distance
				),
			random:NextNumber(14, 24)
		)
	end
	scatter(zone, 12, function(p)
		tree(p, Color3.fromRGB(150, 225, 200), 0.9)
	end)
	scatter(zone, 60, flower)
end

DECOR.Etoiles = function(zone: ZoneArea, def: Config.Zone)
	local c = zone.Center
	for _ = 1, 30 do
		part({
			Name = "Star",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * random:NextNumber(0.8, 2),
			Position = c + Vector3.new(
				random:NextNumber(-160, 160),
				random:NextNumber(20, 90),
				random:NextNumber(-160, 160)
			),
			Color = Color3.fromRGB(255, 250, 220),
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
		})
	end
	scatter(zone, 24, function(p)
		crystal(p, def.Decor:Lerp(Color3.new(1, 1, 1), random:NextNumber(0, 0.5)), random:NextNumber(3, 7))
	end)
end

DECOR.Prisme = function(zone: ZoneArea, _def: Config.Zone)
	local hues = { 0, 0.08, 0.16, 0.33, 0.5, 0.66, 0.8 }
	scatter(zone, 40, function(p)
		crystal(p, Color3.fromHSV(hues[random:NextInteger(1, #hues)], 0.6, 1), random:NextNumber(4, 12))
	end)
end

-- Abris : le monstre ne peut pas y entrer.
local function shelter(position: Vector3)
	for i = 1, 4 do
		part({
			Name = "Log",
			Size = Vector3.new(0.8, 0.8, 4),
			CFrame = CFrame.new(position + Vector3.new(0, 0.4, 0)) * CFrame.Angles(0, i * math.pi / 4, 0),
			Color = Color3.fromRGB(100, 70, 45),
			Material = Enum.Material.Wood,
		})
	end
	local fire = part({
		Name = "Campfire",
		Size = Vector3.new(1.5, 1.5, 1.5),
		Position = position + Vector3.new(0, 1.2, 0),
		Transparency = 1,
		CanCollide = false,
	})
	local flames = Instance.new("Fire")
	flames.Size = 4
	flames.Heat = 6
	flames.Parent = fire
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 170, 80)
	light.Range = SHELTER_RADIUS + 6
	light.Brightness = 2
	light.Parent = fire
	local ring = part({
		Name = "ShelterRing",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.2, SHELTER_RADIUS * 2, SHELTER_RADIUS * 2),
		CFrame = CFrame.new(position + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(255, 200, 120),
		Material = Enum.Material.Neon,
		Transparency = 0.85,
		CanCollide = false,
		CanQuery = false,
	})
	sign(ring, { "Abri" }, Vector3.new(0, 6, 0), 80)
	table.insert(WorldService.Shelters, position)
end

-- Courant ascendant : emmène vers une île volante (et un autre redescend).
local function lift(from: Vector3, to: Vector3, label: string)
	local pad = part({
		Name = "Lift",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 12, 12),
		CFrame = CFrame.new(from + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(140, 230, 255),
		Material = Enum.Material.Neon,
		Transparency = 0.2,
	})
	local wind = Instance.new("ParticleEmitter")
	wind.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	wind.Color = ColorSequence.new(Color3.fromRGB(200, 245, 255))
	wind.Lifetime = NumberRange.new(1.5, 2.5)
	wind.Rate = 30
	wind.Speed = NumberRange.new(14, 20)
	wind.EmissionDirection = Enum.NormalId.Right -- l'axe du cylindre pointe vers le haut
	wind.Parent = pad
	sign(pad, { label }, Vector3.new(0, 7, 0), 160)
	local cooldown: { [Player]: number } = {}
	pad.Touched:Connect(function(hit)
		local character = hit.Parent
		if not character or not character:IsA("Model") then
			return
		end
		local player = Players:GetPlayerFromCharacter(character)
		if not player or (cooldown[player] or 0) > os.clock() then
			return
		end
		cooldown[player] = os.clock() + 2
		character:PivotTo(CFrame.new(to + Vector3.new(0, 4, 0)))
	end)
end

local function zoneSign(def: Config.Zone, position: Vector3, index: number)
	local post = part({
		Name = "ZoneSign",
		Size = Vector3.new(1, 10, 1),
		Position = position + Vector3.new(0, 5, 0),
		Color = Color3.fromRGB(110, 80, 55),
		Material = Enum.Material.Wood,
	})
	local danger = string.rep("★", math.ceil(index / 2)) .. string.rep("☆", 5 - math.ceil(index / 2))
	sign(post, { def.Name, `Danger {danger}` }, Vector3.new(0, 8, 0), 140)
end

-- Le terrain qu'on vient de remplir n'est touché par les rayons qu'après une
-- mise à jour de la physique : on attend un peu avant de poser le décor.
local function waitForTerrain()
	for _ = 1, 5 do
		task.wait()
	end
	local deadline = os.clock() + 5
	while not groundHit(0, 0, 50) and os.clock() < deadline do
		task.wait(0.1)
	end
end

local function buildZones()
	for index, def in Config.Zones do
		local zone: ZoneArea = {
			Index = index,
			Name = def.Name,
			Center = def.Center,
			Radius = def.Radius,
			Floating = def.Floating == true,
		}
		table.insert(WorldService.Zones, zone)
		zoneGround(def)
		buildPath(def)
	end
	waitForTerrain()
	-- Le décor vient après tout le terrain (il se pose dessus).
	for index, def in Config.Zones do
		local zone = WorldService.Zones[index]
		local builder = DECOR[def.Theme]
		if builder then
			builder(zone, def)
		end
		for i = 1, 2 do
			local angle = random:NextNumber(0, math.pi * 2) + i * math.pi
			local position = WorldService:GroundAt(
				zone,
				zone.Center.X + math.cos(angle) * zone.Radius * 0.45,
				zone.Center.Z + math.sin(angle) * zone.Radius * 0.45
			)
			if position then
				shelter(position)
			end
		end
		if def.Floating then
			local below = flat(def.Center) + Vector3.new(0, 0, zone.Radius * 0.3)
			local hit = groundHit(below.X, below.Z, 120)
			local ground = if hit then hit.Position else below
			local top = WorldService:GroundAt(zone, def.Center.X, def.Center.Z + zone.Radius * 0.6)
				or def.Center
			lift(ground, top, "↑ " .. def.Name)
			lift(top + Vector3.new(0, 0, 12), ground + Vector3.new(14, 0, 0), "↓ Redescendre")
			zoneSign(def, ground + Vector3.new(10, 0, -8), index)
		else
			local direction = zoneDirection(def)
			local edge = flat(def.Center) - direction * (def.Radius + 6)
			local hit = groundHit(edge.X, edge.Z, 120)
			zoneSign(def, if hit then hit.Position else edge, index)
		end
	end
end

-- Village et parcelles -----------------------------------------------------

local function buildVillage()
	local spawnPoint = Instance.new("SpawnLocation")
	spawnPoint.Anchored = true
	spawnPoint.Size = Vector3.new(12, 1, 12)
	spawnPoint.Position = Vector3.new(0, 0.5, 0)
	spawnPoint.Color = Color3.fromRGB(255, 230, 140)
	spawnPoint.Material = Enum.Material.SmoothPlastic
	spawnPoint.Duration = 0
	spawnPoint.Parent = decor

	-- Fontaine et lanternes sur la place.
	part({
		Name = "Fountain",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(2, 14, 14),
		CFrame = CFrame.new(0, 1, 18) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(200, 195, 185),
		Material = Enum.Material.Cobblestone,
	})
	part({
		Name = "FountainWater",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 12, 12),
		CFrame = CFrame.new(0, 2.1, 18) * CFrame.Angles(0, 0, math.pi / 2),
		Color = Color3.fromRGB(90, 170, 230),
		Material = Enum.Material.Glass,
		Transparency = 0.3,
	})
	for i = 1, 8 do
		local angle = i / 8 * math.pi * 2
		local position =
			Vector3.new(math.cos(angle) * (PLAZA_RADIUS - 2), 0, math.sin(angle) * (PLAZA_RADIUS - 2))
		part({
			Name = "LampPost",
			Size = Vector3.new(0.6, 8, 0.6),
			Position = position + Vector3.new(0, 4, 0),
			Color = Color3.fromRGB(60, 55, 50),
			Material = Enum.Material.Metal,
		})
		local lamp = part({
			Name = "Lamp",
			Shape = Enum.PartType.Ball,
			Size = Vector3.one * 1.6,
			Position = position + Vector3.new(0, 8.5, 0),
			Color = Color3.fromRGB(255, 220, 150),
			Material = Enum.Material.Neon,
		})
		local light = Instance.new("PointLight")
		light.Color = lamp.Color
		light.Range = 16
		light.Parent = lamp
	end
	local villageSign = part({
		Name = "VillageSign",
		Size = Vector3.new(1, 1, 1),
		Position = Vector3.new(0, 10, -6),
		Transparency = 1,
		CanCollide = false,
	})
	sign(villageSign, { "Village", "Zone sûre" }, Vector3.zero, 60)

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = world

	for index = 1, PLOT_COUNT do
		local angle = (index - 0.5) / PLOT_COUNT * math.pi * 2
		local center = Vector3.new(math.cos(angle) * PLOT_RING, 0, math.sin(angle) * PLOT_RING)
		local frame = CFrame.lookAt(center, Vector3.zero)
		local model = Instance.new("Model")
		model.Name = "Plot" .. index

		local base = part({
			Name = "Base",
			Size = Vector3.new(PLOT_SIZE, 1, PLOT_SIZE),
			CFrame = frame * CFrame.new(0, 0.5, 0),
			Color = Color3.fromRGB(176, 146, 104),
			Material = Enum.Material.Ground,
			Parent = model,
		})
		model.PrimaryPart = base

		-- Clôture sur trois côtés, et une entrée côté place (-Z local).
		local half = PLOT_SIZE / 2
		for i = -half, half, 6.5 do
			for _, offset in { Vector3.new(i, 0, half), Vector3.new(-half, 0, i), Vector3.new(half, 0, i) } do
				part({
					Name = "Post",
					Size = Vector3.new(1, 4, 1),
					CFrame = frame * CFrame.new(offset + Vector3.new(0, 3, 0)),
					Color = Color3.fromRGB(240, 220, 120),
					Parent = model,
				})
			end
			if math.abs(i) > 9 then
				part({
					Name = "Post",
					Size = Vector3.new(1, 4, 1),
					CFrame = frame * CFrame.new(i, 3, -half),
					Color = Color3.fromRGB(240, 220, 120),
					Parent = model,
				})
			end
		end

		local signPost = part({
			Name = "Sign",
			Size = Vector3.new(1, 8, 1),
			CFrame = frame * CFrame.new(-12, 4, -half - 2),
			Color = Color3.fromRGB(120, 85, 55),
			Material = Enum.Material.Wood,
			Parent = model,
		})
		local label = sign(signPost, { "Parcelle libre" }, Vector3.new(0, 6, 0), 70)

		local creatures = Instance.new("Folder")
		creatures.Name = "Creatures"
		creatures.Parent = model

		model.Parent = plotsFolder

		table.insert(WorldService.Plots, {
			Index = index,
			Model = model,
			CFrame = frame * CFrame.new(0, 1, 0),
			Center = center + Vector3.new(0, 1, 0),
			Owner = nil,
			CreatureFolder = creatures,
			Sign = label,
		})
	end
end

local function setupLighting()
	Lighting.ClockTime = 14.5
	Lighting.Brightness = 2.2
	Lighting.OutdoorAmbient = Color3.fromRGB(140, 140, 150)
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.28
	atmosphere.Offset = 0.15
	atmosphere.Color = Color3.fromRGB(200, 215, 235)
	atmosphere.Decay = Color3.fromRGB(110, 130, 160)
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting
end

-- API --------------------------------------------------------------------

-- Position (au sol) de la place n° slot dans une parcelle.
function WorldService:SlotPosition(plot: Plot, slot: number): Vector3
	local col = (slot - 1) % SLOT_COLUMNS
	local row = math.floor((slot - 1) / SLOT_COLUMNS)
	return (plot.CFrame * CFrame.new(-20 + col * SLOT_SPACING, 0, 18 - row * SLOT_SPACING)).Position
end

function WorldService:GetPlot(player: Player): Plot?
	for _, plot in WorldService.Plots do
		if plot.Owner == player then
			return plot
		end
	end
	return nil
end

-- Zone dans laquelle se trouve une position, ou nil (village, entre les zones).
function WorldService:ZoneAt(position: Vector3): ZoneArea?
	for _, zone in WorldService.Zones do
		local distance = (flat(position) - flat(zone.Center)).Magnitude
		if distance <= zone.Radius then
			if zone.Floating then
				if position.Y > zone.Center.Y - 30 then
					return zone
				end
			elseif position.Y < 120 then
				return zone
			end
		end
	end
	return nil
end

-- Le village et les abris protègent du monstre.
function WorldService:IsSafe(position: Vector3): boolean
	if flat(position).Magnitude < VILLAGE_RADIUS and position.Y < 60 then
		return true
	end
	for _, shelterPosition in WorldService.Shelters do
		if (position - shelterPosition).Magnitude < SHELTER_RADIUS then
			return true
		end
	end
	return false
end

local function sendHome(player: Player)
	local plot = WorldService:GetPlot(player)
	local character = player.Character
	if plot and character then
		local entrance = plot.CFrame * CFrame.new(0, 3, -PLOT_SIZE / 2 - 6)
		character:PivotTo(CFrame.lookAt(entrance.Position, Vector3.new(0, entrance.Y, 0)))
	end
end
WorldService.SendHome = sendHome

local function assignPlot(player: Player)
	for _, plot in WorldService.Plots do
		if not plot.Owner then
			plot.Owner = player
			plot.Sign.Text = "Parcelle de\n" .. player.DisplayName
			player:SetAttribute("Plot", plot.Index)
			break
		end
	end
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart")
		task.wait()
		sendHome(player)
	end)
	if player.Character then
		sendHome(player)
	end
end

function WorldService:Init()
	world = Instance.new("Folder")
	world.Name = "World"
	decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = world
	world.Parent = workspace

	setupLighting()
	buildContinent()
	buildVillageGround()
	buildZones()
	buildVillage()
end

function WorldService:Start()
	Players.PlayerAdded:Connect(assignPlot)
	for _, player in Players:GetPlayers() do
		assignPlot(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		for _, plot in WorldService.Plots do
			if plot.Owner == player then
				plot.Owner = nil
				plot.Sign.Text = "Parcelle libre"
				plot.CreatureFolder:ClearAllChildren()
			end
		end
	end)
end

return WorldService
