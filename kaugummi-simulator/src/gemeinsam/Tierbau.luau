-- TIERBAU: baut ein Tier aus Blöcken, wie in modernen Roblox-Spielen: Würfel-Kopf, Block-Körper, vier Beine.
-- Das Tier schaut nach vorne (-Z), der Nullpunkt liegt am Boden unter dem Bauch.
-- "Bein"-Teile bewegt die Oberfläche beim Laufen, "Lid"-Teile blinzeln.

local Config = require(script.Parent.Config)

local Tierbau = {}

local DUNKEL = Color3.fromRGB(28, 24, 36)
local HELL = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 200, 60)
local ROSA = Color3.fromRGB(255, 145, 175)

-- Kopf: Mitte und Größe. Das Gesicht liegt flach auf der Vorderseite.
local KOPF = Vector3.new(0, 2.5, -0.55)
local KB, KH, KT = 2.5, 2.1, 2.1
local VORNE = -0.55 - 2.1 / 2 -- so weit vorne ist das Gesicht
local RUND = math.rad(90)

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

	local function machen(p: BasePart, teil: string, groesse: Vector3, lage: CFrame, farbe: Color3)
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
	end
	local function block(teil: string, groesse: Vector3, lage: CFrame, farbe: Color3): Part
		local p = Instance.new("Part")
		machen(p, teil, groesse, lage, farbe)
		return p
	end
	-- Schräge: vorne (-Z) spitz, hinten hoch
	local function keil(teil: string, groesse: Vector3, lage: CFrame, farbe: Color3)
		machen(Instance.new("WedgePart"), teil, groesse, lage, farbe)
	end
	-- Dreieck, das nach vorne schaut (für spitze Ohren)
	local function dreieck(teil: string, b: number, h: number, t: number, lage: CFrame, farbe: Color3)
		for _, s in { -1, 1 } do
			keil(teil, Vector3.new(t, h, b / 2), lage * CFrame.new(s * b / 4, 0, 0) * CFrame.Angles(0, -s * RUND, 0), farbe)
		end
	end
	-- Ein flaches Teil im Gesicht, x und y von der Kopf-Mitte aus
	local function gesicht(teil: string, x: number, y: number, b: number, h: number, t: number, farbe: Color3): Part
		return block(teil, Vector3.new(b, h, t), CFrame.new(x, KOPF.Y + y, VORNE - t / 2 + 0.02), farbe)
	end

	local boden = block("Boden", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 0, 0), f1)
	boden.Transparency = 1
	modell.PrimaryPart = boden

	-- Körper und Kopf
	local ruecken = f1:Lerp(DUNKEL, 0.12) -- ein dunkler Rücken sieht von hinten schöner aus
	block("Koerper", Vector3.new(1.8, 1.3, 2.3), CFrame.new(0, 1.2, 0.5), f1)
	block("Bauch", Vector3.new(1.3, 0.9, 0.1), CFrame.new(0, 1.05, -0.68), if maske then HELL else f2)
	block("Bauch", Vector3.new(1.3, 0.1, 2), CFrame.new(0, 0.53, 0.5), if maske then HELL else f2)
	block("Kopf", Vector3.new(KB, KH, KT), CFrame.new(KOPF), f1)
	if not extra.wolle and not extra.panzer then
		block("Ruecken", Vector3.new(1.1, 0.14, 2.34), CFrame.new(0, 1.84, 0.52), ruecken)
		block("Ruecken", Vector3.new(1.1, 1, 0.1), CFrame.new(0, 2.7, 0.52), ruecken)
	end

	-- Schwanz
	if extra.finne then
		block("Schwanz", Vector3.new(0.4, 0.5, 0.7), CFrame.new(0, 1.2, 1.9), f1)
		for _, y in { -1, 1 } do
			block("Schwanz", Vector3.new(0.26, 1, 0.5), CFrame.new(0, 1.2 + y * 0.45, 2.35) * CFrame.Angles(math.rad(30 * y), 0, 0), f1)
		end
	elseif extra.zacken then
		block("Schwanz", Vector3.new(0.9, 0.7, 1), CFrame.new(0, 0.95, 2), f1)
		block("Schwanz", Vector3.new(0.55, 0.45, 0.9), CFrame.new(0, 1, 2.8), f1)
		dreieck("Schwanz", 1.1, 0.8, 0.25, CFrame.new(0, 1.05, 3.55) * CFrame.Angles(RUND, 0, 0), f2)
	elseif info.Ohren == "spitz" and not extra.ruessel and not extra.schnabel then -- buschig und mit heller Spitze
		block("Schwanz", Vector3.new(0.6, 0.6, 0.9), CFrame.new(0, 1.5, 1.9), f1)
		block("Schwanz", Vector3.new(0.8, 1.2, 0.8), CFrame.new(0, 2.1, 2.4), f1)
		block("Schwanzspitze", Vector3.new(0.6, 0.5, 0.6), CFrame.new(0, 2.9, 2.4), if extra.streifen then HELL else f2)
	elseif info.Ohren == "horn" then
		for i, farbe in { Color3.fromRGB(255, 120, 200), Color3.fromRGB(140, 200, 255), Color3.fromRGB(190, 140, 255) } do
			block("Schwanz", Vector3.new(0.36, 0.4, 1.4), CFrame.new((i - 2) * 0.38, 1.25, 2.1) * CFrame.Angles(math.rad(-34), math.rad((i - 2) * 12), 0), farbe)
		end
	elseif info.Ohren == "lang" or extra.wolle or extra.augenflecken then
		block("Schwanz", Vector3.new(0.75, 0.75, 0.6), CFrame.new(0, 1.45, 1.85), if extra.augenflecken then f2 else HELL)
	elseif extra.ruessel then -- Ringelschwanz
		block("Schwanz", Vector3.new(0.24, 0.24, 0.6), CFrame.new(0, 1.5, 1.9), f2)
		block("Schwanz", Vector3.new(0.24, 0.6, 0.24), CFrame.new(0, 1.7, 2.2), f2)
	elseif not extra.kamm then
		block("Schwanz", Vector3.new(0.36, 0.36, 0.9), CFrame.new(0, 1.5, 2) * CFrame.Angles(math.rad(35), 0, 0), f1)
		block("Schwanzspitze", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 1.85, 2.45), f2)
	end

	for _, x in { -1, 1 } do
		-- Augen: schwarze Rechtecke mit weißem Glanz, dazu ein Lid zum Blinzeln
		local ax, ay = 0.66, 0.12
		if extra.augenflecken then
			gesicht("Fleck", x * 0.68, 0.1, 0.9, 1.05, 0.06, f2)
		end
		if extra.glubschaugen then
			block("Glubschauge", Vector3.new(0.9, 0.85, 0.9), CFrame.new(x * 0.74, 3.85, -1.1), f1)
			ay = 1.35
		end
		gesicht("Auge", x * ax, ay, 0.46, 0.72, 0.12, if extra.metall then f2 else DUNKEL)
		gesicht("Glanz", x * ax - 0.09, ay + 0.18, 0.2, 0.24, 0.16, HELL)
		gesicht("Glanz", x * ax + 0.11, ay - 0.22, 0.1, 0.12, 0.16, HELL)
		gesicht("Lid", x * ax, ay, 0.5, 0.76, 0.2, f1:Lerp(DUNKEL, 0.1)).Transparency = 1
		gesicht("Wange", x * 1, -0.42, 0.34, 0.2, 0.06, ROSA)

		-- Vier Beine mit Pfoten
		for _, z in { -0.25, 1.25 } do
			block("Bein", Vector3.new(0.62, 0.55, 0.62), CFrame.new(x * 0.56, 0.5, z), if z < 0 then f1 else ruecken)
			block("Bein", Vector3.new(0.7, 0.26, 0.78), CFrame.new(x * 0.56, 0.13, z - 0.06), f2)
		end

		-- Ohren
		if info.Ohren == "rund" then
			block("Ohr", Vector3.new(0.8, 0.8, 0.45), CFrame.new(x * 1, 3.75, -0.4), if extra.augenflecken then f2 else f1)
			block("Ohr", Vector3.new(0.45, 0.45, 0.1), CFrame.new(x * 1, 3.72, -0.65), f2:Lerp(ROSA, 0.25))
		elseif info.Ohren == "spitz" then
			dreieck("Ohr", 0.95, 1, 0.5, CFrame.new(x * 0.78, 4.02, -0.4), f1)
			dreieck("Ohr", 0.5, 0.55, 0.1, CFrame.new(x * 0.78, 3.85, -0.67), f2:Lerp(ROSA, 0.25))
		elseif info.Ohren == "lang" then
			block("Ohr", Vector3.new(0.6, 1.7, 0.4), CFrame.new(x * 0.6, 4.35, -0.4), f1)
			block("Ohr", Vector3.new(0.32, 1.3, 0.1), CFrame.new(x * 0.6, 4.3, -0.62), f2)
		elseif info.Ohren == "hoerner" then
			local horn = if extra.flecken then Color3.fromRGB(235, 220, 190) else f2
			block("Horn", Vector3.new(0.45, 0.6, 0.45), CFrame.new(x * 0.8, 3.8, -0.5), horn)
			block("Horn", Vector3.new(0.3, 0.6, 0.3), CFrame.new(x * 0.95, 4.3, -0.5), horn:Lerp(HELL, 0.25))
			block("Ohr", Vector3.new(0.7, 0.45, 0.3), CFrame.new(x * 1.55, 3.1, -0.4), f1)
		elseif info.Ohren == "geweih" then
			local braun = Color3.fromRGB(110, 72, 48)
			block("Geweih", Vector3.new(0.26, 1.3, 0.26), CFrame.new(x * 0.75, 4.15, -0.4), braun)
			block("Geweih", Vector3.new(0.8, 0.26, 0.26), CFrame.new(x * 1.1, 4.3, -0.4), braun)
			block("Geweih", Vector3.new(0.26, 0.6, 0.26), CFrame.new(x * 1.45, 4.55, -0.4), braun)
			block("Ohr", Vector3.new(0.7, 0.45, 0.3), CFrame.new(x * 1.55, 3.2, -0.4), f1)
		end

		if info.Fluegel then
			for i = 0, 3 do -- große Flügel aus vier Stufen
				local w = CFrame.new(x * (1.25 + i * 0.5), 1.9 + i * 0.34, 0.8 + i * 0.08) * CFrame.Angles(0, math.rad(12 * x), math.rad(20 * x))
				block("Fluegel", Vector3.new(0.62, 0.9 + (if i == 1 then 0.5 else 0.25) - i * 0.06, 0.22), w * CFrame.new(0, -0.1 * i, 0), if i % 2 == 1 then f2:Lerp(HELL, 0.25) else f2)
			end
		end
		if extra.flossen then
			block("Flosse", Vector3.new(0.26, 1, 0.8), CFrame.new(x * 1.08, 1.1, 0.35) * CFrame.Angles(0, 0, math.rad(24 * x)), f1)
		end
		if extra.schnurrhaare then
			for i = -1, 1, 2 do
				block("Schnurrhaar", Vector3.new(0.75, 0.07, 0.07), CFrame.new(x * 1.35, KOPF.Y - 0.5 + i * 0.14, VORNE + 0.02) * CFrame.Angles(0, 0, math.rad(8 * i * x)), HELL)
			end
		end
		if extra.stosszaehne then
			block("Zahn", Vector3.new(0.22, 0.75, 0.22), CFrame.new(x * 0.34, 1.35, VORNE - 0.3), HELL)
		end
		if extra.antennen then
			block("Antenne", Vector3.new(0.14, 0.9, 0.14), CFrame.new(x * 0.4, 4, -0.5), DUNKEL)
			block("AntenneLicht", Vector3.new(0.42, 0.42, 0.42), CFrame.new(x * 0.4, 4.6, -0.5), f2).Material = Enum.Material.Neon
		end
	end

	-- Schnauze
	if extra.schnabel then
		local orange = Color3.fromRGB(255, 165, 45)
		gesicht("Schnabel", 0, -0.3, 0.95, 0.34, 0.7, orange)
		gesicht("Schnabel", 0, -0.56, 0.8, 0.2, 0.5, orange:Lerp(DUNKEL, 0.2))
	elseif extra.ruessel then
		gesicht("Ruessel", 0, -0.38, 0.95, 0.65, 0.4, f2)
		for _, x in { -0.2, 0.2 } do
			gesicht("Loch", x, -0.36, 0.16, 0.28, 0.44, DUNKEL)
		end
	else
		gesicht("Schnauze", 0, -0.48, 1, 0.66, 0.3, if maske then HELL else f2:Lerp(HELL, 0.35))
		if extra.rotenase then
			gesicht("Nase", 0, -0.26, 0.5, 0.44, 0.62, Color3.fromRGB(255, 50, 50))
		else
			gesicht("Nase", 0, -0.26, 0.38, 0.22, 0.4, DUNKEL)
		end
		gesicht("Mund", 0, -0.58, 0.4, 0.08, 0.34, DUNKEL) -- ein kleines Lächeln aus Pixeln
		for _, x in { -0.23, 0.23 } do
			gesicht("Mund", x, -0.51, 0.09, 0.09, 0.34, DUNKEL)
		end
	end

	-- Besonderheiten
	if extra.streifen then
		local dunkel = if name == "Katze" and not gold then Color3.fromRGB(205, 120, 50) else (if gold then Color3.fromRGB(215, 140, 20) else f2)
		for i = -1, 1 do
			gesicht("Streifen", i * 0.4, 0.82, 0.2, 0.42, 0.05, dunkel)
			block("Streifen", Vector3.new(0.2, 0.05, 1), CFrame.new(i * 0.4, 3.57, -1.1), dunkel)
			block("Streifen", Vector3.new(1.86, 1, 0.24), CFrame.new(0, 1.4, 0.65 + i * 0.6), dunkel)
			block("Streifen", Vector3.new(1.7 - math.abs(i) * 0.5, 0.2, 0.16), CFrame.new(0, 2.65 + i * 0.5, 0.52), dunkel)
		end
	end
	if extra.flecken then
		local fleck = if gold then Color3.fromRGB(215, 140, 20) else f2
		for _, p in {
			{ -1.24, 2.9, -0.3, 0.08, 0.7, 0.8 }, { 1.24, 2.4, -0.7, 0.08, 0.6, 0.6 }, { 0.5, 2.9, 0.5, 0.8, 0.7, 0.08 }, { -0.6, 2.2, 0.5, 0.6, 0.6, 0.08 }, { 0.4, 3.54, -0.7, 0.8, 0.08, 0.7 },
			{ -0.9, 1.4, 0.9, 0.08, 0.6, 0.7 }, { 0.9, 1.2, 0.3, 0.08, 0.6, 0.6 }, { 0.35, 1.84, 1.2, 0.6, 0.18, 0.6 }, { -0.3, 1.3, 1.65, 0.7, 0.5, 0.08 },
		} do
			block("Fleck", Vector3.new(p[4], p[5], p[6]), CFrame.new(p[1], p[2], p[3]), fleck)
		end
	end
	if extra.wolle then
		block("Wolle", Vector3.new(2.3, 1.5, 2.2), CFrame.new(0, 1.4, 0.75), f1)
		for i = -1, 1 do
			block("Wolle", Vector3.new(0.7, 0.5, 0.7), CFrame.new(i * 0.75, 2.2, 0.8 + (i % 2) * 0.5), f1:Lerp(HELL, 0.35))
			block("Wolle", Vector3.new(0.7, 0.6, 0.3), CFrame.new(i * 0.7, 1.35 + (i % 2) * 0.3, 1.92), f1:Lerp(HELL, 0.35))
			block("Wolle", Vector3.new(0.95, 0.6 + (1 - math.abs(i)) * 0.25, 1.2), CFrame.new(i * 0.85, 3.7, -0.75), f1:Lerp(HELL, 0.4))
		end
		block("Wolle", Vector3.new(2.66, 1.1, 1), CFrame.new(0, 3.05, 0.15), f1:Lerp(HELL, 0.2))
	end
	if extra.stacheln then
		for i = 0, 14 do
			local x, r = (i % 5 - 2) * 0.46, i // 5
			keil("Stachel", Vector3.new(0.34, 0.4, 0.9), CFrame.new(x, 3.35 - r * 0.72, 0.75 + r * 0.42) * CFrame.Angles(math.rad(-22 + r * 8), math.pi, 0), if i % 2 == 0 then f2 else f2:Lerp(HELL, 0.2))
		end
	end
	if extra.panzer then
		block("PanzerRand", Vector3.new(2.6, 0.4, 2.7), CFrame.new(0, 1.05, 0.85), f2:Lerp(HELL, 0.35))
		block("Panzer", Vector3.new(2.3, 0.9, 2.4), CFrame.new(0, 1.6, 0.9), f2)
		block("Panzer", Vector3.new(1.6, 0.5, 1.7), CFrame.new(0, 2.25, 1), f2)
		for _, x in { -1, 1 } do
			block("PanzerFleck", Vector3.new(0.7, 0.55, 0.08), CFrame.new(x * 0.55, 1.6, 2.1), f2:Lerp(HELL, 0.3))
			block("PanzerFleck", Vector3.new(0.08, 0.55, 0.8), CFrame.new(x * 1.15, 1.6, 0.9), f2:Lerp(HELL, 0.3))
		end
		block("PanzerFleck", Vector3.new(0.9, 0.1, 0.9), CFrame.new(0, 2.5, 1), f2:Lerp(HELL, 0.3))
	end
	if extra.maehne then
		block("Maehne", Vector3.new(3.3, 2.9, 0.7), CFrame.new(0, 2.5, -0.35), f2)
		block("Maehne", Vector3.new(2.7, 2.5, 0.6), CFrame.new(0, 2.45, 0.25), f2:Lerp(f1, 0.25))
		for _, x in { -1, 1 } do
			for _, y in { -1, 0, 1 } do
				block("Maehne", Vector3.new(0.5, 0.7, 0.5), CFrame.new(x * 1.75, 2.5 + y * 0.95, -0.35), f2:Lerp(f1, 0.3))
			end
		end
	end
	if extra.zacken then
		for i = 0, 4 do
			local lage = if i < 2 then CFrame.new(0, 3.85 - i * 0.9, -0.3 + i * 1) else CFrame.new(0, 2.1 - (i - 2) * 0.28, 0.5 + (i - 2) * 0.75)
			keil("Zacke", Vector3.new(0.26, 0.65 - i * 0.05, 0.65), lage, f2)
		end
	end
	if extra.finne then
		keil("Finne", Vector3.new(0.3, 1.1, 1.3), CFrame.new(0, 4.05, -0.4), f1)
	end
	if extra.kamm then
		for i = -1, 1 do
			block("Kamm", Vector3.new(0.34, 0.95 - math.abs(i) * 0.25, 0.34), CFrame.new(i * 0.42, 3.95 - math.abs(i) * 0.1, -0.5), f2)
			block("Feder", Vector3.new(0.45, 0.2, 1.5), CFrame.new(i * 0.5, 1.6, 2.2) * CFrame.Angles(math.rad(-26), math.rad(16 * i), 0), if i == 0 then f2 else f2:Lerp(f1, 0.55))
		end
	end
	if extra.regenbogen then
		for i, farbe in { Color3.fromRGB(255, 110, 190), Color3.fromRGB(255, 200, 90), Color3.fromRGB(120, 220, 160), Color3.fromRGB(120, 180, 255), Color3.fromRGB(185, 130, 255) } do
			local lage = if i <= 2 then CFrame.new(0, 3.7, -1.2 + i * 0.6) else CFrame.new(0, 4.9 - i * 0.56, 0.7)
			block("Maehne", Vector3.new(0.6, 0.56, 0.6), lage, farbe)
		end
	end
	if info.Ohren == "horn" then
		for _, x in { -1, 1 } do
			dreieck("Ohr", 0.6, 0.7, 0.35, CFrame.new(x * 0.95, 3.88, -0.35), f1)
		end
		for i = 0, 2 do -- Horn aus drei Stufen
			block("Horn", Vector3.new(0.46 - i * 0.12, 0.5, 0.46 - i * 0.12), CFrame.new(0, 3.75 + i * 0.45, -1.3), GOLD:Lerp(HELL, i * 0.2))
		end
	end
	if extra.krone then
		for i = 0, 3 do
			local seite = CFrame.new(0, 3.72, -0.55) * CFrame.Angles(0, i * RUND, 0)
			block("Krone", Vector3.new(1.3, 0.4, 0.2), seite * CFrame.new(0, 0, 0.55), GOLD).Material = Enum.Material.Metal
			block("Krone", Vector3.new(0.3, 0.45, 0.3), seite * CFrame.new(0.52, 0.36, 0.52), GOLD).Material = Enum.Material.Metal
			block("KronenStein", Vector3.new(0.26, 0.26, 0.08), seite * CFrame.new(0, 0, 0.67), Color3.fromRGB(255, 70, 120))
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
