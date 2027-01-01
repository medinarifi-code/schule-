-- OBERFLÄCHE (Spieler): Knöpfe, Laden, Rucksack, die Blase und die Tiere.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Tierbau = require(ReplicatedStorage:WaitForChild("Tierbau"))
local Eibau = require(ReplicatedStorage:WaitForChild("Eibau"))
local Himmel = require(ReplicatedStorage:WaitForChild("Himmel"))
local Effekte = require(ReplicatedStorage:WaitForChild("Effekte"))
local ereignisse = ReplicatedStorage:WaitForChild("Ereignisse")
local tippen = ereignisse:WaitForChild("Tippen") :: RemoteEvent
local kaufen = ereignisse:WaitForChild("Kaufen") :: RemoteEvent
local tierAktion = ereignisse:WaitForChild("TierAktion") :: RemoteEvent
local tierListe = ereignisse:WaitForChild("TierListe") :: RemoteEvent
local meldung = ereignisse:WaitForChild("Meldung") :: RemoteEvent
local eiGeoeffnet = ereignisse:WaitForChild("EiGeoeffnet") :: RemoteEvent
local plopp = ereignisse:WaitForChild("Plopp") :: RemoteEvent
local eierListe = ereignisse:WaitForChild("EierListe") :: RemoteEvent
local weltReise = ereignisse:WaitForChild("WeltReise") :: RemoteEvent
local weltFenster = ereignisse:WaitForChild("WeltFenster") :: RemoteEvent
local geschenk = ereignisse:WaitForChild("Geschenk") :: RemoteEvent

local ich = Players.LocalPlayer
local PINK = Color3.fromRGB(255, 85, 165)
local DUNKEL = Color3.fromRGB(20, 21, 34) -- Umrisse
local TAFEL = Color3.fromRGB(33, 36, 56) -- Fenster und Anzeigen
local KARTE = Color3.fromRGB(52, 57, 86) -- Karten in den Fenstern
local GRUEN = Color3.fromRGB(45, 175, 85)
local ROT = Color3.fromRGB(225, 65, 80)
local BLAU = Color3.fromRGB(60, 135, 240)
local GOLD = Color3.fromRGB(255, 200, 60)
local ORANGE = Color3.fromRGB(255, 150, 40)
local GRAU = Color3.fromRGB(104, 109, 134)
local HELLGRAU = Color3.fromRGB(176, 184, 212)
local WEISS = Color3.new(1, 1, 1)
local SCHRIFT = Enum.Font.BuilderSansExtraBold

local function wert(name: string): number
	return (ich:GetAttribute(name) or 0) :: number
end

-- Bau-Helfer ---------------------------------------------------------------------
local bild = Instance.new("ScreenGui")
bild.Name = "KaugummiOberflaeche"
bild.ResetOnSpawn = false
bild.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Effekte.tonAn(bild)
local ton = Effekte.ton

local function neu(klasse: string, eltern: Instance, werte: { [string]: any }): any
	local o = Instance.new(klasse) :: any
	for k, v in werte do
		o[k] = v
	end
	if o:IsA("GuiObject") then
		o.BorderSizePixel = 0
	end
	o.Parent = eltern
	return o
end

local function rund(o: Instance, radius: number)
	neu("UICorner", o, { CornerRadius = UDim.new(0, radius) })
end

local function rand(o: Instance, farbe: Color3, dicke: number)
	neu("UIStroke", o, { Color = farbe, Thickness = dicke, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

-- Farbverlauf; die Farben werden mit der Hintergrundfarbe gemischt
local function verlauf(o: Instance, farben: ColorSequence, drehung: number)
	neu("UIGradient", o, { Color = farben, Rotation = drehung })
end
-- Glatte Farbe und unten eine dicke, dunkle Kante: so sieht eine Fläche aus wie ein 3D-Block
local function kante(o: Instance, anteil: number)
	neu("UIGradient", o, { Rotation = 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, WEISS),
		ColorSequenceKeypoint.new(1 - anteil, WEISS),
		ColorSequenceKeypoint.new(1.002 - anteil, Color3.fromRGB(170, 170, 184)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(170, 170, 184)),
	}) })
