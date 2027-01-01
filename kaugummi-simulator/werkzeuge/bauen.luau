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

-- Boden und unsichtbare Wände
teil("Boden", Vector3.new(260, 4, 260), CFrame.new(0, -2, 0), rgb(135, 225, 130), { Material = Enum.Material.Grass })
for _, w in { { 0, 130, 260, 2 }, { 0, -130, 260, 2 }, { 130, 0, 2, 260 }, { -130, 0, 2, 260 } } do
	teil("Grenze", Vector3.new(w[3], 60, w[4]), CFrame.new(w[1], 30, w[2]), rgb(255, 255, 255), { Transparency = 1 })
end

-- Start und Wege
local weg = rgb(255, 222, 238)
teil("Weg", Vector3.new(16, 0.4, 74), CFrame.new(0, 0, 40), weg)
teil("Weg", Vector3.new(96, 0.3, 12), CFrame.new(0, 0, 40), weg)
scheibe("StartPlatz", 0.6, 34, 0, 0, 78, rgb(255, 185, 220))
local start = Instance.new("SpawnLocation")
start.Name = "Start"
start.Anchored = true
start.Neutral = true
start.Size = Vector3.new(10, 0.6, 10)
start.CFrame = CFrame.new(0, 0.5, 78)
start.Color = rgb(255, 255, 255)
start.Material = Enum.Material.SmoothPlastic
start.Parent = karte

-- Arena: runder Platz mit Mauer und Eingang
local AX, AZ, R = 0, -45, 46
scheibe("ArenaBoden", 0.8, R * 2, AX, 0, AZ, rgb(205, 170, 250))
scheibe("ArenaKreis", 0.9, 34, AX, 0, AZ, rgb(235, 215, 255))
local N = 28
for i = 0, N - 1 do
	local w = (i + 0.5) / N * math.pi * 2 -- 0 zeigt zum Eingang (+Z)
	local abstand = math.min(w, math.pi * 2 - w)
	if abstand > 0.24 then
		local farbe = if i % 2 == 0 then rgb(255, 120, 185) else rgb(255, 250, 252)
		local lage = CFrame.new(AX, 0, AZ) * CFrame.Angles(0, w, 0) * CFrame.new(0, 4, R)
		teil("ArenaMauer", Vector3.new(10.6, 8, 2), lage, farbe)
		teil("ArenaKugel", Vector3.new(3, 3, 3), lage * CFrame.new(0, 5, 0), if i % 2 == 0 then rgb(255, 225, 90) else rgb(130, 215, 255), { Shape = BALL })
	end
end
for _, x in { -11.5, 11.5 } do
	teil("ArenaPfosten", Vector3.new(4, 18, 4), CFrame.new(x, 9, AZ + R), rgb(150, 85, 225))
	teil("ArenaPfostenKugel", Vector3.new(6, 6, 6), CFrame.new(x, 23.5, AZ + R), rgb(255, 225, 90), { Shape = BALL })
end
teil("ArenaBogen", Vector3.new(30, 5, 4), CFrame.new(0, 18, AZ + R), rgb(150, 85, 225))

