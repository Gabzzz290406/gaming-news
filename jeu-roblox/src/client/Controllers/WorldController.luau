--!strict
-- Règle la carte pour ce joueur uniquement : on cache les invites
-- « Revendre » des créatures des autres joueurs.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")

local player = Players.LocalPlayer

local WorldController = {}

local function adjustPrompt(prompt: ProximityPrompt)
	if prompt.Name == "SellPrompt" and prompt:GetAttribute("Owner") ~= player.UserId then
		prompt.Enabled = false
	end
end

function WorldController:Start()
	ProximityPromptService.PromptShown:Connect(adjustPrompt)
	workspace.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("ProximityPrompt") then
			adjustPrompt(descendant)
		end
	end)
end

return WorldController
