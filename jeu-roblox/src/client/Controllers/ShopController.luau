--!strict
-- Panneau « Améliorations » : zone suivante, place d'enclos, meilleur filet.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Attributes = require(ReplicatedStorage.Shared.Attributes)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local player = Players.LocalPlayer

local ShopController = {}

local function corner(parent: Instance, radius: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function text(parent: Instance, value: string, size: UDim2, position: UDim2): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Size = size
	l.Position = position
	l.Text = value
	l.Parent = parent
	return l
end

function ShopController:Start()
	local upgrade = Remotes.event("Upgrade")

	local gui = Instance.new("ScreenGui")
	gui.Name = "Shop"
	gui.ResetOnSpawn = false

	local toggle = Instance.new("TextButton")
	toggle.AnchorPoint = Vector2.new(0, 0.5)
	toggle.Position = UDim2.new(0, 12, 0.5, 0)
	toggle.Size = UDim2.fromOffset(150, 46)
	toggle.BackgroundColor3 = Color3.fromRGB(90, 170, 255)
	toggle.Font = Enum.Font.FredokaOne
	toggle.TextScaled = true
	toggle.TextColor3 = Color3.new(1, 1, 1)
	toggle.Text = "Améliorations"
	toggle.Parent = gui
	corner(toggle, 12)

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0, 0.5)
	panel.Position = UDim2.new(0, 172, 0.5, 0)
	panel.Size = UDim2.fromOffset(380, 230)
	panel.BackgroundColor3 = Color3.fromRGB(30, 30, 45)
	panel.BackgroundTransparency = 0.1
	panel.Visible = false
	panel.Parent = gui
	corner(panel, 14)

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 10)
	padding.PaddingBottom = UDim.new(0, 10)
	padding.PaddingLeft = UDim.new(0, 12)
	padding.PaddingRight = UDim.new(0, 12)
	padding.Parent = panel

	local list = Instance.new("UIListLayout")
	list.Padding = UDim.new(0, 8)
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Parent = panel

	local rows: { [string]: { Title: TextLabel, Info: TextLabel, Button: TextButton } } = {}

	local function row(key: string, order: number)
		local frame = Instance.new("Frame")
		frame.LayoutOrder = order
		frame.Size = UDim2.new(1, 0, 0, 62)
		frame.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
		frame.Parent = panel
		corner(frame, 10)

		local title = text(frame, "", UDim2.fromScale(0.6, 0.45), UDim2.fromScale(0.04, 0.08))
		local info = text(frame, "", UDim2.fromScale(0.6, 0.35), UDim2.fromScale(0.04, 0.55))
		info.TextColor3 = Color3.fromRGB(190, 190, 210)

		local button = Instance.new("TextButton")
		button.AnchorPoint = Vector2.new(1, 0.5)
		button.Position = UDim2.fromScale(0.97, 0.5)
		button.Size = UDim2.fromScale(0.33, 0.7)
		button.BackgroundColor3 = Color3.fromRGB(90, 200, 110)
		button.Font = Enum.Font.FredokaOne
		button.TextScaled = true
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Parent = frame
		corner(button, 8)

		rows[key] = { Title = title, Info = info, Button = button }
	end

	row("Zone", 1)
	row("Slot", 2)
	row("Net", 3)

	local function setButton(button: TextButton, price: number?)
		if price then
			button.Text = Config.FormatMoney(price)
			button.Active = true
			local money = Attributes.number(player, "Money", 0)
			button.BackgroundColor3 = if money >= price
				then Color3.fromRGB(90, 200, 110)
				else Color3.fromRGB(120, 120, 130)
		else
			button.Text = "Max"
			button.Active = false
			button.BackgroundColor3 = Color3.fromRGB(80, 80, 90)
		end
	end

	local function refresh()
		local zones = Attributes.number(player, "Zones", 1)
		local nextZone = Config.Zones[zones + 1]
		rows.Zone.Title.Text = if nextZone then nextZone.Name else "Toutes les zones"
		rows.Zone.Info.Text = if nextZone
			then `Nouvelle zone ({zones + 1}/{#Config.Zones})`
			else "Tout est débloqué !"
		setButton(rows.Zone.Button, if nextZone then nextZone.Price else nil)

		local slots = Attributes.number(player, "Slots", Config.Economy.StartingSlots)
		rows.Slot.Title.Text = "Agrandir l'enclos"
		rows.Slot.Info.Text = `{slots} → {slots + 1} places`
		setButton(
			rows.Slot.Button,
			if slots < Config.Economy.MaxSlots then Config.Economy.SlotPrice(slots) else nil
		)

		local netLevel = Attributes.number(player, "NetLevel", 1)
		local nextNet = Config.Economy.Nets[netLevel + 1]
		rows.Net.Title.Text = if nextNet then nextNet.Name else "Meilleur filet"
		rows.Net.Info.Text = if nextNet
			then `Capture {math.floor((1 - nextNet.CaptureFactor) * 100 + 0.5)} % plus rapide`
			else "Tu as le meilleur filet"
		setButton(rows.Net.Button, if nextNet then nextNet.Price else nil)
	end

	rows.Zone.Button.Activated:Connect(function()
		upgrade:FireServer("Zone", (Attributes.number(player, "Zones", 1)) + 1)
	end)
	rows.Slot.Button.Activated:Connect(function()
		upgrade:FireServer("Slot")
	end)
	rows.Net.Button.Activated:Connect(function()
		upgrade:FireServer("Net")
	end)
	toggle.Activated:Connect(function()
		panel.Visible = not panel.Visible
		refresh()
	end)

	for _, attribute in { "Money", "Zones", "Slots", "NetLevel" } do
		player:GetAttributeChangedSignal(attribute):Connect(function()
			if panel.Visible then
				refresh()
			end
		end)
	end

	gui.Parent = player:WaitForChild("PlayerGui")
	refresh()
end

return ShopController
