-- HIMMEL: baut für jede Welt einen eigenen Himmel mit Wolken, Sonne oder Planeten.
-- Läuft nur beim Spieler, deshalb kann jeder einen anderen Himmel sehen.

local Lighting = game:GetService("Lighting")

local Config = require(script.Parent.Config)
local Gelaende = require(script.Parent.Gelaende)

local Himmel = {}

local rgb = Color3.fromRGB
-- Oben, Mitte und Unten sind die Farben vom Himmel
type Stil = {
	Oben: Color3, Mitte: Color3, Unten: Color3, Wolke: Color3, Schatten: Color3, Uhr: number, Hell: number,
	Innen: Color3, Aussen: Color3, Wasser: Color3, Polarlicht: boolean?, Sterne: boolean?,
}
local STIL: { Stil } = {
	{
		Oben = rgb(58, 140, 250), Mitte = rgb(140, 200, 255), Unten = rgb(255, 214, 236),
		Wolke = rgb(255, 250, 253), Schatten = rgb(255, 205, 232), Uhr = 14.2, Hell = 2.8,
		Innen = rgb(110, 98, 120), Aussen = rgb(165, 155, 172), Wasser = rgb(255, 130, 190),
	},
	{
		Oben = rgb(30, 130, 225), Mitte = rgb(120, 205, 240), Unten = rgb(228, 244, 214),
		Wolke = rgb(255, 255, 250), Schatten = rgb(205, 238, 215), Uhr = 13, Hell = 2.9,
		Innen = rgb(88, 102, 90), Aussen = rgb(145, 160, 142), Wasser = rgb(38, 150, 165),
	},
	{
		Oben = rgb(46, 96, 196), Mitte = rgb(120, 178, 240), Unten = rgb(226, 242, 255),
		Wolke = rgb(245, 250, 255), Schatten = rgb(185, 215, 250), Uhr = 9.4, Hell = 2.3,
		Innen = rgb(108, 118, 146), Aussen = rgb(145, 162, 192), Wasser = rgb(30, 105, 175), Polarlicht = true,
	},
	{
		Oben = rgb(10, 6, 38), Mitte = rgb(62, 26, 120), Unten = rgb(165, 62, 185),
		Wolke = rgb(125, 75, 200), Schatten = rgb(80, 40, 150), Uhr = 13, Hell = 1.8,
		Innen = rgb(118, 96, 158), Aussen = rgb(132, 110, 176), Wasser = rgb(90, 60, 200), Sterne = true,
	},
}
Himmel.Stile = STIL

local ordner: Folder? = nil
local WEIT = 950

