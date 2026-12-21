--!strict
-- Kit de construction du style « low-poly pastel » (validé avec Blender, voir
-- blender/style_test.py) : dalles de pierre en cercles, falaises en blocs empilés
-- avec de l'herbe dessus, eau turquoise plate, arbres et rochers en blocs.
-- Tout est en pièces lisses aux couleurs douces, sans texture réaliste.

local StyleKit = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

StyleKit.Palette = {
	Stone = {
		rgb(150, 150, 196),
		rgb(140, 140, 188),
		rgb(158, 156, 204),
		rgb(132, 134, 180),
		rgb(146, 146, 192),
	},
	Grout = rgb(52, 50, 88),
	Cliff = { rgb(122, 118, 168), rgb(112, 108, 158), rgb(132, 126, 176) },
	Grass = { rgb(104, 164, 96), rgb(116, 174, 102), rgb(96, 154, 90) },
	Water = rgb(90, 215, 225),
	Sand = rgb(236, 220, 176),
	Wood = rgb(120, 86, 70),
}

local random = Random.new(2026)
StyleKit.Random = random

function StyleKit.pick<T>(list: { T }): T
	return list[random:NextInteger(1, #list)]
end

-- Pièce ancrée, lisse, sans bosses.
function StyleKit.part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for key, value in props do
		(p :: any)[key] = value
	end
	p.Parent = parent
	return p
end

-- Texture « studs » (texture n°1 du kit, voir tools/make_studs_texture.py et
-- assets/textures/studs_overlay.png) : image transparente posée sur les 6 faces,
-- la couleur de la pièce donne la teinte. Il faut d'abord importer l'image dans
-- Roblox (Gestionnaire de ressources de Studio) et coller son id ici ; tant que
-- c'est vide, StyleKit.studs ne fait rien.
StyleKit.STUDS_TEXTURE = ""

function StyleKit.studs(part: BasePart, tile: number?)
	if StyleKit.STUDS_TEXTURE == "" then
		return
	end
	local size = tile or 2
	for _, face in Enum.NormalId:GetEnumItems() do
		local t = Instance.new("Texture")
		t.Name = "Studs"
		t.Texture = StyleKit.STUDS_TEXTURE
		t.Face = face
		t.StudsPerTileU = size
		t.StudsPerTileV = size
		t.Parent = part
	end
end

-- Disque plat (cylindre couché) dont le dessus est à la hauteur `top`.
function StyleKit.disc(
	parent: Instance,
	center: Vector3,
	radius: number,
	top: number,
	thickness: number,
	color: Color3,
	name: string?
): Part
	return StyleKit.part(parent, {
		Name = name or "Disc",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(thickness, radius * 2, radius * 2),
		CFrame = CFrame.new(center.X, top - thickness / 2, center.Z) * CFrame.Angles(0, 0, math.pi / 2),
		Color = color,
	})
end

-- Place en dalles : anneaux concentriques de dalles séparées par des joints sombres.
-- La première dalle (au centre) est ronde. Renvoie le rayon extérieur.
function StyleKit.slabPlaza(
	parent: Instance,
	center: Vector3,
	top: number,
	radius: number,
	ringWidth: number?
)
	local width = ringWidth or 9
	local gap = 0.9
	StyleKit.disc(parent, center, radius + 0.5, top - 0.2, 1.2, StyleKit.Palette.Grout, "Grout")
	StyleKit.disc(parent, center, width * 0.9, top + 0.15, 1.3, StyleKit.pick(StyleKit.Palette.Stone), "Slab")
	local inner = width * 0.9 + gap
	while inner < radius - 2 do
		local outer = math.min(inner + width, radius)
		local middle = (inner + outer) / 2
		local count = math.max(6, math.floor(2 * math.pi * middle / 11))
		local offset = random:NextNumber()
		for k = 1, count do
			local angle = (k + offset) / count * math.pi * 2
			local arc = 2 * math.pi * middle / count
			local height = 1.2 + random:NextNumber(-0.15, 0.2)
			local position = center + Vector3.new(math.cos(angle) * middle, 0, math.sin(angle) * middle)
			StyleKit.part(parent, {
				Name = "Slab",
				Size = Vector3.new(outer - inner - gap, height, arc - gap),
				CFrame = CFrame.new(position.X, top - height / 2 + 0.15, position.Z)
					* CFrame.Angles(0, -angle, 0)
					* CFrame.Angles(random:NextNumber(-0.012, 0.012), 0, random:NextNumber(-0.012, 0.012)),
				Color = StyleKit.pick(StyleKit.Palette.Stone),
			})
		end
		inner = outer + gap
	end
end

-- Bloc de falaise avec son tapis d'herbe. Renvoie le haut du bloc.
local function cliffBlock(
	parent: Instance,
	position: Vector3,
	size: Vector3,
	yaw: number,
	grass: boolean?
): number
	local tilt = CFrame.Angles(random:NextNumber(-0.05, 0.05), 0, random:NextNumber(-0.05, 0.05))
	local frame = CFrame.new(position + Vector3.new(0, size.Y / 2, 0)) * CFrame.Angles(0, yaw, 0) * tilt
	StyleKit.part(parent, {
		Name = "Cliff",
		Size = size,
		CFrame = frame,
		Color = StyleKit.pick(StyleKit.Palette.Cliff),
	})
	if grass ~= false then
		StyleKit.part(parent, {
			Name = "CliffGrass",
			Size = Vector3.new(size.X * 1.05, 1.4, size.Z * 1.03),
			CFrame = frame * CFrame.new(0, size.Y / 2 + 0.2, 0),
			Color = StyleKit.pick(StyleKit.Palette.Grass),
			CanCollide = false,
		})
	end
	return position.Y + size.Y
end

-- Amas de 2 ou 3 blocs empilés, un peu décalés.
function StyleKit.cliffCluster(parent: Instance, base: Vector3, yaw: number, height: number, width: number?)
	local w = width or random:NextNumber(14, 26)
	local y = base.Y
	for level = 0, random:NextInteger(1, 2) do
		local size = w * (1 - level * 0.18)
		local h = height * random:NextNumber(0.35, 0.55)
		local offset = Vector3.new(random:NextNumber(-4, 4), 0, random:NextNumber(-4, 4))
		y = cliffBlock(
			parent,
			Vector3.new(base.X, y, base.Z) + offset,
			Vector3.new(size, h, size * random:NextNumber(0.75, 1.2)),
			yaw + random:NextNumber(-0.5, 0.5)
		) - 1.5
	end
end

-- Ceinture de falaises : ferme la carte (deux rangées, la seconde plus haute).
function StyleKit.cliffRing(parent: Instance, center: Vector3, radius: number, height: number, rows: number?)
	for row = 0, (rows or 2) - 1 do
		local r = radius + row * 38
		local count = math.floor(2 * math.pi * r / 34)
		for i = 1, count do
			local angle = i / count * math.pi * 2 + random:NextNumber(-0.01, 0.01)
			local position = center + Vector3.new(math.cos(angle) * r, 0, math.sin(angle) * r)
			StyleKit.cliffCluster(
				parent,
				position,
				angle,
				height * (1 + row * 0.7) * random:NextNumber(0.8, 1.15),
				random:NextNumber(40, 60)
			)
		end
	end
end

-- Arbre en blocs : tronc carré et feuillage en cubes.
function StyleKit.tree(parent: Instance, position: Vector3, leaves: Color3, scale: number)
	local height = random:NextNumber(8, 13) * scale
	StyleKit.part(parent, {
		Name = "Trunk",
		Size = Vector3.new(1.8, height, 1.8) * Vector3.new(scale, 1, scale),
		CFrame = CFrame.new(position + Vector3.new(0, height / 2, 0))
			* CFrame.Angles(0, random:NextNumber(0, 1.5), 0),
		Color = StyleKit.Palette.Wood,
	})
	for i = 1, 3 do
		local size = random:NextNumber(5, 8) * scale * (1 - (i - 1) * 0.2)
		StyleKit.part(parent, {
			Name = "Leaves",
			Size = Vector3.one * size,
			CFrame = CFrame.new(
				position
					+ Vector3.new(
						random:NextNumber(-1.5, 1.5) * scale,
						height + (i - 1) * size * 0.55,
						random:NextNumber(-1.5, 1.5) * scale
					)
			) * CFrame.Angles(
				random:NextNumber(-0.3, 0.3),
				random:NextNumber(0, 1.5),
				random:NextNumber(-0.3, 0.3)
			),
			Color = leaves:Lerp(Color3.new(1, 1, 1), (i - 1) * 0.05),
		})
	end
end

function StyleKit.rock(parent: Instance, position: Vector3, size: number, color: Color3?)
	StyleKit.part(parent, {
		Name = "Rock",
		Size = Vector3.new(size, size * 0.75, size * random:NextNumber(0.8, 1.2)),
		CFrame = CFrame.new(position + Vector3.new(0, size * 0.3, 0)) * CFrame.Angles(
			random:NextNumber(-0.2, 0.2),
			random:NextNumber(0, 6.28),
			random:NextNumber(-0.2, 0.2)
		),
		Color = color or StyleKit.pick(StyleKit.Palette.Cliff),
	})
end

function StyleKit.flower(parent: Instance, position: Vector3)
	local colors = { rgb(255, 150, 190), rgb(255, 235, 120), rgb(200, 170, 255), rgb(255, 255, 255) }
	StyleKit.part(parent, {
		Name = "Flower",
		Size = Vector3.new(0.9, 0.9, 0.9),
		CFrame = CFrame.new(position + Vector3.new(0, 0.5, 0))
			* CFrame.Angles(0, random:NextNumber(0, 1.5), 0),
		Color = colors[random:NextInteger(1, #colors)],
		CanCollide = false,
	})
end

function StyleKit.lily(parent: Instance, position: Vector3)
	StyleKit.disc(
		parent,
		position,
		random:NextNumber(1.2, 2.2),
		position.Y + 0.1,
		0.2,
		rgb(110, 190, 100),
		"Lily"
	).CanCollide =
		false
end

function StyleKit.crystal(parent: Instance, position: Vector3, color: Color3, height: number)
	local p = StyleKit.part(parent, {
		Name = "Crystal",
		Size = Vector3.new(height * 0.35, height, height * 0.35),
		CFrame = CFrame.new(position + Vector3.new(0, height * 0.4, 0)) * CFrame.Angles(
			random:NextNumber(-0.3, 0.3),
			random:NextNumber(0, 6.28),
			random:NextNumber(-0.3, 0.3)
		),
		Color = color,
		Material = Enum.Material.Neon,
		Transparency = 0.1,
	})
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = height * 1.5
	light.Brightness = 0.7
	light.Parent = p
end

function StyleKit.cloud(parent: Instance, position: Vector3, size: number)
	for i = 1, 3 do
		StyleKit.part(parent, {
			Name = "Cloud",
			Size = Vector3.new(size, size * 0.45, size * 0.7) * random:NextNumber(0.6, 1),
			CFrame = CFrame.new(
				position + Vector3.new((i - 2) * size * 0.5, random:NextNumber(-1, 1) * size * 0.1, 0)
			),
			Color = Color3.new(1, 1, 1),
			Transparency = 0.15,
			CanCollide = false,
			CanQuery = false,
		})
	end
end

return StyleKit