end
local function kontur(o: Instance, farbe: Color3, dicke: number)
	neu("UIStroke", o, { Color = farbe, Thickness = dicke, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
end

local function text(eltern: Instance, inhalt: string, groesse: number, werte: { [string]: any }): TextLabel
	local alle: { [string]: any } = {
		BackgroundTransparency = 1, Text = inhalt, TextSize = groesse, Font = SCHRIFT, TextColor3 = WEISS,
	}
	for k, v in werte do
		alle[k] = v
	end
	return neu("TextLabel", eltern, alle)
end

local function knopf(eltern: Instance, inhalt: string, groesse: number, farbe: Color3, werte: { [string]: any }): TextButton
	local alle: { [string]: any } = {
		BackgroundColor3 = farbe, Text = inhalt, TextSize = groesse, Font = SCHRIFT, TextColor3 = WEISS,
	}
	for k, v in werte do
		alle[k] = v
	end
	-- Mitte als Ankerpunkt, damit der Knopf beim Drücken schön schrumpft
	if not werte.AnchorPoint then
		local p, g = alle.Position :: UDim2, alle.Size :: UDim2
		alle.AnchorPoint = Vector2.new(0.5, 0.5)
		alle.Position = UDim2.fromOffset(p.X.Offset + g.X.Offset / 2, p.Y.Offset + g.Y.Offset / 2)
	end
	alle.AutoButtonColor = false
	local k = neu("TextButton", eltern, alle)
	rund(k, 8)
	kante(k, math.clamp(6 / (alle.Size :: UDim2).Y.Offset, 0.06, 0.13))
	rand(k, DUNKEL, if groesse >= 20 then 3 else 2)
	kontur(k, DUNKEL, math.max(1.2, groesse / 16))
	local normal = alle.Size :: UDim2
	local function gross(faktor: number)
		return function()
			TweenService:Create(k, TweenInfo.new(0.1), {
				Size = UDim2.fromOffset(normal.X.Offset * faktor, normal.Y.Offset * faktor),
			}):Play()
		end
	end
	k.MouseEnter:Connect(gross(1.05))
	k.MouseLeave:Connect(gross(1))
	k.MouseButton1Down:Connect(gross(0.9))
	k.MouseButton1Up:Connect(function() -- kurz wackeln, wenn man loslässt
		gross(1)()
		k.Rotation = -4
		TweenService:Create(k, TweenInfo.new(0.4, Enum.EasingStyle.Elastic), { Rotation = 0 }):Play()
	end)
	return k
end

-- EIGENE SYMBOLE: kleine 3D-Bilder aus Blöcken statt Emojis.
-- Jeder Block: Breite, Höhe, Tiefe, x, y, z, Farbe, gedreht um (Grad), rund?
local function f3(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
type Stein = { any }
local GELB, HOLZ, BLATT, EIS = f3(255, 200, 60), f3(150, 98, 62), f3(80, 200, 90), f3(225, 242, 255)
local SYMBOLE: { [string]: { Stein } } = {
	Laden = { -- Einkaufswagen
		{ 2.5, 0.26, 2, -0.2, 0.95, 0, f3(205, 212, 228) }, { 2.9, 1.3, 0.24, -0.2, 1.9, -1, f3(240, 244, 252) }, { 2.9, 1.3, 0.24, -0.2, 1.9, 1, f3(205, 212, 228) },
		{ 0.24, 1.3, 2, 1.2, 1.9, 0, f3(225, 230, 242) }, { 0.24, 1.3, 2, -1.6, 1.9, 0, f3(225, 230, 242) }, { 1, 0.3, 1.9, 1.7, 2.75, 0, f3(235, 70, 85) },
		{ 0.5, 0.5, 0.4, 0.8, 0.45, -0.7, DUNKEL }, { 0.5, 0.5, 0.4, -1.2, 0.45, -0.7, DUNKEL }, { 0.5, 0.5, 0.4, 0.8, 0.45, 0.8, DUNKEL },
		{ 1, 1.2, 1, 0.5, 2.5, 0, f3(255, 120, 185), 8 }, { 1, 1, 1, -0.8, 2.5, 0.1, GELB, -10 },
	},
	Tiere = { -- Pfote
		{ 2, 1.5, 0.8, 0, 1.2, 0, WEISS }, { 1.3, 0.6, 0.8, 0, 2.05, 0, WEISS }, { 0.72, 1, 0.8, 1.5, 2.1, 0, WEISS, -14 }, { 0.72, 1, 0.8, -1.5, 2.1, 0, WEISS, 14 },
		{ 0.72, 1.05, 0.8, 0.56, 3.1, 0, WEISS, -4 }, { 0.72, 1.05, 0.8, -0.56, 3.1, 0, WEISS, 4 },
		{ 1.3, 0.9, 0.1, 0, 1.2, -0.45, f3(255, 150, 185) }, { 0.4, 0.5, 0.1, 0.56, 3.1, -0.45, f3(255, 150, 185) }, { 0.4, 0.5, 0.1, -0.56, 3.1, -0.45, f3(255, 150, 185) },
	},
	Welten = { -- Weltkugel aus Blöcken
		{ 3.2, 1.9, 1.9, 0, 1.95, 0, f3(70, 160, 250) }, { 1.9, 3.2, 1.9, 0, 1.95, 0, f3(70, 160, 250) }, { 1.9, 1.9, 3.2, 0, 1.95, 0, f3(70, 160, 250) }, { 2.7, 2.7, 2.7, 0, 1.95, 0, f3(60, 145, 235) },
		{ 1.1, 0.9, 0.3, 0.3, 2.5, -1.55, BLATT }, { 0.6, 0.8, 0.3, -0.5, 1.6, -1.55, BLATT }, { 1.3, 0.3, 1, 0.2, 3.5, 0, BLATT }, { 0.5, 0.9, 0.4, 1, 1.5, -1.25, BLATT }, { 0.3, 0.8, 1, 1.55, 2.1, 0, BLATT },
	},
	Geschenk = {
		{ 2.5, 1.8, 2.5, 0, 1.3, 0, f3(255, 236, 245) }, { 2.9, 0.7, 2.9, 0, 2.5, 0, WEISS }, { 0.6, 1.9, 2.6, 0, 1.3, 0, f3(255, 70, 100) }, { 2.6, 1.9, 0.6, 0, 1.3, 0, f3(255, 70, 100) },
		{ 0.6, 0.75, 3, 0, 2.5, 0, f3(255, 70, 100) }, { 3, 0.75, 0.6, 0, 2.5, 0, f3(255, 70, 100) }, { 1, 0.7, 0.5, 0.6, 3.2, 0, f3(255, 70, 100), 28 }, { 1, 0.7, 0.5, -0.6, 3.2, 0, f3(255, 70, 100), -28 },
	},
	Muenze = { { 0.6, 3.6, 3.6, 0, 1.95, 0, f3(240, 165, 30), 0, true }, { 0.7, 2.8, 2.8, 0, 1.95, 0, f3(255, 215, 80), 0, true }, { 0.5, 1.5, 0.2, 0, 1.95, -0.4, f3(240, 165, 30) }, { 1, 0.4, 0.2, 0, 2.5, -0.4, f3(240, 165, 30) } },
	Muenzen = {
		{ 0.5, 2.2, 2.2, 0.9, 1, 0.3, f3(240, 165, 30), 90, true }, { 0.5, 2.1, 2.1, 0.9, 1.55, 0.3, f3(255, 210, 75), 90, true }, { 0.5, 2.2, 2.2, 0.8, 2.1, 0.3, f3(240, 165, 30), 90, true }, { 0.5, 2.1, 2.1, 0.9, 2.65, 0.3, f3(255, 210, 75), 90, true },
		{ 0.5, 2.2, 2.2, -1, 1, -0.4, f3(240, 165, 30), 90, true }, { 0.5, 2.1, 2.1, -1, 1.55, -0.4, f3(255, 210, 75), 90, true },
	},
	Blitz = { { 1, 1.9, 0.6, -0.35, 2.8, 0, GELB, 24 }, { 2, 0.7, 0.6, 0, 1.95, 0, GELB }, { 0.8, 1.9, 0.6, 0.35, 1.1, 0, GELB, 24 } },
	Haken = { { 0.8, 1.7, 0.7, 0.85, 1.5, 0, f3(90, 235, 120), 45 }, { 0.8, 3, 0.7, -0.5, 2, 0, f3(90, 235, 120), -38 } },
	Welt1 = { -- Bonbon
		{ 2, 2, 1.6, 0, 1.95, 0, f3(255, 90, 150) }, { 0.5, 2.05, 1.65, 0, 1.95, 0, WEISS }, { 0.8, 1, 0.9, 1.35, 1.95, 0, f3(255, 190, 220) }, { 0.8, 1, 0.9, -1.35, 1.95, 0, f3(255, 190, 220) },
		{ 0.5, 1.8, 1.2, 1.9, 1.95, 0, f3(255, 90, 150) }, { 0.5, 1.8, 1.2, -1.9, 1.95, 0, f3(255, 90, 150) },
	},
	Welt2 = { -- Palme
		{ 3, 0.6, 2.4, 0, 0.4, 0, f3(235, 205, 140) }, { 0.55, 1.3, 0.55, 0.1, 1.2, 0, HOLZ }, { 0.5, 1.3, 0.5, -0.05, 2.2, 0, f3(175, 120, 78), 8 },
		{ 1.9, 0.4, 0.8, 1, 3, 0, BLATT, -18 }, { 1.9, 0.4, 0.8, -1, 3, 0, BLATT, 18 }, { 0.8, 0.4, 1.9, 0, 3.05, -0.9, f3(60, 175, 75) }, { 1, 0.5, 1, 0, 3.25, 0, f3(110, 220, 110) }, { 0.45, 0.45, 0.45, 0.4, 2.65, -0.4, f3(100, 64, 42) },
	},
	Welt3 = { -- Schneemann
		{ 2.1, 1.7, 2, 0, 1, 0, EIS }, { 1.6, 1.4, 1.6, 0, 2.5, 0, WEISS }, { 1.75, 0.35, 1.75, 0, 1.9, 0, f3(235, 60, 85) }, { 0.2, 0.3, 0.1, 0.35, 2.75, -0.82, DUNKEL }, { 0.2, 0.3, 0.1, -0.35, 2.75, -0.82, DUNKEL },
		{ 0.25, 0.25, 0.7, 0, 2.45, -1.1, f3(255, 140, 40) }, { 2, 0.2, 2, 0, 3.25, 0, DUNKEL }, { 1.2, 0.7, 1.2, 0, 3.65, 0, f3(52, 54, 78) },
	},
	Welt4 = { -- Rakete
		{ 1.3, 2, 1.3, 0, 1.8, 0, WEISS }, { 1.35, 0.3, 1.35, 0, 1.15, 0, f3(240, 60, 95) }, { 1, 0.5, 1, 0, 3, 0, f3(240, 60, 95) }, { 0.55, 0.5, 0.55, 0, 3.45, 0, f3(255, 100, 125) }, { 0.7, 0.7, 0.15, 0, 2.1, -0.68, f3(90, 215, 255) },
		{ 0.5, 1, 0.3, 0.9, 0.95, 0, f3(240, 60, 95) }, { 0.5, 1, 0.3, -0.9, 0.95, 0, f3(240, 60, 95) }, { 0.8, 0.5, 0.8, 0, 0.5, 0, GELB }, { 0.5, 0.5, 0.5, 0, 0.1, 0, f3(255, 130, 50) },
	},
}
local function bildKamera(v: any, hoch: number, weg: number)
	v.BackgroundTransparency = 1
	v.Ambient = f3(190, 190, 200)
	v.LightColor = WEISS
	v.LightDirection = Vector3.new(-1, -1, 1)
	local kamera = Instance.new("Camera")
	kamera.FieldOfView = 40
	kamera.CFrame = CFrame.lookAt(Vector3.new(3.2, hoch + 1.65, -7.4) * Vector3.new(weg, 1, weg), Vector3.new(0, hoch, 0))
	kamera.Parent = v
	v.CurrentCamera = kamera
end
local function symbol(eltern: Instance, art: string, werte: { [string]: any }): ViewportFrame
	local v = neu("ViewportFrame", eltern, werte)
	v.Name = "Symbol"
	bildKamera(v, 1.95, 1)
	for _, s in SYMBOLE[art] do
		local p = Instance.new("Part")
		p.Anchored = true
		p.Material = Enum.Material.SmoothPlastic
		p.Size = Vector3.new(s[1], s[2], s[3])
		p.Color = s[7]
		p.CFrame = CFrame.new(s[4], s[5], s[6]) * CFrame.Angles(0, 0, math.rad(s[8] or 0))
		if s[9] then
			p.Shape = Enum.PartType.Cylinder
			if s[8] == 0 then -- steht aufrecht und schaut nach vorne
				p.CFrame *= CFrame.Angles(0, math.rad(90), 0)
			end
		end
		p.Parent = v
	end
	return v
end

-- Alles wird auf kleinen Handys automatisch kleiner
local skalen: { UIScale } = {}
local fensterGroesse = 1
local function skalieren(o: Instance)
	table.insert(skalen, neu("UIScale", o, {}))
end
local function groesseAnpassen()
	local kamera = workspace.CurrentCamera
	if not kamera then
		return
	end
	local v = kamera.ViewportSize
	local s = math.clamp(math.min(v.X / 1150, v.Y / 640), 0.5, 1.5)
	for _, skala in skalen do
		skala.Scale = s
	end
	fensterGroesse = s
end

-- Oben: Balken für die Blase --------------------------------------------------------
local oben = neu("Frame", bild, {
	Name = "Oben", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(440, 84), BackgroundTransparency = 1,
})
skalieren(oben)
local balken = neu("Frame", oben, { Size = UDim2.fromOffset(440, 46), BackgroundColor3 = TAFEL, BackgroundTransparency = 0.1, ClipsDescendants = true })
rund(balken, 10)
rand(balken, DUNKEL, 4)
local fuellung = neu("Frame", balken, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = PINK })
rund(fuellung, 10)
kante(fuellung, 0.18)
local balkenText = text(balken, "", 24, { Size = UDim2.fromScale(1, 1), ZIndex = 3, TextColor3 = WEISS })
kontur(balkenText, DUNKEL, 2)
local balkenBlase = neu("Frame", oben, { Position = UDim2.fromOffset(-22, -7), Size = UDim2.fromOffset(60, 60), BackgroundColor3 = PINK, ZIndex = 4 })
rund(balkenBlase, 30)
rand(balkenBlase, DUNKEL, 4)
verlauf(balkenBlase, ColorSequence.new(WEISS, Color3.fromRGB(195, 180, 210)), 60)
local blasenGlanz = neu("Frame", balkenBlase, { Position = UDim2.fromOffset(13, 11), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = WEISS, BackgroundTransparency = 0.15 })
rund(blasenGlanz, 8)
local hinweis = text(oben, "", 18, {
	Position = UDim2.fromOffset(20, 54), Size = UDim2.fromOffset(400, 32), TextColor3 = WEISS,
	BackgroundTransparency = 0.25, BackgroundColor3 = TAFEL,
})
rund(hinweis, 8)

-- Links: Münzen und Knöpfe --------------------------------------------------------------
local links = neu("Frame", bild, {
	Name = "Links", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.4, 0),
	Size = UDim2.fromOffset(200, 280), BackgroundTransparency = 1,
})
skalieren(links)
local muenzFeld = neu("Frame", links, { Size = UDim2.fromOffset(196, 58), BackgroundColor3 = TAFEL, BackgroundTransparency = 0.08 })
kante(muenzFeld, 0.1)
rund(muenzFeld, 10)
rand(muenzFeld, DUNKEL, 4)
local muenze = symbol(muenzFeld, "Muenze", { Position = UDim2.fromOffset(2, 0), Size = UDim2.fromOffset(54, 54) })
local muenzText = text(muenzFeld, "0", 31, { Position = UDim2.fromOffset(60, 0), Size = UDim2.fromOffset(120, 54), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Color3.fromRGB(255, 226, 110) })
kontur(muenzText, DUNKEL, 2.5)
-- Runder roter Punkt: hier gibt es etwas Neues
local function punkt(eltern: Instance): Frame
	local p = neu("Frame", eltern, { Name = "Punkt", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(86, 6), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Color3.fromRGB(255, 50, 70), Visible = false, ZIndex = 5 })
	rund(p, 8)
	rand(p, DUNKEL, 3)
	text(p, "!", 23, { Size = UDim2.fromScale(1, 1), TextColor3 = WEISS, ZIndex = 6 })
	return p
end
local function iconKnopf(name: string, art: string, farbe: Color3, x: number, y: number): (TextButton, Frame)
	local k = knopf(links, name, 21, farbe, {
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(92, 92), TextYAlignment = Enum.TextYAlignment.Bottom,
	})
	neu("UIPadding", k, { PaddingBottom = UDim.new(0, 9) })
	symbol(k, art, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(46, 35), Size = UDim2.fromOffset(74, 70), ZIndex = 2 })
	return k, punkt(k)
