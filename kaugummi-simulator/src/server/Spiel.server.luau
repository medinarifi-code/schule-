-- SPIEL (Server): Hier wird alles gerechnet und geprüft, damit keiner schummeln kann.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local karte = workspace:WaitForChild("Karte")

type Tier = { Id: number, Name: string, Dabei: boolean }
type Daten = {
	Luft: number,
	Muenzen: number,
	KaugummiStufe: number,
	KlickStufe: number,
	NaechsteId: number,
	Tiere: { Tier },
}

local spielerDaten: { [Player]: Daten } = {}
local darfSpeichern: { [Player]: boolean } = {}
local tippGuthaben: { [Player]: { Rest: number, Zeit: number } } = {}
local letztesEi: { [Player]: number } = {}
local aufPlatte: { [Player]: boolean } = {}

-- Nachrichten zwischen Server und Spieler --------------------------------
local ereignisse = Instance.new("Folder")
ereignisse.Name = "Ereignisse"
local function ereignis(name: string): RemoteEvent
	local e = Instance.new("RemoteEvent")
	e.Name = name
	e.Parent = ereignisse
	return e
end
local tippen = ereignis("Tippen")
local kaufen = ereignis("Kaufen")
local tierAktion = ereignis("TierAktion")
local tierListe = ereignis("TierListe")
local meldung = ereignis("Meldung")
local eiGeoeffnet = ereignis("EiGeoeffnet")
local plopp = ereignis("Plopp")
ereignisse.Parent = ReplicatedStorage

-- Rechnen ------------------------------------------------------------------
local function tierBonus(d: Daten): number
	local summe = 1
	for _, tier in d.Tiere do
		if tier.Dabei then
			summe += Config.Tiere[tier.Name].Bonus
		end
	end
	return summe
end

local function platz(d: Daten): number
	return math.floor(Config.Kaugummis[d.KaugummiStufe].Platz * tierBonus(d) + 0.0001)
end

local function kraft(d: Daten): number
	return Config.klickKraft(d.KlickStufe) * tierBonus(d)
end

-- Schickt den aktuellen Stand an alle (als Attribute am Spieler)
local function zeigen(spieler: Player)
	local d = spielerDaten[spieler]
	if not d then
		return
	end
	d.Luft = math.min(d.Luft, platz(d))
	local namen = {}
	for _, tier in d.Tiere do
		if tier.Dabei then
			table.insert(namen, tier.Name)
		end
	end
	spieler:SetAttribute("Luft", d.Luft)
	spieler:SetAttribute("Platz", platz(d))
	spieler:SetAttribute("Kraft", kraft(d))
	spieler:SetAttribute("Muenzen", d.Muenzen)
	spieler:SetAttribute("KaugummiStufe", d.KaugummiStufe)
	spieler:SetAttribute("KlickStufe", d.KlickStufe)
	spieler:SetAttribute("TiereDabei", table.concat(namen, ","))

	local tafel = spieler:FindFirstChild("leaderstats")
	if tafel then
		(tafel:FindFirstChild("Blase") :: StringValue).Value = Config.zahl(d.Luft);
		(tafel:FindFirstChild("Münzen") :: StringValue).Value = Config.zahl(d.Muenzen)
	end
end

-- Speichern ------------------------------------------------------------------
local speicher: DataStore? = nil
do
	local ok, ergebnis = pcall(function()
		return DataStoreService:GetDataStore("KaugummiSpielstand1")
	end)
	if ok then
		speicher = ergebnis
	else
		warn("Speichern geht erst, wenn das Spiel veröffentlicht ist.")
	end
end

local function speichern(spieler: Player)
	local d = spielerDaten[spieler]
	if not speicher or not d or not darfSpeichern[spieler] then
		return
	end
	local ok, fehler = pcall(function()
		(speicher :: DataStore):SetAsync("Spieler_" .. spieler.UserId, d)
	end)
	if not ok then
		warn("Speichern hat nicht geklappt:", fehler)
	end
end

local function laden(spieler: Player): (boolean, any)
	if not speicher then
		return false, nil
	end
	for versuch = 1, 3 do
		local ok, ergebnis = pcall(function()
			return (speicher :: DataStore):GetAsync("Spieler_" .. spieler.UserId)
		end)
		if ok then
			return true, ergebnis
		end
		if RunService:IsStudio() then
			break -- beim Testen nicht unnötig warten
		end
		task.wait(versuch)
	end
	return false, nil
