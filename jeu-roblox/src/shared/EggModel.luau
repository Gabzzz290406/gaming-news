--!strict
-- Modèle d'un œuf : la couleur dit sa rareté, la créature à l'intérieur reste
-- une surprise jusqu'à l'éclosion.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local EggModel = {}

EggModel.Height = 2.8

function EggModel.Build(rarityName: string, accent: Color3?): Model
	local rarity = Config.Rarities[rarityName]
	local scale = 1 + (rarity.Order - 1) * 0.12

	local model = Instance.new("Model")
	model.Name = "Egg"
	model:SetAttribute("Rarity", rarityName)

	local shell = Instance.new("Part")
	shell.Name = "Shell"
	shell.Anchored = true
	shell.CanCollide = false
	shell.Size = Vector3.new(2, EggModel.Height, 2) * scale
	shell.Color = Color3.fromRGB(250, 245, 230):Lerp(rarity.Color, 0.55)
	shell.Material = Enum.Material.SmoothPlastic
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = shell
	shell.Parent = model
	model.PrimaryPart = shell

	-- Taches de couleur.
	local spotColor = accent or rarity.Color
	for i = 1, 4 do
		local spot = Instance.new("Part")
		spot.Name = "Spot"
		spot.CanCollide = false
		spot.Massless = true
		spot.Size = Vector3.new(0.7, 0.7, 0.2) * scale
		spot.Color = spotColor
		spot.Material = if rarity.Order >= 4 then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local spotMesh = Instance.new("SpecialMesh")
		spotMesh.MeshType = Enum.MeshType.Sphere
		spotMesh.Parent = spot
		local angle = i * math.pi / 2 + 0.4
		local height = (if i % 2 == 0 then 0.35 else -0.2) * scale
		spot.CFrame = CFrame.Angles(0, angle, 0) * CFrame.new(0, height, -0.95 * scale)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = shell
		weld.Part1 = spot
		weld.Parent = spot
		spot.Parent = model
	end

	if rarity.Order >= 3 then
		local light = Instance.new("PointLight")
		light.Color = rarity.Color
		light.Range = 6 + rarity.Order * 2
		light.Brightness = 1.2
		light.Parent = shell
	end
	if rarity.Order >= 4 then
		local sparkles = Instance.new("ParticleEmitter")
		sparkles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		sparkles.Color = ColorSequence.new(rarity.Color)
		sparkles.Size = NumberSequence.new(0.35, 0)
		sparkles.Lifetime = NumberRange.new(0.8, 1.4)
		sparkles.Rate = 6 + rarity.Order * 2
		sparkles.Speed = NumberRange.new(1, 2)
		sparkles.SpreadAngle = Vector2.new(180, 180)
		sparkles.Parent = shell
	end

	model.WorldPivot = CFrame.new()
	return model
end

-- Petite étiquette au-dessus de l'œuf. Renvoie la ligne du bas, modifiable.
function EggModel.AddLabel(
	model: Model,
	title: string,
	color: Color3,
	extra: string?,
	distance: number?
): TextLabel
	local shell = model.PrimaryPart :: BasePart
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromOffset(150, 40)
	gui.StudsOffsetWorldSpace = Vector3.new(0, shell.Size.Y * 0.5 + 1.6, 0)
	gui.MaxDistance = distance or 45
	gui.Parent = shell
	local layout = Instance.new("UIListLayout")
	layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	layout.Parent = gui
	local function line(text: string, lineColor: Color3, height: number): TextLabel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(1, 0, 0, height)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = lineColor
		label.TextStrokeTransparency = 0.3
		label.Text = text
		label.Parent = gui
		return label
	end
	line(title, color, 22)
	return line(extra or "", Color3.new(1, 1, 1), 16)
end

return EggModel
