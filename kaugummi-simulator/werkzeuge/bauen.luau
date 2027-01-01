-- Baut aus den Scripts und der Karte die fertige Roblox-Datei.
-- Aufruf im Ordner kaugummi-simulator:  lune run werkzeuge/bauen.luau

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")

local Instance, CFrame, Vector3, Color3, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local UDim2, UDim = roblox.UDim2, roblox.UDim
local rgb, M = Color3.fromRGB, Enum.Material
local WEISS = rgb(255, 255, 255)

local spiel = Instance.new("DataModel")
local arbeitsplatz = spiel:GetService("Workspace")
arbeitsplatz.StreamingEnabled = true -- Handys laden nur die Welt, in der man ist

local Config = luau.load(luau.compile(fs.readFile("src/gemeinsam/Config.luau")), {
	environment = { Color3 = Color3, Vector3 = Vector3 }, injectGlobals = true,
})()

local Gelaende = luau.load(luau.compile(fs.readFile("src/gemeinsam/Gelaende.luau")), {
	environment = { Color3 = Color3 }, injectGlobals = true,
})()

local karte = Instance.new("Folder")
karte.Name = "Karte"

-- Bau-Helfer. "basis" ist die Mitte der Welt, "ordner" ihr Ordner ------------------
local basis, ordner = CFrame.new(0, 0, 0), karte
local ZYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball

local function teil(name, groesse, lage, farbe, extra)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = groesse
	p.CFrame = basis * lage
	p.Color = farbe
	p.Material = M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in extra or {} do
		p[k] = v
	end
	p.Parent = ordner
	return p
end
-- Deko: man kann hindurchlaufen, damit sie nie beim Spielen stört
local function deko(name, groesse, lage, farbe, extra)
	local e = table.clone(extra or {})
	e.CanCollide = false
	return teil(name, groesse, lage, farbe, e)
end
local STEHEND = CFrame.Angles(0, 0, math.rad(90))
local function scheibe(name, hoehe, d, x, y, z, farbe, extra)
	local e = table.clone(extra or {})
	e.Shape = ZYL
	return teil(name, Vector3.new(hoehe, d, d), CFrame.new(x, y, z) * STEHEND, farbe, e)
end
local function dekoScheibe(name, hoehe, d, x, y, z, farbe, extra)
	local e = table.clone(extra or {})
	e.CanCollide = false
	return scheibe(name, hoehe, d, x, y, z, farbe, e)
end
local function kugel(name, d, x, y, z, farbe, extra)
	local e = table.clone(extra or {})
	e.Shape = BALL
	return deko(name, Vector3.new(d, d, d), CFrame.new(x, y, z), farbe, e)
end
local function oval(name, groesse, lage, farbe, extra)
	local p = deko(name, groesse, lage, farbe, extra)
	local form = Instance.new("SpecialMesh")
	form.MeshType = Enum.MeshType.Sphere
	form.Parent = p
	return p
end
-- Schräge (WedgePart): vorne (-Z) unten spitz, hinten hoch
local function keil(name, groesse, lage, farbe, extra)
	local p = Instance.new("WedgePart")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.Size = groesse
	p.CFrame = basis * lage
	p.Color = farbe
	p.Material = M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in extra or {} do
		p[k] = v
	end
	p.Parent = ordner
	return p
end
-- Satteldach aus zwei Schrägen; b geht über x, t über z, First liegt längs z
local function satteldach(name, b, h, t, lage, farbe, extra)
	for _, s in { -1, 1 } do
		keil(name, Vector3.new(t, h, b / 2), lage * CFrame.new(s * b / 4, 0, 0) * CFrame.Angles(0, math.rad(-90 * s), 0), farbe, extra)
	end
end
-- Spitzdach aus immer kleineren Platten
local function stufendach(name, d, h, x, y, z, farbe)
	for i = 0, 4 do
		deko(name, Vector3.new(d * (1 - i * 0.2), h / 5 + 0.05, d * (1 - i * 0.2)), CFrame.new(x, y + (i + 0.5) * h / 5, z), farbe:Lerp(WEISS, i * 0.05))
	end
end
local function leuchten(eltern, farbe, weite, staerke)
	local l = Instance.new("PointLight")
	l.Color = farbe
	l.Range = weite
	l.Brightness = staerke
	l.Parent = eltern
end
local function funkeln(eltern, farbe, rate)
	local f = Instance.new("ParticleEmitter")
	f.Name = "Funkeln"
	f.Color = roblox.ColorSequence.new(farbe)
	-- (Lune macht aus new(0.5, 0) sonst überall 0.5)
	f.Size = roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, 0.6), roblox.NumberSequenceKeypoint.new(1, 0) })
	f.Lifetime = roblox.NumberRange.new(1, 2)
	f.Speed = roblox.NumberRange.new(1, 4)
	f.SpreadAngle = roblox.Vector2.new(180, 180)
	f.LightEmission = 0.8
	f.Rate = rate
	f.Parent = eltern
end
local SCHRIFT = roblox.Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.ExtraBold)
local function schrift(eltern, text, x, y, b, h, farbe)
	local t = Instance.new("TextLabel")
	t.Name = "Schrift"
	t.Position = UDim2.fromScale(x, y)
	t.Size = UDim2.fromScale(b, h)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.FontFace = SCHRIFT
	t.TextColor3 = farbe
	t.Parent = eltern
	local k = Instance.new("UIStroke")
	k.Color = rgb(40, 20, 62)
	k.Thickness = 5
	k.Parent = t
end
-- Ein Brett mit Rahmen und Würfel-Ecken; die Vorderseite zeigt nach -Z
local function tafel(groesse, lage, farbe, rahmen)
	deko("SchildRahmen", groesse + Vector3.new(1.6, 1.6, -0.2), lage * CFrame.new(0, 0, 0.3), rahmen)
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			local p = lage * CFrame.new(x * (groesse.X / 2 + 0.5), y * (groesse.Y / 2 + 0.5), 0)
			deko("SchildEcke", Vector3.new(1.9, 1.9, 1.9), p, rahmen:Lerp(WEISS, 0.3))
		end
	end
	local brett = deko("Schild", groesse, lage, farbe)
	local flaeche = Instance.new("SurfaceGui")
	flaeche.Name = "Tafel"
	flaeche.Face = Enum.NormalId.Front
	flaeche.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	flaeche.PixelsPerStud = 40
	flaeche.LightInfluence = 0
	flaeche.Parent = brett
	return flaeche
end

local weltNr = 1
local zufall = 7
local function rnd() -- immer gleicher "Zufall", damit die Karte gleich bleibt
	zufall = (zufall * 16807) % 2147483647
	return zufall / 2147483647
end

-- Die Farben der vier Welten ----------------------------------------------------------
local THEMEN = {
	{
		Gras = rgb(125, 225, 120), Gras2 = rgb(108, 208, 106), WegArt = M.Marble, GrasArt = M.Grass, Erde = rgb(190, 125, 90), Erde2 = rgb(150, 92, 70),
		Weg = rgb(255, 236, 205), Weg2 = rgb(255, 214, 190), Kante = rgb(255, 130, 190),
		Haupt = rgb(255, 105, 175), Zweit = rgb(125, 210, 255), Gold = rgb(255, 205, 65), Boden = rgb(255, 180, 215), Boden2 = rgb(255, 205, 229),
		Brett = rgb(235, 65, 145), Bunt = { rgb(255, 95, 150), rgb(255, 205, 65), rgb(95, 195, 255), rgb(170, 115, 250), rgb(95, 225, 155) },
	},
	{
		Gras = rgb(92, 190, 74), Gras2 = rgb(78, 172, 64), WegArt = M.Cobblestone, GrasArt = M.Grass, Erde = rgb(140, 95, 60), Erde2 = rgb(105, 70, 48),
		Weg = rgb(222, 196, 140), Weg2 = rgb(202, 172, 118), Kante = rgb(125, 88, 55),
		Haupt = rgb(255, 165, 45), Zweit = rgb(60, 165, 85), Gold = rgb(255, 210, 70), Boden = rgb(205, 190, 145), Boden2 = rgb(226, 212, 168),
		Brett = rgb(45, 130, 70), Bunt = { rgb(255, 95, 80), rgb(255, 190, 50), rgb(255, 120, 200), rgb(90, 205, 230), rgb(190, 235, 80) },
	},
	{
		Gras = rgb(226, 240, 254), Gras2 = rgb(203, 226, 249), WegArt = M.Pavement, GrasArt = M.Snow, Erde = rgb(140, 190, 235), Erde2 = rgb(95, 145, 210),
		Weg = rgb(170, 212, 245), Weg2 = rgb(148, 196, 238), Kante = rgb(85, 140, 220),
		Haupt = rgb(65, 145, 240), Zweit = rgb(235, 248, 255), Gold = rgb(255, 215, 95), Boden = rgb(160, 210, 245), Boden2 = rgb(190, 228, 252),
		Brett = rgb(40, 105, 205), Bunt = { rgb(110, 200, 255), rgb(165, 145, 255), rgb(255, 130, 165), rgb(120, 235, 215), rgb(255, 255, 255) },
	},
	{
		Gras = rgb(112, 78, 178), Gras2 = rgb(98, 66, 162), WegArt = M.Metal, GrasArt = M.Slate, Erde = rgb(76, 48, 134), Erde2 = rgb(52, 32, 102),
		Weg = rgb(74, 62, 124), Weg2 = rgb(90, 76, 146), Kante = rgb(90, 230, 255), KanteNeon = true,
		Haupt = rgb(160, 70, 235), Zweit = rgb(60, 205, 245), Gold = rgb(255, 205, 80), Boden = rgb(66, 46, 122), Boden2 = rgb(84, 60, 148),
		Brett = rgb(84, 36, 170), Bunt = { rgb(255, 95, 205), rgb(90, 230, 255), rgb(255, 215, 90), rgb(150, 110, 255), rgb(120, 255, 180) },
	},
}

-- Baumkrone aus leicht gedrehten Blöcken: { x, y, z, Breite, Höhe }, y von der Stamm-Spitze aus
local function blockKrone(x, h, z, liste, farbe, art)
	local w = rnd() * 1.5
	for i, t in liste do
		deko("Laub", Vector3.new(t[4], t[5], t[4]), CFrame.new(x, h, z) * CFrame.Angles(0, w, 0) * CFrame.new(t[1], t[2], t[3]) * CFrame.Angles(0, i * 0.3, 0), farbe:Lerp(WEISS, ({ 0, 0.07, 0.12, 0.04, 0.2 })[i]), { Material = art })
	end
end

-- Deko, die es in mehreren Welten gibt ------------------------------------------------------
local function wuerfelBusch(x, z, f)
	for i, t in { { 0, 1.5, 0, 4.4, 3.4 }, { 2.6, 0.9, 0.9, 2.8, 2.2 }, { -2.4, 1, 0.6, 3, 2.4 } } do
		deko("Busch", Vector3.new(t[4], t[5], t[4]), CFrame.new(x + t[1], t[2], z + t[3]) * CFrame.Angles(0, i * 0.5, 0), f:Lerp(WEISS, if i == 1 then 0 else 0.12), { Material = M.LeafyGrass })
	end
end
local function blume(x, z, f)
	local h = 1.4 + rnd() * 0.5
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, rnd() * 3, 0)
	deko("Stiel", Vector3.new(0.25, h, 0.25), l * CFrame.new(0, h / 2, 0), rgb(60, 165, 75), { CastShadow = false })
	deko("Bluete", Vector3.new(1.7, 0.3, 0.6), l * CFrame.new(0, h, 0), f, { CastShadow = false })
	deko("Bluete", Vector3.new(0.6, 0.32, 1.7), l * CFrame.new(0, h, 0), f, { CastShadow = false })
	deko("BlueteMitte", Vector3.new(0.6, 0.5, 0.6), l * CFrame.new(0, h + 0.05, 0), rgb(255, 215, 80), { CastShadow = false })
end
-- BONBON-LAND
local function lolli(x, z, f)
	local h = 9 + rnd() * 5
	teil("LolliStiel", Vector3.new(1, h, 1), CFrame.new(x, h / 2, z), WEISS)
	local lage = CFrame.new(x, h + 4, z) * CFrame.Angles(0, rnd() * 1.2 + 1, 0)
	for k, d in { 9, 7, 5, 3, 1.2 } do -- eckiger Lutscher
		teil("Lolli", Vector3.new(2 + k * 0.2, d, d), lage, if k % 2 == 1 then f else WEISS, { CanCollide = k == 1, CastShadow = k == 1 })
	end
	for _, s in { -1, 1 } do
		keil("Schleife", Vector3.new(0.7, 1.5, 2), lage * CFrame.new(0, -5.3, s * 1.1) * CFrame.Angles(0, if s < 0 then math.pi else 0, 0), f)
	end
end
local function wattebaum(x, z, f)
	local h = 7 + rnd() * 3
	for i = 0, 2 do -- Zuckerstangen-Stamm
		teil("Stamm", Vector3.new(1.9, h / 3 + 0.05, 1.9), CFrame.new(x, (i + 0.5) * h / 3, z), if i % 2 == 0 then rgb(255, 248, 242) else rgb(255, 80, 110))
	end
	blockKrone(x, h, z, { { 0, 2.6, 0, 9, 5 }, { 3.6, 1.4, 1, 5.4, 4 }, { -3.6, 1.8, -1.4, 5, 3.8 }, { 0.4, 6, 0.4, 5.6, 3.6 } }, f:Lerp(WEISS, 0.35), M.SmoothPlastic)
end
local function cupcake(x, z, f)
	teil("Foermchen", Vector3.new(6, 4, 6), CFrame.new(x, 2, z), rgb(255, 190, 120))
	for i = -1, 1, 2 do
		deko("FoermchenRippe", Vector3.new(1, 4.1, 6.3), CFrame.new(x + i * 1.6, 2, z), rgb(255, 225, 170), { CastShadow = false })
	end
	for i, d in { 7.4, 5.6, 3.6 } do
		deko("Creme", Vector3.new(d, 1.8, d), CFrame.new(x, 3.2 + i * 1.7, z) * CFrame.Angles(0, i * 0.35, 0), f:Lerp(WEISS, 0.3 + i * 0.12))
	end
	deko("Kirsche", Vector3.new(1.7, 1.7, 1.7), CFrame.new(x, 9.9, z) * CFrame.Angles(0, 0.5, 0), rgb(235, 35, 70), { Reflectance = 0.1 })
