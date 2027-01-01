-- Baut aus den Scripts und der Karte die fertige Roblox-Datei.
-- Aufruf im Ordner kaugummi-simulator:  lune run werkzeuge/bauen.luau

local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")

local Instance, CFrame, Vector3, Color3, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum
local rgb = Color3.fromRGB

local spiel = Instance.new("DataModel")
local welt = spiel:GetService("Workspace")

local Config = luau.load(luau.compile(fs.readFile("src/gemeinsam/Config.luau")), {
	environment = { Color3 = Color3 }, injectGlobals = true,
})()

local karte = Instance.new("Folder")
karte.Name = "Karte"

local function teil(name, groesse, lage, farbe, extra, eltern)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = groesse
	p.CFrame = lage
	p.Color = farbe
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in extra or {} do
		p[k] = v
	end
	p.Parent = eltern or karte
	return p
end
local STEHEND = CFrame.Angles(0, 0, math.rad(90))
local ZYL = Enum.PartType.Cylinder
local BALL = Enum.PartType.Ball
local function scheibe(name, hoehe, durchmesser, x, y, z, farbe, extra, eltern)
	local e = table.clone(extra or {})
	e.Shape = ZYL
	return teil(name, Vector3.new(hoehe, durchmesser, durchmesser), CFrame.new(x, y, z) * STEHEND, farbe, e, eltern)
end

local M = Enum.Material
local GOLD, WEISS, DUNKEL, HOLZ = rgb(255, 196, 60), rgb(250, 246, 250), rgb(58, 48, 74), rgb(150, 98, 62)
local MARMOR = rgb(244, 236, 246)
-- Deko: man kann hindurchlaufen, damit sie nie beim Spielen stört
local function deko(name, groesse, lage, farbe, material, extra, eltern)
	local e = table.clone(extra or {})
	e.Material = material
	e.CanCollide = false
	return teil(name, groesse, lage, farbe, e, eltern)
end
local function kugel(name, d, x, y, z, farbe, material, extra)
	local e = table.clone(extra or {})
	e.Shape = BALL
	return deko(name, Vector3.new(d, d, d), CFrame.new(x, y, z), farbe, material or M.SmoothPlastic, e)
end
local function dekoScheibe(name, hoehe, d, x, y, z, farbe, material, extra)
	local e = table.clone(extra or {})
	e.Material = material
	e.CanCollide = false
	return scheibe(name, hoehe, d, x, y, z, farbe, e)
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
	f.Size = roblox.NumberSequence.new({ roblox.NumberSequenceKeypoint.new(0, 0.5), roblox.NumberSequenceKeypoint.new(1, 0) })
	f.Lifetime = roblox.NumberRange.new(1, 2)
	f.Speed = roblox.NumberRange.new(1, 3)
	f.SpreadAngle = roblox.Vector2.new(180, 180)
	f.LightEmission = 0.8
	f.Rate = rate
	f.Parent = eltern
end
-- Ein echtes Schild: die Schrift steht auf der Vorderseite vom Brett
local function tafel(name, text, groesse, lage)
	deko("SchildRahmen", groesse + Vector3.new(1.2, 1.2, -0.2), lage * CFrame.new(0, 0, 0.3), GOLD, M.Metal)
	local brett = deko(name, groesse, lage, rgb(112, 48, 158), M.SmoothPlastic)
	local flaeche = Instance.new("SurfaceGui")
	flaeche.Name = "Tafel"
	flaeche.Face = Enum.NormalId.Front
	flaeche.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	flaeche.PixelsPerStud = 40
	flaeche.LightInfluence = 0
	local label = Instance.new("TextLabel")
	label.Name = "Schrift"
	label.Size = roblox.UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextScaled = true
	label.FontFace = roblox.Font.new("rbxasset://fonts/families/FredokaOne.json")
	label.TextColor3 = rgb(255, 246, 214)
	label.Parent = flaeche
	flaeche.Parent = brett
	-- kleine Lämpchen rundherum
	local n = math.floor(groesse.X / 2.4)
	for i = 0, n do
		for _, y in { -1, 1 } do
			local p = (lage * CFrame.new(-groesse.X / 2 + i * groesse.X / n, y * (groesse.Y / 2 + 0.3), -0.45)).Position
			kugel("Laempchen", 0.55, p.X, p.Y, p.Z, rgb(255, 236, 170), M.Neon)
		end
	end
end

local zufall = 7
local function rnd() -- immer gleicher "Zufall", damit die Karte gleich bleibt
	zufall = (zufall * 16807) % 2147483647
	return zufall / 2147483647
