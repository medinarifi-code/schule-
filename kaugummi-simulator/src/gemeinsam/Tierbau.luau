-- TIERBAU: baut ein Tier aus runden Teilen. Großer runder Kopf, kleine Pfoten, große Augen.
-- Das Tier schaut nach vorne (-Z), der Nullpunkt liegt am Boden unter dem Bauch.

local Config = require(script.Parent.Config)

local Tierbau = {}

local DUNKEL = Color3.fromRGB(28, 24, 36)
local HELL = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 200, 60)
local ROSA = Color3.fromRGB(255, 145, 175)

-- Der Kopf ist ein Ei: Mitte und halbe Breite, Höhe und Tiefe
local KOPF = Vector3.new(0, 2.25, -0.4)
local KX, KY, KZ = 1.38, 1.16, 1.14

-- Ein Punkt auf der Kopf-Oberfläche, der nach außen schaut (x, y vom Kopf aus gemessen)
local function gesicht(x: number, y: number, raus: number): CFrame
	local tiefe = KZ * math.sqrt(math.max(0.02, 1 - (x / KX) ^ 2 - (y / KY) ^ 2))
	return CFrame.new(KOPF.X + x, KOPF.Y + y, KOPF.Z - tiefe - raus)
		* CFrame.Angles(0, math.asin(math.clamp(-x / KX, -1, 1)) * 0.75, 0)
		* CFrame.Angles(math.asin(math.clamp(y / KY, -1, 1)) * 0.6, 0, 0)
end