end
local function automat(x, z)
	local l = CFrame.new(x, 0, z)
	teil("AutomatSockel", Vector3.new(15, 1.6, 15), l * CFrame.new(0, 0.8, 0), WEISS)
	teil("AutomatFuss", Vector3.new(10, 7, 10), l * CFrame.new(0, 5, 0), rgb(240, 45, 85))
	deko("AutomatRing", Vector3.new(13, 1.2, 13), l * CFrame.new(0, 8.8, 0), rgb(255, 205, 65))
	local bunt = THEMEN[1].Bunt
	for i = 0, 35 do -- bunte Kaugummis im eckigen Glas
		local a, b, c = i % 3 - 1, i // 9, (i // 3) % 3 - 1
		kugel("Kugel", 2.9, x + a * 3.3 + (b % 2) * 0.4, 11 + b * 2.7, z + c * 3.3 - (b % 2) * 0.4, bunt[(i * 3 + b) % 5 + 1], { CastShadow = false })
	end
	teil("AutomatGlas", Vector3.new(12, 12, 12), l * CFrame.new(0, 15.4, 0), rgb(214, 238, 255), { Material = M.Glass, Transparency = 0.75, CastShadow = false })
	for _, a in { -1, 1 } do
		for _, b in { -1, 1 } do
			deko("AutomatKante", Vector3.new(0.9, 12, 0.9), l * CFrame.new(a * 6, 15.4, b * 6), WEISS)
		end
	end
	deko("AutomatDeckel", Vector3.new(13, 1.8, 13), l * CFrame.new(0, 22.2, 0), rgb(240, 45, 85))
	deko("AutomatDeckel", Vector3.new(8, 1.6, 8), l * CFrame.new(0, 23.8, 0), rgb(240, 45, 85))
	deko("AutomatKnauf", Vector3.new(2.6, 2.6, 2.6), l * CFrame.new(0, 25.8, 0), rgb(255, 205, 65))
	local vorn = l * CFrame.new(0, 4.9, 0) * CFrame.Angles(0, math.rad(-90), 0)
	deko("AutomatPlatte", Vector3.new(5.4, 5.4, 0.8), vorn * CFrame.new(0, 0, -5.2), WEISS)
	deko("AutomatKlappe", Vector3.new(3, 1.7, 0.5), vorn * CFrame.new(0, -1.3, -5.6), rgb(70, 50, 90))
	deko("AutomatGriff", Vector3.new(3, 0.8, 0.8), vorn * CFrame.new(0, 1.1, -5.8), rgb(255, 205, 65))
	deko("AutomatGriff", Vector3.new(0.8, 2.4, 0.7), vorn * CFrame.new(0, 1.1, -5.8), rgb(255, 205, 65))
end
local function brunnen(x, z, wasser, rand)
	for i = 0, 3 do -- eckiges Becken
		local l = CFrame.new(x, 0, z) * CFrame.Angles(0, i * math.pi / 2, 0)
		teil("BrunnenRand", Vector3.new(19, 2.6, 2), l * CFrame.new(0, 1.3, 8.5), rand, { Material = M.Brick })
		deko("BrunnenSims", Vector3.new(20, 0.7, 2.8), l * CFrame.new(0, 2.9, 8.5), WEISS)
		deko("BrunnenEcke", Vector3.new(3, 4.2, 3), l * CFrame.new(8.5, 2.1, 8.5), WEISS)
		deko("BrunnenStrahl", Vector3.new(1.2, 6.4, 0.5), l * CFrame.new(0, 5.2, 4.4), wasser:Lerp(WEISS, 0.5), { CastShadow = false, Transparency = 0.25 })
	end
	deko("BrunnenWasser", Vector3.new(16, 1.9, 16), CFrame.new(x, 1.2, z), wasser, { Reflectance = 0.15 })
	deko("BrunnenSaeule", Vector3.new(3, 7, 3), CFrame.new(x, 4.5, z), WEISS)
	deko("BrunnenSchale", Vector3.new(9, 1.6, 9), CFrame.new(x, 8.2, z), rand, { Material = M.Brick })
	deko("BrunnenWasser", Vector3.new(7.6, 0.5, 7.6), CFrame.new(x, 9, z), wasser)
	funkeln(deko("BrunnenBlase", Vector3.new(3.6, 3.6, 3.6), CFrame.new(x, 11.2, z) * CFrame.Angles(0, 0.78, 0), wasser, { Reflectance = 0.08 }), wasser:Lerp(WEISS, 0.5), 6)
end

-- DSCHUNGEL
local function palme(x, z)
	local h, krumm = 13 + rnd() * 5, rnd() * 6
	for i = 0, 4 do
		local s, d = (i / 4) ^ 2 * 3, 2.3 - i * 0.2
		teil("Palmstamm", Vector3.new(d, h / 5 + 0.3, d), CFrame.new(x + math.sin(krumm) * s, (i + 0.5) * h / 5, z + math.cos(krumm) * s) * CFrame.Angles(0, i * 0.35, 0), if i % 2 == 0 then rgb(165, 112, 70) else rgb(188, 134, 86), { Material = M.Wood })
	end
	local px, pz = x + math.sin(krumm) * 3, z + math.cos(krumm) * 3
	for i = 0, 4 do -- jedes Blatt hat einen Knick
		local f = if i % 2 == 0 then rgb(70, 190, 75) else rgb(50, 165, 70)
		local lage = CFrame.new(px, h + 0.6, pz) * CFrame.Angles(0, i * math.pi * 0.4, 0)
		deko("Palmblatt", Vector3.new(2.6, 0.5, 5), lage * CFrame.Angles(math.rad(-6), 0, 0) * CFrame.new(0, 0, 2.6), f, { Material = M.Grass })
		deko("Palmblatt", Vector3.new(2, 0.5, 4.6), lage * CFrame.new(0, 0.5, 5) * CFrame.Angles(math.rad(42), 0, 0) * CFrame.new(0, 0, 2.1), f:Lerp(WEISS, 0.1), { Material = M.Grass })
	end
	deko("Kokosnuss", Vector3.new(1.4, 1.4, 1.4), CFrame.new(px + 1, h - 0.4, pz), rgb(110, 70, 45))
	deko("Kokosnuss", Vector3.new(1.3, 1.3, 1.3), CFrame.new(px - 0.6, h - 0.5, pz + 1), rgb(96, 60, 40))
end
local function urwaldbaum(x, z)
	local h = 15 + rnd() * 6
	teil("Stamm", Vector3.new(3.6, h, 3.6), CFrame.new(x, h / 2, z), rgb(135, 88, 58), { Material = M.Wood })
	for i = 0, 3 do
		keil("Wurzel", Vector3.new(1.8, 3.4, 3), CFrame.new(x, 1.5, z) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, -3.1), rgb(120, 76, 50), { Material = M.Wood })
	end
	blockKrone(x, h, z, { { 0, 1.6, 0, 14, 6 }, { 6, 0.4, 2, 8, 5 }, { -6, 1, -2, 8, 5 }, { 0, 6.4, 0, 9, 4.6 } }, rgb(58, 145, 60), M.LeafyGrass)
	for i = 0, 2 do
		local w = i * 2.1
		deko("Liane", Vector3.new(0.4, 7, 0.4), CFrame.new(x + math.sin(w) * 5.4, h - 4, z + math.cos(w) * 5.4), rgb(90, 185, 70), { CastShadow = false })
	end
end
local function pilz(x, z, f)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, rnd() * 3, 0)
	teil("PilzStiel", Vector3.new(2, 4.4, 2), l * CFrame.new(0, 2, 0), rgb(255, 244, 225))
	deko("PilzHut", Vector3.new(7, 2, 7), l * CFrame.new(0, 4.6, 0), f)
	deko("PilzHut", Vector3.new(4.8, 1.6, 4.8), l * CFrame.new(0, 6.2, 0), f)
	for i = 0, 3 do
		deko("PilzPunkt", Vector3.new(1.3, 1, 0.3), l * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(1, 4.7, -3.45), WEISS, { CastShadow = false })
	end
	deko("PilzPunkt", Vector3.new(1.6, 0.3, 1.6), l * CFrame.new(0.5, 7.05, 0), WEISS, { CastShadow = false })
end
-- EIS-WELT
local function tanne(x, z)
	local w = rnd() * 2
	teil("Stamm", Vector3.new(1.8, 3.4, 1.8), CFrame.new(x, 1.5, z), rgb(120, 82, 66), { Material = M.Wood })
	for i = 0, 3 do -- Stockwerke mit Schnee obendrauf
		local d = 9.6 - i * 2.4
		local l = CFrame.new(x, 4 + i * 2.9, z) * CFrame.Angles(0, w + i * 0.4, 0)
		deko("Tanne", Vector3.new(d, 2.2, d), l, if i % 2 == 0 then rgb(58, 140, 125) else rgb(70, 158, 140), { Material = M.LeafyGrass })
		deko("TannenSchnee", Vector3.new(d * 0.86, 0.9, d * 0.86), l * CFrame.new(0, 1.4, 0), WEISS, { Material = M.Snow })
	end
end
local function zacke(name, d, h, lage, f, extra) -- eckiger Kristall: Säule mit gedrehter Spitze
	deko(name, Vector3.new(d, h * 0.8, d), lage, f, extra)
	deko(name, Vector3.new(d * 0.62, h * 0.24, d * 0.62), lage * CFrame.new(0, h * 0.48, 0) * CFrame.Angles(0, 0.78, 0), f:Lerp(WEISS, 0.3), extra)
end
local function eiszapfen(x, z)
	for i = 0, 3 do
		local h, w = 6 + rnd() * 9, i * 1.6
		zacke("Eiskristall", 2.4, h, CFrame.new(x + math.sin(w) * 2.4, h * 0.34, z + math.cos(w) * 2.4) * CFrame.Angles(math.cos(w) * 0.25, w, -math.sin(w) * 0.25), if i % 2 == 0 then rgb(130, 215, 255) else rgb(185, 236, 255), { Transparency = 0.08, Reflectance = 0.1 })
	end
end
local function iglu(x, z, grad)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	for i, d in { 19, 17.4, 14, 9 } do -- Schneeblöcke, oben immer kleiner
		local y = ({ 1.4, 4.6, 7.4, 9.7 })[i]
		local h = ({ 3.2, 3.2, 2.5, 2 })[i]
		for k = 0, 1 do
			teil("Iglu", Vector3.new(d, h - 0.25, d * 0.62), l * CFrame.new(0, y, 0) * CFrame.Angles(0, k * math.pi / 2, 0), rgb(232, 245, 255):Lerp(rgb(200, 226, 250), (i % 2) * 0.5), { Material = M.Snow })
		end
		teil("Iglu", Vector3.new(d * 0.82, h, d * 0.82), l * CFrame.new(0, y, 0), rgb(214, 234, 252), { Material = M.Snow })
	end
	deko("IgluTunnel", Vector3.new(8, 7, 6), l * CFrame.new(0, 3.2, -11), rgb(222, 238, 254), { Material = M.Snow })
	deko("IgluEingang", Vector3.new(5, 5.4, 6.2), l * CFrame.new(0, 2.6, -11.1), rgb(50, 80, 140))
	deko("IgluTunnel", Vector3.new(9, 1, 6.6), l * CFrame.new(0, 6.9, -11), WEISS, { Material = M.Snow })
end
local function schneemann(x, z)
	for i, d in { 5, 3.8, 2.9 } do
		deko("Schneemann", Vector3.new(d, d, d), CFrame.new(x, ({ 2.4, 6.5, 9.7 })[i], z) * CFrame.Angles(0, (i % 2) * 0.12, 0), WEISS, { Material = M.Snow })
	end
	deko("Karotte", Vector3.new(0.6, 0.6, 2), CFrame.new(x, 9.5, z + 2.2), rgb(255, 140, 40))
	for _, s in { -0.7, 0.7 } do
		deko("Kohle", Vector3.new(0.5, 0.6, 0.3), CFrame.new(x + s, 10.2, z + 1.5), rgb(40, 35, 50))
		deko("Ast", Vector3.new(3.4, 0.4, 0.4), CFrame.new(x + s * 4.4, 7, z) * CFrame.Angles(0, 0, s * 0.7), rgb(110, 74, 52), { Material = M.Wood })
	end
	for i = 0, 1 do
		deko("Kohle", Vector3.new(0.5, 0.5, 0.3), CFrame.new(x, 5.8 + i * 1.3, z + 1.95), rgb(40, 35, 50))
	end
	deko("Schal", Vector3.new(3.5, 0.9, 3.5), CFrame.new(x, 8.2, z), rgb(235, 60, 85), { Material = M.Fabric })
	deko("Schal", Vector3.new(0.9, 2.6, 0.5), CFrame.new(x + 1, 6.9, z + 2), rgb(235, 60, 85), { Material = M.Fabric })
	deko("Hut", Vector3.new(4.2, 0.4, 4.2), CFrame.new(x, 11.3, z), rgb(55, 45, 75))
	deko("Hut", Vector3.new(2.5, 2.2, 2.5), CFrame.new(x, 12.5, z), rgb(55, 45, 75))
	deko("Hut", Vector3.new(2.6, 0.6, 2.6), CFrame.new(x, 11.8, z), rgb(235, 60, 85))
end

-- GALAXIE
local function kristall(x, z, f)
	for i = 0, 3 do
		local h, w = 5 + rnd() * 8, i * 1.6
		zacke("Kristall", 2, h, CFrame.new(x + math.sin(w) * 2, h * 0.34, z + math.cos(w) * 2) * CFrame.Angles(math.cos(w) * 0.3, w, -math.sin(w) * 0.3), if i % 2 == 0 then f else f:Lerp(WEISS, 0.35), { Material = if i == 0 then M.Neon else M.SmoothPlastic })
	end
