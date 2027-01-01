-- EFFEKTE: Töne, Konfetti, Lichtstrahlen und alles, was sich in der Welt bewegt.
-- Läuft nur beim Spieler. Was weit weg ist, wird nicht bewegt, damit es auch auf dem Handy flüssig bleibt.

local TweenService = game:GetService("TweenService")

local Config = require(script.Parent.Config)
local Gelaende = require(script.Parent.Gelaende)

local Effekte = {}

local WEISS = Color3.new(1, 1, 1)
local BUNT = {
	Color3.fromRGB(255, 90, 150), Color3.fromRGB(255, 205, 65), Color3.fromRGB(90, 195, 255), Color3.fromRGB(170, 115, 250), Color3.fromRGB(95, 225, 140),
}

-- TÖNE ---------------------------------------------------------------------------------------
-- Ein Ton, der in Roblox schon drin ist, verschieden hoch abgespielt
local tonOrt: Instance? = nil
function Effekte.tonAn(ort: Instance)
	tonOrt = ort
end
function Effekte.ton(hoehe: number, laut: number?)
	local s = Instance.new("Sound")
	s.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	s.Volume = laut or 0.25
	s.PlaybackSpeed = hoehe
	s.Parent = tonOrt
	s:Play()
	task.delay(2, function()
		s:Destroy()
	end)
end
-- Kleine Melodien: mehrere Töne nacheinander
local MELODIEN = {
	Kaufen = { 1, 1.26, 1.5 },
	Plopp = { 1.9, 0.5, 1.2, 1.5 },
	Normal = { 1.2, 1.5 },
	Selten = { 1.2, 1.5, 1.8 },
	Episch = { 1, 1.26, 1.5, 2 },
	["Legendär"] = { 1, 1.26, 1.5, 2, 1.5, 2, 2.5 },
	Geschenk = { 1, 1.33, 1.68, 2 },
	Reise = { 0.7, 0.9, 1.2, 1.6 },
} :: { [string]: { number } }
function Effekte.melodie(name: string)
	for i, hoehe in MELODIEN[name] do
		task.delay((i - 1) * 0.09, Effekte.ton, hoehe, 0.3)
	end
end

-- AUF DEM BILDSCHIRM ---------------------------------------------------------------------------
function Effekte.konfetti(eltern: Instance, x: number, y: number, weit: number, anzahl: number, farbe: Color3?)
	for i = 1, anzahl do
		local s = Instance.new("Frame")
		s.Name = "Konfetti"
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.BorderSizePixel = 0
		s.Size = UDim2.fromOffset(math.random(8, 14), math.random(12, 20))
		s.BackgroundColor3 = if farbe and i % 2 == 0 then farbe else BUNT[i % #BUNT + 1]
		s.Rotation = math.random(0, 360)
		s.Position = UDim2.fromScale(x, y)
		s.ZIndex = 18
		s.Parent = eltern
		local w, r = math.random() * math.pi * 2, weit * (0.35 + math.random() * 0.65)
		local hin = UDim2.new(x, math.cos(w) * r, y, math.sin(w) * r)
		local raus = TweenService:Create(s, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = hin, Rotation = s.Rotation + math.random(-200, 200) })
		raus.Completed:Connect(function()
			local fall = TweenService:Create(s, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Position = hin + UDim2.fromOffset(math.random(-40, 40), weit * 1.1), Rotation = s.Rotation + math.random(-400, 400), BackgroundTransparency = 1,
			})
			fall.Completed:Connect(function()
				s:Destroy()
			end)
			fall:Play()
		end)
		raus:Play()
	end
end

-- Lichtstrahlen, die sich drehen (der Rahmen muss ClipsDescendants haben)
function Effekte.strahlen(eltern: Instance, x: number, y: number, lang: number, farbe: Color3): Frame
	local mitte = Instance.new("Frame")
	mitte.Name = "Strahlen"
	mitte.AnchorPoint = Vector2.new(0.5, 0.5)
	mitte.Position = UDim2.fromOffset(x, y)
	mitte.Size = UDim2.fromOffset(2, 2)
	mitte.BackgroundTransparency = 1
	mitte.Parent = eltern
	for i = 0, 5 do -- ein Balken durch die Mitte sind zwei Strahlen
		local s = Instance.new("Frame")
		s.AnchorPoint = Vector2.new(0.5, 0.5)
		s.Position = UDim2.fromScale(0.5, 0.5)
		s.Size = UDim2.fromOffset(if i % 2 == 0 then 30 else 18, lang)
		s.Rotation = i * 30
		s.BorderSizePixel = 0
		s.BackgroundColor3 = farbe
		s.BackgroundTransparency = 0.6
		s.Parent = mitte
	end
	TweenService:Create(mitte, TweenInfo.new(4, Enum.EasingStyle.Linear), { Rotation = 120 }):Play()
	return mitte
