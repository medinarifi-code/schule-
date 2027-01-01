-- OBERFLÄCHE (Spieler): Knöpfe, Laden, Rucksack, die Blase und die Tiere.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Tierbau = require(ReplicatedStorage:WaitForChild("Tierbau"))
local ereignisse = ReplicatedStorage:WaitForChild("Ereignisse")
local tippen = ereignisse:WaitForChild("Tippen") :: RemoteEvent
local kaufen = ereignisse:WaitForChild("Kaufen") :: RemoteEvent
local tierAktion = ereignisse:WaitForChild("TierAktion") :: RemoteEvent
local tierListe = ereignisse:WaitForChild("TierListe") :: RemoteEvent
local meldung = ereignisse:WaitForChild("Meldung") :: RemoteEvent
local eiGeoeffnet = ereignisse:WaitForChild("EiGeoeffnet") :: RemoteEvent
local plopp = ereignisse:WaitForChild("Plopp") :: RemoteEvent

local ich = Players.LocalPlayer
local PINK = Color3.fromRGB(255, 85, 165)
local LILA = Color3.fromRGB(58, 28, 88)
local GRUEN = Color3.fromRGB(45, 175, 85)
local ROT = Color3.fromRGB(225, 65, 80)
local BLAU = Color3.fromRGB(60, 135, 240)
local GOLD = Color3.fromRGB(255, 200, 60)
local GRAU = Color3.fromRGB(150, 145, 165)
local CREME = Color3.fromRGB(255, 244, 250)
local WEISS = Color3.new(1, 1, 1)
local SCHRIFT = Enum.Font.FredokaOne

local function wert(name: string): number
	return (ich:GetAttribute(name) or 0) :: number
end

