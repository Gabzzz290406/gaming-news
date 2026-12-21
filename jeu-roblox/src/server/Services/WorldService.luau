--!strict
-- Construit la carte au lancement du serveur, dans le style « low-poly pastel »
-- (voir server/World/StyleKit et blender/style_test.py) : une grande cuvette
-- FERMÉE par une ceinture de falaises. Au centre, le village et sa place en
-- dalles avec les parcelles ; tout autour, 9 zones (dont 2 îles volantes, un
-- plateau et un cratère), reliées au village par des chemins de dalles.
-- Attribue aussi une parcelle à chaque joueur.
--
-- Vue de dessus (Z vers le bas) :
--            Plaines        Pics Gelés       Vallée de Braise
--               (île : Hautes Brises)   (île : Cimes Étoilées)
--     Forêt Lumineuse      VILLAGE                    Lagon Profond
--   Faille Prismatique      Prairie Douce

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage.Shared.Config)
local StyleKit = require(ServerScriptService.Server.World.StyleKit)

local WORLD_RADIUS = 860 -- les falaises qui ferment la carte commencent ici
local VILLAGE_RADIUS = 130
local PLAZA_RADIUS = 50
local PLOT_RING = 90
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

local world: Folder
local ground: Folder -- le sol sur lequel on marche (les rayons ne touchent que lui)
local decor: Folder
local random = StyleKit.Random
local palette = StyleKit.Palette

-- Outils ------------------------------------------------------------------

local function part(props: { [string]: any }): Part
	return StyleKit.part(props.Parent or decor, props)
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

-- Premier morceau de sol sous (x, z) en partant de fromY.
local function groundHit(x: number, z: number, fromY: number): RaycastResult?
	return workspace:Raycast(Vector3.new(x, fromY, z), Vector3.new(0, -fromY - 200, 0), rayParams)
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
	if not lenient and (hit.Instance:GetAttribute("Water") or hit.Normal.Y < 0.7) then
		return nil
	end
	if zone.Floating and hit.Position.Y < zone.Center.Y - 12 then
		return nil
	end
	return hit.Position
end

-- Sol ---------------------------------------------------------------------

local function floor(center: Vector3, radius: number, top: number, color: Color3, thickness: number?): Part
	local p = StyleKit.disc(ground, center, radius, top, thickness or 2, color, "Floor")
	return p
end

local function water(center: Vector3, radius: number, top: number)
	local p = StyleKit.disc(ground, center, radius, top, 0.6, palette.Water, "Water")
	p.Transparency = 0.15
	p.CanCollide = false
	p:SetAttribute("Water", true)
	-- Fond un peu plus bas : on marche « dans » l'eau.
	StyleKit.disc(decor, center, radius, top - 1.6, 1, Color3.fromRGB(60, 150, 170), "WaterBed")
end

local function zoneDirection(zone: Config.Zone): Vector3
	return flat(zone.Center).Unit
end

-- Chemin de dalles du village jusqu'au bord de la zone.
local function path(zone: Config.Zone)
	if zone.Floating then
		return
	end
	local direction = zoneDirection(zone)
	local right = Vector3.new(-direction.Z, 0, direction.X)
	local startDistance = PLAZA_RADIUS + 2
	local stop = (flat(zone.Center)).Magnitude - zone.Radius + 6
	if zone.Center.Y > 0 then
		stop -= 110 -- la rampe du plateau commence ici
	end
	local distance = startDistance
	while distance < stop do
		local length = math.min(random:NextNumber(6, 9), stop - distance)
		for side = -1, 1, 2 do
			local center = direction * (distance + length / 2) + right * side * 2.9
			StyleKit.part(ground, {
				Name = "PathSlab",
				Size = Vector3.new(5, 1, length - 0.8),
				CFrame = CFrame.lookAt(
					center + Vector3.new(0, 0.25, 0),
					center + direction + Vector3.new(0, 0.25, 0)
				) * CFrame.Angles(0, random:NextNumber(-0.03, 0.03), 0),
				Color = StyleKit.pick(palette.Stone),
			})
		end
		distance += length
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

-- Quelques amas de falaises en bordure de zone (frontières naturelles).
local function borderCliffs(zone: ZoneArea, count: number, height: number)
	local toVillage = -flat(zone.Center).Unit
	for i = 1, count do
		local angle = i / count * math.pi * 2 + random:NextNumber(-0.1, 0.1)
		local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
		if direction:Dot(toVillage) < 0.75 then -- on laisse l'entrée libre côté village
			local position = zone.Center + direction * (zone.Radius + random:NextNumber(-4, 8))
			StyleKit.cliffCluster(
				decor,
				Vector3.new(position.X, zone.Center.Y, position.Z),
				angle,
				height * random:NextNumber(0.6, 1.3)
			)
		end
	end
