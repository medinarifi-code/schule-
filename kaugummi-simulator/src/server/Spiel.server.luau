-- SPIEL (Server): Hier wird alles gerechnet und geprüft, damit keiner schummeln kann.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local ServerScriptService = game:GetService("ServerScriptService")

local Config = require(ReplicatedStorage:WaitForChild("Config"))
local Landschaft = require(ServerScriptService:WaitForChild("Landschaft"))
local karte = workspace:WaitForChild("Karte")

type Tier = { Id: number, Name: string, Dabei: boolean, Gold: boolean? }
type Daten = {
	Luft: number,
	Muenzen: number,
	KaugummiStufe: number,
	KlickStufe: number,
	NaechsteId: number,
	Tiere: { Tier },
	WeltenOffen: number, -- so viele Welten sind freigeschaltet
	Welt: number, -- hier ist man gerade
	Verdient: number, -- alle Münzen, die man je bekommen hat (für die Bestenliste)
	GeschenkTag: number, -- dieses Geschenk kommt als Nächstes (1 bis 7)
	LetztesGeschenk: number, -- an diesem Tag hat man das letzte abgeholt
}
type EiInDerArena = { Id: number, Name: string, Ort: Vector3 }

local spielerDaten: { [Player]: Daten } = {}
local darfSpeichern: { [Player]: boolean } = {}
local tippGuthaben: { [Player]: { Rest: number, Zeit: number } } = {}
local letztesEi: { [Player]: number } = {}
local aufPlatte: { [Player]: boolean } = {}
local amPortal: { [Player]: boolean } = {}
local arenaEier: { [Player]: { EiInDerArena } } = {}
local naechstesEi: { [Player]: number } = {}
local letzterHinweis: { [Player]: number } = {}
local eiNummer = 0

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
local eierListe = ereignis("EierListe")
local weltReise = ereignis("WeltReise")
local weltFenster = ereignis("WeltFenster")
local geschenk = ereignis("Geschenk")
ereignisse.Parent = ReplicatedStorage

-- Rechnen ------------------------------------------------------------------
local function tierBonus(d: Daten): number
	local summe = 1
	for _, tier in d.Tiere do
		if tier.Dabei then
			summe += Config.tierBonus(tier.Name, tier.Gold)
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

-- Die Tage werden durchgezählt; ein neuer Tag beginnt um Mitternacht (Winterzeit in Deutschland)
local function heute(): number
	return (os.time() + 3600) // 86400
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
			table.insert(namen, (if tier.Gold then "*" else "") .. tier.Name) -- * heißt golden
		end
	end
	spieler:SetAttribute("Luft", d.Luft)
	spieler:SetAttribute("Platz", platz(d))
	spieler:SetAttribute("Kraft", kraft(d))
	spieler:SetAttribute("Muenzen", d.Muenzen)
	spieler:SetAttribute("KaugummiStufe", d.KaugummiStufe)
	spieler:SetAttribute("KlickStufe", d.KlickStufe)
	spieler:SetAttribute("WeltenOffen", d.WeltenOffen)
	spieler:SetAttribute("Welt", d.Welt)
	spieler:SetAttribute("GeschenkTag", if heute() - d.LetztesGeschenk > 1 then 1 else d.GeschenkTag)
	spieler:SetAttribute("GeschenkDa", heute() > d.LetztesGeschenk)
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

