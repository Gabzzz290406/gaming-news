--!strict
-- Sauvegarde des joueurs (DataStore). Les autres services lisent et modifient
-- les données avec DataService:Get(player) puis les fonctions dédiées.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)

export type PlayerData = {
	Money: number,
}

local AUTOSAVE_INTERVAL = 120
local MAX_ATTEMPTS = 3

local DataService = {}

local store: DataStore? = nil
local sessions: { [Player]: PlayerData } = {}

local function defaultData(): PlayerData
	return {
		Money = Config.StartingMoney,
	}
end

-- Ajoute les champs qui manquent dans une vieille sauvegarde.
local function reconcile(saved: any): PlayerData
	local data = defaultData()
	if type(saved) == "table" then
		for key, value in saved do
			if (data :: any)[key] ~= nil and type(value) == type((data :: any)[key]) then
				(data :: any)[key] = value
			end
		end
	end
	return data
end

local function withRetries<T>(label: string, fn: () -> T): (boolean, T?)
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

local function syncAttributes(player: Player, data: PlayerData)
	player:SetAttribute("Money", data.Money)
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
	syncAttributes(player, data)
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

function DataService:AddMoney(player: Player, amount: number): boolean
	local data = sessions[player]
	if not data or data.Money + amount < 0 then
		return false
	end
	data.Money += amount
	syncAttributes(player, data)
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
		if RunService:IsStudio() and not store then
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
