--!strict
-- Les monstres : chaque zone a le sien, de plus en plus dangereux (vitesse,
-- vue, durée de poursuite, nombre). Il rôde, repère les joueurs, les poursuit,
-- et s'il en attrape un, lui fait perdre une partie des œufs de son sac et le
-- renvoie au village. Il ne peut pas entrer au village ni dans les abris.
--
-- Le modèle est PROVISOIRE (formes simples) : le vrai sera fait dans Blender.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local EggService = require(script.Parent.EggService)
local WorldService = require(script.Parent.WorldService)

local STEP = 1 / 15
local CATCH_COOLDOWN = 4

type Monster = {
	Def: Config.Monster,
	Zone: WorldService.ZoneArea,
	Model: Model,
	Body: BasePart,
	Height: number,
	Position: Vector3, -- au sol
	Facing: Vector3,
	Target: Player?,
	LastSeen: number,
	Wander: Vector3?,
	PauseUntil: number,
}

local MonsterService = {}

local notify: RemoteEvent
local folder: Folder
local random = Random.new()
local monsters: { Monster } = {}

local function piece(
	model: Model,
	body: BasePart,
	name: string,
	size: Vector3,
	color: Color3,
	offset: CFrame
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanQuery = false
	p.Massless = true
	p.CFrame = body.CFrame * offset
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = body
	weld.Part1 = p
	weld.Parent = p
	p.Parent = model
	return p
end

local function oval(p: Part)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
end

-- Silhouette provisoire : corps bossu, grosse tête, yeux brillants, cornes, pattes.
local function build(def: Config.Monster): (Model, BasePart, number)
	local s = def.Size
	local model = Instance.new("Model")
	model.Name = def.Name

	local height = s * 0.75
	local body = Instance.new("Part")
	body.Name = "Body"
	body.Anchored = true
	body.CanCollide = false
	body.CanQuery = false
	body.Size = Vector3.new(s * 0.9, s * 0.8, s * 1.3)
	body.Color = def.Color
	body.Material = Enum.Material.SmoothPlastic
	body.CFrame = CFrame.new(0, height, 0)
	oval(body)
	body.Parent = model
	model.PrimaryPart = body

	local dark = def.Color:Lerp(Color3.new(0, 0, 0), 0.35)
	oval(
		piece(
			model,
			body,
			"Head",
			Vector3.new(s * 0.7, s * 0.6, s * 0.65),
			def.Color,
			CFrame.new(0, s * 0.15, -s * 0.7)
		)
	)
	oval(
		piece(
			model,
			body,
			"Jaw",
			Vector3.new(s * 0.55, s * 0.22, s * 0.5),
			dark,
			CFrame.new(0, -s * 0.08, -s * 0.85)
		)
	)
	for side = -1, 1, 2 do
		local eye = piece(
			model,
			body,
			"Eye",
			Vector3.new(s * 0.16, s * 0.12, s * 0.08),
			def.Eyes,
			CFrame.new(side * s * 0.17, s * 0.27, -s * 1.0)
		)
		eye.Material = Enum.Material.Neon
		oval(eye)
		piece(
			model,
			body,
			"Horn",
			Vector3.new(s * 0.1, s * 0.45, s * 0.1),
			dark,
			CFrame.new(side * s * 0.25, s * 0.55, -s * 0.6) * CFrame.Angles(-0.4, 0, side * -0.35)
		)
		for front = -1, 1, 2 do
			piece(
				model,
				body,
				"Leg",
				Vector3.new(s * 0.18, s * 0.5, s * 0.18),
				dark,
				CFrame.new(side * s * 0.3, -s * 0.45, front * s * 0.35)
			)
		end
	end
	-- Pointes sur le dos.
	for i = 1, 3 do
		local spike = piece(
			model,
			body,
			"Spike",
			Vector3.new(s * 0.12, s * 0.3, s * 0.12),
			def.Eyes:Lerp(dark, 0.5),
			CFrame.new(0, s * 0.42, s * (0.35 - i * 0.22)) * CFrame.Angles(0.3, 0, 0)
		)
		spike.Material = Enum.Material.Neon
	end

	local light = Instance.new("PointLight")
	light.Color = def.Eyes
	light.Range = s * 2.5
	light.Brightness = 1
	light.Parent = body

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 30)
	gui.StudsOffsetWorldSpace = Vector3.new(0, s * 0.9, 0)
	gui.MaxDistance = 90
	gui.Parent = body
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.fromRGB(255, 90, 90)
	label.TextStrokeTransparency = 0.2
	label.Text = def.Name
	label.Parent = gui

	model.WorldPivot = CFrame.new()
	return model, body, height
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Le joueur peut-il être chassé par ce monstre ?
local function huntable(monster: Monster, root: BasePart): boolean
	return WorldService:ZoneAt(root.Position) == monster.Zone and not WorldService:IsSafe(root.Position)
end

