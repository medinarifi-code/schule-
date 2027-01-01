-- LADEBILD: der Bildschirm, den man sieht, während das Spiel lädt.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local LILA = Color3.fromRGB(20, 21, 34)

local bild = Instance.new("ScreenGui")
bild.Name = "Ladebild"
bild.DisplayOrder = 100
bild.IgnoreGuiInset = true
bild.ResetOnSpawn = false

local hintergrund = Instance.new("Frame")
hintergrund.Name = "Hintergrund"
hintergrund.Size = UDim2.fromScale(1, 1)
hintergrund.BackgroundColor3 = Color3.new(1, 1, 1)
hintergrund.BorderSizePixel = 0
hintergrund.Active = true
hintergrund.Parent = bild
local verlauf = Instance.new("UIGradient")
verlauf.Color = ColorSequence.new(Color3.fromRGB(64, 160, 250), Color3.fromRGB(255, 190, 225))
verlauf.Rotation = 90
verlauf.Parent = hintergrund

-- Eine kleine Welt aus Blöcken: Wiese, Bäume, ein Haus, ein Spieler mit Kaugummiblase und sein Kätzchen
local szene = Instance.new("ViewportFrame")
szene.Name = "Szene"
szene.Size = UDim2.fromScale(1, 1)
szene.BackgroundTransparency = 1
szene.Ambient = Color3.fromRGB(165, 165, 185)
szene.LightColor = Color3.new(1, 1, 1)
szene.LightDirection = Vector3.new(-1, -1.4, 1)
szene.Parent = hintergrund
local kamera = Instance.new("Camera")
kamera.FieldOfView = 40
kamera.CFrame = CFrame.lookAt(Vector3.new(4, 7.2, -21), Vector3.new(0, 1.95, 0))
kamera.Parent = szene
szene.CurrentCamera = kamera

local function block(x: number, y: number, z: number, b: number, h: number, t: number, farbe: Color3, dreh: number?): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.Material = Enum.Material.SmoothPlastic
	p.Size = Vector3.new(b, h, t)
	p.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, dreh or 0, 0)
	p.Color = farbe
	p.Parent = szene
	return p
end
local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local WEISS, DUNKEL = c(255, 255, 255), c(28, 24, 36)
block(0, -4, 6, 90, 2, 34, c(104, 200, 96))
block(0, -6, 6, 92, 2, 35, c(150, 104, 70))
block(0, -2.98, 2, 7, 0.1, 26, c(255, 226, 170)) -- Weg
for i = -5, 5 do -- Blockberge hinten
	local h = 5 + (i * i * 3) % 7
	block(i * 7, h / 2 - 3, 24, 8, h, 7, c(236, 150, 190), i * 0.3)
	block(i * 7, h - 2.8, 24, 8.2, 0.8, 7.2, WEISS, i * 0.3)
end
for i, b in { { -9.5, 1 }, { 10.5, 3 }, { -15, 7 }, { 16, 9 }, { 6.8, 12 }, { -6.5, 13 } } do -- Bäume
	local laub = if i % 2 == 0 then c(255, 158, 200) else c(96, 196, 92)
	block(b[1], -1.4, b[2], 0.9, 3.4, 0.9, c(128, 88, 60))
	block(b[1], 1.3, b[2], 4, 2.4, 4, laub, 0.2)
	block(b[1] + 0.3, 3.1, b[2], 2.6, 1.5, 2.6, laub:Lerp(WEISS, 0.15), 0.6)
end
for _, w in { { -13, 9.6, 20 }, { 12, 10.6, 22 }, { 1, 13, 26 } } do -- Wolken
	block(w[1], w[2], w[3], 7, 1.4, 3, WEISS)
	block(w[1] + 0.8, w[2] + 1.1, w[3], 3.4, 1.2, 2.4, WEISS)
end
-- Spieler
local SX = 2.2
block(SX, -0.1, 0, 2, 2, 1, c(60, 135, 240))
for _, s in { -1, 1 } do
	block(SX + s * 0.5, -2.05, 0, 0.96, 2, 1, c(60, 64, 96))
	block(SX + s * 1.5, -0.1, 0, 0.96, 2, 1, c(255, 205, 150))
	block(SX + s * 0.28, 1.75, -0.63, 0.2, 0.34, 0.06, DUNKEL)
