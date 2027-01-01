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
			teil("Punkt", Vector3.new(d, d, d), CFrame.new(math.sin(w) * r, hoehe, math.cos(w) * r), hell, "Oval")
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
			local stein = teil("Stein", Vector3.new(0.5, 0.7, 0.5), CFrame.new(math.sin(w) * 1.85, 0.1, math.cos(w) * 1.85), hell, "Oval")
			stein.Material = Enum.Material.Neon
		end
		local reif = teil("Krone", Vector3.new(0.5, 1.7, 1.7), CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)), gold, "Zylinder")
		reif.Material = Enum.Material.Metal
		for i = 0, 5 do
			local w = i * math.pi / 3
			teil("Zacke", Vector3.new(0.4, 0.75, 0.4), CFrame.new(math.sin(w) * 0.7, 2.65, math.cos(w) * 0.7), gold, "Oval")
		end
	end
	return modell
end

return Eibau
