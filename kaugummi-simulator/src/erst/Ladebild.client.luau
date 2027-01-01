-- LADEBILD: der Bildschirm, den man sieht, während das Spiel lädt.

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TweenService = game:GetService("TweenService")

local LILA = Color3.fromRGB(52, 24, 82)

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
verlauf.Color = ColorSequence.new(Color3.fromRGB(255, 110, 180), Color3.fromRGB(96, 52, 190))
verlauf.Rotation = 90
verlauf.Parent = hintergrund

local function kreis(x: number, y: number, groesse: number, farbe: Color3, durchsichtig: number, eltern: Instance): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromOffset(groesse, groesse)
	f.BackgroundColor3 = farbe
	f.BackgroundTransparency = durchsichtig
	f.BorderSizePixel = 0
	f.Parent = eltern
	local ecke = Instance.new("UICorner")
	ecke.CornerRadius = UDim.new(0.5, 0)
	ecke.Parent = f
	return f
end
for _, b in { { 0.1, 0.2, 130 }, { 0.9, 0.16, 90 }, { 0.16, 0.82, 80 }, { 0.86, 0.76, 170 }, { 0.3, 0.1, 44 }, { 0.7, 0.9, 54 } } do
	kreis(b[1], b[2], b[3], Color3.new(1, 1, 1), 0.86, hintergrund)
end

local blase = kreis(0.5, 0.27, 40, Color3.fromRGB(255, 150, 205), 0.05, hintergrund)
blase.Name = "Blase"
local glanz = kreis(0.3, 0.28, 0, Color3.new(1, 1, 1), 0.25, blase)
glanz.Size = UDim2.fromScale(0.22, 0.22)

local function schrift(inhalt: string, y: number, groesse: number, farbe: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, y)
	t.Size = UDim2.new(1, 0, 0, groesse + 10)
	t.BackgroundTransparency = 1
	t.Text = inhalt
	t.TextSize = groesse
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = farbe
	t.Parent = hintergrund
	local kontur = Instance.new("UIStroke")
	kontur.Color = LILA
	kontur.Thickness = groesse / 14
	kontur.Parent = t
	return t
end
-- Bunte Eier am unteren Rand
for i, farbe in { Color3.fromRGB(255, 120, 175), Color3.fromRGB(110, 200, 255), Color3.fromRGB(255, 210, 80), Color3.fromRGB(110, 225, 140), Color3.fromRGB(185, 125, 255), Color3.fromRGB(255, 150, 80) } do
	local ei = kreis(if i <= 3 then i * 0.095 - 0.04 else 1.04 - (i - 3) * 0.095, 0.96 + (i % 2) * 0.03, 0, farbe, 0, hintergrund)
	ei.Name = "Ei"
	ei.Size = UDim2.fromOffset(120, 156)
	ei.Rotation = if i % 2 == 0 then 10 else -12
	for _, p in { { 0.28, 0.3, 0.2 }, { 0.68, 0.24, 0.16 }, { 0.5, 0.52, 0.22 } } do
		kreis(p[1], p[2], 120 * p[3], Color3.new(1, 1, 1), 0.35, ei)
	end
end
schrift("KAUGUMMI", 0.5, 104, Color3.fromRGB(255, 190, 225)).Rotation = -3
schrift("SIMULATOR", 0.655, 72, Color3.fromRGB(255, 222, 90)).Rotation = -3
schrift("Kaugummi wird gekaut ...", 0.88, 20, Color3.new(1, 1, 1))

local leiste = Instance.new("Frame")
leiste.AnchorPoint = Vector2.new(0.5, 0.5)
leiste.Position = UDim2.fromScale(0.5, 0.8)
leiste.Size = UDim2.new(0.4, 0, 0, 22)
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
	ecke.CornerRadius = UDim.new(0.5, 0)
	ecke.Parent = o
end

bild.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
ReplicatedFirst:RemoveDefaultLoadingScreen()

TweenService:Create(blase, TweenInfo.new(1.6, Enum.EasingStyle.Sine), { Size = UDim2.fromOffset(170, 170) }):Play()
TweenService:Create(balken, TweenInfo.new(1.6, Enum.EasingStyle.Sine), { Size = UDim2.fromScale(0.9, 1) }):Play()
task.wait(1.6)
while not game:IsLoaded() do
	task.wait(0.1)
end
balken.Size = UDim2.fromScale(1, 1)
TweenService:Create(hintergrund, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(0, -1) }):Play()
task.wait(0.4)
bild:Destroy()
