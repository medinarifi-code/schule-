-- HIMMEL: baut für jede Welt einen eigenen Himmel mit Wolken, Sonne oder Planeten.
-- Läuft nur beim Spieler, deshalb kann jeder einen anderen Himmel sehen.

local Lighting = game:GetService("Lighting")

local Config = require(script.Parent.Config)

local Himmel = {}

local rgb = Color3.fromRGB
-- Oben, Mitte und Unten sind die Farben vom Himmel
type Stil = {
	Oben: Color3, Mitte: Color3, Unten: Color3, Wolke: Color3, Schatten: Color3, Uhr: number, Hell: number,
	Innen: Color3, Aussen: Color3, Sonne: Color3?, Polarlicht: boolean?, Sterne: boolean?,
}
local STIL: { Stil } = {
	{
		Oben = rgb(70, 150, 255), Mitte = rgb(150, 205, 255), Unten = rgb(255, 205, 235),
		Wolke = rgb(255, 250, 253), Schatten = rgb(255, 205, 232), Uhr = 14, Hell = 2.6,
		Innen = rgb(120, 105, 130), Aussen = rgb(190, 175, 195), Sonne = rgb(255, 240, 170),
	},
	{
		Oben = rgb(25, 140, 235), Mitte = rgb(110, 210, 250), Unten = rgb(225, 250, 190),
		Wolke = rgb(255, 255, 250), Schatten = rgb(205, 238, 215), Uhr = 13, Hell = 2.7,
		Innen = rgb(100, 120, 100), Aussen = rgb(170, 188, 165), Sonne = rgb(255, 235, 120),
	},
	{
		Oben = rgb(40, 70, 170), Mitte = rgb(105, 165, 240), Unten = rgb(225, 245, 255),
		Wolke = rgb(245, 250, 255), Schatten = rgb(185, 215, 250), Uhr = 10, Hell = 2.2,
		Innen = rgb(115, 125, 155), Aussen = rgb(165, 182, 212), Sonne = rgb(255, 250, 225), Polarlicht = true,
	},
	{
		Oben = rgb(10, 6, 38), Mitte = rgb(62, 26, 120), Unten = rgb(165, 62, 185),
		Wolke = rgb(125, 75, 200), Schatten = rgb(80, 40, 150), Uhr = 13, Hell = 1.7,
		Innen = rgb(125, 100, 165), Aussen = rgb(140, 115, 185), Sterne = true,
	},
}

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
	luft.Density = 0.04
	luft.Offset = 0
	luft.Haze = 0
	luft.Glare = 0
	luft.Color = stil.Unten
	luft.Decay = stil.Unten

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

	local zufall = Random.new(nr * 7)
	local function zahl(von: number, bis: number): number
		return zufall:NextNumber(von, bis)
	end

	-- Dicke Comic-Wolken: am Himmel und unter der Insel
	for i = 1, 20 do
		local unten = i > 13
		local winkel = i * 2.4
		local weit = if unten then zahl(260, 480) else zahl(420, 760)
		local ort = mitte + Vector3.new(math.sin(winkel) * weit, if unten then zahl(-130, -80) else zahl(110, 330), math.cos(winkel) * weit)
		local dick = zahl(55, 85)
		for k = -2, 2 do
			local d = dick * (1 - math.abs(k) * 0.2)
			local seite = CFrame.new(ort) * CFrame.Angles(0, winkel, 0) * CFrame.new(k * dick * 0.52, d * 0.3, 0)
			teil("Wolke", Vector3.new(d, d, d), seite, if k == 2 or k == -2 then stil.Schatten:Lerp(stil.Wolke, 0.5) else stil.Wolke, Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		end
	end

	local sonne = stil.Sonne
	if sonne then
		local ort = CFrame.new(mitte + Vector3.new(380, 430, -690))
		teil("Sonne", Vector3.new(120, 120, 120), ort, sonne, Enum.Material.Neon, Enum.PartType.Ball)
		teil("SonneSchein", Vector3.new(175, 175, 175), ort, sonne, Enum.Material.Neon, Enum.PartType.Ball).Transparency = 0.75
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
	if stil.Sterne then
		for i = 1, 130 do
			local w, h = zahl(0, math.pi * 2), zahl(60, 860)
			local r = 880
			local d = if i % 9 == 0 then 11 else zahl(3, 6)
			local farbe = if i % 3 == 0 then rgb(255, 215, 245) else rgb(255, 255, 255)
			teil("Stern", Vector3.new(d, d, d), CFrame.new(mitte + Vector3.new(math.sin(w) * r, h, math.cos(w) * r)), farbe, Enum.Material.Neon, Enum.PartType.Ball)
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

	neu.Parent = workspace
end

return Himmel
