--!strict
-- Silhouettes des petites créatures propres à une zone élémentaire. Chaque
-- fonction construit toute la créature autour de son corps (Body), qui
-- regarde vers -Z. Utilisé par CreatureModel.
-- Les tailles et positions sont des parts de la taille du corps (s).

type Helpers = {
	newPart: (Model, string, Enum.PartType, Vector3, Color3) -> Part,
	at: (BasePart, BasePart, CFrame) -> (),
	addEyes: (Model, BasePart, number, number, number, number) -> (),
}

type Builder = (Model, BasePart, any, Vector3) -> ()

local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local PINK = Color3.fromRGB(255, 160, 170)
local GOLD = Color3.fromRGB(255, 180, 60)

local ZoneCreatureModels = {}

function ZoneCreatureModels.register(builders: { [string]: Builder }, helpers: Helpers)
	local newPart, at, addEyes = helpers.newPart, helpers.at, helpers.addEyes

	-- Renvoie de quoi ajouter au modèle des ovales et des blocs, placés par rapport à une pièce.
	local function sculptor(model: Model)
		local function add(shape: Enum.PartType)
			return function(parent: BasePart, name: string, size: Vector3, color: Color3, offset: CFrame)
				local part = newPart(model, name, shape, size, color)
				at(part, parent, offset)
				return part
			end
		end
		return add(Enum.PartType.Ball), add(Enum.PartType.Block)
	end

	-- Perlouche (Lagon) : bébé tortue, une grosse perle posée sur la carapace.
	builders.PearlTurtle = function(model: Model, body: BasePart, def: any, s: Vector3)
		local oval = sculptor(model)
		local skin = def.Body:Lerp(WHITE, 0.45)
		local shellSize = s * Vector3.new(1.3, 0.9, 0.85)
		local shell = oval(body, "Shell", shellSize, def.Body, CFrame.new(0, s.Y * 0.18, s.Z * 0.05))
		local rim = def.Body:Lerp(BLACK, 0.25)
		oval(shell, "Rim", shellSize * Vector3.new(1.08, 0.25, 1.08), rim, CFrame.new(0, -s.Y * 0.12, 0))
		for i = 1, 6 do
			local angle = i * math.pi / 3
			local spot = shellSize * Vector3.new(math.cos(angle) * 0.37, 0.29, math.sin(angle) * 0.37)
			oval(shell, "ShellSpot", Vector3.one * s.X * 0.26, skin, CFrame.new(spot))
		end
		local pearl = oval(shell, "Pearl", Vector3.one * s.X * 0.52, def.Accent, CFrame.new(0, s.Y * 0.58, 0))
		pearl.Reflectance = 0.15

		local head = oval(body, "Head", Vector3.one * s.X * 0.8, skin, CFrame.new(0, s.Y * 0.2, -s.Z * 0.6))
		addEyes(model, head, s.X * 0.34, s.X * 0.06, s.X * 0.18, s.X * 0.26)
		for _, side in { -1, 1 } do
			local cheek = Vector3.new(side * 0.27, -0.1, -0.27) * s.X
			oval(head, "Cheek", Vector3.one * s.X * 0.13, PINK, CFrame.new(cheek))
			local front = CFrame.new(side * s.X * 0.75, -s.Y * 0.22, -s.Z * 0.24)
				* CFrame.Angles(0, side * -0.5, 0)
			oval(body, "Flipper", s * Vector3.new(0.85, 0.16, 0.22), skin, front)
			local back = CFrame.new(side * s.X * 0.55, -s.Y * 0.3, s.Z * 0.38)
				* CFrame.Angles(0, side * -0.7, 0)
			oval(body, "Flipper", s * Vector3.new(0.5, 0.16, 0.16), skin, back)
		end
	end

	-- Scorillon (Volcan) : scarabée de lave refroidie, la lave brille entre ses élytres.
	builders.LavaBeetle = function(model: Model, body: BasePart, def: any, s: Vector3)
		local oval = sculptor(model)
		local rock = def.Body:Lerp(WHITE, 0.12)
		local seam = CFrame.new(0, s.Y * 0.13, s.Z * 0.1)
		oval(body, "Lava", s * Vector3.new(0.4, 1, 0.92), def.Accent, seam).Material = Enum.Material.Neon

		local head = oval(body, "Head", Vector3.one * s.X * 0.72, rock, CFrame.new(0, 0, -s.Z * 0.5))
		addEyes(model, head, s.X * 0.3, s.X * 0.06, s.X * 0.17, s.X * 0.24)
		local hornCF = CFrame.new(0, s.X * 0.42, -s.X * 0.12) * CFrame.Angles(-0.4, 0, 0)
		local horn = oval(head, "Horn", Vector3.new(0.17, 0.6, 0.17) * s.X, def.Body, hornCF)
		local tip = oval(horn, "HornTip", Vector3.one * s.X * 0.17, def.Accent, CFrame.new(0, s.X * 0.27, 0))
		tip.Material = Enum.Material.Neon

		for _, side in { -1, 1 } do
			local wingCF = CFrame.new(side * s.X * 0.3, s.Y * 0.08, s.Z * 0.1)
			local wing = oval(body, "Elytron", s * Vector3.new(0.62, 0.98, 0.95), rock, wingCF)
			for i = 1, 3 do
				local ember = s * Vector3.new(side * 0.2, 0.3 - i * 0.02, (i - 2) * 0.2)
				local dot = oval(wing, "Ember", Vector3.one * s.X * 0.17, def.Accent, CFrame.new(ember))
				dot.Material = Enum.Material.Neon
				local hip = CFrame.new(side * s.X * 0.52, -s.Y * 0.42, (i - 2) * s.Z * 0.26)
				local legSize = Vector3.new(s.X * 0.16, s.Y * 0.5, s.X * 0.16)
				oval(body, "Leg", legSize, def.Body, hip * CFrame.Angles(0, 0, side * 0.4))
			end
		end
	end

	-- Flocouette (Glace) : chouette ronde en neige, un flocon dessiné sur le ventre.
	builders.SnowOwl = function(model: Model, body: BasePart, def: any, s: Vector3)
		local oval, block = sculptor(model)
		local shade = def.Body:Lerp(def.Accent, 0.35)
		addEyes(model, body, s.Z * 0.47, s.Y * 0.16, s.X * 0.19, s.X * 0.25)
		oval(body, "Beak", s * Vector3.new(0.11, 0.17, 0.16), GOLD, CFrame.new(0, s.Y * 0.03, -s.Z * 0.51))
		local tailCF = CFrame.new(0, -s.Y * 0.22, s.Z * 0.5) * CFrame.Angles(0.3, 0, 0)
		oval(body, "Tail", s * Vector3.new(0.38, 0.12, 0.42), shade, tailCF)
		for i = 1, 3 do
			local belly = CFrame.new(0, -s.Y * 0.2, -s.Z * 0.465) * CFrame.Angles(-0.41, 0, 0)
			local flake = belly * CFrame.Angles(0, 0, i * math.pi / 3)
			local arm = block(body, "Snowflake", s * Vector3.new(0.3, 0.05, 0.05), def.Accent, flake)
			arm.Material = Enum.Material.Neon
		end
		for _, side in { -1, 1 } do
			local disc = CFrame.new(side * s.X * 0.19, s.Y * 0.16, -s.Z * 0.4)
			oval(body, "FaceDisc", s * Vector3.new(0.42, 0.42, 0.17), shade, disc)
			local tuftCF = CFrame.new(side * s.X * 0.28, s.Y * 0.47, -s.Z * 0.06)
				* CFrame.Angles(0, 0, side * -0.4)
			oval(body, "Tuft", s * Vector3.new(0.15, 0.4, 0.13), def.Accent, tuftCF)
			local wingCF = CFrame.new(side * s.X * 0.49, -s.Y * 0.06, s.Z * 0.05)
				* CFrame.Angles(0, 0, side * 0.2)
			oval(body, "Wing", s * Vector3.new(0.17, 0.62, 0.5), shade, wingCF)
			local foot = CFrame.new(side * s.X * 0.17, -s.Y * 0.52, -s.Z * 0.12)
			oval(body, "Foot", s * Vector3.new(0.2, 0.12, 0.28), GOLD, foot)
		end
	end

	-- Voltaupe (Foudre) : taupe aux grosses griffes électriques, des éclairs sur le dos.
	builders.StormMole = function(model: Model, body: BasePart, def: any, s: Vector3)
		local oval, block = sculptor(model)
		local muzzle = def.Body:Lerp(WHITE, 0.4)
		addEyes(model, body, s.Z * 0.37, s.Y * 0.24, s.X * 0.25, s.X * 0.25)
		oval(body, "Snout", s * Vector3.new(0.5, 0.42, 0.34), muzzle, CFrame.new(0, -s.Y * 0.06, -s.Z * 0.48))
		oval(body, "Nose", Vector3.one * s.X * 0.22, PINK, CFrame.new(0, 0, -s.Z * 0.64))
		oval(body, "Tail", s * Vector3.new(0.12, 0.13, 0.4), PINK, CFrame.new(0, -s.Y * 0.05, s.Z * 0.62))
		local bulb = CFrame.new(0, -s.Y * 0.05, s.Z * 0.82)
		oval(body, "TailTip", Vector3.one * s.X * 0.22, def.Accent, bulb).Material = Enum.Material.Neon

		-- Chaque éclair est un zigzag de trois barres posées bout à bout.
		for i = 1, 3 do
			local scale = s.Y * (0.34 - math.abs(i - 2) * 0.08)
			local barSize = Vector3.new(s.X * 0.09, scale, s.X * 0.12)
			local first = CFrame.new(0, s.Y * 0.52, (i - 2) * s.Z * 0.22) * CFrame.Angles(0.6, 0, 0)
			local bar = block(body, "Bolt", barSize, def.Accent, first)
			bar.Material = Enum.Material.Neon
			for _, turn in { -1.5, 1.5 } do
				local joint = CFrame.new(0, scale * 0.45, 0) * CFrame.Angles(turn, 0, 0)
				bar = block(bar, "Bolt", barSize, def.Accent, joint * CFrame.new(0, scale * 0.45, 0))
				bar.Material = Enum.Material.Neon
			end
		end

		for _, side in { -1, 1 } do
			local pawCF = CFrame.new(side * s.X * 0.52, -s.Y * 0.38, -s.Z * 0.32)
				* CFrame.Angles(0, side * -0.2, 0)
			local paw = oval(body, "Paw", s * Vector3.new(0.46, 0.3, 0.24), PINK, pawCF)
			for i = 1, 3 do
				local claw = CFrame.new(s * Vector3.new((i - 2) * 0.14, -0.04, -0.13))
				local tip = oval(paw, "Claw", s * Vector3.new(0.1, 0.13, 0.16), def.Accent, claw)
				tip.Material = Enum.Material.Neon
			end
			local foot = CFrame.new(side * s.X * 0.35, -s.Y * 0.44, s.Z * 0.3)
			oval(body, "Foot", s * Vector3.new(0.28, 0.18, 0.2), PINK, foot)
		end
	end

	-- Plumousse (Air) : petit nuage rond avec des ailes, une huppe et une queue en plumes.
	builders.FeatherCloud = function(model: Model, body: BasePart, def: any, s: Vector3)
		local oval = sculptor(model)
		addEyes(model, body, s.Z * 0.47, s.Y * 0.14, s.X * 0.18, s.X * 0.24)
		for i = 1, 7 do
			local angle = i * math.pi * 2 / 7
			local puff = s * Vector3.new(math.cos(angle) * 0.4, -0.27, math.sin(angle) * 0.4)
			oval(body, "Puff", Vector3.one * s.X * (0.46 + i % 2 * 0.08), def.Body, CFrame.new(puff))
		end
		for i = 1, 3 do
			local fan = i - 2
			local crest = CFrame.new(0, s.Y * 0.42, 0) * CFrame.Angles(0, 0, fan * -0.5)
			local crestSize = s * Vector3.new(0.14, 0.44, 0.1)
			oval(body, "Crest", crestSize, def.Accent, crest * CFrame.new(0, s.Y * 0.2, 0))
			local tail = CFrame.new(0, 0, s.Z * 0.4) * CFrame.Angles(0.3, fan * 0.45, 0)
			local tailSize = s * Vector3.new(0.22, 0.08, 0.62)
			oval(body, "TailFeather", tailSize, def.Accent, tail * CFrame.new(0, 0, s.Z * 0.3))
		end
		for _, side in { -1, 1 } do
			local cheek = CFrame.new(side * s.X * 0.3, 0, -s.Z * 0.39)
			oval(body, "Cheek", Vector3.one * s.X * 0.12, PINK, cheek)
			local puff = CFrame.new(side * s.X * 0.24, s.Y * 0.3, s.Z * 0.08)
			oval(body, "Puff", Vector3.one * s.X * 0.46, def.Body, puff)
			for i = 1, 3 do
				local color = def.Accent:Lerp(WHITE, (i - 1) * 0.25)
				local wing = CFrame.new(side * s.X * 0.42, s.Y * 0.05, s.Z * 0.08)
					* CFrame.Angles(0, 0, side * (i * 0.38 - 0.5))
				local size = s * Vector3.new(0.6 + i * 0.08, 0.13, 0.26)
				oval(body, "WingFeather", size, color, wing * CFrame.new(side * s.X * 0.32, 0, 0))
			end
		end
	end
end

return ZoneCreatureModels