end
local bunt = { rgb(255, 92, 150), rgb(255, 196, 60), rgb(92, 190, 250), rgb(160, 105, 245), rgb(90, 215, 150) }

-- Boden und unsichtbare Wände
teil("Boden", Vector3.new(260, 4, 260), CFrame.new(0, -2, 0), rgb(104, 178, 84), { Material = M.Grass })
for _, w in { { 0, 130, 260, 2 }, { 0, -130, 260, 2 }, { 130, 0, 2, 260 }, { -130, 0, 2, 260 } } do
	teil("Grenze", Vector3.new(w[3], 60, w[4]), CFrame.new(w[1], 30, w[2]), rgb(255, 255, 255), { Transparency = 1 })
end

-- Landschaft hinter der Grenze, damit die Welt nicht einfach aufhört
deko("Umland", Vector3.new(2000, 4, 2000), CFrame.new(0, -3, 0), rgb(92, 162, 78), M.Grass)
for i = 0, 21 do
	local w = i / 22 * math.pi * 2
	local weit = 220 + (i % 3) * 32
	local d = 90 + (i * 37 % 5) * 16
	kugel("Huegel", d, math.sin(w) * weit, -d * 0.24, math.cos(w) * weit, if i % 2 == 0 then rgb(96, 168, 88) else rgb(80, 150, 84), M.Grass, { CastShadow = false })
end

-- Holzzaun an der Grenze
for _, seite in { 0, 90, 180, 270 } do
	local dreh = CFrame.Angles(0, math.rad(seite), 0)
	for i = -10, 10 do
		deko("Zaunpfosten", Vector3.new(1.2, 5, 1.2), dreh * CFrame.new(i * 12.4, 2.5, 127), HOLZ, M.Wood)
	end
	for _, y in { 1.8, 3.8 } do
		deko("Zaunlatte", Vector3.new(252, 0.7, 0.5), dreh * CFrame.new(0, y, 127), rgb(174, 118, 76), M.WoodPlanks)
	end
end

-- Start und Wege
local weg = rgb(226, 208, 214)
teil("Weg", Vector3.new(16, 0.4, 74), CFrame.new(0, 0, 40), weg, { Material = M.Cobblestone })
teil("Weg", Vector3.new(96, 0.3, 12), CFrame.new(0, 0, 40), weg, { Material = M.Cobblestone })
local kante = rgb(255, 150, 198)
for _, x in { -8.3, 8.3 } do
	deko("Kante", Vector3.new(0.8, 0.7, 30), CFrame.new(x, 0.1, 18.8), kante, M.Concrete)
	deko("Kante", Vector3.new(0.8, 0.7, 16), CFrame.new(x, 0.1, 54.3), kante, M.Concrete)
end
for _, x in { -27.5, 27.5 } do
	for _, z in { 33.7, 46.3 } do
		deko("Kante", Vector3.new(38, 0.6, 0.8), CFrame.new(x, 0.1, z), kante, M.Concrete)
	end
end
dekoScheibe("StartRand", 0.56, 37, 0, 0, 78, kante, M.Concrete)
scheibe("StartPlatz", 0.6, 34, 0, 0, 78, rgb(246, 214, 230), { Material = M.Marble })
dekoScheibe("StartRing", 0.64, 22, 0, 0, 78, rgb(255, 120, 190), M.Neon)
dekoScheibe("StartMitte", 0.68, 20.6, 0, 0, 78, MARMOR, M.Marble)
local start = Instance.new("SpawnLocation")
start.Name = "Start"
start.Anchored = true
start.Neutral = true
start.Size = Vector3.new(10, 0.6, 10)
start.CFrame = CFrame.new(0, 0.5, 78)
start.Color = rgb(255, 172, 214)
start.Material = M.Marble
start.Parent = karte

-- Laternen, Bänke und Blumen am Weg
local function laterne(x, z)
	deko("LaterneFuss", Vector3.new(1.6, 1, 1.6), CFrame.new(x, 0.5, z), DUNKEL, M.Metal)
	dekoScheibe("LaterneMast", 9, 0.6, x, 5, z, DUNKEL, M.Metal)
	dekoScheibe("LaterneRing", 0.4, 2, x, 9.4, z, GOLD, M.Metal)
	leuchten(kugel("LaterneLicht", 2, x, 10.5, z, rgb(255, 226, 170), M.Neon), rgb(255, 214, 150), 22, 1)
	dekoScheibe("LaterneDach", 0.4, 2.4, x, 11.6, z, DUNKEL, M.Metal)