-- Bau-Helfer ---------------------------------------------------------------------
local bild = Instance.new("ScreenGui")
bild.Name = "KaugummiOberflaeche"
bild.ResetOnSpawn = false
bild.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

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
-- Oben hell, unten eine dunkle Kante: so sieht ein Knopf dick und rund aus
local KNOPF_FORM = ColorSequence.new({
	ColorSequenceKeypoint.new(0, WEISS),
	ColorSequenceKeypoint.new(0.84, Color3.fromRGB(226, 226, 232)),
	ColorSequenceKeypoint.new(0.85, Color3.fromRGB(168, 164, 182)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 156, 176)),
})
local function kontur(o: Instance, farbe: Color3, dicke: number)
	neu("UIStroke", o, { Color = farbe, Thickness = dicke, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
end

local function text(eltern: Instance, inhalt: string, groesse: number, werte: { [string]: any }): TextLabel
	local alle: { [string]: any } = {
		BackgroundTransparency = 1, Text = inhalt, TextSize = groesse, Font = SCHRIFT, TextColor3 = LILA,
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
	rund(k, 14)
	verlauf(k, KNOPF_FORM, 90)
	kontur(k, LILA, math.max(1.2, groesse / 14))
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
	k.MouseButton1Down:Connect(gross(0.94))
	k.MouseButton1Up:Connect(gross(1))
	return k
end

-- Alles wird auf kleinen Handys automatisch kleiner
local skalen: { UIScale } = {}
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
end

local function ton(hoehe: number)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = 0.25
	s.PlaybackSpeed = hoehe
	s.Parent = bild
	s:Play()
	task.delay(2, function()
		s:Destroy()
	end)
end

-- Oben: Balken für die Blase --------------------------------------------------------
local oben = neu("Frame", bild, {
	Name = "Oben", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12),
	Size = UDim2.fromOffset(440, 84), BackgroundTransparency = 1,
})
skalieren(oben)
local balken = neu("Frame", oben, { Size = UDim2.fromOffset(440, 46), BackgroundColor3 = Color3.fromRGB(44, 26, 66), ClipsDescendants = true })
rund(balken, 23)
rand(balken, WEISS, 3)
local fuellung = neu("Frame", balken, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = PINK })
rund(fuellung, 23)
verlauf(fuellung, ColorSequence.new(WEISS, Color3.fromRGB(190, 180, 205)), 90)
local schimmer = neu("Frame", balken, { Position = UDim2.fromOffset(24, 7), Size = UDim2.fromOffset(392, 7), BackgroundColor3 = WEISS, BackgroundTransparency = 0.72, ZIndex = 2 })
rund(schimmer, 4)
local balkenText = text(balken, "", 24, { Size = UDim2.fromScale(1, 1), ZIndex = 3, TextColor3 = WEISS })
kontur(balkenText, LILA, 2)
local balkenBlase = neu("Frame", oben, { Position = UDim2.fromOffset(-22, -7), Size = UDim2.fromOffset(60, 60), BackgroundColor3 = PINK, ZIndex = 4 })
rund(balkenBlase, 30)
rand(balkenBlase, WEISS, 3)
verlauf(balkenBlase, ColorSequence.new(WEISS, Color3.fromRGB(195, 180, 210)), 60)
local blasenGlanz = neu("Frame", balkenBlase, { Position = UDim2.fromOffset(13, 11), Size = UDim2.fromOffset(15, 15), BackgroundColor3 = WEISS, BackgroundTransparency = 0.15 })
rund(blasenGlanz, 8)
local hinweis = text(oben, "", 18, {
	Position = UDim2.fromOffset(20, 54), Size = UDim2.fromOffset(400, 32), TextColor3 = WEISS,
	BackgroundTransparency = 0.35, BackgroundColor3 = Color3.fromRGB(44, 26, 66),
})
rund(hinweis, 16)

-- Links: Münzen und Knöpfe --------------------------------------------------------------
local links = neu("Frame", bild, {
	Name = "Links", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.4, 0),
	Size = UDim2.fromOffset(190, 200), BackgroundTransparency = 1,
})
skalieren(links)
local muenzFeld = neu("Frame", links, { Size = UDim2.fromOffset(190, 54), BackgroundColor3 = Color3.fromRGB(44, 26, 66), BackgroundTransparency = 0.1 })
rund(muenzFeld, 27)
rand(muenzFeld, GOLD, 3)
local muenze = neu("Frame", muenzFeld, { Position = UDim2.fromOffset(8, 7), Size = UDim2.fromOffset(40, 40), BackgroundColor3 = GOLD })
rund(muenze, 20)
rand(muenze, Color3.fromRGB(205, 130, 20), 3)
verlauf(muenze, ColorSequence.new(WEISS, Color3.fromRGB(235, 190, 150)), 60)
local praegung = neu("Frame", muenze, { Position = UDim2.fromOffset(9, 9), Size = UDim2.fromOffset(22, 22), BackgroundColor3 = Color3.fromRGB(255, 226, 130) })
rund(praegung, 11)
rand(praegung, Color3.fromRGB(225, 155, 35), 2)
local muenzText = text(muenzFeld, "0", 26, { Position = UDim2.fromOffset(60, 0), Size = UDim2.fromOffset(120, 54), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = WEISS })
local ladenKnopf = knopf(links, "Laden", 24, GRUEN, { Position = UDim2.fromOffset(0, 70), Size = UDim2.fromOffset(170, 60) })
rand(ladenKnopf, WEISS, 3)
local tiereKnopf = knopf(links, "Tiere", 24, BLAU, { Position = UDim2.fromOffset(0, 144), Size = UDim2.fromOffset(170, 60) })
rand(tiereKnopf, WEISS, 3)
for k, zeichen in { [ladenKnopf] = "🛒", [tiereKnopf] = "🐾" } do
	text(k, zeichen, 28, { Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(40, 54), TextColor3 = WEISS })
end

-- Unten: der große Tipp-Knopf -----------------------------------------------------------
local tippKnopf = knopf(bild, "TIPPEN!", 32, PINK, {
	Name = "TippKnopf", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(240, 96),
})
rand(tippKnopf, WEISS, 4)
skalieren(tippKnopf)

