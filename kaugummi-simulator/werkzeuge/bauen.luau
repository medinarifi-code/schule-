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
local SCHRIFT = roblox.Font.new("rbxasset://fonts/families/FredokaOne.json")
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
-- Ein Brett mit runden Ecken; die Vorderseite zeigt nach -Z
local function tafel(groesse, lage, farbe, rahmen)
	deko("SchildRahmen", groesse + Vector3.new(1.6, 1.6, -0.2), lage * CFrame.new(0, 0, 0.3), rahmen)
	for _, x in { -1, 1 } do
		for _, y in { -1, 1 } do
			local p = lage * CFrame.new(x * (groesse.X / 2 + 0.5), y * (groesse.Y / 2 + 0.5), 0)
			deko("SchildEcke", Vector3.new(1.9, 1.9, 1.9), p, rahmen:Lerp(WEISS, 0.35), { Shape = BALL })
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

local zufall = 7
local function rnd() -- immer gleicher "Zufall", damit die Karte gleich bleibt
	zufall = (zufall * 16807) % 2147483647
	return zufall / 2147483647
end

-- Die Farben der vier Welten ----------------------------------------------------------
local THEMEN = {
	{
		Gras = rgb(125, 225, 120), Gras2 = rgb(108, 208, 106), GrasArt = M.Grass, Erde = rgb(190, 125, 90), Erde2 = rgb(150, 92, 70),
		Weg = rgb(255, 236, 205), Weg2 = rgb(255, 214, 190), Kante = rgb(255, 130, 190),
		Haupt = rgb(255, 105, 175), Zweit = rgb(125, 210, 255), Gold = rgb(255, 205, 65), Boden = rgb(255, 180, 215), Boden2 = rgb(255, 205, 229),
		Brett = rgb(235, 65, 145), Bunt = { rgb(255, 95, 150), rgb(255, 205, 65), rgb(95, 195, 255), rgb(170, 115, 250), rgb(95, 225, 155) },
	},
	{
		Gras = rgb(92, 190, 74), Gras2 = rgb(78, 172, 64), GrasArt = M.Grass, Erde = rgb(140, 95, 60), Erde2 = rgb(105, 70, 48),
		Weg = rgb(222, 196, 140), Weg2 = rgb(202, 172, 118), Kante = rgb(125, 88, 55),
		Haupt = rgb(255, 165, 45), Zweit = rgb(60, 165, 85), Gold = rgb(255, 210, 70), Boden = rgb(205, 190, 145), Boden2 = rgb(226, 212, 168),
		Brett = rgb(45, 130, 70), Bunt = { rgb(255, 95, 80), rgb(255, 190, 50), rgb(255, 120, 200), rgb(90, 205, 230), rgb(190, 235, 80) },
	},
	{
		Gras = rgb(226, 240, 254), Gras2 = rgb(203, 226, 249), GrasArt = M.Snow, Erde = rgb(140, 190, 235), Erde2 = rgb(95, 145, 210),
		Weg = rgb(170, 212, 245), Weg2 = rgb(148, 196, 238), Kante = rgb(85, 140, 220),
		Haupt = rgb(65, 145, 240), Zweit = rgb(235, 248, 255), Gold = rgb(255, 215, 95), Boden = rgb(160, 210, 245), Boden2 = rgb(190, 228, 252),
		Brett = rgb(40, 105, 205), Bunt = { rgb(110, 200, 255), rgb(165, 145, 255), rgb(255, 130, 165), rgb(120, 235, 215), rgb(255, 255, 255) },
	},
	{
		Gras = rgb(112, 78, 178), Gras2 = rgb(98, 66, 162), GrasArt = M.SmoothPlastic, Erde = rgb(76, 48, 134), Erde2 = rgb(52, 32, 102),
		Weg = rgb(74, 62, 124), Weg2 = rgb(90, 76, 146), Kante = rgb(90, 230, 255), KanteNeon = true,
		Haupt = rgb(160, 70, 235), Zweit = rgb(60, 205, 245), Gold = rgb(255, 205, 80), Boden = rgb(66, 46, 122), Boden2 = rgb(84, 60, 148),
		Brett = rgb(84, 36, 170), Bunt = { rgb(255, 95, 205), rgb(90, 230, 255), rgb(255, 215, 90), rgb(150, 110, 255), rgb(120, 255, 180) },
	},
}

-- Deko, die es in mehreren Welten gibt ------------------------------------------------------
local function wuerfelBusch(x, z, f)
	for _, t in { { 0, 1.6, 0, 5.6 }, { 2.9, 1.1, 0.8, 4 }, { -2.6, 1, 0.6, 3.8 } } do
		oval("Busch", Vector3.new(t[4], t[4] * 0.85, t[4]), CFrame.new(x + t[1], t[2], z + t[3]), f:Lerp(WEISS, t[1] == 0 and 0 or 0.1))
	end
end
local function blume(x, z, f)
	local h = 1.4 + rnd() * 0.5
	dekoScheibe("Stiel", h, 0.25, x, h / 2, z, rgb(60, 165, 75), { CastShadow = false })
	for i = 0, 4 do
		local w = i * math.pi * 2 / 5
		oval("Bluete", Vector3.new(0.75, 0.3, 0.75), CFrame.new(x + math.sin(w) * 0.5, h, z + math.cos(w) * 0.5), f, { CastShadow = false })
	end
	kugel("BlueteMitte", 0.6, x, h + 0.08, z, rgb(255, 215, 80), { CastShadow = false })
