--!strict
-- Créatures sauvages : elles apparaissent dans les zones, se promènent, s'enfuient
-- parfois quand un joueur approche, et se capturent en maintenant E.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local CreatureModel = require(ReplicatedStorage.Shared.CreatureModel)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local EnclosureService = require(script.Parent.EnclosureService)
local WorldService = require(script.Parent.WorldService)

local SPAWN_INTERVAL = 3
local MARGIN = 12
local WALK_SPEED = 5
local FLEE_SPEED = 20
local FLEE_RADIUS = 16
local FLEE_TIME = 2.5
local CALM_TIME = 6
local CAPTURE_DISTANCE = 10

type Wild = {
	Name: string,
	Model: Model,
	Zone: WorldService.ZoneArea,
	Position: Vector3,
	Target: Vector3,
	Speed: number,
	PauseUntil: number,
	FleeUntil: number,
	CalmUntil: number,
	Holders: { [Player]: number }, -- joueurs en train de maintenir E, et depuis quand
	Taken: boolean,
}

local WildService = {}

local notify: RemoteEvent
local folder: Folder
local wilds: { Wild } = {}
local random = Random.new()

local function randomPoint(zone: WorldService.ZoneArea): Vector3
	return Vector3.new(
		random:NextNumber(zone.Min.X + MARGIN, zone.Max.X - MARGIN),
		0,
		random:NextNumber(zone.Min.Z + MARGIN, zone.Max.Z - MARGIN)
	)
end

local function clampToZone(zone: WorldService.ZoneArea, point: Vector3): Vector3
	return Vector3.new(
		math.clamp(point.X, zone.Min.X + MARGIN, zone.Max.X - MARGIN),
		0,
		math.clamp(point.Z, zone.Min.Z + MARGIN, zone.Max.Z - MARGIN)
	)
end

-- Tire une créature au hasard parmi celles de la zone, selon la rareté.
local function pickCreature(zoneIndex: number): string
	local spawns = Config.Zones[zoneIndex].Spawns
	local total = 0
	for _, name in spawns do
		total += Config.Rarities[Config.Creatures[name].Rarity].SpawnWeight
	end
	local roll = random:NextNumber(0, total)
	for _, name in spawns do
		roll -= Config.Rarities[Config.Creatures[name].Rarity].SpawnWeight
		if roll <= 0 then
			return name
		end
	end
	return spawns[1]
end

local function remove(wild: Wild)
	wild.Taken = true
	local index = table.find(wilds, wild)
	if index then
		table.remove(wilds, index)
	end
	wild.Model:Destroy()
end

