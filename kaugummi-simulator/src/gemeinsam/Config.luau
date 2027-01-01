-- CONFIG: Hier stehen alle Zahlen und Namen vom Spiel.
-- Wenn du etwas ändern willst (Preise, Tiere, Chancen), dann hier!

local Config = {}

Config.MaxTippsProSekunde = 15 -- Schutz gegen Auto-Klicker
Config.MaxTiereDabei = 3 -- so viele Tiere laufen gleichzeitig mit
Config.MaxTiereImRucksack = 60

-- GOLDENE TIERE: so viele gleiche werden zu einem goldenen, und so viel besser ist es
Config.TiereFuerGold = 5
Config.GoldFaktor = 2

-- TÄGLICHES GESCHENK: so viele volle Blasen ist das Geschenk wert (Tag 1 bis 7).
-- Am letzten Tag gibt es noch ein Tier dazu.
Config.Geschenke = { 4, 6, 9, 12, 16, 20, 30 }

function Config.geschenkMuenzen(tag: number, platz: number): number
	return math.max(100, platz) * Config.Geschenke[tag]
end

-- KAUGUMMIS
-- Platz = so viel Luft passt in die Blase, Preis = Münzen im Laden
Config.Kaugummis = {
	{ Name = "Klassik", Platz = 50, Preis = 0, Farbe = Color3.fromRGB(255, 130, 190) },
	{ Name = "Erdbeere", Platz = 150, Preis = 200, Farbe = Color3.fromRGB(255, 75, 95) },
	{ Name = "Zitrone", Platz = 500, Preis = 900, Farbe = Color3.fromRGB(255, 225, 70) },
	{ Name = "Minze", Platz = 1500, Preis = 4000, Farbe = Color3.fromRGB(110, 235, 180) },
	{ Name = "Blaubeere", Platz = 5000, Preis = 15000, Farbe = Color3.fromRGB(95, 125, 255) },
	{ Name = "Wassermelone", Platz = 15000, Preis = 60000, Farbe = Color3.fromRGB(80, 200, 90) },
	{ Name = "Cola", Platz = 50000, Preis = 225000, Farbe = Color3.fromRGB(135, 75, 50) },
	{ Name = "Lava", Platz = 150000, Preis = 800000, Farbe = Color3.fromRGB(255, 105, 30) },
	{ Name = "Galaxie", Platz = 500000, Preis = 3000000, Farbe = Color3.fromRGB(140, 70, 220) },
	{ Name = "Diamant", Platz = 2000000, Preis = 12000000, Farbe = Color3.fromRGB(150, 240, 255) },
}

-- KLICK-POWER
Config.MaxKlickStufe = 20

-- So viel Luft gibt ein Tipp auf dieser Stufe
function Config.klickKraft(stufe: number): number
	return math.max(stufe, math.floor(1.8 ^ (stufe - 1)))
end

-- So viel kostet es, von dieser Stufe auf die nächste zu kommen
function Config.klickPreis(stufe: number): number
	return math.floor(40 * 2.05 ^ (stufe - 1))
end

-- WELTEN
-- Preis = Münzen zum Freischalten, Ort = wo die Welt auf der Karte liegt
Config.Welten = {
	{ Name = "Bonbon-Land", Preis = 0, Zeichen = "🍬", Farbe = Color3.fromRGB(255, 120, 185), Ort = Vector3.new(0, 0, 0) },
	{ Name = "Dschungel", Preis = 5000, Zeichen = "🌴", Farbe = Color3.fromRGB(65, 185, 90), Ort = Vector3.new(4000, 0, 0) },
	{ Name = "Eis-Welt", Preis = 150000, Zeichen = "⛄", Farbe = Color3.fromRGB(80, 175, 250), Ort = Vector3.new(8000, 0, 0) },
	{ Name = "Galaxie", Preis = 3000000, Zeichen = "🚀", Farbe = Color3.fromRGB(135, 80, 225), Ort = Vector3.new(12000, 0, 0) },
}
-- Diese Stellen sind in jeder Welt gleich (gemessen von der Mitte der Welt)
Config.StartOrt = Vector3.new(0, 4, 76)
Config.ArenaOrt = Vector3.new(0, 0, -45)
Config.PortalOrt = Vector3.new(0, 0, 112)

