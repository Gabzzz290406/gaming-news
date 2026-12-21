--!strict
-- Les œufs : ils apparaissent dans les zones, se ramassent en maintenant E et
-- vont dans le sac. Chaque œuf porté alourdit le joueur et le ralentit. Une fois
-- ramenés à sa parcelle, les œufs sont posés dans l'enclos où ils éclosent.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local EggModel = require(ReplicatedStorage.Shared.EggModel)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local EnclosureService = require(script.Parent.EnclosureService)
local UpgradeService = require(script.Parent.UpgradeService)
local WorldService = require(script.Parent.WorldService)

local SPAWN_INTERVAL = 2
local PICK_DISTANCE = 12
local HOLD_TOLERANCE = 0.85 -- part du temps de maintien exigée côté serveur

type WildEgg = {
	Creature: string,
	Zone: WorldService.ZoneArea,
	Model: Model,
	Holders: { [Player]: number },
	Taken: boolean,
}

local EggService = {}

local notify: RemoteEvent
local folder: Folder
local random = Random.new()
local eggs: { WildEgg } = {}
local bags: { [Player]: { string } } = {}

-- Tire la créature d'un œuf parmi celles de la zone, selon la rareté.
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

local function capacity(player: Player): number
	local data = DataService:Get(player)
	local bag = Config.Economy.Bags[if data then data.BagLevel else 1]
	return bag.Capacity
end

local function weight(player: Player): number
	local total = 0
	for _, name in bags[player] or {} do
		total += Config.WeightOf(name)
	end
	return total
end