end
block(SX, 1.55, 0, 1.24, 1.2, 1.24, c(255, 205, 150))
block(SX, 2.3, 0, 1.44, 0.5, 1.44, c(255, 85, 165))
block(SX, 2.1, -1, 1.3, 0.16, 0.8, c(255, 85, 165))
-- Kätzchen
local KX = -2
block(KX, -1.9, 0.6, 1.6, 1.1, 2, c(255, 170, 80))
block(KX, -0.7, -0.2, 2.2, 1.9, 1.9, c(255, 170, 80))
block(KX, -1.1, -1.25, 0.9, 0.6, 0.3, WEISS)
block(KX, -0.9, -1.4, 0.34, 0.2, 0.2, DUNKEL)
for _, s in { -1, 1 } do
	block(KX + s * 0.58, -0.55, -1.17, 0.4, 0.62, 0.1, DUNKEL)
	block(KX + s * 0.58 + 0.08, -0.4, -1.23, 0.16, 0.2, 0.06, WEISS)
	block(KX + s * 0.75, 0.6, -0.1, 0.7, 0.8, 0.45, c(235, 140, 55))
	for _, z in { 0, 1.2 } do
		block(KX + s * 0.5, -2.7, z, 0.6, 0.7, 0.6, c(255, 236, 214))
	end
end
-- Ein Ei auf jeder Seite
for i, farbe in { c(110, 200, 255), c(255, 210, 80) } do
	local ei = block(if i == 1 then 6.6 else -6.6, -1.7, -2.4, 2, 2.6, 2, farbe)
	local form = Instance.new("SpecialMesh")
	form.MeshType = Enum.MeshType.Sphere
	form.Parent = ei
end
-- Die Blase am Mund wird beim Laden größer
local blase = block(SX, 1.3, -0.8, 0.3, 0.3, 0.3, c(255, 130, 195))
blase.Name = "Blase"
blase.Shape = Enum.PartType.Ball
blase.Transparency = 0.1

-- Auf kleinen Bildschirmen ist die Schrift kleiner
local sicht = workspace.CurrentCamera
local mass = if sicht then math.clamp(math.min(sicht.ViewportSize.X / 1150, sicht.ViewportSize.Y / 640), 0.5, 1.5) else 1
local function schrift(inhalt: string, y: number, groesse: number, farbe: Color3): TextLabel
	groesse = math.round(groesse * mass)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, y)
	t.Size = UDim2.new(1, 0, 0, groesse + 10)
	t.BackgroundTransparency = 1
	t.Text = inhalt
	t.TextSize = groesse
	t.Font = Enum.Font.BuilderSansExtraBold
	t.TextColor3 = farbe
	t.Parent = hintergrund
	local kontur = Instance.new("UIStroke")
	kontur.Color = LILA
	kontur.Thickness = groesse / 14
	kontur.Parent = t
	return t
end
schrift("KAUGUMMI", 0.14, 104, Color3.fromRGB(255, 130, 190))
schrift("SIMULATOR", 0.28, 72, Color3.fromRGB(255, 222, 90))
schrift("Kaugummi wird gekaut ...", 0.855, 22, Color3.new(1, 1, 1))

local leiste = Instance.new("Frame")
leiste.AnchorPoint = Vector2.new(0.5, 0.5)
leiste.Position = UDim2.fromScale(0.5, 0.925)
leiste.Size = UDim2.new(0.44, 0, 0, 30)
leiste.BackgroundColor3 = LILA
leiste.BorderSizePixel = 0
leiste.Parent = hintergrund
local balken = Instance.new("Frame")
balken.Name = "Balken"
balken.Size = UDim2.fromScale(0.05, 1)
balken.BackgroundColor3 = Color3.fromRGB(255, 222, 90)
balken.BorderSizePixel = 0
balken.Parent = leiste
for _, o in { leiste, balken } do
	local ecke = Instance.new("UICorner")
	ecke.CornerRadius = UDim.new(0, 8)
	ecke.Parent = o
end

local leistenRand = Instance.new("UIStroke")
leistenRand.Color = LILA
leistenRand.Thickness = 4
leistenRand.Parent = leiste

bild.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

TweenService:Create(blase, TweenInfo.new(1.6, Enum.EasingStyle.Sine), { Size = Vector3.new(1.8, 1.8, 1.8), CFrame = CFrame.new(SX, 1.15, -1.5) }):Play()
TweenService:Create(balken, TweenInfo.new(1.6, Enum.EasingStyle.Sine), { Size = UDim2.fromScale(0.9, 1) }):Play()
task.wait(1.6)
while not game:IsLoaded() do
	task.wait(0.1)
end
balken.Size = UDim2.fromScale(1, 1)
TweenService:Create(hintergrund, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(0, -1) }):Play()
task.wait(0.4)
bild:Destroy()