-- Bestenliste: wer hat insgesamt am meisten Münzen verdient?
local bestenSpeicher: OrderedDataStore? = nil
do
	local ok, ergebnis = pcall(function()
		return DataStoreService:GetOrderedDataStore("KaugummiBestenliste1")
	end)
	if ok then
		bestenSpeicher = ergebnis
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
	if bestenSpeicher and d.Verdient >= 1 then
		pcall(function() -- ist nicht schlimm, wenn das mal nicht klappt
			(bestenSpeicher :: OrderedDataStore):SetAsync(tostring(spieler.UserId), math.floor(math.min(d.Verdient, 2 ^ 53)))
		end)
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
	local d: Daten = { Luft = 0, Muenzen = 0, KaugummiStufe = 1, KlickStufe = 1, NaechsteId = 1, Tiere = {}, WeltenOffen = 1, Welt = 1, Verdient = 0, GeschenkTag = 1, LetztesGeschenk = 0 }
	if type(alt) ~= "table" then
		return d
	end
	d.Luft = alt.Luft or 0
	d.Muenzen = alt.Muenzen or 0
	d.KaugummiStufe = math.clamp(alt.KaugummiStufe or 1, 1, #Config.Kaugummis)
	d.KlickStufe = math.clamp(alt.KlickStufe or 1, 1, Config.MaxKlickStufe)
	d.NaechsteId = alt.NaechsteId or 1
	d.WeltenOffen = math.clamp(alt.WeltenOffen or 1, 1, #Config.Welten)
	d.Welt = math.clamp(alt.Welt or 1, 1, d.WeltenOffen)
	d.Verdient = math.max(alt.Verdient or 0, d.Muenzen) -- alte Spielstände haben das noch nicht
	d.GeschenkTag = math.clamp(alt.GeschenkTag or 1, 1, #Config.Geschenke)
	d.LetztesGeschenk = alt.LetztesGeschenk or 0
	for _, tier in alt.Tiere or {} do
		if Config.Tiere[tier.Name] then -- falls ein Tier aus der Config gelöscht wurde
			table.insert(d.Tiere, { Id = tier.Id, Name = tier.Name, Dabei = tier.Dabei == true, Gold = tier.Gold == true })
		end
	end
	return d
end

-- Stellt die Figur an den Start ihrer Welt
local function hinstellen(spieler: Player)
	local d = spielerDaten[spieler]
	local figur = spieler.Character
	if not d or not figur or not figur:FindFirstChild("HumanoidRootPart") then
		return
	end
	local ziel = Config.Welten[d.Welt].Ort + Config.StartOrt
	pcall(function() -- lädt die neue Welt schon mal vor
		spieler:RequestStreamAroundAsync(ziel, 3)
	end)
	if spielerDaten[spieler] == d and spieler.Character == figur then
		figur:PivotTo(CFrame.new(ziel))
	end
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
	spieler.CharacterAdded:Connect(function(figur)
		figur:WaitForChild("HumanoidRootPart")
		task.wait(0.1)
		hinstellen(spieler)
	end)
	if spielerDaten[spieler].Welt > 1 then
		task.spawn(hinstellen, spieler)
	end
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
	amPortal[spieler] = nil
	arenaEier[spieler] = nil
	naechstesEi[spieler] = nil
	letzterHinweis[spieler] = nil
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
		table.sort(sortiert, function(a: Tier, b: Tier)
			local ba, bb = Config.tierBonus(a.Name, a.Gold), Config.tierBonus(b.Name, b.Gold)
			if ba == bb then
				return a.Id < b.Id
			end
			return ba > bb
		end)
		for i, tier in sortiert do
			tier.Dabei = i <= Config.MaxTiereDabei
		end
	elseif aktion == "Aufraeumen" then
		-- lässt schwache Tiere frei, behält alle, die dabei sind, und die 10 besten anderen
		local andere: { Tier } = {}
		for _, tier in d.Tiere do
			if not tier.Dabei then
				table.insert(andere, tier)
			end
		end
		table.sort(andere, function(a: Tier, b: Tier)
			local ba, bb = Config.tierBonus(a.Name, a.Gold), Config.tierBonus(b.Name, b.Gold)
			if ba == bb then
				return a.Id < b.Id
			end
			return ba > bb
		end)
		for i = 11, #andere do
			table.remove(d.Tiere, table.find(d.Tiere, andere[i]))
		end
	elseif aktion == "Gold" then
		-- fünf gleiche Tiere werden zu einem goldenen
		local name: string? = nil
		for _, tier in d.Tiere do
			if tier.Id == id and not tier.Gold then
				name = tier.Name
			end
		end
		if not name then
			return
		end
		local gleiche: { Tier } = {}
		for _, tier in d.Tiere do
			if tier.Name == name and not tier.Gold then
				table.insert(gleiche, tier)
			end
		end
		if #gleiche < Config.TiereFuerGold then
			meldung:FireClient(spieler, "Du brauchst " .. Config.TiereFuerGold .. " gleiche Tiere für Gold.", false)
			return
		end
		table.sort(gleiche, function(a: Tier, b: Tier) -- zuerst die, die nicht mitlaufen
			if a.Dabei ~= b.Dabei then
				return b.Dabei
			end
			return a.Id < b.Id
		end)
		local dabei = false
		for i = 1, Config.TiereFuerGold do
			dabei = dabei or gleiche[i].Dabei
			table.remove(d.Tiere, table.find(d.Tiere, gleiche[i]))
		end
		table.insert(d.Tiere, { Id = d.NaechsteId, Name = name, Dabei = dabei or anzahlDabei(d) < Config.MaxTiereDabei, Gold = true })
		d.NaechsteId += 1
		meldung:FireClient(spieler, "Goldenes Tier: " .. name .. "!", true)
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
		label.Font = Enum.Font.BuilderSansExtraBold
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

type EiSorte = { Name: string, Preis: number, Tiere: { { Name: string, Chance: number } } }
local function tierZiehen(ei: EiSorte): string
	local wurf = math.random() * 100
	for _, t in ei.Tiere do
		wurf -= t.Chance
		if wurf < 0 then
			return t.Name
		end
	end
	return ei.Tiere[1].Name
end

-- Ein Hinweis, aber nicht öfter als alle 3 Sekunden
local function hinweis(spieler: Player, text: string)
	local jetzt = os.clock()
	if jetzt - (letzterHinweis[spieler] or -10) >= 3 then
		letzterHinweis[spieler] = jetzt
		meldung:FireClient(spieler, text, false)
	end
end

-- Gibt true zurück, wenn das Ei wirklich aufgegangen ist
local function eiOeffnen(spieler: Player, ei: EiSorte, eiId: number): boolean
	local d = spielerDaten[spieler]
	if not d then
		return false
	end
	local jetzt = os.clock()
	if jetzt - (letztesEi[spieler] or -10) < Config.EiPause then
		return false -- das letzte Ei geht noch auf
	end
	if #d.Tiere >= Config.MaxTiereImRucksack then
		hinweis(spieler, "Dein Rucksack ist voll. Räum ihn bei Tiere auf!")
		return false
	end
	if d.Luft < ei.Preis then
		hinweis(spieler, "Blase zu klein! Das Ei braucht " .. Config.zahl(ei.Preis) .. " Luft.")
		return false
	end
	letztesEi[spieler] = jetzt
	d.Luft -= ei.Preis

	local name = tierZiehen(ei)
	table.insert(d.Tiere, { Id = d.NaechsteId, Name = name, Dabei = anzahlDabei(d) < Config.MaxTiereDabei })
	d.NaechsteId += 1
	zeigen(spieler)
	eiGeoeffnet:FireClient(spieler, ei.Name, name, eiId)
	tierListe:FireClient(spieler, d.Tiere)
	return true
end

-- Ein freier Platz in der Arena, nicht zu nah an anderen Eiern oder am Spieler
local function freierPlatz(liste: { EiInDerArena }, mitte: Vector3, figur: Vector3?): Vector3
	local ort = mitte
	for _ = 1, 12 do
		local winkel, weit = math.random() * math.pi * 2, math.sqrt(math.random()) * 37
		ort = mitte + Vector3.new(math.sin(winkel) * weit, 3.9, math.cos(winkel) * weit)
		local frei = figur == nil or (ort - figur).Magnitude > 12
		for _, e in liste do
			if (e.Ort - ort).Magnitude < 9 then
				frei = false
			end
		end
		if frei then
			break
		end
	end
	return ort
end

-- Kümmert sich um die Eier von einem Spieler: schlechte weg, neue dazu, berührte fangen
local function eierPflegen(spieler: Player, d: Daten, wurzel: BasePart?)
	local liste = arenaEier[spieler]
	local geaendert = false
	if not liste then
		liste = {}
		arenaEier[spieler] = liste
	end
	local mitte = Config.Welten[d.Welt].Ort + Config.ArenaOrt
	local passend: { [string]: EiSorte } = {}
	local sorten = Config.passendeEier(d.Welt, platz(d))
	for _, ei in sorten do
		passend[ei.Name] = ei :: any
	end
	for i = #liste, 1, -1 do
		if not passend[liste[i].Name] then
			table.remove(liste, i)
			geaendert = true
		end
	end

	-- Fangen: Berührt die Blase ein Ei?
	local groesse = Config.blasenGroesse(d.Luft, platz(d), d.KaugummiStufe)
	if wurzel and groesse > 0 then
		local blase = (wurzel.CFrame * CFrame.new(0, 1.4, -(0.6 + groesse / 2))).Position
		for i, e in liste do
			local weg = e.Ort - blase
			if Vector3.new(weg.X, 0, weg.Z).Magnitude < groesse / 2 + 2 and math.abs(weg.Y) < 9 then
				if eiOeffnen(spieler, passend[e.Name], e.Id) then
					table.remove(liste, i)
					naechstesEi[spieler] = os.clock() + Config.EiKommtNach
					geaendert = true
				end
				break
			end
		end
	end

	-- Neue Eier
	if os.clock() >= (naechstesEi[spieler] or 0) then
		while #liste < Config.EierInDerArena do
			eiNummer += 1
			table.insert(liste, {
				Id = eiNummer,
				Name = sorten[math.random(1, #sorten)].Name,
				Ort = freierPlatz(liste, mitte, wurzel and wurzel.Position),
			})
			geaendert = true
		end
	end
	if geaendert then
		eierListe:FireClient(spieler, liste)
	end
end

-- Tägliches Geschenk -------------------------------------------------------------
geschenk.OnServerEvent:Connect(function(spieler: Player)
	local d = spielerDaten[spieler]
	if not d or heute() <= d.LetztesGeschenk then
		return
	end
	local tag = if heute() - d.LetztesGeschenk > 1 then 1 else d.GeschenkTag -- einen Tag verpasst: von vorne
	local letzter = tag == #Config.Geschenke
	if letzter and #d.Tiere >= Config.MaxTiereImRucksack then
		meldung:FireClient(spieler, "Heute gibt es ein Tier! Mach erst Platz im Rucksack.", false)
		return
	end
	local muenzen = math.floor(Config.geschenkMuenzen(tag, platz(d)))
	d.LetztesGeschenk = heute()
	d.GeschenkTag = tag % #Config.Geschenke + 1
	d.Muenzen += muenzen
	d.Verdient += muenzen
	local name: string? = nil
	if letzter then -- ein Tier aus dem besten Ei, das man schon schafft
		local sorten = Config.passendeEier(d.WeltenOffen, platz(d))
		name = tierZiehen(sorten[#sorten] :: any)
		table.insert(d.Tiere, { Id = d.NaechsteId, Name = name :: string, Dabei = anzahlDabei(d) < Config.MaxTiereDabei })
		d.NaechsteId += 1
		tierListe:FireClient(spieler, d.Tiere)
	end
	zeigen(spieler)
	geschenk:FireClient(spieler, tag, muenzen, name)
end)

-- Welten -----------------------------------------------------------------------
weltReise.OnServerEvent:Connect(function(spieler: Player, nr: any)
	local d = spielerDaten[spieler]
	if not d or type(nr) ~= "number" or not Config.Welten[nr] then
		return
	end
	local welt = Config.Welten[nr]
	if nr > d.WeltenOffen then
		if nr > d.WeltenOffen + 1 then
			meldung:FireClient(spieler, "Schalte zuerst " .. Config.Welten[d.WeltenOffen + 1].Name .. " frei!", false)
			return
		end
		if d.Muenzen < welt.Preis then
			meldung:FireClient(spieler, "Dir fehlen noch " .. Config.zahl(math.ceil(welt.Preis - d.Muenzen)) .. " Münzen.", false)
			return
		end
		d.Muenzen -= welt.Preis
		d.WeltenOffen = nr
		meldung:FireClient(spieler, "Neue Welt: " .. welt.Name .. "!", true)
	end
	d.Welt = nr
	zeigen(spieler)
	hinstellen(spieler)
end)

-- Läden und Platten in jeder Welt -----------------------------------------------
local platten: { BasePart } = {}
for nr, welt in Config.Welten do
	local ordner = karte:WaitForChild(welt.Name)
	taste(ordner:WaitForChild("LadenTheke") :: BasePart, "LadenTaste", "Laden öffnen", "Kaugummi-Laden")
	-- Plopp-Platte: Blase platzen lassen und Münzen bekommen
	local platte = ordner:WaitForChild("PloppPlatte") :: BasePart
	platten[nr] = platte
	schild(platte, Color3.fromRGB(255, 200, 60), 9, 15, {
		{ Text = "PLOPP-PLATTE", Farbe = Color3.fromRGB(255, 215, 90) },
		{ Text = "Luft wird zu Münzen", Farbe = Color3.new(1, 1, 1) },
	})
end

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
	d.Verdient += muenzen
	zeigen(spieler)
	plopp:FireClient(spieler, muenzen)
end

local function nahe(wurzel: BasePart?, ort: Vector3, weit: number): boolean
	if not wurzel then
		return false
	end
	local weg = wurzel.Position - ort
	return Vector3.new(weg.X, 0, weg.Z).Magnitude < weit and math.abs(weg.Y) < 14
end

-- Zehnmal pro Sekunde: Platte, Portal und Eier prüfen
task.spawn(function()
	while true do
		task.wait(0.1)
		for _, spieler in Players:GetPlayers() do
			local d = spielerDaten[spieler]
			if not d then
				continue
			end
			local figur = spieler.Character
			local wurzel = figur and figur:FindFirstChild("HumanoidRootPart") :: BasePart?

			local drauf = nahe(wurzel, platten[d.Welt].Position, 8)
			if drauf and not aufPlatte[spieler] then
				platzen(spieler)
			end
			aufPlatte[spieler] = drauf or nil

			local portal = nahe(wurzel, Config.Welten[d.Welt].Ort + Config.PortalOrt, 7)
			if portal and not amPortal[spieler] then
				weltFenster:FireClient(spieler)
			end
			amPortal[spieler] = portal or nil

			eierPflegen(spieler, d, wurzel)
		end
	end
end)

-- Bestenliste auf den Tafeln am Start --------------------------------------------
local namenMerker: { [string]: string } = {}
local function spielerName(id: string): string
	if not namenMerker[id] then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(tonumber(id) :: number)
		end)
		if not ok then
			return "Spieler " .. id -- beim nächsten Mal noch einmal versuchen
		end
		namenMerker[id] = name
	end
	return namenMerker[id]
end

local function bestenlisteNeu()
	if not bestenSpeicher then
		return
	end
	local ok, seite = pcall(function()
		return (bestenSpeicher :: OrderedDataStore):GetSortedAsync(false, 10):GetCurrentPage()
	end)
	if not ok then
		return -- die alte Liste bleibt einfach stehen
	end
	local texte: { string } = {}
	for platzNr, eintrag in seite :: { { key: string, value: number } } do
		table.insert(texte, platzNr .. ".  " .. spielerName(eintrag.key) .. "   " .. Config.zahl(eintrag.value))
	end
	for _, welt in Config.Welten do
		local tafel = (karte:FindFirstChild(welt.Name) :: Instance):FindFirstChild("Bestenliste")
		local flaeche = tafel and tafel:FindFirstChild("Tafel")
		if flaeche then
			local labels: { TextLabel } = {}
			for _, label in flaeche:GetChildren() do
				if label:IsA("TextLabel") then
					table.insert(labels, label)
				end
			end
			table.sort(labels, function(a: TextLabel, b: TextLabel) -- von oben nach unten
				return a.Position.Y.Scale < b.Position.Y.Scale
			end)
			for zeile = 2, #labels do -- die erste ist die Überschrift
				labels[zeile].Text = texte[zeile - 1] or (if zeile == 2 then "Noch niemand" else "")
			end
		end
	end
end
task.spawn(function()
	while true do
		bestenlisteNeu()
		task.wait(60)
		for spieler in table.clone(spielerDaten) do
			zeigen(spieler) -- damit um Mitternacht das neue Geschenk auftaucht
		end
	end
end)

-- Berge, Wiesen und Wasser
task.spawn(Landschaft.bauen)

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
