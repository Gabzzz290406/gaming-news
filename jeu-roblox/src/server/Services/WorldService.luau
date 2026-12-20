--!strict
-- Construit la carte au lancement du serveur (sol, zones, portes, décor, parcelles)
-- et attribue une parcelle à chaque joueur.
--
-- Vue de dessus (X vers la droite) :
--   [parcelles + point d'apparition] | zone 1 | porte | zone 2 | porte | zone 3 ...

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local ZONE_WIDTH = 200
local DEPTH = 240
local FIRST_ZONE_X = 60
local HUB_START_X = -210
local PLOT_SIZE = 64
local PLOT_CENTERS = {
	Vector3.new(-60, 0, -80),
	Vector3.new(-60, 0, 0),
	Vector3.new(-60, 0, 80),
	Vector3.new(-150, 0, -80),
	Vector3.new(-150, 0, 0),
	Vector3.new(-150, 0, 80),
}
local SLOT_COLUMNS = 6
local SLOT_SPACING = 9

export type ZoneArea = {
	Index: number,
	Name: string,
	Min: Vector3,
	Max: Vector3,
	Gate: BasePart?,
}

export type Plot = {
	Index: number,
	Model: Model,
	Center: Vector3,
	Owner: Player?,
	CreatureFolder: Folder,
	Sign: TextLabel,
}

local WorldService = {}

WorldService.Zones = {} :: { ZoneArea }
WorldService.Plots = {} :: { Plot }

local world: Folder
local random = Random.new(2026)

local function part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(p :: any)[key] = value
	end
	return p
end

local function wall(parent: Instance, center: Vector3, size: Vector3)
	part({
		Name = "Wall",
		Size = size,
		Position = center,
		Transparency = 1,
		CanQuery = false,
		Parent = parent,
	})
end

local function tree(parent: Instance, position: Vector3, leaves: Color3)
	local height = random:NextNumber(8, 14)
	part({
		Name = "Trunk",
		Size = Vector3.new(1.6, height, 1.6),
		Position = position + Vector3.new(0, height / 2, 0),
		Color = Color3.fromRGB(110, 75, 45),
		Material = Enum.Material.Wood,
		Parent = parent,
	})
	part({
		Name = "Leaves",
		Shape = Enum.PartType.Ball,
		Size = Vector3.one * random:NextNumber(7, 11),
		Position = position + Vector3.new(0, height + 2, 0),
		Color = leaves,
		Material = Enum.Material.Grass,
		Parent = parent,
	})
end

local function rock(parent: Instance, position: Vector3, color: Color3)
	local size = random:NextNumber(3, 7)
	part({
		Name = "Rock",
		Size = Vector3.new(size, size * 0.7, size * 1.1),
		CFrame = CFrame.new(position + Vector3.new(0, size * 0.3, 0))
			* CFrame.Angles(0, random:NextNumber(0, 6.28), 0.2),
		Color = color,
		Material = Enum.Material.Slate,
		Parent = parent,
	})
end

local function sign(parent: BasePart, lines: { string }, offset: Vector3): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 70)
	gui.StudsOffsetWorldSpace = offset
	gui.MaxDistance = 200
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

local function buildZones()
	local folder = Instance.new("Folder")
	folder.Name = "Zones"
	folder.Parent = world

	for index, zone in Config.Zones do
		local x0 = FIRST_ZONE_X + (index - 1) * ZONE_WIDTH
		local zoneFolder = Instance.new("Folder")
		zoneFolder.Name = zone.Name
		zoneFolder.Parent = folder

		part({
			Name = "Ground",
			Size = Vector3.new(ZONE_WIDTH, 2, DEPTH),
			Position = Vector3.new(x0 + ZONE_WIDTH / 2, -1, 0),
			Color = zone.Ground,
			Material = Enum.Material.Grass,
			Parent = zoneFolder,
		})

		for _ = 1, 22 do
			local position = Vector3.new(
				random:NextNumber(x0 + 10, x0 + ZONE_WIDTH - 10),
				0,
				random:NextNumber(-DEPTH / 2 + 8, DEPTH / 2 - 8)
			)
			if math.abs(position.Z) > 8 then -- garde un chemin libre au milieu
				if random:NextNumber() < 0.6 then
					tree(zoneFolder, position, zone.Decor)
				else
					rock(zoneFolder, position, zone.Decor:Lerp(Color3.fromRGB(120, 120, 120), 0.6))
				end
			end
		end

		local gate: BasePart? = nil
		if index > 1 then
			local g = part({
				Name = "Gate",
				Size = Vector3.new(2, 40, DEPTH),
				Position = Vector3.new(x0, 20, 0),
				Color = zone.Decor,
				Material = Enum.Material.ForceField,
				Transparency = 0.3,
				Parent = zoneFolder,
			})
			g:SetAttribute("ZoneIndex", index)
			sign(g, { zone.Name, Config.FormatMoney(zone.Price) }, Vector3.new(-2, -10, 0))

			local promptPoint = Instance.new("Attachment")
			promptPoint.Name = "PromptPoint"
			promptPoint.Position = Vector3.new(-2, -16, 0)
			promptPoint.Parent = g
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "UnlockPrompt"
			prompt.ActionText = "Débloquer (" .. Config.FormatMoney(zone.Price) .. ")"
			prompt.ObjectText = zone.Name
			prompt.HoldDuration = 0.5
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.Parent = promptPoint
			gate = g
		else
			local entrance = part({
				Name = "ZoneSign",
				Size = Vector3.new(1, 1, 1),
				Position = Vector3.new(x0 + 4, 8, 0),
				Transparency = 1,
				CanCollide = false,
				Parent = zoneFolder,
			})
			sign(entrance, { zone.Name }, Vector3.zero)
		end

		table.insert(WorldService.Zones, {
			Index = index,
			Name = zone.Name,
			Min = Vector3.new(x0, 0, -DEPTH / 2),
			Max = Vector3.new(x0 + ZONE_WIDTH, 0, DEPTH / 2),
			Gate = gate,
		})
	end

	-- Bords de la carte.
	local endX = FIRST_ZONE_X + #Config.Zones * ZONE_WIDTH
	local length = endX - HUB_START_X
	local midX = (endX + HUB_START_X) / 2
	wall(folder, Vector3.new(midX, 25, DEPTH / 2 + 1), Vector3.new(length, 50, 2))
	wall(folder, Vector3.new(midX, 25, -DEPTH / 2 - 1), Vector3.new(length, 50, 2))
	wall(folder, Vector3.new(endX + 1, 25, 0), Vector3.new(2, 50, DEPTH))
	wall(folder, Vector3.new(HUB_START_X - 1, 25, 0), Vector3.new(2, 50, DEPTH))