-- Eier auf Podesten
local eier = Instance.new("Folder")
eier.Name = "Eier"
eier.Parent = karte
for i, ei in Config.Eier do
	local w = math.rad(180 + (i - (#Config.Eier + 1) / 2) * 42)
	local pos = CFrame.new(AX, 0, AZ) * CFrame.Angles(0, w, 0) * CFrame.new(0, 0, 32)
	scheibe("Podest", 2, 12, pos.X, 1, pos.Z, rgb(255, 255, 255))
	scheibe("PodestRing", 0.6, 9, pos.X, 2.2, pos.Z, ei.Farbe)
	local e = teil(ei.Name, Vector3.new(6, 8, 6), CFrame.new(pos.X, 6.3, pos.Z), ei.Farbe, nil, eier)
	local form = Instance.new("SpecialMesh")
	form.MeshType = Enum.MeshType.Sphere
	form.Parent = e
	for k = 0, 5 do
		local pw = k * math.pi / 3
		local hoehe = if k % 2 == 0 then 7.4 else 5
		local r = 3 * math.sqrt(1 - ((hoehe - 6.3) / 4) ^ 2) - 0.25
		teil("Punkt", Vector3.new(1.3, 1.3, 1.3), CFrame.new(pos.X + math.sin(pw) * r, hoehe, pos.Z + math.cos(pw) * r), rgb(255, 255, 255), { Shape = BALL, CanCollide = false })
	end
end

-- Laden (links vom Weg)
local LX, LZ = -58, 40
teil("LadenBoden", Vector3.new(24, 0.8, 28), CFrame.new(LX, 0.1, LZ), rgb(255, 240, 200))
teil("LadenRueckwand", Vector3.new(2, 14, 28), CFrame.new(LX - 11, 7, LZ), rgb(120, 215, 255))
for _, z in { -13, 13 } do
	teil("LadenWand", Vector3.new(22, 14, 2), CFrame.new(LX, 7, LZ + z), rgb(120, 215, 255))
end
for i = 0, 6 do
	teil("LadenDach", Vector3.new(27, 1.5, 4), CFrame.new(LX + 1.5, 14.7, LZ - 12 + i * 4), if i % 2 == 0 then rgb(255, 95, 130) else rgb(255, 255, 255))
end
teil("LadenTheke", Vector3.new(4, 4, 16), CFrame.new(LX + 4, 2.3, LZ), rgb(255, 145, 190))
teil("Thekenplatte", Vector3.new(5, 0.6, 17), CFrame.new(LX + 4, 4.5, LZ), rgb(255, 255, 255))
for i, k in Config.Kaugummis do
	local reihe, spalte = (i - 1) // 5, (i - 1) % 5
	teil("KaugummiKugel", Vector3.new(3, 3, 3), CFrame.new(LX - 8, 5 + reihe * 4, LZ - 8 + spalte * 4), k.Farbe, { Shape = BALL })
end

-- Plopp-Platte (rechts vom Weg)
local PX, PZ = 56, 40
scheibe("PloppRand", 0.8, 20, PX, 0.2, PZ, rgb(215, 145, 25))
scheibe("PloppPlatte", 1, 16, PX, 0.2, PZ, rgb(255, 210, 60), { Material = Enum.Material.Neon })
for k = 0, 5 do
	local w = k * math.pi / 3 + 0.5
	scheibe("Muenze", 0.5, 2.6, PX + math.sin(w) * 13, 0.35, PZ + math.cos(w) * 13, rgb(255, 200, 45))
end

-- Lollis, Büsche und Zuckerstangen als Deko
local zufall = 7
local function rnd() -- immer gleicher "Zufall", damit die Karte gleich bleibt
	zufall = (zufall * 16807) % 2147483647
	return zufall / 2147483647
end
local bunt = { rgb(255, 105, 160), rgb(255, 205, 75), rgb(125, 215, 255), rgb(175, 125, 250), rgb(120, 230, 170) }
local gesetzt = 0
while gesetzt < 42 do
	local x, z = (rnd() - 0.5) * 240, (rnd() - 0.5) * 240
	local inArena = math.sqrt((x - AX) ^ 2 + (z - AZ) ^ 2) < R + 8
	local amWeg = math.abs(x) < 82 and z > 18 and z < 62 or math.abs(x) < 24 and z > 0
	if not inArena and not amWeg then
		gesetzt += 1
		local f = bunt[gesetzt % #bunt + 1]
		if gesetzt % 3 == 0 then
			teil("Busch", Vector3.new(7, 7, 7), CFrame.new(x, 1.5, z), rgb(95, 200, 110), { Shape = BALL })
			teil("Busch", Vector3.new(5, 5, 5), CFrame.new(x + 4, 1, z + 1), rgb(115, 215, 125), { Shape = BALL })
		else
			local h = 9 + rnd() * 6
			scheibe("LolliStiel", h, 1.2, x, h / 2, z, rgb(255, 255, 255))
			teil("Lolli", Vector3.new(8, 8, 8), CFrame.new(x, h + 3, z), f, { Shape = BALL })
		end
	end
end

karte.Parent = welt

-- Licht
local licht = spiel:GetService("Lighting")
licht.ClockTime = 13.5
licht.Brightness = 2.5
licht.Ambient = rgb(120, 110, 130)
licht.OutdoorAmbient = rgb(150, 145, 160)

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
local spielerOrdner = Instance.new("StarterPlayerScripts")
spielerOrdner.Parent = spiel:GetService("StarterPlayer")
script("LocalScript", "Oberflaeche", "src/client/Oberflaeche.client.luau", spielerOrdner)
spiel:GetService("Players").CharacterAutoLoads = true

fs.writeFile("KaugummiSimulator.rbxl", roblox.serializePlace(spiel))
print("Fertig: KaugummiSimulator.rbxl mit " .. #karte:GetDescendants() .. " Teilen")