-- EIER
-- Sie erscheinen überall in der Arena. Man fängt sie mit der Blase.
-- Preis = so viel Luft muss in deiner Blase sein, Chance = Prozent (zusammen immer 100)
Config.EierInDerArena = 8 -- so viele Eier liegen gleichzeitig herum
Config.EiKommtNach = 2.5 -- Sekunden, bis ein neues Ei erscheint
Config.EiPause = 1.5 -- Sekunden zwischen zwei gefangenen Eiern
Config.Eier = {
	{
		Name = "Bonbon-Ei", Welt = 1, Preis = 40, Farbe = Color3.fromRGB(255, 140, 200), Muster = "punkte",
		Tiere = {
			{ Name = "Maus", Chance = 40 },
			{ Name = "Katze", Chance = 30 },
			{ Name = "Hund", Chance = 20 },
			{ Name = "Hase", Chance = 9 },
			{ Name = "Goldhamster", Chance = 1 },
		},
	},
	{
		Name = "Zucker-Ei", Welt = 1, Preis = 200, Farbe = Color3.fromRGB(120, 215, 255), Muster = "streifen",
		Tiere = {
			{ Name = "Ente", Chance = 60 },
			{ Name = "Schwein", Chance = 34 },
			{ Name = "Schaf", Chance = 6 },
		},
	},
	{
		Name = "Lolli-Ei", Welt = 1, Preis = 600, Farbe = Color3.fromRGB(255, 90, 120), Muster = "krone",
		Tiere = {
			{ Name = "Kuh", Chance = 60 },
			{ Name = "Igel", Chance = 34 },
			{ Name = "Zuckerbär", Chance = 6 },
		},
	},
	{
		Name = "Dschungel-Ei", Welt = 2, Preis = 1000, Farbe = Color3.fromRGB(90, 205, 100), Muster = "punkte",
		Tiere = {
			{ Name = "Frosch", Chance = 50 },
			{ Name = "Affe", Chance = 32 },
			{ Name = "Panda", Chance = 15 },
			{ Name = "Tiger", Chance = 3 },
		},
	},
	{
		Name = "Bananen-Ei", Welt = 2, Preis = 3000, Farbe = Color3.fromRGB(255, 220, 70), Muster = "streifen",
		Tiere = {
			{ Name = "Papagei", Chance = 60 },
			{ Name = "Schildkröte", Chance = 34 },
			{ Name = "Löwe", Chance = 6 },
		},
	},
	{
		Name = "Tempel-Ei", Welt = 2, Preis = 9000, Farbe = Color3.fromRGB(220, 150, 70), Muster = "krone",
		Tiere = {
			{ Name = "Krokodil", Chance = 60 },
			{ Name = "Jaguar", Chance = 34 },
			{ Name = "Goldaffe", Chance = 6 },
		},
	},
	{
		Name = "Eis-Ei", Welt = 3, Preis = 20000, Farbe = Color3.fromRGB(135, 215, 255), Muster = "punkte",
		Tiere = {
			{ Name = "Pinguin", Chance = 50 },
			{ Name = "Robbe", Chance = 32 },
			{ Name = "Eisfuchs", Chance = 15 },
			{ Name = "Eisbär", Chance = 3 },
		},
	},
	{
		Name = "Schnee-Ei", Welt = 3, Preis = 50000, Farbe = Color3.fromRGB(235, 245, 255), Muster = "streifen",
		Tiere = {
			{ Name = "Rentier", Chance = 60 },
			{ Name = "Schnee-Eule", Chance = 34 },
			{ Name = "Schneeleopard", Chance = 6 },
		},
	},
	{
		Name = "Kristall-Ei", Welt = 3, Preis = 150000, Farbe = Color3.fromRGB(90, 160, 255), Muster = "krone",
		Tiere = {
			{ Name = "Walross", Chance = 60 },
			{ Name = "Yeti", Chance = 34 },
			{ Name = "Eisdrache", Chance = 6 },
		},
	},
	{
		Name = "Galaxie-Ei", Welt = 4, Preis = 400000, Farbe = Color3.fromRGB(140, 85, 225), Muster = "punkte",
		Tiere = {
			{ Name = "Alien-Katze", Chance = 55 },
			{ Name = "Einhorn", Chance = 32 },
			{ Name = "Phönix", Chance = 12 },
			{ Name = "Drache", Chance = 1 },
		},
	},
	{
		Name = "Stern-Ei", Welt = 4, Preis = 900000, Farbe = Color3.fromRGB(255, 210, 80), Muster = "streifen",
		Tiere = {
			{ Name = "Mondhase", Chance = 60 },
			{ Name = "Robo-Hund", Chance = 34 },
			{ Name = "Sternenfuchs", Chance = 6 },
		},
	},
	{
		Name = "Kosmos-Ei", Welt = 4, Preis = 2500000, Farbe = Color3.fromRGB(60, 40, 120), Muster = "krone",
		Tiere = {
			{ Name = "Weltraum-Hai", Chance = 60 },
			{ Name = "Nebel-Phönix", Chance = 34 },
			{ Name = "Kosmos-Drache", Chance = 6 },
		},
	},
}