end
local ladenKnopf, ladenPunkt = iconKnopf("Laden", "Laden", GRUEN, 0, 76)
local tiereKnopf, tierePunkt = iconKnopf("Tiere", "Tiere", BLAU, 104, 76)
local weltenKnopf, weltenPunkt = iconKnopf("Welten", "Welten", ORANGE, 0, 182)
local geschenkKnopf, geschenkPunkt = iconKnopf("Geschenk", "Geschenk", PINK, 104, 182)

-- Unten: der große Tipp-Knopf -----------------------------------------------------------
local tippKnopf = knopf(bild, "TIPPEN!", 40, PINK, {
	Name = "TippKnopf", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -22), Size = UDim2.fromOffset(280, 104),
})
skalieren(tippKnopf)

-- Meldungen ---------------------------------------------------------------------------------
local meldungText = text(bild, "", 24, {
	AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0.82, 0), Size = UDim2.fromOffset(560, 50),
	BackgroundTransparency = 0, BackgroundColor3 = GRUEN, TextColor3 = WEISS, Visible = false, ZIndex = 20,
})
rund(meldungText, 10)
rand(meldungText, DUNKEL, 4)
kante(meldungText, 0.12)
kontur(meldungText, DUNKEL, 2)
skalieren(meldungText)
local meldungNr = 0
local function zeigeMeldung(inhalt: string, gut: boolean)
	meldungNr += 1
	local nr = meldungNr
	meldungText.Text = inhalt
	meldungText.BackgroundColor3 = if gut then GRUEN else ROT
	meldungText.Visible = true
	if gut then
		Effekte.melodie("Kaufen")
	else
		ton(0.6)
	end
	task.delay(2.5, function()
		if nr == meldungNr then
			meldungText.Visible = false
		end
	end)
end

-- Fenster ------------------------------------------------------------------------------------
local offenesFenster: Frame? = nil
local ladenListe: ScrollingFrame? = nil
local rucksackBauen: (() -> ())? = nil
local function zeigeFenster(f: Frame?)
	if offenesFenster then
		offenesFenster.Visible = false
	end
	offenesFenster = f
	if f then
		f.Visible = true
		local skala = f:FindFirstChildOfClass("UIScale")
		if skala then -- springt auf
			skala.Scale = fensterGroesse * 0.6
			TweenService:Create(skala, TweenInfo.new(0.32, Enum.EasingStyle.Back), { Scale = fensterGroesse }):Play()
		end
		ton(1.3, 0.15)
		if f.Name == "Rucksack" and rucksackBauen then
			rucksackBauen()
		end
		if ladenListe and f.Name == "Laden" then -- gleich zum nächsten Kaugummi scrollen
			ladenListe.CanvasPosition = Vector2.new(0, math.max(wert("KaugummiStufe") - 2, 0) * 78)
		end
	end
end

local function fenster(name: string, titel: string, art: string, farbe: Color3): Frame
	local f = neu("Frame", bild, {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 500),
		BackgroundColor3 = TAFEL, BackgroundTransparency = 0.05, Visible = false, ZIndex = 10, Active = true,
	})
	rund(f, 12)
	rand(f, DUNKEL, 6)
	skalieren(f)
	kante(f, 0.014)
	-- Kopfleiste (oben rund, unten gerade)
	local kopf = neu("Frame", f, { Name = "Kopfleiste", Size = UDim2.fromOffset(760, 66), BackgroundColor3 = farbe })
	rund(kopf, 12)
	neu("Frame", f, { Name = "Kopfleiste", Position = UDim2.fromOffset(0, 40), Size = UDim2.fromOffset(760, 20), BackgroundColor3 = farbe })
	neu("Frame", f, { Name = "Kopfleiste", Position = UDim2.fromOffset(0, 58), Size = UDim2.fromOffset(760, 8), BackgroundColor3 = farbe:Lerp(DUNKEL, 0.35) })
	symbol(f, art, { Position = UDim2.fromOffset(10, 1), Size = UDim2.fromOffset(60, 58) })
	local t = text(f, titel, 34, { Position = UDim2.fromOffset(76, 8), Size = UDim2.fromOffset(380, 50), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = WEISS })
	kontur(t, DUNKEL, 2.5)
	knopf(f, "X", 28, ROT, { Position = UDim2.fromOffset(700, 10), Size = UDim2.fromOffset(46, 46) }).Activated:Connect(function()
		zeigeFenster(nil)
	end)
	return f
end