-- Meldungen ---------------------------------------------------------------------------------
local meldungText = text(bild, "", 24, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 125), Size = UDim2.fromOffset(600, 50),
	BackgroundTransparency = 0, BackgroundColor3 = GRUEN, TextColor3 = WEISS, Visible = false, ZIndex = 20,
})
rund(meldungText, 25)
rand(meldungText, WEISS, 3)
skalieren(meldungText)
local meldungNr = 0
local function zeigeMeldung(inhalt: string, gut: boolean)
	meldungNr += 1
	local nr = meldungNr
	meldungText.Text = inhalt
	meldungText.BackgroundColor3 = if gut then GRUEN else ROT
	meldungText.Visible = true
	ton(if gut then 1.5 else 0.6)
	task.delay(2.5, function()
		if nr == meldungNr then
			meldungText.Visible = false
		end
	end)
end

-- Fenster ------------------------------------------------------------------------------------
local offenesFenster: Frame? = nil
local ladenListe: ScrollingFrame? = nil
local function zeigeFenster(f: Frame?)
	if offenesFenster then
		offenesFenster.Visible = false
	end
	offenesFenster = f
	if f then
		f.Visible = true
		f.Position = UDim2.fromScale(0.5, 0.56)
		TweenService:Create(f, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Position = UDim2.fromScale(0.5, 0.5) }):Play()
		if ladenListe and f.Name == "Laden" then -- gleich zum nächsten Kaugummi scrollen
			ladenListe.CanvasPosition = Vector2.new(0, math.max(wert("KaugummiStufe") - 2, 0) * 78)
		end
	end
end

local function fenster(name: string, titel: string, zeichen: string): Frame
	local f = neu("Frame", bild, {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 500),
		BackgroundColor3 = CREME, Visible = false, ZIndex = 10, Active = true,
	})
	rund(f, 24)
	rand(f, WEISS, 5)
	skalieren(f)
	verlauf(f, ColorSequence.new(WEISS, Color3.fromRGB(226, 212, 244)), 90)
	-- Kopfleiste mit Farbverlauf (oben rund, unten gerade)
	local leistenFarbe = ColorSequence.new(Color3.fromRGB(255, 92, 168), Color3.fromRGB(124, 72, 220))
	local kopf = neu("Frame", f, { Size = UDim2.fromOffset(760, 66), BackgroundColor3 = WEISS })
	rund(kopf, 24)
	verlauf(kopf, leistenFarbe, 0)
	verlauf(neu("Frame", f, { Position = UDim2.fromOffset(0, 34), Size = UDim2.fromOffset(760, 32), BackgroundColor3 = WEISS }), leistenFarbe, 0)
	text(f, zeichen, 34, { Position = UDim2.fromOffset(18, 8), Size = UDim2.fromOffset(50, 50), TextColor3 = WEISS })
	local t = text(f, titel, 34, { Position = UDim2.fromOffset(76, 8), Size = UDim2.fromOffset(380, 50), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = WEISS })
	kontur(t, LILA, 2.5)
	knopf(f, "X", 28, ROT, { Position = UDim2.fromOffset(700, 10), Size = UDim2.fromOffset(46, 46) }).Activated:Connect(function()
		zeigeFenster(nil)
	end)
	return f
end

