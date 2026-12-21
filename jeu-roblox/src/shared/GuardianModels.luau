--!strict
-- Silhouettes des gardiens légendaires (un par zone élémentaire). Chaque
-- fonction construit toute la créature autour de son corps (Body), qui
-- regarde vers -Z. Utilisé par CreatureModel.

type Helpers = {
	newPart: (Model, string, Enum.PartType, Vector3, Color3) -> Part,
	at: (BasePart, BasePart, CFrame) -> (),
}

type Builder = (Model, BasePart, any, Vector3) -> ()

local GuardianModels = {}

function GuardianModels.register(builders: { [string]: Builder }, helpers: Helpers)
	local newPart, at = helpers.newPart, helpers.at

	local function piece(
		model: Model,
		parent: BasePart,
		name: string,
		shape: Enum.PartType,
		size: Vector3,
		color: Color3,
		offset: CFrame
	): Part
		local part = newPart(model, name, shape, size, color)
		at(part, parent, offset)
		return part
	end

	local function oval(
		model: Model,
		parent: BasePart,
		name: string,
		size: Vector3,
		color: Color3,
		offset: CFrame
	): Part
		return piece(model, parent, name, Enum.PartType.Ball, size, color, offset)
	end

	local function block(
		model: Model,
		parent: BasePart,
		name: string,
		size: Vector3,
		color: Color3,
		offset: CFrame
	): Part
		return piece(model, parent, name, Enum.PartType.Block, size, color, offset)
	end

	-- Cylindre debout (l'axe d'un cylindre Roblox est X : on le tourne).
	local function pillar(
		model: Model,
		parent: BasePart,
		name: string,
		height: number,
		width: number,
		color: Color3,
		offset: CFrame
	): Part
		return piece(
			model,
			parent,
			name,
			Enum.PartType.Cylinder,
			Vector3.new(height, width, width),
			color,
			offset * CFrame.Angles(0, 0, math.rad(90))
		)
	end

	local function glow(part: BasePart): BasePart
		part.Material = Enum.Material.Neon
		return part
	end

	local function eyes(
		model: Model,
		head: BasePart,
		size: number,
		spread: number,
		height: number,
		front: number,
		iris: Color3
	)
		for _, side in { -1, 1 } do
			local eye = oval(
				model,
				head,
				"Eye",
				Vector3.one * size,
				Color3.new(1, 1, 1),
				CFrame.new(side * spread, height, -front) * CFrame.Angles(0, side * -0.4, 0)
			)
			oval(model, eye, "Iris", Vector3.one * size * 0.65, iris, CFrame.new(0, 0, -size * 0.22))
			oval(
				model,
				eye,
				"Pupil",
				Vector3.one * size * 0.35,
				Color3.fromRGB(20, 20, 30),
				CFrame.new(0, 0, -size * 0.36)
			)
			glow(
				oval(
					model,
					eye,
					"Shine",
					Vector3.one * size * 0.15,
					Color3.new(1, 1, 1),
					CFrame.new(size * 0.1, size * 0.12, -size * 0.45)
				)
			)
		end
	end

	local function legs(
		model: Model,
		body: BasePart,
		s: Vector3,
		thickness: number,
		color: Color3,
		hoof: Color3?
	)
		local height = s.Y * 0.55
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				local leg = pillar(
					model,
					body,
					"Leg",
					height,
					s.X * thickness,
					color,
					CFrame.new(x * s.X * 0.3, -s.Y * 0.45, z * s.Z * 0.3)
				)
				if hoof then
					piece(
						model,
						leg,
						"Hoof",
						Enum.PartType.Cylinder,
						Vector3.new(s.Y * 0.1, s.X * thickness * 1.15, s.X * thickness * 1.15),
						hoof,
						CFrame.new(-height * 0.48, 0, 0)
					)
				end
			end
		end
	end

	local function particles(
		parent: BasePart,
		color: Color3,
		texture: string,
		rate: number,
		size: number,
		speed: number
	)
		local emitter = Instance.new("ParticleEmitter")
		emitter.Texture = texture
		emitter.Color = ColorSequence.new(color)
		emitter.Size = NumberSequence.new(size, 0)
		emitter.Lifetime = NumberRange.new(1, 2)
		emitter.Rate = rate
		emitter.Speed = NumberRange.new(speed * 0.5, speed)
		emitter.SpreadAngle = Vector2.new(25, 25)
		emitter.Parent = parent
	end

	-- Fournaise (volcan) : bison d'obsidienne, bosse en cratère qui fume, crinière de lave.
	builders.VolcanoBison = function(model: Model, body: BasePart, def: any, s: Vector3)
		local lava = def.Accent
		local hump = oval(
			model,
			body,
			"Hump",
			Vector3.new(s.X * 0.85, s.Y * 0.8, s.Z * 0.55),
			def.Body,
			CFrame.new(0, s.Y * 0.38, -s.Z * 0.15)
		)
		local crater = pillar(
			model,
			hump,
			"Crater",
			s.Y * 0.25,
			s.X * 0.45,
			def.Body:Lerp(Color3.new(0, 0, 0), 0.3),
			CFrame.new(0, s.Y * 0.32, 0)
		)
		local pool = glow(
			oval(
				model,
				crater,
				"Lava",
				Vector3.new(s.X * 0.38, s.Y * 0.12, s.X * 0.38),
				lava,
				CFrame.new(s.Y * 0.1, 0, 0) * CFrame.Angles(0, 0, math.rad(-90))
			)
		)
		particles(pool, Color3.fromRGB(90, 85, 85), "rbxasset://textures/particles/smoke_main.dds", 6, 2.5, 4)

		local head = oval(
			model,
			body,
			"Head",
			Vector3.new(s.X * 0.6, s.Y * 0.55, s.Z * 0.35),
			def.Body,
			CFrame.new(0, -s.Y * 0.02, -s.Z * 0.55)
		)
		oval(
			model,
			head,
			"Snout",
			Vector3.new(s.X * 0.45, s.Y * 0.35, s.Z * 0.2),
			def.Body:Lerp(lava, 0.15),
			CFrame.new(0, -s.Y * 0.12, -s.Z * 0.14)
		)
		for _, side in { -1, 1 } do
			local horn = pillar(
				model,
				head,
				"Horn",
				s.X * 0.35,
				s.X * 0.12,
				Color3.fromRGB(25, 20, 30),
				CFrame.new(side * s.X * 0.3, s.Y * 0.15, -s.Z * 0.02) * CFrame.Angles(0, 0, side * -1.1)
			)
			glow(oval(model, horn, "HornTip", Vector3.one * s.X * 0.1, lava, CFrame.new(-s.X * 0.18, 0, 0)))
			glow(
				oval(
					model,
					head,
					"Eye",
					Vector3.new(s.X * 0.1, s.X * 0.07, s.X * 0.06),
					lava,
					CFrame.new(side * s.X * 0.2, s.Y * 0.06, -s.Z * 0.15)
				)
			)
		end
		for i = 1, 7 do
			local angle = (i - 4) * 0.35
			glow(
				oval(
					model,
					body,
					"Mane",
					Vector3.one * s.X * 0.28,
					lava,
					CFrame.new(
						math.sin(angle) * s.X * 0.4,
						s.Y * 0.2 + math.cos(angle) * s.Y * 0.1,
						-s.Z * 0.38
					)
				)
			)
		end
		for _, side in { -1, 1 } do
			for i = 1, 3 do
				glow(
					block(
						model,
						body,
						"Crack",
						Vector3.new(s.X * 0.04, s.Y * 0.35, s.Z * 0.04),
						lava,
						CFrame.new(side * s.X * 0.48, -s.Y * 0.02, (i - 1.5) * s.Z * 0.18)
							* CFrame.Angles(0.4 * (i % 2 - 0.5), 0, 0)
					)
				)
			end
		end
		legs(model, body, s, 0.22, def.Body, Color3.fromRGB(25, 20, 30))
		local tail = oval(
			model,
			body,
			"Tail",
			Vector3.new(s.X * 0.12, s.X * 0.12, s.Z * 0.3),
			def.Body,
			CFrame.new(0, s.Y * 0.1, s.Z * 0.55) * CFrame.Angles(0.6, 0, 0)
		)
		glow(oval(model, tail, "Ember", Vector3.one * s.X * 0.18, lava, CFrame.new(0, 0, s.Z * 0.16)))
	end

	-- Givrecorne (glace) : mammouth de neige aux défenses de cristal et au dos hérissé de glace.
	builders.IceMammoth = function(model: Model, body: BasePart, def: any, s: Vector3)
		local ice = def.Accent
		local fur = def.Body
		local head = oval(
			model,
			body,
			"Head",
			Vector3.new(s.X * 0.7, s.Y * 0.7, s.Z * 0.4),
			fur,
			CFrame.new(0, s.Y * 0.1, -s.Z * 0.5)
		)
		eyes(model, head, s.X * 0.12, s.X * 0.22, s.Y * 0.08, s.Z * 0.16, ice)
		local previous = head
		local trunkOffsets = {
			CFrame.new(0, -s.Y * 0.2, -s.Z * 0.17),
			CFrame.new(0, -s.Y * 0.16, -s.Z * 0.03),
			CFrame.new(0, -s.Y * 0.12, -s.Z * 0.02),
		}
		for index, offset in trunkOffsets do
			local width = s.X * (0.24 - index * 0.04)
			previous = oval(
				model,
				previous,
				"Trunk",
				Vector3.new(width, s.Y * 0.28, width),
				fur,
				offset * CFrame.Angles(-0.35, 0, 0)
			)
		end
		for _, side in { -1, 1 } do
			oval(
				model,
				head,
				"Ear",
				Vector3.new(s.X * 0.08, s.Y * 0.5, s.Z * 0.28),
				fur:Lerp(ice, 0.2),
				CFrame.new(side * s.X * 0.38, s.Y * 0.02, s.Z * 0.03)
			)
			local tusk = pillar(
				model,
				head,
				"Tusk",
				s.Z * 0.4,
				s.X * 0.09,
				ice,
				CFrame.new(side * s.X * 0.2, -s.Y * 0.3, -s.Z * 0.22) * CFrame.Angles(-1.9, side * 0.35, 0)
			)
			tusk.Material = Enum.Material.Glass
			tusk.Transparency = 0.15
		end
		for i = 1, 6 do
			local spike = block(
				model,
				body,
				"IceSpike",
				Vector3.new(s.X * 0.12, s.Y * (0.35 + (i % 2) * 0.15), s.X * 0.12),
				ice,
				CFrame.new((i % 2 - 0.5) * s.X * 0.18, s.Y * 0.5, -s.Z * 0.28 + i * s.Z * 0.1)
					* CFrame.Angles(0.3, 0.6, 0.2)
			)
			spike.Material = Enum.Material.Glass
			spike.Transparency = 0.1
		end
		oval(
			model,
			body,
			"Fur",
			Vector3.new(s.X * 1.05, s.Y * 0.5, s.Z * 0.95),
			fur:Lerp(Color3.new(1, 1, 1), 0.4),
			CFrame.new(0, -s.Y * 0.22, 0)
		)
		legs(model, body, s, 0.26, fur, ice)
		particles(body, Color3.new(1, 1, 1), "rbxasset://textures/particles/sparkles_main.dds", 8, 0.4, 1)
	end

	-- Tonnebouc (foudre) : bélier en laine de nuage d'orage, cornes de cuivre en spirale, éclairs sur les flancs.
	builders.StormRam = function(model: Model, body: BasePart, def: any, s: Vector3)
		local bolt = def.Accent
		local copper = Color3.fromRGB(205, 125, 70)
		for i = 1, 9 do
			local angle = i * 0.7
			oval(
				model,
				body,
				"Cloud",
				Vector3.one * s.X * (0.45 + (i % 3) * 0.08),
				def.Body:Lerp(Color3.new(1, 1, 1), (i % 3) * 0.08),
				CFrame.new(
					math.cos(angle) * s.X * 0.35,
					s.Y * 0.25 + math.sin(angle * 1.3) * s.Y * 0.1,
					(i - 5) * s.Z * 0.08
				)
			)
		end
		local head = oval(
			model,
			body,
			"Head",
			Vector3.new(s.X * 0.42, s.Y * 0.5, s.Z * 0.38),
			Color3.fromRGB(60, 65, 85),
			CFrame.new(0, s.Y * 0.18, -s.Z * 0.52) * CFrame.Angles(0.25, 0, 0)
		)
		eyes(model, head, s.X * 0.12, s.X * 0.15, s.Y * 0.08, s.Z * 0.1, bolt)
		for _, side in { -1, 1 } do
			for i = 1, 8 do
				local t = i * 0.75
				local radius = s.X * (0.36 - i * 0.03)
				local ball = oval(
					model,
					head,
					"Horn",
					Vector3.one * s.X * (0.2 - i * 0.012),
					copper,
					CFrame.new(
						side * (s.X * 0.22 + math.cos(t) * radius),
						s.Y * 0.18 + math.sin(t) * radius,
						s.Z * 0.05 + i * s.Z * 0.012
					)
				)
				ball.Material = Enum.Material.Metal
				if i == 8 then
					glow(ball).Color = bolt
				end
			end
		end
		for _, side in { -1, 1 } do
			local zig = { { 0, 0.15, 0.4 }, { 0.1, 0, -0.5 }, { 0, -0.15, 0.4 } }
			for index, step in zig do
				glow(
					block(
						model,
						body,
						"Bolt",
						Vector3.new(s.X * 0.05, s.Y * 0.28, s.X * 0.08),
						bolt,
						CFrame.new(side * s.X * 0.52, s.Y * step[2], s.Z * (step[1] - 0.05 + index * 0.06))
							* CFrame.Angles(step[3], 0, 0)
					)
				)
			end
		end
		legs(model, body, s, 0.12, Color3.fromRGB(60, 65, 85), bolt)
		particles(body, bolt, "rbxasset://textures/particles/sparkles_main.dds", 10, 0.5, 4)
	end

	-- Tourbillon (air) : chat volant aux oreilles-voiles, queue en spirale et anneaux de vent.
	builders.WindCat = function(model: Model, body: BasePart, def: any, s: Vector3)
		local wind = def.Accent
		local head = oval(
			model,
			body,
			"Head",
			Vector3.new(s.X * 0.75, s.Y * 0.7, s.Z * 0.42),
			def.Body,
			CFrame.new(0, s.Y * 0.2, -s.Z * 0.5)
		)
		eyes(model, head, s.X * 0.18, s.X * 0.2, s.Y * 0.05, s.Z * 0.16, wind)
		oval(
			model,
			head,
			"Nose",
			Vector3.one * s.X * 0.07,
			Color3.fromRGB(255, 170, 180),
			CFrame.new(0, -s.Y * 0.06, -s.Z * 0.2)
		)
		for _, side in { -1, 1 } do
			local ear = oval(
				model,
				head,
				"SailEar",
				Vector3.new(s.X * 0.06, s.Y * 0.9, s.Z * 0.3),
				def.Body,
				CFrame.new(side * s.X * 0.22, s.Y * 0.5, s.Z * 0.02) * CFrame.Angles(0, 0, side * -0.35)
			)
			local inner = oval(
				model,
				ear,
				"SailEarInner",
				Vector3.new(s.X * 0.07, s.Y * 0.7, s.Z * 0.2),
				wind,
				CFrame.new(0, -s.Y * 0.02, -s.Z * 0.01)
			)
			inner.Transparency = 0.3
		end
		local previous = body
		for i = 1, 9 do
			local t = i * 0.8
			previous = oval(
				model,
				body,
				"Tail",
				Vector3.one * s.X * (0.24 - i * 0.018),
				if i % 2 == 0 then wind else def.Body,
				CFrame.new(
					math.cos(t) * s.X * 0.2,
					s.Y * 0.1 + math.sin(t) * s.Y * 0.2,
					s.Z * (0.5 + i * 0.06)
				)
			)
		end
		glow(previous)
		for ring = 1, 2 do
			for i = 1, 14 do
				local angle = i / 14 * math.pi * 2
				local dot = oval(
					model,
					body,
					"WindRing",
					Vector3.one * s.X * 0.1,
					wind,
					CFrame.Angles(ring * 0.5 - 0.25, 0, ring * 0.4)
						* CFrame.new(math.cos(angle) * s.X * 1.1, 0, math.sin(angle) * s.Z * 0.75)
				)
				dot.Transparency = 0.35
				glow(dot)
			end
		end
		legs(model, body, s, 0.12, def.Body, wind)
	end

	-- Lumirion (cieux) : lion ailé d'ivoire et d'or, crinière lumineuse et auréole d'étoiles.
	builders.SkyLion = function(model: Model, body: BasePart, def: any, s: Vector3)
		local gold = def.Accent
		local head = oval(
			model,
			body,
			"Head",
			Vector3.new(s.X * 0.55, s.Y * 0.6, s.Z * 0.35),
			def.Body,
			CFrame.new(0, s.Y * 0.28, -s.Z * 0.52)
		)
		eyes(model, head, s.X * 0.13, s.X * 0.15, s.Y * 0.06, s.Z * 0.14, gold)
		oval(
			model,
			head,
			"Muzzle",
			Vector3.new(s.X * 0.3, s.Y * 0.22, s.Z * 0.15),
			Color3.new(1, 1, 1),
			CFrame.new(0, -s.Y * 0.12, -s.Z * 0.14)
		)
		for i = 1, 12 do
			local angle = i / 12 * math.pi * 2
			oval(
				model,
				head,
				"Mane",
				Vector3.new(s.X * 0.3, s.X * 0.3, s.Z * 0.18),
				gold:Lerp(Color3.fromRGB(255, 160, 60), (i % 2) * 0.3),
				CFrame.new(math.cos(angle) * s.X * 0.33, math.sin(angle) * s.Y * 0.36, s.Z * 0.06)
			)
		end
		for i = 1, 8 do
			local angle = i / 8 * math.pi * 2
			glow(
				oval(
					model,
					head,
					"Halo",
					Vector3.one * s.X * 0.08,
					gold,
					CFrame.new(math.cos(angle) * s.X * 0.35, s.Y * 0.62, math.sin(angle) * s.X * 0.35)
				)
			)
		end
		for _, side in { -1, 1 } do
			for f = 1, 3 do
				local feather = oval(
					model,
					body,
					"Feather",
					Vector3.new(s.X * (1.3 - f * 0.25), s.Y * 0.08, s.Z * 0.22),
					Color3.new(1, 1, 1):Lerp(gold, f * 0.12),
					CFrame.new(
						side * s.X * (0.75 - f * 0.05),
						s.Y * (0.45 + f * 0.05),
						-s.Z * 0.05 + f * s.Z * 0.1
					) * CFrame.Angles(0, side * 0.25, side * -0.5)
				)
				glow(
					oval(
						model,
						feather,
						"FeatherTip",
						Vector3.new(s.X * 0.2, s.Y * 0.09, s.Z * 0.1),
						gold,
						CFrame.new(side * s.X * (0.6 - f * 0.12), 0, 0)
					)
				)
			end
		end
		legs(model, body, s, 0.14, def.Body, gold)
		local tail = oval(
			model,
			body,
			"Tail",
			Vector3.new(s.X * 0.1, s.X * 0.1, s.Z * 0.5),
			def.Body,
			CFrame.new(0, s.Y * 0.2, s.Z * 0.62) * CFrame.Angles(-0.5, 0, 0)
		)
		glow(oval(model, tail, "StarTuft", Vector3.one * s.X * 0.2, gold, CFrame.new(0, 0, s.Z * 0.25)))
		particles(head, gold, "rbxasset://textures/particles/sparkles_main.dds", 6, 0.4, 1)
	end

	-- Iridor (prisme) : dragon de cristal clair, ailes en éventail de vitraux et pointes arc-en-ciel.
	builders.PrismDragon = function(model: Model, body: BasePart, def: any, s: Vector3)
		local function hue(i: number): Color3
			return Color3.fromHSV((i / 7) % 1, 0.7, 1)
		end
		local crystal = def.Body
		body.Material = Enum.Material.Glass
		body.Transparency = 0.15

		local neck = oval(
			model,
			body,
			"Neck",
			Vector3.new(s.X * 0.4, s.Y * 0.45, s.Z * 0.35),
			crystal,
			CFrame.new(0, s.Y * 0.35, -s.Z * 0.42) * CFrame.Angles(0.7, 0, 0)
		)
		local head = oval(
			model,
			neck,
			"Head",
			Vector3.new(s.X * 0.48, s.Y * 0.42, s.Z * 0.36),
			crystal,
			CFrame.new(0, s.Y * 0.12, -s.Z * 0.22) * CFrame.Angles(-0.7, 0, 0)
		)
		oval(
			model,
			head,
			"Snout",
			Vector3.new(s.X * 0.32, s.Y * 0.25, s.Z * 0.22),
			crystal,
			CFrame.new(0, -s.Y * 0.06, -s.Z * 0.18)
		)
		eyes(model, head, s.X * 0.12, s.X * 0.16, s.Y * 0.06, s.Z * 0.1, hue(5))
		for _, side in { -1, 1 } do
			glow(
				block(
					model,
					head,
					"HornCrystal",
					Vector3.new(s.X * 0.07, s.Y * 0.5, s.X * 0.07),
					hue(if side < 0 then 0 else 4),
					CFrame.new(side * s.X * 0.14, s.Y * 0.3, s.Z * 0.12)
						* CFrame.Angles(-0.6, 0, side * -0.25)
				)
			)
			-- Aile en éventail : 5 vitraux qui partent de l'épaule.
			local shoulder = oval(
				model,
				body,
				"Shoulder",
				Vector3.one * s.X * 0.3,
				crystal,
				CFrame.new(side * s.X * 0.35, s.Y * 0.3, -s.Z * 0.12)
			)
			for w = 1, 5 do
				local angle = (w - 1) * 0.28
				local length = s.X * (1.5 - w * 0.12)
				local pane = block(
					model,
					shoulder,
					"WingPane",
					Vector3.new(length, s.Y * 0.03, s.Z * 0.12),
					hue(w),
					CFrame.Angles(0, -side * (0.1 + angle), side * 0.45)
						* CFrame.new(side * length * 0.5, 0, 0)
				)
				pane.Material = Enum.Material.Glass
				pane.Transparency = 0.25
			end
		end
		for i = 1, 7 do
			glow(
				block(
					model,
					body,
					"Spine",
					Vector3.new(s.X * 0.07, s.Y * (0.45 - i * 0.04), s.X * 0.07),
					hue(i),
					CFrame.new(0, s.Y * 0.45, -s.Z * 0.28 + i * s.Z * 0.1) * CFrame.Angles(-0.45, 0.78, 0)
				)
			)
		end
		local previous: BasePart = body
		for i = 1, 5 do
			local tail = oval(
				model,
				previous,
				"Tail",
				Vector3.new(s.X * (0.42 - i * 0.065), s.Y * (0.4 - i * 0.06), s.Z * 0.22),
				crystal,
				CFrame.new(0, s.Y * 0.03, if i == 1 then s.Z * 0.5 else s.Z * 0.15) * CFrame.Angles(0.1, 0, 0)
			)
			tail.Material = Enum.Material.Glass
			tail.Transparency = 0.15
			previous = tail
		end
		glow(
			block(
				model,
				previous,
				"TailGem",
				Vector3.new(s.X * 0.3, s.Y * 0.05, s.X * 0.3),
				hue(6),
				CFrame.new(0, 0, s.Z * 0.1) * CFrame.Angles(0, 0.78, 0)
			)
		)
		legs(model, body, s, 0.12, crystal, hue(3))
		particles(body, Color3.new(1, 1, 1), "rbxasset://textures/particles/sparkles_main.dds", 14, 0.5, 2)
	end
end

return GuardianModels