-- Laden ------------------------------------------------------------------------------------------
local laden = fenster("Laden", "Kaugummi-Laden", "Laden", GRUEN)
local liste = neu("ScrollingFrame", laden, {
	Position = UDim2.fromOffset(24, 76), Size = UDim2.fromOffset(430, 400), BackgroundTransparency = 1,
	CanvasSize = UDim2.fromOffset(0, #Config.Kaugummis * 78 + 4), ScrollBarThickness = 8, ScrollBarImageColor3 = HELLGRAU,
})
ladenListe = liste
type Zeile = { Knopf: TextButton, Nr: number }
local zeilen: { Zeile } = {}
for nr, k in Config.Kaugummis do
	local z = neu("Frame", liste, { Position = UDim2.fromOffset(0, (nr - 1) * 78), Size = UDim2.fromOffset(412, 70), BackgroundColor3 = KARTE })
	rund(z, 8)
	rand(z, DUNKEL, 2)
	kante(z, 0.07)
	z.Position += UDim2.fromOffset(3, 3)
	rund(neu("Frame", z, { Position = UDim2.fromOffset(8, 6), Size = UDim2.fromOffset(56, 56), BackgroundColor3 = TAFEL }), 6)
	local kugel = neu("Frame", z, { Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = k.Farbe })
	rund(kugel, 24)
	verlauf(kugel, ColorSequence.new(WEISS, Color3.fromRGB(180, 165, 195)), 60)
	local glanz = neu("Frame", kugel, { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = WEISS, BackgroundTransparency = 0.2 })
	rund(glanz, 6)
	text(z, k.Name, 24, { Position = UDim2.fromOffset(74, 8), Size = UDim2.fromOffset(190, 30), TextXAlignment = Enum.TextXAlignment.Left })
	text(z, Config.zahl(k.Platz) .. " Platz", 18, { Position = UDim2.fromOffset(74, 37), Size = UDim2.fromOffset(190, 24), TextColor3 = HELLGRAU, TextXAlignment = Enum.TextXAlignment.Left })
	local b = knopf(z, "", 20, GRUEN, { Position = UDim2.fromOffset(272, 12), Size = UDim2.fromOffset(128, 46) })
	b.Activated:Connect(function()
		if nr == wert("KaugummiStufe") + 1 then
			kaufen:FireServer("Kaugummi")
		end
	end)
	table.insert(zeilen, { Knopf = b, Nr = nr })
end

local klickFeld = neu("Frame", laden, { Position = UDim2.fromOffset(474, 76), Size = UDim2.fromOffset(262, 400), BackgroundColor3 = KARTE })
rund(klickFeld, 8)
rand(klickFeld, DUNKEL, 2)
kante(klickFeld, 0.014)
local blitz = neu("Frame", klickFeld, { Position = UDim2.fromOffset(21, 96), Size = UDim2.fromOffset(220, 118), BackgroundColor3 = TAFEL })
rund(blitz, 8)
symbol(klickFeld, "Blitz", { Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(46, 46) })
text(klickFeld, "Klick-Power", 28, { Position = UDim2.fromOffset(66, 20), Size = UDim2.fromOffset(180, 36), TextXAlignment = Enum.TextXAlignment.Left })
local klickStufe = text(klickFeld, "", 20, { Position = UDim2.fromOffset(0, 60), Size = UDim2.fromOffset(262, 28), TextColor3 = HELLGRAU })
local klickJetzt = text(klickFeld, "", 56, { Position = UDim2.fromOffset(0, 108), Size = UDim2.fromOffset(262, 70), TextColor3 = GOLD })
text(klickFeld, "Luft pro Tipp", 20, { Position = UDim2.fromOffset(0, 178), Size = UDim2.fromOffset(262, 28) })
local klickDanach = text(klickFeld, "", 20, { Position = UDim2.fromOffset(0, 244), Size = UDim2.fromOffset(262, 28), TextColor3 = Color3.fromRGB(110, 235, 140) })
local klickKnopf = knopf(klickFeld, "", 24, GRUEN, { Position = UDim2.fromOffset(26, 306), Size = UDim2.fromOffset(210, 66) })
klickKnopf.Activated:Connect(function()
	kaufen:FireServer("Klick")
end)

local function ladenNeu()
	local stufe, geld = wert("KaugummiStufe"), wert("Muenzen")
	for _, z in zeilen do
		local k = Config.Kaugummis[z.Nr]
		if z.Nr < stufe then
			z.Knopf.Text, z.Knopf.BackgroundColor3 = "Gekauft", GRAU
		elseif z.Nr == stufe then
			z.Knopf.Text, z.Knopf.BackgroundColor3 = "Im Mund", PINK
		else
			z.Knopf.Text = Config.zahl(k.Preis)
			z.Knopf.BackgroundColor3 = if z.Nr == stufe + 1 and geld >= k.Preis then GRUEN else GRAU
		end
	end
	local ks = math.max(wert("KlickStufe"), 1)
	klickStufe.Text = "Stufe " .. ks .. " von " .. Config.MaxKlickStufe
	klickJetzt.Text = "+" .. Config.zahl(Config.klickKraft(ks))
	if ks >= Config.MaxKlickStufe then
		klickDanach.Text = "Mehr geht nicht!"
		klickKnopf.Text, klickKnopf.BackgroundColor3 = "Fertig", GRAU
	else
		local preis = Config.klickPreis(ks)
		klickDanach.Text = "Nächste Stufe: +" .. Config.zahl(Config.klickKraft(ks + 1))
		klickKnopf.Text = Config.zahl(preis) .. " Münzen"
		klickKnopf.BackgroundColor3 = if geld >= preis then GRUEN else GRAU
	end
end

-- Ein Tier als 3D-Bild in der Oberfläche
local function tierBild(eltern: Instance, name: string, werte: { [string]: any }, gold: boolean?): ViewportFrame
	local v = neu("ViewportFrame", eltern, werte)
	bildKamera(v, 2.45, 1.16) -- so passen auch lange Ohren ins Bild
	Tierbau.bauen(name, gold).Parent = v
	return v
end

-- Rucksack mit Tieren --------------------------------------------------------------------------------
local rucksack = fenster("Rucksack", "Meine Tiere", "Tiere", BLAU)
local besteKnopf = knopf(rucksack, "Beste nehmen", 22, GRUEN, { Position = UDim2.fromOffset(506, 10), Size = UDim2.fromOffset(180, 46) })
besteKnopf.Activated:Connect(function()
	tierAktion:FireServer("Beste")
end)
local aufraeumKnopf = knopf(rucksack, "Aufräumen", 20, Color3.fromRGB(255, 150, 40), { Position = UDim2.fromOffset(316, 10), Size = UDim2.fromOffset(178, 46) })
local aufraeumSicher = 0
aufraeumKnopf.Activated:Connect(function() -- lässt schwache Tiere frei, erst nach dem zweiten Tipp
	if os.clock() - aufraeumSicher < 3 then
		aufraeumSicher = 0
		aufraeumKnopf.Text = "Aufräumen"
		tierAktion:FireServer("Aufraeumen")
	else
		aufraeumSicher = os.clock()
		aufraeumKnopf.Text = "Schwache weg?"
		task.delay(3, function()
			aufraeumKnopf.Text = "Aufräumen"
		end)
	end
end)
local tierFeld = neu("ScrollingFrame", rucksack, {
	Position = UDim2.fromOffset(24, 76), Size = UDim2.fromOffset(716, 400), BackgroundTransparency = 1,
	CanvasSize = UDim2.new(), ScrollBarThickness = 8, ScrollBarImageColor3 = HELLGRAU,
})
local leerText = text(rucksack, "Noch keine Tiere. Fang ein Ei in der Arena!", 24, { Position = UDim2.fromOffset(24, 220), Size = UDim2.fromOffset(712, 40) })

type Tier = { Id: number, Name: string, Dabei: boolean, Gold: boolean? }
local meineTiere: { Tier } = {}
local function rucksackNeu()
	local tiere = meineTiere
	tierFeld:ClearAllChildren()
	leerText.Visible = #tiere == 0
	tiere = table.clone(tiere)
	table.sort(tiere, function(a: Tier, b: Tier)
		if a.Dabei ~= b.Dabei then
			return a.Dabei
		end
		local ba, bb = Config.tierBonus(a.Name, a.Gold), Config.tierBonus(b.Name, b.Gold)
		if ba ~= bb then
			return ba > bb
		end
		return a.Id < b.Id
	end)
	local gleiche: { [string]: number } = {} -- wie viele gleiche gibt es schon?
	for _, tier in tiere do
		if not tier.Gold then
			gleiche[tier.Name] = (gleiche[tier.Name] or 0) + 1
		end
	end
	for i, tier in tiere do
		local info = Config.Tiere[tier.Name]
		local farbe = if tier.Gold then GOLD else Config.SeltenheitFarben[info.Seltenheit]
		local spalte, reihe = (i - 1) % 4, (i - 1) // 4
		local karte = neu("Frame", tierFeld, { Position = UDim2.fromOffset(6 + spalte * 176, 6 + reihe * 266), Size = UDim2.fromOffset(164, 254), BackgroundColor3 = KARTE })
		rund(karte, 10)
		rand(karte, if tier.Dabei then Color3.fromRGB(90, 235, 120) else DUNKEL, 4)
		kante(karte, 0.03)
		rund(neu("Frame", karte, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(148, 108), BackgroundColor3 = farbe }), 6)
		tierBild(karte, tier.Name, { Position = UDim2.fromOffset(14, 0), Size = UDim2.fromOffset(136, 122) }, tier.Gold)
		if tier.Gold then
			symbol(karte, "Muenze", { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(34, 34) })
		end
		kontur(text(karte, tier.Name, 21, { Position = UDim2.fromOffset(0, 116), Size = UDim2.fromOffset(164, 26), TextColor3 = WEISS }), DUNKEL, 2.5)
		local zeile = text(karte, (if tier.Gold then "Gold" else info.Seltenheit) .. "  +" .. math.round(Config.tierBonus(tier.Name, tier.Gold) * 100) .. "%", 16, {
			Position = UDim2.fromOffset(14, 144), Size = UDim2.fromOffset(136, 24), TextColor3 = WEISS, BackgroundTransparency = 0, BackgroundColor3 = farbe:Lerp(DUNKEL, 0.45),
		})
		rund(zeile, 6)
		local b = knopf(karte, if tier.Dabei then "Dabei" else "Mitnehmen", 18, if tier.Dabei then GRUEN else BLAU, { Position = UDim2.fromOffset(10, 174), Size = UDim2.fromOffset(144, 32) })
		b.Activated:Connect(function()
			tierAktion:FireServer("Umschalten", tier.Id)
		end)

		-- Fünf gleiche Tiere werden zu einem goldenen
		local genug = (gleiche[tier.Name] or 0) >= Config.TiereFuerGold
		if not tier.Gold and genug then
			local g = knopf(karte, "Gold", 17, ORANGE, { Name = "GoldKnopf", Position = UDim2.fromOffset(10, 212), Size = UDim2.fromOffset(84, 32) })
			local fragen = false
			g.Activated:Connect(function()
				if fragen then
					tierAktion:FireServer("Gold", tier.Id)
				else
					fragen = true
					g.Text = Config.TiereFuerGold .. " zu 1?"
				end
			end)
		elseif not tier.Gold then
			text(karte, "Gold " .. gleiche[tier.Name] .. "/" .. Config.TiereFuerGold, 17, { Position = UDim2.fromOffset(10, 212), Size = UDim2.fromOffset(80, 32), TextColor3 = WEISS })
		end
		local frei = knopf(karte, "Weg", 16, ROT, { Position = UDim2.fromOffset(100, 212), Size = UDim2.fromOffset(54, 32) })
		local sicher = false
		frei.Activated:Connect(function()
			if sicher then
				tierAktion:FireServer("Freilassen", tier.Id)
			else
				sicher = true
				frei.Text = "Sicher?"
				frei.TextSize = 13
			end
		end)
	end
	tierFeld.CanvasSize = UDim2.fromOffset(0, math.ceil(#tiere / 4) * 266 + 10)
end
rucksackBauen = rucksackNeu
tierListe.OnClientEvent:Connect(function(tiere: { Tier })
	meineTiere = tiere
	local anzahl: { [string]: number } = {}
	tierePunkt.Visible = false
	for _, tier in tiere do
		if not tier.Gold then
			anzahl[tier.Name] = (anzahl[tier.Name] or 0) + 1
			if anzahl[tier.Name] >= Config.TiereFuerGold then
				tierePunkt.Visible = true -- man kann ein goldenes Tier machen
			end
		end
	end
	if rucksack.Visible then -- sonst erst beim Öffnen bauen, das spart Leistung
		rucksackNeu()
	end
end)

-- Welten -------------------------------------------------------------------------------------------
local weltenBild = fenster("Welten", "Welten", "Welten", ORANGE)
local weltKnoepfe: { TextButton } = {}
for nr, welt in Config.Welten do
	local karte = neu("Frame", weltenBild, { Position = UDim2.fromOffset(20 + (nr - 1) * 182, 84), Size = UDim2.fromOffset(174, 394), BackgroundColor3 = KARTE })
	rund(karte, 10)
	rand(karte, DUNKEL, 4)
	kante(karte, 0.02)
	local tafelBild = neu("Frame", karte, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(158, 144), BackgroundColor3 = welt.Farbe })
	rund(tafelBild, 6)
	kante(tafelBild, 0.05)
	symbol(karte, "Welt" .. nr, { Position = UDim2.fromOffset(15, 10), Size = UDim2.fromOffset(144, 136) })
	kontur(text(karte, welt.Name, 25, { Position = UDim2.fromOffset(0, 162), Size = UDim2.fromOffset(174, 34), TextColor3 = WEISS }), DUNKEL, 2.5)
	local zeile = 0
	for _, ei in Config.Eier do
		if ei.Welt == nr then
			local punkt = neu("Frame", karte, { Position = UDim2.fromOffset(18, 212 + zeile * 32), Size = UDim2.fromOffset(18, 24), BackgroundColor3 = ei.Farbe })
			rund(punkt, 9)
			rand(punkt, DUNKEL, 2)
			kontur(text(karte, ei.Name, 17, { Position = UDim2.fromOffset(46, 210 + zeile * 32), Size = UDim2.fromOffset(124, 28), TextColor3 = WEISS, TextXAlignment = Enum.TextXAlignment.Left }), DUNKEL, 1.5)
			zeile += 1
		end
	end
	local b = knopf(karte, "", 20, GRUEN, { Position = UDim2.fromOffset(14, 326), Size = UDim2.fromOffset(146, 52) })
	b.Activated:Connect(function()
		if nr ~= wert("Welt") then
			weltReise:FireServer(nr)
		end
	end)
	weltKnoepfe[nr] = b
end
local function weltenNeu()
	local offen, geld = wert("WeltenOffen"), wert("Muenzen")
	for nr, b in weltKnoepfe do
		if nr == wert("Welt") then
			b.Text, b.BackgroundColor3 = "Du bist hier", PINK
		elseif nr <= offen then
			b.Text, b.BackgroundColor3 = "Hinreisen", BLAU
		else
			b.Text = Config.zahl(Config.Welten[nr].Preis) .. " Münzen"
			b.BackgroundColor3 = if nr == offen + 1 and geld >= Config.Welten[nr].Preis then GRUEN else GRAU
		end
	end
end
weltenKnopf.Activated:Connect(function()
	zeigeFenster(if offenesFenster == weltenBild then nil else weltenBild)
end)
weltFenster.OnClientEvent:Connect(function()
	zeigeFenster(weltenBild)
end)

-- Tägliches Geschenk -----------------------------------------------------------------------------------
local geschenkBild = fenster("Geschenk", "Tägliches Geschenk", "Geschenk", PINK)
type Tag = { Karte: Frame, Rand: UIStroke, Menge: TextLabel, Haken: ViewportFrame }
local tage: { Tag } = {}
for tag in Config.Geschenke do
	local letzter = tag == #Config.Geschenke
	local spalte, reihe = (tag - 1) % 4, (tag - 1) // 4
	local karte = neu("Frame", geschenkBild, {
		Position = UDim2.fromOffset(24 + spalte * 180, 84 + reihe * 154), Size = UDim2.fromOffset(if letzter then 352 else 172, 144),
		BackgroundColor3 = if letzter then Color3.fromRGB(140, 84, 225) else KARTE,
	})
	rund(karte, 10)
	local r_ = neu("UIStroke", karte, { Color = DUNKEL, Thickness = 4, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	kante(karte, 0.05)
	local mitte = if letzter then 352 else 172
	kontur(text(karte, "Tag " .. tag, 20, { Position = UDim2.fromOffset(0, 6), Size = UDim2.fromOffset(mitte, 26), TextColor3 = WEISS }), DUNKEL, 2)
	symbol(karte, if tag >= 5 then "Muenzen" else "Muenze", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromOffset(if letzter then 120 else 86, 30), Size = UDim2.fromOffset(84, 76) })
	if letzter then
		kontur(text(karte, "+", 40, { Position = UDim2.fromOffset(160, 44), Size = UDim2.fromOffset(32, 44) }), DUNKEL, 2.5)
		tierBild(karte, "Katze", { Position = UDim2.fromOffset(190, 26), Size = UDim2.fromOffset(92, 84) })
	end
	local menge = text(karte, "", 21, { Position = UDim2.fromOffset(0, 104), Size = UDim2.fromOffset(mitte, 30), TextColor3 = Color3.fromRGB(255, 232, 120) })
	kontur(menge, DUNKEL, 2.5)
	local haken = symbol(karte, "Haken", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), Size = UDim2.fromOffset(104, 104), Visible = false, ZIndex = 4 })
	tage[tag] = { Karte = karte, Rand = r_, Menge = menge, Haken = haken }
