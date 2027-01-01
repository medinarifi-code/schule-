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
local LILA = Color3.fromRGB(75, 35, 105)
local GRUEN = Color3.fromRGB(45, 175, 85)
local ROT = Color3.fromRGB(225, 65, 80)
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
	local k = neu("TextButton", eltern, alle)
	rund(k, 14)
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
local balken = neu("Frame", oben, { Size = UDim2.fromOffset(440, 46), BackgroundColor3 = WEISS, ClipsDescendants = true })
rund(balken, 23)
rand(balken, LILA, 4)
local fuellung = neu("Frame", balken, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = PINK })
rund(fuellung, 23)
local balkenText = text(balken, "", 24, { Size = UDim2.fromScale(1, 1), ZIndex = 3 })
local hinweis = text(oben, "", 20, {
	Position = UDim2.fromOffset(0, 54), Size = UDim2.fromOffset(440, 28), TextColor3 = WEISS,
	TextStrokeColor3 = LILA, TextStrokeTransparency = 0,
})

-- Links: Münzen und Knöpfe --------------------------------------------------------------
local links = neu("Frame", bild, {
	Name = "Links", AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 14, 0.4, 0),
	Size = UDim2.fromOffset(190, 200), BackgroundTransparency = 1,
})
skalieren(links)
local muenzFeld = neu("Frame", links, { Size = UDim2.fromOffset(190, 54), BackgroundColor3 = WEISS })
rund(muenzFeld, 27)
rand(muenzFeld, LILA, 4)
local muenze = neu("Frame", muenzFeld, { Position = UDim2.fromOffset(10, 9), Size = UDim2.fromOffset(36, 36), BackgroundColor3 = Color3.fromRGB(255, 200, 45) })
rund(muenze, 18)
rand(muenze, Color3.fromRGB(215, 145, 15), 3)
local muenzText = text(muenzFeld, "0", 26, { Position = UDim2.fromOffset(56, 0), Size = UDim2.fromOffset(124, 54), TextXAlignment = Enum.TextXAlignment.Left })
local ladenKnopf = knopf(links, "Laden", 26, GRUEN, { Position = UDim2.fromOffset(0, 70), Size = UDim2.fromOffset(150, 56) })
rand(ladenKnopf, LILA, 4)
local tiereKnopf = knopf(links, "Tiere", 26, Color3.fromRGB(60, 135, 240), { Position = UDim2.fromOffset(0, 140), Size = UDim2.fromOffset(150, 56) })
rand(tiereKnopf, LILA, 4)

-- Unten: der große Tipp-Knopf -----------------------------------------------------------
local tippKnopf = knopf(bild, "TIPPEN!", 32, PINK, {
	Name = "TippKnopf", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(230, 96),
})
rand(tippKnopf, LILA, 5)
skalieren(tippKnopf)

-- Meldungen ---------------------------------------------------------------------------------
local meldungText = text(bild, "", 24, {
	AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 125), Size = UDim2.fromOffset(600, 50),
	BackgroundTransparency = 0, BackgroundColor3 = GRUEN, TextColor3 = WEISS, Visible = false, ZIndex = 20,
})
rund(meldungText, 25)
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
		if ladenListe and f.Name == "Laden" then -- gleich zum nächsten Kaugummi scrollen
			ladenListe.CanvasPosition = Vector2.new(0, math.max(wert("KaugummiStufe") - 2, 0) * 78)
		end
	end
end

local function fenster(name: string, titel: string): Frame
	local f = neu("Frame", bild, {
		Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(760, 500),
		BackgroundColor3 = CREME, Visible = false, ZIndex = 10, Active = true,
	})
	rund(f, 24)
	rand(f, LILA, 5)
	skalieren(f)
	text(f, titel, 36, { Position = UDim2.fromOffset(26, 12), Size = UDim2.fromOffset(400, 50), TextXAlignment = Enum.TextXAlignment.Left })
	knopf(f, "X", 28, ROT, { Position = UDim2.fromOffset(696, 14), Size = UDim2.fromOffset(48, 48) }).Activated:Connect(function()
		zeigeFenster(nil)
	end)
	return f
end