end

-- IN DER WELT --------------------------------------------------------------------------------------
local ordner = Instance.new("Folder")
ordner.Name = "Weltleben"

local function teil(name: string, groesse: Vector3, farbe: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = groesse
	p.Color = farbe
	p.Material = material
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = ordner
	return p
end

type Wetter = { Farbe: Color3, Farbe2: Color3, Groesse: number, Rate: number, Tempo: number, Licht: number, Bild: string }
local GLITZER, PUNKT = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local WETTER: { Wetter } = {
	{ Farbe = Color3.fromRGB(255, 170, 210), Farbe2 = WEISS, Groesse = 0.5, Rate = 14, Tempo = 4, Licht = 0.3, Bild = GLITZER }, -- Blütenstaub
	{ Farbe = Color3.fromRGB(170, 220, 90), Farbe2 = Color3.fromRGB(255, 230, 120), Groesse = 0.45, Rate = 12, Tempo = 3, Licht = 0.4, Bild = GLITZER }, -- Glühwürmchen
	{ Farbe = WEISS, Farbe2 = Color3.fromRGB(215, 235, 255), Groesse = 0.55, Rate = 70, Tempo = 9, Licht = 0.1, Bild = PUNKT }, -- Schnee
	{ Farbe = Color3.fromRGB(150, 230, 255), Farbe2 = Color3.fromRGB(255, 160, 235), Groesse = 0.5, Rate = 16, Tempo = 2, Licht = 1, Bild = GLITZER }, -- Sternenstaub
}

type Falter = { Koerper: Part, Links: Part, Rechts: Part, Ort: Vector3, Start: number }
local wetterTeil: Part? = nil
local staub: ParticleEmitter? = nil
local staubTeil: Part? = nil
local falter: { Falter } = {}
local muenzen: { Part } = {}
local schnuppe: Part? = nil
local schnuppeZeit, schnuppeVon, schnuppeNach = 0, Vector3.zero, Vector3.zero
local weltNr = 1
local suchZeit = -10 -- wann zuletzt nach drehenden Teilen gesucht wurde
local anfang: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any

-- Räumt das alte Weltleben weg und baut das neue
function Effekte.weltSetzen(nr: number)
	weltNr = nr
	suchZeit = -10
	ordner:ClearAllChildren()
	falter, muenzen = {}, {}
	local mitte = Config.Welten[nr].Ort
	local w = WETTER[nr]

	local wolke = teil("Wetter", Vector3.new(110, 1, 110), WEISS, Enum.Material.SmoothPlastic)
	wolke.Transparency = 1
	local e = Instance.new("ParticleEmitter")
	e.Texture = w.Bild
	e.Color = ColorSequence.new(w.Farbe, w.Farbe2)
	e.Size = NumberSequence.new(w.Groesse)
	e.Rate = w.Rate
	e.Lifetime = NumberRange.new(5, 8)
	e.Speed = NumberRange.new(w.Tempo * 0.7, w.Tempo)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(25, 25)
	e.LightEmission = w.Licht
	e.Parent = wolke
	wetterTeil = wolke

	local fuss = teil("Staub", Vector3.new(1.5, 0.2, 1.5), WEISS, Enum.Material.SmoothPlastic)
	fuss.Transparency = 1
	local s = Instance.new("ParticleEmitter")
	s.Texture = PUNKT
	s.Color = ColorSequence.new(({ Color3.fromRGB(255, 236, 215), Color3.fromRGB(205, 180, 140), WEISS, Color3.fromRGB(180, 150, 240) })[nr])
	s.Size = NumberSequence.new(0.5, 1.6)
	s.Transparency = NumberSequence.new(0.5, 1)
	s.Lifetime = NumberRange.new(0.3, 0.6)
	s.Speed = NumberRange.new(1, 3)
	s.SpreadAngle = Vector2.new(60, 60)
	s.Rate = 16
	s.Enabled = false
	s.Parent = fuss
	staub, staubTeil = s, fuss

	-- Münzen drehen sich über der Plopp-Platte
	for _ = 1, 6 do
		local m = teil("DrehMuenze", Vector3.new(0.5, 2.6, 2.6), Color3.fromRGB(255, 205, 65), Enum.Material.Metal)
		m.Shape = Enum.PartType.Cylinder
		m.Reflectance = 0.15
		table.insert(muenzen, m)
	end

	if nr <= 2 then -- Schmetterlinge
		for i = 1, 10 do
			local farbe = BUNT[i % #BUNT + 1]
			local winkel = i * 2.4
			local weit = 24 + i * 9
			local x, z = math.sin(winkel) * weit, 40 + math.cos(winkel) * weit
			table.insert(falter, {
				Koerper = teil("Falter", Vector3.new(0.16, 0.16, 0.8), Color3.fromRGB(60, 40, 60), Enum.Material.SmoothPlastic),
				Links = teil("FalterFluegel", Vector3.new(0.9, 0.06, 0.8), farbe, Enum.Material.SmoothPlastic),
				Rechts = teil("FalterFluegel", Vector3.new(0.9, 0.06, 0.8), farbe, Enum.Material.SmoothPlastic),
				Ort = mitte + Vector3.new(x, Gelaende.hoehe(nr, x, z) + 4, z), Start = i * 7.3,
			})
		end
	elseif nr == 4 then
		local stern = teil("Sternschnuppe", Vector3.new(1.4, 1.4, 26), Color3.fromRGB(210, 240, 255), Enum.Material.Neon)
		stern.Transparency = 1
		schnuppe = stern
		schnuppeZeit = 0
	end
	if nr ~= 4 then
		schnuppe = nil
	end
	ordner.Parent = workspace
end

-- Merkt sich, wo ein Teil am Anfang stand
local function start(p: BasePart): CFrame
	if not anfang[p] then
		anfang[p] = p.CFrame
	end
	return anfang[p]
end

-- Was sich gerade in der Nähe dreht
local ringe: { BasePart } = {}
local speichen: { BasePart } = {}
local gondeln: { [BasePart]: number } = {}
local achse: CFrame? = nil
type Figur = { Koepfe: { BasePart }, Arme: { BasePart }, Fuss: CFrame, Nr: number }
local figuren: { Figur } = {}
local function suchen(mitte: Vector3, augen: Vector3)
	ringe, speichen, gondeln, achse, figuren = {}, {}, {}, nil, {}
	local karte = workspace:FindFirstChild("Karte")
	local welt = karte and karte:FindFirstChild(Config.Welten[weltNr].Name)
	if not welt then
		return
	end
	if (augen - mitte - Config.PortalOrt).Magnitude < 130 then
		for _, p in welt:GetChildren() do
			if p.Name == "PortalRing" and p:IsA("BasePart") then
				table.insert(ringe, p)
			end
		end
	end
	for _, m in welt:GetChildren() do -- Verkäufer und Besucher
		local rumpf = m.Name == "Figur" and m:FindFirstChild("Rumpf") :: BasePart?
		if rumpf and (augen - rumpf.Position).Magnitude < 90 then
			local f: Figur = { Koepfe = {}, Arme = {}, Fuss = rumpf.CFrame * CFrame.new(0, -3, 0), Nr = rumpf.Position.X + rumpf.Position.Z }
			for _, p in m:GetChildren() do
				if p:IsA("BasePart") and string.sub(p.Name, 1, 4) == "Kopf" then
					table.insert(f.Koepfe, p)
				elseif p:IsA("BasePart") and string.sub(p.Name, 1, 4) == "Wink" then
					table.insert(f.Arme, p)
				end
			end
			table.insert(figuren, f)
		end
	end
	local rad = welt:FindFirstChild("Riesenrad")
	local nabe = rad and rad:FindFirstChild("Nabe") :: BasePart?
	if rad and nabe and (augen - nabe.Position).Magnitude < 260 then
		achse = start(nabe)
		for _, p in rad:GetChildren() do
			if p:IsA("BasePart") then
				table.insert(speichen, p)
			end
		end
		local alle = welt:FindFirstChild("Gondeln")
		for _, p in if alle then alle:GetChildren() else {} do
			if p:IsA("BasePart") then
				gondeln[p] = if p.Name == "Gondel" then 2.4 else -0.2
			end
		end
	end
end

-- Jedes Bild: alles ein Stück weiterbewegen
function Effekte.bewegen(zeit: number, figur: BasePart?, augen: Vector3)
	local mitte = Config.Welten[weltNr].Ort
	if wetterTeil then
		wetterTeil.CFrame = CFrame.new(augen + Vector3.new(0, 26, 0))
	end
	if staub and staubTeil and figur then
		local v = figur.AssemblyLinearVelocity
		staubTeil.CFrame = CFrame.new(figur.Position - Vector3.new(0, 2.8, 0))
		staub.Enabled = Vector3.new(v.X, 0, v.Z).Magnitude > 6 and math.abs(v.Y) < 4
	end
	for i, m in muenzen do
		local w = zeit * 0.5 + i * math.pi / 3
		m.CFrame = CFrame.new(mitte + Vector3.new(58 + math.sin(w) * 11, 4.5 + math.sin(zeit * 2 + i) * 0.6, 40 + math.cos(w) * 11)) * CFrame.Angles(0, zeit * 2.6 + i, 0)
	end
	for _, f in falter do
		local t = zeit * 0.5 + f.Start
		local ort = f.Ort + Vector3.new(math.sin(t) * 9, math.sin(t * 2.7) * 1.4, math.cos(t * 0.8) * 9)
		local lage = CFrame.new(ort) * CFrame.Angles(0, t + 1.4, 0)
		local schlag = math.sin(zeit * 16 + f.Start) * 0.9
		f.Koerper.CFrame = lage
		f.Links.CFrame = lage * CFrame.Angles(0, 0, schlag) * CFrame.new(-0.48, 0, 0)
		f.Rechts.CFrame = lage * CFrame.Angles(0, 0, -schlag) * CFrame.new(0.48, 0, 0)
	end
	if schnuppe then
		if zeit > schnuppeZeit + 5 then -- alle paar Sekunden eine neue
			schnuppeZeit = zeit
			schnuppeVon = mitte + Vector3.new(math.random(-500, 500), 420, -620)
			schnuppeNach = schnuppeVon + Vector3.new(math.random(-420, 420), -210, 0)
		end
		local t = (zeit - schnuppeZeit) / 1.1
		schnuppe.Transparency = if t < 1 then t * 0.8 else 1
		if t < 1 then
			schnuppe.CFrame = CFrame.lookAt(schnuppeVon:Lerp(schnuppeNach, t), schnuppeNach + (schnuppeNach - schnuppeVon))
		end
	end

	-- Teile, die fest in der Karte stehen. Nur einmal pro Sekunde suchen, das spart viel Arbeit
	-- (sie können fehlen oder später dazukommen, je nachdem wie weit man weg ist).
	if zeit > suchZeit + 1 then
		suchZeit = zeit
		suchen(mitte, augen)
	end
	if #ringe > 0 then
		local portal = mitte + Config.PortalOrt + Vector3.new(0, 11, 3)
		local dreh = CFrame.new(portal) * CFrame.Angles(0, 0, zeit * 0.7) * CFrame.new(-portal)
		for _, p in ringe do
			p.CFrame = dreh * start(p)
		end
	end
	for _, f in figuren do -- schauen sich um und winken alle paar Sekunden
		local t = (zeit + f.Nr) % 7
		local hoch = math.clamp(math.min(t, 3 - t) * 3, 0, 1)
		local kopf = f.Fuss * CFrame.Angles(0, math.sin(zeit * 0.8 + f.Nr) * 0.45 * (1 - hoch), 0) * f.Fuss:Inverse()
		for _, p in f.Koepfe do
			p.CFrame = kopf * start(p)
		end
		local schulter = f.Fuss * CFrame.new(1.25, 3.75, 0)
		local arm = schulter * CFrame.Angles(math.sin(zeit * 1.6 + f.Nr) * 0.1, 0, hoch * (2.6 + math.sin(zeit * 9) * 0.3)) * schulter:Inverse()
		for _, p in f.Arme do
			p.CFrame = arm * start(p)
		end
	end
	if achse then
		local dreh = achse * CFrame.Angles(zeit * 0.25, 0, 0) * achse:Inverse()
		for _, p in speichen do
			p.CFrame = dreh * start(p)
		end
		for p, hoch in gondeln do -- Gondeln fahren mit, bleiben aber gerade
			local s = start(p)
			local haken = s.Position + Vector3.new(0, hoch, 0)
			p.CFrame = s + (dreh * haken - haken)
		end
	end
end

return Effekte
