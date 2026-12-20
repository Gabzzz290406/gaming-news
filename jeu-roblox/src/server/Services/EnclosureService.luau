--!strict
-- L'enclos de chaque joueur : affiche ses créatures sur sa parcelle, verse
-- l'argent qu'elles rapportent chaque seconde, et permet de les revendre.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local CreatureModel = require(ReplicatedStorage.Shared.CreatureModel)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)

local EnclosureService = {}

local notify: RemoteEvent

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
		model:PivotTo(CFrame.lookAt(position, position + Vector3.new(1, 0, 0)))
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
	DataService:Sync(player)
end

function EnclosureService:SellPrice(name: string): number
	return math.floor(Config.IncomeOf(name) * Config.Economy.SellSeconds)
end

function EnclosureService:HasRoom(player: Player): boolean
	local data = DataService:Get(player)
	return data ~= nil and #data.Creatures < data.Slots
end

function EnclosureService:Add(player: Player, name: string): boolean
	local data = DataService:Get(player)
	if not data or #data.Creatures >= data.Slots then
		return false
	end
	table.insert(data.Creatures, name)
	data.Captured += 1
	EnclosureService:Refresh(player)
	return true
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

	while true do
		task.wait(1)
		for _, player in Players:GetPlayers() do
			local income = player:GetAttribute("Income")
			if type(income) == "number" and income > 0 then
				DataService:AddMoney(player, income)
			end
		end
	end
end

return EnclosureService