end
local holKnopf = knopf(geschenkBild, "Abholen!", 30, GRUEN, { Name = "Abholen", Position = UDim2.fromOffset(240, 400), Size = UDim2.fromOffset(280, 76) })
holKnopf.Activated:Connect(function()
	geschenk:FireServer()
end)
local function geschenkNeu()
	local heute, da = math.max(wert("GeschenkTag"), 1), ich:GetAttribute("GeschenkDa") == true
	for tag, t in tage do
		-- Nach Tag 7 fängt es wieder bei 1 an: dann sind bis morgen alle abgehakt
		local fertig = tag < heute or (heute == 1 and not da)
		t.Haken.Visible = fertig
		t.Menge.Text = "+" .. Config.zahl(Config.geschenkMuenzen(tag, wert("Platz"))) .. (if tag == #tage then " + Tier" else "")
		t.Rand.Color = if tag == heute and da then GOLD else DUNKEL
		t.Rand.Thickness = if tag == heute and da then 7 else 4
	end
	holKnopf.Text = if da then "Abholen!" else "Morgen wieder!"
	holKnopf.BackgroundColor3 = if da then GRUEN else GRAU
	geschenkPunkt.Visible = da
end
geschenkKnopf.Activated:Connect(function()
	zeigeFenster(if offenesFenster == geschenkBild then nil else geschenkBild)
end)

ladenKnopf.Activated:Connect(function()
	zeigeFenster(if offenesFenster == laden then nil else laden)
end)
tiereKnopf.Activated:Connect(function()
	zeigeFenster(if offenesFenster == rucksack then nil else rucksack)
end)
ProximityPromptService.PromptTriggered:Connect(function(p)
	if p.Name == "LadenTaste" then
		zeigeFenster(laden)
	end
end)

-- Ei öffnen: kleine Karte rechts, damit man weiterspielen kann -------------------------------------------
local eiBild = neu("Frame", bild, {
	Name = "EiBild", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.42, 0), Size = UDim2.fromOffset(250, 300),
	BackgroundColor3 = WEISS, Visible = false, ZIndex = 8, ClipsDescendants = true,
})
rund(eiBild, 12)
rand(eiBild, DUNKEL, 6)
skalieren(eiBild)
-- Großer Schriftzug, wenn ein legendäres Tier kommt
local jubel = text(bild, "LEGENDÄR!", 84, { Name = "Jubel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.3), Size = UDim2.fromOffset(700, 110), TextColor3 = Color3.fromRGB(255, 205, 50), Visible = false, ZIndex = 17 })
kontur(jubel, DUNKEL, 6)
skalieren(jubel)
local eiGrund = neu("UIGradient", eiBild, { Color = ColorSequence.new(WEISS), Rotation = 90 })
local eiNr = 0
local function zeigeTier(eiName: string, tierName: string, gleich: boolean?)
	eiNr += 1
	local nr = eiNr
	for _, altes in eiBild:GetChildren() do
		if altes:IsA("GuiObject") then
			altes:Destroy()
		end
	end
	local sorte = Eibau.finden(eiName)
	eiGrund.Color = ColorSequence.new(sorte.Farbe:Lerp(WEISS, 0.45), sorte.Farbe:Lerp(DUNKEL, 0.35))
	eiBild.Visible = true

	local ei = neu("ViewportFrame", eiBild, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(125, 150), Size = UDim2.fromOffset(240, 270),
		BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 165, 185), LightColor = WEISS, LightDirection = Vector3.new(-1, -1, 1),
	})
	Eibau.bauen(eiName).Parent = ei
	local kamera = neu("Camera", ei, { FieldOfView = 40, CFrame = CFrame.lookAt(Vector3.new(0, 1, -8.5), Vector3.new(0, 0.2, 0)) })
	ei.CurrentCamera = kamera
	for i = 1, if gleich then 0 else 7 do -- das Ei wackelt immer stärker und bekommt Risse
		ei.Rotation = (if i % 2 == 0 then 1 else -1) * i * 3
		if i >= 3 then
			local riss = neu("Frame", eiBild, {
				AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(70 + i * 16, 140 + (i % 2) * 14), Size = UDim2.fromOffset(25, 5),
				Rotation = if i % 2 == 0 then 42 else -42, BackgroundColor3 = WEISS, ZIndex = 3,
			})
			rund(riss, 3)
			rand(riss, sorte.Farbe:Lerp(DUNKEL, 0.55), 2)
			riss.Name = "Riss"
		end
		ton(0.8 + i * 0.1)
		task.wait(0.07)
		if nr ~= eiNr then
			return
		end
	end
	for _, altes in eiBild:GetChildren() do
		if altes:IsA("GuiObject") then
			altes:Destroy()
		end
	end

	local info = Config.Tiere[tierName]
	local strahl = Config.SeltenheitFarben[info.Seltenheit]
	eiGrund.Color = ColorSequence.new(strahl:Lerp(WEISS, 0.5), strahl:Lerp(DUNKEL, 0.35))
	Effekte.strahlen(eiBild, 125, 108, 460, strahl:Lerp(WEISS, 0.75))
	local schein = neu("Frame", eiBild, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(125, 108), Size = UDim2.fromOffset(170, 170), BackgroundColor3 = WEISS, BackgroundTransparency = 0.5 })
	rund(schein, 85)
	local tierV = tierBild(eiBild, tierName, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(125, 106), Size = UDim2.fromOffset(90, 90) })
	TweenService:Create(tierV, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(214, 206) }):Play()
	Effekte.konfetti(eiBild, 0.5, 0.36, 130, 18, strahl)
	Effekte.melodie(info.Seltenheit)
	local legende = info.Seltenheit == "Legendär"
	if legende then -- der ganze Bildschirm feiert
		jubel.Visible = true
		jubel.Rotation = -8
		TweenService:Create(jubel, TweenInfo.new(0.7, Enum.EasingStyle.Elastic), { Rotation = 0 }):Play()
		Effekte.konfetti(bild, 0.5, 0.4, 520, 60, GOLD)
	end
	kontur(text(eiBild, tierName .. "!", 30, { Position = UDim2.fromOffset(0, 200), Size = UDim2.fromOffset(250, 40), TextColor3 = WEISS }), DUNKEL, 3)
	local zeile = text(eiBild, info.Seltenheit .. "  +" .. math.round(info.Bonus * 100) .. "%", 21, {
		Position = UDim2.fromOffset(28, 246), Size = UDim2.fromOffset(194, 38), TextColor3 = WEISS, BackgroundTransparency = 0, BackgroundColor3 = strahl,
	})
	rund(zeile, 8)
	rand(zeile, DUNKEL, 3)
	kontur(zeile, DUNKEL, 1.5)
	task.wait(if legende then 2.4 else 1.6)
	jubel.Visible = false
	if nr == eiNr then
		eiBild.Visible = false
	end
