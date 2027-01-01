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

	return modell
end

return Tierbau
