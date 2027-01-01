-- Testet das Spiel ohne Roblox Studio: eine kleine Nachbildung von Roblox führt
-- Server- und Spieler-Script aus. Aufruf: lune run werkzeuge/testen.luau [ausgabe.json-Ordner]

local fs = require("@lune/fs")
local R = require("@lune/roblox")
local luau = require("@lune/luau")
local serde = require("@lune/serde")
local process = require("@lune/process")
local ausgabe = process.args[1]

-- Zeit und Aufgaben (virtuelle Uhr) ------------------------------------------------
local uhr, warteschlange, folge = 0, {}, 0
local function planen(t, co, ...)
	folge += 1
	table.insert(warteschlange, { t = t, n = folge, co = co, args = table.pack(...) })
end
local function weiter(co, ...)
	local ok, f = coroutine.resume(co, ...)
	if not ok then
		error("FEHLER IM SCRIPT: " .. tostring(f) .. "\n" .. debug.traceback(co), 0)
	end
end
local task_ = {
	wait = function(s) planen(uhr + math.max(s or 0, 1 / 60), coroutine.running()); return coroutine.yield() end,
	spawn = function(f, ...) local co = coroutine.create(f); weiter(co, ...); return co end,
	delay = function(s, f, ...) planen(uhr + s, coroutine.create(f), ...) end,
}

local function signal()
	local s = { liste = {} }
	function s:Connect(f) table.insert(s.liste, f); return { Disconnect = function() end } end
	function s.feuern(...) for _, f in table.clone(s.liste) do task_.spawn(f, ...) end end
	return s
end

-- Nachgebaute Instanzen, geprüft gegen die echten Roblox-Eigenschaften ----------------
local SIGNALE = {}
for _, n in { "OnServerEvent", "OnClientEvent", "Triggered", "PromptTriggered", "PlayerAdded", "PlayerRemoving", "Activated",
	"TouchTapInWorld", "InputBegan", "RenderStepped", "AttributeChanged", "Completed",
	"MouseEnter", "MouseLeave", "MouseButton1Down", "MouseButton1Up", "CharacterAdded" } do SIGNALE[n] = true end
local meta, methoden, intern = {}, {}, setmetatable({}, { __mode = "k" })
local function neu(klasse, echt)
	local o = newproxy(true)
	local m = getmetatable(o)
	for k, v in meta do m[k] = v end
	intern[o] = { echt = echt or R.Instance.new(klasse), klasse = klasse, kinder = {}, attr = {}, sig = {}, p = {} }
	return o
end
function meta.__index(o, k)
	local i = intern[o]
	if k == "Parent" then return i.eltern end
	if k == "AbsolutePosition" or k == "AbsoluteSize" then return R.Vector2.new(0, 0) end
	if k == "ClassName" then return i.klasse end
	if k == "Position" and i.echt:IsA("BasePart") then return i.echt.CFrame.Position end
	if methoden[k] then return methoden[k] end
	if SIGNALE[k] then i.sig[k] = i.sig[k] or signal(); return i.sig[k] end
	if i.p[k] ~= nil then return i.p[k] end
	for _, c in i.kinder do if c.Name == k then return c end end
	return i.echt[k]
end
function meta.__newindex(o, k, v)
	local i = intern[o]
	if k == "Parent" then
		if i.eltern then local l = intern[i.eltern].kinder; table.remove(l, table.find(l, o)) end
		i.eltern = v
		if v then table.insert(intern[v].kinder, o) end
	elseif k == "PrimaryPart" or k == "CurrentCamera" or k == "Character" or k == "LocalPlayer" or k == "ViewportSize" or k == "UserId" or k == "AssemblyLinearVelocity" or k == "Attachment0" or k == "Attachment1" then
		i.p[k] = v
	else
		i.echt[k] = v -- wirft einen Fehler, wenn es die Eigenschaft nicht gibt
		if type(v) ~= "userdata" or k ~= "Name" then i.p[k] = v end
	end
end
function meta.__tostring(o) return intern[o].echt.Name end
function methoden.GetChildren(o) return table.clone(intern[o].kinder) end
function methoden.FindFirstChild(o, n) for _, c in intern[o].kinder do if c.Name == n then return c end end return nil end
function methoden.WaitForChild(o, n)
	local c = o:FindFirstChild(n)
	while not c do task_.wait(0.1); c = o:FindFirstChild(n); assert(uhr < 1000, "WaitForChild findet nie: " .. n) end
	return c
end
function methoden.IsA(o, k) return intern[o].echt:IsA(k) end
function methoden.Destroy(o) o.Parent = nil; intern[o].tot = true end
function methoden.ClearAllChildren(o) for _, c in o:GetChildren() do c:Destroy() end end
function methoden.SetAttribute(o, k, v)
	local i = intern[o]
	if i.attr[k] ~= v then i.attr[k] = v; o.AttributeChanged.feuern(k) end