end

-- Tippen ------------------------------------------------------------------------------------------------------
local function fliegText(inhalt: string, farbe: Color3, groesse: number)
	local x = 0.5 + (math.random() - 0.5) * 0.3
	local t = text(bild, inhalt, groesse, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.62), Size = UDim2.fromOffset(300, 50),
		TextColor3 = farbe, TextStrokeColor3 = DUNKEL, TextStrokeTransparency = 0, ZIndex = 5,
	})
	local tween = TweenService:Create(t, TweenInfo.new(0.7), { Position = UDim2.fromScale(x, 0.45), TextTransparency = 1, TextStrokeTransparency = 1 })
	tween.Completed:Connect(function()
		t:Destroy()
	end)
	tween:Play()
end

local letzterTipp = 0
local function tipp()
	local jetzt = os.clock()
	if jetzt - letzterTipp < 1 / Config.MaxTippsProSekunde then
		return
	end
	letzterTipp = jetzt
	tippen:FireServer()
	if wert("Luft") >= wert("Platz") then
		fliegText("VOLL!", Color3.fromRGB(255, 225, 70), 34)
	else
		fliegText("+" .. Config.zahl(wert("Kraft")), WEISS, 30)
		ton(0.9 + 0.7 * wert("Luft") / math.max(wert("Platz"), 1))
	end
end

tippKnopf.Activated:Connect(tipp)
-- Man kann auch einfach irgendwo auf den Bildschirm tippen oder klicken
UserInputService.TouchTapInWorld:Connect(function(_, schonBenutzt)
	if not schonBenutzt then
		tipp()
	end
end)
UserInputService.InputBegan:Connect(function(eingabe, schonBenutzt)
	if not schonBenutzt and eingabe.UserInputType == Enum.UserInputType.MouseButton1 then
		tipp()
	end
end)

local function muenzenFliegen()
	local ziel = muenze.AbsolutePosition + muenze.AbsoluteSize / 2
	for i = 1, 10 do
		local m = neu("Frame", bild, {
			AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = GOLD, ZIndex = 15,
			Position = UDim2.new(0.5, math.random(-130, 130), 0.5, math.random(-90, 90)),
		})
		rund(m, 15)
		rand(m, Color3.fromRGB(205, 130, 20), 3)
		task.delay(i * 0.04, function()
			local flug = TweenService:Create(m, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromOffset(ziel.X, ziel.Y) })
			flug.Completed:Connect(function()
				m:Destroy()
			end)
			flug:Play()
		end)
	end