local function tryCapture(wild: Wild, player: Player)
	if wild.Taken then
		return
	end
	local data = DataService:Get(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not data or not root then
		return
	end
	if wild.Zone.Index > data.Zones then
		return
	end
	if (root.Position - wild.Position).Magnitude > CAPTURE_DISTANCE + 4 then
		return
	end
	-- Vérifie que le joueur a vraiment maintenu E assez longtemps.
	local started = wild.Holders[player]
	local needed = Config.CaptureTimeOf(wild.Name, data.NetLevel)
	if not started or os.clock() - started < needed * 0.85 then
		return
	end
	if not EnclosureService:HasRoom(player) then
		notify:FireClient(player, "Ton enclos est plein ! Agrandis-le ou revends une créature.", "Error")
		return
	end

	EnclosureService:Add(player, wild.Name)
	local rarity = Config.Creatures[wild.Name].Rarity
	notify:FireClient(player, `Tu as capturé {wild.Name} ({rarity}) !`, rarity)
	if Config.Rarities[rarity].Announce then
		notify:FireAllClients(`{player.DisplayName} a capturé {wild.Name} ({rarity}) !`, rarity)
	end
	remove(wild)
end

local function spawnWild(zone: WorldService.ZoneArea)
	local name = pickCreature(zone.Index)
	local model = CreatureModel.Build(name)
	CreatureModel.AddLabel(model)

	local position = randomPoint(zone)
	local wild: Wild = {
		Name = name,
		Model = model,
		Zone = zone,
		Position = position,
		Target = randomPoint(zone),
		Speed = WALK_SPEED,
		PauseUntil = 0,
		FleeUntil = 0,
		CalmUntil = 0,
		Holders = {},
		Taken = false,
	}

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "CapturePrompt"
	prompt.ActionText = "Capturer"
	prompt.ObjectText = name
	prompt.HoldDuration = Config.CaptureTimeOf(name, 1)
	prompt.MaxActivationDistance = CAPTURE_DISTANCE
	prompt.RequiresLineOfSight = false
	-- Le client adapte le temps de maintien à son filet (voir CaptureController).
	prompt:SetAttribute("Creature", name)
	prompt:SetAttribute("ZoneIndex", zone.Index)
	prompt.Parent = model.PrimaryPart

	prompt.PromptButtonHoldBegan:Connect(function(player)
		wild.Holders[player] = os.clock()
	end)
	prompt.PromptButtonHoldEnded:Connect(function(player)
		task.defer(function()
			wild.Holders[player] = nil
		end)
	end)
	prompt.Triggered:Connect(function(player)
		tryCapture(wild, player)
	end)

	model:PivotTo(CFrame.new(position))
	model.Parent = folder
	table.insert(wilds, wild)

	local rarity = Config.Rarities[Config.Creatures[name].Rarity]
	if rarity.Announce then
		notify:FireAllClients(
			`Un {name} ({Config.Creatures[name].Rarity}) est apparu dans {zone.Name} !`,
			Config.Creatures[name].Rarity
		)
	end
end

local function countIn(zone: WorldService.ZoneArea): number
	local count = 0
	for _, wild in wilds do
		if wild.Zone == zone then
			count += 1
		end
	end
	return count
end

local function nearestPlayer(position: Vector3): (Vector3?, number)
	local best: Vector3? = nil
	local bestDistance = math.huge
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			local flat = Vector3.new(root.Position.X, 0, root.Position.Z)
			local distance = (flat - position).Magnitude
			if distance < bestDistance then
				best = flat
				bestDistance = distance
			end
		end
	end
	return best, bestDistance
end

local function step(wild: Wild, now: number, dt: number)
	local beingCaught = next(wild.Holders) ~= nil
	local fleeChance = Config.Rarities[Config.Creatures[wild.Name].Rarity].FleeChance

	if not beingCaught and fleeChance > 0 and now > wild.CalmUntil and now > wild.FleeUntil then
		local threat, distance = nearestPlayer(wild.Position)
		if threat and distance < FLEE_RADIUS then
			wild.CalmUntil = now + CALM_TIME
			if random:NextNumber() < fleeChance then
				local away = (wild.Position - threat)
				away = if away.Magnitude > 0.1 then away.Unit else Vector3.new(1, 0, 0)
				wild.Target = clampToZone(wild.Zone, wild.Position + away * 40)
				wild.FleeUntil = now + FLEE_TIME
				wild.PauseUntil = 0
			end
		end
	end

	local speed = if now < wild.FleeUntil then FLEE_SPEED else WALK_SPEED
	local toTarget = wild.Target - wild.Position
	local moving = false
	if beingCaught or now < wild.PauseUntil then
		moving = false
	elseif toTarget.Magnitude < 1 then
		wild.PauseUntil = now + random:NextNumber(1, 4)
		wild.Target = randomPoint(wild.Zone)
	else
		wild.Position += toTarget.Unit * math.min(speed * dt, toTarget.Magnitude)
		moving = true
	end

	local hop = if moving then math.abs(math.sin(now * 10)) * 0.6 else math.sin(now * 2) * 0.1
	local facing = if toTarget.Magnitude > 0.1 then toTarget.Unit else Vector3.new(0, 0, -1)
	local position = wild.Position + Vector3.new(0, hop, 0)
	wild.Model:PivotTo(CFrame.lookAt(position, position + facing))
end

function WildService:Init()
	notify = Remotes.event("Notify")
	folder = Instance.new("Folder")
	folder.Name = "WildCreatures"
	folder.Parent = workspace
end

function WildService:Start()
	-- Remplit toutes les zones au démarrage.
	for _, zone in WorldService.Zones do
		for _ = 1, Config.Zones[zone.Index].MaxWild do
			spawnWild(zone)
		end
	end

	-- Déplacement à 20 images par seconde : suffisant et léger pour le serveur.
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt)
		accumulator += dt
		if accumulator < 0.05 then
			return
		end
		local now = os.clock()
		for _, wild in table.clone(wilds) do
			if not wild.Taken then
				step(wild, now, accumulator)
			end
		end
		accumulator = 0
	end)

	while true do
		task.wait(SPAWN_INTERVAL)
		for _, zone in WorldService.Zones do
			if countIn(zone) < Config.Zones[zone.Index].MaxWild then
				spawnWild(zone)
			end
		end
	end
end

return WildService
