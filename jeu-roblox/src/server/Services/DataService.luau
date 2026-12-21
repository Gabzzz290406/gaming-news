--!strict
-- Sauvegarde des joueurs (DataStore). Les autres services lisent les données
-- avec DataService:Get(player) et les modifient avec les fonctions ci-dessous,
-- qui mettent aussi à jour les attributs que le client affiche.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

export type Incubating = {
	Name: string, -- la créature qui sortira de l'œuf
	Ready: number, -- os.time() de l'éclosion
}

export type PlayerData = {
	Money: number,
	Creatures: { string }, -- noms des créatures dans l'enclos, dans l'ordre des places
	Incubating: { Incubating }, -- œufs posés dans l'enclos qui n'ont pas encore éclos
	Slots: number,
	BagLevel: number,
	BootsLevel: number,
	Hatched: number, -- total d'œufs éclos (statistique)
}

local AUTOSAVE_INTERVAL = 120
local MAX_ATTEMPTS = 3

local DataService = {}

-- Se déclenche avec (player, data) quand la sauvegarde d'un joueur est chargée.
local loadedEvent = Instance.new("BindableEvent")
DataService.Loaded = loadedEvent.Event

local store: DataStore? = nil
local sessions: { [Player]: PlayerData } = {}

local function defaultData(): PlayerData
	return {
		Money = Config.Economy.StartingMoney,
		Creatures = {},
		Incubating = {},
		Slots = Config.Economy.StartingSlots,
		BagLevel = 1,
		BootsLevel = 1,
		Hatched = 0,
	}
end

-- Garde les champs connus d'une vieille sauvegarde et complète ceux qui manquent.
local function reconcile(saved: any): PlayerData
	local data = defaultData()
	if type(saved) == "table" then
		for key, value in saved do
			if (data :: any)[key] ~= nil and type(value) == type((data :: any)[key]) then
				(data :: any)[key] = value
			end
		end
	end
	-- Retire les créatures qui n'existent plus dans la config.
	local valid = {}
	for _, name in data.Creatures do
		if Config.Creatures[name] then
			table.insert(valid, name)
		end
	end
	data.Creatures = valid
	local eggs = {}
	for _, egg in data.Incubating do
		if type(egg) == "table" and Config.Creatures[egg.Name] and type(egg.Ready) == "number" then
			table.insert(eggs, { Name = egg.Name, Ready = egg.Ready })
		end
	end
	data.Incubating = eggs
	return data
end

local function withRetries(label: string, fn: () -> any): (boolean, any)
	for attempt = 1, MAX_ATTEMPTS do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(`[DataService] {label}, essai {attempt} raté : {result}`)
		task.wait(attempt * 2)
	end
	return false, nil
end

function DataService:Sync(player: Player)
	local data = sessions[player]
	if not data then
		return
	end
	local income = 0
	for _, name in data.Creatures do
		income += Config.IncomeOf(name)
	end
	player:SetAttribute("Money", data.Money)
	player:SetAttribute("Income", income)
	player:SetAttribute("Slots", data.Slots)
	player:SetAttribute("Used", #data.Creatures + #data.Incubating)
	player:SetAttribute("BagLevel", data.BagLevel)
	player:SetAttribute("BootsLevel", data.BootsLevel)
end

local function load(player: Player)
	local data = defaultData()
	if store then
		local ok, saved = withRetries("Chargement", function()
			return (store :: DataStore):GetAsync(tostring(player.UserId))
		end)
		if not ok then
			player:Kick("Impossible de charger ta sauvegarde, réessaie dans un moment.")
			return
		end
		data = reconcile(saved)
	end
	if player.Parent ~= Players then
		return
	end
	sessions[player] = data
	DataService:Sync(player)
	loadedEvent:Fire(player, data)
end

local function save(player: Player)
	local data = sessions[player]
	if not data or not store then
		return
	end
	withRetries("Sauvegarde", function()
		(store :: DataStore):SetAsync(tostring(player.UserId), data)
		return true
	end)
end

function DataService:Get(player: Player): PlayerData?
	return sessions[player]
end

-- Ajoute (ou retire, si amount < 0) de l'argent. Refuse si le joueur n'en a pas assez.
function DataService:AddMoney(player: Player, amount: number): boolean
	local data = sessions[player]
	if not data or data.Money + amount < 0 then
		return false
	end
	data.Money += amount
	player:SetAttribute("Money", data.Money)
	return true
end

function DataService:Init()
	-- En Studio sans « Enable Studio Access to API Services », on joue sans sauvegarde.
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.SaveName)
	end)
	if ok then
		store = result
	else
		warn("[DataService] DataStore indisponible, la partie ne sera pas sauvegardée.")
	end
end

function DataService:Start()
	Players.PlayerAdded:Connect(load)
	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end

	Players.PlayerRemoving:Connect(function(player)
		save(player)
		sessions[player] = nil
	end)

	game:BindToClose(function()
		if not store then
			return
		end
		local pending = 0
		for player in sessions do
			pending += 1
			task.spawn(function()
				save(player)
				pending -= 1
			end)
		end
		while pending > 0 do
			task.wait()
		end
	end)

	while true do
		task.wait(AUTOSAVE_INTERVAL)
		for player in sessions do
			task.spawn(save, player)
		end
	end
end

return DataService