end

local function neuerStand(alt: any): Daten
	local d: Daten = { Luft = 0, Muenzen = 0, KaugummiStufe = 1, KlickStufe = 1, NaechsteId = 1, Tiere = {} }
	if type(alt) ~= "table" then
		return d
	end
	d.Luft = alt.Luft or 0
	d.Muenzen = alt.Muenzen or 0
	d.KaugummiStufe = math.clamp(alt.KaugummiStufe or 1, 1, #Config.Kaugummis)
	d.KlickStufe = math.clamp(alt.KlickStufe or 1, 1, Config.MaxKlickStufe)
	d.NaechsteId = alt.NaechsteId or 1
	for _, tier in alt.Tiere or {} do
		if Config.Tiere[tier.Name] then -- falls ein Tier aus der Config gelöscht wurde
			table.insert(d.Tiere, { Id = tier.Id, Name = tier.Name, Dabei = tier.Dabei == true })
		end
	end
	return d
end

local function spielerKommt(spieler: Player)
	if spielerDaten[spieler] then
		return
	end
	local geladen, alt = laden(spieler)
	if spieler.Parent ~= Players then
		return -- schon wieder weg
	end

	local tafel = Instance.new("Folder")
	tafel.Name = "leaderstats"
	for _, name in { "Blase", "Münzen" } do
		local wert = Instance.new("StringValue")
		wert.Name = name
		wert.Parent = tafel
	end
	tafel.Parent = spieler

	spielerDaten[spieler] = neuerStand(alt)
	darfSpeichern[spieler] = geladen -- sonst würden wir einen alten Stand überschreiben
	zeigen(spieler)
	tierListe:FireClient(spieler, spielerDaten[spieler].Tiere)
	if not geladen then
		meldung:FireClient(spieler, "Achtung: Dein Spielstand wird gerade nicht gespeichert.", false)
	end
end

local function spielerGeht(spieler: Player)
	speichern(spieler)
	spielerDaten[spieler] = nil
	darfSpeichern[spieler] = nil
	tippGuthaben[spieler] = nil
	letztesEi[spieler] = nil
	aufPlatte[spieler] = nil
end

-- Tippen: Blase aufblasen -----------------------------------------------------
tippen.OnServerEvent:Connect(function(spieler: Player)
	local d = spielerDaten[spieler]
	if not d then
		return
	end
	local jetzt = os.clock()
	local max = Config.MaxTippsProSekunde
	local g = tippGuthaben[spieler] or { Rest = max, Zeit = jetzt }
	g.Rest = math.min(max, g.Rest + (jetzt - g.Zeit) * max)
	g.Zeit = jetzt
	tippGuthaben[spieler] = g
	if g.Rest < 1 then
		return -- zu schnell
	end
	g.Rest -= 1
	d.Luft += kraft(d)
	zeigen(spieler)
end)

-- Laden ------------------------------------------------------------------------
kaufen.OnServerEvent:Connect(function(spieler: Player, was: any)
	local d = spielerDaten[spieler]
	if not d then
		return
	end
	if was == "Kaugummi" then
		local naechster = Config.Kaugummis[d.KaugummiStufe + 1]
		if not naechster then
			return
		end
		if d.Muenzen < naechster.Preis then
			meldung:FireClient(spieler, "Dir fehlen noch " .. Config.zahl(math.ceil(naechster.Preis - d.Muenzen)) .. " Münzen.", false)
			return
		end
		d.Muenzen -= naechster.Preis
		d.KaugummiStufe += 1
		meldung:FireClient(spieler, "Neuer Kaugummi: " .. naechster.Name .. "!", true)
	elseif was == "Klick" then
		if d.KlickStufe >= Config.MaxKlickStufe then
			return
		end
		local preis = Config.klickPreis(d.KlickStufe)
		if d.Muenzen < preis then
			meldung:FireClient(spieler, "Dir fehlen noch " .. Config.zahl(math.ceil(preis - d.Muenzen)) .. " Münzen.", false)
			return
		end
		d.Muenzen -= preis
		d.KlickStufe += 1
		meldung:FireClient(spieler, "Klick-Power ist jetzt Stufe " .. d.KlickStufe .. "!", true)
	end
	zeigen(spieler)
end)

-- Tiere ------------------------------------------------------------------------
local function anzahlDabei(d: Daten): number
	local n = 0
	for _, tier in d.Tiere do
		if tier.Dabei then
			n += 1
		end
	end
	return n
end

tierAktion.OnServerEvent:Connect(function(spieler: Player, aktion: any, id: any)
	local d = spielerDaten[spieler]
	if not d then
		return
	end
	if aktion == "Beste" then
		local sortiert = table.clone(d.Tiere)
		table.sort(sortiert, function(a, b)
			local ba, bb = Config.Tiere[a.Name].Bonus, Config.Tiere[b.Name].Bonus
			if ba == bb then
				return a.Id < b.Id
			end
			return ba > bb
		end)
		for i, tier in sortiert do
			tier.Dabei = i <= Config.MaxTiereDabei
		end
	else
		for i, tier in d.Tiere do
			if tier.Id == id then
				if aktion == "Umschalten" then
					if not tier.Dabei and anzahlDabei(d) >= Config.MaxTiereDabei then
						meldung:FireClient(spieler, "Nur " .. Config.MaxTiereDabei .. " Tiere können mitkommen.", false)
						return
					end
					tier.Dabei = not tier.Dabei
				elseif aktion == "Freilassen" then
					table.remove(d.Tiere, i)
				end
				break
			end
		end
	end
	zeigen(spieler)
	tierListe:FireClient(spieler, d.Tiere)
end)

-- Eier -------------------------------------------------------------------------
-- Info-Karte, die über einem Gegenstand schwebt
type Zeile = { Text: string, Farbe: Color3 }
local function schild(teil: BasePart, akzent: Color3, hoehe: number, breite: number, zeilen: { Zeile })
	local zeilenHoehe = 1.25
	local tafel = Instance.new("BillboardGui")
	tafel.Name = "Schild"
	tafel.Size = UDim2.fromScale(breite, (#zeilen + 0.6) * zeilenHoehe)
	tafel.StudsOffsetWorldSpace = Vector3.new(0, hoehe, 0)
	tafel.MaxDistance = 130
	tafel.LightInfluence = 0
	local karteBild = Instance.new("Frame")
	karteBild.Name = "Karte"
	karteBild.Size = UDim2.fromScale(1, 1)
	karteBild.BackgroundColor3 = Color3.fromRGB(44, 26, 66)
	karteBild.BackgroundTransparency = 0.12
	karteBild.BorderSizePixel = 0
	karteBild.Parent = tafel
	local ecke = Instance.new("UICorner")
	ecke.CornerRadius = UDim.new(0.08, 0)
	ecke.Parent = karteBild
	local rand = Instance.new("UIStroke")
	rand.Color = akzent
	rand.Thickness = 3
	rand.Parent = karteBild
	for i, z in zeilen do
		local label = Instance.new("TextLabel")
		label.Name = "Zeile"
		label.Position = UDim2.fromScale(0.05, (i - 1 + 0.3) / (#zeilen + 0.6))
		label.Size = UDim2.fromScale(0.9, 1 / (#zeilen + 0.6))
		label.BackgroundTransparency = 1
		label.Text = z.Text
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.TextColor3 = z.Farbe
		label.Parent = karteBild
	end
	tafel.Parent = teil
end

local function taste(teil: BasePart, name: string, aktion: string, objekt: string): ProximityPrompt
	local p = Instance.new("ProximityPrompt")
	p.Name = name
	p.ActionText = aktion
	p.ObjectText = objekt
	p.HoldDuration = 0
	p.MaxActivationDistance = 12
	p.RequiresLineOfSight = false
	p.Parent = teil
	return p
end

local function tierZiehen(ei): string
	local wurf = math.random() * 100
	for _, t in ei.Tiere do
		wurf -= t.Chance
		if wurf < 0 then
			return t.Name
		end
	end
	return ei.Tiere[1].Name
end

local function eiOeffnen(spieler: Player, ei)
	local d = spielerDaten[spieler]
	if not d then
		return
	end
	local jetzt = os.clock()
	if jetzt - (letztesEi[spieler] or -10) < 2.5 then
		return -- das letzte Ei geht noch auf
	end
	if #d.Tiere >= Config.MaxTiereImRucksack then
		meldung:FireClient(spieler, "Dein Rucksack ist voll. Lass ein Tier frei!", false)
		return
	end
	if d.Luft < ei.Preis then
		meldung:FireClient(spieler, "Deine Blase ist zu klein! Du brauchst " .. Config.zahl(ei.Preis) .. " Luft.", false)
		return
	end
	letztesEi[spieler] = jetzt
	d.Luft -= ei.Preis

	local name = tierZiehen(ei)
	table.insert(d.Tiere, { Id = d.NaechsteId, Name = name, Dabei = anzahlDabei(d) < Config.MaxTiereDabei })
	d.NaechsteId += 1
	zeigen(spieler)
	eiGeoeffnet:FireClient(spieler, ei.Name, name)
	tierListe:FireClient(spieler, d.Tiere)
end

for _, ei in Config.Eier do
	local teil = karte:WaitForChild("Eier"):FindFirstChild(ei.Name) :: BasePart?
	if teil then
		local zeilen: { Zeile } = {
			{ Text = ei.Name, Farbe = Color3.new(1, 1, 1) },
			{ Text = Config.zahl(ei.Preis) .. " Luft", Farbe = Color3.fromRGB(255, 215, 90) },
		}
		for _, t in ei.Tiere do
			local farbe = Config.SeltenheitFarben[Config.Tiere[t.Name].Seltenheit]
			table.insert(zeilen, { Text = t.Name .. " " .. t.Chance .. "%", Farbe = farbe:Lerp(Color3.new(1, 1, 1), 0.45) })
		end
		schild(teil, ei.Farbe, 10, 11, zeilen)
		taste(teil, "EiTaste", "Ei öffnen", ei.Name).Triggered:Connect(function(spieler)
			eiOeffnen(spieler, ei)
		end)
	else
		warn("In der Karte fehlt das Ei: " .. ei.Name)
	end
end

local ladenTheke = karte:WaitForChild("LadenTheke") :: BasePart
taste(ladenTheke, "LadenTaste", "Laden öffnen", "Kaugummi-Laden")

-- Plopp-Platte: Blase platzen lassen und Münzen bekommen -----------------------
local platte = karte:WaitForChild("PloppPlatte") :: BasePart
schild(platte, Color3.fromRGB(255, 200, 60), 9, 15, {
	{ Text = "PLOPP-PLATTE", Farbe = Color3.fromRGB(255, 215, 90) },
	{ Text = "Luft wird zu Münzen", Farbe = Color3.new(1, 1, 1) },
})

local function platzen(spieler: Player)
	local d = spielerDaten[spieler]
	if not d then
		return
	end
	local muenzen = math.floor(d.Luft)
	if muenzen < 1 then
		return
	end
	d.Luft = 0
	d.Muenzen += muenzen
	zeigen(spieler)
	plopp:FireClient(spieler, muenzen)
end

task.spawn(function()
	while true do
		task.wait(0.2)
		for _, spieler in Players:GetPlayers() do
			local figur = spieler.Character
			local wurzel = figur and figur:FindFirstChild("HumanoidRootPart") :: BasePart?
			local drauf = false
			if wurzel then
				local weg = wurzel.Position - platte.Position
				drauf = Vector3.new(weg.X, 0, weg.Z).Magnitude < 8 and math.abs(weg.Y) < 10
			end
			if drauf and not aufPlatte[spieler] then
				platzen(spieler)
			end
			aufPlatte[spieler] = drauf or nil
		end
	end
end)

-- Start und Ende ----------------------------------------------------------------
Players.PlayerAdded:Connect(spielerKommt)
Players.PlayerRemoving:Connect(spielerGeht)
for _, spieler in Players:GetPlayers() do
	task.spawn(spielerKommt, spieler)
end

task.spawn(function()
	while true do
		task.wait(120)
		for spieler in table.clone(spielerDaten) do
			speichern(spieler)
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() then
		return
	end
	local offen = 0
	for spieler in table.clone(spielerDaten) do
		offen += 1
		task.spawn(function()
			speichern(spieler)
			offen -= 1
		end)
	end
	while offen > 0 do
		task.wait(0.1)
	end
end)