local function teil(name: string, groesse: Vector3, lage: CFrame, farbe: Color3, material: Enum.Material, form: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = groesse
	p.CFrame = lage
	p.Color = farbe
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	if form then
		p.Shape = form
	end
	p.Parent = ordner
	return p
end

local function effekt(klasse: string): any
	local e = Lighting:FindFirstChild(klasse)
	if not e then
		e = Instance.new(klasse)
		e.Name = klasse
		e.Parent = Lighting
	end
	return e
end

-- Eine eckige Wolke: flache Blöcke, unten etwas dunkler
local function blockWolke(stil: Stil, lage: CFrame, g: number)
	for i, t in { { 0, 0, 0, 62, 11, 30 }, { -15, 9, 2, 30, 12, 22 }, { 13, 7, -2, 26, 9, 20 }, { 2, -6, 0, 46, 4, 24 } } do
		local farbe = if i == 4 then stil.Schatten else stil.Wolke
		teil("Wolke", Vector3.new(t[4], t[5], t[6]) * g, lage * CFrame.new(t[1] * g, t[2] * g, t[3] * g), farbe, Enum.Material.SmoothPlastic)
	end
end

-- Die Galaxie: dunkler Himmel mit Farbverlauf, Sternen, Planeten und Felsbrocken
local function weltraum(stil: Stil, mitte: Vector3, zahl: (number, number) -> number)
	-- Rundherum 16 große Wände mit Farbverlauf und ein Deckel
	local verlauf = ColorSequence.new({
		ColorSequenceKeypoint.new(0, stil.Oben),
		ColorSequenceKeypoint.new(0.42, stil.Mitte),
		ColorSequenceKeypoint.new(0.66, stil.Unten),
		ColorSequenceKeypoint.new(1, stil.Unten),
	})
	for i = 0, 15 do
		local lage = CFrame.new(mitte) * CFrame.Angles(0, i * math.pi / 8, 0) * CFrame.new(0, 250, WEIT)
		local wand = teil("HimmelWand", Vector3.new(390, 1400, 2), lage, stil.Mitte, Enum.Material.Neon)
		local flaeche = Instance.new("SurfaceGui")
		flaeche.Name = "Verlauf"
		flaeche.Face = Enum.NormalId.Front
		flaeche.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		flaeche.CanvasSize = Vector2.new(200, 720)
		flaeche.LightInfluence = 0
		flaeche.MaxDistance = 5000
		local bild = Instance.new("Frame")
		bild.Name = "Bild"
		bild.Size = UDim2.fromScale(1, 1)
		bild.BorderSizePixel = 0
		bild.BackgroundColor3 = Color3.new(1, 1, 1)
		bild.Parent = flaeche
		local g = Instance.new("UIGradient")
		g.Color = verlauf
		g.Rotation = 90
		g.Parent = bild
		flaeche.Parent = wand
	end
	teil("HimmelDeckel", Vector3.new(2000, 2, 2000), CFrame.new(mitte + Vector3.new(0, 949, 0)), stil.Oben, Enum.Material.Neon)

	teil("HimmelBoden", Vector3.new(2000, 2, 2000), CFrame.new(mitte + Vector3.new(0, -445, 0)), stil.Unten, Enum.Material.Neon)

	-- Nebelwolken aus Blöcken unter der Insel
	for i = 1, 9 do
		local winkel, weit = i * 2.4, zahl(300, 480)
		blockWolke(stil, CFrame.new(mitte + Vector3.new(math.sin(winkel) * weit, zahl(-170, -110), math.cos(winkel) * weit)) * CFrame.Angles(0, winkel, 0), zahl(1.6, 2.4))
	end
	-- Felsbrocken schweben herum
	for i = 1, 26 do
		local winkel, weit, d = i * 2.4, zahl(310, 520), zahl(7, 26)
		local ort = CFrame.new(mitte + Vector3.new(math.sin(winkel) * weit, zahl(-60, 190), math.cos(winkel) * weit)) * CFrame.Angles(i, i * 2.2, i * 0.7)
		teil("Asteroid", Vector3.new(d, d * 0.8, d * 0.9), ort, rgb(96, 72, 150), Enum.Material.Slate)
		teil("Asteroid", Vector3.new(d * 0.6, d * 0.7, d * 0.6), ort * CFrame.new(d * 0.45, d * 0.2, 0) * CFrame.Angles(0, 0.6, 0.3), rgb(112, 86, 168), Enum.Material.Slate)
	end
	for i = 1, 130 do
		local w, h = zahl(0, math.pi * 2), zahl(60, 860)
		local r = 880
		local d = if i % 9 == 0 then 11 else zahl(3, 6)
		local farbe = if i % 3 == 0 then rgb(255, 215, 245) else rgb(255, 255, 255)
		teil("Stern", Vector3.new(d, d, d), CFrame.new(mitte + Vector3.new(math.sin(w) * r, h, math.cos(w) * r)) * CFrame.Angles(0.78, w, 0.78), farbe, Enum.Material.Neon)
	end
	for _, p in {
		{ -330, 330, -660, 230, rgb(255, 150, 90), rgb(255, 215, 150) },
		{ 420, 250, -560, 120, rgb(90, 200, 235), nil },
		{ 560, 380, 380, 170, rgb(235, 100, 170), rgb(200, 160, 255) },
		{ -600, 220, 330, 100, rgb(150, 230, 140), nil },
	} do
		local lage = CFrame.new(mitte + Vector3.new(p[1] :: number, p[2] :: number, p[3] :: number)) * CFrame.Angles(0.35, 0, 0.4)
		local d = p[4] :: number
		teil("Planet", Vector3.new(d, d, d), lage, p[5] :: Color3, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		if p[6] then
			for i, weit in { 2, 1.72 } do
				local ring = teil("PlanetRing", Vector3.new(3 + i, d * weit, d * weit), lage * CFrame.Angles(0, 0, math.pi / 2), (p[6] :: Color3):Lerp(Color3.new(1, 1, 1), i * 0.15), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
				ring.Transparency = 0.25
			end
		end
	end
end

function Himmel.setzen(nr: number)
	local stil = STIL[nr]
	local mitte = Config.Welten[nr].Ort
	if ordner then
		ordner:Destroy()
	end
	local neu = Instance.new("Folder")
	neu.Name = "Himmel"
	ordner = neu

	Lighting.ClockTime = stil.Uhr
	Lighting.Brightness = stil.Hell
	Lighting.Ambient = stil.Innen
	Lighting.OutdoorAmbient = stil.Aussen
	local luft = effekt("Atmosphere")
	luft.Density = if nr == 4 then 0.04 else 0.24
	luft.Offset = if nr == 4 then 0 else 0.15
	luft.Haze = if nr == 4 then 0 else 1.1
	luft.Glare = if nr == 4 then 0 else 0.25
	luft.Color = stil.Unten
	luft.Decay = stil.Mitte
	local terrain = workspace.Terrain
	terrain.WaterColor = stil.Wasser
	local zufall = Random.new(nr * 7)
	local function zahl(von: number, bis: number): number
		return zufall:NextNumber(von, bis)
	end

	if Gelaende.MitMeer[nr] then -- das Meer geht bis zum Horizont weiter
		teil("FernesMeer", Vector3.new(2000, 4, 2000), CFrame.new(mitte + Vector3.new(0, -24, 0)), stil.Wasser, Enum.Material.SmoothPlastic)
		for _, s in { { 0, -1000, 2000, 720 }, { 0, 1000, 2000, 720 }, { -1000, 0, 720, 1280 }, { 1000, 0, 720, 1280 } } do
			teil("FernesMeer", Vector3.new(s[3], 4, s[4]), CFrame.new(mitte + Vector3.new(s[1], Gelaende.Wasser - 2.4, s[2])), stil.Wasser, Enum.Material.SmoothPlastic)
		end
		for i = 1, 16 do -- Blockwolken rundherum
			local winkel, weit = i * 2.4, zahl(430, 800)
			blockWolke(stil, CFrame.new(mitte + Vector3.new(math.sin(winkel) * weit, zahl(190, 330), math.cos(winkel) * weit)) * CFrame.Angles(0, winkel + zahl(-0.4, 0.4), 0), zahl(0.9, 1.7))
		end
	else
		weltraum(stil, mitte, zahl)
	end

	if nr == 1 then -- Regenbogen hinter der Arena
		for i, farbe in { rgb(255, 105, 130), rgb(255, 180, 90), rgb(255, 235, 120), rgb(130, 225, 150), rgb(120, 190, 255), rgb(185, 140, 255) } do
			local r = 430 - i * 16
			for k = 0, 23 do
				local w = (k + 0.5) / 24 * math.pi
				local lage = CFrame.new(mitte + Vector3.new(-120, -60, -780)) * CFrame.Angles(0, 0, w) * CFrame.new(r, 0, 0)
				teil("Regenbogen", Vector3.new(16.5, r * math.pi / 24 + 5, 6), lage, farbe, Enum.Material.Neon).Transparency = 0.35
			end
		end
	end
	if stil.Polarlicht then
		for band = 0, 2 do
			for k = 0, 39 do
				local x = (k - 19.5) * 30
				local lage = CFrame.new(mitte + Vector3.new(x, 330 + band * 65 + math.sin(k * 0.33 + band) * 34, -720 + band * 50 + math.sin(k * 0.27 + band) * 70))
					* CFrame.Angles(0, -math.cos(k * 0.27 + band) * 0.55, 0)
				local farbe = rgb(90, 255, 180):Lerp(rgb(170, 110, 255), (band + k / 40) / 3)
				teil("Polarlicht", Vector3.new(36, 120 + math.sin(k * 1.9) * 26, 2), lage, farbe, Enum.Material.Neon).Transparency = 0.68
			end
		end
	end
	neu.Parent = workspace
end

return Himmel