function Tierbau.bauen(name: string, gold: boolean?): Model
	local info = Config.Tiere[name]
	local f1, f2 = info.Farbe, info.Farbe2
	if gold then
		f1, f2 = GOLD:Lerp(f1, 0.12), Color3.fromRGB(255, 243, 185)
	end
	local extra: { [string]: boolean } = {}
	for _, e in info.Extra or {} do
		extra[e] = true
	end
	local haut = if extra.metall then Enum.Material.Metal else Enum.Material.SmoothPlastic
	local maske = extra.streifen or extra.augenflecken -- weiße Schnauze und weißer Bauch

	local modell = Instance.new("Model")
	modell.Name = name

	local function block(teil: string, groesse: Vector3, lage: CFrame, farbe: Color3): Part
		local p = Instance.new("Part")
		p.Name = teil
		p.Size = groesse
		p.CFrame = lage
		p.Color = farbe
		p.Material = haut
		if gold then
			p.Reflectance = 0.18
		end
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

	local boden = block("Boden", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 0, 0), f1)
	boden.Transparency = 1
	modell.PrimaryPart = boden

	-- Körper und Kopf
	oval("Koerper", Vector3.new(2, 1.75, 2.2), CFrame.new(0, 1, 0.45), f1)
	oval("Bauch", Vector3.new(1.45, 1.3, 1.1), CFrame.new(0, 0.9, -0.12), if maske then HELL else f2)
	oval("Kopf", Vector3.new(KX, KY, KZ) * 2, CFrame.new(KOPF), f1)
	local ruecken = f1:Lerp(DUNKEL, 0.12) -- ein dunkler Rücken sieht von hinten schöner aus
	oval("Ruecken", Vector3.new(1.3, 0.9, 1.7), CFrame.new(0, 1.5, 0.66) * CFrame.Angles(math.rad(-18), 0, 0), if extra.wolle then f1 else ruecken)

	-- Schwanz
	if extra.finne then
		for _, y in { -1, 1 } do
			oval("Schwanz", Vector3.new(0.25, 1.1, 0.6), CFrame.new(0, 1.15 + y * 0.42, 1.85) * CFrame.Angles(math.rad(35 * y), 0, 0), f1)
		end
	elseif extra.zacken then
		oval("Schwanz", Vector3.new(0.8, 0.7, 1.5), CFrame.new(0, 0.85, 1.7), f1)
		oval("Schwanz", Vector3.new(0.45, 0.42, 1.2), CFrame.new(0, 0.95, 2.5) * CFrame.Angles(math.rad(-22), 0, 0), f1)
		oval("Schwanz", Vector3.new(0.7, 0.2, 0.7), CFrame.new(0, 1.25, 3.05) * CFrame.Angles(0, math.rad(45), 0), f2)
	elseif info.Ohren == "spitz" and not extra.ruessel and not extra.schnabel then -- buschig und mit heller Spitze
		oval("Schwanz", Vector3.new(0.75, 0.75, 1.5), CFrame.new(0, 1.55, 1.75) * CFrame.Angles(math.rad(48), 0, 0), f1)
		oval("Schwanz", Vector3.new(0.9, 1.3, 0.9), CFrame.new(0, 2.25, 2.15) * CFrame.Angles(math.rad(-12), 0, 0), f1)
		oval("Schwanzspitze", Vector3.new(0.72, 0.8, 0.72), CFrame.new(0, 2.8, 2.08), if extra.streifen then HELL else f2)
	elseif info.Ohren == "horn" then
		for i, farbe in { Color3.fromRGB(255, 120, 200), Color3.fromRGB(140, 200, 255), Color3.fromRGB(190, 140, 255) } do
			oval("Schwanz", Vector3.new(0.5, 0.55, 1.6), CFrame.new((i - 2) * 0.28, 1.3, 1.85) * CFrame.Angles(math.rad(-32), math.rad((i - 2) * 14), 0), farbe)
		end
	elseif info.Ohren == "lang" or extra.wolle or extra.augenflecken then
		oval("Schwanz", Vector3.new(0.8, 0.8, 0.8), CFrame.new(0, 1.3, 1.6), if extra.augenflecken then f2 else HELL)
	elseif not extra.kamm then
		oval("Schwanz", Vector3.new(0.42, 0.42, 1.2), CFrame.new(0, 1.45, 1.75) * CFrame.Angles(math.rad(42), 0, 0), f1)
		oval("Schwanzspitze", Vector3.new(0.55, 0.55, 0.6), CFrame.new(0, 1.9, 2.18), f2)
	end

	for _, x in { -1, 1 } do
		-- Augen mit zwei Glanzpunkten und einem Lid zum Blinzeln
		local auge = gesicht(x * 0.56, 0.02, 0)
		if extra.augenflecken then
			oval("Fleck", Vector3.new(0.86, 1, 0.2), gesicht(x * 0.6, 0, -0.04) * CFrame.Angles(0, 0, math.rad(18 * x)), f2)
		end
		if extra.glubschaugen then
			oval("Glubschauge", Vector3.new(0.95, 0.95, 0.9), CFrame.new(x * 0.66, 3.2, -0.72), f1)
			auge = CFrame.new(x * 0.66, 3.22, -1.13)
		end
		oval("Auge", Vector3.new(0.58, 0.78, 0.2), auge, if extra.metall then f2 else DUNKEL)
		oval("Glanz", Vector3.new(0.24, 0.28, 0.1), auge * CFrame.new(-0.09, 0.17, -0.09), HELL)
		oval("Glanz", Vector3.new(0.12, 0.13, 0.08), auge * CFrame.new(0.11, -0.19, -0.08), HELL)
		oval("Lid", Vector3.new(0.68, 0.88, 0.32), auge, f1:Lerp(DUNKEL, 0.1)).Transparency = 1
		oval("Wange", Vector3.new(0.42, 0.26, 0.1), gesicht(x * 0.86, -0.38, -0.01), ROSA)
		-- Pfoten: vorne mit hellen Zehen
		oval("Pfote", Vector3.new(0.72, 0.62, 0.86), CFrame.new(x * 0.55, 0.3, -0.35), f2)
		oval("Pfote", Vector3.new(0.84, 0.7, 1), CFrame.new(x * 0.62, 0.34, 1.05), ruecken)
		oval("Ballen", Vector3.new(0.46, 0.4, 0.12), CFrame.new(x * 0.62, 0.36, 1.52), f2)

		-- Ohren
		if info.Ohren == "rund" then
			oval("Ohr", Vector3.new(0.98, 0.98, 0.5), CFrame.new(x * 0.98, 3.2, -0.3), if extra.augenflecken then f2 else f1)
			oval("Ohr", Vector3.new(0.6, 0.6, 0.2), CFrame.new(x * 0.98, 3.2, -0.52), f2:Lerp(ROSA, 0.25))
		elseif info.Ohren == "spitz" then
			local w = CFrame.new(x * 0.82, 3.3, -0.3) * CFrame.Angles(0, 0, math.rad(-20 * x))
			oval("Ohr", Vector3.new(0.85, 1.35, 0.5), w, f1)
			oval("Ohr", Vector3.new(0.46, 0.9, 0.2), w * CFrame.new(0, -0.02, -0.2), f2:Lerp(ROSA, 0.25))
		elseif info.Ohren == "lang" then
			local w = CFrame.new(x * 0.55, 4, -0.3) * CFrame.Angles(0, 0, math.rad(-12 * x))
			oval("Ohr", Vector3.new(0.68, 2.1, 0.45), w, f1)
			oval("Ohr", Vector3.new(0.36, 1.55, 0.2), w * CFrame.new(0, 0, -0.17), f2)
		elseif info.Ohren == "hoerner" then
			local horn = if extra.flecken then Color3.fromRGB(235, 220, 190) else f2
			local w = CFrame.new(x * 0.78, 3.3, -0.3) * CFrame.Angles(0, 0, math.rad(-34 * x))
			oval("Horn", Vector3.new(0.5, 0.9, 0.5), w, horn)
			oval("Horn", Vector3.new(0.32, 0.9, 0.32), w * CFrame.new(x * -0.06, 0.52, 0) * CFrame.Angles(0, 0, math.rad(26 * x)), horn:Lerp(HELL, 0.25))
			oval("Ohr", Vector3.new(0.75, 0.42, 0.35), CFrame.new(x * 1.45, 2.75, -0.3) * CFrame.Angles(0, 0, math.rad(-18 * x)), f1)
		elseif info.Ohren == "geweih" then
			local braun = Color3.fromRGB(110, 72, 48)
			local w = CFrame.new(x * 0.72, 3.75, -0.3) * CFrame.Angles(0, 0, math.rad(-28 * x))
			oval("Geweih", Vector3.new(0.28, 1.6, 0.28), w, braun)
			oval("Geweih", Vector3.new(0.22, 0.9, 0.22), w * CFrame.new(x * 0.3, 0.15, 0) * CFrame.Angles(0, 0, math.rad(-45 * x)), braun)
			oval("Geweih", Vector3.new(0.2, 0.7, 0.2), w * CFrame.new(x * -0.2, 0.45, 0) * CFrame.Angles(0, 0, math.rad(40 * x)), braun)
			oval("Ohr", Vector3.new(0.75, 0.42, 0.35), CFrame.new(x * 1.4, 2.85, -0.3) * CFrame.Angles(0, 0, math.rad(14 * x)), f1)
		end

		if info.Fluegel then
			for i = 0, 3 do -- große Flügel aus vier Federn
				local w = CFrame.new(x * (1.2 + i * 0.34), 1.5 + i * 0.36, 0.7 + i * 0.1) * CFrame.Angles(0, math.rad(24 * x), math.rad((18 + i * 15) * x))
				oval("Fluegel", Vector3.new(2.3 - i * 0.2, 0.28, 0.95 - i * 0.08), w, if i % 2 == 1 then f2:Lerp(HELL, 0.2) else f2)
			end
		end
		if extra.flossen then
			oval("Flosse", Vector3.new(0.34, 1.15, 0.85), CFrame.new(x * 1.06, 1, 0.25) * CFrame.Angles(0, 0, math.rad(34 * x)), f1)
		end
		if extra.schnurrhaare then
			for i = -1, 1, 2 do
				block("Schnurrhaar", Vector3.new(0.8, 0.05, 0.05), CFrame.new(x * 0.98, 1.84 + i * 0.1, -1.42) * CFrame.Angles(0, math.rad(-22 * x), math.rad(8 * i * x)), HELL)
			end
		end
		if extra.stosszaehne then
			oval("Zahn", Vector3.new(0.24, 0.95, 0.24), CFrame.new(x * 0.3, 1.32, -1.55), HELL)
		end
		if extra.antennen then
			oval("Antenne", Vector3.new(0.13, 1, 0.13), CFrame.new(x * 0.38, 3.75, -0.4) * CFrame.Angles(0, 0, math.rad(-14 * x)), DUNKEL)
			oval("AntenneLicht", Vector3.new(0.42, 0.42, 0.42), CFrame.new(x * 0.5, 4.25, -0.4), f2).Material = Enum.Material.Neon
		end
	end

	-- Schnauze
	local mund = gesicht(0, -0.42, 0)
	if extra.schnabel then
		local orange = Color3.fromRGB(255, 165, 45)
		oval("Schnabel", Vector3.new(0.86, 0.44, 0.9), mund * CFrame.new(0, 0.1, -0.15), orange)
		oval("Schnabel", Vector3.new(0.64, 0.26, 0.66), mund * CFrame.new(0, -0.12, -0.08), orange:Lerp(DUNKEL, 0.2))
	elseif extra.ruessel then
		oval("Ruessel", Vector3.new(0.92, 0.68, 0.5), mund * CFrame.new(0, 0.1, -0.08), f2)
		for _, x in { -0.18, 0.18 } do
			oval("Loch", Vector3.new(0.15, 0.26, 0.08), mund * CFrame.new(x, 0.12, -0.32), DUNKEL)
		end
	else
		oval("Schnauze", Vector3.new(1.05, 0.7, 0.5), mund, if maske then HELL else f2:Lerp(HELL, 0.35))
		local nase = if extra.rotenase then Color3.fromRGB(255, 50, 50) else DUNKEL
		local groesse = if extra.rotenase then Vector3.new(0.56, 0.5, 0.45) else Vector3.new(0.36, 0.24, 0.18)
		oval("Nase", groesse, mund * CFrame.new(0, 0.2, -0.24), nase)
		for _, x in { -1, 1 } do -- ein kleines Lächeln
			oval("Mund", Vector3.new(0.24, 0.07, 0.06), mund * CFrame.new(x * 0.1, -0.06, -0.25) * CFrame.Angles(0, 0, math.rad(24 * x)), DUNKEL)
		end
	end

	-- Besonderheiten
	if extra.streifen then
		local dunkel = if name == "Katze" and not gold then Color3.fromRGB(205, 120, 50) else (if gold then Color3.fromRGB(215, 140, 20) else f2)
		for i = -1, 1 do
			oval("Streifen", Vector3.new(0.24, 0.62, 0.12), gesicht(i * 0.34, 0.74, 0), dunkel)
			oval("Streifen", Vector3.new(2.06, 1.5, 0.24), CFrame.new(0, 1.1, 0.62 + i * 0.5), dunkel)
			oval("Streifen", Vector3.new(1.5 - i * 0.5, 0.2, 0.3), CFrame.new(0, 2.5 - i * 0.42, 0.62 - math.abs(i) * 0.06), dunkel)
		end
	end
	if extra.flecken then
		local fleck = if gold then Color3.fromRGB(215, 140, 20) else f2
		for _, p in { { -1.2, 0.5, 0.2, 0.7 }, { 1.24, 0.1, 0.3, 0.6 }, { 0.45, 0.25, 1, 0.75 }, { -0.5, -0.1, 0.96, 0.6 }, { 0.4, 1.06, -0.1, 0.7 } } do
			oval("Fleck", Vector3.new(p[4], p[4], p[4]) * 0.8, CFrame.new(KOPF + Vector3.new(p[1] * 0.94, p[2] * 0.94, p[3] * 0.94)), fleck)
		end
		for _, p in { { -0.8, 1.25, 0.7 }, { 0.82, 1.1, 0.4 }, { 0.3, 1.62, 1.1 }, { -0.3, 1.1, 1.45 } } do
			oval("Fleck", Vector3.new(0.5, 0.5, 0.5), CFrame.new(p[1], p[2], p[3]), fleck)
		end
	end
	if extra.wolle then
		for i = 0, 8 do
			local w = i * math.pi * 2 / 9
			oval("Wolle", Vector3.new(1, 0.95, 1), CFrame.new(math.sin(w) * 0.74, 1.25 + (i % 2) * 0.35, 0.55 + math.cos(w) * 0.72), f1)
		end
		for x = -1, 1 do
			oval("Wolle", Vector3.new(0.95, 0.8, 1), CFrame.new(x * 0.62, 3.28 - math.abs(x) * 0.12, -0.45), f1:Lerp(HELL, 0.4))
			oval("Wolle", Vector3.new(0.9, 0.9, 0.8), CFrame.new(x * 0.7, 2.6, 0.45), f1:Lerp(HELL, 0.2))
		end
	end
	if extra.stacheln then
		for i = 0, 14 do
			local x, r = (i % 5 - 2) * 0.42, i // 5
			oval("Stachel", Vector3.new(0.34, 1.15, 0.34), CFrame.new(x, 2.95 - r * 0.62, 0.35 + r * 0.42) * CFrame.Angles(math.rad(50 + r * 8), 0, math.rad(-x * 34)), if i % 2 == 0 then f2 else f2:Lerp(HELL, 0.2))
		end
	end
	if extra.panzer then
		oval("Panzer", Vector3.new(2.5, 1.9, 2.5), CFrame.new(0, 1.4, 0.8), f2)
		oval("PanzerRand", Vector3.new(2.7, 0.5, 2.7), CFrame.new(0, 1.05, 0.8), f2:Lerp(HELL, 0.35))
		for i = 0, 5 do
			local w = i * math.pi * 2 / 5
			local r = if i == 5 then 0 else 0.72
			oval("PanzerFleck", Vector3.new(0.7, 0.3, 0.7), CFrame.new(math.sin(w) * r, if i == 5 then 2.25 else 2.05, 0.8 + math.cos(w) * r) * CFrame.Angles(math.cos(w) * r * 0.6, 0, -math.sin(w) * r * 0.6), f2:Lerp(HELL, 0.3))
		end
	end
	if extra.maehne then
		for i = 0, 11 do
			local w = i * math.pi * 2 / 12
			oval("Maehne", Vector3.new(0.95, 0.95, 1.1), CFrame.new(math.sin(w) * 1.3, 2.3 + math.cos(w) * 1.15, 0), if i % 2 == 0 then f2 else f2:Lerp(f1, 0.3))
		end
		oval("Maehne", Vector3.new(2.4, 2.2, 1.2), CFrame.new(0, 2.25, 0.3), f2)
	end
	if extra.zacken then
		for i = 0, 4 do
			oval("Zacke", Vector3.new(0.24, 0.85 - i * 0.07, 0.55), CFrame.new(0, 3.4 - i * 0.55, 0.1 + math.min(i, 2) * 0.35 + math.max(i - 2, 0) * 0.5) * CFrame.Angles(math.rad(28 + i * 8), 0, 0), f2)
		end
	end
	if extra.finne then
		oval("Finne", Vector3.new(0.3, 1.5, 1), CFrame.new(0, 3.45, 0) * CFrame.Angles(math.rad(25), 0, 0), f1)
	end
	if extra.kamm then
		for i = -1, 1 do
			oval("Kamm", Vector3.new(0.4, 1.15, 0.4), CFrame.new(i * 0.34, 3.65, -0.25) * CFrame.Angles(math.rad(18), 0, math.rad(-20 * i)), f2)
			oval("Feder", Vector3.new(0.5, 0.22, 1.9), CFrame.new(i * 0.48, 1.45, 2) * CFrame.Angles(math.rad(28), math.rad(20 * i), 0), if i == 0 then f2 else f2:Lerp(f1, 0.55))
		end
	end
	if extra.regenbogen then
		for i, farbe in { Color3.fromRGB(255, 110, 190), Color3.fromRGB(255, 200, 90), Color3.fromRGB(120, 220, 160), Color3.fromRGB(120, 180, 255), Color3.fromRGB(185, 130, 255) } do
			oval("Maehne", Vector3.new(0.75, 0.72, 0.8), CFrame.new(0, 3.5 - i * 0.36, -0.35 + i * 0.27), farbe)
		end
	end
	if info.Ohren == "horn" then
		for _, x in { -1, 1 } do
			oval("Ohr", Vector3.new(0.6, 0.95, 0.4), CFrame.new(x * 0.9, 3.25, -0.25) * CFrame.Angles(0, 0, math.rad(-24 * x)), f1)
		end
		for i = 0, 2 do -- gedrehtes Horn
			oval("Horn", Vector3.new(0.46 - i * 0.12, 0.72, 0.46 - i * 0.12), CFrame.new(0, 3.45 + i * 0.42, -0.88 - i * 0.14) * CFrame.Angles(math.rad(-18), 0, 0), GOLD:Lerp(HELL, i * 0.2))
		end
	end
	if extra.krone then
		local reif = block("Krone", Vector3.new(0.45, 1.25, 1.25), CFrame.new(0, 3.5, -0.35) * CFrame.Angles(0, 0, math.rad(90)), GOLD)
		reif.Shape = Enum.PartType.Cylinder
		reif.Material = Enum.Material.Metal
		for i = 0, 4 do
			local w = i * math.pi * 2 / 5
			oval("KronenKugel", Vector3.new(0.3, 0.55, 0.3), CFrame.new(math.sin(w) * 0.52, 3.85, -0.35 + math.cos(w) * 0.52), if i % 2 == 0 then GOLD else Color3.fromRGB(255, 90, 130))
		end
	end

	-- Ganz seltene und goldene Tiere leuchten und funkeln
	if info.Leuchtet or gold then
		local licht = Instance.new("PointLight")
		licht.Color = f2
		licht.Range = 8
		licht.Brightness = 1.2
		licht.Parent = boden
		local funkeln = Instance.new("ParticleEmitter")
		funkeln.Color = ColorSequence.new(if gold then GOLD else f2, HELL)
		funkeln.Size = NumberSequence.new(0.4, 0)
		funkeln.Lifetime = NumberRange.new(0.6, 1.3)
		funkeln.Speed = NumberRange.new(1, 3)
		funkeln.SpreadAngle = Vector2.new(180, 180)
		funkeln.LightEmission = 0.8
		funkeln.Rate = 7
		funkeln.Parent = boden
	end
	-- Legendäre Tiere ziehen einen Lichtschweif hinter sich her
	if info.Seltenheit == "Legendär" or gold then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Position, b.Position = Vector3.new(0, 0.4, 1.4), Vector3.new(0, 1.7, 1.4)
		a.Parent, b.Parent = boden, boden
		local schweif = Instance.new("Trail")
		schweif.Attachment0, schweif.Attachment1 = a, b
		schweif.Color = ColorSequence.new(if gold then GOLD else f2, f1)
		schweif.Transparency = NumberSequence.new(0.35, 1)
		schweif.Lifetime = 0.45
		schweif.LightEmission = 0.6
		schweif.Parent = boden
	end

	return modell
end

return Tierbau
