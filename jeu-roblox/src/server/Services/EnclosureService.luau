--!strict
-- L'enclos de chaque joueur : affiche ses créatures et ses œufs qui couvent sur
-- sa parcelle, fait éclore les œufs, verse l'argent que rapportent les créatures
-- chaque seconde, et permet de les revendre.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CreatureModel = require(ReplicatedStorage.Shared.CreatureModel)
local EggModel = require(ReplicatedStorage.Shared.EggModel)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)

local EnclosureService = {}

local notify: RemoteEvent
-- Étiquettes « éclot dans 12 s » des œufs qui couvent, par joueur.
local countdowns: { [Player]: { { Label: TextLabel, Ready: number } } } = {}

local function formatSeconds(seconds: number): string
	if seconds >= 60 then
		return `{math.floor(seconds / 60)} min {seconds % 60} s`
	end
	return `{seconds} s`
end

function EnclosureService:Refresh(player: Player)
	local data = DataService:Get(player)
	local plot = WorldService:GetPlot(player)
	if not data or not plot then
		return
	end
	plot.CreatureFolder:ClearAllChildren()

	for slot, name in data.Creatures do
		local model = CreatureModel.Build(name)
		model:SetAttribute("Owner", player.UserId)
		model:SetAttribute("Slot", slot)
		local position = WorldService:SlotPosition(plot, slot)
		model:PivotTo(CFrame.lookAt(position, position + plot.CFrame.LookVector))
		CreatureModel.AddLabel(model, "+" .. Config.FormatMoney(Config.IncomeOf(name)) .. "/s")

		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = "SellPrompt"
		prompt.ActionText = "Revendre (" .. Config.FormatMoney(EnclosureService:SellPrice(name)) .. ")"
		prompt.ObjectText = name
		prompt.HoldDuration = 1
		prompt.MaxActivationDistance = 8
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt:SetAttribute("Owner", player.UserId)
		prompt.Parent = model.PrimaryPart
		prompt.Triggered:Connect(function(who)
			if who == player then
				EnclosureService:Sell(player, slot, name)
			end
		end)

		model.Parent = plot.CreatureFolder
	end

	local labels = {}
	for index, egg in data.Incubating do
		local def = Config.Creatures[egg.Name]
		local model = EggModel.Build(def.Rarity, def.Accent)
		local position = WorldService:SlotPosition(plot, #data.Creatures + index)
		model:PivotTo(CFrame.new(position + Vector3.new(0, EggModel.Height / 2, 0)))
		local rarity = Config.Rarities[def.Rarity]
		local label = EggModel.AddLabel(model, "Œuf " .. def.Rarity, rarity.Color, "", 60)
		table.insert(labels, { Label = label, Ready = egg.Ready })
		model.Parent = plot.CreatureFolder
	end
	countdowns[player] = labels
	DataService:Sync(player)
end

-- Places libres (les œufs qui couvent comptent).
function EnclosureService:FreeSlots(player: Player): number
	local data = DataService:Get(player)
	if not data then
		return 0
	end
	return data.Slots - #data.Creatures - #data.Incubating
end

-- Pose des œufs dans l'enclos. Renvoie le nombre d'œufs posés.
function EnclosureService:Incubate(player: Player, names: { string }): number
	local data = DataService:Get(player)
	if not data then
		return 0
	end
	local placed = 0
	for _, name in names do
		if data.Slots - #data.Creatures - #data.Incubating <= 0 then
			break
		end
		local rarity = Config.Rarities[Config.Creatures[name].Rarity]
		table.insert(data.Incubating, { Name = name, Ready = os.time() + rarity.HatchTime })
		placed += 1
	end
	if placed > 0 then
		EnclosureService:Refresh(player)
	end
	return placed
end

local function hatchReady(player: Player)
	local data = DataService:Get(player)
	if not data then
		return
	end
	local now = os.time()
	local hatched = false
	local index = 1
	while index <= #data.Incubating do
		local egg = data.Incubating[index]
		if egg.Ready <= now then
			table.remove(data.Incubating, index)
			table.insert(data.Creatures, egg.Name)
			data.Hatched += 1
			hatched = true
			local rarity = Config.Creatures[egg.Name].Rarity
			notify:FireClient(player, `Ton œuf a éclos : {egg.Name} ({rarity}) !`, rarity)
		else
			index += 1
		end
	end
	if hatched then
		EnclosureService:Refresh(player)
	else
		for _, entry in countdowns[player] or {} do
			entry.Label.Text = "Éclot dans " .. formatSeconds(math.max(0, entry.Ready - now))
		end
	end
end

function EnclosureService:SellPrice(name: string): number
	return math.floor(Config.IncomeOf(name) * Config.Economy.SellSeconds)
end

function EnclosureService:Sell(player: Player, slot: number, name: string)
	local data = DataService:Get(player)
	if not data or data.Creatures[slot] ~= name then
		return
	end
	table.remove(data.Creatures, slot)
	local price = EnclosureService:SellPrice(name)
	DataService:AddMoney(player, price)
	notify:FireClient(player, `{name} revendu pour {Config.FormatMoney(price)}`, "Money")
	EnclosureService:Refresh(player)
end

function EnclosureService:Init()
	notify = Remotes.event("Notify")
end

function EnclosureService:Start()
	DataService.Loaded:Connect(function(player)
		-- La parcelle est attribuée en même temps que le chargement : on attend qu'elle existe.
		for _ = 1, 50 do
			if WorldService:GetPlot(player) then
				break
			end
			task.wait(0.1)
		end
		EnclosureService:Refresh(player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		countdowns[player] = nil
	end)

	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			hatchReady(player)
			local income = player:GetAttribute("Income")
			if type(income) == "number" and income > 0 then
				DataService:AddMoney(player, income)
			end
		end
	end
end

return EnclosureService