local function findTarget(monster: Monster, now: number)
	local current = monster.Target
	if current then
		local root = rootOf(current)
		if root and huntable(monster, root) then
			local distance = (flat(root.Position) - flat(monster.Position)).Magnitude
			if distance <= monster.Def.Sight then
				monster.LastSeen = now
				return
			elseif now - monster.LastSeen <= monster.Def.ChaseTime then
				return
			end
		end
		monster.Target = nil
	end
	local best: Player? = nil
	local bestDistance = monster.Def.Sight
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		if root and huntable(monster, root) then
			local distance = (flat(root.Position) - flat(monster.Position)).Magnitude
			if distance < bestDistance then
				best = player
				bestDistance = distance
			end
		end
	end
	if best then
		monster.Target = best
		monster.LastSeen = now
		notify:FireClient(best, `{monster.Def.Name} t'a repéré ! Cours vers un abri !`, "Error")
	end
end

local function catch(monster: Monster, player: Player, now: number)
	local lost = EggService:Drop(player, monster.Def.Loss)
	local message = if lost > 0
		then `{monster.Def.Name} t'a attrapé ! Tu perds {lost} œuf{if lost > 1 then "s" else ""}.`
		else `{monster.Def.Name} t'a attrapé !`
	notify:FireClient(player, message, "Error")
	WorldService.SendHome(player)
	monster.Target = nil
	monster.PauseUntil = now + CATCH_COOLDOWN
end

local function step(monster: Monster, now: number, dt: number)
	findTarget(monster, now)
	if now < monster.PauseUntil then
		return
	end

	local goal: Vector3? = nil
	local speed = monster.Def.Speed
	local target = monster.Target
	local targetRoot = target and rootOf(target)
	if target and targetRoot then
		goal = flat(targetRoot.Position)
		if
			(targetRoot.Position - (monster.Position + Vector3.new(0, monster.Height, 0))).Magnitude
			< monster.Def.Size * 0.7 + 3
		then
			catch(monster, target, now)
			return
		end
	else
		speed *= 0.35
		if not monster.Wander or (flat(monster.Position) - (monster.Wander :: Vector3)).Magnitude < 3 then
			local spot = WorldService:RandomGround(monster.Zone, random)
			monster.Wander = if spot then flat(spot) else nil
			monster.PauseUntil = now + random:NextNumber(0.5, 2.5)
			return
		end
		goal = monster.Wander
	end

	local here = flat(monster.Position)
	local offset = (goal :: Vector3) - here
	if offset.Magnitude < 0.1 then
		return
	end
	local direction = offset.Unit
	local nextFlat = here + direction * math.min(speed * dt, offset.Magnitude)
	-- Reste dans sa zone.
	local center = flat(monster.Zone.Center)
	local fromCenter = nextFlat - center
	if fromCenter.Magnitude > monster.Zone.Radius * 0.97 then
		nextFlat = center + fromCenter.Unit * monster.Zone.Radius * 0.97
	end
	local ground = WorldService:GroundAt(monster.Zone, nextFlat.X, nextFlat.Z, true)
	if not ground or WorldService:IsSafe(ground) then
		monster.Wander = nil
		return
	end
	monster.Position = ground
	monster.Facing = direction
	local bob = math.sin(now * speed * 0.8) * 0.25
	local at = ground + Vector3.new(0, monster.Height + bob, 0)
	monster.Model:PivotTo(CFrame.lookAt(at, at + direction))
end

local function spawnMonsters()
	for _, zone in WorldService.Zones do
		local def = Config.Zones[zone.Index].Monster
		for _ = 1, def.Count do
			local start = WorldService:RandomGround(zone, random, 30)
			if start then
				local model, body, height = build(def)
				local monster: Monster = {
					Def = def,
					Zone = zone,
					Model = model,
					Body = body,
					Height = height,
					Position = start,
					Facing = Vector3.new(0, 0, -1),
					Target = nil,
					LastSeen = 0,
					Wander = nil,
					PauseUntil = 0,
				}
				model:PivotTo(CFrame.new(start + Vector3.new(0, height, 0)))
				model.Parent = folder
				table.insert(monsters, monster)
			end
		end
	end
end

function MonsterService:Init()
	notify = Remotes.event("Notify")
	folder = Instance.new("Folder")
	folder.Name = "Monsters"
	folder.Parent = workspace
end

function MonsterService:Start()
	spawnMonsters()
	local last = os.clock()
	while true do
		task.wait(STEP)
		local now = os.clock()
		local dt = math.min(now - last, 0.25)
		last = now
		local chased: { [Player]: string } = {}
		for _, monster in monsters do
			step(monster, now, dt)
			if monster.Target then
				chased[monster.Target] = monster.Def.Name
			end
		end
		for _, player in Players:GetPlayers() do
			local name = chased[player]
			if player:GetAttribute("ChasedBy") ~= name then
				player:SetAttribute("ChasedBy", name)
			end
		end
	end
end

return MonsterService