end

DECOR.Prairie = function(zone: ZoneArea, def: Config.Zone)
	borderCliffs(zone, 18, 16)
	for _ = 1, 6 do
		local spot = WorldService:RandomGround(zone, random, 30)
		if spot then
			StyleKit.cliffCluster(
				decor,
				spot,
				random:NextNumber(0, 6),
				random:NextNumber(6, 10),
				random:NextNumber(16, 24)
			)
		end
	end
	scatter(zone, 140, function(p)
		StyleKit.flower(decor, p)
	end)
	scatter(zone, 16, function(p)
		StyleKit.tree(decor, p, def.Decor, random:NextNumber(0.9, 1.2))
	end)
	scatter(zone, 10, function(p)
		StyleKit.rock(decor, p, random:NextNumber(2, 4))
	end)
end

DECOR.Foret = function(zone: ZoneArea, def: Config.Zone)
	borderCliffs(zone, 18, 20)
	scatter(zone, 70, function(p)
		StyleKit.tree(
			decor,
			p,
			def.Decor:Lerp(Color3.fromRGB(40, 170, 140), random:NextNumber(0, 0.4)),
			random:NextNumber(1.3, 2)
		)
	end)
	scatter(zone, 40, function(p)
		local cap = part({
			Name = "Mushroom",
			Size = Vector3.new(2.2, 1.2, 2.2),
			CFrame = CFrame.new(p + Vector3.new(0, 2, 0)) * CFrame.Angles(0, random:NextNumber(0, 1.5), 0),
			Color = Color3.fromRGB(110, 220, 255):Lerp(Color3.fromRGB(200, 140, 255), random:NextNumber()),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		part({
			Name = "Stem",
			Size = Vector3.new(0.6, 1.6, 0.6),
			Position = p + Vector3.new(0, 0.8, 0),
			Color = Color3.fromRGB(235, 230, 215),
			CanCollide = false,
		})
		local light = Instance.new("PointLight")
		light.Color = cap.Color
		light.Range = 10
		light.Brightness = 0.6
		light.Parent = cap
	end)
end

DECOR.Lagon = function(zone: ZoneArea)
	local c = zone.Center
	local pond = c + Vector3.new(50, 0, 0)
	local radius = zone.Radius * 0.7
	water(pond, radius, 0.9)
	for _ = 1, 30 do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = math.sqrt(random:NextNumber()) * (radius - 6)
		local p = pond + Vector3.new(math.cos(angle) * distance, 0.8, math.sin(angle) * distance)
		if random:NextNumber() < 0.6 then
			StyleKit.lily(decor, p)
		else
			StyleKit.cliffCluster(
				decor,
				p - Vector3.new(0, 2, 0),
				angle,
				random:NextNumber(3, 6),
				random:NextNumber(5, 9)
			)
		end
	end
	borderCliffs(zone, 22, 18)
	scatter(zone, 14, function(p)
		StyleKit.tree(decor, p, Color3.fromRGB(90, 180, 110), random:NextNumber(1, 1.3))
	end)
end

DECOR.Volcan = function(zone: ZoneArea)
	local c = zone.Center
	-- Volcan en paliers, avec de la lave au sommet.
	local top = 0
	for level = 0, 6 do
		local radius = 80 - level * 11
		local height = 10
		local disc = StyleKit.disc(
			decor,
			c,
			radius,
			top + height,
			height,
			Color3.fromRGB(70, 56, 80):Lerp(Color3.fromRGB(100, 80, 110), level / 6),
			"Volcano"
		)
		disc.Shape = Enum.PartType.Cylinder
		top += height
	end
	local lava = StyleKit.disc(decor, c, 12, top + 0.3, 0.6, Color3.fromRGB(255, 120, 50), "Lava")
	lava.Material = Enum.Material.Neon
	local smoke = Instance.new("Smoke")
	smoke.Color = Color3.fromRGB(90, 80, 100)
	smoke.Size = 30
	smoke.RiseVelocity = 16
	smoke.Opacity = 0.15
	smoke.Parent = lava
	for i = 1, 6 do
		local angle = i / 6 * math.pi * 2
		local from = c + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 85
		part({
			Name = "LavaCrack",
			Size = Vector3.new(2, 0.3, 70),
			CFrame = CFrame.lookAt(
				from + Vector3.new(0, 0.45, 0),
				from + Vector3.new(math.cos(angle), 0, math.sin(angle)) + Vector3.new(0, 0.45, 0)
			) * CFrame.new(0, 0, -35),
			Color = Color3.fromRGB(255, 110, 40),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	borderCliffs(zone, 22, 22)
	scatter(zone, 20, function(p)
		StyleKit.rock(decor, p, random:NextNumber(3, 7), Color3.fromRGB(60, 50, 70))
	end)
end

DECOR.Glace = function(zone: ZoneArea)
	local c = zone.Center
	for i = 1, 7 do
		local angle = i / 7 * math.pi * 2 + random:NextNumber(-0.2, 0.2)
		local distance = zone.Radius * random:NextNumber(0.55, 0.85)
		StyleKit.cliffCluster(
			decor,
			c + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance),
			angle,
			random:NextNumber(30, 55),
			random:NextNumber(26, 40)
		)
	end
	local ice = StyleKit.disc(ground, c, 36, 0.7, 0.6, Color3.fromRGB(190, 230, 255), "Ice")
	ice.Material = Enum.Material.Glass
	ice.Transparency = 0.2
	borderCliffs(zone, 18, 24)
	scatter(zone, 30, function(p)
		local spike = part({
			Name = "IceSpike",
			Size = Vector3.new(2, random:NextNumber(4, 9), 2),
			CFrame = CFrame.new(p) * CFrame.Angles(random:NextNumber(-0.3, 0.3), random:NextNumber(0, 6), 0),
			Color = Color3.fromRGB(180, 225, 255),
			Material = Enum.Material.Glass,
			Transparency = 0.2,
		})
		spike.Position += Vector3.new(0, spike.Size.Y * 0.35, 0)
	end)
	scatter(zone, 14, function(p)
		StyleKit.tree(decor, p, Color3.fromRGB(235, 245, 255), random:NextNumber(0.9, 1.2))
	end)
end

DECOR.Orage = function(zone: ZoneArea, def: Config.Zone)
	scatter(zone, 26, function(p)
		StyleKit.rock(decor, p, random:NextNumber(3, 8), Color3.fromRGB(70, 72, 100))
	end)
	scatter(zone, 8, function(p)
		local height = random:NextNumber(14, 20)
		part({
			Name = "Rod",
			Size = Vector3.new(0.8, height, 0.8),
			Position = p + Vector3.new(0, height / 2, 0),
			Color = Color3.fromRGB(150, 150, 170),
		})
		local tip = part({
			Name = "RodTip",
			Size = Vector3.one * 1.8,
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

DECOR.Brise = function(zone: ZoneArea)
	local c = zone.Center
	for _ = 1, 10 do
		local angle = random:NextNumber(0, math.pi * 2)
		local distance = zone.Radius + random:NextNumber(10, 60)
		StyleKit.cloud(
			decor,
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
		StyleKit.tree(decor, p, Color3.fromRGB(150, 225, 200), random:NextNumber(0.9, 1.2))
	end)
	scatter(zone, 60, function(p)
		StyleKit.flower(decor, p)
	end)
end

DECOR.Etoiles = function(zone: ZoneArea, def: Config.Zone)
	local c = zone.Center
	for _ = 1, 30 do
		part({
			Name = "Star",
			Size = Vector3.one * random:NextNumber(0.8, 2),
			CFrame = CFrame.new(
				c
					+ Vector3.new(
						random:NextNumber(-160, 160),
						random:NextNumber(20, 90),
						random:NextNumber(-160, 160)
					)
			) * CFrame.Angles(0.6, 0.6, 0),
			Color = Color3.fromRGB(255, 250, 220),
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
		})
	end
	scatter(zone, 24, function(p)
		StyleKit.crystal(
			decor,
			p,
			def.Decor:Lerp(Color3.new(1, 1, 1), random:NextNumber(0, 0.5)),
			random:NextNumber(3, 7)
		)
	end)
end

DECOR.Prisme = function(zone: ZoneArea)
	-- Le cratère : une couronne de falaises, ouverte côté village.
	borderCliffs(zone, 34, 34)
	local hues = { 0, 0.08, 0.16, 0.33, 0.5, 0.66, 0.8 }
	scatter(zone, 40, function(p)
		StyleKit.crystal(
			decor,
			p,
			Color3.fromHSV(hues[random:NextInteger(1, #hues)], 0.55, 1),
			random:NextNumber(4, 12)
		)
	end)
end

-- Sol de chaque zone.
local function zoneGround(def: Config.Zone)
	local c = def.Center
	if def.Floating then
		floor(c, def.Radius, c.Y, def.Ground, 6)
		for k = 1, 6 do
			StyleKit.disc(
				decor,
				c,
				def.Radius * (1 - k * 0.14),
				c.Y - 6 - (k - 1) * 7,
				7,
				StyleKit.pick(palette.Cliff),
				"IslandRock"
			)
		end
	elseif c.Y > 0 then
		-- Plateau : un grand bloc avec des falaises autour et une rampe côté village.
		floor(c, def.Radius, c.Y, def.Ground, c.Y + 2)
		for i = 1, 30 do
			local angle = i / 30 * math.pi * 2
			local edge = c + Vector3.new(math.cos(angle), 0, math.sin(angle)) * (def.Radius - 6)
			StyleKit.cliffCluster(
				decor,
				Vector3.new(edge.X, 0, edge.Z),
				angle,
				c.Y + random:NextNumber(-4, 6),
				random:NextNumber(18, 26)
			)
		end
		local direction = zoneDirection(def)
		local topPoint = flat(c) - direction * (def.Radius - 10)
		local bottomPoint = topPoint - direction * 110
		local middle = (topPoint + bottomPoint) / 2 + Vector3.new(0, c.Y / 2, 0)
		local ramp = Instance.new("WedgePart")
		ramp.Name = "Ramp"
		ramp.Anchored = true
		ramp.Material = Enum.Material.SmoothPlastic
		ramp.Color = def.Ground
		ramp.Size = Vector3.new(26, c.Y, 112)
		-- Le haut d'un coin est du côté +Z : on tourne +Z vers le plateau.
		ramp.CFrame = CFrame.lookAt(middle, middle - direction)
		ramp.Parent = ground
	else
		floor(c, def.Radius, 0.4, def.Ground)
	end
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
		path(def)
	end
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
			local base = if hit then hit.Position else below
			local top = WorldService:GroundAt(zone, def.Center.X, def.Center.Z + zone.Radius * 0.6)
				or def.Center
			lift(base, top, "↑ " .. def.Name)
			lift(top + Vector3.new(0, 0, 12), base + Vector3.new(14, 0, 0), "↓ Redescendre")
			zoneSign(def, base + Vector3.new(10, 0, -8), index)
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
	spawnPoint.Position = Vector3.new(0, 1.2, 0)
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
		Color = palette.Stone[1],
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
			Vector3.new(math.cos(angle) * (PLAZA_RADIUS - 2), 0.8, math.sin(angle) * (PLAZA_RADIUS - 2))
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
	Lighting.Brightness = 2.4
	Lighting.Ambient = Color3.fromRGB(120, 115, 150)
	Lighting.OutdoorAmbient = Color3.fromRGB(165, 160, 200)
	Lighting.EnvironmentDiffuseScale = 0.6
	local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
	atmosphere.Density = 0.18
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(205, 210, 245)
	atmosphere.Decay = Color3.fromRGB(150, 150, 200)
	atmosphere.Haze = 0.6
	atmosphere.Parent = Lighting
	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
	bloom.Intensity = 0.5
	bloom.Size = 30
	bloom.Threshold = 1.6
	bloom.Parent = Lighting
	local grading = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
		or Instance.new("ColorCorrectionEffect")
	grading.Saturation = 0.08
	grading.TintColor = Color3.fromRGB(250, 246, 255)
	grading.Parent = Lighting
end

-- La carte est fermée : grande ceinture de falaises et murs invisibles derrière.
local function buildEnclosure()
	floor(Vector3.zero, WORLD_RADIUS + 40, 0, StyleKit.pick(palette.Grass), 4)
	StyleKit.cliffRing(decor, Vector3.zero, WORLD_RADIUS, 60, 2)
	local wallRadius = WORLD_RADIUS + 90
	local count = 48
	for i = 1, count do
		local angle = i / count * math.pi * 2
		local position = Vector3.new(math.cos(angle), 0, math.sin(angle)) * wallRadius
		part({
			Name = "Boundary",
			Size = Vector3.new(2 * math.pi * wallRadius / count + 4, 600, 4),
			CFrame = CFrame.lookAt(position + Vector3.new(0, 300, 0), Vector3.new(0, 300, 0)),
			Transparency = 1,
			CanQuery = false,
		})
	end
end

local function buildVillageGround()
	floor(Vector3.zero, VILLAGE_RADIUS, 0.4, palette.Grass[2])
	StyleKit.slabPlaza(ground, Vector3.zero, 0.8, PLAZA_RADIUS)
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
	ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = world
	decor = Instance.new("Folder")
	decor.Name = "Decor"
	decor.Parent = world
	world.Parent = workspace

	setupLighting()
	buildEnclosure()
	buildVillageGround()
	rayParams.FilterDescendantsInstances = { ground }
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
