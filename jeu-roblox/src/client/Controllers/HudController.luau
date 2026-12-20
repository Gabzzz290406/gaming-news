--!strict
-- Affiche l'argent, le gain par seconde et l'enclos en haut de l'écran,
-- ainsi que les messages envoyés par le serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

local HudController = {}

local NOTIFY_COLORS: { [string]: Color3 } = {
	Error = Color3.fromRGB(255, 90, 90),
	Success = Color3.fromRGB(120, 230, 120),
	Money = Color3.fromRGB(255, 220, 90),
}

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function label(parent: Instance, text: string, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color
	l.TextStrokeTransparency = 0.4
	l.Text = text
	l.Parent = parent
	return l
end

function HudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = false

	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0)
	bar.Position = UDim2.new(0.5, 0, 0, 8)
	bar.Size = UDim2.fromOffset(420, 56)
	bar.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
	bar.BackgroundTransparency = 0.2
	bar.Parent = gui
	corner(bar, 14)

	local money = label(bar, "…", Color3.fromRGB(255, 220, 90))
	money.Position = UDim2.fromScale(0.03, 0.08)
	money.Size = UDim2.fromScale(0.45, 0.55)

	local income = label(bar, "", Color3.fromRGB(120, 230, 120))
	income.Position = UDim2.fromScale(0.03, 0.6)
	income.Size = UDim2.fromScale(0.45, 0.35)

	local enclosure = label(bar, "", Color3.new(1, 1, 1))
	enclosure.Position = UDim2.fromScale(0.52, 0.08)
	enclosure.Size = UDim2.fromScale(0.45, 0.5)

	local net = label(bar, "", Color3.fromRGB(190, 200, 255))
	net.Position = UDim2.fromScale(0.52, 0.6)
	net.Size = UDim2.fromScale(0.45, 0.35)

	local toasts = Instance.new("Frame")
	toasts.BackgroundTransparency = 1
	toasts.AnchorPoint = Vector2.new(0.5, 0)
	toasts.Position = UDim2.new(0.5, 0, 0, 74)
	toasts.Size = UDim2.fromOffset(520, 200)
	toasts.Parent = gui
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Padding = UDim.new(0, 4)
	layout.Parent = toasts

	gui.Parent = player:WaitForChild("PlayerGui")

	local function refresh()
		local m = player:GetAttribute("Money")
		money.Text = if type(m) == "number" then Config.FormatMoney(m) else "…"
		income.Text = "+" .. Config.FormatMoney(Attributes.number(player, "Income", 0)) .. "/s"
		enclosure.Text =
			`Enclos {Attributes.number(player, "Used", 0)}/{Attributes.number(player, "Slots", 0)}`
		local netInfo = Config.Economy.Nets[Attributes.number(player, "NetLevel", 1)]
		net.Text = if netInfo then netInfo.Name else ""
	end
	for _, attribute in { "Money", "Income", "Used", "Slots", "NetLevel" } do
		player:GetAttributeChangedSignal(attribute):Connect(refresh)
	end
	refresh()

	Remotes.event("Notify").OnClientEvent:Connect(function(text: string, kind: string?)
		local color = Color3.new(1, 1, 1)
		if kind then
			local rarity = Config.Rarities[kind]
			color = if rarity then rarity.Color else (NOTIFY_COLORS[kind] or color)
		end
		local toast = label(toasts, text, color)
		toast.Size = UDim2.new(1, 0, 0, 30)
		toast.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
		toast.BackgroundTransparency = 0.35
		corner(toast, 8)
		task.delay(3.5, function()
			local tween = TweenService:Create(
				toast,
				TweenInfo.new(0.5),
				{ TextTransparency = 1, BackgroundTransparency = 1, TextStrokeTransparency = 1 }
			)
			tween:Play()
			tween.Completed:Wait()
			toast:Destroy()
		end)
		local items = toasts:GetChildren()
		if #items > 6 then
			for _, child in items do
				if child:IsA("TextLabel") then
					child:Destroy()
					break
				end
			end
		end
	end)
end

return HudController