-- Vitesse = (base + bottes) × (1 - poids × ralentissement), avec un plancher.
function EggService:UpdateSpeed(player: Player)
	local data = DataService:Get(player)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local economy = Config.Economy
	local boots = economy.Boots[if data then data.BootsLevel else 1]
	local load = weight(player)
	local factor = math.max(economy.MinSpeedFactor, 1 - load * economy.SlowPerWeight)
	local speed = (economy.BaseWalkSpeed + boots.Bonus) * factor
	if humanoid then
		humanoid.WalkSpeed = speed
	end
	player:SetAttribute("Bag", #(bags[player] or {}))
	player:SetAttribute("BagMax", capacity(player))
	player:SetAttribute("BagWeight", load)
	player:SetAttribute("Speed", math.floor(speed * 10 + 0.5) / 10)
end

-- Retire une part des œufs du sac (quand le monstre attrape le joueur).
-- Renvoie le nombre d'œufs perdus.
function EggService:Drop(player: Player, fraction: number): number
	local bag = bags[player]
	if not bag or #bag == 0 then
		return 0
	end
	local lost = math.clamp(math.ceil(#bag * fraction), 0, #bag)
	for _ = 1, lost do
		table.remove(bag, random:NextInteger(1, #bag))
	end
	EggService:UpdateSpeed(player)
	return lost
end

local function remove(egg: WildEgg)
	egg.Taken = true
	egg.Model:Destroy()
	local index = table.find(eggs, egg)
	if index then
		table.remove(eggs, index)
	end
end

local function tryPick(player: Player, egg: WildEgg)
	if egg.Taken then
		return
	end
	local rarityName = Config.Creatures[egg.Creature].Rarity
	local rarity = Config.Rarities[rarityName]
	local began = egg.Holders[player]
	egg.Holders[player] = nil
	if not began or os.clock() - began < rarity.PickTime * HOLD_TOLERANCE then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local shell = egg.Model.PrimaryPart
	if not root or not shell or (root.Position - shell.Position).Magnitude > PICK_DISTANCE then
		return
	end
	local bag = bags[player]
	if not bag then
		return
	end
	if #bag >= capacity(player) then
		notify:FireClient(player, "Ton sac est plein ! Ramène tes œufs à ta parcelle.", "Error")
		return
	end
	table.insert(bag, egg.Creature)
	remove(egg)
	EggService:UpdateSpeed(player)
	notify:FireClient(player, `Œuf {rarityName} ramassé ({#bag}/{capacity(player)})`, rarityName)
end

local function spawnEgg(zone: WorldService.ZoneArea, quiet: boolean?)
	local position = WorldService:RandomGround(zone, random)
	if not position then
		return
	end
	local creature = pickCreature(zone.Index)
	local def = Config.Creatures[creature]
	local rarity = Config.Rarities[def.Rarity]

	local model = EggModel.Build(def.Rarity, def.Accent)
	model:PivotTo(
		CFrame.new(position + Vector3.new(0, EggModel.Height * 0.45, 0))
			* CFrame.Angles(random:NextNumber(-0.2, 0.2), random:NextNumber(0, 6.28), 0)
	)
	EggModel.AddLabel(model, "Œuf " .. def.Rarity, rarity.Color)

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "PickPrompt"
	prompt.ActionText = "Ramasser"
	prompt.ObjectText = "Œuf " .. def.Rarity
	prompt.HoldDuration = rarity.PickTime
	prompt.MaxActivationDistance = 9
	prompt.RequiresLineOfSight = false
	prompt.Parent = model.PrimaryPart

	local egg: WildEgg = {
		Creature = creature,
		Zone = zone,
		Model = model,
		Holders = {},
		Taken = false,
	}
	prompt.PromptButtonHoldBegan:Connect(function(player)
		egg.Holders[player] = os.clock()
	end)
	prompt.PromptButtonHoldEnded:Connect(function(player)
		task.defer(function()
			egg.Holders[player] = nil
		end)
	end)
	prompt.Triggered:Connect(function(player)
		if rarity.PickTime <= 0 then
			egg.Holders[player] = os.clock() - 1
		end
		tryPick(player, egg)
	end)

	model:SetAttribute("Zone", zone.Index)
	model.Parent = folder
	table.insert(eggs, egg)

	if rarity.Announce and not quiet then
		notify:FireAllClients(`Un œuf {def.Rarity} est apparu dans {zone.Name} !`, def.Rarity)
	end
end

local function countIn(zone: WorldService.ZoneArea): number
	local count = 0
	for _, egg in eggs do
		if egg.Zone == zone then
			count += 1
		end
	end
	return count
end

-- Pose les œufs du sac dans l'enclos quand le joueur est sur sa parcelle.
local function depositCheck(player: Player)
	local bag = bags[player]
	if not bag or #bag == 0 then
		return
	end
	local plot = WorldService:GetPlot(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not plot or not root then
		return
	end
	local offset = root.Position - plot.Center
	if Vector3.new(offset.X, 0, offset.Z).Magnitude > WorldService.DepositRadius then
		return
	end
	local placed = EnclosureService:Incubate(player, bag)
	if placed > 0 then
		for _ = 1, placed do
			table.remove(bag, 1)
		end
		EggService:UpdateSpeed(player)
		local word = if placed > 1 then "œufs posés" else "œuf posé"
		notify:FireClient(player, `{placed} {word} dans l'enclos !`, "Success")
	end
	if #bag > 0 and EnclosureService:FreeSlots(player) <= 0 then
		notify:FireClient(player, "Ton enclos est plein ! Agrandis-le ou revends une créature.", "Error")
	end
end

local function setupPlayer(player: Player)
	bags[player] = {}
	local function onCharacter(character: Model)
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		EggService:UpdateSpeed(player)
		humanoid.Died:Connect(function()
			local bag = bags[player]
			if bag and #bag > 0 then
				notify:FireClient(player, `Tu as perdu tes {#bag} œufs...`, "Error")
				table.clear(bag)
			end
		end)
	end
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		task.spawn(onCharacter, player.Character)
	end
end

function EggService:Init()
	notify = Remotes.event("Notify")
	folder = Instance.new("Folder")
	folder.Name = "Eggs"
	folder.Parent = workspace
end

function EggService:Start()
	Players.PlayerAdded:Connect(setupPlayer)
	for _, player in Players:GetPlayers() do
		setupPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		bags[player] = nil
		for _, egg in eggs do
			egg.Holders[player] = nil
		end
	end)
	DataService.Loaded:Connect(function(player)
		EggService:UpdateSpeed(player)
	end)
	UpgradeService.GearChanged:Connect(function(player)
		EggService:UpdateSpeed(player)
	end)

	-- Remplit les zones au démarrage, puis garde le compte.
	for _, zone in WorldService.Zones do
		for _ = 1, math.floor(Config.Zones[zone.Index].MaxEggs * 0.7) do
			spawnEgg(zone, true)
		end
	end

	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				depositCheck(player)
			end
		end
	end)

	while true do
		task.wait(SPAWN_INTERVAL)
		for _, zone in WorldService.Zones do
			if countIn(zone) < Config.Zones[zone.Index].MaxEggs then
				spawnEgg(zone)
			end
		end
	end
end

return EggService
