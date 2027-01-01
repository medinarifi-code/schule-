-- LANDSCHAFT: baut beim Start vom Spiel Berge, Wiesen und Wasser aus Roblox-Terrain.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Gelaende = require(ReplicatedStorage:WaitForChild("Gelaende"))

local Landschaft = {}

local V = 4 -- Terrain besteht aus Würfeln mit 4 Studs
local STUECK = 32 -- so viele Würfel bauen wir auf einmal
local WEIT = 320

local function stueckBauen(terrain: Terrain, nr: number, mitte: Vector3, x0: number, z0: number)
	-- Zuerst alle Höhen ausrechnen
	local hoehen: { { [number]: number } }, boeden: { { [number]: number } }, stoffe: { { [number]: Enum.Material } } = {}, {}, {}
	local tief: number, hoch: number = math.huge, -math.huge
	for a = 1, STUECK do
		hoehen[a], boeden[a], stoffe[a] = {}, {}, {}
		for b = 1, STUECK do
			local x, z = x0 + (a - 0.5) * V, z0 + (b - 0.5) * V
			if x * x + z * z > 284 * 284 then
				if nr ~= 4 then
					tief = math.min(tief, Gelaende.Wasser - 10)
					hoch = math.max(hoch, Gelaende.Wasser)
				end
				continue -- hier ist nur noch Meer oder Weltraum
			end
			local h, u = Gelaende.hoehe(nr, x, z), Gelaende.unten(nr, x, z)
			hoehen[a][b], boeden[a][b] = h, u
			stoffe[a][b] = (Enum.Material :: any)[Gelaende.material(nr, x, z, h)]
			tief = math.min(tief, u)
			hoch = math.max(hoch, h, Gelaende.Wasser)
		end
	end
	if tief > hoch then
		return
	end
	local y0 = math.floor(tief / V) * V
	local ny = math.ceil((hoch - y0) / V) + 1
	local stoff: { { { Enum.Material } } }, menge: { { { number } } } = {}, {}
	for a = 1, STUECK do
		stoff[a], menge[a] = {}, {}
		for c = 1, ny do
			local unten = y0 + (c - 1) * V
			local sReihe: { Enum.Material }, mReihe: { number } = {}, {}
			for b = 1, STUECK do
				local s: Enum.Material, m = Enum.Material.Air, 0
				local h = hoehen[a][b] :: number?
				local voll = if h then math.clamp((math.min(h, unten + V) - math.max(boeden[a][b], unten)) / V, 0, 1) else 0
				if voll > 0 then
					s, m = stoffe[a][b], voll
				elseif Gelaende.MitMeer[nr] and unten < Gelaende.Wasser then
					s, m = Enum.Material.Water, math.clamp((Gelaende.Wasser - unten) / V, 0, 1)
				end
				sReihe[b], mReihe[b] = s, m
			end
			stoff[a][c], menge[a][c] = sReihe, mReihe
		end
	end
	local ecke = mitte + Vector3.new(x0, y0, z0)
	terrain:WriteVoxels(Region3.new(ecke, ecke + Vector3.new(STUECK * V, ny * V, STUECK * V)), V, stoff, menge)
end

function Landschaft.bauen()
	local terrain = workspace.Terrain
	for name, farbe in Gelaende.Farben do
		terrain:SetMaterialColor((Enum.Material :: any)[name], farbe)
	end
	for nr, welt in Config.Welten do
		if Gelaende.MitMeer[nr] then -- das Meer rundherum
			for _, x in { -1, 1 } do
				for _, z in { -1, 1 } do
					terrain:FillBlock(CFrame.new(welt.Ort + Vector3.new(x * 320, Gelaende.Wasser - 5, z * 320)), Vector3.new(640, 10, 640), Enum.Material.Water)
					task.wait()
				end
			end
		end
		for x0 = -WEIT, WEIT - 1, STUECK * V do
			for z0 = -WEIT, WEIT - 1, STUECK * V do
				stueckBauen(terrain, nr, welt.Ort, x0, z0)
				task.wait() -- kurze Pause, damit das Spiel nicht hängt
			end
		end
	end
end

return Landschaft