end
for _, x in { -11, 11 } do
	for _, z in { 30, 64 } do
		laterne(x, z)
	end
end
for _, x in { -35.5, 35.5 } do
	laterne(x, 31)
	laterne(x, 49)
end
local function bank(x, z, grad)
	local l = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(grad), 0)
	for i = 0, 2 do
		deko("BankSitz", Vector3.new(7, 0.3, 0.7), l * CFrame.new(0, 1.7, i * 0.8 - 0.8), HOLZ, M.Wood)
		deko("BankLehne", Vector3.new(7, 0.6, 0.25), l * CFrame.new(0, 2.5 + i * 0.75, 1.35), HOLZ, M.Wood)
	end
	for _, s in { -2.9, 2.9 } do
		deko("BankFuss", Vector3.new(0.4, 1.6, 2.2), l * CFrame.new(s, 0.8, 0), DUNKEL, M.Metal)
		deko("BankStrebe", Vector3.new(0.4, 2.8, 0.3), l * CFrame.new(s, 3, 1.55), DUNKEL, M.Metal)
	end
end
bank(-12, 21.5, 90); bank(12, 21.5, -90); bank(-12, 57, 90); bank(12, 57, -90)
local function blume(x, z, farbe)
	local h = 1.2 + rnd() * 0.6
	dekoScheibe("Stiel", h, 0.2, x, h / 2, z, rgb(70, 150, 70), M.Grass, { CastShadow = false })
	kugel("Bluete", 0.95, x, h, z, farbe, M.SmoothPlastic, { CastShadow = false })
	kugel("BlueteMitte", 0.5, x, h + 0.35, z, GOLD, M.SmoothPlastic, { CastShadow = false })
