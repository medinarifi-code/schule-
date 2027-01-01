-- GELÄNDE: rechnet aus, wie hoch der Boden an jeder Stelle ist und woraus er besteht.
-- x und z werden von der Mitte der Welt aus gemessen. Die Mitte ist flach (Höhe 0).

local Gelaende = {}

Gelaende.Wasser = -2 -- so hoch steht das Wasser
Gelaende.Rand = 236 -- bis hierhin darf man laufen
Gelaende.Flach = 122 -- bis hierhin ist alles eben
Gelaende.MitMeer = { true, true, true, false }

type Platz = { X: number, Z: number, R: number, H: number }
-- Ebene Plätze für die großen Bauwerke: links, rechts, hinten
Gelaende.Plaetze = {
	{ { X = -152, Z = 78, R = 34, H = 3 }, { X = 150, Z = 50, R = 50, H = 2 }, { X = 138, Z = -100, R = 30, H = 6 } },
	{ { X = -152, Z = 78, R = 28, H = 3 }, { X = 150, Z = 50, R = 46, H = 2 }, { X = -138, Z = -100, R = 30, H = 6 } },
	{ { X = -152, Z = 78, R = 34, H = 3 }, { X = 150, Z = 50, R = 50, H = 1 }, { X = 138, Z = -100, R = 36, H = 8 } },
	{ { X = -152, Z = 78, R = 34, H = 3 }, { X = 150, Z = 50, R = 34, H = 3 }, { X = 138, Z = -100, R = 30, H = 6 } },
} :: { { Platz } }

-- Wege nach draußen (Punkt für Punkt)
local function wege(nr: number): { { { number } } }
	local s = if nr == 2 then -1 else 1 -- im Dschungel liegt der Tempel links
	return {
		{ { -9, 100 }, { -60, 108 }, { -110, 95 }, { -150, 80 } },
		{ { 9, 100 }, { 60, 106 }, { 100, 72 }, { 124, 50 } },
		{ { s * 76, 40 }, { s * 100, 0 }, { s * 118, -60 }, { s * 136, -94 } },
	}
end

local KRATER = { { -185, -60, 20 }, { -120, 140, 16 }, { 185, -20, 18 }, { 95, 165, 20 }, { -60, -165, 18 }, { 60, -160, 15 }, { -20, 180, 17 } }
local GIPFEL = { 12, 14, 14, 10 } -- nur sanfte Hügel: Die hohen Berge sind aus Blöcken gebaut

