-- CONFIG: Hier stehen alle Zahlen und Namen vom Spiel.
-- Wenn du etwas ändern willst (Preise, Tiere, Chancen), dann hier!

local Config = {}

Config.MaxTippsProSekunde = 15 -- Schutz gegen Auto-Klicker
Config.MaxTiereDabei = 3 -- so viele Tiere laufen gleichzeitig mit
Config.MaxTiereImRucksack = 40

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

-- EIER
-- Preis = so viel Luft muss in deiner Blase sein
-- Chance = Prozent (zusammen immer 100)
Config.Eier = {
	{
		Name = "Bonbon-Ei", Preis = 40, Farbe = Color3.fromRGB(255, 150, 205),
		Tiere = {
			{ Name = "Maus", Chance = 40 },
			{ Name = "Katze", Chance = 30 },
			{ Name = "Hund", Chance = 20 },
			{ Name = "Hase", Chance = 9 },
			{ Name = "Goldhamster", Chance = 1 },
		},
	},
	{
		Name = "Dschungel-Ei", Preis = 1000, Farbe = Color3.fromRGB(90, 205, 100),
		Tiere = {
			{ Name = "Frosch", Chance = 50 },
			{ Name = "Affe", Chance = 32 },
			{ Name = "Panda", Chance = 15 },
			{ Name = "Tiger", Chance = 3 },
		},
	},
	{
		Name = "Eis-Ei", Preis = 20000, Farbe = Color3.fromRGB(135, 215, 255),
		Tiere = {
			{ Name = "Pinguin", Chance = 50 },
			{ Name = "Robbe", Chance = 32 },
			{ Name = "Eisfuchs", Chance = 15 },
			{ Name = "Eisbär", Chance = 3 },
		},
	},
	{
		Name = "Galaxie-Ei", Preis = 400000, Farbe = Color3.fromRGB(140, 85, 225),
		Tiere = {
			{ Name = "Alien-Katze", Chance = 55 },
			{ Name = "Einhorn", Chance = 32 },
			{ Name = "Phönix", Chance = 12 },
			{ Name = "Drache", Chance = 1 },
		},
	},
}

-- TIERE
-- Bonus 0.25 heißt: 25 % mehr Luft pro Tipp UND 25 % mehr Platz in der Blase
-- Ohren: "rund", "spitz", "lang", "horn", "hoerner" oder "keine"
local weiss = Color3.fromRGB(250, 250, 250)
local schwarz = Color3.fromRGB(45, 45, 50)
Config.Tiere = {
	["Maus"] = { Bonus = 0.05, Seltenheit = "Normal", Farbe = Color3.fromRGB(175, 175, 185), Farbe2 = Color3.fromRGB(255, 185, 205), Ohren = "rund" },
	["Katze"] = { Bonus = 0.1, Seltenheit = "Normal", Farbe = Color3.fromRGB(245, 165, 80), Farbe2 = weiss, Ohren = "spitz" },
	["Hund"] = { Bonus = 0.15, Seltenheit = "Selten", Farbe = Color3.fromRGB(165, 110, 70), Farbe2 = Color3.fromRGB(240, 220, 190), Ohren = "rund" },
	["Hase"] = { Bonus = 0.25, Seltenheit = "Episch", Farbe = weiss, Farbe2 = Color3.fromRGB(255, 170, 200), Ohren = "lang" },
	["Goldhamster"] = { Bonus = 0.5, Seltenheit = "Legendär", Farbe = Color3.fromRGB(255, 200, 40), Farbe2 = Color3.fromRGB(255, 245, 190), Ohren = "rund" },
	["Frosch"] = { Bonus = 0.2, Seltenheit = "Normal", Farbe = Color3.fromRGB(95, 205, 85), Farbe2 = Color3.fromRGB(215, 245, 170), Ohren = "keine" },
	["Affe"] = { Bonus = 0.3, Seltenheit = "Selten", Farbe = Color3.fromRGB(125, 80, 50), Farbe2 = Color3.fromRGB(235, 195, 150), Ohren = "rund" },
	["Panda"] = { Bonus = 0.45, Seltenheit = "Episch", Farbe = weiss, Farbe2 = schwarz, Ohren = "rund" },
	["Tiger"] = { Bonus = 0.8, Seltenheit = "Legendär", Farbe = Color3.fromRGB(255, 140, 30), Farbe2 = schwarz, Ohren = "spitz" },
	["Pinguin"] = { Bonus = 0.5, Seltenheit = "Normal", Farbe = Color3.fromRGB(50, 60, 85), Farbe2 = Color3.fromRGB(255, 175, 50), Ohren = "keine" },
	["Robbe"] = { Bonus = 0.75, Seltenheit = "Selten", Farbe = Color3.fromRGB(145, 165, 185), Farbe2 = Color3.fromRGB(225, 235, 245), Ohren = "keine" },
	["Eisfuchs"] = { Bonus = 1.1, Seltenheit = "Episch", Farbe = Color3.fromRGB(190, 230, 255), Farbe2 = Color3.fromRGB(90, 160, 230), Ohren = "spitz" },
	["Eisbär"] = { Bonus = 2, Seltenheit = "Legendär", Farbe = Color3.fromRGB(240, 248, 255), Farbe2 = Color3.fromRGB(120, 200, 255), Ohren = "rund" },
	["Alien-Katze"] = { Bonus = 1, Seltenheit = "Normal", Farbe = Color3.fromRGB(120, 235, 130), Farbe2 = Color3.fromRGB(170, 90, 230), Ohren = "spitz" },
	["Einhorn"] = { Bonus = 1.5, Seltenheit = "Selten", Farbe = weiss, Farbe2 = Color3.fromRGB(255, 125, 210), Ohren = "horn" },
	["Phönix"] = { Bonus = 2.5, Seltenheit = "Episch", Farbe = Color3.fromRGB(255, 80, 40), Farbe2 = Color3.fromRGB(255, 205, 50), Ohren = "keine", Fluegel = true },
	["Drache"] = { Bonus = 5, Seltenheit = "Legendär", Farbe = Color3.fromRGB(110, 50, 190), Farbe2 = Color3.fromRGB(255, 200, 50), Ohren = "hoerner", Fluegel = true },
} :: { [string]: { Bonus: number, Seltenheit: string, Farbe: Color3, Farbe2: Color3, Ohren: string, Fluegel: boolean? } }

Config.SeltenheitFarben = {
	["Normal"] = Color3.fromRGB(120, 130, 150),
	["Selten"] = Color3.fromRGB(45, 130, 240),
	["Episch"] = Color3.fromRGB(165, 65, 225),
	["Legendär"] = Color3.fromRGB(235, 140, 0),
}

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