-- Laden ------------------------------------------------------------------------------------------
local laden = fenster("Laden", "Kaugummi-Laden", "🛒")
local liste = neu("ScrollingFrame", laden, {
	Position = UDim2.fromOffset(24, 76), Size = UDim2.fromOffset(430, 400), BackgroundTransparency = 1,
	CanvasSize = UDim2.fromOffset(0, #Config.Kaugummis * 78 + 4), ScrollBarThickness = 8, ScrollBarImageColor3 = LILA,
})
ladenListe = liste
type Zeile = { Knopf: TextButton, Nr: number }
local zeilen: { Zeile } = {}
for nr, k in Config.Kaugummis do
	local z = neu("Frame", liste, { Position = UDim2.fromOffset(0, (nr - 1) * 78), Size = UDim2.fromOffset(412, 70), BackgroundColor3 = WEISS })
	rund(z, 16)
	rand(z, Color3.fromRGB(224, 208, 236), 2)
	z.Position += UDim2.fromOffset(3, 3)
	local kugel = neu("Frame", z, { Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = k.Farbe })
	rund(kugel, 24)
	verlauf(kugel, ColorSequence.new(WEISS, Color3.fromRGB(180, 165, 195)), 60)
	local glanz = neu("Frame", kugel, { Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(12, 12), BackgroundColor3 = WEISS, BackgroundTransparency = 0.2 })
	rund(glanz, 6)
	text(z, k.Name, 24, { Position = UDim2.fromOffset(74, 8), Size = UDim2.fromOffset(190, 30), TextXAlignment = Enum.TextXAlignment.Left })
	text(z, Config.zahl(k.Platz) .. " Platz", 18, { Position = UDim2.fromOffset(74, 37), Size = UDim2.fromOffset(190, 24), TextColor3 = GRAU, TextXAlignment = Enum.TextXAlignment.Left })
	local b = knopf(z, "", 20, GRUEN, { Position = UDim2.fromOffset(272, 12), Size = UDim2.fromOffset(128, 46) })
	b.Activated:Connect(function()
		if nr == wert("KaugummiStufe") + 1 then
			kaufen:FireServer("Kaugummi")
		end
	end)
	table.insert(zeilen, { Knopf = b, Nr = nr })
end

local klickFeld = neu("Frame", laden, { Position = UDim2.fromOffset(474, 76), Size = UDim2.fromOffset(262, 400), BackgroundColor3 = WEISS })
rund(klickFeld, 18)
rand(klickFeld, Color3.fromRGB(224, 208, 236), 2)
local blitz = neu("Frame", klickFeld, { Position = UDim2.fromOffset(21, 96), Size = UDim2.fromOffset(220, 118), BackgroundColor3 = Color3.fromRGB(255, 234, 244) })
rund(blitz, 16)
text(klickFeld, "⚡ Klick-Power", 26, { Position = UDim2.fromOffset(0, 20), Size = UDim2.fromOffset(262, 36) })
local klickStufe = text(klickFeld, "", 20, { Position = UDim2.fromOffset(0, 60), Size = UDim2.fromOffset(262, 28), TextColor3 = GRAU })
local klickJetzt = text(klickFeld, "", 56, { Position = UDim2.fromOffset(0, 108), Size = UDim2.fromOffset(262, 70), TextColor3 = PINK })
text(klickFeld, "Luft pro Tipp", 20, { Position = UDim2.fromOffset(0, 178), Size = UDim2.fromOffset(262, 28) })
local klickDanach = text(klickFeld, "", 20, { Position = UDim2.fromOffset(0, 244), Size = UDim2.fromOffset(262, 28), TextColor3 = GRUEN })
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
local function tierBild(eltern: Instance, name: string, werte: { [string]: any }): ViewportFrame
	local v = neu("ViewportFrame", eltern, werte)
	v.BackgroundTransparency = 1
	v.Ambient = Color3.fromRGB(190, 190, 200)
	v.LightColor = WEISS
	v.LightDirection = Vector3.new(-1, -1, 1)
	Tierbau.bauen(name).Parent = v
	local kamera = Instance.new("Camera")
	kamera.FieldOfView = 40
	kamera.CFrame = CFrame.lookAt(Vector3.new(3.2, 3.2, -6), Vector3.new(0, 1.6, 0))
	kamera.Parent = v
	v.CurrentCamera = kamera
	return v
end

-- Rucksack mit Tieren --------------------------------------------------------------------------------
local rucksack = fenster("Rucksack", "Meine Tiere", "🐾")
local besteKnopf = knopf(rucksack, "Beste nehmen", 22, GRUEN, { Position = UDim2.fromOffset(480, 10), Size = UDim2.fromOffset(204, 46) })
besteKnopf.Activated:Connect(function()
	tierAktion:FireServer("Beste")
end)
local tierFeld = neu("ScrollingFrame", rucksack, {
	Position = UDim2.fromOffset(24, 76), Size = UDim2.fromOffset(716, 400), BackgroundTransparency = 1,
	CanvasSize = UDim2.new(), ScrollBarThickness = 8, ScrollBarImageColor3 = LILA,
})
local leerText = text(rucksack, "Noch keine Tiere. Öffne ein Ei in der Arena!", 24, { Position = UDim2.fromOffset(24, 220), Size = UDim2.fromOffset(712, 40) })

tierListe.OnClientEvent:Connect(function(tiere: { { Id: number, Name: string, Dabei: boolean } })
	tierFeld:ClearAllChildren()
	leerText.Visible = #tiere == 0
	tiere = table.clone(tiere)
	table.sort(tiere, function(a, b)
		if a.Dabei ~= b.Dabei then
			return a.Dabei
		end
		local ba, bb = Config.Tiere[a.Name].Bonus, Config.Tiere[b.Name].Bonus
		if ba ~= bb then
			return ba > bb
		end
		return a.Id < b.Id
	end)
	for i, tier in tiere do
		local info = Config.Tiere[tier.Name]
		local spalte, reihe = (i - 1) % 4, (i - 1) // 4
		local karte = neu("Frame", tierFeld, { Position = UDim2.fromOffset(4 + spalte * 176, 4 + reihe * 232), Size = UDim2.fromOffset(166, 222), BackgroundColor3 = WEISS })
		rund(karte, 16)
		rand(karte, if tier.Dabei then GRUEN else Color3.fromRGB(225, 215, 230), 3)
		local buehne = neu("Frame", karte, { Position = UDim2.fromOffset(8, 8), Size = UDim2.fromOffset(150, 96), BackgroundColor3 = Config.SeltenheitFarben[info.Seltenheit]:Lerp(WEISS, 0.55) })
		rund(buehne, 12)
		verlauf(buehne, ColorSequence.new(WEISS, Color3.fromRGB(205, 200, 222)), 90)
		tierBild(karte, tier.Name, { Position = UDim2.fromOffset(23, 2), Size = UDim2.fromOffset(120, 104) })
		text(karte, tier.Name, 20, { Position = UDim2.fromOffset(0, 104), Size = UDim2.fromOffset(166, 24) })
		text(karte, info.Seltenheit .. "  +" .. math.round(info.Bonus * 100) .. "%", 16, {
			Position = UDim2.fromOffset(0, 128), Size = UDim2.fromOffset(166, 20), TextColor3 = Config.SeltenheitFarben[info.Seltenheit],
		})
		local b = knopf(karte, if tier.Dabei then "Dabei" else "Mitnehmen", 18, if tier.Dabei then GRUEN else BLAU, { Position = UDim2.fromOffset(10, 154), Size = UDim2.fromOffset(146, 30) })
		b.Activated:Connect(function()
			tierAktion:FireServer("Umschalten", tier.Id)
		end)
		local frei = neu("TextButton", karte, {
			Position = UDim2.fromOffset(10, 188), Size = UDim2.fromOffset(146, 28), BackgroundTransparency = 1,
			Text = "Freilassen", TextSize = 16, Font = SCHRIFT, TextColor3 = ROT,
		})
		local sicher = false
		frei.Activated:Connect(function()
			if sicher then
				tierAktion:FireServer("Freilassen", tier.Id)
			else
				sicher = true
				frei.Text = "Wirklich? Nochmal!"
			end
		end)
	end
	tierFeld.CanvasSize = UDim2.fromOffset(0, math.ceil(#tiere / 4) * 232 + 8)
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

-- Ei öffnen ---------------------------------------------------------------------------------------------
local eiBild = neu("Frame", bild, { Name = "EiBild", Size = UDim2.fromScale(1, 1), BackgroundColor3 = LILA, BackgroundTransparency = 0.35, Visible = false, ZIndex = 30, Active = true })
local eiMitte = neu("Frame", eiBild, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(420, 440), BackgroundTransparency = 1 })
skalieren(eiMitte)
local eiNr = 0
eiGeoeffnet.OnClientEvent:Connect(function(eiName: string, tierName: string)
	eiNr += 1
	local nr = eiNr
	zeigeFenster(nil)
	for _, altes in eiMitte:GetChildren() do
		if altes:IsA("GuiObject") then
			altes:Destroy()
		end
	end
	eiBild.Visible = true

	local farbe = PINK
	for _, ei in Config.Eier do
		if ei.Name == eiName then
			farbe = ei.Farbe
		end
	end
	-- ein echtes 3D-Ei mit Punkten
	local ei = neu("ViewportFrame", eiMitte, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(210, 220), Size = UDim2.fromOffset(340, 340),
		BackgroundTransparency = 1, Ambient = Color3.fromRGB(170, 165, 185), LightColor = WEISS, LightDirection = Vector3.new(-1, -1, 1),
	})
	local schale = neu("Part", ei, { Name = "Schale", Size = Vector3.new(3, 4, 3), CFrame = CFrame.new(), Color = farbe, Material = Enum.Material.SmoothPlastic })
	neu("SpecialMesh", schale, { MeshType = Enum.MeshType.Sphere })
	for i = 0, 11 do
		local hoehe = ({ 0.65, -0.7, 1.3, -0.05 })[i % 4 + 1]
		local weit = 1.5 * math.sqrt(1 - (hoehe / 2) ^ 2) - 0.14
		local w = i * math.pi / 6
		neu("Part", ei, {
			Name = "Punkt", Shape = Enum.PartType.Ball, Size = Vector3.one * (if i % 2 == 0 then 0.5 else 0.7),
			CFrame = CFrame.new(math.sin(w) * weit, hoehe, math.cos(w) * weit), Color = farbe:Lerp(WEISS, 0.65), Material = Enum.Material.SmoothPlastic,
		})
	end
	local eiKamera = neu("Camera", ei, { FieldOfView = 40, CFrame = CFrame.lookAt(Vector3.new(0, 1, -6.5), Vector3.zero) })
	ei.CurrentCamera = eiKamera
	for i = 1, 10 do -- das Ei wackelt immer stärker
		ei.Rotation = (if i % 2 == 0 then 1 else -1) * i * 2
		ton(0.8 + i * 0.08)
		task.wait(0.1)
	end
	if nr ~= eiNr then
		return
	end
	ei:Destroy()

	local info = Config.Tiere[tierName]
	local strahl = Config.SeltenheitFarben[info.Seltenheit]:Lerp(WEISS, 0.35)
	for i, g in { 330, 270, 210 } do -- Lichtkreise hinter dem Tier
		local schein = neu("Frame", eiMitte, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(210, 160), Size = UDim2.fromOffset(g, g), BackgroundColor3 = strahl, BackgroundTransparency = 0.9 - i * 0.14 })
		rund(schein, 165)
	end
	tierBild(eiMitte, tierName, { Position = UDim2.fromOffset(60, 30), Size = UDim2.fromOffset(300, 270) })
	local nameText = text(eiMitte, tierName .. "!", 50, { Position = UDim2.fromOffset(0, 300), Size = UDim2.fromOffset(420, 56), TextColor3 = WEISS })
	kontur(nameText, LILA, 4)
	local zeile = text(eiMitte, info.Seltenheit .. "   +" .. math.round(info.Bonus * 100) .. "% Kaugummi-Kraft", 24, {
		Position = UDim2.fromOffset(0, 364), Size = UDim2.fromOffset(420, 44), TextColor3 = WEISS,
		BackgroundTransparency = 0, BackgroundColor3 = Config.SeltenheitFarben[info.Seltenheit],
	})
	rund(zeile, 22)
	rand(zeile, WEISS, 3)
	ton(2)
	task.wait(1.6)
	if nr == eiNr then
		eiBild.Visible = false
	end
end)

-- Tippen ------------------------------------------------------------------------------------------------------
local function fliegText(inhalt: string, farbe: Color3, groesse: number)
	local x = 0.5 + (math.random() - 0.5) * 0.3
	local t = text(bild, inhalt, groesse, {
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.62), Size = UDim2.fromOffset(300, 50),
		TextColor3 = farbe, TextStrokeColor3 = LILA, TextStrokeTransparency = 0, ZIndex = 5,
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
	if eiBild.Visible or jetzt - letzterTipp < 1 / Config.MaxTippsProSekunde then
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

plopp.OnClientEvent:Connect(function(muenzen: number)
	fliegText("PLOPP! +" .. Config.zahl(muenzen), Color3.fromRGB(255, 215, 60), 42)
	ton(0.5)
	ton(1.8)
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
		hinweis.Text = "Geh in die Arena und öffne ein Ei!"
	elseif luft >= voll then
		hinweis.Text = "Voll! Ab zur Plopp-Platte oder zu den Eiern!"
	elseif kaugummi and wert("Muenzen") >= Config.klickPreis(math.max(wert("KlickStufe"), 1)) and wert("KlickStufe") < Config.MaxKlickStufe then
		hinweis.Text = "Du kannst dir im Laden etwas kaufen!"
	else
		hinweis.Text = "Tippe, um deine Blase aufzublasen!"
	end
	ladenNeu()
end
ich.AttributeChanged:Connect(anzeigeNeu)
anzeigeNeu()

-- Blasen und Tiere von ALLEN Spielern in der Welt zeigen ------------------------------------------------------------------
local welt = Instance.new("Folder")
welt.Name = "BlasenUndTiere"
welt.Parent = workspace

type Anzeige = { Blase: Part, Glanz: { Part }, Platzen: ParticleEmitter, Luft: number, Groesse: number, Tiere: { Model }, Liste: string }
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
	return { Glanz = glanz, Platzen = platzen, Luft = 0, Blase = b, Groesse = 0.1, Tiere = {}, Liste = "" }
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

local plaetze = { Vector3.new(0, 0, 6), Vector3.new(-4, 0, 4.5), Vector3.new(4, 0, 4.5) }

RunService.RenderStepped:Connect(function(dt: number)
	local zeit = os.clock()
	local weich = 1 - math.exp(-8 * dt)
	for _, spieler in Players:GetPlayers() do
		local figur = spieler.Character
		local kopf = figur and figur:FindFirstChild("Head") :: BasePart?
		local wurzel = figur and figur:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not kopf or not wurzel then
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
		local ziel = if luft > 0 then 0.5 + anteil * (2 + 0.45 * stufe) else 0.1
		if anteil >= 1 then
			ziel += math.sin(zeit * 9) * 0.12 -- volle Blasen zittern
		end
		a.Groesse += (ziel - a.Groesse) * weich
		a.Blase.Transparency = if luft > 0 then 0.25 else 1
		a.Blase.Color = Config.Kaugummis[stufe].Farbe
		a.Blase.Size = Vector3.one * a.Groesse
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
		a.Luft = luft

		-- Tiere laufen hinterher
		local namen = (spieler:GetAttribute("TiereDabei") or "") :: string
		if namen ~= a.Liste then
			a.Liste = namen
			for _, m in a.Tiere do
				m:Destroy()
			end
			a.Tiere = {}
			if namen ~= "" then
				for i, name in string.split(namen, ",") do
					local m = Tierbau.bauen(name)
					m:PivotTo(wurzel.CFrame * CFrame.new(plaetze[i] or Vector3.new(0, 0, 8)))
					m.Parent = welt
					table.insert(a.Tiere, m)
				end
			end
		end
		local laeuft = wurzel.AssemblyLinearVelocity.Magnitude > 2
		for i, m in a.Tiere do
			local huepfen = if laeuft then math.abs(math.sin(zeit * 10 + i)) * 0.8 else 0
			local platz = plaetze[i] or Vector3.new(0, 0, 8)
			local soll = wurzel.CFrame * CFrame.new(platz.X, -3 + huepfen, platz.Z)
			if laeuft then -- beim Laufen wackeln sie ein bisschen
				soll *= CFrame.Angles(math.sin(zeit * 10 + i) * 0.1, 0, math.sin(zeit * 5 + i) * 0.1)
			else -- im Stehen schauen sie sich um
				soll *= CFrame.Angles(0, math.sin(zeit * 1.3 + i * 2) * 0.18, 0)
			end
			m:PivotTo(m:GetPivot():Lerp(soll, weich))
		end
	end
end)

-- Fertig: anzeigen -----------------------------------------------------------------------------------------------------------
bild.Parent = ich:WaitForChild("PlayerGui")
groesseAnpassen()
local kamera = workspace.CurrentCamera
if kamera then
	kamera:GetPropertyChangedSignal("ViewportSize"):Connect(groesseAnpassen)
end
