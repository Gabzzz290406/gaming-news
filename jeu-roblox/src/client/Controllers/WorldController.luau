--!strict
-- Règle la carte pour ce joueur uniquement :
-- - les portes des zones débloquées deviennent traversables ;
-- - le temps de capture suit le niveau du filet ;
-- - on cache les invites qui ne concernent pas ce joueur.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)

local player = Players.LocalPlayer

local WorldController = {}

local function updateGates()
	local unlocked = Attributes.number(player, "Zones", 1)
	local world = workspace:WaitForChild("World")
	for _, gate in world:WaitForChild("Zones"):GetDescendants() do
		if gate:IsA("BasePart") and gate.Name == "Gate" then
			local open = (Attributes.number(gate, "ZoneIndex", 0)) <= unlocked
			gate.CanCollide = not open
			gate.Transparency = if open then 0.92 else 0.3
			local prompt = gate:FindFirstChild("UnlockPrompt", true) :: ProximityPrompt?
			if prompt then
				prompt.Enabled = not open
			end
		end
	end
end

-- Appelé chaque fois qu'une invite va s'afficher : on l'adapte à ce joueur.
local function adjustPrompt(prompt: ProximityPrompt)
	if prompt.Name == "CapturePrompt" then
		local creature = prompt:GetAttribute("Creature")
		local zoneIndex = Attributes.number(prompt, "ZoneIndex", 1)
		if (Attributes.number(player, "Zones", 1)) < zoneIndex then
			prompt.ActionText = "Zone verrouillée"
			prompt.Enabled = false
			return
		end
		if type(creature) == "string" then
			prompt.HoldDuration = Config.CaptureTimeOf(creature, Attributes.number(player, "NetLevel", 1))
		end
	elseif prompt.Name == "SellPrompt" then
		if prompt:GetAttribute("Owner") ~= player.UserId then
			prompt.Enabled = false
		end
	end
end

function WorldController:Start()
	player:GetAttributeChangedSignal("Zones"):Connect(updateGates)
	task.spawn(updateGates)

	ProximityPromptService.PromptShown:Connect(adjustPrompt)

	-- Les invites désactivées ne déclenchent plus PromptShown : on les prépare à leur arrivée.
	workspace.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("ProximityPrompt") then
			adjustPrompt(descendant)
		end
	end)
	player:GetAttributeChangedSignal("Zones"):Connect(function()
		local wild = workspace:FindFirstChild("WildCreatures")
		if wild then
			for _, prompt in wild:GetDescendants() do
				if prompt:IsA("ProximityPrompt") then
					prompt.Enabled = true
					prompt.ActionText = "Capturer"
					adjustPrompt(prompt)
				end
			end
		end
	end)
end

return WorldController
