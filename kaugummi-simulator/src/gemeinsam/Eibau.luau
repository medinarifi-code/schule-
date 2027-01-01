-- EIBAU: baut ein 3D-Ei. Der Nullpunkt ist die Mitte vom Ei.

local Config = require(script.Parent.Config)

local Eibau = {}

function Eibau.finden(name: string)
	for _, ei in Config.Eier do
		if ei.Name == name then
			return ei
		end
	end
	return Config.Eier[1]
end

-- So weit ist die Schale auf dieser Höhe von der Mitte weg
local function weite(hoehe: number): number
	return 1.8 * math.sqrt(math.max(0, 1 - (hoehe / 2.4) ^ 2))
end

function Eibau.bauen(name: string): Model
	local ei = Eibau.finden(name)
	local modell = Instance.new("Model")
	modell.Name = name

	local function teil(n: string, groesse: Vector3, lage: CFrame, farbe: Color3, form: string): Part
		local p = Instance.new("Part")
		p.Name = n
		p.Size = groesse
		p.CFrame = lage
		p.Color = farbe
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		if form == "Zylinder" then
			p.Shape = Enum.PartType.Cylinder
		elseif form == "Oval" then
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
		end
		p.Parent = modell
		return p
	end

	local hell = ei.Farbe:Lerp(Color3.new(1, 1, 1), 0.6)
	local schale = teil("Schale", Vector3.new(3.6, 4.8, 3.6), CFrame.new(0, 0, 0), ei.Farbe, "Oval")
	schale.Reflectance = 0.05
	modell.PrimaryPart = schale

	local function band(hoehe: number, dicke: number, farbe: Color3): Part
		local d = weite(hoehe) * 2 + 0.16
		return teil("Band", Vector3.new(dicke, d, d), CFrame.new(0, hoehe, 0) * CFrame.Angles(0, 0, math.rad(90)), farbe, "Zylinder")
	end
	if ei.Muster == "punkte" then
		for i = 0, 11 do
			local hoehe = ({ 0.8, -0.85, 1.6, -0.05 })[i % 4 + 1]
			local w, r = i * math.pi / 6, weite(hoehe) - 0.12
			local d = if i % 2 == 0 then 0.65 else 0.9
			teil("Punkt", Vector3.new(d, d, 0.34), CFrame.new(math.sin(w) * r, hoehe, math.cos(w) * r) * CFrame.Angles(0, w, 0) * CFrame.Angles(-hoehe * 0.42, 0, 0), hell, "Block")
		end
	elseif ei.Muster == "streifen" then
		band(1.15, 0.42, hell)
		band(0, 0.6, ei.Farbe:Lerp(Color3.fromRGB(60, 30, 110), 0.45))
		band(-1.15, 0.42, hell)
	else -- "krone": das beste Ei der Welt
		local gold = Color3.fromRGB(255, 205, 70)
		band(0.1, 0.55, gold).Material = Enum.Material.Metal
		for i = 0, 7 do
			local w = i * math.pi / 4
			local stein = teil("Stein", Vector3.new(0.5, 0.5, 0.3), CFrame.new(math.sin(w) * 1.9, 0.1, math.cos(w) * 1.9) * CFrame.Angles(0, w, 0), hell, "Block")
			stein.Material = Enum.Material.Neon
		end
		local reif = teil("Krone", Vector3.new(0.5, 1.7, 1.7), CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)), gold, "Zylinder")
		reif.Material = Enum.Material.Metal
		for i = 0, 5 do
			local w = i * math.pi / 3
			teil("Zacke", Vector3.new(0.4, 0.7, 0.4), CFrame.new(math.sin(w) * 0.7, 2.65, math.cos(w) * 0.7) * CFrame.Angles(0, w, 0), gold, "Block")
		end
	end
	-- Glanz aus zwei kleinen Platten
	for i, g in { 1.1, 0.4 } do
		local glanz = teil("EiGlanz", Vector3.new(0.42, g, 0.16), CFrame.new(-0.86, 1.25 - (i - 1) * 1, -1.38 - (i - 1) * 0.24) * CFrame.Angles(math.rad(28 - i * 7), math.rad(30), 0), Color3.new(1, 1, 1), "Block")
		glanz.Transparency = 0.25
	end

	-- Jede Welt schmückt ihre Eier anders
	if ei.Welt == 1 then -- Schleife
		for _, x in { -1, 1 } do
			teil("Schleife", Vector3.new(0.9, 0.8, 0.4), CFrame.new(x * 0.62, 0.15, -1.95) * CFrame.Angles(0, 0, math.rad(20 * x)), Color3.fromRGB(255, 70, 130), "Block")
		end
		teil("Schleife", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0, 0.1, -2.05), Color3.fromRGB(255, 190, 215), "Block")
	elseif ei.Welt == 2 then -- Blätternest
		for i = 0, 7 do
			local w = i * math.pi / 4
			teil("Blatt", Vector3.new(1.1, 2, 0.3), CFrame.Angles(0, w, 0) * CFrame.new(0, -1.9, 1.35) * CFrame.Angles(math.rad(34), 0, 0), Color3.fromRGB(70, 165, 70):Lerp(Color3.fromRGB(150, 215, 90), (i % 2) * 0.5), "Block")
		end
	elseif ei.Welt == 3 then -- Schneehaube
		if ei.Muster ~= "krone" then
			teil("Schnee", Vector3.new(2, 0.6, 2), CFrame.new(0, 2.05, 0), Color3.new(1, 1, 1), "Block")
			teil("Schnee", Vector3.new(1.2, 0.5, 1.2), CFrame.new(0, 2.5, 0) * CFrame.Angles(0, 0.5, 0), Color3.new(1, 1, 1), "Block")
		end
		for i = 0, 5 do
			local w = i * math.pi / 3
			teil("Eis", Vector3.new(0.6, 1.9, 0.6), CFrame.Angles(0, w, 0) * CFrame.new(0, -1.95, 1.3) * CFrame.Angles(math.rad(30), 0, 0), Color3.fromRGB(185, 232, 255), "Block")
		end
	else -- Ring wie beim Saturn mit Sternen
		local lage = CFrame.Angles(math.rad(14), 0, math.rad(74))
		teil("EiRing", Vector3.new(0.14, 6, 6), lage, hell, "Zylinder").Transparency = 0.45
		for i = 0, 4 do
			local w = i * math.pi * 2 / 5
			teil("Stern", Vector3.new(0.5, 0.5, 0.5), lage * CFrame.new(0, math.sin(w) * 2.8, math.cos(w) * 2.8) * CFrame.Angles(w, 0.7, 0), Color3.fromRGB(255, 235, 140), "Block").Material = Enum.Material.Neon
		end
	end
	return modell
end

return Eibau
