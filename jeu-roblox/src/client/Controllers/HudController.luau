--!strict
-- Affiche l'argent du joueur en haut de l'écran.

local Players = game:GetService("Players")

local player = Players.LocalPlayer

local HudController = {}

local function formatMoney(value: number): string
	local text = tostring(math.floor(value))
	local formatted = text:reverse():gsub("(%d%d%d)", "%1 "):reverse()
	return (formatted:gsub("^ ", "")) .. " $"
end

function HudController:Start()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Hud"
	gui.ResetOnSpawn = false

	local label = Instance.new("TextLabel")
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.Position = UDim2.new(0.5, 0, 0, 12)
	label.Size = UDim2.fromOffset(220, 44)
	label.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
	label.BackgroundTransparency = 0.2
	label.TextColor3 = Color3.fromRGB(120, 230, 120)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.Text = "…"
	label.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = label

	gui.Parent = player:WaitForChild("PlayerGui")

	local function refresh()
		local money = player:GetAttribute("Money")
		label.Text = if type(money) == "number" then formatMoney(money) else "…"
	end
	player:GetAttributeChangedSignal("Money"):Connect(refresh)
	refresh()
end

return HudController
