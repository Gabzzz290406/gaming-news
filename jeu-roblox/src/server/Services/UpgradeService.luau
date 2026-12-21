--!strict
-- Achats avec l'argent du jeu : agrandir l'enclos, un plus grand sac, de
-- meilleures bottes. Le client envoie une demande, le serveur vérifie tout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local DataService = require(script.Parent.DataService)

local UpgradeService = {}

local notify: RemoteEvent
local upgrade: RemoteEvent

-- Se déclenche avec (player) après un achat de sac ou de bottes.
local changedEvent = Instance.new("BindableEvent")
UpgradeService.GearChanged = changedEvent.Event

local function buy(player: Player, price: number): boolean
	if DataService:AddMoney(player, -price) then
		return true
	end
	local data = DataService:Get(player)
	local money = if data then data.Money else 0
	notify:FireClient(player, `Il te manque {Config.FormatMoney(price - money)}`, "Error")
	return false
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

function UpgradeService:BuyBag(player: Player)
	local data = DataService:Get(player)
	if not data then
		return
	end
	local nextBag = Config.Economy.Bags[data.BagLevel + 1]
	if not nextBag then
		notify:FireClient(player, "Tu as déjà le plus grand sac.", "Error")
		return
	end
	if not buy(player, nextBag.Price) then
		return
	end
	data.BagLevel += 1
	DataService:Sync(player)
	changedEvent:Fire(player)
	notify:FireClient(player, `Nouveau sac : {nextBag.Name} ({nextBag.Capacity} œufs)`, "Success")
end

function UpgradeService:BuyBoots(player: Player)
	local data = DataService:Get(player)
	if not data then
		return
	end
	local nextBoots = Config.Economy.Boots[data.BootsLevel + 1]
	if not nextBoots then
		notify:FireClient(player, "Tu as déjà les meilleures bottes.", "Error")
		return
	end
	if not buy(player, nextBoots.Price) then
		return
	end
	data.BootsLevel += 1
	DataService:Sync(player)
	changedEvent:Fire(player)
	notify:FireClient(player, `Nouvelles bottes : {nextBoots.Name}`, "Success")
end

function UpgradeService:Init()
	notify = Remotes.event("Notify")
	upgrade = Remotes.event("Upgrade")
end

function UpgradeService:Start()
	upgrade.OnServerEvent:Connect(function(player, kind)
		if kind == "Slot" then
			UpgradeService:BuySlot(player)
		elseif kind == "Bag" then
			UpgradeService:BuyBag(player)
		elseif kind == "Boots" then
			UpgradeService:BuyBoots(player)
		end
	end)
end

return UpgradeService