end
local function beet(x, z, breit, tief)
	deko("Beetrand", Vector3.new(breit + 0.8, 0.8, tief + 0.8), CFrame.new(x, 0.2, z), rgb(190, 176, 196), M.Concrete)
	deko("Erde", Vector3.new(breit, 0.9, tief), CFrame.new(x, 0.25, z), rgb(104, 72, 52), M.Ground)
	for i = 1, math.floor(breit * tief / 3) do
		blume(x + (rnd() - 0.5) * (breit - 1), z + (rnd() - 0.5) * (tief - 1), bunt[i % #bunt + 1])
	end
end
for _, x in { -25, 25 } do
	beet(x, 29.5, 16, 3.4)
	beet(x, 50.5, 16, 3.4)
end

-- Großer Kaugummi-Automat (links vom Start)
do
	local x, z = -36, 72
	scheibe("AutomatSockel", 1.4, 15, x, 0.7, z, MARMOR, { Material = M.Marble })
	scheibe("AutomatFuss", 7, 10, x, 4.9, z, rgb(222, 48, 78), { Material = M.Metal })
	dekoScheibe("AutomatRing", 0.8, 11.4, x, 8.5, z, GOLD, M.Metal)
	for i = 1, 84 do -- Kugeln im Glas
		local hoch = (i // 14) * 1.55 - 4.4
		local w, r = i * 2.4, (math.sqrt(7.4 ^ 2 - hoch ^ 2) - 1.5) * math.sqrt((i % 14 + 1) / 14)
		kugel("Kugel", 2.3, x + math.sin(w) * r, 15 + hoch, z + math.cos(w) * r, bunt[i % #bunt + 1], M.SmoothPlastic, { Reflectance = 0.08, CastShadow = false })
	end
	kugel("AutomatGlas", 15.5, x, 15, z, rgb(214, 238, 255), M.Glass, { Transparency = 0.72, CastShadow = false })
	dekoScheibe("AutomatDeckel", 1.6, 8.4, x, 21.9, z, rgb(222, 48, 78), M.Metal)
	kugel("AutomatKnauf", 2.4, x, 23.5, z, GOLD, M.Metal)
	local vorn = CFrame.new(x, 4.9, z) * CFrame.Angles(0, math.rad(-90), 0)
	deko("AutomatPlatte", Vector3.new(4.6, 5, 0.6), vorn * CFrame.new(0, 0, -5), rgb(214, 210, 222), M.Metal)
	deko("AutomatKlappe", Vector3.new(2.6, 1.6, 0.4), vorn * CFrame.new(0, -1.4, -5.3), DUNKEL, M.Metal)
	deko("AutomatGriff", Vector3.new(2.6, 0.6, 0.6), vorn * CFrame.new(0, 1, -5.5), GOLD, M.Metal)
end

-- Kaugummi-Brunnen (rechts vom Start)
do
	local x, z = 36, 72
	scheibe("BrunnenRand", 2.4, 20, x, 1.2, z, rgb(206, 196, 212), { Material = M.Brick })
	dekoScheibe("BrunnenSims", 0.5, 21, x, 2.5, z, MARMOR, M.Marble)
	dekoScheibe("BrunnenWasser", 0.56, 18, x, 2.55, z, rgb(255, 138, 200), M.Glass, { Transparency = 0.15 })
	dekoScheibe("BrunnenSaeule", 6, 2.4, x, 4.6, z, MARMOR, M.Marble)
	dekoScheibe("BrunnenSchale", 0.9, 9, x, 7.6, z, MARMOR, M.Marble)
	dekoScheibe("BrunnenWasser", 0.3, 8, x, 8, z, rgb(255, 138, 200), M.Glass, { Transparency = 0.15 })
	funkeln(kugel("BrunnenBlase", 4, x, 10, z, rgb(255, 120, 190), M.Glass, { Transparency = 0.25, Reflectance = 0.1 }), rgb(255, 190, 225), 5)
	for i = 0, 7 do -- Wasserstrahlen
		local w = i * math.pi / 4
		dekoScheibe("BrunnenStrahl", 5.2, 0.22, x + math.sin(w) * 4.3, 5.2, z + math.cos(w) * 4.3, rgb(255, 170, 215), M.Glass, { Transparency = 0.25, CastShadow = false })
	end
end

-- Arena: runder Platz mit Mauer und Eingang
local AX, AZ, R = 0, -45, 46
scheibe("ArenaBoden", 0.8, R * 2, AX, 0, AZ, rgb(176, 148, 214), { Material = M.Cobblestone })
dekoScheibe("ArenaRing", 0.84, 76, AX, 0, AZ, GOLD, M.Metal)
dekoScheibe("ArenaFlaeche", 0.88, 74.6, AX, 0, AZ, rgb(226, 208, 244), M.Marble)
scheibe("ArenaKreis", 0.9, 34, AX, 0, AZ, rgb(186, 112, 250), { Material = M.Neon })
dekoScheibe("ArenaMitte", 0.94, 32.4, AX, 0, AZ, rgb(160, 126, 206), M.Marble)
dekoScheibe("ArenaMitte", 0.98, 20, AX, 0, AZ, rgb(240, 226, 252), M.Marble)
dekoScheibe("ArenaMitte", 1.02, 9, AX, 0, AZ, rgb(255, 140, 200), M.Marble)
local N = 28
for i = 0, N - 1 do
	local w = (i + 0.5) / N * math.pi * 2 -- 0 zeigt zum Eingang (+Z)
	local abstand = math.min(w, math.pi * 2 - w)
	if abstand > 0.24 then
		local rosa = i % 2 == 0
		local lage = CFrame.new(AX, 0, AZ) * CFrame.Angles(0, w, 0) * CFrame.new(0, 4, R)
		teil("ArenaMauer", Vector3.new(10.6, 8, 2), lage, if rosa then rgb(238, 104, 162) else rgb(246, 232, 240), { Material = M.Brick })
		deko("MauerSockel", Vector3.new(10.8, 1.4, 2.8), lage * CFrame.new(0, -3.3, 0), rgb(146, 122, 172), M.Concrete)
		deko("MauerSims", Vector3.new(10.9, 0.7, 2.9), lage * CFrame.new(0, 4.2, 0), MARMOR, M.Marble)
		local kugelfarbe = if rosa then GOLD else rgb(96, 190, 250)
		teil("ArenaKugel", Vector3.new(3, 3, 3), lage * CFrame.new(0, 6, 0), kugelfarbe, { Shape = BALL, Reflectance = 0.15 })
		-- Säule zwischen zwei Mauerstücken
		local s = lage * CFrame.new(5.2, 0, 0)
		deko("Saeule", Vector3.new(2, 9.6, 3.2), s * CFrame.new(0, 0.8, 0), rgb(132, 78, 190), M.Brick)
		deko("SaeuleKappe", Vector3.new(2.8, 0.7, 4), s * CFrame.new(0, 5.8, 0), GOLD, M.Metal)
		-- Fahnen an jeder zweiten Mauer, innen
		if not rosa then
			deko("Fahne", Vector3.new(4, 5.4, 0.15), lage * CFrame.new(0, 0.9, -1.3), rgb(112, 56, 176), M.Fabric)
			deko("FahneStreifen", Vector3.new(4, 0.6, 0.2), lage * CFrame.new(0, -1.2, -1.32), GOLD, M.Fabric)
			local p = (lage * CFrame.new(0, 1.5, -1.3)).Position
			kugel("FahneBlase", 2, p.X, p.Y, p.Z, rgb(255, 128, 190), M.SmoothPlastic)
		end
	end
end
for _, x in { -11.5, 11.5 } do
	teil("ArenaPfosten", Vector3.new(4, 18, 4), CFrame.new(x, 9, AZ + R), rgb(140, 78, 205), { Material = M.Brick })
	deko("PfostenSockel", Vector3.new(5, 2, 5), CFrame.new(x, 1, AZ + R), MARMOR, M.Marble)
	deko("PfostenKappe", Vector3.new(5, 1, 5), CFrame.new(x, 15.2, AZ + R), GOLD, M.Metal)
	teil("ArenaPfostenKugel", Vector3.new(6, 6, 6), CFrame.new(x, 23.5, AZ + R), GOLD, { Shape = BALL, Reflectance = 0.2 })
	leuchten(deko("PfostenLicht", Vector3.new(0.5, 9, 0.3), CFrame.new(x, 8.2, AZ + R + 2.1), rgb(255, 130, 200), M.Neon), rgb(255, 130, 200), 16, 1)
end
teil("ArenaBogen", Vector3.new(30, 5, 4), CFrame.new(0, 18, AZ + R), rgb(140, 78, 205), { Material = M.Brick })
deko("BogenSims", Vector3.new(31, 0.8, 5), CFrame.new(0, 20.8, AZ + R), MARMOR, M.Marble)
deko("BogenLicht", Vector3.new(18.6, 0.35, 0.35), CFrame.new(0, 15.4, AZ + R + 1.6), rgb(255, 130, 200), M.Neon)
tafel("ArenaSchild", "EIER-ARENA", Vector3.new(17, 4.6, 0.8), CFrame.new(0, 18.2, AZ + R + 2.6) * CFrame.Angles(0, math.pi, 0))

-- Eier auf Podesten
local eier = Instance.new("Folder")
eier.Name = "Eier"
eier.Parent = karte
for i, ei in Config.Eier do
	local w = math.rad(180 + (i - (#Config.Eier + 1) / 2) * 42)
	local pos = CFrame.new(AX, 0, AZ) * CFrame.Angles(0, w, 0) * CFrame.new(0, 0, 32)
	scheibe("Podest", 2, 12, pos.X, 1, pos.Z, MARMOR, { Material = M.Marble })
	dekoScheibe("PodestStufe", 1.1, 14, pos.X, 0.6, pos.Z, rgb(132, 78, 190), M.Brick)
	dekoScheibe("PodestGold", 0.5, 12.5, pos.X, 1.75, pos.Z, GOLD, M.Metal)
	scheibe("PodestRing", 0.6, 9, pos.X, 2.2, pos.Z, ei.Farbe, { Material = M.Neon })
	dekoScheibe("PodestInnen", 0.66, 7.8, pos.X, 2.2, pos.Z, MARMOR, M.Marble)
	local e = teil(ei.Name, Vector3.new(6, 8, 6), CFrame.new(pos.X, 6.3, pos.Z), ei.Farbe, { Reflectance = 0.06 }, eier)
	local form = Instance.new("SpecialMesh")
	form.MeshType = Enum.MeshType.Sphere
	form.Parent = e
	leuchten(e, ei.Farbe, 16, 1.2)
	funkeln(e, ei.Farbe:Lerp(rgb(255, 255, 255), 0.5), 6)
	local fleck = ei.Farbe:Lerp(rgb(255, 255, 255), 0.65)
	for k = 0, 11 do
		local pw = k * math.pi / 6
		local hoehe = ({ 7.6, 4.9, 8.9, 6.2 })[k % 4 + 1]
		local r = 3 * math.sqrt(1 - ((hoehe - 6.3) / 4) ^ 2) - 0.3
		local d = if k % 2 == 0 then 1 else 1.4
		kugel("Punkt", d, pos.X + math.sin(pw) * r, hoehe, pos.Z + math.cos(pw) * r, fleck)
	end
end

-- Laden (links vom Weg)
local LX, LZ = -58, 40
teil("LadenBoden", Vector3.new(24, 0.8, 28), CFrame.new(LX, 0.1, LZ), rgb(196, 142, 96), { Material = M.WoodPlanks })
local wand = rgb(120, 196, 226)
teil("LadenRueckwand", Vector3.new(2, 14, 28), CFrame.new(LX - 11, 7, LZ), wand, { Material = M.Brick })
for _, z in { -13, 13 } do
	local s = math.sign(z)
	teil("LadenWand", Vector3.new(22, 14, 2), CFrame.new(LX, 7, LZ + z), wand, { Material = M.Brick })
	deko("WandSockel", Vector3.new(22.6, 1.4, 2.6), CFrame.new(LX, 0.9, LZ + z), rgb(150, 130, 170), M.Concrete)
	deko("WandPfosten", Vector3.new(1.6, 14, 2.6), CFrame.new(LX + 11, 7, LZ + z), MARMOR, M.Marble)
	-- Fenster außen
	deko("FensterRahmen", Vector3.new(9, 6.4, 0.5), CFrame.new(LX, 7.6, LZ + z + s), WEISS, M.Wood)
	deko("FensterGlas", Vector3.new(8, 5.4, 0.6), CFrame.new(LX, 7.6, LZ + z + s), rgb(170, 222, 250), M.Glass, { Reflectance = 0.25 })
	deko("FensterKreuz", Vector3.new(0.4, 5.4, 0.8), CFrame.new(LX, 7.6, LZ + z + s), WEISS, M.Wood)
	deko("FensterKreuz", Vector3.new(8, 0.4, 0.8), CFrame.new(LX, 7.6, LZ + z + s), WEISS, M.Wood)
end
for i = 0, 6 do
	local rot = i % 2 == 0
	local f = if rot then rgb(236, 72, 112) else rgb(255, 246, 248)
	teil("LadenDach", Vector3.new(27, 1.5, 4), CFrame.new(LX + 1.5, 14.7, LZ - 12 + i * 4), f, { Material = M.Fabric })
	-- Markise hängt vorne herunter
	deko("Markise", Vector3.new(6, 0.4, 4), CFrame.new(LX + 17.4, 13.6, LZ - 12 + i * 4) * CFrame.Angles(0, 0, math.rad(-26)), f, M.Fabric)
	deko("MarkiseRand", Vector3.new(0.4, 1.4, 3.9), CFrame.new(LX + 20, 11.7, LZ - 12 + i * 4), f, M.Fabric)
end
deko("DachKante", Vector3.new(0.8, 0.9, 28.6), CFrame.new(LX + 15.2, 15.5, LZ), GOLD, M.Metal)
tafel("LadenSchild", "LADEN", Vector3.new(18, 5.4, 0.8), CFrame.new(LX + 12, 19, LZ) * CFrame.Angles(0, math.rad(-90), 0))
for _, z in { -6, 6 } do
	deko("SchildStuetze", Vector3.new(0.6, 3, 0.6), CFrame.new(LX + 11.2, 16.4, LZ + z), DUNKEL, M.Metal)
	dekoScheibe("LampeKabel", 2.4, 0.2, LX - 1, 12.8, LZ + z, DUNKEL, M.Metal)
	leuchten(kugel("Lampe", 1.8, LX - 1, 11.2, LZ + z, rgb(255, 230, 176), M.Neon), rgb(255, 218, 160), 20, 1.3)
end
teil("LadenTheke", Vector3.new(4, 4, 16), CFrame.new(LX + 4, 2.3, LZ), rgb(168, 106, 70), { Material = M.WoodPlanks })
for i = -3, 3 do
	deko("ThekenLeiste", Vector3.new(0.3, 3.4, 0.4), CFrame.new(LX + 6.1, 2.4, LZ + i * 2.4), GOLD, M.Metal)
end
teil("Thekenplatte", Vector3.new(5, 0.6, 17), CFrame.new(LX + 4, 4.5, LZ), MARMOR, { Material = M.Marble })
deko("Kasse", Vector3.new(2, 1.5, 2.6), CFrame.new(LX + 3.6, 5.5, LZ + 5), DUNKEL, M.Metal)
deko("KasseBild", Vector3.new(0.3, 1.5, 2.2), CFrame.new(LX + 3.4, 7, LZ + 5) * CFrame.Angles(0, 0, math.rad(15)), rgb(120, 230, 190), M.Neon)
dekoScheibe("Bonbonschale", 0.7, 2.6, LX + 4, 5.1, LZ - 5, rgb(255, 255, 255), M.Glass, { Transparency = 0.3 })
for i = 0, 5 do
	kugel("Bonbon", 0.9, LX + 4 + math.sin(i * 1.05) * 0.75, 5.6 + (i % 2) * 0.3, LZ - 5 + math.cos(i * 1.05) * 0.75, bunt[i % 5 + 1])
end
-- Regale mit Kaugummi-Gläsern
for reihe = 0, 1 do
	deko("Regal", Vector3.new(4, 0.5, 21), CFrame.new(LX - 8, 3.1 + reihe * 4.3, LZ), HOLZ, M.WoodPlanks)
end
deko("Regal", Vector3.new(4, 0.5, 21), CFrame.new(LX - 8, 12, LZ), HOLZ, M.WoodPlanks)
for _, z in { -10.5, 10.5 } do
	deko("RegalSeite", Vector3.new(4, 9.4, 0.5), CFrame.new(LX - 8, 7.6, LZ + z), HOLZ, M.WoodPlanks)
end
for i, k in Config.Kaugummis do
	local reihe, spalte = (i - 1) // 5, (i - 1) % 5
	local x, y, z = LX - 7.8, 5 + reihe * 4.3, LZ - 8 + spalte * 4
	teil("KaugummiKugel", Vector3.new(2.5, 2.5, 2.5), CFrame.new(x, y - 0.35, z), k.Farbe, { Shape = BALL, Reflectance = 0.08 })
	dekoScheibe("Glas", 3.2, 3.1, x, y, z, rgb(226, 244, 255), M.Glass, { Transparency = 0.75, CastShadow = false })
	dekoScheibe("GlasDeckel", 0.4, 2.8, x, y + 1.7, z, GOLD, M.Metal)
end

-- Plopp-Platte (rechts vom Weg)
local PX, PZ = 56, 40
dekoScheibe("PloppStein", 0.7, 30, PX, 0.1, PZ, rgb(206, 190, 210), M.Cobblestone)
scheibe("PloppRand", 0.8, 20, PX, 0.2, PZ, rgb(226, 158, 40), { Material = M.Metal })
local platte = scheibe("PloppPlatte", 1, 16, PX, 0.2, PZ, rgb(255, 200, 60), { Material = M.Neon })
funkeln(platte, rgb(255, 226, 130), 8)
leuchten(platte, rgb(255, 204, 90), 24, 1)
dekoScheibe("PloppInnen", 1.06, 13.6, PX, 0.2, PZ, rgb(255, 214, 96), M.Marble)
dekoScheibe("PloppInnen", 1.12, 7, PX, 0.2, PZ, rgb(255, 130, 190), M.Marble)
for k = 0, 5 do
	local w = k * math.pi / 3 + 0.5
	local x, z = PX + math.sin(w) * 13, PZ + math.cos(w) * 13
	for j = 0, (k * 2) % 5 + 1 do -- Münzstapel
		scheibe("Muenze", 0.5, 2.6, x + (j % 2) * 0.15, 0.7 + j * 0.52, z, GOLD, { Material = M.Metal, CanCollide = j == 0 })
	end
end

-- Bäume, Lollis, Büsche und Steine
local gesetzt = 0
while gesetzt < 60 do
	local x, z = (rnd() - 0.5) * 236, (rnd() - 0.5) * 236
	local inArena = math.sqrt((x - AX) ^ 2 + (z - AZ) ^ 2) < R + 9
	local amWeg = math.abs(x) < 84 and z > 16 and z < 64 or math.abs(x) < 50 and z > 0 and z < 90
	if not inArena and not amWeg then
		gesetzt += 1
		local f = bunt[gesetzt % #bunt + 1]
		local art = gesetzt % 5
		if art == 0 then
			teil("Busch", Vector3.new(7, 7, 7), CFrame.new(x, 1.5, z), rgb(74, 146, 72), { Shape = BALL, Material = M.LeafyGrass })
			teil("Busch", Vector3.new(5, 5, 5), CFrame.new(x + 4, 1, z + 1), rgb(92, 168, 84), { Shape = BALL, Material = M.LeafyGrass })
			for k = 0, 5 do
				kugel("Beere", 0.7, x + math.sin(k) * 2.9, 3.2 + (k % 2) * 0.7, z + math.cos(k) * 2.6, f)
			end
		elseif art == 1 then
			deko("Stein", Vector3.new(4.5, 3, 4), CFrame.new(x, 1, z) * CFrame.Angles(0.2, rnd() * 6, 0.15), rgb(150, 146, 164), M.Slate)
			deko("Stein", Vector3.new(2.6, 2, 2.4), CFrame.new(x + 2.8, 0.7, z + 1.4) * CFrame.Angles(0.1, rnd() * 6, 0.3), rgb(168, 162, 180), M.Slate)
			blume(x - 2.8, z + 1.5, f)
			blume(x - 2, z + 2.6, f)
		elseif art == 2 then
			-- Laubbaum
			local h = 8 + rnd() * 4
			scheibe("Stamm", h, 2.2, x, h / 2, z, rgb(122, 82, 56), { Material = M.Wood })
			local gruen = if rnd() > 0.5 then rgb(82, 158, 74) else rgb(236, 130, 176)
			teil("Krone", Vector3.new(11, 11, 11), CFrame.new(x, h + 3, z), gruen, { Shape = BALL, Material = M.LeafyGrass })
			kugel("Krone", 8, x + 4, h + 1.5, z + 1.5, gruen:Lerp(rgb(0, 0, 0), 0.08), M.LeafyGrass)
			kugel("Krone", 8, x - 3.6, h + 2.2, z - 2, gruen:Lerp(rgb(255, 255, 255), 0.08), M.LeafyGrass)
			kugel("Krone", 7, x, h + 7, z + 0.6, gruen:Lerp(rgb(255, 255, 255), 0.14), M.LeafyGrass)
		else
			-- Riesen-Lolli mit Ringen
			local h = 8 + rnd() * 6
			scheibe("LolliStiel", h, 1, x, h / 2, z, WEISS, { Material = M.SmoothPlastic })
			local lage = CFrame.new(x, h + 3.6, z) * CFrame.Angles(0, rnd() * 1.6 + 0.8, 0)
			for k, d in { 9, 7, 5, 3, 1.4 } do
				local p = teil("Lolli", Vector3.new(1.5 + k * 0.1, d, d), lage, if k % 2 == 1 then f else WEISS, { Shape = ZYL, CanCollide = k == 1, Reflectance = 0.05 })
				p.CastShadow = k == 1
			end
			deko("Schleife", Vector3.new(2.4, 1, 0.5), lage * CFrame.new(0, -4.8, 0) * CFrame.Angles(0, math.rad(90), 0.2), f, M.Fabric)
		end
	end
end

karte.Parent = welt

-- Licht und Stimmung: später Nachmittag mit weichen, langen Schatten
local licht = spiel:GetService("Lighting")
licht.Technology = Enum.Technology.Future
licht.LightingStyle = Enum.LightingStyle.Realistic
licht.PrioritizeLightingQuality = true
licht.ClockTime = 15.6
licht.GeographicLatitude = 25
licht.Brightness = 2.6
licht.GlobalShadows = true
licht.ShadowSoftness = 0.3
licht.EnvironmentDiffuseScale = 1
licht.EnvironmentSpecularScale = 1
licht.Ambient = rgb(74, 66, 88)
licht.OutdoorAmbient = rgb(128, 120, 146)
local function effekt(klasse, werte)
	local e = Instance.new(klasse)
	for k, v in werte do
		e[k] = v
	end
	e.Parent = licht
end
effekt("Atmosphere", { Density = 0.26, Offset = 0.15, Color = rgb(214, 220, 244), Decay = rgb(246, 190, 196), Glare = 0.2, Haze = 1.1 })
effekt("BloomEffect", { Intensity = 0.45, Size = 24, Threshold = 1.6 })
effekt("ColorCorrectionEffect", { Saturation = 0.12, Contrast = 0.08, TintColor = rgb(255, 250, 244) })
effekt("SunRaysEffect", { Intensity = 0.06, Spread = 0.7 })

-- Scripts
local function script(klasse, name, datei, eltern)
	local s = Instance.new(klasse)
	s.Name = name
	s.Source = fs.readFile(datei)
	s.Parent = eltern
end
local lager = spiel:GetService("ReplicatedStorage")
script("ModuleScript", "Config", "src/gemeinsam/Config.luau", lager)
script("ModuleScript", "Tierbau", "src/gemeinsam/Tierbau.luau", lager)
script("Script", "Spiel", "src/server/Spiel.server.luau", spiel:GetService("ServerScriptService"))
script("LocalScript", "Ladebild", "src/erst/Ladebild.client.luau", spiel:GetService("ReplicatedFirst"))
local spielerOrdner = Instance.new("StarterPlayerScripts")
spielerOrdner.Parent = spiel:GetService("StarterPlayer")
script("LocalScript", "Oberflaeche", "src/client/Oberflaeche.client.luau", spielerOrdner)
spiel:GetService("Players").CharacterAutoLoads = true

fs.writeFile("KaugummiSimulator.rbxl", roblox.serializePlace(spiel))
print("Fertig: KaugummiSimulator.rbxl mit " .. #karte:GetDescendants() .. " Teilen")