end
local function krater(x, z)
	for i = 0, 3 do
		deko("KraterRand", Vector3.new(11.6, 1.6, 2), CFrame.new(x, 0.6, z) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, 5), rgb(132, 98, 196), { Material = M.Slate })
	end
	deko("Krater", Vector3.new(8.4, 0.8, 8.4), CFrame.new(x, 0.2, z), rgb(62, 40, 116))
	deko("KraterStein", Vector3.new(2.2, 2, 2.2), CFrame.new(x + 7.6, 0.8, z + 1) * CFrame.Angles(0.2, 0.6, 0), rgb(140, 108, 204), { Material = M.Slate })
end
local function miniplanet(x, z, f)
	local h = 7 + rnd() * 6
	local p = kugel("Miniplanet", 7, x, h + 3, z, f)
	local ring = CFrame.new(x, h + 3, z) * CFrame.Angles(0.3, 0, math.rad(75))
	deko("MiniRing", Vector3.new(0.4, 13, 13), ring, f:Lerp(WEISS, 0.5), { Shape = ZYL })
	funkeln(p, f:Lerp(WEISS, 0.5), 3)
	dekoScheibe("PlanetSockel", 0.8, 6, x, 0.4, z, rgb(90, 230, 255), { Material = M.Neon })
end
local function rakete(x, z)
	teil("RaketenPlatz", Vector3.new(22, 1.4, 22), CFrame.new(x, 0.7, z), rgb(160, 160, 190), { Material = M.Metal })
	deko("RaketenRing", Vector3.new(19, 1.5, 19), CFrame.new(x, 0.72, z), rgb(255, 205, 80), { Material = M.Neon })
	deko("RaketenRing", Vector3.new(17.6, 1.6, 17.6), CFrame.new(x, 0.74, z), rgb(96, 92, 130), { Material = M.DiamondPlate })
	teil("Rakete", Vector3.new(7.4, 18, 7.4), CFrame.new(x, 13, z), rgb(248, 248, 255))
	deko("RaketenBand", Vector3.new(7.8, 2, 7.8), CFrame.new(x, 9, z), rgb(240, 60, 95))
	deko("RaketenBand", Vector3.new(7.8, 2, 7.8), CFrame.new(x, 19, z), rgb(240, 60, 95))
	for i, d in { 6.4, 4.6, 2.8, 1.2 } do
		deko("RaketenSpitze", Vector3.new(d, 2.4, d), CFrame.new(x, 20.8 + i * 2.2, z), rgb(240, 60, 95):Lerp(WEISS, (i - 1) * 0.06))
	end
	deko("Duese", Vector3.new(4.6, 2.8, 4.6), CFrame.new(x, 2.9, z), rgb(80, 74, 110), { Material = M.Metal })
	local l = CFrame.new(x, 14.4, z) * CFrame.Angles(0, math.rad(180), 0)
	deko("FensterRand", Vector3.new(4, 4, 0.8), l * CFrame.new(0, 0, -3.7), rgb(255, 205, 80))
	deko("Fenster", Vector3.new(2.8, 2.8, 1), l * CFrame.new(0, 0, -3.8), rgb(95, 215, 255), { Material = M.Neon })
	for i = 0, 3 do
		local f = CFrame.new(x, 0, z) * CFrame.Angles(0, i * math.pi / 2, 0)
		keil("Flosse", Vector3.new(1.4, 8, 5), f * CFrame.new(0, 6.4, -6.1), rgb(240, 60, 95))
	end