-- 0 unter a, 1 über b, dazwischen ganz weich
local function glatt(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local function mischen(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- Abstand von einem Punkt zu einer Strecke
local function streckenAbstand(x: number, z: number, a: { number }, b: { number }): number
	local dx, dz = b[1] - a[1], b[2] - a[2]
	local t = math.clamp(((x - a[1]) * dx + (z - a[2]) * dz) / (dx * dx + dz * dz), 0, 1)
	return math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2)
end

-- Wie weit ist der nächste Weg nach draußen weg?
function Gelaende.wegAbstand(nr: number, x: number, z: number): number
	local bestes = math.huge
	for _, weg in wege(nr) do
		for i = 1, #weg - 1 do
			bestes = math.min(bestes, streckenAbstand(x, z, weg[i], weg[i + 1]))
		end
	end
	return bestes
end

-- Mitte vom Fluss im Dschungel
function Gelaende.fluss(z: number): number
	return 150 + math.sin(z / 38) * 10
end

-- Wie tief im See oder Fluss ist man? 0 = draußen, 1 = mitten drin
local function see(nr: number, x: number, z: number): number
	if nr == 1 then
		return 1 - glatt(0.72, 1.05, math.sqrt(((x - 150) / 27) ^ 2 + ((z - 50) / 44) ^ 2))
	elseif nr == 2 and z > -74 then
		return 1 - glatt(8, 17, math.abs(x - Gelaende.fluss(z)))
	elseif nr == 3 then
		return 1 - glatt(0.9, 1.1, math.sqrt(((x - 150) / 34) ^ 2 + ((z - 50) / 40) ^ 2))
	end
	return 0
end

function Gelaende.hoehe(nr: number, x: number, z: number): number
	local r = math.sqrt(x * x + z * z)
	if r <= Gelaende.Flach then
		return 0
	end
	-- Sanfte Hügel
	local h = glatt(Gelaende.Flach, 168, r) * math.max(1.5, 7 + 15 * math.noise(x / 62, z / 62, nr * 7.3) + 4 * math.noise(x / 21, z / 21, nr * 3.1))
	-- Berge: hinten hoch, vorne zum Strand hin flach
	local hinten = glatt(-0.3, 0.62, -z / r)
	local zacken = 1 - math.abs(math.noise(x / 47, z / 47, nr * 11.7)) * 2
	local ring = glatt(160, 214, r) * (1 - glatt(232, 284, r))
	h += ring * hinten * GIPFEL[nr] * (0.5 + 0.6 * zacken + 0.35 * math.noise(x / 17, z / 17, nr + 0.5))
	if nr == 4 then
		for _, k in KRATER do
			local d = math.sqrt((x - k[1]) ^ 2 + (z - k[2]) ^ 2) / k[3]
			if d < 1.5 then
				h += (if d < 1 then mischen(-7, 4, d ^ 3) else 4 * (1 - glatt(1, 1.5, d)))
			end
		end
	end
	-- Felswand mit Wasserfall am Anfang vom Fluss
	if nr == 2 then
		local wand = (1 - glatt(24, 46, math.abs(x - 158))) * (if z < -74 then 1 else 0) * (1 - glatt(112, 150, -z))
		h = math.max(h, 34 * wand + 3 * math.noise(x / 9, z / 9, 2.2) * wand)
	end
	for _, p in Gelaende.Plaetze[nr] do
		local d = math.sqrt((x - p.X) ^ 2 + (z - p.Z) ^ 2)
		h = mischen(p.H, h, glatt(p.R, p.R + 26, d))
	end
	-- Wege sollen nicht zu steil sein
	h = mischen(math.min(h, 7), h, glatt(4, 16, Gelaende.wegAbstand(nr, x, z)))
	h = mischen(h, if nr == 3 then -0.5 else -10, see(nr, x, z))
	-- Draußen geht es ins Meer (oder in der Galaxie an die Kante)
	return mischen(h, if nr == 4 then -6 else -15, glatt(238, 286, r))
end

-- Die Insel der Galaxie schwebt: Darunter wird sie spitz
function Gelaende.unten(nr: number, x: number, z: number): number
	if nr ~= 4 then
		return -20
	end
	local r = math.sqrt(x * x + z * z)
	return -14 - 70 * math.max(0, 1 - (r / 284) ^ 2) + 9 * math.noise(x / 24, z / 24, 9.4)
end

function Gelaende.steil(nr: number, x: number, z: number): number
	local dx = Gelaende.hoehe(nr, x + 2, z) - Gelaende.hoehe(nr, x - 2, z)
	local dz = Gelaende.hoehe(nr, x, z + 2) - Gelaende.hoehe(nr, x, z - 2)
	return math.sqrt(dx * dx + dz * dz) / 4
end

-- Liegt hier etwas zum Spielen (Arena, Wege, Laden, Platte)? Dann kein hohes Gras.
function Gelaende.spielplatz(x: number, z: number, rand: number): boolean
	return math.sqrt(x * x + (z + 45) ^ 2) < 48 + rand
		or math.abs(x) < 9 + rand and z > 0 and z < 109
		or math.abs(x) < 50 + rand and math.abs(z - 40) < 7 + rand
		or math.sqrt(x * x + (z - 76) ^ 2) < 19 + rand
		or math.abs(x + 58) < 20 + rand and math.abs(z - 40) < 16 + rand
		or math.sqrt((x - 58) ^ 2 + (z - 40) ^ 2) < 14.5 + rand
		or math.sqrt(x * x + (z - 112) ^ 2) < 12 + rand
end

-- Name vom Boden-Material. Farben gelten für das ganze Spiel, darum hat jede Welt eigene.
function Gelaende.material(nr: number, x: number, z: number, h: number): string
	local r = math.sqrt(x * x + z * z)
	local pfad = Gelaende.spielplatz(x, z, 2.5) or Gelaende.wegAbstand(nr, x, z) < 5 and h > -1
	local steil = if r > Gelaende.Flach then Gelaende.steil(nr, x, z) else 0
	if nr == 1 then
		if pfad or h < 0.8 and r > Gelaende.Flach then
			return "Sand"
		end
		return if h > 44 + 6 * math.noise(x / 12, z / 12) then "Salt" elseif steil > 1.05 then "Limestone" else "Grass"
	elseif nr == 2 then
		if pfad then
			return "Ground"
		end
		return if h < 0.5 and r > Gelaende.Flach then "Mud" elseif steil > 1.05 then "Rock" else "LeafyGrass"
	elseif nr == 3 then
		if see(3, x, z) > 0.5 then
			return "Ice"
		elseif pfad then
			return "Pavement"
		end
		return if steil > 1.15 or h < -1 then "Glacier" else "Snow"
	end
	if pfad then
		return "Asphalt"
	elseif r > Gelaende.Flach and math.abs(math.noise(x / 34, z / 34, 5.5)) < 0.013 and steil < 0.5 then
		return "CrackedLava"
	end
	return if steil > 0.95 then "Basalt" else "Slate"
end

Gelaende.Farben = {
	Grass = Color3.fromRGB(96, 190, 78), Sand = Color3.fromRGB(255, 226, 196), Limestone = Color3.fromRGB(240, 172, 200), Salt = Color3.fromRGB(255, 246, 250),
	LeafyGrass = Color3.fromRGB(96, 176, 62), Ground = Color3.fromRGB(150, 110, 70), Rock = Color3.fromRGB(128, 122, 112), Mud = Color3.fromRGB(122, 92, 62),
	Snow = Color3.fromRGB(238, 246, 255), Glacier = Color3.fromRGB(140, 196, 240), Ice = Color3.fromRGB(168, 218, 250), Pavement = Color3.fromRGB(178, 202, 226),
	Slate = Color3.fromRGB(104, 78, 160), Basalt = Color3.fromRGB(62, 44, 108), Asphalt = Color3.fromRGB(122, 100, 176), CrackedLava = Color3.fromRGB(80, 225, 255),
} :: { [string]: Color3 }

return Gelaende
