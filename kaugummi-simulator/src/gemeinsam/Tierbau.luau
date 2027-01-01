-- TIERBAU: baut ein Tier aus runden Teilen. Großer Kopf, kleine Pfoten, große Augen.
-- Das Tier schaut nach vorne (-Z), der Nullpunkt liegt am Boden unter dem Bauch.

local Config = require(script.Parent.Config)

local Tierbau = {}

local DUNKEL = Color3.fromRGB(28, 24, 36)
local HELL = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 200, 60)
local ROSA = Color3.fromRGB(255, 145, 175)

function Tierbau.bauen(name: string): Model
	local info = Config.Tiere[name]
	local f1, f2 = info.Farbe, info.Farbe2
	local extra: { [string]: boolean } = {}
	for _, e in info.Extra or {} do
		extra[e] = true
	end
	local haut = if extra.metall then Enum.Material.Metal else Enum.Material.SmoothPlastic

	local modell = Instance.new("Model")
	modell.Name = name

	local function block(teil: string, groesse: Vector3, lage: CFrame, farbe: Color3): Part
		local p = Instance.new("Part")
		p.Name = teil
		p.Size = groesse
		p.CFrame = lage
		p.Color = farbe
		p.Material = haut
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Parent = modell
		return p
	end
	-- Ein Ei-förmiges Teil in jeder Größe
	local function oval(teil: string, groesse: Vector3, lage: CFrame, farbe: Color3): Part
		local p = block(teil, groesse, lage, farbe)
		local form = Instance.new("SpecialMesh")
		form.MeshType = Enum.MeshType.Sphere
		form.Parent = p
		return p
	end
	-- Ein Würfel mit runden Ecken (von vorne gesehen)
	local function rundblock(teil: string, g: Vector3, lage: CFrame, farbe: Color3, r: number)
		block(teil, Vector3.new(g.X - 2 * r, g.Y, g.Z), lage, farbe)
		block(teil, Vector3.new(g.X, g.Y - 2 * r, g.Z), lage, farbe)
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do
				local ecke = CFrame.new(x * (g.X / 2 - r), y * (g.Y / 2 - r), 0) * CFrame.Angles(0, math.rad(90), 0)
				block(teil, Vector3.new(g.Z, 2 * r, 2 * r), lage * ecke, farbe).Shape = Enum.PartType.Cylinder
			end
		end
	end

	local boden = block("Boden", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 0, 0), f1)
	boden.Transparency = 1
	modell.PrimaryPart = boden

	-- Körper und Kopf
	oval("Koerper", Vector3.new(1.7, 1.5, 1.9), CFrame.new(0, 0.95, 0.35), f1)
	oval("Bauch", Vector3.new(1.2, 1.1, 1), CFrame.new(0, 0.85, -0.18), if extra.streifen or extra.augenflecken then HELL else f2)
	rundblock("Kopf", Vector3.new(2.3, 1.9, 1.7), CFrame.new(0, 2.15, -0.45), f1, 0.5)
	local vorn = -1.32 -- hier ist das Gesicht
	oval("Schwanz", Vector3.new(0.5, 0.5, 0.9), CFrame.new(0, 1.25, 1.35) * CFrame.Angles(math.rad(35), 0, 0), f2)

	for _, x in { -1, 1 } do
		-- Augen mit zwei Glanzpunkten
		if extra.augenflecken then
			oval("Fleck", Vector3.new(0.78, 0.9, 0.1), CFrame.new(x * 0.58, 2.2, vorn), f2)
		end
		if extra.glubschaugen then
			oval("Glubschauge", Vector3.new(0.8, 0.8, 0.8), CFrame.new(x * 0.62, 3.05, -0.7), f1)
		end
		local y = if extra.glubschaugen then 3.05 else 2.2
		local z = if extra.glubschaugen then -1.07 else vorn - 0.03
		local auge = if extra.metall then f2 else DUNKEL
		oval("Auge", Vector3.new(0.5, 0.68, 0.12), CFrame.new(x * 0.58, y, z), auge)
		oval("Glanz", Vector3.new(0.2, 0.24, 0.08), CFrame.new(x * 0.58 - 0.08, y + 0.14, z - 0.05), HELL)
		oval("Glanz", Vector3.new(0.1, 0.1, 0.06), CFrame.new(x * 0.58 + 0.1, y - 0.16, z - 0.05), HELL)
		oval("Wange", Vector3.new(0.36, 0.22, 0.08), CFrame.new(x * 0.88, 1.72, vorn), ROSA)
		for _, pz in { -0.3, 0.95 } do
			oval("Pfote", Vector3.new(0.62, 0.55, 0.72), CFrame.new(x * 0.5, 0.25, pz), if pz < 0 then f2 else f1)
		end

		-- Ohren
		if info.Ohren == "rund" then
			oval("Ohr", Vector3.new(0.85, 0.85, 0.4), CFrame.new(x * 0.9, 3.1, -0.35), f1)
			oval("Ohr", Vector3.new(0.5, 0.5, 0.2), CFrame.new(x * 0.9, 3.08, -0.52), f2)
		elseif info.Ohren == "spitz" then
			local w = CFrame.new(x * 0.72, 3.02, -0.4) * CFrame.Angles(0, 0, math.rad(45))
			block("Ohr", Vector3.new(0.72, 0.72, 0.35), w, f1)
			block("Ohr", Vector3.new(0.42, 0.42, 0.1), w * CFrame.new(0, 0, -0.18), f2)
		elseif info.Ohren == "lang" then
			local w = CFrame.new(x * 0.52, 3.75, -0.35) * CFrame.Angles(0, 0, math.rad(-10 * x))
			oval("Ohr", Vector3.new(0.6, 1.9, 0.4), w, f1)
			oval("Ohr", Vector3.new(0.32, 1.4, 0.2), w * CFrame.new(0, 0, -0.14), f2)
		elseif info.Ohren == "hoerner" then
			local w = CFrame.new(x * 0.72, 3.25, -0.35) * CFrame.Angles(0, 0, math.rad(-24 * x))
			oval("Horn", Vector3.new(0.38, 1.1, 0.38), w, if extra.flecken then Color3.fromRGB(235, 220, 190) else f2)
		elseif info.Ohren == "geweih" then
			local braun = Color3.fromRGB(110, 72, 48)
			local w = CFrame.new(x * 0.7, 3.5, -0.3) * CFrame.Angles(0, 0, math.rad(-28 * x))
			oval("Geweih", Vector3.new(0.24, 1.5, 0.24), w, braun)
			oval("Geweih", Vector3.new(0.2, 0.8, 0.2), w * CFrame.new(x * 0.28, 0.15, 0) * CFrame.Angles(0, 0, math.rad(-45 * x)), braun)
		end

		if info.Fluegel then
			for i = 0, 2 do -- drei Federn pro Flügel
				local w = CFrame.new(x * (1.2 + i * 0.3), 1.35 + i * 0.32, 0.55 + i * 0.12) * CFrame.Angles(0, math.rad(20 * x), math.rad((24 + i * 14) * x))
				oval("Fluegel", Vector3.new(1.9 - i * 0.25, 0.3, 0.8), w, if i == 1 then f1:Lerp(HELL, 0.25) else f2)
			end
		end
		if extra.flossen then
			oval("Flosse", Vector3.new(0.3, 1, 0.75), CFrame.new(x * 0.92, 0.9, 0.2) * CFrame.Angles(0, 0, math.rad(32 * x)), f1)
		end
		if extra.schnurrhaare then
			for i = -1, 1, 2 do
				block("Schnurrhaar", Vector3.new(0.7, 0.05, 0.05), CFrame.new(x * 1, 1.68 + i * 0.1, vorn - 0.1) * CFrame.Angles(0, 0, math.rad(8 * i * x)), HELL)
			end
		end
		if extra.stosszaehne then
			oval("Zahn", Vector3.new(0.22, 0.9, 0.22), CFrame.new(x * 0.3, 1.2, vorn - 0.22), HELL)
		end
		if extra.antennen then
			block("Antenne", Vector3.new(0.1, 0.9, 0.1), CFrame.new(x * 0.35, 3.45, -0.4) * CFrame.Angles(0, 0, math.rad(-14 * x)), DUNKEL)
			oval("AntenneLicht", Vector3.new(0.36, 0.36, 0.36), CFrame.new(x * 0.46, 3.92, -0.4), f2).Material = Enum.Material.Neon
		end
	end

	-- Schnauze
	if extra.schnabel then
		local orange = Color3.fromRGB(255, 165, 45)
		oval("Schnabel", Vector3.new(0.8, 0.42, 0.8), CFrame.new(0, 1.8, vorn - 0.15), orange)
		oval("Schnabel", Vector3.new(0.6, 0.24, 0.6), CFrame.new(0, 1.6, vorn - 0.08), orange:Lerp(DUNKEL, 0.2))
	elseif extra.ruessel then
		oval("Ruessel", Vector3.new(0.85, 0.62, 0.4), CFrame.new(0, 1.75, vorn - 0.08), f2)
		for _, x in { -0.17, 0.17 } do
			oval("Loch", Vector3.new(0.14, 0.24, 0.08), CFrame.new(x, 1.77, vorn - 0.27), DUNKEL)
		end
	else
		oval("Schnauze", Vector3.new(0.95, 0.62, 0.35), CFrame.new(0, 1.65, vorn), if extra.streifen or extra.augenflecken then HELL else f2:Lerp(HELL, 0.35))
		local nase = if extra.rotenase then Color3.fromRGB(255, 50, 50) else DUNKEL
		local groesse = if extra.rotenase then Vector3.new(0.5, 0.45, 0.4) else Vector3.new(0.34, 0.22, 0.16)
		oval("Nase", groesse, CFrame.new(0, 1.85, vorn - 0.16), nase)
	end

	-- Besonderheiten
	if extra.streifen then
		local dunkel = if name == "Katze" then Color3.fromRGB(205, 120, 50) else f2
		for i = -1, 1 do
			oval("Streifen", Vector3.new(0.2, 0.55, 0.1), CFrame.new(i * 0.36, 2.9, vorn), dunkel)
			oval("Streifen", Vector3.new(1.76, 1.3, 0.2), CFrame.new(0, 1, 0.5 + i * 0.42), dunkel)
		end
	end
	if extra.flecken then
		for i, p in { { -1.13, 2.5, -0.5 }, { 1.13, 2.1, -0.1 }, { 0.5, 3.07, -0.4 }, { -0.5, 3.07, 0 } } do
			local flach = if i <= 2 then Vector3.new(0.12, 0.6, 0.7) else Vector3.new(0.7, 0.12, 0.55)
			oval("Fleck", flach, CFrame.new(p[1], p[2], p[3]), f2)
		end
		for _, x in { -0.72, 0.72 } do
			oval("Fleck", Vector3.new(0.35, 0.55, 0.6), CFrame.new(x, 1.15, 0.6), f2)
		end
	end
	if extra.wolle then
		for i = 0, 6 do
			local w = i * math.pi * 2 / 7
			oval("Wolle", Vector3.new(0.9, 0.85, 0.9), CFrame.new(math.sin(w) * 0.62, 1.15 + (i % 2) * 0.25, 0.45 + math.cos(w) * 0.6), f1)
		end
		for x = -1, 1 do
			oval("Wolle", Vector3.new(0.85, 0.7, 0.9), CFrame.new(x * 0.6, 3.1, -0.5), f1:Lerp(HELL, 0.4))
		end
	end
	if extra.stacheln then
		for i = 0, 9 do
			local x, z = (i % 5 - 2) * 0.38, 0.3 + (i // 5) * 0.6
			oval("Stachel", Vector3.new(0.3, 1, 0.3), CFrame.new(x, 1.85 - (i // 5) * 0.25, z) * CFrame.Angles(math.rad(35), 0, math.rad(-x * 30)), f2)
		end
	end
	if extra.panzer then
		oval("Panzer", Vector3.new(2, 1.5, 2), CFrame.new(0, 1.4, 0.65), f2)
		for i = 0, 4 do
			local w = i * math.pi * 2 / 5
			oval("PanzerFleck", Vector3.new(0.55, 0.3, 0.55), CFrame.new(math.sin(w) * 0.55, 1.98, 0.65 + math.cos(w) * 0.55), f2:Lerp(HELL, 0.3))
		end
	end
	if extra.maehne then
		for i = 0, 9 do
			local w = i * math.pi * 2 / 10
			oval("Maehne", Vector3.new(0.9, 0.9, 0.8), CFrame.new(math.sin(w) * 1.2, 2.15 + math.cos(w) * 1.05, -0.05), f2)
		end
	end
	if extra.zacken then
		for i = 0, 3 do
			block("Zacke", Vector3.new(0.2, 0.5, 0.5), CFrame.new(0, 1.75 - i * 0.12, 0.35 + i * 0.4) * CFrame.Angles(math.rad(45), 0, 0), f2)
		end
		block("Zacke", Vector3.new(0.2, 0.55, 0.55), CFrame.new(0, 3.1, -0.2) * CFrame.Angles(math.rad(45), 0, 0), f2)
	end
	if extra.finne then
		oval("Finne", Vector3.new(0.25, 1.3, 0.9), CFrame.new(0, 3.2, 0) * CFrame.Angles(math.rad(-25), 0, 0), f1)
	end
	if extra.kamm then
		for i = -1, 1 do
			oval("Kamm", Vector3.new(0.34, 1, 0.34), CFrame.new(i * 0.32, 3.4, -0.3) * CFrame.Angles(math.rad(18), 0, math.rad(-20 * i)), f2)
			oval("Feder", Vector3.new(0.4, 0.2, 1.5), CFrame.new(i * 0.42, 1.25, 1.7) * CFrame.Angles(math.rad(25), math.rad(18 * i), 0), if i == 0 then f2 else f1)
		end
	end
	if extra.regenbogen then
		for i, farbe in { Color3.fromRGB(255, 110, 190), Color3.fromRGB(255, 200, 90), Color3.fromRGB(120, 220, 160), Color3.fromRGB(120, 180, 255), Color3.fromRGB(185, 130, 255) } do
			oval("Maehne", Vector3.new(0.6, 0.65, 0.7), CFrame.new(0, 3.3 - i * 0.32, 0.05 + i * 0.16), farbe)
		end
	end
	if info.Ohren == "horn" then
		oval("Horn", Vector3.new(0.34, 1.3, 0.34), CFrame.new(0, 3.55, -0.85) * CFrame.Angles(math.rad(-18), 0, 0), GOLD)
	end
	if extra.krone then
		local reif = block("Krone", Vector3.new(0.4, 1.15, 1.15), CFrame.new(0, 3.28, -0.4) * CFrame.Angles(0, 0, math.rad(90)), GOLD)
		reif.Shape = Enum.PartType.Cylinder
		reif.Material = Enum.Material.Metal
		for i = 0, 4 do
			local w = i * math.pi * 2 / 5
			oval("KronenKugel", Vector3.new(0.26, 0.4, 0.26), CFrame.new(math.sin(w) * 0.48, 3.58, -0.4 + math.cos(w) * 0.48), GOLD)
		end
	end

	-- Ganz seltene Tiere leuchten
	if info.Leuchtet then
		local licht = Instance.new("PointLight")
		licht.Color = f2
		licht.Range = 8
		licht.Brightness = 1.2
		licht.Parent = boden
		local funkeln = Instance.new("ParticleEmitter")
		funkeln.Color = ColorSequence.new(f2)
		funkeln.Size = NumberSequence.new(0.35, 0)
		funkeln.Lifetime = NumberRange.new(0.6, 1.2)
		funkeln.Speed = NumberRange.new(1, 3)
		funkeln.SpreadAngle = Vector2.new(180, 180)
		funkeln.LightEmission = 0.8
		funkeln.Rate = 5
		funkeln.Parent = boden
	end

	return modell
end

return Tierbau