end
local function ufo(x, y, z)
	local l = CFrame.new(x, y, z) * CFrame.Angles(0, 0.4, 0)
	for k = 0, 1 do
		deko("Ufo", Vector3.new(20, 2, 12), l * CFrame.Angles(0, k * math.pi / 2, 0), rgb(190, 195, 220), { Material = M.Metal })
		deko("Ufo", Vector3.new(13, 4.4, 8), l * CFrame.Angles(0, k * math.pi / 2, 0), rgb(150, 156, 190), { Material = M.Metal })
	end
	deko("UfoKuppel", Vector3.new(7, 4.4, 7), l * CFrame.new(0, 4, 0), rgb(120, 255, 190), { Material = M.Glass, Transparency = 0.35 })
	for i = 0, 7 do
		deko("UfoLicht", Vector3.new(1.4, 1.2, 0.6), l * CFrame.Angles(0, (i // 2) * math.pi / 2, 0) * CFrame.new(if i % 2 == 0 then -3.6 else 3.6, 0, -10.1), if i % 2 == 0 then rgb(255, 95, 205) else rgb(255, 225, 100), { Material = M.Neon })
	end
end

-- Eine ganze Welt ------------------------------------------------------------------------------
local AX, AZ, R = Config.ArenaOrt.X, Config.ArenaOrt.Z, 46
local LX, LZ, PX, PZ = -62, 40, 58, 40
local PORTZ = Config.PortalOrt.Z

-- Fester Boden knapp unter dem Gras: Hier steht man sicher, bis die Landschaft fertig ist
local function insel(T)
	scheibe("Insel", 8, 2 * Gelaende.Flach + 6, 0, -5.2, 0, T.Gras, { Material = T.GrasArt })
	for i = 0, 39 do -- unsichtbare Grenze ganz außen
		local l = CFrame.Angles(0, i * math.pi / 20, 0) * CFrame.new(0, 60, Gelaende.Rand)
		teil("Grenze", Vector3.new(39, 240, 2), l, WEISS, { Transparency = 1, CastShadow = false })
	end
end

local function wege(T)
	local neon = if T.KanteNeon then { Material = M.Neon } else nil
	teil("WegBoden", Vector3.new(18, 0.4, 62), CFrame.new(0, 0, 32), T.Kante, neon)
	teil("WegBoden", Vector3.new(100, 0.36, 14), CFrame.new(0, 0, 40), T.Kante, neon)
	teil("WegBoden", Vector3.new(18, 0.4, 24), CFrame.new(0, 0, 97), T.Kante, neon)
	local function platte(b, x, z, t, i)
		teil("WegPlatte", Vector3.new(b, 0.7, t), CFrame.new(x, 0.05, z), if i % 2 == 0 then T.Weg else T.Weg2, { Material = T.WegArt })
	end
	for i = 0, 9 do
		local z = 4.6 + i * 6
		platte(7.9, -4.05, z, 5.7, i)
		platte(7.9, 4.05, z, 5.7, i + 1)
	end
	for i = 0, 2 do
		platte(7.9, -4.05, 93 + i * 6, 5.7, i)
		platte(7.9, 4.05, 93 + i * 6, 5.7, i + 1)
	end
	for i = 0, 5 do
		for _, s in { -1, 1 } do
			platte(6.5, s * (12 + i * 6.8), 36.8, 6, i)
			platte(6.5, s * (12 + i * 6.8), 43.2, 6, i + 1)
		end
	end
	-- Startplatz aus Platten
	teil("StartPlatz", Vector3.new(36, 0.8, 36), CFrame.new(0, 0, 76), T.Haupt)
	for a = -2, 2 do
		for b = -2, 2 do
			teil("StartPlatte", Vector3.new(6.5, 0.95, 6.5), CFrame.new(a * 6.8, 0, 76 + b * 6.8), if (a + b) % 2 == 0 then T.Boden2 else T.Boden, { Material = T.WegArt })
		end
	end
	for i, d in { 11, 7.4 } do
		deko("StartMitte", Vector3.new(d, 1 + i * 0.06, d), CFrame.new(0, 0, 76) * CFrame.Angles(0, math.pi / 4, 0), if i == 1 then T.Gold else T.Haupt)
	end
	-- Laternen
	for _, p in { { -14, 28 }, { 14, 28 }, { -14, 55 }, { 14, 55 }, { -36, 51 }, { 36, 51 } } do
		local l = CFrame.new(p[1], 0, p[2])
		deko("LaterneFuss", Vector3.new(2, 1.2, 2), l * CFrame.new(0, 0.6, 0), T.Haupt)
		deko("LaterneMast", Vector3.new(0.7, 8, 0.7), l * CFrame.new(0, 5, 0), rgb(52, 50, 66), { Material = M.Metal })
		leuchten(deko("LaterneLicht", Vector3.new(1.9, 2.2, 1.9), l * CFrame.new(0, 10, 0), rgb(255, 240, 185), { Material = M.Neon }), rgb(255, 225, 160), 20, 0.9)
		deko("LaterneHut", Vector3.new(2.9, 0.6, 2.9), l * CFrame.new(0, 11.3, 0), T.Haupt)
		deko("LaterneHut", Vector3.new(1.7, 0.6, 1.7), l * CFrame.new(0, 11.8, 0), T.Haupt)
	end
end

local function arena(T, nr)
	local neon = { Material = M.Neon }
	scheibe("ArenaBoden", 0.9, R * 2 + 3, AX, 0, AZ, T.Haupt)
	scheibe("ArenaFlaeche", 1, R * 2 - 3, AX, 0, AZ, T.Boden)
	for a = -4, 4 do -- Schachbrett
		for b = -4, 4 do
			if (a + b) % 2 == 0 and math.sqrt(a * a + b * b) * 9.6 + 6 < R - 1 then
				deko("ArenaPlatte", Vector3.new(9.5, 1.1, 9.5), CFrame.new(AX + a * 9.6, 0, AZ + b * 9.6), T.Boden2)
			end
		end
	end
	for i, d in { 12, 8.6 } do
		deko("ArenaMitte", Vector3.new(d, 1.14 + i * 0.06, d), CFrame.new(AX, 0, AZ) * CFrame.Angles(0, math.pi / 4, 0), if i == 1 then T.Gold else T.Haupt)
	end
	local N = 28
	for i = 0, N - 1 do
		local w = (i + 0.5) / N * math.pi * 2 -- 0 zeigt zum Eingang (+Z)
		if math.min(w, math.pi * 2 - w) > 0.24 then
			local a = i % 2 == 0
			local lage = CFrame.new(AX, 0, AZ) * CFrame.Angles(0, w, 0) * CFrame.new(0, 2.5, R)
			teil("ArenaMauer", Vector3.new(10.6, 5, 2.6), lage, if a then T.Haupt else T.Zweit)
			deko("MauerSims", Vector3.new(10.9, 1.1, 3.6), lage * CFrame.new(0, 2.8, 0), WEISS)
			local s = lage * CFrame.new(5.25, 0, 0)
			deko("Saeule", Vector3.new(3, 7.6, 3), s * CFrame.new(0, 1.3, 0), WEISS)
			deko("SaeulenWuerfel", Vector3.new(2.3, 2.3, 2.3), s * CFrame.new(0, 6.2, 0) * CFrame.Angles(0, 0.78, 0), if a then T.Gold else T.Bunt[i % 5 + 1], if T.KanteNeon then neon else { Reflectance = 0.06 })
		end
	end
	-- Eingang: zwei dicke Säulen und ein Bogen
	for _, x in { -12, 12 } do
		teil("ArenaPfosten", Vector3.new(5.6, 19, 5.6), CFrame.new(x, 9.5, AZ + R), T.Haupt)
		for i = 0, 2 do
			deko("PfostenRing", Vector3.new(6, 1.7, 6), CFrame.new(x, 3.5 + i * 5.5, AZ + R), WEISS)
		end
		deko("PfostenKappe", Vector3.new(7.6, 1.6, 7.6), CFrame.new(x, 19.4, AZ + R), T.Gold)
		-- Oben drauf sitzt ein Riesen-Ei
		local ei = Config.Eier[(nr - 1) * 3 + (if x < 0 then 1 else 2)]
		oval("PfostenEi", Vector3.new(7, 9, 7), CFrame.new(x, 24, AZ + R), ei.Farbe, { Reflectance = 0.05 })
		for k = 0, 7 do
			local w, h = k * math.pi / 4, if k % 2 == 0 then 25.6 else 22.6
			deko("PfostenPunkt", Vector3.new(1.4, 1.4, 1.4), CFrame.new(x + math.sin(w) * 3, h, AZ + R + math.cos(w) * 3) * CFrame.Angles(0, w, 0), ei.Farbe:Lerp(WEISS, 0.6), { CastShadow = false })
		end
	end
	deko("ArenaBogen", Vector3.new(24, 4.4, 4.4), CFrame.new(0, 18, AZ + R), T.Haupt)
	schrift(tafel(Vector3.new(21, 5.6, 1), CFrame.new(0, 20, AZ + R + 3) * CFrame.Angles(0, math.pi, 0), T.Brett, T.Gold), "EIER-ARENA", 0.13, 0.1, 0.74, 0.8, WEISS)

	-- Große Tafel hinten: alle Eier dieser Welt mit Chancen
	local lage = CFrame.new(0, 16, AZ - R - 5) * CFrame.Angles(0, math.pi, 0)
	for _, x in { -18, 18 } do
		teil("TafelPfosten", Vector3.new(2, 16, 2), CFrame.new(x, 8, AZ - R - 6.5), WEISS)
	end
	local f = tafel(Vector3.new(50, 17, 1), lage, rgb(52, 32, 84), T.Gold)
	local spalte = 0
	for _, ei in Config.Eier do
		if ei.Welt == nr then
			local x = 0.02 + spalte * 0.325
			local feld = Instance.new("Frame")
			feld.Name = "Feld"
			feld.Position = UDim2.fromScale(x, 0.05)
			feld.Size = UDim2.fromScale(0.31, 0.9)
			feld.BackgroundColor3 = ei.Farbe:Lerp(rgb(40, 24, 66), 0.45)
			feld.BorderSizePixel = 0
			feld.Parent = f
			local ecke = Instance.new("UICorner")
			ecke.CornerRadius = UDim.new(0.08, 0)
			ecke.Parent = feld
			schrift(feld, ei.Name, 0.05, 0.03, 0.9, 0.19, WEISS)
			schrift(feld, Config.zahl(ei.Preis) .. " Luft", 0.05, 0.22, 0.9, 0.14, rgb(255, 220, 90))
			for i, t in ei.Tiere do
				local farbe = Config.SeltenheitFarben[Config.Tiere[t.Name].Seltenheit]
				schrift(feld, t.Name .. " " .. t.Chance .. "%", 0.05, 0.26 + i * 0.12, 0.9, 0.11, farbe:Lerp(WEISS, 0.55))
			end
			spalte += 1
		end
	end
end

local function laden(T)
	teil("LadenBoden", Vector3.new(26, 1, 30), CFrame.new(LX, 0.1, LZ), rgb(255, 225, 180), { Material = M.WoodPlanks })
	for i = -2, 2 do
		deko("LadenDiele", Vector3.new(26.1, 1.06, 2.9), CFrame.new(LX, 0.1, LZ + i * 6), rgb(245, 205, 155), { Material = M.WoodPlanks })
	end
	teil("LadenRueckwand", Vector3.new(2, 15, 30), CFrame.new(LX - 12, 7.5, LZ), T.Zweit)
	for _, z in { -14, 14 } do
		local s = math.sign(z)
		teil("LadenWand", Vector3.new(24, 15, 2), CFrame.new(LX, 7.5, LZ + z), T.Zweit)
		deko("WandSockel", Vector3.new(24.6, 2, 2.8), CFrame.new(LX, 1.2, LZ + z), WEISS)
		teil("WandPfosten", Vector3.new(2.8, 15, 2.8), CFrame.new(LX + 12, 7.5, LZ + z), WEISS)
		deko("FensterRahmen", Vector3.new(11, 7.6, 0.9), CFrame.new(LX, 8.4, LZ + z + s * 0.9), WEISS)
		deko("FensterGlas", Vector3.new(9.6, 6.2, 1.1), CFrame.new(LX, 8.4, LZ + z + s * 0.95), rgb(165, 230, 255), { Reflectance = 0.15, Material = M.Glass })
		deko("FensterKreuz", Vector3.new(0.5, 6.2, 1.3), CFrame.new(LX, 8.4, LZ + z + s * 0.95), WEISS)
		deko("FensterKreuz", Vector3.new(9.6, 0.5, 1.3), CFrame.new(LX, 8.4, LZ + z + s * 0.95), WEISS)
		deko("FensterBank", Vector3.new(11.6, 0.8, 2.2), CFrame.new(LX, 4.3, LZ + z + s * 1.4), WEISS)
		deko("Blumenkasten", Vector3.new(9, 1.2, 1.3), CFrame.new(LX, 5.2, LZ + z + s * 1.8), rgb(60, 165, 75), { Material = M.LeafyGrass })
	end
	teil("LadenDach", Vector3.new(29, 2, 33), CFrame.new(LX + 0.5, 16, LZ), T.Haupt)
	for _, z in { -1, 1 } do -- Dachrand und Kiste mit Lüftung oben drauf
		deko("DachKante", Vector3.new(29.6, 1.4, 1.2), CFrame.new(LX + 0.5, 17.4, LZ + z * 16), WEISS)
	end
	deko("DachKante", Vector3.new(1.2, 1.4, 33), CFrame.new(LX - 13.6, 17.4, LZ), WEISS)
	deko("Lueftung", Vector3.new(6, 3, 6), CFrame.new(LX - 6, 18.4, LZ + 6), rgb(150, 154, 172), { Material = M.DiamondPlate })
	for i = 0, 7 do -- gestreifte Markise
		local f = if i % 2 == 0 then T.Haupt else WEISS
		local z = LZ - 14.35 + i * 4.1
		deko("Markise", Vector3.new(9, 1, 4.1), CFrame.new(LX + 18, 14.4, z) * CFrame.Angles(0, 0, math.rad(-24)), f)
		deko("MarkiseRand", Vector3.new(0.9, 1.8, 4.1), CFrame.new(LX + 22.1, 11.9, z), f)
	end
	schrift(tafel(Vector3.new(20, 6.4, 1), CFrame.new(LX + 13, 21.4, LZ) * CFrame.Angles(0, math.rad(-90), 0), T.Brett, T.Gold), "LADEN", 0.05, 0.1, 0.9, 0.8, WEISS)
	for _, z in { -7, 7 } do
		deko("LampenKabel", Vector3.new(0.3, 3.4, 0.3), CFrame.new(LX, 14.6, LZ + z), rgb(60, 40, 70))
		deko("LampenSchirm", Vector3.new(3.4, 1, 3.4), CFrame.new(LX, 13.4, LZ + z), rgb(60, 40, 70))
		leuchten(deko("Lampe", Vector3.new(2.2, 1, 2.2), CFrame.new(LX, 12.6, LZ + z), rgb(255, 238, 180), { Material = M.Neon }), rgb(255, 222, 165), 20, 1)
	end
	teil("LadenTheke", Vector3.new(4, 4, 17), CFrame.new(LX + 5, 2.5, LZ), T.Haupt)
	for i = -3, 3 do
		deko("ThekenStreifen", Vector3.new(4.2, 3.9, 1.2), CFrame.new(LX + 5, 2.5, LZ + i * 2.5), WEISS)
	end
	deko("Thekenplatte", Vector3.new(5.6, 1, 18), CFrame.new(LX + 5, 4.9, LZ), T.Gold)
	deko("Bonbonschale", Vector3.new(3.4, 1.4, 3.4), CFrame.new(LX + 5, 6, LZ - 5), WEISS)
	for i = 0, 5 do
		kugel("Bonbon", 1.2, LX + 5 + math.sin(i * 1.05) * 0.9, 6.9 + (i % 2) * 0.3, LZ - 5 + math.cos(i * 1.05) * 0.9, T.Bunt[i % 5 + 1])
	end
	-- Kasse mit Bildschirm und Tastatur
	local pc = CFrame.new(LX + 4.6, 5.4, LZ + 5) * CFrame.Angles(0, math.rad(90), 0)
	deko("Bildschirm", Vector3.new(3.4, 2.3, 0.4), pc * CFrame.new(0, 2.1, 0), rgb(44, 46, 58))
	deko("BildschirmLicht", Vector3.new(3, 1.9, 0.5), pc * CFrame.new(0, 2.1, 0.03), rgb(95, 205, 255), { Material = M.Neon })
	deko("BildschirmFuss", Vector3.new(0.6, 1.2, 0.5), pc * CFrame.new(0, 0.5, 0), rgb(44, 46, 58))
	deko("Tastatur", Vector3.new(2.6, 0.3, 1), pc * CFrame.new(0, 0.15, 1.3), rgb(70, 72, 88))
	for reihe = 0, 1 do
		deko("Regal", Vector3.new(4.4, 0.8, 23), CFrame.new(LX - 8.6, 3.2 + reihe * 5, LZ), WEISS)
	end
	for _, z in { -11.5, 0, 11.5 } do
		deko("RegalSeite", Vector3.new(4.4, 11, 0.6), CFrame.new(LX - 8.6, 7.2, LZ + z), T.Haupt)
	end
	for i, k in Config.Kaugummis do
		local reihe, spalte = (i - 1) // 5, (i - 1) % 5
		kugel("KaugummiKugel", 3.5, LX - 8.4, 5.3 + reihe * 5, LZ - 8.8 + spalte * 4.4, k.Farbe, { Reflectance = 0.06 })
	end
end

local function ploppPlatte(T)
	deko("PloppSockel", Vector3.new(28, 0.8, 28), CFrame.new(PX, 0.1, PZ), T.Haupt)
	deko("PloppSockel", Vector3.new(25, 0.9, 25), CFrame.new(PX, 0.1, PZ), WEISS, { Material = T.WegArt })
	scheibe("PloppRand", 1.1, 21, PX, 0.1, PZ, rgb(235, 160, 35))
	local platte = scheibe("PloppPlatte", 1.3, 17.5, PX, 0.1, PZ, T.Gold)
	funkeln(platte, rgb(255, 230, 140), 9)
	leuchten(platte, rgb(255, 210, 100), 20, 0.7)
	dekoScheibe("PloppInnen", 1.4, 11, PX, 0.1, PZ, rgb(255, 228, 130))
	for i = 0, 1 do
		deko("PloppZeichen", Vector3.new(2, 0.4, 7), CFrame.new(PX, 0.75, PZ) * CFrame.Angles(0, math.rad(45 + i * 90), 0), rgb(235, 160, 35))
	end
	for k = 0, 7 do
		local w = k * math.pi / 4 + 0.4
		if math.sin(w) > -0.8 then -- vorne am Weg frei lassen
			local x, z = PX + math.sin(w) * 15.5, PZ + math.cos(w) * 15.5
			for j = 0, (k * 3) % 5 + 1 do
				dekoScheibe("Muenze", 0.8, 3.6, x + (j % 2) * 0.3, 0.6 + j * 0.82, z, if j % 2 == 0 then T.Gold else rgb(240, 170, 40))
			end
		end
	end
end

local function portal(T, nr)
	local naechste = Config.Welten[nr + 1]
	local farbe = if naechste then naechste.Farbe else rgb(255, 205, 80)
	teil("PortalSockel", Vector3.new(24, 1, 24), CFrame.new(0, 0, PORTZ), T.Haupt)
	deko("PortalSockel", Vector3.new(21, 1.1, 21), CFrame.new(0, 0, PORTZ), WEISS, { Material = T.WegArt })
	for i = 0, 23 do
		local w = i * math.pi / 12
		local l = CFrame.new(0, 11, PORTZ + 3) * CFrame.Angles(0, 0, w) * CFrame.new(10.2, 0, 0)
		deko("PortalRing", Vector3.new(3, 2.6, 3), l, if i % 2 == 0 then WEISS else T.Gold)
	end
	for i, d in { 19, 15, 11, 7, 3 } do
		deko("PortalWirbel", Vector3.new(0.5 + i * 0.12, d, d), CFrame.new(0, 11, PORTZ + 3) * CFrame.Angles(0, math.rad(90), 0), farbe:Lerp(WEISS, (i - 1) * 0.17), { Shape = ZYL, Material = M.Neon, Transparency = 0.1 })
	end
	local licht = deko("Portal", Vector3.new(1, 1, 1), CFrame.new(0, 11, PORTZ + 1), farbe, { Transparency = 1 })
	leuchten(licht, farbe, 26, 1.4)
	funkeln(licht, farbe:Lerp(WEISS, 0.4), 14)
	for _, x in { -13.2, 13.2 } do -- zwei Säulen tragen das Schild
		teil("PortalSaeule", Vector3.new(3, 28, 3), CFrame.new(x, 14, PORTZ + 3), T.Haupt)
		deko("PortalKappe", Vector3.new(4, 1.4, 4), CFrame.new(x, 28.4, PORTZ + 3), T.Gold)
	end
	local f = tafel(Vector3.new(25, 6, 1), CFrame.new(0, 27, PORTZ + 3), T.Brett, T.Gold)
	schrift(f, if naechste then "NÄCHSTE WELT" else "ALLE WELTEN", 0.05, 0.06, 0.9, 0.36, rgb(255, 225, 110))
	schrift(f, if naechste then naechste.Name else "Du bist ganz oben!", 0.05, 0.42, 0.9, 0.52, WEISS)
end

-- BAUWERKE AUF DER LANDSCHAFT ------------------------------------------------------------------
-- Baut etwas so, dass y = 0 genau auf dem Boden an dieser Stelle liegt
local function auf(x, z, bau, ...)
	local alt = basis
	basis = alt * CFrame.new(0, Gelaende.hoehe(weltNr, x, z), 0)
	bau(x, z, ...)
	basis = alt
end
-- Alles, was in "bau" entsteht, kommt in ein eigenes Model
local function gruppe(name, bau)
	local alt = ordner
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = alt
	ordner = m
	local haupt = bau()
	ordner = alt
	if haupt then
		m.PrimaryPart = haupt
	end
end
local FENSTER = rgb(255, 222, 130)

-- Bäume weit draußen sind einfacher gebaut, damit das Spiel schnell bleibt
local function fernbaum(x, z, f)
	local h = 7 + rnd() * 6
	local w = rnd() * 3
	if weltNr == 3 then
		deko("Stamm", Vector3.new(1.8, 3, 1.8), CFrame.new(x, 1.2, z), rgb(120, 82, 66), { Material = M.Wood })
		for i = 0, 2 do
			local d = 9 - i * 2.8
			deko("Tanne", Vector3.new(d, 3.2, d), CFrame.new(x, 4.2 + i * 3, z) * CFrame.Angles(0, w + i * 0.4, 0), rgb(64, 140, 124):Lerp(WEISS, 0.2 + i * 0.24), { Material = M.LeafyGrass })
		end
	elseif weltNr == 4 then
		for i = 0, 1 do
			zacke("Kristall", 2.2, h * 1.5, CFrame.new(x + i * 2, h * 0.5, z) * CFrame.Angles(0, w, 0.22 - i * 0.5), f:Lerp(WEISS, i * 0.3), if i == 0 then { Material = M.Neon } else nil)
		end
	else
		local laub = if weltNr == 2 then rgb(64, 146, 60):Lerp(rgb(150, 205, 80), rnd() * 0.6) elseif rnd() < 0.5 then rgb(255, 158, 200) else rgb(112, 190, 88)
		teil("Stamm", Vector3.new(1.9, h + 2, 1.9), CFrame.new(x, h / 2, z), rgb(118, 82, 58), { Material = M.Wood })
		blockKrone(x, h, z, { { 0, 2, 0, 9.6, 5.4 }, { 3, 4.8, 1.4, 6, 4.6 }, { -3.4, 2.6, 3, 5.6, 4 } }, laub, M.LeafyGrass)
	end
end

-- Echter Laubbaum mit dichter Krone
local function baum(x, z, laub, stamm)
	local h = 8 + rnd() * 5
	local f = stamm or rgb(120, 82, 58)
	teil("Stamm", Vector3.new(2, h + 2, 2), CFrame.new(x, h / 2, z), f, { Material = M.Wood })
	for i = 0, 1 do
		keil("Wurzel", Vector3.new(1.1, 1.9, 1.7), CFrame.new(x, 0.8, z) * CFrame.Angles(0, i * 2.2, 0) * CFrame.new(0, 0, -1.8), f, { Material = M.Wood })
	end
	blockKrone(x, h, z, { { 0, 2.6, 0, 9, 5 }, { 4, 1, 1, 5.4, 4.2 }, { -3.6, 1.4, 2, 5.6, 4.4 }, { -0.6, 1, -4, 5.2, 4 }, { 0.8, 6.2, -0.6, 5.6, 3.6 } }, laub, M.LeafyGrass)
end
local function grasbueschel(x, z, f)
	for i = 0, 2 do
		local w = i * 2.1 + rnd()
		deko("Halm", Vector3.new(0.4, 2, 0.4), CFrame.new(x + math.sin(w) * 0.5, 0.8, z + math.cos(w) * 0.5) * CFrame.Angles(math.cos(w) * 0.4, w, -math.sin(w) * 0.4), f, { CastShadow = false })
	end
end
local function fels(x, z, f)
	local w = rnd() * 6
	for i, t in { { 0, 1.2, 0, 5.4, 4.4 }, { 3.4, 0.6, 1.2, 3.4, 2.8 }, { -2.8, 0.5, 2, 2.8, 2.2 } } do
		deko("Fels", Vector3.new(t[4], t[5], t[4] * 0.85), CFrame.new(x, 0, z) * CFrame.Angles(0, w, 0) * CFrame.new(t[1], t[2], t[3]) * CFrame.Angles(0.14, t[4], 0.1), f:Lerp(WEISS, (i - 1) * 0.07), { Material = M.Slate })
	end
end

-- Ein Haus mit Spitzdach, Tür, leuchtenden Fenstern und Schornstein
local function haus(x, z, grad, s)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	local b, t, h = 15, 13, 9
	teil("HausSockel", Vector3.new(b + 1.4, 2, t + 1.4), l * CFrame.new(0, 0.2, 0), s.Sockel, { Material = s.SockelArt or M.Cobblestone })
	teil("HausWand", Vector3.new(b, h, t), l * CFrame.new(0, h / 2 + 1, 0), s.Wand, { Material = s.WandArt })
	for _, x2 in { -1, 1 } do
		deko("DachRand", Vector3.new(1, 1, t + 4), l * CFrame.new(x2 * (b / 2 + 1.6), h + 1.2, 0), s.Rand)
		for _, z2 in { -1, 1 } do
			deko("HausEcke", Vector3.new(1.3, h, 1.3), l * CFrame.new(x2 * b / 2, h / 2 + 1, z2 * t / 2), s.Rand)
		end
		-- Fenster
		local f = l * CFrame.new(x2 * 4.7, 5.8, -t / 2 - 0.1)
		deko("FensterRahmen", Vector3.new(3.6, 3.9, 0.6), f, s.Rand)
		deko("Fenster", Vector3.new(2.7, 3, 0.8), f, FENSTER, { Material = M.Neon })
		deko("FensterKreuz", Vector3.new(0.35, 3, 0.95), f, s.Rand)
	end
	satteldach("HausDach", b + 4, 8, t + 3.6, l * CFrame.new(0, h + 5.4, 0), s.Dach, { Material = s.DachArt, CanCollide = true })
	satteldach("Giebel", b + 2.4, 7.2, t + 4, l * CFrame.new(0, h + 5, 0), s.Wand, { Material = s.WandArt })
	deko("First", Vector3.new(1.4, 1, t + 4.4), l * CFrame.new(0, h + 9.3, 0), s.Rand)
	deko("DachFenster", Vector3.new(2.8, 2.8, 0.6), l * CFrame.new(0, h + 4.2, -t / 2 - 2.1), s.Rand)
	deko("DachFenster", Vector3.new(2, 2, 0.8), l * CFrame.new(0, h + 4.2, -t / 2 - 2.1), FENSTER, { Material = M.Neon })
	deko("Tuer", Vector3.new(3.4, 6, 0.8), l * CFrame.new(0, 4, -t / 2 - 0.1), s.Tuer, { Material = M.WoodPlanks })
	deko("TuerRahmen", Vector3.new(4.6, 6.8, 0.6), l * CFrame.new(0, 4.3, -t / 2), s.Rand)
	deko("TuerStufe", Vector3.new(5, 0.8, 2.4), l * CFrame.new(0, 0.5, -t / 2 - 1.6), s.Sockel, { Material = s.SockelArt or M.Cobblestone })
	deko("Tuerknauf", Vector3.new(0.4, 0.5, 0.4), l * CFrame.new(1.1, 4, -t / 2 - 0.7), FENSTER)
	teil("Schornstein", Vector3.new(2.2, 6, 2.2), l * CFrame.new(5, h + 7, 2.6), s.Sockel, { Material = M.Brick })
	leuchten(deko("HausLicht", Vector3.new(1, 1, 1), l * CFrame.new(0, 5, -t / 2 - 3), FENSTER, { Transparency = 1 }), FENSTER, 18, 0.9)
	return l
end

-- Hängende Brücke von x1 nach x2 (bei z); mitte = wie weit sie durchhängt oder hochgeht
local function bruecke(x1, x2, z, mitte, brett, pfosten, art)
	local n = math.floor((x2 - x1) / 3.4)
	local y1 = Gelaende.hoehe(weltNr, x1, z) + 0.5
	local y2 = Gelaende.hoehe(weltNr, x2, z) + 0.5
	local function punkt(t)
		return Vector3.new(x1 + (x2 - x1) * t, y1 + (y2 - y1) * t + math.sin(t * math.pi) * mitte, z)
	end
	for i = 0, n - 1 do
		local a, b = punkt(i / n), punkt((i + 1) / n)
		local weg = (b - a).Unit -- (CFrame.lookAt rechnet in Lune falsch)
		local m = (a + b) / 2
		local l = CFrame.new(m.X, m.Y, m.Z) * CFrame.Angles(0, math.atan2(-weg.X, -weg.Z), 0) * CFrame.Angles(math.asin(weg.Y), 0, 0)
		teil("BrueckenBrett", Vector3.new(10, 0.9, (b - a).Magnitude + 0.15), l, if i % 2 == 0 then brett else brett:Lerp(WEISS, 0.14), { Material = art })
		for _, s in { -1, 1 } do
			if i % 4 == 0 then
				pfosten(l * CFrame.new(s * 4.8, 0, 0), i)
			end
			deko("Gelaender", Vector3.new(0.5, 0.5, (b - a).Magnitude + 0.3), l * CFrame.new(s * 4.8, 3.6, 0), brett:Lerp(WEISS, 0.3))
		end
	end
end

-- BONBON-LAND
local function lebkuchenhaus(x, z, grad, dach)
	local braun = rgb(196, 124, 70)
	local l = haus(x, z, grad, { Sockel = rgb(255, 205, 225), Wand = braun, WandArt = M.Sand, Dach = dach, DachArt = M.SmoothPlastic, Rand = WEISS, Tuer = rgb(150, 74, 48) })
	local bunt = THEMEN[1].Bunt
	for i = 0, 5 do -- Bonbons auf dem Dach und Zuckerguss an der Kante
		local s = if i % 2 == 0 then -1 else 1
		local hoch = (i // 2) % 2
		deko("DachBonbon", Vector3.new(1.6, 1, 1.6), l * CFrame.new(s * (7 - hoch * 3.6), 12.2 + hoch * 3, (i // 4) * 7 - 3.4 + hoch * 1.6) * CFrame.Angles(0, 0, math.rad(-40 * s)), bunt[i % 5 + 1], { Reflectance = 0.08 })
	end
	for i = -3, 3 do
		deko("Zuckerguss", Vector3.new(1.6, 1.4 + (i % 2) * 1.1, 0.8), l * CFrame.new(i * 2.2, 9.7 - (i % 2) * 0.5, -6.9), WEISS)
	end
	for _, s in { -1, 1 } do -- Zuckerstangen an der Tür
		for k = 0, 2 do
			deko("Zuckerstange", Vector3.new(0.9, 2.6, 0.9), l * CFrame.new(s * 3.1, 1.9 + k * 2.5, -8), if k % 2 == 0 then rgb(235, 50, 80) else WEISS)
		end
		deko("Zuckerkugel", Vector3.new(1.6, 1.6, 1.6), l * CFrame.new(s * 3.1, 9.3, -8), rgb(235, 50, 80))
	end
end
local function riesenrad(x, z, grad)
	local l = CFrame.new(x, 24, z) * CFrame.Angles(0, math.rad(grad), 0)
	local bunt = THEMEN[1].Bunt
	for _, s in { -1, 1 } do
		for _, k in { -1, 1 } do
			teil("RadStuetze", Vector3.new(1.6, 27, 1.6), l * CFrame.new(k * 5.2, -12, s * 4.4) * CFrame.Angles(0, 0, math.rad(k * 22)), WEISS, { Material = M.Metal })
		end
		deko("RadStrebe", Vector3.new(14, 1, 1), l * CFrame.new(0, -14, s * 4.4), WEISS)
	end
	teil("RadSockel", Vector3.new(32, 1.4, 16), l * CFrame.new(0, -23.8, 0), rgb(255, 130, 190), { Material = M.WoodPlanks })
	gruppe("Riesenrad", function()
		local nabe = deko("Nabe", Vector3.new(11, 4, 4), l * CFrame.Angles(0, math.rad(90), 0), rgb(255, 205, 65), { Shape = ZYL })
		for i = 0, 7 do
			local w = l * CFrame.Angles(0, 0, i * math.pi / 4)
			for _, s in { -2.6, 2.6 } do
				deko("Speiche", Vector3.new(0.7, 18, 0.7), w * CFrame.new(0, 9, s), WEISS)
				deko("Felge", Vector3.new(14.4, 1.1, 1), w * CFrame.Angles(0, 0, math.pi / 8) * CFrame.new(0, 16.9, s), bunt[i % 5 + 1])
			end
			kugel("RadLicht", 1.5, 0, 0, 0, rgb(255, 235, 150), { Material = M.Neon }).CFrame = basis * w * CFrame.new(0, 18.4, -3.3)
		end
		return nabe
	end)
	gruppe("Gondeln", function()
		for i = 0, 7 do
			local w = i * math.pi / 4
			local g = l * CFrame.new(-math.sin(w) * 18, math.cos(w) * 18 - 2.4, 0)
			deko("Gondel", Vector3.new(4.4, 3, 4.4), g, bunt[(i + 2) % 5 + 1])
			deko("GondelDach", Vector3.new(5, 0.7, 5), g * CFrame.new(0, 2.6, 0), WEISS)
		end
	end)
end

-- DSCHUNGEL
local function baumhaus(x, z, grad)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	local holz = { Material = M.WoodPlanks }
	teil("Stamm", Vector3.new(7, 34, 7), l * CFrame.new(0, 16, 0), rgb(118, 80, 54), { Material = M.Wood })
	for i = 0, 3 do
		keil("Wurzel", Vector3.new(3.6, 7, 6), l * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 3, -6.2), rgb(108, 72, 50), { Material = M.Wood })
	end
	teil("Plattform", Vector3.new(26, 1.2, 26), l * CFrame.new(0, 14, 0), rgb(184, 130, 78), holz)
	for i = 0, 11 do
		local p = l * CFrame.Angles(0, (i // 3) * math.pi / 2, 0) * CFrame.new((i % 3 - 1) * 8.4, 16, 12.6)
		deko("Gelaender", Vector3.new(0.7, 3.6, 0.7), p, rgb(150, 102, 62), holz)
		deko("Gelaender", Vector3.new(8.5, 0.6, 0.6), p * CFrame.new(0, 1.6, 0), rgb(214, 180, 120))
	end
	for _, s in { -1, 1 } do
		teil("HausWand", Vector3.new(1, 8, 14), l * CFrame.new(s * 7, 18.6, 0), rgb(205, 152, 92), holz)
		deko("Fenster", Vector3.new(1.3, 3, 4), l * CFrame.new(s * 7, 19, -3.6), FENSTER, { Material = M.Neon })
		teil("HausWand", Vector3.new(5, 8, 1), l * CFrame.new(s * 4.9, 18.6, -7), rgb(214, 162, 100), holz)
	end
	satteldach("HausDach", 20, 6.4, 18, l * CFrame.new(0, 25.8, 0), rgb(150, 170, 70), { Material = M.LeafyGrass })
	teil("HausWand", Vector3.new(14, 8, 1), l * CFrame.new(0, 18.6, 7), rgb(205, 152, 92), holz)
	for i = 0, 13 do -- Treppe außen herum
		local p = l * CFrame.new(-12 + i * 1.7, 0.6 + i * 1.02, -15.2)
		teil("Stufe", Vector3.new(2, 0.9, 5), p, rgb(196, 142, 88), holz)
	end
	for i = 0, 5 do
		local w = i * 1.05
		local d = if i == 0 then 26 else 18
		local weit = if i == 0 then 0 else 10
		deko("Laub", Vector3.new(d * 0.86, d * 0.45, d * 0.86), l * CFrame.new(math.sin(w) * weit, 35 + (i % 2) * 4, math.cos(w) * weit) * CFrame.Angles(0, i * 0.4, 0), rgb(66, 150, 58):Lerp(rgb(150, 205, 80), i * 0.09), { Material = M.LeafyGrass })
	end
	for _, s in { -1, 1 } do
		leuchten(deko("Laterne", Vector3.new(1.4, 1.8, 1.4), l * CFrame.new(s * 3.4, 15.6, -11), rgb(255, 190, 90), { Material = M.Neon }), rgb(255, 180, 90), 18, 1)
	end
end
local function grosserTempel(x, z, grad)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	local hell, dunkel = rgb(206, 186, 140), rgb(184, 162, 118)
	for i = 0, 4 do
		local b = 46 - i * 7.4
		teil("Tempel", Vector3.new(b, 4.2, b), l * CFrame.new(0, 2 + i * 4, 0), if i % 2 == 0 then hell else dunkel, { Material = M.Cobblestone })
		deko("TempelMoos", Vector3.new(b + 0.5, 0.6, b + 0.5), l * CFrame.new(0, 3.9 + i * 4, 0), rgb(96, 158, 66), { Material = M.LeafyGrass })
		for _, s in { -1, 1 } do
			deko("Ranke", Vector3.new(2.4, 4, 0.7), l * CFrame.new(s * (b / 2 - 4), 2.4 + i * 4, -b / 2 - 0.3), rgb(70, 145, 58), { Material = M.LeafyGrass })
		end
	end
	for i = 0, 19 do
		teil("TempelTreppe", Vector3.new(9, 1.02, 1.6), l * CFrame.new(0, 0.5 + i, -28.5 + i * 0.88), rgb(222, 204, 160), { Material = M.Cobblestone })
	end
	for _, s in { -1, 1 } do -- Säulen und Dach ganz oben
		for _, k in { -1, 1 } do
			teil("TempelSaeule", Vector3.new(2, 10.2, 2), l * CFrame.new(s * 5.4, 25, k * 5.4), hell, { Material = M.Cobblestone })
		end
		teil("Fackelstein", Vector3.new(3, 8, 3), l * CFrame.new(s * 8, 4, -27), dunkel, { Material = M.Cobblestone })
		local feuer = deko("Fackel", Vector3.new(1.8, 2.8, 1.8), l * CFrame.new(s * 8, 9.4, -27) * CFrame.Angles(0, 0.78, 0), rgb(255, 150, 40), { Material = M.Neon })
		leuchten(feuer, rgb(255, 150, 60), 24, 1.6)
		funkeln(feuer, rgb(255, 170, 70), 8)
	end
	teil("TempelDach", Vector3.new(16, 2, 16), l * CFrame.new(0, 30.6, 0), dunkel, { Material = M.Cobblestone })
	teil("TempelDach", Vector3.new(11, 2, 11), l * CFrame.new(0, 32.4, 0), hell, { Material = M.Cobblestone })
	local ei = oval("GoldEi", Vector3.new(5, 6.6, 5), l * CFrame.new(0, 25, 0), rgb(255, 205, 65), { Reflectance = 0.25, Material = M.Metal })
	leuchten(ei, rgb(255, 210, 90), 22, 1.6)
	funkeln(ei, rgb(255, 225, 120), 8)
end
local function totem(x, z)
	local gesicht = { rgb(235, 90, 70), rgb(255, 190, 60), rgb(70, 170, 190) }
	for i, f in gesicht do
		local y = 3 + (i - 1) * 5.6
		teil("Totem", Vector3.new(6.4, 5.4, 6.4), CFrame.new(x, y, z), rgb(150, 100, 62), { Material = M.Wood })
		deko("TotemMund", Vector3.new(0.5, 1.2, 4), CFrame.new(x + 3.2, y - 1.5, z), WEISS)
		for _, s in { -1, 1 } do
			deko("TotemAuge", Vector3.new(0.6, 1.7, 1.6), CFrame.new(x + 3.2, y + 0.8, z + s * 1.6), WEISS)
			deko("TotemAuge", Vector3.new(0.7, 0.9, 0.8), CFrame.new(x + 3.3, y + 0.6, z + s * 1.4), rgb(40, 30, 40))
			deko("TotemOhr", Vector3.new(1.8, 2.6, 2), CFrame.new(x, y + 1, z + s * 4.1), f)
		end
		deko("TotemNase", Vector3.new(1.4, 1.2, 1.1), CFrame.new(x + 3.6, y - 0.4, z), f)
	end
	for i = -2, 2 do
		deko("TotemFeder", Vector3.new(0.7, 5, 1.3), CFrame.new(x, 18.9 - math.abs(i) * 0.7, z + i * 1.5) * CFrame.Angles(i * 0.2, 0, 0), gesicht[(i + 2) % 3 + 1])
	end
end
local function grosserWasserfall()
	local x = Gelaende.fluss(-74)
	local stein = rgb(128, 122, 112)
	teil("Felswand", Vector3.new(44, 46, 14), CFrame.new(x, 12, -81), stein, { Material = M.Slate })
	deko("FelsGras", Vector3.new(45, 2, 15), CFrame.new(x, 35.4, -81), rgb(96, 176, 62), { Material = M.Grass })
	for i = -3, 3 do
		deko("Wasserfall", Vector3.new(3.3, 39, 1.4), CFrame.new(x + i * 3, 16.4, -73 + (i % 2) * 0.5), if i % 2 == 0 then rgb(120, 205, 240) else rgb(190, 235, 250), { CastShadow = false, Transparency = 0.15, Material = M.Glass })
	end
	for i = 0, 5 do
		local k = deko("Gischt", Vector3.new(3.4, 3.4, 3.4), CFrame.new(x + (i - 2.5) * 3.6, -1, -70) * CFrame.Angles(0.4, i, 0.3), WEISS, { CastShadow = false, Transparency = 0.25 })
		funkeln(k, WEISS, 5)
	end
	for _, s in { -1, 1 } do
		for i = 0, 3 do -- gestufte Felsblöcke links und rechts
			teil("Fels", Vector3.new(11 - i, 16 + i * 8, 11), CFrame.new(x + s * (24 - i * 3.4), 3 + i * 4, -71 - i * 2.6) * CFrame.Angles(0, s * 0.12 * i, 0), stein:Lerp(WEISS, i * 0.05), { Material = M.Slate })
		end
	end
end

-- EIS-WELT
local function holzhuette(x, z, grad)
	local l = haus(x, z, grad, { Sockel = rgb(150, 156, 172), Wand = rgb(150, 98, 62), WandArt = M.WoodPlanks, Dach = rgb(246, 250, 255), DachArt = M.Snow, Rand = rgb(108, 70, 48), Tuer = rgb(190, 60, 60) })
	deko("SchneeHaube", Vector3.new(3, 1, 3), l * CFrame.new(5, 19.3, 2.6), WEISS, { Material = M.Snow })
	for i = -3, 3 do
		deko("Zapfen", Vector3.new(0.5, 2.4 + (i % 2), 0.5), l * CFrame.new(i * 2.1, 9.8 - (i % 2) * 0.5, -8.1), rgb(185, 230, 255), { Transparency = 0.15, CastShadow = false })
	end
end
local function eisschloss(x, z, grad)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	local eis, hell, blau = rgb(150, 205, 245), rgb(214, 238, 255), rgb(66, 120, 220)
	local function turm(tx, tz, h, d)
		local p = l * CFrame.new(tx, 0, tz)
		teil("SchlossTurm", Vector3.new(d, h, d), p * CFrame.new(0, h / 2, 0), eis, { Material = M.Ice })
		deko("TurmRing", Vector3.new(d + 1.6, 1.6, d + 1.6), p * CFrame.new(0, h - 1, 0), hell)
		deko("TurmRing", Vector3.new(d + 0.9, 1.2, d + 0.9), p * CFrame.new(0, h * 0.45, 0), hell)
		for i = 0, 4 do -- spitzes Dach aus immer kleineren Platten
			local w = (d + 1.4) * (1 - i * 0.2)
			deko("TurmDach", Vector3.new(w, d * 0.3, w), p * CFrame.new(0, h + d * (0.1 + i * 0.28), 0), blau:Lerp(WEISS, i * 0.07))
		end
		deko("TurmSpitze", Vector3.new(d * 0.16, d * 0.4, d * 0.16), p * CFrame.new(0, h + d * 1.5, 0), rgb(255, 215, 95), { Reflectance = 0.15 })
		deko("FensterRahmen", Vector3.new(d * 0.36, d * 0.6, 0.6), p * CFrame.new(0, h * 0.72, -d / 2), hell)
		deko("Fenster", Vector3.new(d * 0.24, d * 0.46, 0.8), p * CFrame.new(0, h * 0.72, -d / 2), FENSTER, { Material = M.Neon })
	end
	teil("SchlossMauer", Vector3.new(34, 14, 24), l * CFrame.new(0, 7, 4), eis, { Material = M.Ice })
	deko("SchlossSims", Vector3.new(35.4, 1.6, 25.4), l * CFrame.new(0, 14, 4), hell)
	teil("SchlossHalle", Vector3.new(18, 12, 14), l * CFrame.new(0, 20, 5), rgb(168, 214, 248), { Material = M.Ice })
	deko("SchlossSims", Vector3.new(19.4, 1.4, 15.4), l * CFrame.new(0, 26, 5), hell)
	for i = -4, 4 do
		deko("Zinne", Vector3.new(2.2, 2.4, 2), l * CFrame.new(i * 3.9, 15.8, -7.6), hell)
	end
	turm(-18, -8, 24, 9)
	turm(18, -8, 24, 9)
	turm(-18, 16, 28, 9)
	turm(18, 16, 28, 9)
	turm(0, 6, 38, 10)
	deko("TorRahmen", Vector3.new(10, 11, 1.4), l * CFrame.new(0, 5.4, -8.2), hell)
	deko("TorRahmen", Vector3.new(7, 2, 1.4), l * CFrame.new(0, 11.8, -8.2), hell)
	deko("Tor", Vector3.new(7.4, 9, 1.8), l * CFrame.new(0, 4.6, -8.2), rgb(44, 78, 160))
	for i = -1, 1 do
		deko("TorGitter", Vector3.new(0.4, 9, 2), l * CFrame.new(i * 2, 4.6, -8.2), rgb(255, 215, 95), { Material = M.Metal })
	end
	for _, s in { -1, 1 } do
		deko("Fenster", Vector3.new(2.4, 4.4, 0.9), l * CFrame.new(s * 9.6, 8, -8.1), FENSTER, { Material = M.Neon })
		leuchten(deko("Eislampe", Vector3.new(1.7, 3, 1.7), l * CFrame.new(s * 7, 2, -12), rgb(150, 225, 255), { Material = M.Neon }), rgb(140, 215, 255), 22, 1.2)
	end
end
local function schlitten(x, z, grad, f)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	for _, s in { -1, 1 } do
		deko("Kufe", Vector3.new(0.5, 0.5, 10), l * CFrame.new(s * 2, 0.3, 0), rgb(255, 205, 80), { Material = M.Metal })
		deko("Kufe", Vector3.new(0.5, 3, 0.5), l * CFrame.new(s * 2, 1.4, -5) * CFrame.Angles(-0.4, 0, 0), rgb(255, 205, 80), { Material = M.Metal })
	end
	deko("Schlitten", Vector3.new(5, 1.2, 8), l * CFrame.new(0, 1.6, 0.3), f, { Material = M.WoodPlanks })
	deko("Schlitten", Vector3.new(5, 3.4, 1), l * CFrame.new(0, 3.2, 4) * CFrame.Angles(0.2, 0, 0), f, { Material = M.WoodPlanks })
	for i, b in { rgb(95, 195, 255), rgb(255, 205, 65), rgb(170, 115, 250) } do
		local p = l * CFrame.new((i - 2) * 1.5, 3.1, 1.4 - i % 2 * 2)
		deko("Geschenk", Vector3.new(2, 2, 2), p, b)
		deko("GeschenkBand", Vector3.new(0.5, 2.1, 2.1), p, WEISS)
	end
end

-- GALAXIE
local function raumstation(x, z, grad)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	local grau, neon = rgb(206, 210, 230), rgb(90, 230, 255)
	for _, k in { { 0, 0, 24 }, { -23, 9, 16 }, { 22, 12, 16 } } do
		local p, d = l * CFrame.new(k[1], 0, k[2]), k[3]
		teil("StationSockel", Vector3.new(d + 1, 4, d + 1), p * CFrame.new(0, 1.4, 0), grau, { Material = M.Metal })
		deko("StationLicht", Vector3.new(d + 1.3, 0.7, d + 1.3), p * CFrame.new(0, 2.4, 0), neon, { Material = M.Neon })
		for i, w in { { d * 0.92, d * 0.32 }, { d * 0.66, d * 0.16 } } do -- eckige Glaskuppel
			local y = 3.4 + (if i == 1 then d * 0.16 else d * 0.4)
			teil("StationKuppel", Vector3.new(w[1], w[2], w[1]), p * CFrame.new(0, y, 0), rgb(190, 232, 255), { Material = M.Glass, Transparency = 0.5 })
			deko("Strebe", Vector3.new(w[1] + 0.5, 0.7, w[1] + 0.5), p * CFrame.new(0, y + w[2] / 2, 0), grau, { Material = M.Metal, Transparency = if i == 1 then 0.35 else 0 })
			for _, a in { -1, 1 } do
				for _, b in { -1, 1 } do
					deko("Strebe", Vector3.new(0.8, w[2], 0.8), p * CFrame.new(a * w[1] / 2, y, b * w[1] / 2), grau)
				end
			end
		end
		deko("StationPflanze", Vector3.new(d * 0.36, d * 0.24, d * 0.36), p * CFrame.new(0, 3.4 + d * 0.12, 0), rgb(90, 205, 120), { Material = M.LeafyGrass })
	end
	for _, s in { -1, 1 } do
		deko("StationGang", Vector3.new(12, 5.4, 5.4), l * CFrame.new(s * 15, 4, 7) * CFrame.Angles(0, math.rad(-22 * s), 0), rgb(240, 242, 255), { Material = M.Metal })
	end
	deko("Schleuse", Vector3.new(8, 8, 3), l * CFrame.new(0, 4.4, -13), rgb(240, 242, 255))
	deko("Schleuse", Vector3.new(5.6, 6.4, 3.4), l * CFrame.new(0, 3.8, -13), rgb(255, 150, 60), { Material = M.DiamondPlate })
	local m = l * CFrame.new(12, 0, -16) -- Satellitenschüssel
	teil("Mast", Vector3.new(1.2, 12, 1.2), m * CFrame.new(0, 6, 0), grau, { Material = M.Metal })
	local s = l * CFrame.new(12, 13, -16) * CFrame.Angles(math.rad(40), 0, 0)
	deko("Schuessel", Vector3.new(9.4, 1, 9.4), s, rgb(240, 242, 255))
	deko("Schuessel", Vector3.new(7, 1, 7), s * CFrame.new(0, 0.4, 0), rgb(150, 156, 190))
	deko("SchuesselStab", Vector3.new(0.4, 5, 0.4), s * CFrame.new(0, 3, 0), grau)
	deko("SchuesselLicht", Vector3.new(1.1, 1.1, 1.1), s * CFrame.new(0, 5.6, 0), rgb(255, 90, 120), { Material = M.Neon })
end
local function startturm(x, z)
	local rot = rgb(235, 80, 80)
	for _, a in { -2.6, 2.6 } do
		for _, b in { -2.6, 2.6 } do
			teil("Startturm", Vector3.new(0.9, 32, 0.9), CFrame.new(x + a, 16, z + b), rot, { Material = M.Metal })
		end
	end
	for i = 0, 7 do
		deko("TurmStrebe", Vector3.new(6, 0.6, 6), CFrame.new(x, 1 + i * 4.3, z), if i % 2 == 0 then rot else WEISS, { Material = M.DiamondPlate })
	end
	for _, y in { 12, 22 } do
		deko("TurmArm", Vector3.new(11, 1.4, 6), CFrame.new(x - 5.5, y, z), rgb(255, 205, 80), { Material = M.Metal })
	end
	leuchten(deko("TurmLicht", Vector3.new(2, 2, 2), CFrame.new(x, 32.2, z), rgb(255, 80, 100), { Material = M.Neon }), rgb(255, 80, 100), 26, 1.5)
end
local function riesenkristalle(x, z)
	for i = 0, 12 do
		local w = i * 2.4
		local weit = if i == 0 then 0 else 6 + i * 1.25
		local h = if i == 0 then 42 else 12 + ((i * 7) % 5) * 4
		local f = THEMEN[4].Bunt[i % 5 + 1]
		local l = CFrame.new(x + math.sin(w) * weit, h * 0.34, z + math.cos(w) * weit) * CFrame.Angles(math.cos(w) * (if i == 0 then 0 else 0.3), w, -math.sin(w) * (if i == 0 then 0 else 0.3))
		-- Zwei gedrehte Quader sehen zusammen wie ein geschliffener Kristall aus
		local d = h * 0.17
		for k = 0, 1 do
			local p = teil("Riesenkristall", Vector3.new(d, h * 0.8, d), l * CFrame.Angles(0, k * math.pi / 4, 0), f:Lerp(WEISS, k * 0.2), { Material = M.Glass, Transparency = 0.12, Reflectance = 0.1 })
			if k == 0 and i % 3 == 0 then
				leuchten(p, f, 30, 1.6)
				funkeln(p, f:Lerp(WEISS, 0.4), 4)
			end
		end
		deko("Kristallspitze", Vector3.new(d * 0.72, d * 1.3, d * 0.72), l * CFrame.new(0, h * 0.44, 0) * CFrame.Angles(0, 0.4, 0), f:Lerp(WEISS, 0.35), { Material = M.Neon })
	end
end

-- Die Tafel mit den 10 besten Spielern; die Namen trägt das Spiel ein
local function bestenliste(T)
	local l = CFrame.new(31, 0, 60) * CFrame.Angles(0, math.rad(140), 0)
	for _, s in { -1, 1 } do
		teil("TafelPfosten", Vector3.new(1.6, 18, 1.6), l * CFrame.new(s * 8, 9, 0.6), WEISS)
		deko("TafelWuerfel", Vector3.new(2.4, 2.4, 2.4), l * CFrame.new(s * 8, 19, 0.6), T.Gold, { Reflectance = 0.1 })
	end
	local f = tafel(Vector3.new(15, 15, 1), l * CFrame.new(0, 10.4, 0), rgb(52, 32, 84), T.Gold)
	f.Parent.Name = "Bestenliste"
	schrift(f, "BESTE SPIELER", 0.04, 0.02, 0.92, 0.13, rgb(255, 220, 90))
	for i = 1, 10 do
		local farbe = ({ rgb(255, 215, 80), rgb(215, 225, 240), rgb(235, 165, 105) })[i] or WEISS
		schrift(f, if i == 1 then "Noch niemand" else "", 0.05, 0.08 + i * 0.08, 0.9, 0.075, farbe)
	end
end

-- Große Blockberge hinten: unten breit, nach oben kleiner und gedreht, oben eine Kappe
local BERG = {
	{ rgb(236, 150, 190), rgb(250, 186, 214), rgb(255, 246, 250), M.Slate, M.SmoothPlastic, 1 },
	{ rgb(112, 106, 98), rgb(136, 130, 118), rgb(92, 168, 62), M.Slate, M.Grass, 0.9 },
	{ rgb(118, 168, 222), rgb(160, 204, 242), WEISS, M.Slate, M.Snow, 1.25 },
	{ rgb(66, 46, 116), rgb(92, 66, 152), rgb(90, 230, 255), M.Basalt, M.Neon, 0.85 },
}
local SAEULEN = { -- x, z, Breite, Höhe (Anteil), Kappe?
	{ 0, 0, 0.5, 1, true }, { -0.36, -0.06, 0.42, 0.7, true }, { 0.37, -0.02, 0.4, 0.82, true }, { 0.12, -0.34, 0.46, 0.48 }, { -0.22, -0.42, 0.4, 0.3 }, { 0.5, -0.34, 0.34, 0.34 },
}
local function berge(nr)
	local b = BERG[nr]
	for i = 0, 18 do
		local hinten = i < 10
		local w = if hinten then math.rad(84 + i * 21.4) else math.rad(96 + (i - 10) * 21.2)
		local r = if not hinten then 226 elseif nr == 4 then 238 else 262
		local x, z = math.sin(w) * r, math.cos(w) * r
		local frei = hinten or not (nr == 2 and math.abs(x - 158) < 50)
		for _, p in Gelaende.Plaetze[nr] do
			frei = frei and (hinten or math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2) > p.R + 26)
		end
		if frei then
			local h = (if hinten then 54 + ((i * 7) % 5) * 11 else 20 + ((i * 3) % 4) * 6) * b[6]
			local d = if hinten then 96 else 42
			local l = CFrame.new(x, -40, z) * CFrame.Angles(0, w + ((i * 5) % 7 - 3) * 0.1, 0) -- reicht bis tief ins Wasser
			for k, s in SAEULEN do -- viele verschieden hohe Säulen ergeben einen Berg
				if hinten or k <= 3 then
					local hoch = h * s[4] * (0.9 + ((i * 3 + k * 5) % 5) * 0.05) + 40
					local p = l * CFrame.new(s[1] * d * (if i % 2 == 0 then 1 else -1), 0, s[2] * d) * CFrame.Angles(0, ((i + k * 2) % 5 - 2) * 0.1, 0)
					local farbe = b[1]:Lerp(b[2], (k % 3) * 0.4)
					local breit = d * s[3]
					if k >= 4 then -- vorne schräge Felsen, die zum Gipfel hochführen
						keil("Berg", Vector3.new(breit, hoch, breit * 1.3), p * CFrame.new(0, hoch / 2, -breit * 0.15), farbe, { Material = b[4], CanCollide = true })
					else
						teil("Berg", Vector3.new(breit, hoch, breit), p * CFrame.new(0, hoch / 2, 0), farbe, { Material = b[4] })
						if nr == 4 then -- Galaxie: flache Gipfel mit Leuchtkante
							deko("BergKappe", Vector3.new(breit + 1, 1.2, breit + 1), p * CFrame.new(0, hoch, 0), b[3], { Material = b[5] })
						else -- schräger Hang aus Schnee, Zucker oder Gras
							local dach = h * (if hinten then 0.24 else 0.3)
							keil("BergKappe", Vector3.new(breit + 1, dach, breit + 1), p * CFrame.new(0, hoch + dach / 2, 0), b[3], { Material = b[5] })
						end
					end
				end
			end
		end
	end
end

-- Eine Figur wie ein klassischer Roblox-Avatar, aber mit Kleidung aus eigenen Blöcken.
-- Sie ist nur Deko. Die Teile mit "Wink" und "Kopf" im Namen bewegt später das Effekte-Script.
local function person(x, z, grad, s)
	local l = CFrame.new(x, s.Hoch or 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	gruppe("Figur", function()
		local function t(name, a, b, c, px, py, pz, farbe, art)
			return deko(name, Vector3.new(a, b, c), l * CFrame.new(px, py, pz), farbe, if art then { Material = art } else nil)
		end
		local rumpf = t("Rumpf", 2, 2, 1, 0, 3, 0, s.Shirt)
		t("Jacke", 0.75, 2.05, 1.16, -0.68, 3, 0, s.Jacke, M.Fabric)
		t("Jacke", 0.75, 2.05, 1.16, 0.68, 3, 0, s.Jacke, M.Fabric)
		t("Guertel", 2.06, 0.3, 1.1, 0, 2.1, 0, rgb(60, 44, 40))
		for _, k in { -1, 1 } do
			t("Bein", 0.96, 2, 1, k * 0.5, 1, 0, s.Hose)
			t("Schuh", 1.04, 0.5, 1.3, k * 0.5, 0.25, -0.12, s.Schuh or WEISS)
			local arm = if k == 1 then "Wink" else ""
			t(arm .. "Arm", 0.96, 2, 1, k * 1.5, 3, 0, s.Haut)
			t(arm .. "Aermel", 1.08, 1.2, 1.12, k * 1.5, 3.45, 0, s.Jacke, M.Fabric)
			t("KopfAuge", 0.2, 0.34, 0.06, k * 0.28, 4.75, -0.63, rgb(30, 28, 36))
			t("KopfAuge", 0.08, 0.1, 0.08, k * 0.28 - 0.04, 4.84, -0.64, WEISS)
		end
		t("Kopf", 1.24, 1.2, 1.24, 0, 4.62, 0, s.Haut)
		t("KopfMund", 0.4, 0.1, 0.06, 0, 4.3, -0.63, rgb(110, 50, 50)) -- lächelt
		t("KopfMund", 0.1, 0.12, 0.06, -0.25, 4.38, -0.63, rgb(110, 50, 50))
		t("KopfMund", 0.1, 0.12, 0.06, 0.25, 4.38, -0.63, rgb(110, 50, 50))
		t("KopfHaar", 1.36, 0.42, 1.36, 0, 5.2, 0.04, s.Haar)
		t("KopfHaar", 1.36, 0.95, 0.3, 0, 4.7, 0.56, s.Haar)
		if s.Hut == "kappe" then
			t("KopfHut", 1.44, 0.5, 1.44, 0, 5.42, 0.02, s.Jacke)
			t("KopfHut", 1.3, 0.14, 0.8, 0, 5.24, -1, s.Jacke)
		elseif s.Hut == "muetze" then
			t("KopfHut", 1.44, 0.6, 1.44, 0, 5.3, 0.02, s.Jacke, M.Fabric)
			t("KopfHut", 0.5, 0.5, 0.5, 0, 5.85, 0.02, WEISS, M.Fabric)
		elseif s.Hut == "helm" then
			t("KopfHelm", 1.9, 1.9, 1.9, 0, 4.75, 0, rgb(190, 232, 255), M.Glass).Transparency = 0.6
			t("Rucksack", 1.5, 1.6, 0.8, 0, 3.1, 0.9, WEISS)
		elseif s.Hut == "strohhut" then
			t("KopfHut", 2.5, 0.16, 2.5, 0, 5.3, 0, rgb(235, 205, 130), M.Fabric)
			t("KopfHut", 1.4, 0.6, 1.4, 0, 5.66, 0, rgb(235, 205, 130), M.Fabric)
		end
		if s.Schuerze then
			t("Schuerze", 1.3, 2.3, 0.2, 0, 2.6, -0.62, WEISS, M.Fabric)
		end
		return rumpf
	end)
end

-- Bänke, Zäune, Kisten, ein Tisch mit Stühlen und ein Wegweiser. Alles ohne Hindernis neben den Wegen.
local function moebel(T)
	local holz, metall = rgb(178, 122, 74), { Material = M.Metal }
	local planke = { Material = M.WoodPlanks }
	for _, b in { { -24, 20, 90 }, { 24, 20, -90 }, { 23, 102, 200 } } do
		local l = CFrame.new(b[1], 0, b[2]) * CFrame.Angles(0, math.rad(b[3]), 0)
		deko("Bank", Vector3.new(7, 0.5, 2.4), l * CFrame.new(0, 2, 0), holz, planke)
		deko("Bank", Vector3.new(7, 2, 0.5), l * CFrame.new(0, 3.2, 1.1), holz, planke)
		for _, s in { -2.8, 2.8 } do
			deko("BankBein", Vector3.new(0.6, 2, 2.2), l * CFrame.new(s, 1, 0), rgb(60, 60, 74), metall)
		end
	end
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			deko("ZaunPfosten", Vector3.new(0.9, 3.4, 0.9), CFrame.new(s * 18, 1.7, 5 + i * 5.6), WEISS)
		end
		for k = 0, 1 do
			deko("ZaunLatte", Vector3.new(0.4, 0.7, 17.4), CFrame.new(s * 18, 1.3 + k * 1.3, 13.4), T.Haupt)
		end
	end
	for _, k in { { -46, 1.8, 61, 3.6, 0.2 }, { -50, 1.8, 62, 3.6, -0.1 }, { -48, 5, 61.6, 2.8, 0.4 } } do
		local l = CFrame.new(k[1], k[2], k[3]) * CFrame.Angles(0, k[5], 0)
		deko("Kiste", Vector3.new(k[4], k[4], k[4]), l, holz, planke)
		deko("KistenRand", Vector3.new(k[4] + 0.2, 0.5, k[4] + 0.2), l * CFrame.new(0, k[4] / 2 - 0.25, 0), holz:Lerp(WEISS, 0.25))
		deko("KistenRand", Vector3.new(k[4] + 0.2, 0.5, k[4] + 0.2), l * CFrame.new(0, 0.25 - k[4] / 2, 0), holz:Lerp(WEISS, 0.25))
	end
	local t = CFrame.new(-26, 0, 64)
	deko("Tisch", Vector3.new(5, 0.5, 5), t * CFrame.new(0, 3, 0), WEISS, planke)
	deko("TischBein", Vector3.new(0.8, 3, 0.8), t * CFrame.new(0, 1.5, 0), rgb(60, 60, 74), metall)
	deko("Schirm", Vector3.new(0.4, 6, 0.4), t * CFrame.new(0, 6, 0), WEISS)
	for i, d in { 9, 6, 3 } do
		deko("Schirm", Vector3.new(d, 0.7, d), t * CFrame.new(0, 8.4 + i * 0.65, 0), if i % 2 == 1 then T.Haupt else WEISS, { Material = M.Fabric })
	end
	for _, s in { -1, 1 } do
		local l = t * CFrame.new(s * 4.2, 0, 0)
		deko("Stuhl", Vector3.new(2, 0.4, 2), l * CFrame.new(0, 1.8, 0), T.Haupt)
		deko("Stuhl", Vector3.new(0.4, 2.4, 2), l * CFrame.new(s * 0.9, 3, 0), T.Haupt)
		deko("StuhlBein", Vector3.new(1.5, 1.7, 1.5), l * CFrame.new(0, 0.85, 0), rgb(60, 60, 74), metall)
	end
	-- Wegweiser: schaut zum Start
	local w = CFrame.new(-12.5, 0, 50.5) * CFrame.Angles(0, math.pi, 0)
	deko("Wegweiser", Vector3.new(0.9, 9, 0.9), w * CFrame.new(0, 4.5, 0.6), holz, { Material = M.Wood })
	for i, t2 in { "< LADEN", "ARENA", "PLOPP >" } do
		local brett = deko("WegweiserBrett", Vector3.new(6.4, 1.7, 0.5), w * CFrame.new(({ 0.9, 0, -0.9 })[i], 8.4 - (i - 1) * 2, 0), ({ T.Haupt, T.Brett, rgb(225, 150, 30) })[i])
		local flaeche = Instance.new("SurfaceGui")
		flaeche.Name = "Tafel"
		flaeche.Face = Enum.NormalId.Front
		flaeche.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		flaeche.PixelsPerStud = 40
		flaeche.LightInfluence = 0
		flaeche.Parent = brett
		schrift(flaeche, t2, 0.06, 0.1, 0.88, 0.8, WEISS)
	end
end

local HAUT = { rgb(255, 205, 150), rgb(150, 98, 66), rgb(234, 184, 146), rgb(98, 62, 44) }
-- Je Welt ein Verkäufer und drei Besucher in passender Kleidung
local function leute(T, nr)
	local hut = ({ "kappe", "strohhut", "muetze", "helm" })[nr]
	deko("Podest", Vector3.new(4, 2, 5), CFrame.new(LX + 0.4, 1.4, LZ), rgb(178, 122, 74), { Material = M.WoodPlanks })
	person(LX + 0.8, LZ, -90, { Hoch = 2.4, Haut = HAUT[nr], Shirt = WEISS, Jacke = T.Brett, Hose = rgb(60, 62, 84), Haar = rgb(74, 48, 36), Hut = hut, Schuerze = nr ~= 4 })
	for i, o in { { -25, 52, 200 }, { 25, 28, 110 }, { 21, 97, 20 } } do
		person(o[1], o[2], o[3], {
			Haut = HAUT[(nr + i) % 4 + 1], Shirt = WEISS, Jacke = T.Bunt[(nr + i) % 4 + 1]:Lerp(rgb(40, 30, 60), 0.12), Hose = ({ rgb(60, 92, 160), rgb(74, 70, 84), rgb(150, 110, 70) })[i],
			Haar = ({ rgb(80, 50, 34), rgb(40, 34, 38), rgb(226, 170, 80) })[i], Hut = if nr >= 3 or i == 1 then hut elseif i == 2 then "muetze" else nil,
		})
	end
end

local DRAUSSEN = {
	function()
		auf(-166, 64, lebkuchenhaus, 215, rgb(255, 120, 175))
		auf(-136, 92, lebkuchenhaus, 185, rgb(120, 205, 255))
		auf(-168, 96, lebkuchenhaus, 260, rgb(150, 225, 160))
		auf(138, -100, riesenrad, 126)
		bruecke(117, 183, 50, 7, rgb(255, 205, 150), function(l, i)
			for k = 0, 2 do
				local p = l * CFrame.new(0, 1 + k * 1.3, 0)
				deko("Zuckerstange", Vector3.new(0.9, 1.35, 0.9), p, if (k + i // 2) % 2 == 0 then rgb(235, 50, 80) else WEISS)
			end
			deko("Zuckerkugel", Vector3.new(1.4, 1.4, 1.4), l * CFrame.new(0, 4.9, 0), THEMEN[1].Bunt[i % 5 + 1])
		end, M.WoodPlanks)
		auf(197, 64, wattebaum, rgb(255, 150, 210))
	end,
	function()
		auf(-152, 78, baumhaus, 210)
		auf(-138, -100, grosserTempel, 234)
		grosserWasserfall()
		bruecke(128, 180, 50, -3.2, rgb(176, 122, 74), function(l)
			deko("Seilpfosten", Vector3.new(0.7, 4.4, 0.7), l * CFrame.new(0, 1.8, 0), rgb(120, 82, 54), { Material = M.Wood })
		end, M.WoodPlanks)
	end,
	function()
		for _, h in { { -166, 62, 215 }, { -134, 92, 185 }, { -168, 98, 260 } } do
			auf(h[1], h[2], holzhuette, h[3])
		end
		auf(138, -100, eisschloss, 126)
		auf(112, 24, schlitten, 40, rgb(215, 55, 70))
		auf(-122, 70, schlitten, -60, rgb(60, 130, 220))
	end,
	function()
		auf(-152, 78, raumstation, 235)
		auf(150, 50, rakete)
		auf(166, 62, startturm)
		auf(138, -100, riesenkristalle)
	end,
}

local DEKO = {
	function(T)
		automat(-38, 78)
		brunnen(38, 78, rgb(255, 125, 195), T.Zweit)
		return function(x, z, i, f)
			if i % 5 == 0 then
				wattebaum(x, z, f)
			elseif i % 5 == 1 then
				lolli(x, z, f)
			elseif i % 5 == 2 and i < 14 then
				cupcake(x, z, f)
			else
				baum(x, z, if i % 2 == 0 then rgb(255, 150, 195) else rgb(110, 195, 85))
			end
		end, rgb(255, 160, 205), rgb(255, 255, 255)
	end,
	function()
		totem(-40, 80)
		brunnen(38, 78, rgb(80, 190, 240), rgb(150, 142, 130))
		return function(x, z, i, f)
			if i % 7 == 3 then pilz(x, z, f) elseif i % 2 == 0 then urwaldbaum(x, z) else palme(x, z) end
		end, rgb(60, 160, 62), rgb(165, 158, 150)
	end,
	function()
		iglu(-40, 82, 145)
		schneemann(50, 92)
		brunnen(38, 78, rgb(150, 220, 255), rgb(90, 150, 225))
		return function(x, z, i)
			if i % 3 == 0 then eiszapfen(x, z) else tanne(x, z) end
		end, rgb(225, 242, 255), rgb(150, 185, 225)
	end,
	function()
		miniplanet(-40, 80, rgb(255, 150, 90))
		kristall(-54, 78, rgb(90, 230, 255))
		ufo(44, 34, 84)
		krater(44, 84)
		return function(x, z, i, f)
			if i % 4 == 0 then miniplanet(x, z, f) elseif i % 4 == 2 then krater(x, z) else kristall(x, z, f) end
		end, rgb(150, 95, 235), rgb(130, 100, 195)
	end,
}

-- So viele Bäume stehen nah am Spielfeld und weiter draußen; die ersten (Gross) sind schön genau gebaut
local MENGE = {
	{ Nah = 13, Gross = 17, Fern = 21 }, { Nah = 15, Gross = 19, Fern = 26 }, { Nah = 20, Gross = 28, Fern = 43 }, { Nah = 20, Gross = 40, Fern = 75 },
}

for nr, welt in Config.Welten do
	weltNr = nr
	local T = THEMEN[nr]
	basis = CFrame.new(welt.Ort.X, welt.Ort.Y, welt.Ort.Z)
	ordner = Instance.new("Folder")
	ordner.Name = welt.Name
	insel(T)
	wege(T)
	arena(T, nr)
	laden(T)
	ploppPlatte(T)
	portal(T, nr)
	bestenliste(T)
	berge(nr)
	moebel(T)
	leute(T, nr)
	DRAUSSEN[nr]()
	local grosses, buschFarbe, steinFarbe = DEKO[nr](T)
	local orte = {}
	-- Sucht einen freien Platz, der nicht im Weg, im Wasser oder zu steil ist
	local function freierPlatz(innen, aussen, abstand)
		for _ = 1, 600 do
			local w, weit = rnd() * math.pi * 2, math.sqrt(innen ^ 2 + rnd() * (aussen ^ 2 - innen ^ 2))
			local x, z = math.sin(w) * weit, math.cos(w) * weit
			local frei = not Gelaende.spielplatz(x, z, 9) and not (math.abs(x) < 64 and z > 0 and z < 125) and not (math.abs(x) < 30 and z < -80 and z > -125)
				and Gelaende.wegAbstand(nr, x, z) > 8 + abstand * 0.3
				and Gelaende.hoehe(nr, x, z) > -0.1 and Gelaende.steil(nr, x, z) < 0.75 and Gelaende.hoehe(nr, x, z) < 30
			for _, p in Gelaende.Plaetze[nr] do
				frei = frei and math.sqrt((p.X - x) ^ 2 + (p.Z - z) ^ 2) > p.R
			end
			for _, o in orte do
				frei = frei and math.sqrt((o[1] - x) ^ 2 + (o[2] - z) ^ 2) > math.max(abstand, o[3])
			end
			if frei then
				table.insert(orte, { x, z, abstand * 0.6 })
				return x, z
			end
		end
		return nil, nil
	end
	local M_ = MENGE[nr]
	for i = 1, M_.Nah + M_.Fern do
		rnd()
		local x, z = freierPlatz(if i <= M_.Nah then 50 else 126, if i <= M_.Nah then 118 else 215, 13)
		if x then
			if i > M_.Gross then
				auf(x, z, fernbaum, T.Bunt[i % #T.Bunt + 1])
				continue
			end
			auf(x, z, grosses, i, T.Bunt[i % #T.Bunt + 1])
			-- rund um jeden Baum wächst etwas Kleines
			local w = rnd() * 6
			local kx, kz = x + math.sin(w) * 7, z + math.cos(w) * 7
			if not Gelaende.spielplatz(kx, kz, 5) and Gelaende.wegAbstand(nr, kx, kz) > 8 and Gelaende.steil(nr, kx, kz) < 0.9 and Gelaende.hoehe(nr, kx, kz) > -0.1 then
				if i % 3 == 0 then
					auf(kx, kz, fels, steinFarbe)
				elseif i % 3 == 1 then
					auf(kx, kz, wuerfelBusch, buschFarbe)
				elseif nr <= 2 then
					auf(kx, kz, grasbueschel, buschFarbe)
					auf(kx + 2, kz + 1, blume, T.Bunt[i % 5 + 1])
				end
			end
		end
	end
	if nr <= 2 then
		for i = 0, 11 do
			local s = if i % 2 == 0 then -1 else 1
			blume(s * (11.5 + (i % 3) * 1.6), 8 + i * 1.6 + (if i > 5 then 20 else 0), T.Bunt[i % 5 + 1])
		end
	end
	-- Nur in der ersten Welt startet man neu; in die anderen stellt einen das Script
	if nr == 1 then
		local start = Instance.new("SpawnLocation")
		start.Name = "Start"
		start.Anchored = true
		start.Neutral = true
		start.Transparency = 1
		start.CanCollide = false
		start.Size = Vector3.new(10, 0.6, 10)
		start.CFrame = basis * CFrame.new(0, 0.5, 76)
		start.Parent = ordner
	end
	ordner.Parent = karte
	local n = 0
	for _, d in ordner:GetDescendants() do
		if d:IsA("BasePart") then
			n += 1
		end
	end
	print(welt.Name .. ": " .. n .. " Teile")
end
karte.Parent = arbeitsplatz

-- Licht. Farben und Uhrzeit setzt das Himmel-Script für jede Welt.
local licht = spiel:GetService("Lighting")
licht.Technology = Enum.Technology.Future
licht.ClockTime = 14
licht.GeographicLatitude = 25
licht.Brightness = 2.8
licht.GlobalShadows = true
licht.ShadowSoftness = 0.15
licht.EnvironmentDiffuseScale = 0.5
licht.EnvironmentSpecularScale = 0.5
licht.Ambient = rgb(120, 105, 130)
licht.OutdoorAmbient = rgb(165, 150, 175)
local function effekt(klasse, werte)
	local e = Instance.new(klasse)
	for k, v in werte do
		e[k] = v
	end
	e.Parent = licht
end
effekt("BloomEffect", { Intensity = 0.22, Size = 18, Threshold = 2 })
effekt("ColorCorrectionEffect", { Saturation = 0.18, Contrast = 0.1 })
effekt("SunRaysEffect", { Intensity = 0.09, Spread = 0.8 })

-- Landschaft: Das Script "Landschaft" füllt sie beim Start. Hier stehen nur Gras und Wasser. Die Wolken baut das Himmel-Script.
local terrain = Instance.new("Terrain")
terrain.Name = "Terrain"
terrain.Decoration = true -- kleine Grashalme
terrain.WaterWaveSize = 0.12
terrain.WaterWaveSpeed = 9
terrain.WaterTransparency = 0.45
terrain.WaterReflectance = 0.6
terrain.Parent = arbeitsplatz

-- Scripts
local function script(klasse, name, datei, eltern)
	local s = Instance.new(klasse)
	s.Name = name
	s.Source = fs.readFile(datei)
	s.Parent = eltern
end
local lager = spiel:GetService("ReplicatedStorage")
for _, name in { "Config", "Gelaende", "Tierbau", "Eibau", "Himmel", "Effekte" } do
	script("ModuleScript", name, "src/gemeinsam/" .. name .. ".luau", lager)
end
script("ModuleScript", "Landschaft", "src/server/Landschaft.luau", spiel:GetService("ServerScriptService"))
script("Script", "Spiel", "src/server/Spiel.server.luau", spiel:GetService("ServerScriptService"))
script("LocalScript", "Ladebild", "src/erst/Ladebild.client.luau", spiel:GetService("ReplicatedFirst"))
local spielerOrdner = Instance.new("StarterPlayerScripts")
spielerOrdner.Parent = spiel:GetService("StarterPlayer")
script("LocalScript", "Oberflaeche", "src/client/Oberflaeche.client.luau", spielerOrdner)
spiel:GetService("Players").CharacterAutoLoads = true

fs.writeFile("KaugummiSimulator.rbxl", roblox.serializePlace(spiel))
print("Fertig: KaugummiSimulator.rbxl")