end
local function stein(x, z, f)
	for _, t in { { 0, 0, 4.4, 3 }, { 2.6, 1.2, 2.8, 2 } } do
		oval("Stein", Vector3.new(t[3], t[4], t[3] * 0.85), CFrame.new(x + t[1], t[4] * 0.3, z + t[2]) * CFrame.Angles(0, rnd() * 6, 0), f)
	end
end

-- BONBON-LAND
local function lolli(x, z, f)
	local h = 9 + rnd() * 5
	scheibe("LolliStiel", h, 1.1, x, h / 2, z, WEISS)
	local lage = CFrame.new(x, h + 4, z) * CFrame.Angles(0, rnd() * 1.2 + 1, 0)
	for k, d in { 10, 7.8, 5.6, 3.4, 1.4 } do
		teil("Lolli", Vector3.new(2 + k * 0.1, d, d), lage, if k % 2 == 1 then f else WEISS, { Shape = ZYL, CanCollide = k == 1, CastShadow = k == 1 })
	end
	for _, s in { -1, 1 } do
		oval("Schleife", Vector3.new(0.6, 1.3, 2), lage * CFrame.new(0, -5.3, s * 1.1) * CFrame.Angles(0.35 * s, 0, 0), f)
	end
end
local function wattebaum(x, z, f)
	local h = 7 + rnd() * 3
	scheibe("Stamm", h, 1.8, x, h / 2, z, rgb(255, 245, 235))
	for i = 0, 2 do -- Zuckerstangen-Streifen
		dekoScheibe("Streifen", 0.9, 1.95, x, 1.4 + i * 2.2, z, rgb(255, 80, 110), { CastShadow = false })
	end
	for _, t in { { 0, 3, 0, 10 }, { 4, 1.4, 1, 7 }, { -3.8, 1.8, -1, 7 }, { 0.5, 6.8, 0.5, 6.6 } } do
		oval("Watte", Vector3.new(t[4], t[4] * 0.86, t[4]), CFrame.new(x + t[1], h + t[2], z + t[3]), f:Lerp(WEISS, 0.35 + t[2] * 0.03))
	end
end
local function cupcake(x, z, f)
	scheibe("Foermchen", 4, 6.4, x, 2, z, rgb(255, 190, 120))
	for i = 0, 11 do
		local w = i * math.pi / 6
		deko("FoermchenRippe", Vector3.new(0.5, 4, 0.5), CFrame.new(x + math.sin(w) * 3.2, 2, z + math.cos(w) * 3.2), rgb(255, 225, 170), { CastShadow = false })
	end
	for i, d in { 8, 6.2, 4.2 } do
		oval("Creme", Vector3.new(d, 2.6, d), CFrame.new(x, 3.4 + i * 1.5, z), f:Lerp(WEISS, 0.3 + i * 0.1))
	end
	kugel("Kirsche", 2, x, 9.4, z, rgb(235, 35, 70), { Reflectance = 0.1 })