end
plopp.OnClientEvent:Connect(function(muenzen: number)
	muenzenFliegen()
	fliegText("PLOPP! +" .. Config.zahl(muenzen), Color3.fromRGB(255, 215, 60), 42)
	Effekte.melodie("Plopp")
	Effekte.konfetti(bild, 0.5, 0.5, 260, 24, Config.Kaugummis[math.max(wert("KaugummiStufe"), 1)].Farbe)
	muenzFeld.Rotation = 5
	TweenService:Create(muenzFeld, TweenInfo.new(0.9, Enum.EasingStyle.Elastic), { Rotation = 0 }):Play()
end)
geschenk.OnClientEvent:Connect(function(_: number, muenzen: number, tierName: string?)
	muenzenFliegen()
	fliegText("GESCHENK! +" .. Config.zahl(muenzen), Color3.fromRGB(255, 215, 60), 42)
	Effekte.melodie("Geschenk")
	Effekte.konfetti(bild, 0.5, 0.45, 420, 50, GOLD)
	if tierName then
		zeigeTier(Config.Eier[1].Name, tierName, true)
	end
end)
meldung.OnClientEvent:Connect(zeigeMeldung)

-- Anzeige aktualisieren -------------------------------------------------------------------------------------------
local function anzeigeNeu()
	local luft, voll = wert("Luft"), math.max(wert("Platz"), 1)
	balkenText.Text = Config.zahl(luft) .. " / " .. Config.zahl(voll) .. " Luft"
	fuellung.Size = UDim2.fromScale(math.clamp(luft / voll, 0, 1), 1)
	local kaugummi = Config.Kaugummis[wert("KaugummiStufe")]
	if kaugummi then
		fuellung.BackgroundColor3 = kaugummi.Farbe
		balkenBlase.BackgroundColor3 = kaugummi.Farbe
	end
	muenzText.Text = Config.zahl(wert("Muenzen"))

	local keinTier = (ich:GetAttribute("TiereDabei") or "") == ""
	if keinTier and luft >= Config.Eier[1].Preis then
		hinweis.Text = "Berühre in der Arena mit der Blase ein Ei!"
	elseif wert("WeltenOffen") < #Config.Welten and wert("Muenzen") >= Config.Welten[math.max(wert("WeltenOffen"), 1) + 1].Preis then
		hinweis.Text = "Du kannst dir eine neue Welt kaufen!"
	elseif luft >= voll then
		hinweis.Text = "Voll! Ab zur Plopp-Platte oder zu den Eiern!"
	elseif kaugummi and wert("Muenzen") >= Config.klickPreis(math.max(wert("KlickStufe"), 1)) and wert("KlickStufe") < Config.MaxKlickStufe then
		hinweis.Text = "Du kannst dir im Laden etwas kaufen!"
	else
		hinweis.Text = "Tippe, um deine Blase aufzublasen!"
	end
	ladenNeu()
	weltenNeu()
	geschenkNeu()
	local geld, naechster, offen = wert("Muenzen"), Config.Kaugummis[wert("KaugummiStufe") + 1], math.max(wert("WeltenOffen"), 1)
	local stufe = math.max(wert("KlickStufe"), 1)
	ladenPunkt.Visible = naechster ~= nil and geld >= naechster.Preis or stufe < Config.MaxKlickStufe and geld >= Config.klickPreis(stufe)
	weltenPunkt.Visible = offen < #Config.Welten and geld >= Config.Welten[offen + 1].Preis
end

-- Himmel passend zur Welt
local himmelNr = 0
local function himmelNeu()
	local nr = math.max(wert("Welt"), 1)
	if nr ~= himmelNr then
		if himmelNr > 0 then
			Effekte.melodie("Reise")
		end
		himmelNr = nr
		Himmel.setzen(nr)
		Effekte.weltSetzen(nr)
		zeigeFenster(nil)
	end
end
ich:GetAttributeChangedSignal("Welt"):Connect(himmelNeu)
himmelNeu()
ich.AttributeChanged:Connect(anzeigeNeu)
anzeigeNeu()

-- Blasen und Tiere von ALLEN Spielern in der Welt zeigen ------------------------------------------------------------------
local welt = Instance.new("Folder")
welt.Name = "BlasenUndTiere"
welt.Parent = workspace

type Bein = { Teil: BasePart, Ort: CFrame, Huefte: CFrame, Takt: number }
type Anzeige = { Blase: Part, Glanz: { Part }, Platzen: ParticleEmitter, Luft: number, Groesse: number, Stoss: number, Tiere: { Model }, Lider: { { BasePart } }, Beine: { { Bein } }, Lief: boolean, Liste: string }
local anzeigen: { [Player]: Anzeige } = {}

local function neueAnzeige(): Anzeige
	local b = Instance.new("Part")
	b.Name = "Blase"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(0.1, 0.1, 0.1)
	b.Material = Enum.Material.Glass
	b.Reflectance = 0.12
	b.Transparency = 1
	b.Anchored = true
	b.CanCollide = false
	b.CanTouch = false
	b.CanQuery = false
	b.CastShadow = false
	b.Parent = welt
	-- zwei Lichtpunkte, damit die Blase glänzt
	local glanz = {}
	for _ = 1, 2 do
		local g = b:Clone()
		g.Name = "BlasenGlanz"
		g.Material = Enum.Material.Neon
		g.Color = WEISS
		g.Parent = welt
		table.insert(glanz, g)
	end
	local platzen = Instance.new("ParticleEmitter")
	platzen.Enabled = false
	platzen.Size = NumberSequence.new(0.9, 0)
	platzen.Lifetime = NumberRange.new(0.4, 0.9)
	platzen.Speed = NumberRange.new(8, 16)
	platzen.SpreadAngle = Vector2.new(180, 180)
	platzen.LightEmission = 0.5
	platzen.Parent = b
	return { Glanz = glanz, Platzen = platzen, Luft = 0, Blase = b, Groesse = 0.1, Stoss = 0, Tiere = {}, Lider = {}, Beine = {}, Lief = false, Liste = "" }
end

local function anzeigeWeg(spieler: Player)
	local a = anzeigen[spieler]
	if a then
		a.Blase:Destroy()
		for _, g in a.Glanz do
			g:Destroy()
		end
		for _, m in a.Tiere do
			m:Destroy()
		end
		anzeigen[spieler] = nil
	end
end
Players.PlayerRemoving:Connect(anzeigeWeg)

local plaetze = { Vector3.new(0, 0, 6), Vector3.new(-4.4, 0, 4.5), Vector3.new(4.4, 0, 4.5) }

-- Eier in der Arena: jeder Spieler sieht seine eigenen --------------------------------------------------------
type EiInfo = { Id: number, Name: string, Ort: Vector3 }
type ArenaEi = { Modell: Model, Ring: Part, Ort: Vector3, Preis: number, Schrift: TextLabel, Geboren: number }
local eier: { [number]: ArenaEi } = {}
local gesaugt: { { Modell: Model, Start: CFrame, Zeit: number } } = {}

local function neuesEi(info: EiInfo): ArenaEi
	local sorte = Eibau.finden(info.Name)
	local modell = Eibau.bauen(info.Name)
	modell:PivotTo(CFrame.new(info.Ort))
	modell.Parent = welt
	local schale = modell.PrimaryPart :: BasePart
	neu("PointLight", schale, { Color = sorte.Farbe, Range = 10, Brightness = 0.8 })
	neu("ParticleEmitter", schale, {
		Color = ColorSequence.new(sorte.Farbe:Lerp(WEISS, 0.5)), Size = NumberSequence.new(0.5, 0), Rate = 4,
		Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(1, 3), SpreadAngle = Vector2.new(180, 180), LightEmission = 0.8,
	})
	-- Leuchtring am Boden
	local ring = neu("Part", welt, {
		Name = "EiRing", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.2, 5.6, 5.6), Color = sorte.Farbe, Material = Enum.Material.Neon,
		CFrame = CFrame.new(info.Ort - Vector3.new(0, 3.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), Transparency = 0.35,
		Anchored = true, CanCollide = false, CanTouch = false, CanQuery = false, CastShadow = false,
	})
	local schild = neu("BillboardGui", schale, {
		Name = "EiSchild", Size = UDim2.fromScale(7, 2.6), StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0), MaxDistance = 90, LightInfluence = 0,
	})
	local oben_ = text(schild, sorte.Name, 20, { Size = UDim2.fromScale(1, 0.5), TextScaled = true, TextColor3 = WEISS })
	kontur(oben_, DUNKEL, 2)
	local unten = text(schild, Config.zahl(sorte.Preis) .. " Luft", 20, { Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromScale(1, 0.5), TextScaled = true })
	kontur(unten, DUNKEL, 2)
	return { Modell = modell, Ring = ring, Ort = info.Ort, Preis = sorte.Preis, Schrift = unten, Geboren = os.clock() }
end

local function eiWeg(id: number)
	local e = eier[id]
	if e then
		e.Modell:Destroy()
		e.Ring:Destroy()
		eier[id] = nil
	end
end

eierListe.OnClientEvent:Connect(function(liste: { EiInfo })
	local da = {}
	for _, info in liste do
		da[info.Id] = true
		if not eier[info.Id] then
			eier[info.Id] = neuesEi(info)
		end
	end
	for id in table.clone(eier) do
		if not da[id] then
			eiWeg(id)
		end
	end
end)