end
function methoden.GetAttribute(o, k) return intern[o].attr[k] end
function methoden.GetPropertyChangedSignal() return signal() end
function methoden.FireClient(o, _, ...) local a = table.pack(...); planen(uhr, coroutine.create(function() o.OnClientEvent.feuern(table.unpack(a, 1, a.n)) end)) end
function methoden.Play() end
function methoden.Emit() end
function methoden.RequestStreamAroundAsync() end
function methoden.FindFirstChildOfClass(o, k) for _, c in intern[o].kinder do if c.ClassName == k then return c end end return nil end
-- Terrain: merkt sich für jede Säule den höchsten Boden und ob Wasser darüber steht
local saeulen, bodenFarben, meer = {}, {}, {}
function methoden.SetMaterialColor(_, m, f) bodenFarben[m.Name] = f end
function methoden.FillBlock(_, lage, groesse, m) assert(m.Name == "Water"); meer[math.round(lage.X / 4000) + 1] = lage.Y + groesse.Y / 2 end
function methoden.WriteVoxels(_, region, v, stoff, menge)
	local ecke = region.CFrame.Position - region.Size / 2
	assert(#stoff == region.Size.X / v and #stoff[1] == region.Size.Y / v and #stoff[1][1] == region.Size.Z / v, "WriteVoxels: falsche Größe")
	assert(ecke.X % v == 0 and ecke.Y % v == 0 and ecke.Z % v == 0, "WriteVoxels: nicht am Raster")
	for a = 1, #stoff do for b = 1, #stoff[1][1] do
		local s = {}
		for c = #stoff[1], 1, -1 do
			local n, m = stoff[a][c][b].Name, menge[a][c][b]
			if n == "Water" and not s.w then s.w = ecke.Y + (c - 1 + m) * v end
			if n ~= "Water" and n ~= "Air" and m > 0 then s.h, s.m = ecke.Y + (c - 1 + m) * v, n; break end
		end
		if s.h then saeulen[(ecke.X + (a - 0.5) * v) .. "," .. (ecke.Z + (b - 0.5) * v)] = s end
	end end
end
function methoden.ScaleTo(o, s) intern[o].p.Scale_ = s end
function methoden.GetScale(o) return intern[o].p.Scale_ or 1 end
function methoden.GetAttributeChangedSignal(o, name)
	local s = signal()
	o.AttributeChanged:Connect(function(k) if k == name then s.feuern() end end)
	return s
end
function methoden.RemoveDefaultLoadingScreen() end
function methoden.Clone(o)
	local n = neu(intern[o].klasse)
	for k, v in intern[o].p do n[k] = v end
	n.Name = o.Name
	return n
end
function methoden.GetPivot(o) return o.PrimaryPart.CFrame end
function methoden.PivotTo(o, ziel)
	local alt = o.PrimaryPart.CFrame
	for _, c in intern[o].kinder do c.CFrame = ziel * (alt:Inverse() * c.CFrame) end
end

-- Spielwelt aus der echten Datei laden ---------------------------------------------------
local datei = R.deserializePlace(fs.readFile("KaugummiSimulator.rbxl"))
local function kopieren(echt, eltern)
	local kinder = echt:GetChildren()
	local o = neu(echt.ClassName, echt)
	if eltern then o.Parent = eltern end
	for _, c in kinder do kopieren(c, o) end
	return o
end
local dienste = {}
for _, n in { "Workspace", "ReplicatedStorage", "ServerScriptService", "StarterPlayer", "ReplicatedFirst", "Lighting" } do
	dienste[n] = kopieren(datei:GetService(n))
end
for _, n in { "Players", "ProximityPromptService", "UserInputService" } do dienste[n] = neu(n, datei:GetService(n)) end
local spieler = neu("Player", R.Instance.new("Folder"))
spieler.Name = "Tester"; spieler.UserId = 1
neu("PlayerGui", R.Instance.new("Folder")).Parent = spieler
spieler:GetChildren()[1].Name = "PlayerGui"
methoden.GetPlayers = function() return if spieler.Parent then { spieler } else {} end
methoden.FireServer = function(o, ...) o.OnServerEvent.feuern(spieler, ...) end
dienste.Players.LocalPlayer = spieler

local gespeichert, speicherKaputt = {}, false
dienste.DataStoreService = { GetDataStore = function() return {
	GetAsync = function(_, k) if speicherKaputt then error("kaputt") end; return gespeichert[k] and serde.decode("json", gespeichert[k]) end,
	SetAsync = function(_, k, v) gespeichert[k] = serde.encode("json", v) end,
} end }
dienste.RunService = { IsStudio = function() return false end, RenderStepped = signal() }
dienste.TweenService = { Create = function(_, o, _, ziel)
	for k, v in ziel do local _ = o[k]; assert(v ~= nil) end
	local c = signal()
	return { Completed = c, Play = function() task_.delay(0.3, function() for k, v in ziel do o[k] = v end; c.feuern() end) end }
end }
local besten = {}
dienste.DataStoreService.GetOrderedDataStore = function() return {
	SetAsync = function(_, k, v) if speicherKaputt then error("kaputt") end; assert(v % 1 == 0); besten[k] = v end,
	GetSortedAsync = function(_, auf, n)
		if speicherKaputt then error("kaputt") end
		local l = {}
		for k, v in besten do table.insert(l, { key = k, value = v }) end
		table.sort(l, function(a, b) if auf then return a.value < b.value end return a.value > b.value end)
		while #l > n do table.remove(l) end
		return { GetCurrentPage = function() return l end }
	end,
} end
methoden.GetNameFromUserIdAsync = function(_, id) if id == 666 then error("gibt es nicht") end return "Kind" .. id end
local kamera = neu("Camera", R.Instance.new("Camera"))
kamera.ViewportSize = R.Vector2.new(tonumber(process.env.BREIT) or 1280, tonumber(process.env.HOCH) or 720) -- auch iPad- und Handy-Format
dienste.Workspace.CurrentCamera = kamera

local warnungen = {}
local tag = 0 -- so viele Tage sind vergangen
local umgebung = {
	game = { GetService = function(_, n) return assert(dienste[n], "Dienst fehlt: " .. n) end, BindToClose = function() end, IsLoaded = function() return true end },
	workspace = dienste.Workspace, task = task_, os = { clock = function() return uhr end, time = function() return 1700000000 + tag * 86400 + math.floor(uhr) end },
	warn = function(...) table.insert(warnungen, table.concat({ ... }, " ")) end,
	Instance = { new = function(k) return neu(k) end },
	TweenInfo = { new = function() return {} end }, utf8 = utf8,
	typeof = typeof,
	Random = { new = function(start)
		local z = start * 7919 + 1
		return { NextNumber = function(_, a, b) z = (z * 16807) % 2147483647; return a + z / 2147483647 * (b - a) end }
	end },
}
for _, n in { "CFrame", "Vector3", "Vector2", "Color3", "UDim", "UDim2", "Enum", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "Region3" } do umgebung[n] = R[n] end
umgebung.ColorSequence = { new = function(a, b) -- Lune vergisst sonst die zweite Farbe
	if b then a = { R.ColorSequenceKeypoint.new(0, a), R.ColorSequenceKeypoint.new(1, b) } end
	return R.ColorSequence.new(a)
end }
local module = {}
local function laden(s)
	local env = table.clone(umgebung)
	env.script = s
	env.require = function(m) if module[m] == nil then module[m] = laden(m)() end; return module[m] end
	return luau.load(luau.compile(intern[s].echt.Source), { debugName = s.Name, environment = env, injectGlobals = true })
end

-- Spielfigur
local figur = neu("Model"); figur.Name = "Tester"
local function glied(n, g, x, y, z, farbe)
	local p = neu("Part"); p.Name = n; p.Size = R.Vector3.new(table.unpack(g)); p.CFrame = R.CFrame.new(x, y, z)
	p.Color = farbe; p.Parent = figur; p.AssemblyLinearVelocity = R.Vector3.new(0, 0, 0)
	return p
end
local haut, shirt, hose = R.Color3.fromRGB(255, 205, 150), R.Color3.fromRGB(60, 150, 255), R.Color3.fromRGB(50, 60, 110)
figur.PrimaryPart = glied("HumanoidRootPart", { 2, 2, 1 }, 0, 3, 0, shirt)
glied("Head", { 1.3, 1.3, 1.3 }, 0, 4.65, 0, haut)
glied("Haare", { 1.4, 0.4, 1.4 }, 0, 5.3, 0.05, R.Color3.fromRGB(110, 65, 40))
for _, x in { -0.3, 0.3 } do glied("Auge", { 0.18, 0.3, 0.05 }, x, 4.85, -0.66, R.Color3.fromRGB(30, 30, 35)) end
for _, x in { -1, 1 } do glied("Arm", { 1, 2, 1 }, x * 1.5, 3, 0, haut); glied("Bein", { 1, 2, 1 }, x * 0.5, 1, 0, hose) end
figur.Parent = dienste.Workspace
spieler.Character = figur
local function hin(x, z, grad) figur:PivotTo(R.CFrame.new(x, 3.4, z) * R.CFrame.Angles(0, math.rad(grad or 0), 0)) end

local function laufen(s, schritt)
	schritt = schritt or 1 / 30
	local ende = uhr + s
	while uhr < ende - 1e-9 do
		uhr += schritt
		while true do
			local b
			for i, e in warteschlange do if e.t <= uhr and (not b or e.n < warteschlange[b].n) then b = i end end
			if not b then break end
			local e = table.remove(warteschlange, b)
			weiter(e.co, table.unpack(e.args, 1, e.args.n))
		end
		dienste.RunService.RenderStepped.feuern(schritt)
	end
end

-- Bilddaten für die Vorschaubilder -----------------------------------------------------------
local function farbe(c) return { c.R, c.G, c.B } end
local function kette(o, nah) -- Teile in der Welt (oder in einem ViewportFrame)
	local liste = {}
	local function rein(x)
		if nah and x.ClassName ~= "Terrain" and intern[x].echt:IsA("BasePart") and (x.Position - nah).Magnitude > 1600 then return end
		if intern[x].echt:IsA("BasePart") and x.ClassName ~= "Terrain" then
			local form = if x.ClassName == "WedgePart" then "Keil" else x.Shape and x.Shape.Name or "Block"
			for _, c in x:GetChildren() do if c.ClassName == "SpecialMesh" then form = "Ball" end end
			if x.Transparency < 1 then table.insert(liste, { g = { x.Size.X, x.Size.Y, x.Size.Z }, c = { x.CFrame:GetComponents() }, f = farbe(x.Color), t = x.Transparency, s = form, n = x.Name, m = x.Material.Name, l = x:FindFirstChild("PointLight") and farbe(x.PointLight.Color), r = x.Reflectance }) end
			local s = x:FindFirstChild("Schild")
			if s then
				local p, zeilen = x.Position, {}
				for _, z in s.Karte:GetChildren() do if z.ClassName == "TextLabel" then table.insert(zeilen, { z.Text, farbe(z.TextColor3) }) end end
				table.insert(liste, { schild = zeilen, p = { p.X, p.Y + s.StudsOffsetWorldSpace.Y, p.Z }, b = s.Size.X.Scale, h = s.Size.Y.Scale, f = farbe(s.Karte.UIStroke.Color) })
			end
			local v = x:FindFirstChild("Verlauf")
			if v then
				local punkte = {}
				for _, k in v.Bild.UIGradient.Color.Keypoints do table.insert(punkte, { k.Time, farbe(k.Value) }) end
				table.insert(liste, { verlauf = punkte, g = { x.Size.X, x.Size.Y, x.Size.Z }, c = { x.CFrame:GetComponents() } })
			end
			local e = x:FindFirstChild("EiSchild")
			if e then
				local p, zeilen = x.Position, {}
				for _, z in e:GetChildren() do table.insert(zeilen, { z.Text, farbe(z.TextColor3) }) end
				table.insert(liste, { eischild = zeilen, p = { p.X, p.Y + 4.4, p.Z }, b = 7, h = 2.6 })
			end
			local t = x:FindFirstChild("Tafel")
			if t then
				local teile = {}
				local function sammeln(o, px, py, b, h)
					for _, c in o:GetChildren() do
						if intern[c].echt:IsA("GuiObject") then
							local q = { px + c.Position.X.Scale * b, py + c.Position.Y.Scale * h, c.Size.X.Scale * b, c.Size.Y.Scale * h }
							table.insert(teile, { q = q, text = c.ClassName == "TextLabel" and c.Text or nil, f = farbe(c.ClassName == "TextLabel" and c.TextColor3 or c.BackgroundColor3) })
							sammeln(c, table.unpack(q))
						end
					end
				end
				sammeln(t, 0, 0, 1, 1)
				table.insert(liste, { tafel = teile, g = { x.Size.X, x.Size.Y, x.Size.Z }, c = { x.CFrame:GetComponents() } })
			end
		end
		for _, c in x:GetChildren() do rein(c) end
	end
	rein(o)
	return liste
end
local emojis = {}
local function gui(o)
	local i = intern[o]
	local d = { k = i.klasse, kinder = {} }
	if i.echt:IsA("GuiObject") then
		if not o.Visible then return nil end
		d.p = { o.Position.X.Scale, o.Position.X.Offset, o.Position.Y.Scale, o.Position.Y.Offset }
		d.g = { o.Size.X.Scale, o.Size.X.Offset, o.Size.Y.Scale, o.Size.Y.Offset }
		d.a = { o.AnchorPoint.X, o.AnchorPoint.Y }
		d.f, d.t, d.z, d.r, d.clip = farbe(o.BackgroundColor3), o.BackgroundTransparency, o.ZIndex, o.Rotation, o.ClipsDescendants or i.klasse == "ScrollingFrame"
		if i.klasse == "ScrollingFrame" then d.scroll = math.clamp(o.CanvasPosition.Y, 0, math.max(0, o.CanvasSize.Y.Offset - o.Size.Y.Offset)) end
		if i.klasse == "ViewportFrame" then d.teile = kette(o); d.kam = { o.CurrentCamera.CFrame.X, o.CurrentCamera.CFrame.Y, o.CurrentCamera.CFrame.Z }; d.r = o.Rotation; return d end
		if i.klasse:find("Text") then
			for _, c in utf8.codes(o.Text) do if c > 0x2190 then emojis[o.Text] = true end end -- Symbole und Emojis
		end
		if i.klasse:find("Text") then d.text, d.tg, d.tf, d.links = o.Text, o.TextSize, farbe(o.TextColor3), o.TextXAlignment.Name == "Left"; d.unten = o.TextYAlignment.Name == "Bottom"; d.ts = o.TextStrokeTransparency < 1 end
	elseif i.klasse == "UICorner" then d.radius = { o.CornerRadius.Scale, o.CornerRadius.Offset }
	elseif i.klasse == "UIStroke" then d.f, d.dicke, d.schrift = farbe(o.Color), o.Thickness, o.ApplyStrokeMode.Name == "Contextual"
	elseif i.klasse == "UIGradient" then
		d.dreh, d.punkte = o.Rotation, {}
		for _, k in o.Color.Keypoints do table.insert(d.punkte, { k.Time, farbe(k.Value) }) end
		if #o.Transparency.Keypoints > 2 then d.durch = {}; for _, k in o.Transparency.Keypoints do table.insert(d.durch, { k.Time, k.Value }) end end
	elseif i.klasse == "UIScale" then d.skala = o.Scale end
	for _, c in o:GetChildren() do local x = gui(c); if x then table.insert(d.kinder, x) end end
	return d
end
local gelaendeDa = {}
local function gelaendeSpeichern(nr) -- Höhenkarte für die Vorschau
	local g, n = {}, 160
	for a = 0, n - 1 do for b = 0, n - 1 do
		local s = saeulen[((nr - 1) * 4000 - 318 + a * 4) .. "," .. (-318 + b * 4)]
		table.insert(g, if s then { s.h, s.m } else 0)
	end end
	local f = {}
	for k, v in bodenFarben do f[k] = farbe(v) end
	fs.writeFile(ausgabe .. "/gelaende" .. nr .. ".json", serde.encode("json", { g = g, n = n, farben = f, meer = meer[nr], x = (nr - 1) * 4000, himmel = (function()
		local st = module[dienste.ReplicatedStorage.Himmel].Stile[nr]
		return { farbe(st.Oben), farbe(st.Mitte), farbe(st.Unten), farbe(st.Wasser) }
	end)() }))
end
local function foto(name, kam, ziel, fov, oberflaeche)
	local menue = gui(spieler.PlayerGui[oberflaeche or "KaugummiOberflaeche"]) -- sucht auch nach Emojis
	if not ausgabe then return end
	local nr = math.round(kam[1] / 4000) + 1
	if name ~= "laden0" and not gelaendeDa[nr] then gelaendeDa[nr] = true; gelaendeSpeichern(nr) end
	fs.writeFile(ausgabe .. "/" .. name .. ".json", serde.encode("json", { kam = kam, ziel = ziel, fov = fov, welt = if name == "laden0" then 0 else nr, teile = kette(dienste.Workspace, R.Vector3.new(table.unpack(kam))), gui = menue }))
end

-- TESTS -------------------------------------------------------------------------------------------
local anzahl = 0
local function pruefe(name, ok, mehr)
	anzahl += 1
	if not ok then error("NICHT OK: " .. name .. " " .. tostring(mehr or ""), 0) end
	print("ok  " .. name)
end
local function A(n) return spieler:GetAttribute(n) end
local server = coroutine.create(laden(dienste.ServerScriptService.Spiel))
weiter(server)
local eier = {} -- die Eier, die der Spieler gerade sieht
dienste.ReplicatedStorage.Ereignisse.EierListe.OnClientEvent:Connect(function(l) eier = l end)
local client = coroutine.create(laden(dienste.StarterPlayer.StarterPlayerScripts.Oberflaeche))
weiter(client)
weiter(coroutine.create(laden(dienste.ReplicatedFirst.Ladebild)))
hin(0, 74)
spieler.Parent = dienste.Players
dienste.Players.PlayerAdded.feuern(spieler)
laufen(0.5)
foto("laden0", { 0, 9, 90 }, { 0, 4, 60 }, nil, "Ladebild")
laufen(3)
local oben = spieler.PlayerGui.KaugummiOberflaeche
local E = dienste.ReplicatedStorage.Ereignisse
local Config = module[dienste.ReplicatedStorage.Config]
local function welt() return Config.Welten[A("Welt")].Ort end
-- stellt die Figur so hin, dass die Blase das Ei berührt (weg = Abstand vom Ei zur Figur)
local function zumEi(e, weg) hin(e.Ort.X, e.Ort.Z + weg, 0) end
local function tippe(n) for _ = 1, n do oben.TippKnopf.Activated.feuern(); laufen(0.1) end end
local function rueckstand() return serde.decode("json", gespeichert.Spieler_1) end

pruefe("Ladebild verschwindet wieder", not spieler.PlayerGui:FindFirstChild("Ladebild"))
pruefe("Start mit leerer Blase", A("Luft") == 0 and A("Platz") == 50 and A("Muenzen") == 0)
for _, ei in Config.Eier do
	local s = 0
	for _, t in ei.Tiere do s += t.Chance; assert(Config.Tiere[t.Name], "Tier fehlt: " .. t.Name) end
	pruefe("Chancen vom " .. ei.Name .. " sind zusammen 100", s == 100, s)
end
tippe(30)
pruefe("30 Tipps geben 30 Luft", A("Luft") == 30, A("Luft"))
laufen(0.3)
pruefe("In der Arena liegen 8 Eier", #eier == Config.EierInDerArena, #eier)
for _, e in eier do
	local w = e.Ort - (welt() + Config.ArenaOrt)
	assert(e.Name == "Bonbon-Ei" and math.sqrt(w.X ^ 2 + w.Z ^ 2) < 40, "Ei liegt falsch")
end
zumEi(eier[1], 2.5); laufen(0.3)
pruefe("Zu kleine Blase fängt kein Ei", A("TiereDabei") == "" and A("Luft") == 30 and #eier == 8)
hin(0, 74)
tippe(40)
pruefe("Blase wird nicht voller als voll", A("Luft") == 50, A("Luft"))
laufen(1); foto("blase", { 9, 7, 62 }, { -1, 4, 72 })
local vorher = A("Luft")
hin(Config.Welten[1].Ort.X + 58, 40); laufen(0.5)
pruefe("Plopp-Platte macht Luft zu Münzen", A("Luft") == 0 and A("Muenzen") == vorher)
tippe(5); laufen(0.5)
pruefe("Platte zahlt nur beim Betreten", A("Luft") == 5 and A("Muenzen") == vorher)
E.Kaufen:FireServer("Kaugummi"); laufen(0.1)
pruefe("Ohne genug Münzen kein Kaugummi", A("KaugummiStufe") == 1)
E.Kaufen:FireServer("Klick"); laufen(0.1)
pruefe("Klick-Power kaufen", A("KlickStufe") == 2 and A("Muenzen") == 10, A("Muenzen"))
hin(0, 20)
tippe(3)
pruefe("Jeder Tipp zählt jetzt doppelt", A("Luft") == 11, A("Luft"))
E.Kaufen:FireServer({ "quatsch" }); E.TierAktion:FireServer("Umschalten", "quatsch"); E.TierAktion:FireServer(nil); laufen(0.1)
pruefe("Quatsch-Nachrichten machen nichts kaputt", A("Muenzen") == 10)
laufen(2); local l = A("Luft")
for _ = 1, 200 do E.Tippen:FireServer() end
pruefe("Auto-Klicker wird gebremst", A("Luft") - l <= 30, A("Luft") - l)
tippe(20)
local ziel = eier[1] -- das Ei, das am nächsten an der Mitte liegt
for _, e in eier do if (e.Ort - Config.ArenaOrt).Magnitude < (ziel.Ort - Config.ArenaOrt).Magnitude then ziel = e end end
-- Abstand suchen, bei dem die Blase wirklich kein anderes Ei berührt (die Plätze sind Zufall)
local blase, abstand = Config.blasenGroesse(50, 50, 1), nil
for weg = 9, 40 do
	local naechstes = math.huge
	for _, e in eier do
		naechstes = math.min(naechstes, math.sqrt((e.Ort.X - ziel.Ort.X) ^ 2 + (e.Ort.Z - (ziel.Ort.Z + weg - 0.6 - blase / 2)) ^ 2))
	end
	if naechstes > blase / 2 + 2.5 then abstand = weg; break end
end
zumEi(ziel, abstand); laufen(0.5)
assert(#eier == 8, "Testaufbau: es wurde doch ein Ei berührt")
pruefe("Ei bleibt liegen, wenn die Blase es nicht berührt", A("TiereDabei") == "" and A("Luft") >= 40, A("Luft"))
foto("fangen", { ziel.Ort.X + 11, 9, ziel.Ort.Z + 17 }, { ziel.Ort.X - 2, 4, ziel.Ort.Z - 2 })
zumEi(ziel, 3.5); laufen(0.35)
foto("eiwackelt", { ziel.Ort.X + 11, 9, ziel.Ort.Z + 17 }, { ziel.Ort.X - 2, 4, ziel.Ort.Z - 2 })
pruefe("Blase fängt das Ei, es geht von selbst auf", A("TiereDabei") ~= "" and #eier == 7, #eier)
pruefe("Tier macht Kaugummi besser", A("Platz") > 50 and A("Kraft") > 2, A("Platz"))
laufen(1.2); foto("ei", { ziel.Ort.X + 11, 9, ziel.Ort.Z + 17 }, { ziel.Ort.X - 2, 4, ziel.Ort.Z - 2 }); laufen(2.5)
pruefe("Ein neues Ei kommt nach", #eier == 8, #eier)
pruefe("Ei-Bild geht wieder zu", not oben.EiBild.Visible)
for _ = 1, 3 do hin(0, 74); tippe(35); zumEi(eier[1], 3.5); laufen(4) end
pruefe("Höchstens 3 Tiere laufen mit", #A("TiereDabei"):split(",") == 3, A("TiereDabei"))
E.TierAktion:FireServer("Beste"); E.TierAktion:FireServer("Freilassen", 1); laufen(0.2)
dienste.Players.PlayerRemoving.feuern(spieler)
pruefe("Spielstand wird gespeichert", #rueckstand().Tiere == 3 and rueckstand().KlickStufe == 2)

-- Neu betreten mit großem Spielstand
local function beitreten() spieler.leaderstats:Destroy(); dienste.Players.PlayerAdded.feuern(spieler); laufen(8) end
local gross = rueckstand()
gross.KaugummiStufe, gross.KlickStufe, gross.Muenzen, gross.Luft = 5, 9, 165400, 0
gross.Tiere = {}
for i, n in { "Panda", "Eisfuchs", "Einhorn", "Katze", "Drache", "Pinguin", "Hase", "Gibtsnicht" } do
	table.insert(gross.Tiere, { Id = i, Name = n, Dabei = i <= 3 })
end
gross.NaechsteId = 20
gespeichert.Spieler_1 = serde.encode("json", gross)
beitreten()
pruefe("Spielstand wird geladen", A("KaugummiStufe") == 5 and A("Muenzen") == 165400 and A("TiereDabei") == "Panda,Eisfuchs,Einhorn")
E.TierAktion:FireServer("Umschalten", 5); laufen(0.1)
pruefe("Viertes Tier darf nicht mit", A("TiereDabei") == "Panda,Eisfuchs,Einhorn")
E.TierAktion:FireServer("Beste"); laufen(0.1)
pruefe("Beste nehmen", A("TiereDabei"):find("Drache") ~= nil and A("TiereDabei"):find("Panda") == nil, A("TiereDabei"))
laufen(0.3)
for _, e in eier do assert(e.Name == "Zucker-Ei" or e.Name == "Lolli-Ei", "schlechtes Ei: " .. e.Name) end
pruefe("Gute Spieler sehen keine schlechten Eier", #eier == 8)
pruefe("Alter Spielstand startet in Welt 1", A("Welt") == 1 and A("WeltenOffen") == 1)
local zuKlein, zuGross = Config.blasenGroesse(10, 1000, 5), Config.blasenGroesse(1000, 1000, 5)
pruefe("Volle Blase reicht weiter", zuGross > zuKlein + 2)
hin(0, 30); laufen(3)
tippe(70); laufen(3)
foto("karte", { 190, 175, 330 }, { 0, -10, -10 }); foto("links", { -100, 24, 130 }, { -152, 8, 78 }); foto("rechts", { 100, 20, 90 }, { 150, 2, 45 }); foto("hinten", { 84, 26, -40 }, { 138, 18, -102 })
foto("arena", { 9, 10, 50 }, { -1, 9.5, -20 })
hin(0, 76); laufen(2); foto("start", { 5, 15, 100 }, { 0, 8, 40 }, 70); hin(0, 30); laufen(1)
hin(0, 14, 200); laufen(3)
foto("titel", { -7, 5, 30 }, { 1.5, 7.5, 8 })
foto("icon", { -9, 5.5, 25 }, { 0.6, 3.1, 14.5 }, 46)
hin(-44, 40, 90); laufen(3); foto("ladenwelt", { -18, 15, 64 }, { -56, 8, 40 }); foto("innen", { -46, 8, 47 }, { -63, 5.5, 39 }, 62); foto("figur", { -21.5, 5, 60 }, { -25, 2.8, 52 }, 46)
dienste.ProximityPromptService.PromptTriggered.feuern(dienste.Workspace.Karte["Bonbon-Land"].LadenTheke.LadenTaste); laufen(0.1)
laufen(0.5); pruefe("Laden geht auf", oben.Laden.Visible)
foto("laden", { -22, 13, 62 }, { -56, 6, 40 })
for _, c in oben.Links:GetChildren() do if c.ClassName == "TextButton" and c.Text == "Tiere" then c.Activated.feuern() end end
laufen(0.6); pruefe("Rucksack geht auf, Laden zu", oben.Rucksack.Visible and not oben.Laden.Visible)
foto("rucksack", { -22, 13, 62 }, { -56, 6, 40 })

-- Welten
E.WeltReise:FireServer(3); E.WeltReise:FireServer("x"); E.WeltReise:FireServer(99); E.WeltReise:FireServer(1.5); laufen(0.2)
pruefe("Welten kann man nicht überspringen", A("Welt") == 1 and A("WeltenOffen") == 1 and A("Muenzen") == 165400)
laufen(3); hin(0, 112); laufen(0.9)
pruefe("Portal öffnet das Welten-Fenster", oben.Welten.Visible and not oben.Rucksack.Visible)
foto("welten", { 0, 14, 84 }, { 0, 11, 115 })
hin(-4, 90, 180); laufen(1); foto("portal", { 12, 9, 74 }, { 0, 12, 115 }, 66)
E.WeltReise:FireServer(2); laufen(1)
pruefe("Zweite Welt gekauft und hingereist", A("Welt") == 2 and A("Muenzen") == 160400 and math.abs(figur.PrimaryPart.Position.X - 4000) < 1)
pruefe("Himmel wechselt mit", dienste.Workspace.Himmel:GetChildren()[1].Position.X > 3000)
for _, e in eier do assert(e.Name == "Bananen-Ei" or e.Name == "Tempel-Ei", "falsches Ei: " .. e.Name) end
pruefe("In Welt 2 gibt es Dschungel-Eier", #eier == 8)
local x = 4000
hin(x, 20); laufen(3); foto("dschungel", { x + 14, 16, 74 }, { x - 2, 9, 0 }, 68); foto("dschungelkarte", { 4190, 175, 330 }, { 4000, -10, -10 }); foto("dschungellinks", { 3900, 26, 130 }, { 3848, 10, 78 }); foto("dschungelrechts", { 4100, 22, 90 }, { 4150, 4, 45 }); foto("dschungelhinten", { 3916, 26, -40 }, { 3862, 18, -102 })
E.WeltReise:FireServer(3); laufen(0.5)
pruefe("Dritte Welt", A("Welt") == 3 and A("Muenzen") == 10400)
hin(8000, 20); laufen(3); foto("eis", { 8014, 16, 74 }, { 7998, 9, 0 }, 68); foto("eiskarte", { 8190, 175, 330 }, { 8000, -10, -10 }); foto("eislinks", { 7900, 26, 130 }, { 7848, 10, 78 }); foto("eisrechts", { 8100, 22, 90 }, { 8150, 4, 45 }); foto("eishinten", { 8084, 26, -40 }, { 8138, 18, -102 })
E.WeltReise:FireServer(4); laufen(0.3)
pruefe("Ohne Münzen keine Galaxie", A("Welt") == 3 and A("WeltenOffen") == 3)
E.WeltReise:FireServer(1); laufen(0.3)
pruefe("Zurückreisen kostet nichts", A("Welt") == 1 and A("Muenzen") == 10400)
dienste.Players.PlayerRemoving.feuern(spieler)
local reich = rueckstand()
pruefe("Welten werden gespeichert", reich.WeltenOffen == 3 and reich.Welt == 1)
reich.Muenzen, reich.Welt, reich.KaugummiStufe, reich.KlickStufe = 4000000, 3, 9, 16
for i = 1, 30 do table.insert(reich.Tiere, { Id = 100 + i, Name = "Maus", Dabei = false }) end
gespeichert.Spieler_1 = serde.encode("json", reich)
beitreten()
pruefe("Man startet in der letzten Welt", A("Welt") == 3 and math.abs(figur.PrimaryPart.Position.X - 8000) < 1)
hin(0, 0); spieler.CharacterAdded.feuern(figur); laufen(0.5)
pruefe("Nach dem Sterben zurück in die Welt", math.abs(figur.PrimaryPart.Position.X - 8000) < 1)
E.WeltReise:FireServer(4); laufen(0.5)
pruefe("Galaxie gekauft", A("Welt") == 4 and A("WeltenOffen") == 4 and A("Muenzen") == 1000000)
E.TierAktion:FireServer("Aufraeumen"); laufen(0.3)
dienste.Players.PlayerRemoving.feuern(spieler)
pruefe("Aufräumen behält die besten", #rueckstand().Tiere == 13 and rueckstand().Tiere[1].Name == "Panda", #rueckstand().Tiere)
beitreten()
hin(12000, 20); tippe(40); laufen(3); foto("galaxie", { 12014, 16, 74 }, { 11998, 9, 0 }, 68); foto("galaxiekarte", { 12190, 175, 330 }, { 12000, -10, -10 }); foto("galaxielinks", { 11900, 26, 130 }, { 11848, 10, 78 }); foto("galaxierechts", { 12100, 22, 90 }, { 12150, 4, 45 }); foto("galaxiehinten", { 12084, 26, -40 }, { 12138, 18, -102 })
if ausgabe then -- alle Tiere zusammen für ein Gruppenbild
	E.WeltReise:FireServer(1); laufen(0.5)
	local schau, namen = {}, {}
	for _, ei in Config.Eier do for _, t in ei.Tiere do table.insert(namen, t.Name) end end
	local boden = neu("Part"); boden.Size = R.Vector3.new(90, 2, 60); boden.CFrame = R.CFrame.new(0, 99, 22)
	boden.Color = R.Color3.fromRGB(125, 215, 120); boden.Material = R.Enum.Material.Grass; boden.Parent = dienste.Workspace
	table.insert(schau, boden)
	for i, n in namen do
		local m = module[dienste.ReplicatedStorage.Tierbau].bauen(n)
		local reihe = (i - 1) // 9
		m:PivotTo(R.CFrame.new(((i - 1) % 9 - 4) * 3.5 + (reihe % 2) * 1.2, 100 + reihe * 1.6, reihe * 4)); m.Parent = dienste.Workspace
		table.insert(schau, m)
	end
	foto("tiere", { 0, 111, -24 }, { 0, 104.5, 4 }, 46); foto("tierenah", { 0, 107.5, -14 }, { 0, 102.6, 2 }, 46); foto("tierehinten", { 0, 117, 44 }, { 0, 104, 10 }, 46)
	for _, m in schau do m:Destroy() end
end

-- Tägliches Geschenk
E.WeltReise:FireServer(1); laufen(3)
hin(0, 76); laufen(1)
local function geschenkTaste() for _, c in oben.Links:GetChildren() do if c.ClassName == "TextButton" and c.Text == "Geschenk" then c.Activated.feuern() end end end
pruefe("Am ersten Tag wartet Geschenk 1", A("GeschenkDa") == true and A("GeschenkTag") == 1)
geschenkTaste(); laufen(0.6)
pruefe("Geschenk-Fenster geht auf", oben.Geschenk.Visible)
foto("geschenk", { 5, 15, 100 }, { 0, 8, 40 }, 70)
local davor, platzJetzt = A("Muenzen"), A("Platz")
oben.Geschenk.Abholen.Activated.feuern(); laufen(0.2)
pruefe("Geschenk gibt Münzen passend zum Fortschritt", A("Muenzen") == davor + math.floor(Config.geschenkMuenzen(1, platzJetzt)), A("Muenzen") - davor)
pruefe("Danach ist Tag 2 dran, aber erst morgen", A("GeschenkDa") == false and A("GeschenkTag") == 2)
davor = A("Muenzen")
for _ = 1, 5 do E.Geschenk:FireServer() end
laufen(0.2)
pruefe("Geschenk gibt es nur einmal am Tag", A("Muenzen") == davor)
tag += 1; laufen(61, 1)
pruefe("Am nächsten Tag taucht es von selbst auf", A("GeschenkDa") == true and A("GeschenkTag") == 2)
for i = 2, 6 do E.Geschenk:FireServer(); laufen(0.1); tag += 1 end
dienste.Players.PlayerRemoving.feuern(spieler); beitreten()
pruefe("Die Serie wird gespeichert", A("GeschenkTag") == 7 and A("GeschenkDa") == true, A("GeschenkTag"))
local function tierZahl() dienste.Players.PlayerRemoving.feuern(spieler); local n = #rueckstand().Tiere; beitreten(); return n end
local vorTier = tierZahl()
E.Geschenk:FireServer(); laufen(3)
pruefe("Am 7. Tag gibt es ein Tier dazu", tierZahl() == vorTier + 1)
pruefe("Nach Tag 7 geht es bei 1 weiter", A("GeschenkTag") == 1 and A("GeschenkDa") == false)
tag += 1; laufen(61, 1); E.Geschenk:FireServer(); laufen(0.2)
tag += 2; laufen(61, 1)
pruefe("Tag verpasst: wieder Geschenk 1", A("GeschenkTag") == 1 and A("GeschenkDa") == true)
dienste.Players.PlayerRemoving.feuern(spieler)
local voll_ = rueckstand()
voll_.GeschenkTag, voll_.LetztesGeschenk = 7, (1700000000 + tag * 86400 + math.floor(uhr) + 3600) // 86400 - 1
while #voll_.Tiere < Config.MaxTiereImRucksack do table.insert(voll_.Tiere, { Id = 1000 + #voll_.Tiere, Name = "Maus", Dabei = false }) end
gespeichert.Spieler_1 = serde.encode("json", voll_); beitreten()
E.Geschenk:FireServer(); laufen(0.2)
pruefe("Rucksack voll: das Geschenk wartet", A("GeschenkDa") == true and A("GeschenkTag") == 7)

-- Goldene Tiere
dienste.Players.PlayerRemoving.feuern(spieler)
local g = rueckstand()
g.Tiere, g.NaechsteId = {}, 100
for i, n in { "Katze", "Katze", "Katze", "Katze", "Katze", "Katze", "Hase", "Hase", "Hase", "Hase", "Drache" } do
	table.insert(g.Tiere, { Id = i, Name = n, Dabei = i == 6 or i == 11 })
end
gespeichert.Spieler_1 = serde.encode("json", g); beitreten()
local ohne = A("Platz")
E.TierAktion:FireServer("Gold", 7); E.TierAktion:FireServer("Gold", 11); E.TierAktion:FireServer("Gold", "x"); E.TierAktion:FireServer("Gold", 99); laufen(0.1)
pruefe("Gold geht nur mit 5 gleichen Tieren", A("TiereDabei") == "Katze,Drache", A("TiereDabei"))
for _, c in oben.Links:GetChildren() do if c.ClassName == "TextButton" and c.Text == "Tiere" then c.Activated.feuern() end end
laufen(0.5); foto("gold1", { 5, 15, 100 }, { 0, 8, 40 }, 70)
local function goldTaste(o) for _, c in o:GetChildren() do if c.Name == "GoldKnopf" then return c end; local f = goldTaste(c); if f then return f end end return nil end
local taste = goldTaste(oben.Rucksack)
taste.Activated.feuern(); laufen(0.1)
pruefe("Vor dem Verschmelzen wird gefragt", A("TiereDabei") == "Katze,Drache" and taste.Text:find("?") ~= nil)
taste.Activated.feuern(); laufen(0.3)
pruefe("Aus 5 Katzen wird eine goldene", A("TiereDabei") == "Katze,Drache,*Katze", A("TiereDabei"))
pruefe("Die goldene Katze zählt doppelt", math.abs(Config.tierBonus("Katze", true) - 2 * Config.tierBonus("Katze")) < 1e-9 and A("Platz") > ohne)
pruefe("Goldene kann man nicht noch mal verschmelzen", goldTaste(oben.Rucksack) == nil)
foto("gold2", { 5, 15, 100 }, { 0, 8, 40 }, 70)
dienste.Players.PlayerRemoving.feuern(spieler)
local z = {}
for _, t in rueckstand().Tiere do local n = (if t.Gold then "*" else "") .. t.Name; z[n] = (z[n] or 0) + 1 end
pruefe("Kein anderes Tier geht verloren", z.Katze == 1 and z["*Katze"] == 1 and z.Hase == 4 and z.Drache == 1 and #rueckstand().Tiere == 7)
beitreten()
pruefe("Goldene Tiere werden gespeichert", A("TiereDabei") == "Katze,Drache,*Katze", A("TiereDabei"))

-- Bestenliste
for i = 2, 14 do besten[tostring(i)] = i * 1000000000000 end
besten["666"] = 9e15
laufen(61, 1)
local function zeilen(nr) local t = {}; for _, c in dienste.Workspace.Karte[Config.Welten[nr].Name].Bestenliste.Tafel:GetChildren() do if c.ClassName == "TextLabel" then table.insert(t, c.Text) end end return t end
local liste = zeilen(1)
pruefe("Bestenliste: die Besten stehen oben", #liste == 11 and liste[2]:find("^1%.") ~= nil and liste[3]:find("Kind14") ~= nil and liste[11]:find("Kind6 ") ~= nil, table.concat(liste, "/"))
pruefe("Unbekannter Name macht nichts kaputt", liste[2]:find("Spieler 666") ~= nil)
pruefe("Bestenliste steht in allen Welten", zeilen(2)[3] == liste[3] and zeilen(3)[3] == liste[3] and zeilen(4)[3] == liste[3])
speicherKaputt = true; laufen(61, 1)
pruefe("Speicher kaputt: die Liste bleibt stehen", zeilen(1)[3] == liste[3])
speicherKaputt = false
hin(0, 76); laufen(2); foto("bestenliste", { 12, 9, 82 }, { 31, 7, 60 })

-- Die Karte: Boden flach, Wege frei, nichts schwebt
local Gelaende = module[dienste.ReplicatedStorage.Gelaende]
local function kasten(p) -- die Hülle eines (gedrehten) Teils
	local c, h = p.CFrame, p.Size / 2
	local _, _, _, a, b, c_, d, e, f, g_, h_, i = c:GetComponents()
	local m = c.Position
	local x, y, z_ = math.abs(a) * h.X + math.abs(b) * h.Y + math.abs(c_) * h.Z, math.abs(d) * h.X + math.abs(e) * h.Y + math.abs(f) * h.Z, math.abs(g_) * h.X + math.abs(h_) * h.Y + math.abs(i) * h.Z
	return { m.X - x, m.Y - y, m.Z - z_, m.X + x, m.Y + y, m.Z + z_, n = p.Name, fest = p.CanCollide }
end
-- Das soll schweben: unsichtbare Lichter, das goldene Ei im Tempel, Ufos und kleine Planeten
local SCHWEBT = { Grenze = true, HausLicht = true, Portal = true, GoldEi = true, Ufo = true, UfoKuppel = true, UfoLicht = true, Miniplanet = true, MiniRing = true }
for nr, w_ in Config.Welten do
	local kaesten, ox = {}, w_.Ort.X
	local function rein(o) for _, c in o:GetChildren() do if intern[c].echt:IsA("BasePart") then table.insert(kaesten, kasten(intern[c].echt)) end; rein(c) end end
	rein(dienste.Workspace.Karte[w_.Name])
	assert(#kaesten <= 1500, "zu viele Teile")
	-- Gelände darf auf dem Spielfeld nirgends aus dem Boden ragen
	for x = -70, 70, 4 do for z_ = -40, 120, 4 do
		if Gelaende.spielplatz(x, z_, 0) then
			local s = saeulen[(ox + x) .. "," .. (z_ + 2)]
			assert(s, "kein Boden"); assert(s.h <= 0.3, "Hügel auf dem Spielfeld " .. x .. "," .. z_)
		end
	end end
	-- die Wege vom Start: auf Körperhöhe darf nichts Festes stehen
	for _, weg in { { 0, 74, 0, 10 }, { 0, 74, 0, 108 }, { 0, 40, -40, 40 }, { 0, 40, 52, 40 } } do
		for t = 0, 1, 0.02 do
			local x, z_ = ox + weg[1] + (weg[3] - weg[1]) * t, weg[2] + (weg[4] - weg[2]) * t
			for _, k in kaesten do
				if k.fest and k[1] < x + 1.5 and k[4] > x - 1.5 and k[3] < z_ + 1.5 and k[6] > z_ - 1.5 and k[2] < 5 and k[5] > 2 then
					error(w_.Name .. ": Weg versperrt durch " .. k.n .. " bei " .. math.round(x - ox) .. "," .. math.round(z_), 0)
				end
			end
		end
	end
	-- Teile, die sich berühren, gehören zusammen; jede Gruppe muss irgendwo am Boden stehen
	local gruppe = {}
	for i = 1, #kaesten do gruppe[i] = i end
	local function wurzel(i) while gruppe[i] ~= i do gruppe[i] = gruppe[gruppe[i]]; i = gruppe[i] end return i end
	table.sort(kaesten, function(a, b) return a[1] < b[1] end)
	for i, a in kaesten do
		for k = i + 1, #kaesten do
			local b = kaesten[k]
			if b[1] > a[4] + 0.3 then break end
			if b[2] < a[5] + 0.3 and b[5] > a[2] - 0.3 and b[3] < a[6] + 0.3 and b[6] > a[3] - 0.3 and a.n ~= "Grenze" and b.n ~= "Grenze" and a.n ~= "Insel" then
				gruppe[wurzel(i)] = wurzel(k)
			end
		end
	end
	local steht, offen = {}, {}
	for i, k in kaesten do
		local mx, mz = (k[1] + k[4]) / 2 - ox, (k[3] + k[6]) / 2
		local boden = if math.sqrt(mx ^ 2 + mz ^ 2) < Gelaende.Rand then math.max(Gelaende.hoehe(nr, mx, mz), 0 - (if Gelaende.spielplatz(mx, mz, 0) then 0 else 99)) else -99
		if k[2] <= boden + 0.8 then steht[wurzel(i)] = true end
	end
	for i, k in kaesten do
		if not steht[wurzel(i)] and not SCHWEBT[k.n] then
			offen[k.n] = string.format("(%d,%d,%d)", (k[1] + k[4]) / 2 - ox, k[2], (k[3] + k[6]) / 2)
		end
	end
	local namen = {}
	for n, wo in offen do table.insert(namen, n .. wo) end
	pruefe(w_.Name .. ": flach, Wege frei, nichts schwebt", #namen == 0, table.concat(namen, " "))
	-- Figuren und Möbel sind nur Deko: man läuft nie dagegen, und sie stehen neben den Wegen
	local MOEBEL = { Bank = true, Tisch = true, Stuhl = true, Kiste = true, ZaunPfosten = true, ZaunLatte = true, Wegweiser = true, Rumpf = true }
	local da, falsch = {}, {}
	for _, k in kaesten do
		if MOEBEL[k.n] then
			da[k.n] = (da[k.n] or 0) + 1
			local x1, x2, z1, z2 = k[1] - ox, k[4] - ox, k[3], k[6]
			if k.fest or (x1 < 8 and x2 > -8 and z2 > 0 and z1 < 110) or (x1 < 45 and x2 > -45 and z1 < 46 and z2 > 34) then table.insert(falsch, k.n .. math.round(x1) .. "," .. math.round(z1)) end
		end
	end
	pruefe(w_.Name .. ": Figuren und Möbel stehen nicht im Weg", da.Rumpf == 4 and da.Bank and da.Tisch and da.Kiste and #falsch == 0, table.concat(falsch, " "))
end

-- Alle Tiere haben einen Kopf, vier Beine (mit Pfoten) und zwei Augenlider, auch in Gold
local tierZahl, kaputt = 0, {}
for name in Config.Tiere do
	tierZahl += 1
	for _, gold in { false, true } do
		local z = {}
		for _, t in module[dienste.ReplicatedStorage.Tierbau].bauen(name, gold):GetChildren() do z[t.Name] = (z[t.Name] or 0) + 1 end
		if z.Kopf ~= 1 or z.Bein ~= 8 or z.Lid ~= 2 or z.Auge ~= 2 then table.insert(kaputt, name) end
	end
end
pruefe("Alle 41 Tiere haben Kopf, Beine und Lider", tierZahl == 41 and #kaputt == 0, tierZahl .. " " .. table.concat(kaputt, " "))
pruefe("Kein Emoji in den Menüs", next(emojis) == nil, table.concat((function() local t = {}; for k in emojis do table.insert(t, k) end return t end)(), " | "))

-- Kaputter Speicher darf alten Stand nicht überschreiben
dienste.Players.PlayerRemoving.feuern(spieler)
local stand = gespeichert.Spieler_1
speicherKaputt = true; beitreten()
pruefe("Spiel läuft auch ohne Speicher", A("KaugummiStufe") == 1)
tippe(3); dienste.Players.PlayerRemoving.feuern(spieler)
pruefe("Alter Spielstand bleibt sicher", gespeichert.Spieler_1 == stand)
speicherKaputt = false

-- Wie lange dauert das Spiel? Ein Spieler tippt 6-mal pro Sekunde und spielt schlau.
local sek, stufe, klick, geld, tiere, zufall, w = 0, 1, 1, 0, {}, 5, 1
local function rnd() zufall = (zufall * 16807) % 2147483647; return zufall / 2147483647 * 100 end
local function bonus() table.sort(tiere, function(a, b) return a > b end); return 1 + (tiere[1] or 0) + (tiere[2] or 0) + (tiere[3] or 0) end
local runde = 0
while (stufe < #Config.Kaugummis or w < #Config.Welten) and runde < 5000 do
	runde += 1
	local voll = Config.Kaugummis[stufe].Platz * bonus()
	sek += math.ceil(voll / (Config.klickKraft(klick) * bonus())) / 6 + 9
	local sorten = Config.passendeEier(w, voll)
	local bestes = sorten[#sorten]
	if runde % 3 == 1 and bestes.Preis <= voll then
		for _ = 1, math.min(4, voll // bestes.Preis) do
			local z = rnd()
			for _, t in bestes.Tiere do z -= t.Chance; if z < 0 then table.insert(tiere, Config.Tiere[t.Name].Bonus); break end end
		end
	else
		geld += voll
	end
	local naechster = Config.Kaugummis[stufe + 1]
	local welt_ = Config.Welten[w + 1]
	if welt_ and geld >= welt_.Preis and Config.passendeEier(w + 1, voll)[1].Preis <= voll then
		geld -= welt_.Preis; w += 1
		print(string.format("    WELT %-18s nach %5.1f Minuten", welt_.Name, sek / 60))
	end
	while klick < Config.MaxKlickStufe and geld >= Config.klickPreis(klick) and (not naechster or Config.klickPreis(klick) < naechster.Preis) do geld -= Config.klickPreis(klick); klick += 1 end
	if naechster and geld >= naechster.Preis then
		geld -= naechster.Preis; stufe += 1
		print(string.format("    Kaugummi %-13s nach %5.1f Minuten (Klick-Stufe %d, Tier-Bonus x%.2f)", naechster.Name, sek / 60, klick, bonus()))
	end
end
pruefe("Man kann alle Welten erreichen", w == #Config.Welten)
pruefe("Man kann den letzten Kaugummi erreichen", stufe == #Config.Kaugummis)
print("Warnungen: " .. (if #warnungen == 0 then "keine" else table.concat(warnungen, " | ")))
print("ALLES OK: " .. anzahl .. " Prüfungen")
process.exit(0)