end
local function automat(x, z)
	scheibe("AutomatSockel", 1.6, 16, x, 0.8, z, WEISS)
	scheibe("AutomatFuss", 7, 11, x, 5, z, rgb(240, 45, 85))
	dekoScheibe("AutomatRing", 1.1, 12.6, x, 8.6, z, rgb(255, 205, 65))
	local bunt = THEMEN[1].Bunt
	for i = 1, 70 do
		local hoch = (i // 14) * 1.9 - 4.2
		local w, r = i * 2.4, (math.sqrt(7.4 ^ 2 - hoch ^ 2) - 1.7) * math.sqrt((i % 14 + 1) / 14)
		kugel("Kugel", 2.7, x + math.sin(w) * r, 15 + hoch, z + math.cos(w) * r, bunt[i % 5 + 1], { CastShadow = false })
	end
	kugel("AutomatGlas", 15.5, x, 15, z, rgb(214, 238, 255), { Material = M.Glass, Transparency = 0.75, CastShadow = false })
	dekoScheibe("AutomatDeckel", 1.8, 8.4, x, 21.9, z, rgb(240, 45, 85))
	kugel("AutomatKnauf", 2.8, x, 23.7, z, rgb(255, 205, 65))
	local vorn = CFrame.new(x, 4.9, z) * CFrame.Angles(0, math.rad(-90), 0)
	deko("AutomatPlatte", Vector3.new(5, 5, 0.8), vorn * CFrame.new(0, 0, -5.4), WEISS)
	deko("AutomatKlappe", Vector3.new(3, 1.7, 0.4), vorn * CFrame.new(0, -1.3, -5.8), rgb(70, 50, 90))
	oval("AutomatGriff", Vector3.new(3, 0.9, 0.9), vorn * CFrame.new(0, 1.1, -6), rgb(255, 205, 65))
end
local function brunnen(x, z, wasser, rand)
	scheibe("BrunnenRand", 2.6, 20, x, 1.3, z, rand)
	dekoScheibe("BrunnenSims", 0.8, 21.4, x, 2.6, z, WEISS)
	dekoScheibe("BrunnenWasser", 0.9, 17.6, x, 2.65, z, wasser)
	dekoScheibe("BrunnenSaeule", 6, 3, x, 5, z, WEISS)
	oval("BrunnenSchale", Vector3.new(10.5, 3, 10.5), CFrame.new(x, 7.6, z), rand)
	dekoScheibe("BrunnenWasser", 0.5, 8.6, x, 8.6, z, wasser)
	funkeln(kugel("BrunnenBlase", 5, x, 11, z, wasser, { Reflectance = 0.08 }), wasser:Lerp(WEISS, 0.5), 6)
	for i = 0, 7 do
		local w = i * math.pi / 4
		oval("BrunnenStrahl", Vector3.new(0.6, 6, 0.6), CFrame.new(x + math.sin(w) * 5, 5.4, z + math.cos(w) * 5), wasser:Lerp(WEISS, 0.5), { CastShadow = false })
	end
end

-- DSCHUNGEL
local function palme(x, z)
	local h, krumm = 13 + rnd() * 5, rnd() * 6
	for i = 0, 6 do
		local s = (i / 6) ^ 2 * 3
		scheibe("Palmstamm", h / 7 + 0.4, 2.2 - i * 0.14, x + math.sin(krumm) * s, (i + 0.5) * h / 7, z + math.cos(krumm) * s, if i % 2 == 0 then rgb(165, 112, 70) else rgb(188, 134, 86))
	end
	local px, pz = x + math.sin(krumm) * 3, z + math.cos(krumm) * 3
	for i = 0, 7 do
		local lage = CFrame.new(px, h + 0.6, pz) * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.Angles(math.rad(22), 0, 0)
		oval("Palmblatt", Vector3.new(2.8, 0.6, 9), lage * CFrame.new(0, 0, 4.4), if i % 2 == 0 then rgb(70, 190, 75) else rgb(50, 165, 70))
	end
	for i = 0, 2 do
		kugel("Kokosnuss", 1.5, px + math.sin(i * 2.1) * 1.1, h - 0.4, pz + math.cos(i * 2.1) * 1.1, rgb(110, 70, 45))
	end
end
local function urwaldbaum(x, z)
	local h = 15 + rnd() * 6
	scheibe("Stamm", h, 4, x, h / 2, z, rgb(135, 88, 58))
	for i = 0, 3 do
		local w = i * math.pi / 2 + 0.4
		oval("Wurzel", Vector3.new(2.2, 3.4, 5.4), CFrame.new(x, 0.9, z) * CFrame.Angles(0, w, 0) * CFrame.new(0, 0, 2.2), rgb(120, 76, 50))
	end
	for i, t in { { 0, 2, 0, 17 }, { 6, 0, 2, 11 }, { -6, 0.6, -2, 11 }, { 0, 7, 0, 11 } } do
		oval("Krone", Vector3.new(t[4], t[4] * 0.62, t[4]), CFrame.new(x + t[1], h + t[2], z + t[3]), rgb(58, 160, 66):Lerp(rgb(150, 225, 90), (i - 1) * 0.16))
	end
	for i = 0, 3 do
		local w = i * 1.7
		dekoScheibe("Liane", 7, 0.35, x + math.sin(w) * 5.4, h - 3, z + math.cos(w) * 5.4, rgb(90, 185, 70), { CastShadow = false })
	end
end
local function pilz(x, z, f)
	oval("PilzStiel", Vector3.new(2, 5, 2), CFrame.new(x, 2, z), rgb(255, 244, 225))
	oval("PilzHut", Vector3.new(7, 4, 7), CFrame.new(x, 4.9, z), f)
	for i = 0, 5 do
		local w = i * math.pi / 3
		oval("PilzPunkt", Vector3.new(1.1, 0.7, 1.1), CFrame.new(x + math.sin(w) * 2.3, 6.2, z + math.cos(w) * 2.3), WEISS, { CastShadow = false })
	end
end
local function tempel(x, z, grad)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	for i = 0, 5 do
		local b = 27 - i * 4
		teil("Tempel", Vector3.new(b, 3, b), l * CFrame.new(0, 1.5 + i * 3, 0), if i % 2 == 0 then rgb(214, 190, 138) else rgb(196, 170, 120))
		deko("TempelMoos", Vector3.new(b + 0.3, 0.5, b + 0.3), l * CFrame.new(0, 2.9 + i * 3, 0), rgb(110, 185, 80))
	end
	for i = 0, 11 do
		deko("TempelTreppe", Vector3.new(7, 1.5, 2), l * CFrame.new(0, 0.75 + i * 1.5, -14.6 + i * 1.02), rgb(232, 212, 162))
	end
	for _, s in { -1, 1 } do
		leuchten(oval("Fackel", Vector3.new(1.8, 3, 1.8), l * CFrame.new(s * 7.5, 7.2, -14), rgb(255, 150, 40), { Material = M.Neon }), rgb(255, 160, 60), 18, 1.5)
		teil("FackelStein", Vector3.new(2.4, 6, 2.4), l * CFrame.new(s * 7.5, 3, -14), rgb(170, 145, 100))
	end
	oval("TempelGold", Vector3.new(5, 6, 5), l * CFrame.new(0, 21, 0), rgb(255, 210, 70), { Reflectance = 0.15 })
end
local function wasserfall(x, z, grad)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			oval("Fels", Vector3.new(11 - i * 1.5, 13, 11 - i * 1.5), l * CFrame.new(s * (9 - i), 4 + i * 7, 2 + i), if i % 2 == 0 then rgb(140, 132, 128) else rgb(160, 152, 146))
		end
	end
	deko("Fels", Vector3.new(12, 20, 6), l * CFrame.new(0, 10, 3), rgb(128, 120, 118))
	for i = -2, 2 do
		deko("Wasserfall", Vector3.new(1.9, 20.5, 1), l * CFrame.new(i * 1.9, 10.3, -0.6 - (i % 2) * 0.25), if i % 2 == 0 then rgb(95, 205, 255) else rgb(165, 230, 255), { CastShadow = false })
	end
	local p = l * CFrame.new(0, 0, -7)
	dekoScheibe("TeichRand", 0.9, 20, p.X, 0.3, p.Z, rgb(150, 142, 136))
	dekoScheibe("Teich", 1, 17.6, p.X, 0.36, p.Z, rgb(80, 195, 250))
	for i = 0, 5 do
		local q = l * CFrame.new((i - 2.5) * 1.9, 1, -1.8)
		funkeln(kugel("Schaum", 2.2, q.X, 0.9, q.Z, WEISS, { CastShadow = false }), WEISS, 2)
	end
end

-- EIS-WELT
local function tanne(x, z)
	local h = 3
	scheibe("Stamm", h, 2, x, h / 2, z, rgb(120, 82, 66))
	for i = 0, 3 do
		local d = 10.5 - i * 2.5
		oval("Tanne", Vector3.new(d, 5.4, d), CFrame.new(x, h + 1.4 + i * 3, z), if i % 2 == 0 then rgb(58, 140, 125) else rgb(70, 158, 140))
		oval("TannenSchnee", Vector3.new(d * 0.84, 3.6, d * 0.84), CFrame.new(x, h + 2.7 + i * 3, z), WEISS)
	end
end
local function eiszapfen(x, z)
	for i = 0, 4 do
		local h = 6 + rnd() * 9
		local w = i * 1.3
		local lage = CFrame.new(x + math.sin(w) * 2.4, h * 0.36, z + math.cos(w) * 2.4) * CFrame.Angles(math.cos(w) * 0.3, w, -math.sin(w) * 0.3)
		oval("Eiskristall", Vector3.new(2.6, h, 2.6), lage, if i % 2 == 0 then rgb(130, 215, 255) else rgb(185, 236, 255), { Transparency = 0.1, Reflectance = 0.1 })
	end
end
local function iglu(x, z, grad)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	teil("Iglu", Vector3.new(19, 19, 19), l, rgb(232, 245, 255), { Shape = BALL })
	for i = 1, 3 do
		local d = 2 * math.sqrt(9.5 ^ 2 - (i * 2.6) ^ 2) + 0.25
		dekoScheibe("IgluRille", 0.35, d, x, i * 2.6, z, rgb(165, 205, 240), { CastShadow = false })
	end
	local t = l * CFrame.new(0, 0, -9.5) * CFrame.Angles(0, math.rad(90), 0)
	deko("IgluTunnel", Vector3.new(6, 9, 9), t, rgb(215, 235, 252), { Shape = ZYL })
	deko("IgluEingang", Vector3.new(6.2, 6.4, 6.4), t, rgb(50, 80, 140), { Shape = ZYL })
end
local function schneemann(x, z)
	for i, d in { 6, 4.4, 3.2 } do
		kugel("Schneemann", d, x, ({ 2.4, 6.2, 9.2 })[i], z, WEISS)
	end
	oval("Karotte", Vector3.new(0.7, 0.7, 2.4), CFrame.new(x, 9.1, z + 2.1), rgb(255, 140, 40))
	for _, s in { -0.6, 0.6 } do
		kugel("Kohle", 0.5, x + s, 9.8, z + 1.4, rgb(40, 35, 50))
	end
	dekoScheibe("Schal", 0.9, 3.7, x, 7.9, z, rgb(235, 60, 85))
	dekoScheibe("Hut", 0.4, 4.4, x, 10.6, z, rgb(55, 45, 75))
	dekoScheibe("Hut", 2.2, 2.8, x, 11.8, z, rgb(55, 45, 75))
end

-- GALAXIE
local function kristall(x, z, f)
	for i = 0, 4 do
		local h, w = 5 + rnd() * 8, i * 1.26
		local lage = CFrame.new(x + math.sin(w) * 2, h * 0.38, z + math.cos(w) * 2) * CFrame.Angles(math.cos(w) * 0.35, w, -math.sin(w) * 0.35)
		oval("Kristall", Vector3.new(2.3, h, 2.3), lage, if i % 2 == 0 then f else f:Lerp(WEISS, 0.35), { Material = if i == 0 then M.Neon else M.SmoothPlastic })
	end
end
local function krater(x, z)
	dekoScheibe("KraterRand", 1.4, 13, x, 0.4, z, rgb(132, 98, 196))
	dekoScheibe("Krater", 1.5, 9.6, x, 0.4, z, rgb(62, 40, 116))
	kugel("KraterStein", 2, x + 7.4, 0.8, z + 1, rgb(140, 108, 204))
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
	scheibe("RaketenPlatz", 1.4, 22, x, 0.7, z, rgb(160, 160, 190))
	dekoScheibe("RaketenRing", 1.5, 18, x, 0.72, z, rgb(255, 205, 80), { Material = M.Neon })
	dekoScheibe("RaketenRing", 1.6, 16.6, x, 0.74, z, rgb(96, 92, 130))
	scheibe("Rakete", 18, 8, x, 13, z, rgb(248, 248, 255))
	dekoScheibe("RaketenBand", 2, 8.3, x, 9, z, rgb(240, 60, 95))
	dekoScheibe("RaketenBand", 2, 8.3, x, 19, z, rgb(240, 60, 95))
	oval("RaketenSpitze", Vector3.new(8, 14, 8), CFrame.new(x, 22, z), rgb(240, 60, 95))
	dekoScheibe("Duese", 2.6, 5, x, 3.2, z, rgb(80, 74, 110))
	local l = CFrame.new(x, 15, z) * CFrame.Angles(0, math.rad(100), 0)
	deko("FensterRand", Vector3.new(1, 4.4, 4.4), l * CFrame.new(0, 0, 3.8) * CFrame.Angles(0, math.rad(90), 0), rgb(255, 205, 80), { Shape = ZYL })
	deko("Fenster", Vector3.new(1.2, 3.2, 3.2), l * CFrame.new(0, 0, 3.85) * CFrame.Angles(0, math.rad(90), 0), rgb(95, 215, 255), { Shape = ZYL, Material = M.Neon })
	for i = 0, 3 do
		local f = CFrame.new(x, 6, z) * CFrame.Angles(0, i * math.pi / 2 + 0.5, 0)
		oval("Flosse", Vector3.new(1.4, 10, 6), f * CFrame.new(0, 0, 5), rgb(240, 60, 95))
	end
end
local function ufo(x, y, z)
	oval("Ufo", Vector3.new(20, 5, 20), CFrame.new(x, y, z), rgb(190, 195, 220), { Reflectance = 0.1 })
	oval("UfoKuppel", Vector3.new(9, 8, 9), CFrame.new(x, y + 2, z), rgb(120, 255, 190), { Transparency = 0.2 })
	for i = 0, 9 do
		local w = i * math.pi / 5
		kugel("UfoLicht", 1.6, x + math.sin(w) * 9, y - 0.5, z + math.cos(w) * 9, if i % 2 == 0 then rgb(255, 95, 205) else rgb(255, 225, 100), { Material = M.Neon })
	end
end

-- Eine ganze Welt ------------------------------------------------------------------------------
local AX, AZ, R = Config.ArenaOrt.X, Config.ArenaOrt.Z, 46
local LX, LZ, PX, PZ = -62, 40, 58, 40
local PORTZ = Config.PortalOrt.Z

local function insel(T)
	scheibe("Insel", 8, 284, 0, -4, 0, T.Gras, { Material = T.GrasArt })
	dekoScheibe("InselRand", 3, 287, 0, -2.2, 0, T.Gras2, { Material = T.GrasArt })
	for i, s in { { 276, 12, -12, T.Erde }, { 250, 12, -23, T.Erde2 }, { 205, 14, -35, T.Erde }, { 140, 16, -49, T.Erde2 }, { 70, 16, -63, T.Erde } } do
		dekoScheibe("InselErde", s[2], s[1], 0, s[3], 0, s[4], { CastShadow = i < 3 })
	end
	for i = 0, 19 do -- Erdklumpen und Überhang am Rand
		local w = i * math.pi / 10
		oval("InselKlumpen", Vector3.new(44, 20, 22), CFrame.Angles(0, w, 0) * CFrame.new(0, -11, 128), if i % 2 == 0 then T.Erde else T.Erde2)
		oval("InselGras", Vector3.new(40, 10, 18), CFrame.Angles(0, w + 0.15, 0) * CFrame.new(0, -3.5, 135), T.Gras2)
	end
	-- Schachbrett-Muster auf dem Gras
	for a = -6, 6 do
		for b = -6, 6 do
			local x, z = a * 20, b * 20
			if (a + b) % 2 == 0 and math.sqrt(x * x + z * z) < 126 then
				deko("GrasFeld", Vector3.new(20, 0.1, 20), CFrame.new(x, 0, z), T.Gras2, { Material = T.GrasArt, CastShadow = false })
			end
		end
	end
	-- Unsichtbare Grenze und runder Zaun
	for i = 0, 31 do
		local w = i * math.pi / 16
		local l = CFrame.Angles(0, w, 0) * CFrame.new(0, 0, 134)
		teil("Grenze", Vector3.new(27, 80, 2), l * CFrame.new(0, 40, 0), WEISS, { Transparency = 1, CastShadow = false })
		for _, y in { 2, 4 } do
			deko("Zaun", Vector3.new(26, 1, 0.9), l * CFrame.new(0, y, 0), T.Weg)
		end
		local p = l * CFrame.new(13.2, 0, 0)
		scheibe("ZaunPfosten", 6, 1.9, p.X, 3, p.Z, WEISS, { CanCollide = false })
		kugel("ZaunKugel", 2.5, p.X, 6.4, p.Z, if i % 2 == 0 then T.Haupt else T.Zweit, if T.KanteNeon then { Material = M.Neon } else nil)
	end
	-- Kleine Inseln am Horizont
	for i, s in { { -210, 20, -150, 60 }, { 230, 45, -110, 48 }, { -235, 50, 90, 44 }, { 215, 15, 130, 64 }, { 60, 60, -260, 54 } } do
		local x, y, z, d = s[1], s[2], s[3], s[4]
		dekoScheibe("MiniInsel", 6, d, x, y, z, T.Gras, { Material = T.GrasArt })
		for k, g in { 0.92, 0.7, 0.44, 0.2 } do
			dekoScheibe("MiniErde", d * 0.16, d * g, x, y - 2 - k * d * 0.14, z, if (i + k) % 2 == 0 then T.Erde else T.Erde2)
		end
		-- obendrauf ein runder Baum und ein Hügel
		dekoScheibe("MiniStamm", d * 0.3, d * 0.07, x + d * 0.12, y + d * 0.18, z, WEISS)
		oval("MiniBaum", Vector3.new(d * 0.42, d * 0.36, d * 0.42), CFrame.new(x + d * 0.12, y + d * 0.42, z), T.Bunt[i])
		oval("MiniHuegel", Vector3.new(d * 0.5, d * 0.3, d * 0.5), CFrame.new(x - d * 0.18, y + 2, z + d * 0.1), T.Gras2)
	end
end

local function wege(T)
	local neon = if T.KanteNeon then { Material = M.Neon } else nil
	teil("WegBoden", Vector3.new(18, 0.4, 62), CFrame.new(0, 0, 32), T.Kante, neon)
	teil("WegBoden", Vector3.new(100, 0.36, 14), CFrame.new(0, 0, 40), T.Kante, neon)
	teil("WegBoden", Vector3.new(18, 0.4, 24), CFrame.new(0, 0, 97), T.Kante, neon)
	local function platte(b, x, z, t, i)
		teil("WegPlatte", Vector3.new(b, 0.7, t), CFrame.new(x, 0.05, z), if i % 2 == 0 then T.Weg else T.Weg2)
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
	-- Startplatz
	dekoScheibe("StartRand", 0.8, 38, 0, 0, 76, T.Haupt)
	scheibe("StartPlatz", 0.9, 35, 0, 0, 76, T.Boden2)
	dekoScheibe("StartRing", 0.96, 24, 0, 0, 76, T.Zweit)
	dekoScheibe("StartMitte", 1.02, 21, 0, 0, 76, T.Boden)
	for i = 0, 4 do -- Stern
		deko("StartStern", Vector3.new(3.4, 0.3, 9), CFrame.new(0, 0.42, 76) * CFrame.Angles(0, i * math.pi * 2 / 5, 0) * CFrame.new(0, 0, -3.6), T.Gold)
	end
	-- Laternen
	for _, p in { { -14, 28 }, { 14, 28 }, { -14, 55 }, { 14, 55 }, { -36, 51 }, { 36, 51 } } do
		dekoScheibe("LaterneFuss", 1, 2.2, p[1], 0.6, p[2], T.Haupt)
		dekoScheibe("LaterneMast", 8, 0.7, p[1], 5, p[2], WEISS)
		leuchten(kugel("LaterneLicht", 2.5, p[1], 9.9, p[2], rgb(255, 240, 185), { Material = M.Neon }), rgb(255, 225, 160), 20, 0.9)
		oval("LaterneHut", Vector3.new(3.1, 1.2, 3.1), CFrame.new(p[1], 11.2, p[2]), T.Haupt)
	end
end

local function arena(T, nr)
	local neon = { Material = M.Neon }
	scheibe("ArenaBoden", 0.9, R * 2 + 3, AX, 0, AZ, T.Haupt)
	scheibe("ArenaFlaeche", 1, R * 2 - 3, AX, 0, AZ, T.Boden)
	for i, d in { 74, 58, 42, 26 } do
		dekoScheibe("ArenaRing", 1 + i * 0.05, d, AX, 0, AZ, if i % 2 == 1 then T.Boden2 else T.Boden)
	end
	dekoScheibe("ArenaMitte", 1.26, 12, AX, 0, AZ, T.Gold)
	dekoScheibe("ArenaMitte", 1.32, 9.6, AX, 0, AZ, T.Haupt)
	local N = 28
	for i = 0, N - 1 do
		local w = (i + 0.5) / N * math.pi * 2 -- 0 zeigt zum Eingang (+Z)
		if math.min(w, math.pi * 2 - w) > 0.24 then
			local a = i % 2 == 0
			local lage = CFrame.new(AX, 0, AZ) * CFrame.Angles(0, w, 0) * CFrame.new(0, 2.5, R)
			teil("ArenaMauer", Vector3.new(10.6, 5, 2.6), lage, if a then T.Haupt else T.Zweit)
			deko("MauerSims", Vector3.new(10.9, 1.1, 3.6), lage * CFrame.new(0, 2.8, 0), WEISS)
			local s = lage * CFrame.new(5.25, 0, 0)
			dekoScheibe("Saeule", 7.6, 3.4, s.X, 3.8, s.Z, WEISS)
			kugel("SaeulenKugel", 4, s.X, 8.8, s.Z, if a then T.Gold else T.Bunt[i % 5 + 1], if T.KanteNeon then neon else { Reflectance = 0.06 })
		end
	end
	-- Eingang: zwei dicke Säulen und ein Bogen
	for _, x in { -12, 12 } do
		scheibe("ArenaPfosten", 19, 6, x, 9.5, AZ + R, T.Haupt)
		for i = 0, 2 do
			dekoScheibe("PfostenRing", 1.7, 6.5, x, 3.5 + i * 5.5, AZ + R, WEISS)
		end
		dekoScheibe("PfostenKappe", 1.6, 8, x, 19.4, AZ + R, T.Gold)
		-- Oben drauf sitzt ein Riesen-Ei
		local ei = Config.Eier[(nr - 1) * 3 + (if x < 0 then 1 else 2)]
		oval("PfostenEi", Vector3.new(7, 9, 7), CFrame.new(x, 24, AZ + R), ei.Farbe, { Reflectance = 0.05 })
		for k = 0, 7 do
			local w, h = k * math.pi / 4, if k % 2 == 0 then 25.6 else 22.6
			kugel("PfostenPunkt", 1.6, x + math.sin(w) * 3.2, h, AZ + R + math.cos(w) * 3.2, ei.Farbe:Lerp(WEISS, 0.6), { CastShadow = false })
		end
	end
	deko("ArenaBogen", Vector3.new(24, 4.4, 4.4), CFrame.new(0, 18, AZ + R), T.Haupt, { Shape = ZYL })
	schrift(tafel(Vector3.new(21, 5.6, 1), CFrame.new(0, 20, AZ + R + 3) * CFrame.Angles(0, math.pi, 0), T.Brett, T.Gold), "EIER-ARENA", 0.04, 0.12, 0.92, 0.76, WEISS)

	-- Große Tafel hinten: alle Eier dieser Welt mit Chancen
	local lage = CFrame.new(0, 16, AZ - R - 5) * CFrame.Angles(0, math.pi, 0)
	for _, x in { -18, 18 } do
		scheibe("TafelPfosten", 16, 2.2, x, 8, AZ - R - 6.5, WEISS)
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
	teil("LadenBoden", Vector3.new(26, 1, 30), CFrame.new(LX, 0.1, LZ), rgb(255, 225, 180))
	for i = -2, 2 do
		deko("LadenDiele", Vector3.new(26.1, 1.06, 2.9), CFrame.new(LX, 0.1, LZ + i * 6), rgb(245, 205, 155))
	end
	teil("LadenRueckwand", Vector3.new(2, 15, 30), CFrame.new(LX - 12, 7.5, LZ), T.Zweit)
	for _, z in { -14, 14 } do
		local s = math.sign(z)
		teil("LadenWand", Vector3.new(24, 15, 2), CFrame.new(LX, 7.5, LZ + z), T.Zweit)
		deko("WandSockel", Vector3.new(24.6, 2, 2.8), CFrame.new(LX, 1.2, LZ + z), WEISS)
		scheibe("WandPfosten", 15, 3.4, LX + 12, 7.5, LZ + z, WEISS)
		deko("FensterRahmen", Vector3.new(0.9, 9, 9), CFrame.new(LX, 8.4, LZ + z + s * 0.9) * CFrame.Angles(0, math.rad(90), 0), WEISS, { Shape = ZYL })
		deko("FensterGlas", Vector3.new(1, 7.2, 7.2), CFrame.new(LX, 8.4, LZ + z + s * 0.95) * CFrame.Angles(0, math.rad(90), 0), rgb(165, 230, 255), { Shape = ZYL, Reflectance = 0.15 })
	end
	teil("LadenDach", Vector3.new(29, 2, 33), CFrame.new(LX + 0.5, 16, LZ), T.Haupt)
	for i = 0, 7 do -- dicke, runde Markise
		local f = if i % 2 == 0 then T.Haupt else WEISS
		local z = LZ - 14.35 + i * 4.1
		deko("Markise", Vector3.new(9, 1, 4.1), CFrame.new(LX + 18, 14.4, z) * CFrame.Angles(0, 0, math.rad(-24)), f)
		deko("MarkiseRund", Vector3.new(1, 4.1, 4.1), CFrame.new(LX + 22.1, 12.4, z), f, { Shape = ZYL })
	end
	schrift(tafel(Vector3.new(20, 6.4, 1), CFrame.new(LX + 13, 21.4, LZ) * CFrame.Angles(0, math.rad(-90), 0), T.Brett, T.Gold), "LADEN", 0.05, 0.1, 0.9, 0.8, WEISS)
	for _, z in { -7, 7 } do
		leuchten(kugel("Lampe", 2.4, LX, 12.6, LZ + z, rgb(255, 238, 180), { Material = M.Neon }), rgb(255, 222, 165), 20, 1)
	end
	teil("LadenTheke", Vector3.new(4, 4, 17), CFrame.new(LX + 5, 2.5, LZ), T.Haupt)
	for i = -3, 3 do
		deko("ThekenStreifen", Vector3.new(4.2, 3.9, 1.2), CFrame.new(LX + 5, 2.5, LZ + i * 2.5), WEISS)
	end
	deko("Thekenplatte", Vector3.new(5.6, 1, 18), CFrame.new(LX + 5, 4.9, LZ), T.Gold)
	oval("Bonbonschale", Vector3.new(3.4, 1.8, 3.4), CFrame.new(LX + 5, 6, LZ - 5), WEISS)
	for i = 0, 5 do
		kugel("Bonbon", 1.2, LX + 5 + math.sin(i * 1.05) * 0.9, 6.9 + (i % 2) * 0.3, LZ - 5 + math.cos(i * 1.05) * 0.9, T.Bunt[i % 5 + 1])
	end
	for reihe = 0, 1 do
		deko("Regal", Vector3.new(4.4, 0.8, 23), CFrame.new(LX - 8.6, 3.2 + reihe * 5, LZ), WEISS)
	end
	for i, k in Config.Kaugummis do
		local reihe, spalte = (i - 1) // 5, (i - 1) % 5
		kugel("KaugummiKugel", 3.5, LX - 8.4, 5.3 + reihe * 5, LZ - 8.8 + spalte * 4.4, k.Farbe, { Reflectance = 0.06 })
	end
end

local function ploppPlatte(T)
	dekoScheibe("PloppSockel", 0.8, 29, PX, 0.1, PZ, T.Haupt)
	dekoScheibe("PloppSockel", 0.9, 26, PX, 0.1, PZ, WEISS)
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
	scheibe("PortalSockel", 1, 24, 0, 0, PORTZ, T.Haupt)
	dekoScheibe("PortalSockel", 1.1, 20, 0, 0, PORTZ, WEISS)
	for i = 0, 23 do
		local w = i * math.pi / 12
		local l = CFrame.new(0, 11, PORTZ + 3) * CFrame.Angles(0, 0, w) * CFrame.new(10.2, 0, 0)
		oval("PortalRing", Vector3.new(3.6, 3.6, 3.6), l, if i % 2 == 0 then WEISS else T.Gold)
	end
	for i, d in { 19, 15, 11, 7, 3 } do
		deko("PortalWirbel", Vector3.new(0.5 + i * 0.12, d, d), CFrame.new(0, 11, PORTZ + 3) * CFrame.Angles(0, math.rad(90), 0), farbe:Lerp(WEISS, (i - 1) * 0.17), { Shape = ZYL, Material = M.Neon, Transparency = 0.1 })
	end
	local licht = deko("Portal", Vector3.new(1, 1, 1), CFrame.new(0, 11, PORTZ + 1), farbe, { Transparency = 1 })
	leuchten(licht, farbe, 26, 1.4)
	funkeln(licht, farbe:Lerp(WEISS, 0.4), 14)
	local f = tafel(Vector3.new(21, 6, 1), CFrame.new(0, 27, PORTZ + 3), T.Brett, T.Gold)
	schrift(f, if naechste then "NÄCHSTE WELT" else "ALLE WELTEN", 0.05, 0.06, 0.9, 0.36, rgb(255, 225, 110))
	schrift(f, if naechste then naechste.Name else "Du bist ganz oben!", 0.05, 0.42, 0.9, 0.52, WEISS)
end

local DEKO = {
	function(T)
		automat(-38, 78)
		brunnen(38, 78, rgb(255, 125, 195), T.Zweit)
		return function(x, z, i, f)
			if i % 4 == 0 then wattebaum(x, z, f) elseif i % 4 == 1 then lolli(x, z, f) elseif i % 4 == 2 then cupcake(x, z, f) else lolli(x, z, f) end
		end, rgb(255, 160, 205), rgb(255, 255, 255)
	end,
	function()
		tempel(-44, 84, 150)
		wasserfall(46, 88, 20)
		return function(x, z, i, f)
			if i % 4 == 0 then urwaldbaum(x, z) elseif i % 4 == 2 then pilz(x, z, f) else palme(x, z) end
		end, rgb(60, 160, 62), rgb(165, 158, 150)
	end,
	function()
		iglu(-40, 82, 145)
		schneemann(28, 92)
		schneemann(50, 74)
		dekoScheibe("Eissee", 0.5, 26, 42, 0, 88, rgb(135, 210, 250), { Reflectance = 0.15 })
		return function(x, z, i)
			if i % 3 == 0 then eiszapfen(x, z) else tanne(x, z) end
		end, rgb(225, 242, 255), rgb(150, 185, 225)
	end,
	function()
		rakete(-42, 82)
		ufo(44, 34, 84)
		krater(44, 84)
		return function(x, z, i, f)
			if i % 4 == 0 then miniplanet(x, z, f) elseif i % 4 == 2 then krater(x, z) else kristall(x, z, f) end
		end, rgb(150, 95, 235), rgb(130, 100, 195)
	end,
}

for nr, welt in Config.Welten do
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
	local grosses, buschFarbe, steinFarbe = DEKO[nr](T)
	local gesetzt, orte, versuche = 0, {}, 0
	while gesetzt < (if nr <= 2 then 36 else 46) and versuche < 4000 do
		versuche += 1
		local gross = gesetzt < (if nr <= 2 then 22 else 30)
		local w, weit = rnd() * math.pi * 2, math.sqrt(rnd()) * (if gross then 121 else 126)
		local x, z = math.sin(w) * weit, math.cos(w) * weit
		local inArena = math.sqrt((x - AX) ^ 2 + (z - AZ) ^ 2) < R + 10
		local amWeg = math.abs(x) < 86 and z > 14 and z < 66 or math.abs(x) < 64 and z > 0 or math.abs(x) < 30 and z < -80
		local frei = not inArena and not amWeg
		for _, o in orte do
			if math.sqrt((o[1] - x) ^ 2 + (o[2] - z) ^ 2) < (if gross then 13 else 9) then
				frei = false
			end
		end
		if frei then
			gesetzt += 1
			table.insert(orte, { x, z })
			local f = T.Bunt[gesetzt % #T.Bunt + 1]
			if gross then
				grosses(x, z, gesetzt, f)
			elseif gesetzt % 2 == 0 then
				wuerfelBusch(x, z, buschFarbe)
			else
				stein(x, z, steinFarbe)
			end
		end
	end
	if nr <= 2 then
		for i = 0, 17 do
			local s = if i % 2 == 0 then -1 else 1
			blume(s * (11.5 + (i % 3) * 1.6), 8 + i * 1.1 + (if i > 8 then 20 else 0), T.Bunt[i % 5 + 1])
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
licht.Brightness = 2.6
licht.GlobalShadows = true
licht.ShadowSoftness = 0.35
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
effekt("BloomEffect", { Intensity = 0.35, Size = 24, Threshold = 1.8 })
effekt("ColorCorrectionEffect", { Saturation = 0.18, Contrast = 0.06 })

-- Scripts
local function script(klasse, name, datei, eltern)
	local s = Instance.new(klasse)
	s.Name = name
	s.Source = fs.readFile(datei)
	s.Parent = eltern
end
local lager = spiel:GetService("ReplicatedStorage")
for _, name in { "Config", "Tierbau", "Eibau", "Himmel" } do
	script("ModuleScript", name, "src/gemeinsam/" .. name .. ".luau", lager)
end
script("Script", "Spiel", "src/server/Spiel.server.luau", spiel:GetService("ServerScriptService"))
script("LocalScript", "Ladebild", "src/erst/Ladebild.client.luau", spiel:GetService("ReplicatedFirst"))
local spielerOrdner = Instance.new("StarterPlayerScripts")
spielerOrdner.Parent = spiel:GetService("StarterPlayer")
script("LocalScript", "Oberflaeche", "src/client/Oberflaeche.client.luau", spielerOrdner)
spiel:GetService("Players").CharacterAutoLoads = true

fs.writeFile("KaugummiSimulator.rbxl", roblox.serializePlace(spiel))
print("Fertig: KaugummiSimulator.rbxl")