-- Welche Eier erscheinen für einen Spieler? Nur die zwei besten, die in seine Blase
-- passen. So verschwinden schlechte Eier, wenn man besser wird.
function Config.passendeEier(welt: number, platz: number)
	local liste = {}
	local billigstes = nil
	for _, ei in Config.Eier do
		if ei.Welt == welt then
			billigstes = billigstes or ei
			if ei.Preis <= platz then
				table.insert(liste, ei)
			end
		end
	end
	while #liste > 2 do
		table.remove(liste, 1)
	end
	if #liste == 0 and billigstes then
		table.insert(liste, billigstes) -- damit man sieht, was man als Nächstes schaffen muss
	end
	return liste
end

-- So dick ist die Blase (in Roblox-Metern). Auch die Fang-Reichweite hängt davon ab.
function Config.blasenGroesse(luft: number, platz: number, stufe: number): number
	if luft <= 0 then
		return 0
	end
	return 0.5 + math.clamp(luft / math.max(platz, 1), 0, 1) * (2 + 0.45 * stufe)
end

-- TIERE
-- Bonus 0.25 heißt: 25 % mehr Luft pro Tipp UND 25 % mehr Platz in der Blase
-- Ohren: "rund", "spitz", "lang", "horn", "hoerner", "geweih" oder "keine"
-- Extra: Besonderheiten, die der Tierbau kennt (Streifen, Schnabel, Krone ...)
local weiss = Color3.fromRGB(250, 250, 250)
local schwarz = Color3.fromRGB(45, 45, 50)
Config.Tiere = {
	["Maus"] = { Bonus = 0.05, Seltenheit = "Normal", Farbe = Color3.fromRGB(175, 175, 185), Farbe2 = Color3.fromRGB(255, 185, 205), Ohren = "rund", Extra = { "schnurrhaare" } },
	["Katze"] = { Bonus = 0.1, Seltenheit = "Normal", Farbe = Color3.fromRGB(245, 165, 80), Farbe2 = weiss, Ohren = "spitz", Extra = { "streifen" } },
	["Hund"] = { Bonus = 0.15, Seltenheit = "Selten", Farbe = Color3.fromRGB(165, 110, 70), Farbe2 = Color3.fromRGB(240, 220, 190), Ohren = "rund" },
	["Hase"] = { Bonus = 0.25, Seltenheit = "Episch", Farbe = weiss, Farbe2 = Color3.fromRGB(255, 170, 200), Ohren = "lang" },
	["Goldhamster"] = { Bonus = 0.5, Seltenheit = "Legendär", Farbe = Color3.fromRGB(255, 200, 40), Farbe2 = Color3.fromRGB(255, 245, 190), Ohren = "rund", Extra = { "krone" }, Leuchtet = true },
	["Frosch"] = { Bonus = 0.2, Seltenheit = "Normal", Farbe = Color3.fromRGB(95, 205, 85), Farbe2 = Color3.fromRGB(215, 245, 170), Ohren = "keine", Extra = { "glubschaugen" } },
	["Affe"] = { Bonus = 0.3, Seltenheit = "Selten", Farbe = Color3.fromRGB(125, 80, 50), Farbe2 = Color3.fromRGB(235, 195, 150), Ohren = "rund" },
	["Panda"] = { Bonus = 0.45, Seltenheit = "Episch", Farbe = weiss, Farbe2 = schwarz, Ohren = "rund", Extra = { "augenflecken" } },
	["Tiger"] = { Bonus = 0.8, Seltenheit = "Legendär", Farbe = Color3.fromRGB(255, 140, 30), Farbe2 = schwarz, Ohren = "spitz", Extra = { "streifen" } },
	["Pinguin"] = { Bonus = 0.5, Seltenheit = "Normal", Farbe = Color3.fromRGB(50, 60, 85), Farbe2 = Color3.fromRGB(255, 175, 50), Ohren = "keine", Extra = { "schnabel", "flossen" } },
	["Robbe"] = { Bonus = 0.75, Seltenheit = "Selten", Farbe = Color3.fromRGB(145, 165, 185), Farbe2 = Color3.fromRGB(225, 235, 245), Ohren = "keine", Extra = { "flossen", "schnurrhaare" } },
	["Eisfuchs"] = { Bonus = 1.1, Seltenheit = "Episch", Farbe = Color3.fromRGB(190, 230, 255), Farbe2 = Color3.fromRGB(90, 160, 230), Ohren = "spitz" },
	["Eisbär"] = { Bonus = 2, Seltenheit = "Legendär", Farbe = Color3.fromRGB(240, 248, 255), Farbe2 = Color3.fromRGB(120, 200, 255), Ohren = "rund", Leuchtet = true },
	["Alien-Katze"] = { Bonus = 1, Seltenheit = "Normal", Farbe = Color3.fromRGB(120, 235, 130), Farbe2 = Color3.fromRGB(170, 90, 230), Ohren = "spitz", Extra = { "antennen" } },
	["Einhorn"] = { Bonus = 1.5, Seltenheit = "Selten", Farbe = weiss, Farbe2 = Color3.fromRGB(255, 125, 210), Ohren = "horn", Extra = { "regenbogen" } },
	["Phönix"] = { Bonus = 2.5, Seltenheit = "Episch", Farbe = Color3.fromRGB(255, 80, 40), Farbe2 = Color3.fromRGB(255, 205, 50), Ohren = "keine", Fluegel = true, Extra = { "schnabel", "kamm" }, Leuchtet = true },
	["Drache"] = { Bonus = 5, Seltenheit = "Legendär", Farbe = Color3.fromRGB(110, 50, 190), Farbe2 = Color3.fromRGB(255, 200, 50), Ohren = "hoerner", Fluegel = true, Extra = { "zacken" }, Leuchtet = true },
	["Ente"] = { Bonus = 0.12, Seltenheit = "Normal", Farbe = Color3.fromRGB(255, 225, 80), Farbe2 = Color3.fromRGB(255, 150, 40), Ohren = "keine", Extra = { "schnabel", "flossen" } },
	["Schwein"] = { Bonus = 0.2, Seltenheit = "Selten", Farbe = Color3.fromRGB(255, 165, 190), Farbe2 = Color3.fromRGB(255, 120, 160), Ohren = "spitz", Extra = { "ruessel" } },
	["Schaf"] = { Bonus = 0.4, Seltenheit = "Episch", Farbe = Color3.fromRGB(252, 250, 245), Farbe2 = Color3.fromRGB(80, 70, 80), Ohren = "rund", Extra = { "wolle" } },
	["Kuh"] = { Bonus = 0.16, Seltenheit = "Normal", Farbe = Color3.fromRGB(250, 250, 250), Farbe2 = Color3.fromRGB(60, 50, 55), Ohren = "hoerner", Extra = { "flecken" } },
	["Igel"] = { Bonus = 0.26, Seltenheit = "Selten", Farbe = Color3.fromRGB(200, 150, 110), Farbe2 = Color3.fromRGB(110, 75, 55), Ohren = "rund", Extra = { "stacheln" } },
	["Zuckerbär"] = { Bonus = 0.55, Seltenheit = "Legendär", Farbe = Color3.fromRGB(255, 120, 190), Farbe2 = Color3.fromRGB(140, 220, 255), Ohren = "rund", Extra = { "krone" }, Leuchtet = true },
	["Papagei"] = { Bonus = 0.28, Seltenheit = "Normal", Farbe = Color3.fromRGB(235, 55, 60), Farbe2 = Color3.fromRGB(60, 150, 240), Ohren = "keine", Extra = { "schnabel", "kamm" }, Fluegel = true },
	["Schildkröte"] = { Bonus = 0.42, Seltenheit = "Selten", Farbe = Color3.fromRGB(120, 205, 110), Farbe2 = Color3.fromRGB(150, 100, 60), Ohren = "keine", Extra = { "panzer" } },
	["Löwe"] = { Bonus = 1, Seltenheit = "Legendär", Farbe = Color3.fromRGB(250, 190, 90), Farbe2 = Color3.fromRGB(190, 95, 40), Ohren = "rund", Extra = { "maehne" } },
	["Krokodil"] = { Bonus = 0.38, Seltenheit = "Normal", Farbe = Color3.fromRGB(80, 160, 80), Farbe2 = Color3.fromRGB(215, 230, 150), Ohren = "keine", Extra = { "zacken", "glubschaugen" } },
	["Jaguar"] = { Bonus = 0.6, Seltenheit = "Selten", Farbe = Color3.fromRGB(245, 180, 80), Farbe2 = Color3.fromRGB(70, 45, 35), Ohren = "rund", Extra = { "flecken", "schnurrhaare" } },
	["Goldaffe"] = { Bonus = 1.5, Seltenheit = "Legendär", Farbe = Color3.fromRGB(255, 205, 60), Farbe2 = Color3.fromRGB(255, 245, 200), Ohren = "rund", Extra = { "krone" }, Leuchtet = true },
	["Rentier"] = { Bonus = 0.65, Seltenheit = "Normal", Farbe = Color3.fromRGB(160, 110, 75), Farbe2 = Color3.fromRGB(240, 220, 195), Ohren = "geweih", Extra = { "rotenase" } },
	["Schnee-Eule"] = { Bonus = 1, Seltenheit = "Selten", Farbe = Color3.fromRGB(245, 248, 255), Farbe2 = Color3.fromRGB(130, 140, 170), Ohren = "spitz", Extra = { "schnabel", "flecken" }, Fluegel = true },
	["Schneeleopard"] = { Bonus = 2.4, Seltenheit = "Legendär", Farbe = Color3.fromRGB(225, 232, 242), Farbe2 = Color3.fromRGB(90, 100, 125), Ohren = "rund", Extra = { "flecken", "schnurrhaare" } },
	["Walross"] = { Bonus = 0.85, Seltenheit = "Normal", Farbe = Color3.fromRGB(165, 120, 105), Farbe2 = Color3.fromRGB(250, 245, 235), Ohren = "keine", Extra = { "stosszaehne", "flossen" } },
	["Yeti"] = { Bonus = 1.3, Seltenheit = "Selten", Farbe = Color3.fromRGB(215, 238, 255), Farbe2 = Color3.fromRGB(95, 150, 215), Ohren = "hoerner", Extra = { "wolle" } },
	["Eisdrache"] = { Bonus = 3.2, Seltenheit = "Legendär", Farbe = Color3.fromRGB(130, 205, 255), Farbe2 = Color3.fromRGB(240, 252, 255), Ohren = "hoerner", Extra = { "zacken" }, Fluegel = true, Leuchtet = true },
	["Mondhase"] = { Bonus = 1.4, Seltenheit = "Normal", Farbe = Color3.fromRGB(205, 205, 235), Farbe2 = Color3.fromRGB(140, 120, 235), Ohren = "lang", Extra = { "antennen" } },
	["Robo-Hund"] = { Bonus = 2.2, Seltenheit = "Selten", Farbe = Color3.fromRGB(165, 178, 198), Farbe2 = Color3.fromRGB(70, 225, 240), Ohren = "spitz", Extra = { "antennen", "metall" } },
	["Sternenfuchs"] = { Bonus = 6.5, Seltenheit = "Legendär", Farbe = Color3.fromRGB(90, 70, 190), Farbe2 = Color3.fromRGB(255, 215, 90), Ohren = "spitz", Extra = { "krone" }, Leuchtet = true },
	["Weltraum-Hai"] = { Bonus = 1.8, Seltenheit = "Normal", Farbe = Color3.fromRGB(75, 105, 170), Farbe2 = Color3.fromRGB(225, 235, 250), Ohren = "keine", Extra = { "finne", "flossen" } },
	["Nebel-Phönix"] = { Bonus = 3, Seltenheit = "Selten", Farbe = Color3.fromRGB(235, 80, 200), Farbe2 = Color3.fromRGB(110, 225, 255), Ohren = "keine", Extra = { "schnabel", "kamm" }, Fluegel = true, Leuchtet = true },
	["Kosmos-Drache"] = { Bonus = 10, Seltenheit = "Legendär", Farbe = Color3.fromRGB(45, 30, 95), Farbe2 = Color3.fromRGB(255, 110, 220), Ohren = "hoerner", Extra = { "zacken", "krone" }, Fluegel = true, Leuchtet = true },
} :: { [string]: {
	Bonus: number, Seltenheit: string, Farbe: Color3, Farbe2: Color3, Ohren: string,
	Extra: { string }?, Fluegel: boolean?, Leuchtet: boolean?,
} }

Config.SeltenheitFarben = {
	["Normal"] = Color3.fromRGB(120, 130, 150),
	["Selten"] = Color3.fromRGB(45, 130, 240),
	["Episch"] = Color3.fromRGB(165, 65, 225),
	["Legendär"] = Color3.fromRGB(235, 140, 0),
} :: { [string]: Color3 }

-- So viel bringt ein Tier (goldene bringen mehr)
function Config.tierBonus(name: string, gold: boolean?): number
	return Config.Tiere[name].Bonus * (if gold then Config.GoldFaktor else 1)
end

-- Macht aus 1500 den Text "1.5K"
function Config.zahl(n: number): string
	n = math.floor(n)
	for _, e in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } } do
		local grenze, buchstabe = e[1] :: number, e[2] :: string
		if n >= grenze then
			local wert = math.floor(n / grenze * 10) / 10
			return (if wert % 1 == 0 then string.format("%d", wert) else string.format("%.1f", wert)) .. buchstabe
		end
	end
	return string.format("%d", n)
end

return Config
