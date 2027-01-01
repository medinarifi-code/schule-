-- TIERBAU: baut aus kleinen Blöcken ein Tier. Das Tier schaut nach vorne (-Z),
-- der Nullpunkt liegt am Boden unter dem Bauch.

local Config = require(script.Parent.Config)

local Tierbau = {}

function Tierbau.bauen(name: string): Model
	local info = Config.Tiere[name]
	local modell = Instance.new("Model")
	modell.Name = name

	local function block(teil: string, groesse: Vector3, lage: CFrame, farbe: Color3): Part
		local p = Instance.new("Part")
		p.Name = teil
		p.Size = groesse
		p.CFrame = lage
		p.Color = farbe
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Parent = modell
		return p
	end

	local f1, f2 = info.Farbe, info.Farbe2
	local dunkel = Color3.fromRGB(25, 25, 30)
	local hell = Color3.new(1, 1, 1)
	local schwarz = Color3.fromRGB(45, 45, 50)

	local boden = block("Boden", Vector3.new(0.2, 0.2, 0.2), CFrame.new(0, 0, 0), f1)
	boden.Transparency = 1
	modell.PrimaryPart = boden

	block("Koerper", Vector3.new(1.3, 1.1, 1.6), CFrame.new(0, 0.95, 0.35), f1)
	block("Bauch", Vector3.new(0.9, 0.2, 1.2), CFrame.new(0, 0.38, 0.35), f2)
	block("Kopf", Vector3.new(1.6, 1.4, 1.3), CFrame.new(0, 1.85, -0.6), f1)
	block("Schnauze", Vector3.new(0.8, 0.5, 0.25), CFrame.new(0, 1.5, -1.3), f2)
	block("Nase", Vector3.new(0.28, 0.18, 0.1), CFrame.new(0, 1.68, -1.45), dunkel)
	block("Schwanz", Vector3.new(0.3, 0.3, 0.8), CFrame.new(0, 1.3, 1.4) * CFrame.Angles(math.rad(35), 0, 0), f2)

	for _, x in { -1, 1 } do
		block("Auge", Vector3.new(0.3, 0.42, 0.1), CFrame.new(x * 0.45, 2.05, -1.28), dunkel)
		block("Glanz", Vector3.new(0.12, 0.14, 0.06), CFrame.new(x * 0.45 + 0.06, 2.15, -1.34), hell)
		for _, z in { -0.2, 0.9 } do
			block("Bein", Vector3.new(0.4, 0.5, 0.4), CFrame.new(x * 0.42, 0.25, z), f1)
		end

		if info.Ohren == "rund" then
			block("Ohr", Vector3.new(0.55, 0.55, 0.25), CFrame.new(x * 0.7, 2.65, -0.5), f2)
		elseif info.Ohren == "spitz" then
			local winkel = CFrame.Angles(0, 0, math.rad(45))
			block("Ohr", Vector3.new(0.5, 0.5, 0.25), CFrame.new(x * 0.5, 2.55, -0.5) * winkel, f2)
		elseif info.Ohren == "lang" then
			local winkel = CFrame.Angles(0, 0, math.rad(-8 * x))
			block("Ohr", Vector3.new(0.4, 1.3, 0.25), CFrame.new(x * 0.4, 3.1, -0.5) * winkel, f1)
			block("Ohr", Vector3.new(0.2, 1, 0.1), CFrame.new(x * 0.4, 3.1, -0.65) * winkel, f2)
		elseif info.Ohren == "hoerner" then
			local winkel = CFrame.Angles(0, 0, math.rad(-20 * x))
			block("Horn", Vector3.new(0.25, 0.8, 0.25), CFrame.new(x * 0.55, 2.85, -0.4) * winkel, f2)
		end

		if info.Fluegel then
			local winkel = CFrame.Angles(0, math.rad(20 * x), math.rad(30 * x))
			block("Fluegel", Vector3.new(1.8, 0.15, 1.1), CFrame.new(x * 1.4, 1.9, 0.5) * winkel, f2)
		end
	end

	if info.Ohren == "horn" then
		block("Horn", Vector3.new(0.25, 0.9, 0.25), CFrame.new(0, 2.95, -0.9) * CFrame.Angles(math.rad(-20), 0, 0), Color3.fromRGB(255, 210, 60))
		block("Maehne", Vector3.new(0.35, 1.3, 0.4), CFrame.new(0, 2.1, 0.15), f2)
	end

	-- Halsband, Wangen und Pfoten für alle
	block("Halsband", Vector3.new(1.42, 0.24, 0.5), CFrame.new(0, 1.2, -0.45), Color3.fromRGB(255, 85, 165))
	local marke = block("Marke", Vector3.new(0.3, 0.3, 0.1), CFrame.new(0, 0.98, -0.74), Color3.fromRGB(255, 200, 60))
	marke.Material = Enum.Material.Metal
	block("Brust", Vector3.new(0.8, 0.5, 0.08), CFrame.new(0, 0.75, -0.48), f2)
	for _, x in { -1, 1 } do
		block("Wange", Vector3.new(0.26, 0.16, 0.06), CFrame.new(x * 0.62, 1.68, -1.27), Color3.fromRGB(255, 150, 175))
		for _, z in { -0.2, 0.9 } do
			block("Pfote", Vector3.new(0.46, 0.18, 0.5), CFrame.new(x * 0.42, 0.09, z - 0.05), f2)
		end
	end

	-- Besonderheiten
	local function streifen(farbe: Color3)
		for i = 0, 2 do
			block("Streifen", Vector3.new(1.34, 0.7, 0.16), CFrame.new(0, 1.18, i * 0.45 - 0.05), farbe)
			block("Streifen", Vector3.new(0.5 - i * 0.12, 0.1, 0.06), CFrame.new(0, 2.5 - i * 0.14, -1.27), farbe)
		end
	end
	if name == "Tiger" then
		streifen(schwarz)
	elseif name == "Katze" then
		streifen(Color3.fromRGB(205, 120, 50))
	elseif name == "Panda" then
		for _, x in { -1, 1 } do
			block("Fleck", Vector3.new(0.52, 0.62, 0.06), CFrame.new(x * 0.48, 2.02, -1.25), f2)
			block("Arm", Vector3.new(0.44, 0.4, 0.44), CFrame.new(x * 0.42, 0.35, -0.2), f2)
		end
	elseif name == "Frosch" then
		for _, x in { -1, 1 } do
			block("Glubschauge", Vector3.new(0.55, 0.5, 0.55), CFrame.new(x * 0.5, 2.7, -0.9), f1)
			block("Pupille", Vector3.new(0.3, 0.3, 0.06), CFrame.new(x * 0.5, 2.72, -1.2), dunkel)
		end
	elseif name == "Pinguin" then
		block("Gesicht", Vector3.new(1.3, 0.5, 0.05), CFrame.new(0, 1.95, -1.25), hell)
		for _, x in { -1, 1 } do
			block("Flosse", Vector3.new(0.18, 0.9, 0.7), CFrame.new(x * 0.78, 1, 0.3) * CFrame.Angles(0, 0, math.rad(18 * x)), f1)
		end
	elseif name == "Robbe" then
		for _, x in { -1, 1 } do
			block("Flosse", Vector3.new(0.9, 0.14, 0.6), CFrame.new(x * 0.9, 0.3, -0.1) * CFrame.Angles(0, 0, math.rad(-14 * x)), f1)
			block("Schnurrhaar", Vector3.new(0.6, 0.05, 0.05), CFrame.new(x * 0.65, 1.52, -1.35), hell)
		end
	elseif name == "Drache" then
		for i = 0, 3 do
			block("Zacke", Vector3.new(0.2, 0.42, 0.42), CFrame.new(0, 1.6 - i * 0.05, i * 0.42 - 0.1) * CFrame.Angles(math.rad(45), 0, 0), f2)
		end
	elseif name == "Phönix" then
		for i = -1, 1 do
			block("Schopf", Vector3.new(0.22, 0.8, 0.22), CFrame.new(i * 0.28, 2.8, -0.5) * CFrame.Angles(math.rad(20), 0, math.rad(-18 * i)), f2)
			block("Feder", Vector3.new(0.3, 0.14, 1.2), CFrame.new(i * 0.4, 1.2, 1.7) * CFrame.Angles(math.rad(25), math.rad(18 * i), 0), if i == 0 then f2 else f1)
		end
	elseif name == "Einhorn" then
		for i, farbe in { Color3.fromRGB(255, 125, 210), Color3.fromRGB(130, 190, 255), Color3.fromRGB(180, 130, 255) } do
			block("Locke", Vector3.new(0.38, 0.45, 0.42), CFrame.new(0, 2.75 - i * 0.48, 0.2 + i * 0.08), farbe)
		end
	elseif name == "Goldhamster" then
		for _, t in modell:GetChildren() do
			if t:IsA("BasePart") and (t.Name == "Kopf" or t.Name == "Koerper") then
				t.Reflectance = 0.15
			end
		end
	elseif name == "Alien-Katze" then
		block("DrittesAuge", Vector3.new(0.3, 0.3, 0.08), CFrame.new(0, 2.42, -1.28), dunkel)
		block("Glanz", Vector3.new(0.1, 0.1, 0.06), CFrame.new(0.05, 2.48, -1.33), hell)
	end

	return modell
end

return Tierbau