eiGeoeffnet.OnClientEvent:Connect(function(eiName: string, tierName: string, id: number)
	local e = eier[id]
	if e then -- die Blase saugt das Ei ein
		eier[id] = nil
		e.Ring:Destroy()
		table.insert(gesaugt, { Modell = e.Modell, Start = e.Modell:GetPivot(), Zeit = os.clock() })
	end
	zeigeTier(eiName, tierName)
end)

local function eierBewegen(zeit: number)
	local luft = wert("Luft")
	for id, e in eier do
		local gross = math.min((zeit - e.Geboren) * 3, 1) -- neue Eier ploppen auf
		if gross < 1 then
			e.Modell:ScaleTo(math.max(gross, 0.05))
		elseif e.Modell:GetScale() ~= 1 then
			e.Modell:ScaleTo(1)
		end
		e.Modell:PivotTo(CFrame.new(e.Ort + Vector3.new(0, math.sin(zeit * 2 + id) * 0.4, 0)) * CFrame.Angles(0, zeit * 0.9 + id, 0))
		e.Schrift.TextColor3 = if luft >= e.Preis then Color3.fromRGB(130, 255, 130) else Color3.fromRGB(255, 135, 135)
	end
	local meine = anzeigen[ich]
	for i = #gesaugt, 1, -1 do
		local g = gesaugt[i]
		local t = (zeit - g.Zeit) / 0.35
		if t >= 1 or not meine then
			g.Modell:Destroy()
			table.remove(gesaugt, i)
			if meine then
				meine.Platzen.Color = ColorSequence.new(WEISS)
				meine.Platzen:Emit(25)
			end
		else
			g.Modell:ScaleTo(1 - t * 0.8)
			g.Modell:PivotTo(g.Start:Lerp(meine.Blase.CFrame, t * t) * CFrame.Angles(0, t * 9, 0))
		end
	end
end

RunService.RenderStepped:Connect(function(dt: number)
	local zeit = os.clock()
	eierBewegen(zeit)
	local meineFigur = ich.Character
	local meineWurzel = meineFigur and meineFigur:FindFirstChild("HumanoidRootPart") :: BasePart?
	local auge = workspace.CurrentCamera
	Effekte.bewegen(zeit, meineWurzel, if auge then auge.CFrame.Position else Vector3.zero)
	if geschenkPunkt.Visible then -- das Geschenk wackelt, bis man es abholt
		geschenkKnopf.Rotation = if zeit % 2 < 0.6 then math.sin(zeit * 30) * 6 else 0
	end
	local weich = 1 - math.exp(-8 * dt)
	for _, spieler in Players:GetPlayers() do
		local figur = spieler.Character
		local kopf = figur and figur:FindFirstChild("Head") :: BasePart?
		local wurzel = figur and figur:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- Spieler in anderen Welten muss man nicht zeichnen
		local weitWeg = meineWurzel and wurzel and (wurzel.Position - meineWurzel.Position).Magnitude > 400
		if not kopf or not wurzel or weitWeg then
			anzeigeWeg(spieler)
			continue
		end
		local a = anzeigen[spieler]
		if not a then
			a = neueAnzeige()
			anzeigen[spieler] = a
		end

		-- Blase vor dem Mund
		local luft = (spieler:GetAttribute("Luft") or 0) :: number
		local voll = math.max((spieler:GetAttribute("Platz") or 1) :: number, 1)
		local stufe = (spieler:GetAttribute("KaugummiStufe") or 1) :: number
		local anteil = math.clamp(luft / voll, 0, 1)
		local ziel = math.max(Config.blasenGroesse(luft, voll, stufe), 0.1)
		if anteil >= 1 then
			ziel += math.sin(zeit * 9) * 0.12 -- volle Blasen zittern
		end
		a.Groesse += (ziel - a.Groesse) * weich
		a.Blase.Transparency = if luft > 0 then 0.25 else 1
		local kaugummiFarbe = Config.Kaugummis[stufe].Farbe
		a.Blase.Color = kaugummiFarbe:Lerp(WEISS, 0.14 + math.sin(zeit * 2.2) * 0.12) -- schimmert
		local dicke = a.Groesse * (1 + math.sin(zeit * 26) * 0.07 * a.Stoss)
		a.Blase.Size = Vector3.one * dicke
		a.Blase.CFrame = kopf.CFrame * CFrame.new(0, -0.25, -(kopf.Size.Z / 2 + a.Groesse / 2 - 0.05))
		for i, g in a.Glanz do
			local richtung = if i == 1 then Vector3.new(-0.5, 0.66, 0.5) else Vector3.new(0.45, 0.7, 0.5)
			g.Size = Vector3.one * a.Groesse * (if i == 1 then 0.14 else 0.08)
			g.CFrame = a.Blase.CFrame * CFrame.new(richtung * a.Groesse * 0.47)
			g.Transparency = if luft > 0 then 0.25 else 1
		end
		if luft <= 0 and a.Luft > 0 then
			a.Platzen.Color = ColorSequence.new(a.Blase.Color)
			a.Platzen:Emit(45)
		end
		if luft > a.Luft then
			a.Stoss = 1 -- beim Tippen wackelt die Blase
		end
		a.Stoss = math.max(0, a.Stoss - dt * 3)
		a.Luft = luft

		-- Tiere laufen hinterher
		local namen = (spieler:GetAttribute("TiereDabei") or "") :: string
		if namen ~= a.Liste then
			a.Liste = namen
			for _, m in a.Tiere do
				m:Destroy()
			end
			a.Tiere, a.Lider, a.Beine = {}, {}, {}
			if namen ~= "" then
				for i, name in string.split(namen, ",") do
					local gold = string.sub(name, 1, 1) == "*" -- ein Stern davor heißt golden
					local m = Tierbau.bauen(if gold then string.sub(name, 2) else name, gold)
					local beine: { Bein } = {}
					for _, p in m:GetChildren() do
						if p.Name == "Bein" and p:IsA("BasePart") then -- vorne links und hinten rechts laufen im gleichen Takt
							local ort = p.CFrame
							table.insert(beine, { Teil = p, Ort = ort, Huefte = CFrame.new(ort.X, 0.8, if ort.Z < 0.5 then -0.25 else 1.25), Takt = if (ort.X > 0) == (ort.Z > 0.5) then 1 else -1 })
						end
					end
					table.insert(a.Beine, beine)
					m:PivotTo(wurzel.CFrame * CFrame.new(plaetze[i] or Vector3.new(0, 0, 8)))
					m.Parent = welt
					table.insert(a.Tiere, m)
					local lider: { BasePart } = {}
					for _, p in m:GetChildren() do
						if p.Name == "Lid" then
							table.insert(lider, p :: BasePart)
						end
					end
					table.insert(a.Lider, lider)
				end
			end
		end
		local laeuft = wurzel.AssemblyLinearVelocity.Magnitude > 2
		for i, m in a.Tiere do
			local zu = (zeit * 0.3 + i * 0.37) % 1 < 0.04 -- ab und zu blinzeln
			for _, lid in a.Lider[i] do
				lid.Transparency = if zu then 0 else 1
			end
			local huepfen = if laeuft then math.abs(math.sin(zeit * 10 + i)) * 0.8 else 0
			local platz = plaetze[i] or Vector3.new(0, 0, 8)
			local soll = wurzel.CFrame * CFrame.new(platz.X, -3 + huepfen, platz.Z)
			if laeuft then -- beim Laufen wackeln sie ein bisschen
				soll *= CFrame.Angles(math.sin(zeit * 10 + i) * 0.1, 0, math.sin(zeit * 5 + i) * 0.1)
			else -- im Stehen schauen sie sich um
				soll *= CFrame.Angles(0, math.sin(zeit * 1.3 + i * 2) * 0.18, 0)
			end
			local jetzt = m:GetPivot()
			if (jetzt.Position - soll.Position).Magnitude > 60 then
				m:PivotTo(soll) -- nach einer Reise sofort da sein
			else
				m:PivotTo(jetzt:Lerp(soll, weich))
			end
			if laeuft or a.Lief then -- die Beine schwingen; beim Anhalten stellen sie sich wieder gerade hin
				local lage = m:GetPivot()
				local schwung = if laeuft then math.sin(zeit * 14 + i) * 0.7 else 0
				for _, b in a.Beine[i] do
					b.Teil.CFrame = lage * b.Huefte * CFrame.Angles(schwung * b.Takt, 0, 0) * b.Huefte:Inverse() * b.Ort
				end
			end
		end
		a.Lief = laeuft
	end
end)

-- Fertig: anzeigen -----------------------------------------------------------------------------------------------------------
bild.Parent = ich:WaitForChild("PlayerGui")
groesseAnpassen()
local kamera = workspace.CurrentCamera
if kamera then
	kamera:GetPropertyChangedSignal("ViewportSize"):Connect(groesseAnpassen)
end