end

local function buildHub()
	local hub = Instance.new("Folder")
	hub.Name = "Hub"
	hub.Parent = world

	part({
		Name = "Ground",
		Size = Vector3.new(FIRST_ZONE_X - HUB_START_X, 2, DEPTH),
		Position = Vector3.new((FIRST_ZONE_X + HUB_START_X) / 2, -1, 0),
		Color = Color3.fromRGB(150, 200, 120),
		Material = Enum.Material.Grass,
		Parent = hub,
	})

	local spawnPoint = Instance.new("SpawnLocation")
	spawnPoint.Anchored = true
	spawnPoint.Size = Vector3.new(10, 1, 10)
	spawnPoint.Position = Vector3.new(25, 0.5, 0)
	spawnPoint.Color = Color3.fromRGB(255, 230, 140)
	spawnPoint.Material = Enum.Material.SmoothPlastic
	spawnPoint.Duration = 0
	spawnPoint.Parent = hub

	local plotsFolder = Instance.new("Folder")
	plotsFolder.Name = "Plots"
	plotsFolder.Parent = world

	for index, center in PLOT_CENTERS do
		local model = Instance.new("Model")
		model.Name = "Plot" .. index

		local base = part({
			Name = "Base",
			Size = Vector3.new(PLOT_SIZE, 1, PLOT_SIZE),
			Position = center + Vector3.new(0, 0.5, 0),
			Color = Color3.fromRGB(170, 140, 100),
			Material = Enum.Material.Ground,
			Parent = model,
		})
		model.PrimaryPart = base

		-- Clôture, avec une ouverture côté zones (+X).
		local half = PLOT_SIZE / 2
		for i = -half, half, 8 do
			for _, post in { Vector3.new(i, 0, -half), Vector3.new(i, 0, half), Vector3.new(-half, 0, i) } do
				part({
					Name = "Post",
					Size = Vector3.new(1, 4, 1),
					Position = center + post + Vector3.new(0, 3, 0),
					Color = Color3.fromRGB(240, 220, 120),
					Parent = model,
				})
			end
			if math.abs(i) > 10 then
				part({
					Name = "Post",
					Size = Vector3.new(1, 4, 1),
					Position = center + Vector3.new(half, 3, i),
					Color = Color3.fromRGB(240, 220, 120),
					Parent = model,
				})
			end
		end

		local signPost = part({
			Name = "Sign",
			Size = Vector3.new(1, 8, 1),
			Position = center + Vector3.new(half + 2, 4, -14),
			Color = Color3.fromRGB(120, 85, 55),
			Material = Enum.Material.Wood,
			Parent = model,
		})
		local label = sign(signPost, { "Parcelle libre" }, Vector3.new(0, 6, 0))

		local creatures = Instance.new("Folder")
		creatures.Name = "Creatures"
		creatures.Parent = model

		model.Parent = plotsFolder

		table.insert(WorldService.Plots, {
			Index = index,
			Model = model,
			Center = center + Vector3.new(0, 1, 0),
			Owner = nil,
			CreatureFolder = creatures,
			Sign = label,
		})
	end
end

-- Position (au sol) de la place n° slot dans une parcelle.
function WorldService:SlotPosition(plot: Plot, slot: number): Vector3
	local col = (slot - 1) % SLOT_COLUMNS
	local row = math.floor((slot - 1) / SLOT_COLUMNS)
	return plot.Center + Vector3.new(-22.5 + col * SLOT_SPACING, 0, -18 + row * SLOT_SPACING)
end

function WorldService:GetPlot(player: Player): Plot?
	for _, plot in WorldService.Plots do
		if plot.Owner == player then
			return plot
		end
	end
	return nil
end

-- Zone dans laquelle se trouve une position, ou nil (parcelles, hub).
function WorldService:ZoneAt(position: Vector3): ZoneArea?
	for _, zone in WorldService.Zones do
		if
			position.X >= zone.Min.X
			and position.X <= zone.Max.X
			and position.Z >= zone.Min.Z
			and position.Z <= zone.Max.Z
		then
			return zone
		end
	end
	return nil
end

local function sendHome(player: Player)
	local plot = WorldService:GetPlot(player)
	local character = player.Character
	if plot and character then
		character:PivotTo(
			CFrame.lookAt(plot.Center + Vector3.new(20, 4, 0), plot.Center + Vector3.new(60, 4, 0))
		)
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
	buildHub()
	buildZones()
	world.Parent = workspace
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