-- Laden ------------------------------------------------------------------------------------------
local laden = fenster("Laden", "Kaugummi-Laden")
local liste = neu("ScrollingFrame", laden, {
	Position = UDim2.fromOffset(24, 76), Size = UDim2.fromOffset(430, 400), BackgroundTransparency = 1,
	CanvasSize = UDim2.fromOffset(0, #Config.Kaugummis * 78), ScrollBarThickness = 8, ScrollBarImageColor3 = LILA,
})
ladenListe = liste
type Zeile = { Knopf: TextButton, Nr: number }
local zeilen: { Zeile } = {}
for nr, k in Config.Kaugummis do
	local z = neu("Frame", liste, { Position = UDim2.fromOffset(0, (nr - 1) * 78), Size = UDim2.fromOffset(412, 70), BackgroundColor3 = WEISS })
	rund(z, 16)
	local kugel = neu("Frame", z, { Position = UDim2.fromOffset(12, 11), Size = UDim2.fromOffset(48, 48), BackgroundColor3 = k.Farbe })
	rund(kugel, 24)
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
text(klickFeld, "Klick-Power", 28, { Position = UDim2.fromOffset(0, 20), Size = UDim2.fromOffset(262, 36) })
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
local rucksack = fenster("Rucksack", "Meine Tiere")
local besteKnopf = knopf(rucksack, "Beste nehmen", 22, GRUEN, { Position = UDim2.fromOffset(470, 14), Size = UDim2.fromOffset(206, 48) })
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
		tierBild(karte, tier.Name, { Position = UDim2.fromOffset(23, 2), Size = UDim2.fromOffset(120, 104) })
		text(karte, tier.Name, 20, { Position = UDim2.fromOffset(0, 104), Size = UDim2.fromOffset(166, 24) })
		text(karte, info.Seltenheit .. "  +" .. math.round(info.Bonus * 100) .. "%", 16, {
			Position = UDim2.fromOffset(0, 128), Size = UDim2.fromOffset(166, 20), TextColor3 = Config.SeltenheitFarben[info.Seltenheit],
		})
		local b = knopf(karte, if tier.Dabei then "Dabei" else "Mitnehmen", 18, if tier.Dabei then GRUEN else Color3.fromRGB(60, 135, 240), { Position = UDim2.fromOffset(10, 154), Size = UDim2.fromOffset(146, 30) })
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
	local ei = neu("Frame", eiMitte, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(210, 220), Size = UDim2.fromOffset(190, 250), BackgroundColor3 = farbe })
	neu("UICorner", ei, { CornerRadius = UDim.new(0.5, 0) })
	rand(ei, WEISS, 6)
	for _, p in { { 40, 60, 34 }, { 110, 90, 46 }, { 55, 150, 40 } } do
		local punkt = neu("Frame", ei, { Position = UDim2.fromOffset(p[1], p[2]), Size = UDim2.fromOffset(p[3], p[3]), BackgroundColor3 = WEISS, BackgroundTransparency = 0.3 })
		rund(punkt, 30)
	end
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
	tierBild(eiMitte, tierName, { Position = UDim2.fromOffset(60, 30), Size = UDim2.fromOffset(300, 270) })
	text(eiMitte, tierName .. "!", 50, { Position = UDim2.fromOffset(0, 300), Size = UDim2.fromOffset(420, 56), TextColor3 = WEISS })
	local zeile = text(eiMitte, info.Seltenheit .. "   +" .. math.round(info.Bonus * 100) .. "% Kaugummi-Kraft", 24, {
		Position = UDim2.fromOffset(0, 364), Size = UDim2.fromOffset(420, 44), TextColor3 = WEISS,
		BackgroundTransparency = 0, BackgroundColor3 = Config.SeltenheitFarben[info.Seltenheit],
	})
	rund(zeile, 22)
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

type Anzeige = { Blase: Part, Groesse: number, Tiere: { Model }, Liste: string }
local anzeigen: { [Player]: Anzeige } = {}

local function neueAnzeige(): Anzeige
	local b = Instance.new("Part")
	b.Name = "Blase"
	b.Shape = Enum.PartType.Ball
	b.Size = Vector3.new(0.1, 0.1, 0.1)
	b.Material = Enum.Material.SmoothPlastic
	b.Reflectance = 0.1
	b.Transparency = 1
	b.Anchored = true
	b.CanCollide = false
	b.CanTouch = false
	b.CanQuery = false
	b.CastShadow = false
	b.Parent = welt
	return { Blase = b, Groesse = 0.1, Tiere = {}, Liste = "" }
end

local function anzeigeWeg(spieler: Player)
	local a = anzeigen[spieler]
	if a then
		a.Blase:Destroy()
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
