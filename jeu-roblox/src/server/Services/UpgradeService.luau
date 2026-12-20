--!strict
-- Achats avec l'argent du jeu : débloquer la zone suivante, agrandir l'enclos,
-- améliorer le filet. Le client envoie une demande, le serveur vérifie tout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)
local WorldService = require(script.Parent.WorldService)

local UpgradeService = {}

local notify: RemoteEvent
local upgrade: RemoteEvent

local function buy(player: Player, price: number): boolean
	if DataService:AddMoney(player, -price) then
		return true
	end
	local data = DataService:Get(player)
	local money = if data then data.Money else 0
	notify:FireClient(player, `Il te manque {Config.FormatMoney(price - money)}`, "Error")
	return false
end

function UpgradeService:UnlockZone(player: Player, zoneIndex: number)
	local data = DataService:Get(player)
	if not data then
		return
	end
	if zoneIndex <= data.Zones then
		return
	end
	if zoneIndex ~= data.Zones + 1 then
		notify:FireClient(player, "Débloque d'abord la zone d'avant !", "Error")
		return
	end
	local zone = Config.Zones[zoneIndex]
	if not zone or not buy(player, zone.Price) then
		return
	end
	data.Zones = zoneIndex
	DataService:Sync(player)
	notify:FireClient(player, `{zone.Name} débloquée !`, "Success")
end

function UpgradeService:BuySlot(player: Player)
	local data = DataService:Get(player)
	if not data then
		return
	end
	if data.Slots >= Config.Economy.MaxSlots then
		notify:FireClient(player, "Ton enclos est déjà au maximum.", "Error")
		return
	end
	if not buy(player, Config.Economy.SlotPrice(data.Slots)) then
		return
	end
	data.Slots += 1
	DataService:Sync(player)
	notify:FireClient(player, `Enclos agrandi : {data.Slots} places`, "Success")
end

function UpgradeService:BuyNet(player: Player)
	local data = DataService:Get(player)
	if not data then
		return
	end
	local nextNet = Config.Economy.Nets[data.NetLevel + 1]
	if not nextNet then
		notify:FireClient(player, "Tu as déjà le meilleur filet.", "Error")
		return
	end
	if not buy(player, nextNet.Price) then
		return
	end
	data.NetLevel += 1
	DataService:Sync(player)
	notify:FireClient(player, `Nouveau filet : {nextNet.Name}`, "Success")
end

function UpgradeService:Init()
	notify = Remotes.event("Notify")
	upgrade = Remotes.event("Upgrade")
end

function UpgradeService:Start()
	upgrade.OnServerEvent:Connect(function(player, kind, arg)
		if kind == "Zone" and type(arg) == "number" then
			UpgradeService:UnlockZone(player, arg)
		elseif kind == "Slot" then
			UpgradeService:BuySlot(player)
		elseif kind == "Net" then
			UpgradeService:BuyNet(player)
		end
	end)

	for _, zone in WorldService.Zones do
		local gate = zone.Gate
		if gate then
			local prompt = gate:FindFirstChild("UnlockPrompt", true) :: ProximityPrompt?
			if prompt then
				prompt.Triggered:Connect(function(player)
					UpgradeService:UnlockZone(player, zone.Index)
				end)
			end
		end
	end
end

return UpgradeService
