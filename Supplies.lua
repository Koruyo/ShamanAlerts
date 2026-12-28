-- ShamanAlerts: Vorräte
--
-- Warnt mit großem Text und eigenem Klang, wenn etwas zur Neige geht, das man
-- beim Händler oder aus der Bank mitnehmen sollte: Wasser, Ankh, Tränke, Essen,
-- Verbände, Totems, Ruhestein; dazu Reparieren und volle Taschen.
--
-- Getränke, Tränke und Essen kennt das Addon für jeden Levelbereich selbst.
-- Gezählt wird, was zur Stufe passt: alles ab der Stufe, ab der es die
-- aktuelle Sorte beim Händler gibt. Mit Stufe 47 zählt also Trichterwindentau
-- (ab 45), aber nicht mehr Mondbeerensaft (ab 35).
--
-- Voreingestellt warnt das Addon nur außerhalb des Kampfes und nie in Dungeons,
-- Schlachtzügen, Schlachtfeldern oder Arenen. Beides lässt sich je Vorrat ändern.

local ADDON_NAME, ns = ...
local L = ns.L

local Supplies = {}
ns.Supplies = Supplies

local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"

-------------------------------------------------------------------------------
-- Was gezählt wird: { Item-ID, benötigte Stufe }
-------------------------------------------------------------------------------

-- Getränke und Speisen, die Mana wiederherstellen
local DRINKS = {
	{ 159, 1 }, { 5350, 1 }, { 3448, 1 }, -- Erfrischendes Quellwasser, Herbeigezaubertes Wasser, Sengginwurzel
	{ 19997, 1 }, { 20388, 1 }, { 20389, 1 }, { 20390, 1 }, { 21241, 1 }, { 21537, 1 }, -- Festtags-Leckereien (Prozent je Sekunde)
	{ 1401, 4 }, -- Grünteeblatt
	{ 1179, 5 }, { 2288, 5 }, { 2682, 5 }, { 17404, 5 }, -- Eiskalte Milch, Herbeigezaubertes frisches Wasser, Gekochte Krebsschere, Bohnengebräu
	{ 21072, 10 }, -- Geräucherter Weisenfisch
	{ 1205, 15 }, { 2136, 15 }, { 9451, 15 }, { 19299, 15 }, -- Melonensaft, Herbeigezaubertes geläutertes Wasser, Blubberwasser, Prickelndes Marktgetränk
	{ 1708, 25 }, { 3772, 25 }, { 4791, 25 }, { 10841, 25 }, { 17405, 25 }, -- Süßer Nektar, Herbeigezaubertes Quellwasser, Verzaubertes Wasser, Golddorntee, Grüner Gartentee
	{ 21217, 30 }, -- Weisenfisch Supreme
	{ 1645, 35 }, { 8077, 35 }, { 19300, 35 }, -- Mondbeerensaft, Herbeigezaubertes Mineralwasser, Winterspring-Flaschenwasser
	{ 21215, 40 }, -- Graccus hausgemachte Früchtepastete
	{ 8766, 45 }, { 8078, 45 }, { 23161, 45 }, { 13724, 45 }, { 13813, 45 }, -- Trichterwindentau, Herbeigezaubertes Sprudelwasser, Frisch gepresste Limonade, Angereicherter Manakeks, Gesegneter Sonnenfruchtsaft
	{ 221444, 50 }, -- Dschungeldurian (Season of Discovery)
	{ 19301, 51 }, -- Alterac Manakeks
	{ 8079, 55 }, { 19318, 55 }, { 20031, 55 }, -- Herbeigezaubertes Kristallwasser, Abgefülltes Alteracquellwasser, Essenzmango
	{ 227813, 55 }, { 231778, 55 }, -- Trinkbares Weihwasser von Stratholme, Bergquellwasser (Season of Discovery)
	-- Nicht gezählt: Rationen der Schlachtfelder (wirken nur dort) und Hyjalnektar (in Classic nicht erhältlich).
}

-- Heiltränke
local HEALING = {
	{ 118, 1 }, -- Schwacher Heiltrank
	{ 858, 3 }, { 247239, 3 }, -- Geringer Heiltrank, Geringer verfärbter Heiltrank
	{ 2456, 5 }, { 4596, 5 }, -- Schwacher Verjüngungstrank, Schwacher verfärbter Heiltrank
	{ 929, 12 }, { 247240, 12 }, -- Heiltrank, Verfärbter Heiltrank
	{ 1710, 21 }, { 247241, 21 }, -- Großer Heiltrank, Großer verfärbter Heiltrank
	{ 3928, 35 }, { 9144, 35 }, { 18839, 35 }, { 247242, 35 }, -- Überragender Heiltrank, Wildrankentrank, Gefechtsheiltrank, Überragender verfärbter Heiltrank
	{ 11951, 45 }, { 11952, 45 }, { 13446, 45 }, -- Peitscherwurzelknollen, Nachtdrachenodem, Erheblicher Heiltrank
	{ 18253, 50 }, -- Erheblicher Verjüngungstrank
	-- Die verfärbten Heiltränke von WoW Forever (Alchemie) zählen mit; der erhebliche verlangt Stufe 60.
	{ 241650, 60 }, -- Erheblicher verfärbter Heiltrank
	-- Nicht gezählt: Heilgebräue der Schlachtfelder (wirken nur dort).
}

-- Manatränke
local MANA = {
	{ 2455, 5 }, { 2456, 5 }, -- Schwacher Manatrank, Schwacher Verjüngungstrank
	{ 3385, 14 }, -- Geringer Manatrank
	{ 3827, 22 }, -- Manatrank
	{ 6149, 31 }, -- Großer Manatrank
	{ 9144, 35 }, -- Wildrankentrank
	{ 13443, 41 }, { 18841, 41 }, -- Überragender Manatrank, Gefechtsmanatrank
	{ 11952, 45 }, -- Nachtdrachenodem
	{ 13444, 49 }, -- Erheblicher Manatrank
	{ 18253, 50 }, -- Erheblicher Verjüngungstrank
	-- Nicht gezählt: Managebräue der Schlachtfelder (wirken nur dort).
}

-- Essen, das Leben wiederherstellt: Händler, Magier, Feste und einfache Kochrezepte
local FOOD = {
	{ 117, 1 }, { 787, 1 }, { 2070, 1 }, { 2679, 1 }, { 2681, 1 }, { 3448, 1 }, { 4536, 1 }, { 4540, 1 }, { 4604, 1 }, { 5349, 1 }, { 6290, 1 }, { 16166, 1 }, { 19223, 1 }, -- Zähes Stockfleisch, Glitschhautmakrele, Darnassischer Blauschimmelkäse, Verkohltes Wolfsfleisch, Geröstetes Eberfleisch, Sengginwurzel, Glänzender roter Apfel, Zäher Brocken Brot, Waldpilzkappe, Herbeigezauberter Muffin, Glänzender Kleinfisch, Bohnensuppe, Dunkelmond-Zipferl
	{ 414, 5 }, { 733, 5 }, { 1113, 5 }, { 2287, 5 }, { 2682, 5 }, { 4537, 5 }, { 4541, 5 }, { 4592, 5 }, { 4605, 5 }, { 5095, 5 }, { 6316, 5 }, { 6890, 5 }, { 16167, 5 }, { 17119, 5 }, { 17406, 5 }, { 19304, 5 }, -- Pikanter Dalarankäse, Westfall-Eintopf, Herbeigezaubertes Brot, Fleischschenkel, Gekochte Krebsschere, Tel'Abim-Banane, Frisch gebackenes Brot, Langzahniger Matschschnapper, Rotgetupfter Pilz, Regenbogenflossenthunfisch, Lochfrenzy Supreme, Geräuchertes Bärenfleisch, Versifarben-Leckerei, Untergrundratten-Kebab, Festtagskäserad, Gewürztes Rinderstockfleisch
	{ 2685, 10 }, { 5478, 10 }, { 5526, 10 }, -- Saftige Schweinerippchen, Grubenratteneintopf, Muschelsuppe
	{ 422, 15 }, { 1114, 15 }, { 3770, 15 }, { 4538, 15 }, { 4542, 15 }, { 4593, 15 }, { 4606, 15 }, { 7228, 15 }, { 16170, 15 }, { 19305, 15 }, -- Zwergenmild, Herbeigezaubertes Roggenbrot, Hammelkoteletts, Schnappranken-Wassermelone, Saftiges Maisbrot, Stoppelfühlerwels, Schwammerl, Skippis Eiscreme, Gedünsteter Mandu, Gepökelter Kodofuß
	{ 1487, 25 }, { 1707, 25 }, { 3771, 25 }, { 4539, 25 }, { 4544, 25 }, { 4594, 25 }, { 4607, 25 }, { 8364, 25 }, { 16169, 25 }, { 17407, 25 }, { 18632, 25 }, { 19224, 25 }, -- Herbeigezauberter Pumpernickel, Brie aus Stormwind, Wildschweinschenkel, Goldrindenapfel, Gewürzbrot aus Mulgore, Steinschuppenkabeljau, Köstlicher Höhlenschimmel, Mithrilkopfforelle, Wilder Reiskuchen, Graccus hausgemachte Fleischpastete, Moonbrook Tumult-Toffee, Würzige Hähnchenschlegel
	{ 3927, 35 }, { 4599, 35 }, { 4601, 35 }, { 4602, 35 }, { 4608, 35 }, { 6887, 35 }, { 8075, 35 }, { 13930, 35 }, { 16168, 35 }, { 16766, 35 }, { 17408, 35 }, { 18635, 35 }, { 19306, 35 }, { 21030, 35 }, { 21552, 35 }, -- Feiner alter Cheddar, Räucherschinkensteak, Weiches Bananenbrot, Monderntekürbis, Roher schwarzer Trüffel, Tüpfelgelbschwanz, Herbeigezauberter Sauerteig, Rotkiemenfilet, Himmlischer Pfirsich, Undermine-Muschelsuppe, Brachländer Würstchen, Bellaras Nussriegel, Knusperfrosch, Darnassischer Kimchikuchen, Streifengelbschwanz
	{ 8076, 45 }, { 8932, 45 }, { 8948, 45 }, { 8950, 45 }, { 8952, 45 }, { 8953, 45 }, { 8957, 45 }, { 11444, 45 }, { 13724, 45 }, { 13933, 45 }, { 13935, 45 }, { 19225, 45 }, { 21031, 45 }, { 21033, 45 }, { 22324, 45 }, { 23160, 45 }, -- Herbeigezaubertes Milchbrötchen, Alteraclochkäse, Getrockneter Königsboletus, Hausgemachter Kirschkuchen, Geröstete Wachtel, Frittierte Kochbanane, Rückenflossenheilbutt, Fleisch aus dem 'Grimmigen Säufer', Angereicherter Manakeks, Hummereintopf, Gebackener Lachs, Frittierter Schokoriegel, Weißkohlkimchi, Rettichkimchi, Winterkimchi, Freundschaftsbrot
	{ 19301, 51 }, -- Alterac Manakeks
	{ 20031, 55 }, { 22895, 55 }, -- Essenzmango, Herbeigezauberte Zimtschnecke
	-- Nicht gezählt: Essen, das vor allem einen Buff gibt, und Rationen der Schlachtfelder.
}

-- Verbände: ohne Stufe, jeder zählt
local BANDAGES = {
	{ 1251, 1 }, { 2581, 1 }, { 3530, 1 }, { 3531, 1 }, { 6450, 1 }, { 6451, 1 }, { 8544, 1 }, { 8545, 1 }, { 14529, 1 }, { 14530, 1 },
}

-- Ab welcher Stufe es die nächste Sorte beim Händler gibt
local LADDER = {
	water = { 1, 5, 15, 25, 35, 45 },
	healing = { 1, 3, 12, 21, 35, 45 },
	mana = { 5, 14, 22, 31, 41, 49 },
	food = { 1, 5, 15, 25, 35, 45 },
}

local ANKH = 17030
local REINCARNATION_LEVEL = 30 -- ab hier lernen Schamanen die Wiedergeburt
local HEARTHSTONE = 6948

-- Totem-Gegenstände: Ohne sie lassen sich die Totems ihres Elements nicht
-- stellen. Gebraucht wird einer, sobald ein Totem des Elements bekannt ist.
local TOTEMS = {
	{ item = 5175, name = L["Earth"], level = 4, spells = { 8071, 2484, 8075, 5730, 8143 } },
	{ item = 5176, name = L["Fire"], level = 10, spells = { 3599, 1535, 8190, 8181, 8227 } },
	{ item = 5177, name = L["Water"], level = 20, spells = { 5394, 5675, 8166, 8170, 8184 } },
	{ item = 5178, name = L["Air"], level = 30, spells = { 8177, 8512, 8835, 10595, 15107, 6495, 25908 } },
}

-------------------------------------------------------------------------------
-- Abfragen beim Spiel
-------------------------------------------------------------------------------

-- Raid-Verbrauchsgüter: was die Sim (wowsims Forever, Stand 12/2026) je Klasse und Spezialisierung einnimmt:
-- Fläschchen, Essen, Elixiere, Juju und Ähnliches, Tränke, Runen, Sprengstoff. Öle und Wetzsteine zählt der Waffenvorrat.
local RAID_LISTS = {
	SHAMAN = {
		elemental = { 13512, 13935, 250343, 6373, 13454, 250338, 250341, 250335, 8423, 13444, 250937, 12662 },
		enhancement = { 13512, 250067, 250341, 250343, 13454, 9264, 13452, 9088, 250329, 6373, 10646, 12217, 12460, 8410, 12451, 13444, 12662, 260814 },
		restoration = { 13511, 249870, 250333, 250337, 250341, 250329, 13444, 12662 },
	},
}
-- Buffs von Essen (Zauber-IDs der Auren, aus den Spieldaten von WoW Forever 1.60.1). Rum,
-- Grog und Drachenodemchili zählen nicht: Sie wirken neben dem Essen.
local WELL_FED_SPELL = 19705
local FOOD_BUFFS = {}
for _, id in ipairs({
	-- WoW Forever: ein gemeinsamer Buff "Satt" je Wert, für alle Essen mit diesem Wert
	1248422, 1248420, 1248406, 1248421, 1249519, 1249520, 1249523, 1319310, 1249927, 1249926,
	-- ältere und Feiertagsessen mit eigenem Buff
	19705, 19710, 25661, 18191, 18125, 18141, 23697, 29332, 27723, 29333, 27721, 29334, 27722, 29335, 27720,
}) do FOOD_BUFFS[id] = true end

-- englische Namen, falls das Spiel den Gegenstand noch nicht kennt
local RAID_NAMES = {
	[6373] = "Elixir of Fire Power", [8410] = "R.O.I.D.S.", [8423] = "Cerebral Cortex Compound",
	[9088] = "Gift of Arthas", [9264] = "Elixir of Shadow Power", [10646] = "Goblin Sapper Charge",
	[12217] = "Dragonbreath Chili", [12451] = "Juju Power", [12460] = "Juju Might",
	[12662] = "Demonic Rune", [13444] = "Major Mana Potion", [13452] = "Elixir of the Mongoose",
	[13454] = "Greater Arcane Elixir", [13511] = "Flask of Distilled Wisdom", [13512] = "Flask of Supreme Power",
	[13935] = "Baked Salmon", [249870] = "Sage's Tea", [250067] = "Bat Hachee",
	[250329] = "Elixir of the Phalanx", [250333] = "Greater Cleric's Elixir", [250335] = "Elixir of Greater Fortitude",
	[250337] = "Elixir of the Owl", [250338] = "Elixir of Sages", [250341] = "Greater Mageblood Elixir",
	[250343] = "Elixir of Nature Power", [260814] = "SAF-T Clever Dynamite",
	[13510] = "Flask of the Titans", [13513] = "Flask of Chromatic Resistance", [274273] = "Flask of Natural Accuracy",
	[274274] = "Flask of Natural Aggression", [274275] = "Flask of Natural Precision", [274276] = "Flask of Natural Swiftness",
	[12450] = "Juju Flurry", [250951] = "Caustic Smog Potion", [250954] = "Potion of Elemental Purging",
	[250955] = "Potion of Beast Slaying", [282011] = "Restored Healing Potion", [282013] = "Restored Mana Potion",
	[250351] = "Elixir of the Grizzly", [250348] = "Elixir of the Whale", [9206] = "Elixir of Greater Strength",
	[9187] = "Elixir of Greater Agility", [250350] = "Elixir of Ferocity", [250328] = "Elixir of Cunning",
	[13453] = "Elixir of Brute Force", [12820] = "Winterfall Firewater", [246948] = "Distilled Firewater",
	[21546] = "Elixir of Holy Power", [17708] = "Elixir of Frost Power", [13445] = "Elixir of Greater Defense",
	[20004] = "Major Troll's Blood Elixir", [250336] = "Elixir of Wicked Regeneration", [20007] = "Mageblood Elixir",
	[13447] = "Elixir of the Sages", [9179] = "Elixir of Greater Intellect", [250347] = "Elixir of Greater Spirit",
	[5206] = "Bogling Root", [20079] = "Spirit of Zanza", [8411] = "Lung Juice Cocktail", [8412] = "Ground Scorpok Assay",
	[8424] = "Gizzard Gum", [18269] = "Gordok Green Grog", [21151] = "Rumsey Rum Black Label",
	[20452] = "Smoked Desert Dumplings", [250070] = "Bear Bruscitti", [250071] = "Steaming Stag Steak",
	[250069] = "Flank au Poivre", [250072] = "Swiftstrike Steak", [13934] = "Mightfish Steak", [13933] = "Lobster Stew",
	[250066] = "Soaring Pamplona", [250075] = "Prehistoric Pulled Raptor", [249876] = "Wicked Smoothie",
	[250068] = "Savory Turtle Stew", [250081] = "Clam Linguine", [21023] = "Dirge's Kickin' Chimaerok Chops",
	[13446] = "Major Healing Potion", [18253] = "Major Rejuvenation Potion", [13442] = "Mighty Rage Potion",
	[13455] = "Greater Stoneshield Potion", [13456] = "Greater Frost Protection Potion", [13457] = "Greater Fire Protection Potion",
	[13458] = "Greater Nature Protection Potion", [13459] = "Greater Shadow Protection Potion", [13460] = "Greater Holy Protection Potion",
	[13461] = "Greater Arcane Protection Potion", [9224] = "Potion of Demon Slaying", [250937] = "Major Spellblasting Potion",
	[250943] = "Major Frenzy Potion", [250949] = "Major Mender's Potion", [20520] = "Dark Rune", [15993] = "Thorium Grenade",
	[16005] = "Dark Iron Bomb", [18641] = "Dense Dynamite", [18588] = "Ez-Thro Dynamite II", [260817] = "EZ-Thro Dark Bomb",
	[260816] = "EZ-Thro Thorium Grenade", [260805] = "SAF-T Bomb", [260809] = "Tru-Trigger Frag Bomb",
	[284868] = "Holy Hand Grenade of Alterac",
}
-- Weitere Verbrauchsgüter aus der Datenbank der Sim (wowsims Forever, Stand 12/2026), je
-- nach Rolle zur Wahl. Ab Werk zählen sie nicht; wer sie mitnehmen will, hakt sie an.
-- Rollen: P körperlicher Schaden, C Zauberschaden, H Heilung, T Tank. "only": nur diese Klassen.
local RAID_EXTRA = {
	-- Fläschchen
	{ 13510, "T" }, { 13511, "H" }, { 13512, "C" }, { 13513, "PCHT" },
	-- Fläschchen der Natur: Treffer, Krit und Tempo gelten für Nahkampf, Fernkampf und Zauber gleich
	{ 274273, "PC" }, { 274274, "PCH" }, { 274275, "PT" }, { 274276, "PCH" },
	-- Elixiere mit 2 % kritischem Treffer (nur eines wirkt)
	{ 13452, "P" }, { 250351, "P" }, { 250337, "CH" }, { 250338, "CH" }, { 250348, "CH" },
	-- Kampfelixiere
	{ 9206, "P" }, { 9187, "P" }, { 250350, "P" }, { 250328, "P" }, { 13453, "PT" }, { 12820, "P" }, { 246948, "P" },
	{ 13454, "C" }, { 9264, "C", only = "PRIEST,WARLOCK,SHAMAN" }, { 21546, "C", only = "PALADIN,PRIEST" },
	{ 250343, "C", only = "SHAMAN,DRUID" }, { 6373, "C", only = "SHAMAN,MAGE,WARLOCK" }, { 17708, "C", only = "MAGE,SHAMAN" },
	{ 250333, "H" },
	-- Wächterelixiere
	{ 250329, "PT" }, { 250335, "PCHT" }, { 13445, "T" }, { 20004, "PT" }, { 250336, "CH" }, { 20007, "CH" },
	{ 250341, "CH" }, { 13447, "CH" }, { 9179, "CH" }, { 250347, "H" }, { 9088, "PT" },
	-- Juju, Zanza, Rum und Ähnliches
	{ 12451, "P" }, { 12460, "P" }, { 12450, "P" }, { 5206, "P" }, { 20079, "PCHT" }, { 8410, "P" }, { 8411, "T" }, { 8412, "P" },
	{ 8423, "CH" }, { 8424, "H" }, { 18269, "PCHT" }, { 21151, "PCHT" }, -- Rum wirkt neben allem anderen: für jede Rolle zur Wahl
	-- Essen
	{ 20452, "P" }, { 250070, "P" }, { 250071, "P" }, { 250069, "P" }, { 250072, "P" }, { 13934, "P" },
	{ 13933, "C" }, { 13935, "C" }, { 250066, "CH" }, { 250067, "CH" }, { 250075, "CH" }, { 249870, "H" }, { 249876, "H" },
	{ 250068, "T" }, { 250081, "T" }, { 21023, "T" }, { 12217, "PT" },
	-- Tränke
	{ 13444, "CH" }, { 13446, "PCHT" }, { 18253, "PCHT" }, { 13442, "PT", only = "WARRIOR,DRUID" }, { 13455, "T" },
	{ 13456, "PCHT" }, { 13457, "PCHT" }, { 13458, "PCHT" }, { 13459, "PCHT" }, { 13460, "PCHT" }, { 13461, "PCHT" },
	{ 9224, "P" }, { 250955, "P" }, { 250954, "C" }, { 250937, "C" }, { 250943, "P" }, { 250949, "H" }, { 250951, "PC" },
	{ 282011, "PCHT" }, { 282013, "CH" },
	-- Runen
	{ 12662, "CH" }, { 20520, "CH" },
	-- Sprengstoff
	{ 10646, "P" }, { 15993, "P" }, { 16005, "P" }, { 18641, "P" }, { 18588, "P" }, { 260814, "P" }, { 260817, "P" },
	{ 260816, "P" }, { 260805, "P" }, { 260809, "P" }, { 284868, "P" },
}
-- Die Rollen je Klasse und Spezialisierung ("all": Klassen ohne Unterschied)
local RAID_ROLES = {
	SHAMAN = { elemental = "C", enhancement = "PC", restoration = "H" },
	WARRIOR = { arms = "P", fury = "P", protection = "PT" },
	PALADIN = { holy = "H", protection = "TC", retribution = "PC" },
	HUNTER = { all = "P" }, ROGUE = { all = "P" }, MAGE = { all = "C" }, WARLOCK = { all = "C" },
	PRIEST = { discipline = "H", holy = "H", shadow = "C" },
	DRUID = { balance = "C", feral = "PT", restoration = "H" },
}


local function plainNumber(value)
	if type(value) ~= "number" then return nil end
	if issecretvalue and issecretvalue(value) then return nil end
	return value
end

local function itemCount(id)
	local lookup = (C_Item and C_Item.GetItemCount) or GetItemCount
	if not lookup then return 0 end
	local ok, count = pcall(lookup, id)
	return ok and plainNumber(count) or 0
end

-- Die Stufe steht beim Laden noch nicht fest (0) und ist im Kampf womöglich
-- nicht lesbar: dann gilt die zuletzt gelesene.
local knownLevel
local function playerLevel()
	local level = plainNumber(UnitLevel and UnitLevel("player"))
	if level and level > 0 then knownLevel = level end
	return knownLevel or 1
end

local function knowsSpell(id)
	if type(IsPlayerSpell) ~= "function" then return nil end
	local ok, known = pcall(IsPlayerSpell, id)
	if not ok or type(known) ~= "boolean" then return nil end
	return known
end

-- Ab welcher Stufe zählt, was im Gepäck ist? nil: Für diese Stufe gibt es noch nichts.
local function ladderFloor(ladder, level)
	local floor
	for _, step in ipairs(ladder) do
		if step <= level then floor = step end
	end
	return floor
end
Supplies.ladderFloor = ladderFloor

-- Für die Totem-Leiste: der stärkste Heil- oder Manatrank im Gepäck, den der
-- Charakter auf seiner Stufe schon nutzen kann, und wie viele er davon hat.
function Supplies.BestPotion(which)
	local level = playerLevel()
	local best, bestLevel, count
	for _, entry in ipairs(which == "mana" and MANA or HEALING) do
		if entry[2] <= level then
			local have = itemCount(entry[1])
			if have > 0 and (not best or entry[2] >= bestLevel) then best, bestLevel, count = entry[1], entry[2], have end
		end
	end
	return best, count
end
Supplies.itemCount = itemCount

-- Wie viel von der Liste passt zur Stufe? Dazu, wie viel von einer
-- schwächeren, älteren Sorte im Gepäck ist, die man auch noch nutzen kann.
local function countFor(list, ladder, level)
	local floor = 1
	if ladder then
		floor = ladderFloor(ladder, level)
		if not floor then return nil end
	end
	local total, older = 0, 0
	for _, entry in ipairs(list) do
		if entry[2] <= level then
			if entry[2] >= floor then
				total = total + itemCount(entry[1])
			else
				older = older + itemCount(entry[1])
			end
		end
	end
	return total, nil, older
end

-- Waffenvorrat: was auf die angelegte Waffe gehört. Verstärkung nimmt Steine,
-- Wetzsteine für Klingen (Axt, Schwert, Dolch, Stangenwaffe), Gewichtssteine für
-- stumpfe Waffen (Streitkolben, Stab, Faustwaffe). Elementar nimmt Zauberöl,
-- Wiederherstellung Manaöl. Der Elementarwetzstein passt auf jede Nahkampfwaffe.
local WEAPON_SUPPLIES = {
	sharp = {
		label = L["Sharpening stones"], text = L["Buy sharpening stones!"], apply = L["Apply a sharpening stone!"], icon = 12404, art = "sharp",
		ladder = { 1, 15, 25, 35, 45 },
		items = { { 2862, 1 }, { 2863, 15 }, { 2871, 25 }, { 7964, 35 }, { 12404, 45 }, { 18262, 45 } },
	},
	blunt = {
		label = L["Weightstones"], text = L["Buy weightstones!"], apply = L["Apply a weightstone!"], icon = 12643, art = "blunt",
		ladder = { 1, 15, 25, 35, 45 },
		items = { { 3239, 1 }, { 3240, 15 }, { 3241, 25 }, { 7965, 35 }, { 12643, 45 }, { 18262, 45 } },
	},
	wizard = {
		label = L["Wizard oil"], text = L["Buy wizard oil!"], apply = L["Apply wizard oil!"], icon = 20749, art = "wizardoil",
		ladder = { 5, 15, 30, 45 },
		items = { { 20744, 5 }, { 20746, 15 }, { 20750, 30 }, { 20749, 45 } },
	},
	mana = {
		label = L["Mana oil"], text = L["Buy mana oil!"], apply = L["Apply mana oil!"], icon = 20748, art = "manaoil",
		ladder = { 20, 30, 45 },
		items = { { 20745, 20 }, { 20747, 30 }, { 20748, 45 } },
	},
	-- Schattenöl: von Alchemisten, passt auf jede Waffe. Ein eigenes Bild gibt es
	-- noch nicht, die Warnung zeigt das Symbol des Gegenstands (art = false).
	shadow = {
		label = L["Shadow oil"], text = L["Buy shadow oil!"], apply = L["Apply shadow oil!"], icon = 3824, art = false,
		items = { { 3824, 1 } },
	},
}
Supplies.WEAPON_SUPPLIES = WEAPON_SUPPLIES
-- Reihenfolge der Sorten in der Auswahl des Waffenvorrats
Supplies.WEAPON_ORDER = { "sharp", "blunt", "wizard", "mana", "shadow" }

-- Unterklassen der Waffen (Enum.ItemWeaponSubclass)
local BLADES = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [15] = true }
local BLUNT = { [4] = true, [5] = true, [10] = true, [13] = true }

-- Was gehört auf die Waffe in diesem Platz? nil: keine passende Waffe.
local function weaponSupply(invSlot)
	local link = GetInventoryItemLink and GetInventoryItemLink("player", invSlot)
	if not link or (issecretvalue and issecretvalue(link)) then return nil end
	local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if not instant then return nil end
	local ok, _, _, _, _, _, classID, subclassID = pcall(instant, link)
	if not ok or classID ~= 2 then return nil end
	local melee = BLADES[subclassID] and "sharp" or BLUNT[subclassID] and "blunt"
	if not melee then return nil end
	local spec = ns.currentSpec and ns.currentSpec()
	if spec == "elemental" then return invSlot == 16 and "wizard" or nil end
	if spec == "restoration" then return invSlot == 16 and "mana" or nil end
	return melee
end
Supplies.weaponSupply = weaponSupply

-- Was auf die angelegten Waffen gehört: zuerst die Haupthand, sonst die Nebenhand.
-- Daraus kommen Text, Name und Bild der Warnungen zu den Waffensteinen.
local function equippedFamily(buying)
	for _, slot in ipairs({ 16, 17 }) do
		local family = WEAPON_SUPPLIES[weaponSupply(slot) or ""]
		if family then
			return { text = buying and family.text or family.apply, icon = family.icon, art = family.art, label = family.label }
		end
	end
	return nil
end

-- Die erste von Hand gewählte Sorte des Waffenvorrats (nil: keine Wahl). Sie gibt
-- Text und Bild vor, auch für die Warnung zum fehlenden Waffenbuff.
local function chosenFamily(buying)
	for _, key in ipairs(Supplies.WEAPON_ORDER) do
		local family = Supplies.StockWanted and Supplies.StockWanted(key) and WEAPON_SUPPLIES[key]
		if family then return { text = buying and family.text or family.apply, icon = family.icon, art = family.art, label = family.label } end
	end
	return nil
end

-- Waffenbuff-Vorrat ohne eigene Wahl: Je angelegter Waffe zählt die Sorte, die auf sie gehört (Wetzstein,
-- Gewichtsstein, Zauberöl, Manaöl), und dazu das Schattenöl, das auf jede Waffe passt. Wer mehr Schattenöl
-- dabeihat als von der passenden Sorte, nutzt offenbar das: Dann zählt es und gibt der Warnung den Namen.
-- Bei zwei Waffen verschiedener Art gilt die knappere. nil: Auf keine angelegte Waffe gehört etwas.
local function carriedFamily(level)
	local shadow = WEAPON_SUPPLIES.shadow
	local shadowTotal, _, shadowOlder = countFor(shadow.items, shadow.ladder, level)
	local shadowHave = (shadowTotal or 0) + (shadowOlder or 0)
	local worst, seen
	for _, slot in ipairs({ 16, 17 }) do
		local key = weaponSupply(slot)
		local family = WEAPON_SUPPLIES[key or ""]
		if family and key ~= seen then
			seen = seen or key
			local total, _, older = countFor(family.items, family.ladder, level)
			local entry = { total = total or 0, older = older, family = family }
			entry.have = entry.total + (older or 0)
			if shadowHave > entry.have then
				entry.total, entry.older, entry.family, entry.have = shadowTotal or 0, shadowOlder, shadow, shadowHave
			end
			if not worst or entry.have < worst.have then worst = entry end
		end
	end
	return worst
end

-- Die niedrigste Haltbarkeit der angelegten Ausrüstung in Prozent
-- Die Gegenstände der Sim-Liste für die gespielte Klasse und Spezialisierung. Für eine andere Klasse
-- (das Optionsfenster zeigt sie auf Wunsch) oder ohne erkannte Spezialisierung: alles, was die Klasse in
-- irgendeiner Spezialisierung einnimmt.
function Supplies.RaidPresets(class, wantedSpec)
	local own = "SHAMAN"
	local lists = RAID_LISTS[class or own or ""]
	if not lists then return {} end
	if lists.all then return lists.all end
	local spec = wantedSpec or ((class == nil or class == own) and ns.currentSpec and ns.currentSpec() or nil)
	if spec and lists[spec] then return lists[spec] end
	local keys, seen, union = {}, {}, {}
	for key in pairs(lists) do keys[#keys + 1] = key end
	table.sort(keys)
	for _, key in ipairs(keys) do
		for _, id in ipairs(lists[key]) do
			if not seen[id] then seen[id] = true; union[#union + 1] = id end
		end
	end
	return union
end

-- Die Rollen der gespielten (oder einer anderen) Klasse: die der Spezialisierung,
-- ohne erkannte Spezialisierung alle, die die Klasse haben kann.
local function raidRoles(class, wantedSpec)
	local own = "SHAMAN"
	local roles = RAID_ROLES[class or own or ""]
	if not roles then return "" end
	if roles.all then return roles.all end
	local spec = wantedSpec or ((class == nil or class == own) and ns.currentSpec and ns.currentSpec() or nil)
	if spec and roles[spec] then return roles[spec] end
	local union = ""
	for _, letters in pairs(roles) do union = union .. letters end
	return union
end

-- Die weiteren Verbrauchsgüter, die zur Rolle passen, ohne die Vorschläge der Sim
function Supplies.RaidExtras(class, spec)
	local own = "SHAMAN"
	local who = class or own or ""
	local roles, preset, list = raidRoles(class, spec), {}, {}
	local presets = Supplies.RaidPresets(class, spec)
	if #presets == 0 then return list end -- eine Klasse ohne Liste hat auch keine weiteren
	for _, id in ipairs(presets) do preset[id] = true end
	for _, entry in ipairs(RAID_EXTRA) do
		local fits = false
		for letter in entry[2]:gmatch(".") do
			if roles:find(letter, 1, true) then fits = true end
		end
		if fits and entry.only and not ("," .. entry.only .. ","):find("," .. who .. ",", 1, true) then fits = false end
		if fits and not preset[entry[1]] then list[#list + 1] = entry[1] end
	end
	return list
end

-- Alles zur Wahl: zuerst die Vorschläge der Sim, dann die weiteren
function Supplies.RaidItems(class, spec)
	local list = {}
	for _, id in ipairs(Supplies.RaidPresets(class, spec)) do list[#list + 1] = id end
	for _, id in ipairs(Supplies.RaidExtras(class, spec)) do list[#list + 1] = id end
	return list
end

function Supplies.RaidIsPreset(id, class, spec)
	for _, presetID in ipairs(Supplies.RaidPresets(class, spec)) do
		if presetID == id then return true end
	end
	return false
end

local function lowestDurability()
	if not GetInventoryItemDurability then return nil end
	local lowest
	for slot = 1, 18 do
		local ok, current, maximum = pcall(GetInventoryItemDurability, slot)
		current, maximum = plainNumber(current), plainNumber(maximum)
		if ok and current and maximum and maximum > 0 then
			local percent = math.floor(current / maximum * 100)
			if not lowest or percent < lowest then lowest = percent end
		end
	end
	return lowest
end

-- Freie Plätze in den gewöhnlichen Taschen (keine Spezialtaschen wie Köcher)
local function freeSlots()
	local api = C_Container and C_Container.GetContainerNumFreeSlots or GetContainerNumFreeSlots
	if not api then return nil end
	local total, any = 0, false
	for bag = 0, 4 do
		local ok, free, family = pcall(api, bag)
		free, family = plainNumber(free), plainNumber(family)
		if ok and free and (family == nil or family == 0) then
			total = total + free
			any = true
		end
	end
	return any and total or nil
end

-------------------------------------------------------------------------------
-- Die Vorräte
-------------------------------------------------------------------------------

-- measure(level) liefert den Stand und ob der Vorrat für diesen Charakter gilt,
-- dazu auf Wunsch einen Text und die Menge einer schwächeren Sorte.
-- Gewarnt wird, sobald der Stand höchstens die eingestellte Grenze erreicht.
-- Reicht die schwächere Sorte noch über die Grenze, gibt es nur einen Hinweis:
-- kleiner, ohne Pulsieren und mit nur einem Klang.
-- Bei "missing" gibt es keine Grenze: gewarnt wird, wenn etwas fehlt.
Supplies.KINDS = {
	{
		key = "water", icon = 159, label = L["Water"], text = L["Buy water!"], sound = "water_buy.ogg", color = { 0.35, 0.75, 1 },
		enabled = false, at = 18, max = 100, step = 1,
		measure = function(level) return countFor(DRINKS, LADDER.water, level) end,
	},
	{
		key = "ankh", icon = 17030, label = L["Ankh"], text = L["Buy ankh!"], sound = "ankh_buy.ogg", color = { 1, 0.8, 0.25 },
		enabled = false, at = 2, max = 10, step = 1,
		measure = function(level)
			if level < REINCARNATION_LEVEL then return nil end
			return itemCount(ANKH)
		end,
	},
	{
		key = "healing", icon = 929, label = L["Healing potions"], text = L["Buy healing potions!"], sound = "healing_buy.ogg", color = { 1, 0.3, 0.3 },
		enabled = false, at = 1, max = 20, step = 1,
		measure = function(level) return countFor(HEALING, LADDER.healing, level) end,
	},
	{
		key = "mana", icon = 3827, label = L["Mana potions"], text = L["Buy mana potions!"], sound = "mana_buy.ogg", color = { 0.45, 0.55, 1 },
		enabled = false, at = 2, max = 20, step = 1,
		measure = function(level) return countFor(MANA, LADDER.mana, level) end,
	},
	{
		key = "food", icon = 4540, label = L["Food"], text = L["Buy food!"], sound = "food_buy.ogg", color = { 1, 0.6, 0.2 },
		enabled = false, at = 10, max = 100, step = 1,
		measure = function(level) return countFor(FOOD, LADDER.food, level) end,
	},
	{
		key = "bandage", icon = 1251, label = L["Bandages"], text = L["Take bandages along!"], sound = "bandage_buy.ogg", color = { 0.95, 0.92, 0.85 },
		enabled = false, at = 5, max = 40, step = 1,
		measure = function() return countFor(BANDAGES, nil, 60) end,
	},
	{
		key = "totems", icon = 5175, label = L["Totems"], text = L["Totems missing!"], sound = "totems_missing.ogg", color = { 0.45, 1, 0.45 },
		enabled = false, missing = true,
		measure = function(level)
			local absent, needed = {}, false
			for _, totem in ipairs(TOTEMS) do
				local known
				for _, id in ipairs(totem.spells) do
					local result = knowsSpell(id)
					if result then known = true break end
					if result == false then known = known or false end
				end
				-- Verrät das Spiel das Zauberbuch nicht, entscheidet die Stufe.
				if known == nil then known = level >= totem.level end
				if known then
					needed = true
					if itemCount(totem.item) == 0 then absent[#absent + 1] = totem.name end
				end
			end
			if not needed then return nil end
			return #absent, table.concat(absent, ", ")
		end,
	},
	{
		key = "hearth", icon = 6948, label = L["Hearthstone"], text = L["Hearthstone missing!"], sound = "hearth_missing.ogg", color = { 0.6, 0.8, 1 },
		enabled = false, missing = true,
		measure = function()
			local count = itemCount(HEARTHSTONE)
			return count == 0 and 1 or 0
		end,
	},
	{
		key = "repair", icon = "Interface\\Icons\\Trade_BlackSmithing", label = L["Repair"], text = L["Repair your gear!"], sound = "repair_needed.ogg", color = { 1, 0.85, 0.3 },
		enabled = false, at = 30, max = 60, step = 5, percent = true,
		measure = function() return lowestDurability() end,
	},
	{
		key = "bags", icon = "Interface\\Icons\\INV_Misc_Bag_08", label = L["Bag space"], text = L["Bags almost full!"], sound = "bags_full.ogg", color = { 0.85, 0.6, 1 },
		enabled = false, at = 3, max = 20, step = 1,
		measure = function() return freeSlots() end,
	},
	{
		-- Raid-Verbrauchsgüter: was laut Sim zur Klasse und Spezialisierung gehört und nicht in den Taschen liegt.
		-- Gewarnt wird in einer Schlachtzugsgruppe; welche Gegenstände zählen, wählt man selbst ab (Supplies.SetRaidWanted).
		key = "raid", icon = 13512, label = L["Raid consumables"], text = L["Raid consumables missing!"], sound = "pop.ogg", color = { 0.6, 1, 0.8 },
		enabled = false, missing = true, raidOnly = true, instanceHide = false, art = "elixir", -- das Bild des Elixiers gibt es schon
		measure = function()
			local absent, first, any = {}, nil, false
			for _, id in ipairs(Supplies.RaidItems()) do
				if Supplies.RaidWanted(id) and Supplies.RaidUsable(id) ~= false then
					any = true
					if Supplies.RaidCarried(id) == 0 then -- Gleichwertiges zählt mit: die Dunkle Rune für die Dämonenrune
						absent[#absent + 1] = Supplies.RaidName(id)
						first = first or id
					end
				end
			end
			if not any then return nil end
			-- die Zeile soll lesbar bleiben: höchstens fünf Namen, der Rest als Zahl
			local shown = {}
			for index = 1, math.min(#absent, 5) do shown[index] = absent[index] end
			local detail = table.concat(shown, ", ")
			if #absent > 5 then detail = detail .. (" +%d"):format(#absent - 5) end
			return #absent, detail, nil, { art = "elixir", icon = first }
		end,
	},
	{
		-- Wetzsteine, Gewichtssteine (und Öle): nur dort, wo es darauf ankommt
		-- Waffenbuff, nur in Schlachtzügen: Jeder Stein und jedes Öl zählt, nur der Waffenzauber des Schamanen nicht.
		key = "stones", icon = 12404, label = L["Weapon buff"], text = L["Apply a weapon buff!"], sound = "war_horn.ogg", sharedSound = true, color = { 0.8, 0.85, 0.95 },
		enabled = false, missing = true, instanceOnly = true, raidOnly = true, poll = true,
		-- Text und Name heißen immer "Waffenbuff"; von der Sorte (gewählt oder zur Waffe passend) kommen nur Symbol und Bild.
		words = function()
			local family = chosenFamily(false) or equippedFamily(false)
			return family and { icon = family.icon, art = family.art } or nil
		end,
		measure = function()
			if not ns.weaponStone then return nil end
			local absent, armed, info = {}, false, nil
			for _, slot in ipairs({ 16, 17 }) do
				local state = ns.weaponStone(slot)
				if state ~= "none" then
					armed = true
					if state == false then
						absent[#absent + 1] = slot == 16 and L["main hand"] or L["off hand"]
						local family = WEAPON_SUPPLIES[weaponSupply(slot) or ""]
						if family and not info then
							local chosen = chosenFamily(false)
							info = { icon = (chosen or family).icon, art = (chosen or family).art }
						end
					end
				end
			end
			if not armed then return nil end
			return #absent, table.concat(absent, ", "), nil, info
		end,
	},
	{
		-- Essensbuff: nur in Schlachtzügen, solange kein Buff
		-- von Essen auf dir liegt. Jedes Buff-Essen zählt, gewählt wird nichts.
		key = "wellfed", icon = "Interface\\Icons\\Spell_Misc_Food", label = L["Food buff"], text = L["Eat buff food!"], sound = "food_buy.ogg", color = { 1, 0.6, 0.2 },
		enabled = false, missing = true, instanceOnly = true, raidOnly = true, poll = true, art = "food", -- das Bild des Essens gibt es schon
		measure = function()
			if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return nil end
			local fed = Supplies.WellFed()
			if fed == nil then return nil end -- im Kampf geheim: nicht raten
			return fed and 0 or 1
		end,
	},
	{
		-- Nachschub dafür: zählt, was zur angelegten Waffe und zur Spezialisierung passt
		key = "weaponstock", icon = 12404, label = L["Weapon buff supply"], text = L["Buy weapon buffs!"], sound = "war_horn.ogg", sharedSound = true, color = { 0.8, 0.85, 0.95 },
		enabled = false, at = 2, max = 40, step = 1,
		-- Text und Name: die gewählte Sorte, sonst die Sorte in den Taschen (carriedFamily). Ist nichts da, bleibt
		-- es beim allgemeinen "Waffenbuffs kaufen!", nur Symbol und Bild richten sich nach der angelegten Waffe.
		words = function()
			local chosen = chosenFamily(true)
			if chosen then return chosen end
			local carried = carriedFamily(playerLevel())
			if not carried then return nil end
			local family = carried.family
			if carried.have == 0 then return { icon = family.icon, art = family.art } end
			return { text = family.text, icon = family.icon, art = family.art, label = family.label }
		end,
		measure = function(level)
			-- Von Hand gewählte Sorten zählen, egal welche Waffe angelegt ist; es warnt die knappste.
			if Supplies.StockChosen() then
				local best
				for _, key in ipairs(Supplies.WEAPON_ORDER) do
					local family = Supplies.StockWanted(key) and WEAPON_SUPPLIES[key]
					if family then
						local total, _, older = countFor(family.items, family.ladder, level)
						if total and (not best or total + (older or 0) < best.total + (best.older or 0)) then
							best = { total = total, older = older, family = family }
						end
					end
				end
				if not best then return nil end
				return best.total, best.family.label, best.older, { text = best.family.text, icon = best.family.icon, label = best.family.label, art = best.family.art }
			end
			-- Ohne Wahl zählt, was auf die Waffe gehört, und dazu das Schattenöl (bis zur Version davor nicht:
			-- Wer Schattenöl dabeihatte, bekam trotzdem "Wetzsteine kaufen!"). Ist nichts da, bleibt der Text
			-- beim allgemeinen "Waffenbuffs kaufen!", nur Symbol und Bild zeigen die Sorte zur Waffe.
			local carried = carriedFamily(level)
			if not carried then return nil end
			local family = carried.family
			if carried.have == 0 then return 0, nil, nil, { icon = family.icon, art = family.art } end
			return carried.total, family.label, carried.older, { text = family.text, icon = family.icon, label = family.label, art = family.art }
		end,
	},
}
for _, kind in ipairs(Supplies.KINDS) do Supplies.KINDS[kind.key] = kind end

local DEFAULTS = {
	sound = true, -- Klänge überhaupt abspielen
	pulse = true, -- Warnungen pulsieren lassen
	size = 56,
	icons = true, -- ein Bild vor dem Text
	art = "wow", -- welches: "wow", "art", "simple" (für das Addon gemalt) oder "item" (Symbol des Gegenstands)
	x = 0, y = -60, -- oben in der Mitte
}
Supplies.DEFAULTS = DEFAULTS

local settings
local frame, detail
local lines = {}
local ready = false -- erst nach dem Laden des Gepäcks zählen, sonst gäbe es Fehlalarm
local unlocked, testUntil = false, nil
local testKind -- der Vorrat, den der Test zeigt, wenn keine Warnung eingeschaltet ist
local lastAny -- wann zuletzt ein Klang kam, damit sich zwei nicht überlagern
local warning = {} -- Vorräte, die gerade warnen
local wasLow = {} -- je Vorrat: "low" (Warnung), "weak" (Hinweis) oder nil
local played, lastPlayed = {}, {} -- je Vorrat: wie oft und wann zuletzt sein Klang kam
local pollDriver -- unabhängig vom Warnfenster, das ohne Warnung unsichtbar ist
-- Beim Ladebildschirm stimmen Kampf und Instanz kurz nicht: Wer im Kampf in einen
-- Dungeon geht, ist schon "außer Kampf", aber noch nicht "in der Instanz".
-- So lange und ein paar Sekunden danach bleibt alles still.
local loading, quietUntil = false, 0
local QUIET_AFTER_LOADING = 3
local SOUND_GAP = 2.5 -- Sekunden zwischen den Klängen verschiedener Vorräte

local BUILT_IN = #Supplies.KINDS
Supplies.BUILT_IN = BUILT_IN
Supplies.MAX_CUSTOM = 6 -- so viele eigene Vorräte passen in die Liste

-------------------------------------------------------------------------------
-- Eigene Vorräte: Text und Gegenstände selbst gewählt, gezählt ohne Stufen
-------------------------------------------------------------------------------

local function itemName(id)
	local lookup = (C_Item and C_Item.GetItemNameByID) or GetItemInfo
	if lookup then
		local ok, name = pcall(lookup, id)
		if ok and type(name) == "string" and name ~= "" then return name end
	end
	return nil
end

-- "Name (ID)" je Gegenstand, durch Komma getrennt: so steht es im Eingabefeld.
function Supplies.ItemsText(kind)
	local parts = {}
	for _, id in ipairs(kind.spec and kind.spec.items or {}) do
		local name = itemName(id)
		parts[#parts + 1] = name and ("%s (%d)"):format(name, id) or tostring(id)
	end
	return table.concat(parts, ", ")
end

-- Ein Eintrag aus dem Eingabefeld: Link, "Name (ID)", reine ID oder Name.
local function resolveItem(text)
	text = text:match("^%s*(.-)%s*$")
	if text == "" then return nil end
	local id = tonumber(text:match("|Hitem:(%d+)") or text:match("item:(%d+)") or text:match("%((%d+)%)%s*$") or text:match("^(%d+)$"))
	if id then return id end
	local lookup = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if lookup then
		local ok, found = pcall(lookup, text)
		if ok and type(found) == "number" and found > 0 and itemName(found) and itemName(found):lower() == text:lower() then return found end
	end
	return nil
end

local function customKind(spec)
	local kind = {
		key = spec.key, custom = true, spec = spec, label = spec.text, text = spec.text,
		sound = "alarm.ogg", color = { 1, 0.3, 0.3 }, enabled = true, at = 5, max = 200, step = 1,
	}
	kind.icon = spec.items[1] or "Interface\\Icons\\INV_Misc_QuestionMark"
	kind.measure = function()
		if #spec.items == 0 then return nil end -- ohne Gegenstände gibt es nichts zu zählen
		local total = 0
		for _, id in ipairs(spec.items) do total = total + itemCount(id) end
		return total
	end
	return kind
end

-- Hängt die eigenen Vorräte hinter die eingebauten. Ein schon bekannter
-- Vorrat behält seinen Eintrag, damit Auswahl und Zähler an ihm hängen bleiben.
local customKinds = setmetatable({}, { __mode = "k" })
-- 2.65.0: Ein eigener Vorrat, der nur Wetzsteine, Gewichtssteine oder Öle zählt,
-- geht im Waffenvorrat auf (mit seinen Einstellungen). Der Alarm für fehlende
-- Steine auf der Waffe ist jetzt voreingestellt an, einmalig auch für alle, die
-- ihn aus 2.63/2.64 noch aus hatten.
function Supplies.Migrate265(saved)
	if saved.migrated265 then return end
	saved.migrated265 = true
	local known = {}
	for _, family in pairs(WEAPON_SUPPLIES) do
		for _, entry in ipairs(family.items) do known[entry[1]] = true end
	end
	for index = #saved.custom, 1, -1 do
		local spec = saved.custom[index]
		local only = type(spec) == "table" and type(spec.items) == "table" and #spec.items > 0
		for _, id in ipairs(only and spec.items or {}) do
			if not known[id] then only = false end
		end
		if only and type(spec.key) == "string" and saved.kinds.weaponstock == nil then
			local old = saved.kinds[spec.key]
			saved.kinds.weaponstock = type(old) == "table" and old or {}
			saved.kinds[spec.key] = nil
			table.remove(saved.custom, index)
		end
	end
	if type(saved.kinds.stones) == "table" then saved.kinds.stones.enabled = true end
end

local function rebuildKinds()
	for index = #Supplies.KINDS, BUILT_IN + 1, -1 do
		Supplies.KINDS[Supplies.KINDS[index].key] = nil
		Supplies.KINDS[index] = nil
	end
	for index = #settings.custom, 1, -1 do
		local spec = settings.custom[index]
		local valid = type(spec) == "table" and type(spec.key) == "string" and spec.key:match("^custom%d+$")
		if not valid then table.remove(settings.custom, index) end
	end
	for _, spec in ipairs(settings.custom) do
		if type(spec.text) ~= "string" or spec.text == "" then spec.text = L["Buy supplies!"] end
		if type(spec.items) ~= "table" then spec.items = {} end
		if type(spec.picture) ~= "string" then spec.picture = "" end
		local kind = customKinds[spec] or customKind(spec)
		customKinds[spec] = kind
		kind.text, kind.label = spec.text, spec.text
		Supplies.KINDS[#Supplies.KINDS + 1] = kind
		Supplies.KINDS[kind.key] = kind
	end
end

-- Legt einen eigenen Vorrat an. nil, wenn schon so viele da sind, wie in die Liste passen.
function Supplies.AddCustom(text)
	if #settings.custom >= Supplies.MAX_CUSTOM then return nil end
	local number = 1
	while Supplies.KINDS["custom" .. number] do number = number + 1 end
	local spec = { key = "custom" .. number, text = (text and text ~= "") and text or L["Buy supplies!"], items = {} }
	settings.custom[#settings.custom + 1] = spec
	rebuildKinds()
	local kind = Supplies.KINDS[spec.key]
	Supplies.kindSettings(kind)
	Supplies.Update()
	return kind
end

function Supplies.DeleteCustom(kind)
	if not (kind and kind.custom) then return false end
	for index, spec in ipairs(settings.custom) do
		if spec.key == kind.key then table.remove(settings.custom, index) end
	end
	settings.kinds[kind.key] = nil
	wasLow[kind.key], played[kind.key], lastPlayed[kind.key] = nil, nil, nil
	rebuildKinds()
	Supplies.Update()
	return true
end

function Supplies.SetCustomText(kind, text)
	if not (kind and kind.custom) then return end
	text = (text or ""):match("^%s*(.-)%s*$")
	kind.spec.text = text ~= "" and text or L["Buy supplies!"]
	kind.text, kind.label = kind.spec.text, kind.spec.text
	Supplies.Update()
end

-- Übernimmt die Gegenstände aus dem Eingabefeld. Liefert, was nicht zu finden war.
function Supplies.SetCustomItems(kind, text)
	if not (kind and kind.custom) then return {} end
	local items, seen, missing = {}, {}, {}
	for piece in tostring(text or ""):gmatch("[^,;\n]+") do
		local id = resolveItem(piece)
		if id and not seen[id] then
			seen[id] = true
			items[#items + 1] = id
		elseif not id and piece:match("%S") then
			missing[#missing + 1] = piece:match("^%s*(.-)%s*$")
		end
	end
	kind.spec.items = items
	kind.icon = items[1] or "Interface\\Icons\\INV_Misc_QuestionMark"
	Supplies.Update()
	return missing
end

-- Fügt einen Gegenstand hinzu, etwa beim Hineinziehen aus der Tasche.
function Supplies.AddCustomItem(kind, id)
	if not (kind and kind.custom and type(id) == "number") then return end
	for _, known in ipairs(kind.spec.items) do
		if known == id then return end
	end
	kind.spec.items[#kind.spec.items + 1] = id
	kind.icon = kind.spec.items[1]
	Supplies.Update()
end

local function kindSettings(kind)
	local stored = settings.kinds[kind.key]
	if type(stored) ~= "table" then
		stored = {}
		settings.kinds[kind.key] = stored
	end
	-- Ab Werk ist jede eingebaute Warnung aus: Man schaltet ein, was man haben will.
	-- Eigene Vorräte hat man selbst angelegt, die sind an. Was schon gespeichert
	-- ist, bleibt, wie es steht ("auto" gab es nur in einer Version, es fällt weg).
	if type(stored.enabled) ~= "boolean" then stored.enabled = kind.enabled end
	stored.auto = nil
	-- je Vorrat: nur außerhalb des Kampfes, nie in Dungeons, Schlachtzügen, Schlachtfeldern und Arenen
	-- (aus 2.57.0 gilt der gemeinsame Schalter weiter, bis er je Vorrat geändert wird)
	if type(stored.combatHide) ~= "boolean" then stored.combatHide = settings.combatHide ~= false end
	if type(stored.instanceHide) ~= "boolean" then stored.instanceHide = not kind.instanceOnly and kind.instanceHide ~= false and settings.instanceHide ~= false end
	-- nur in Dungeons, Schlachtzügen, Schlachtfeldern und Arenen (schließt "nie dort" aus)
	if type(stored.instanceOnly) ~= "boolean" then stored.instanceOnly = kind.instanceOnly == true end
	if stored.instanceOnly then stored.instanceHide = false end
	-- Wie oft der Klang kommt (0 = immer wieder, bis es behoben ist), in welchem
	-- Abstand, und ob der Text nach dem letzten Klang verschwindet
	if type(stored.repeats) ~= "number" or stored.repeats < 0 or stored.repeats > 20 then stored.repeats = 0 end
	if type(stored.interval) ~= "number" or stored.interval < 5 or stored.interval > 120 then
		local old = settings.interval -- gemeinsamer Abstand aus 2.57
		stored.interval = (type(old) == "number" and old >= 5 and old <= 120) and old or 120
	end
	if type(stored.hideAfter) ~= "boolean" then stored.hideAfter = false end
	-- nur in diesen Spezialisierungen ("" = in jeder), wie bei den Alarmen
	if type(stored.specs) ~= "string" then stored.specs = "" end
	if not kind.missing then
		if type(stored.at) ~= "number" or stored.at < 0 or stored.at > kind.max then stored.at = kind.at end
	end
	return stored
end
Supplies.kindSettings = kindSettings

-- Raid-Verbrauchsgüter: Name eines Gegenstands, und ob er mitzählt. Abgewählte stehen als
-- Liste von IDs in "skip" ("13512,10646"), damit die Einstellung ein einfacher Text bleibt.
function Supplies.RaidName(id)
	return itemName(id) or RAID_NAMES[id] or (Supplies.WEAPON_NAMES and Supplies.WEAPON_NAMES[id]) or ("#" .. tostring(id))
end
local function idSet(text)
	local set = {}
	for id in (type(text) == "string" and text or ""):gmatch("%d+") do set[tonumber(id)] = true end
	return set
end
local function idList(set)
	local ids = {}
	for id in pairs(set) do ids[#ids + 1] = id end
	table.sort(ids)
	return table.concat(ids, ",")
end
-- Vorschläge der Sim zählen, bis man sie abhakt ("skip"); weitere Gegenstände
-- erst, wenn man sie anhakt ("pick").
local function raidChoices()
	local stored = kindSettings(Supplies.KINDS.raid)
	if type(stored.skip) ~= "string" then stored.skip = "" end
	if type(stored.pick) ~= "string" then stored.pick = "" end
	return idSet(stored.skip), idSet(stored.pick), stored
end
function Supplies.RaidWanted(id, class, spec)
	local skipped, picked = raidChoices()
	if Supplies.RaidIsPreset(id, class, spec) then return skipped[id] ~= true end
	return picked[id] == true
end
function Supplies.SetRaidWanted(id, flag, class)
	local skipped, picked, stored = raidChoices()
	if Supplies.RaidIsPreset(id, class) then
		skipped[id] = (not flag) or nil
	else
		picked[id] = flag and true or nil
	end
	stored.skip, stored.pick = idList(skipped), idList(picked)
	if ns.Buffs then ns.Buffs.Refresh() end
end
-- Zurück zum Stand ab Werk: Was die Sim nimmt, zählt; alles andere nicht.
function Supplies.ResetRaidChoices()
	local _, _, stored = raidChoices()
	stored.skip, stored.pick = "", ""
	if ns.Buffs then ns.Buffs.Refresh() end
end
-- Weicht die Auswahl vom Stand ab Werk ab?
function Supplies.RaidChoicesChanged()
	local _, _, stored = raidChoices()
	return stored.skip ~= "" or stored.pick ~= ""
end
-- Die Spezialisierungen mit eigener Liste der Sim, für die Wahl im Raid-Einkauf.
-- Leer bei Klassen, deren Liste für alle Spezialisierungen gilt.
function Supplies.RaidSpecs(class)
	local own = "SHAMAN"
	local lists = RAID_LISTS[class or own or ""]
	if not lists or lists.all then return {} end
	local keys = {}
	if (class == nil or class == own) and ns.SPECS then
		for _, key in ipairs(ns.SPECS) do
			if lists[key] then keys[#keys + 1] = key end
		end
	end
	if #keys == 0 then
		for key in pairs(lists) do keys[#keys + 1] = key end
		table.sort(keys)
	end
	return keys
end

-------------------------------------------------------------------------------
-- Einkaufsliste für Auctionator (2.79.8): die Raid-Verbrauchsgüter, die zählen, und von gleichwertigen das
-- billigste. Was das Auktionshaus nicht führt, bekommt stattdessen einen Hinweis, woher man es holt.
-------------------------------------------------------------------------------

-- BEGIN RAID_FX (erzeugt von raid_fx.py aus der Datenbank der Sim, nicht von Hand ändern)
-- c: Art (e = Elixiere, Rollen, Juju: je Wert zählt nur der stärkste, je Gruppe g nur eines; sonst je Art eines),
-- s: was der Gegenstand gibt, b: Zauber des Buffs, n: englischer Name, falls das Spiel ihn noch nicht kennt.
local RAID_FX = {
	[4419] = { c = "e", g = "scroll 29/3", s = { int = 12 }, b = 8098, n = "Scroll of Intellect III" },
	[4422] = { c = "e", g = "scroll 29/2", s = { sta = 12 }, b = 8101, n = "Scroll of Stamina III" },
	[4425] = { c = "e", g = "scroll 29/1", s = { agi = 13 }, b = 8117, n = "Scroll of Agility III" },
	[4426] = { c = "e", g = "scroll 29/0", s = { str = 13 }, b = 8120, n = "Scroll of Strength III" },
	[5206] = { c = "e", g = "own5206", s = { dmg = 1 }, b = 5665, n = "Bogling Root" },
	[6373] = { c = "e", g = "13/4", s = { fire = 10 }, b = 7844, n = "Elixir of Fire Power" },
	[6887] = { c = "food", g = "food", s = { sp = 22 }, n = "Spotted Yellowtail" },
	[8410] = { c = "zanza", g = "Zanza", s = { str = 25 }, b = 10667, n = "R.O.I.D.S." },
	[8411] = { c = "zanza", g = "Zanza", s = { sta = 25 }, b = 10668, n = "Lung Juice Cocktail" },
	[8412] = { c = "zanza", g = "Zanza", s = { agi = 25 }, b = 10669, n = "Ground Scorpok Assay" },
	[8423] = { c = "zanza", g = "Zanza", s = { int = 25 }, b = 10692, n = "Cerebral Cortex Compound" },
	[8424] = { c = "zanza", g = "Zanza", s = { spi = 25 }, b = 10693, n = "Gizzard Gum" },
	[9088] = { c = "e", g = "22/32", s = { rs = 10 }, b = 11371, n = "Gift of Arthas" },
	[9155] = { c = "e", g = "13/126", s = { sp = 20 }, b = 11390, n = "Arcane Elixir" },
	[9179] = { c = "e", g = "29/3", s = { int = 25 }, b = 11396, n = "Elixir of Greater Intellect" },
	[9187] = { c = "e", g = "29/1", s = { agi = 25 }, b = 11334, n = "Elixir of Greater Agility" },
	[9206] = { c = "e", g = "29/0", s = { str = 25 }, b = 11405, n = "Elixir of Greater Strength" },
	[9264] = { c = "e", g = "13/32", s = { shadow = 40 }, b = 11474, n = "Elixir of Shadow Power" },
	[10305] = { c = "e", g = "scroll 674/1", s = { armor = 240 }, b = 12175, n = "Scroll of Protection IV" },
	[10306] = { c = "e", g = "scroll 29/4", s = { spi = 15 }, b = 12177, n = "Scroll of Spirit IV" },
	[10307] = { c = "e", g = "scroll 29/2", s = { sta = 16 }, b = 12178, n = "Scroll of Stamina IV" },
	[10308] = { c = "e", g = "scroll 29/3", s = { int = 16 }, b = 12176, n = "Scroll of Intellect IV" },
	[10309] = { c = "e", g = "scroll 29/1", s = { agi = 17 }, b = 12174, n = "Scroll of Agility IV" },
	[10310] = { c = "e", g = "scroll 29/0", s = { str = 17 }, b = 12179, n = "Scroll of Strength IV" },
	[11950] = { c = "food", g = "food", s = { sta = 10 }, n = "Windblossom Berries" },
	[12212] = { c = "food", g = "food", s = { agi = 15 }, n = "Jungle Stew" },
	[12218] = { c = "food", g = "food", s = { sta = 15 }, n = "Monster Omelet" },
	[12451] = { c = "e", g = "own12451", s = { str = 30 }, b = 16323, n = "Juju Power" },
	[12460] = { c = "e", g = "own12460", s = { ap = 40, rap = 40 }, b = 16329, n = "Juju Might" },
	[12820] = { c = "e", g = "99/0", s = { ap = 35 }, b = 17038, n = "Winterfall Firewater" },
	[13445] = { c = "e", g = "674/1", s = { armor = 450 }, b = 11348, n = "Elixir of Greater Defense" },
	[13447] = { c = "e", g = "29/3", s = { int = 18, spi = 18 }, b = 17535, n = "Elixir of the Sages" },
	[13452] = { c = "e", g = "290/0", s = { agi = 25, crit = 2 }, b = 17538, n = "Elixir of the Mongoose" },
	[13453] = { c = "e", g = "29/0", s = { sta = 18, str = 18 }, b = 17537, n = "Elixir of Brute Force" },
	[13454] = { c = "e", g = "13/126", s = { sp = 35 }, b = 17539, n = "Greater Arcane Elixir" },
	[13510] = { c = "flask", g = "flask", s = { hp = 1200 }, b = 17626, n = "Flask of the Titans" },
	[13511] = { c = "flask", g = "flask", s = { mana = 2000 }, b = 17627, n = "Flask of Distilled Wisdom" },
	[13512] = { c = "flask", g = "flask", s = { sp = 150 }, b = 17628, n = "Flask of Supreme Power" },
	[13513] = { c = "flask", g = "flask", s = { ra = 25, rf = 25, rfr = 25, rn = 25, rs = 25 }, b = 17629, n = "Flask of Chromatic Resistance" },
	[13810] = { c = "food", g = "food", s = { str = 10 }, n = "Blessed Sunfruit" },
	[13813] = { c = "food", g = "food", s = { spi = 10 }, n = "Blessed Sunfruit Juice" },
	[13927] = { c = "food", g = "food", s = { ap = 30, rap = 30 }, n = "Cooked Glossy Mightfish" },
	[13928] = { c = "food", g = "food", s = { crit = 1 }, n = "Grilled Squid" },
	[13929] = { c = "food", g = "food", s = { crit = 1 }, n = "Hot Smoked Bass" },
	[13931] = { c = "food", g = "food", s = { sp = 22 }, n = "Nightfin Soup" },
	[13932] = { c = "food", g = "food", s = { ap = 40, rap = 40 }, n = "Poached Sunscale Salmon" },
	[13933] = { c = "food", g = "food", s = { sp = 28 }, n = "Lobster Stew" },
	[13934] = { c = "food", g = "food", s = { ap = 40, rap = 40 }, n = "Mightfish Steak" },
	[13935] = { c = "food", g = "food", s = { sp = 28 }, n = "Baked Salmon" },
	[16766] = { c = "food", g = "food", s = { sta = 15 }, n = "Undermine Clam Chowder" },
	[16971] = { c = "food", g = "food", s = { spi = 12, sta = 12 }, n = "Clamlette Surprise" },
	[17222] = { c = "food", g = "food", s = { sta = 15 }, n = "Spider Sausage" },
	[17708] = { c = "e", g = "13/16", s = { frost = 15 }, b = 21920, n = "Elixir of Frost Power" },
	[18045] = { c = "food", g = "food", s = { agi = 15 }, n = "Tender Wolf Steak" },
	[18254] = { c = "food", g = "food", s = { int = 15 }, n = "Runn Tum Tuber Surprise" },
	[18269] = { c = "rum", g = "Rum", s = { sta = 10 }, b = 22789, n = "Gordok Green Grog" },
	[19318] = { c = "food", g = "food", s = { spi = 10 }, n = "Bottled Alterac Spring Water" },
	[20452] = { c = "food", g = "food", s = { str = 20 }, n = "Smoked Desert Dumplings" },
	[21023] = { c = "food", g = "food", s = { sta = 25 }, n = "Dirge's Kickin' Chimaerok Chops" },
	[21151] = { c = "rum", g = "Rum", s = { sta = 15 }, b = 25804, n = "Rumsey Rum Black Label" },
	[21546] = { c = "e", g = "13/2", s = { holy = 40 }, b = 1310077, n = "Elixir of Holy Power" },
	[246948] = { c = "e", g = "99/0", s = { ap = 35 }, b = 17038, n = "Distilled Firewater" },
	[249869] = { c = "food", g = "food", s = { heal = 33 }, n = "Sunny Tea" },
	[249870] = { c = "food", g = "food", s = { heal = 44 }, n = "Sage's Tea" },
	[249875] = { c = "food", g = "food", s = { spi = 15 }, n = "Spicy Smoothie" },
	[249876] = { c = "food", g = "food", s = { spi = 20 }, n = "Wicked Smoothie" },
	[250065] = { c = "food", g = "food", s = { str = 15 }, n = "Savory Stag Sliders" },
	[250066] = { c = "food", g = "food", s = { int = 20 }, n = "Soaring Pamplona" },
	[250067] = { c = "food", g = "food", s = { int = 20 }, n = "Bat Hachee" },
	[250068] = { c = "food", g = "food", s = { sta = 20 }, n = "Savory Turtle Stew" },
	[250069] = { c = "food", g = "food", s = { agi = 20 }, n = "Flank au Poivre" },
	[250070] = { c = "food", g = "food", s = { str = 20 }, n = "Bear Bruscitti" },
	[250071] = { c = "food", g = "food", s = { str = 20 }, n = "Steaming Stag Steak" },
	[250072] = { c = "food", g = "food", s = { agi = 20 }, n = "Swiftstrike Steak" },
	[250075] = { c = "food", g = "food", s = { int = 20 }, n = "Prehistoric Pulled Raptor" },
	[250076] = { c = "food", g = "food", s = { int = 15 }, n = "Raptor Rouladen" },
	[250081] = { c = "food", g = "food", s = { sta = 20 }, n = "Clam Linguine" },
	[250328] = { c = "e", g = "29/1", s = { agi = 25, int = 25 }, b = 1250918, n = "Elixir of Cunning" },
	[250329] = { c = "e", g = "34/0", s = { armor = 500, hp = 400 }, b = 1250920, n = "Elixir of the Phalanx" },
	[250332] = { c = "e", g = "135/126", s = { heal = 30 }, b = 1250925, n = "Cleric's Elixir" },
	[250333] = { c = "e", g = "135/126", s = { heal = 40 }, b = 1250926, n = "Greater Cleric's Elixir" },
	[250334] = { c = "e", g = "34/0", s = { hp = 200 }, b = 1250928, n = "Elixir of Fortitude" },
	[250335] = { c = "e", g = "34/0", s = { hp = 400 }, b = 1250931, n = "Elixir of Greater Fortitude" },
	[250336] = { c = "e", g = "161/0", s = { hp5 = 9, mp5 = 10 }, b = 1250932, n = "Elixir of Wicked Regeneration" },
	[250337] = { c = "e", g = "290/0", s = { crit = 2, int = 25 }, b = 1250940, n = "Elixir of the Owl" },
	[250338] = { c = "e", g = "290/0", s = { crit = 2, spi = 25 }, b = 1250941, n = "Elixir of Sages" },
	[250341] = { c = "e", g = "85/0", s = { mp5 = 20 }, b = 1250948, n = "Greater Mageblood Elixir" },
	[250343] = { c = "e", g = "13/8", s = { nature = 40 }, b = 1250972, n = "Elixir of Nature Power" },
	[250346] = { c = "e", g = "29/4", s = { spi = 10 }, b = 1250978, n = "Elixir of Spirit" },
	[250347] = { c = "e", g = "29/4", s = { spi = 18 }, b = 1250979, n = "Elixir of Greater Spirit" },
	[250348] = { c = "e", g = "290/0", s = { crit = 2, spi = 25 }, b = 1250981, n = "Elixir of the Whale" },
	[250349] = { c = "e", g = "29/0", s = { str = 10 }, b = 1250984, n = "Elixir of Strength" },
	[250350] = { c = "e", g = "29/0", s = { agi = 18, str = 18 }, b = 1250985, n = "Elixir of Ferocity" },
	[250351] = { c = "e", g = "290/0", s = { crit = 2, str = 25 }, b = 1250986, n = "Elixir of the Grizzly" },
	[250354] = { c = "e", g = "29/3", s = { int = 10 }, b = 1250989, n = "Elixir of Intellect" },
	[274273] = { c = "flask", g = "flask", s = { hit = 20, sta = 30 }, b = 1293740, n = "Flask of Natural Accuracy" },
	[274274] = { c = "flask", g = "flask", s = { critr = 28, sta = 30 }, b = 1293741, n = "Flask of Natural Aggression" },
	[274275] = { c = "flask", g = "flask", s = { exp = 20, sta = 30 }, b = 1293742, n = "Flask of Natural Precision" },
	[274276] = { c = "flask", g = "flask", s = { haste = 20, sta = 30 }, b = 1293743, n = "Flask of Natural Swiftness" },
	[286152] = { c = "food", g = "food", s = { armor = 150 }, n = "Plated Armorfish" },
}
-- END RAID_FX

-- Proc food stacks with Well Fed and has no passive stats in the generated table.
RAID_FX[12217] = { c = "chili", g = "chili", s = {}, b = 15852, n = "Dragonbreath Chili" }

-- Gleichwertige Gegenstände: dieselbe Wirkung laut den Spieltabellen (Build 1.60.1), nur Essen und Elixiere.
-- Zählt einer davon, kommt der billigste der Gruppe auf die Liste.
local RAID_EQUAL = {
	{ 246948, 12820 }, -- Destilliertes Feuerwasser, Feuerwasser der Winterfelle: 35 Angriffskraft
	{ 250338, 250348 }, -- Elixier der Weisen, Elixier des Wals: 2 % kritisch, 25 Willenskraft
	{ 250072, 250069 }, { 12212, 18045 }, -- Essen mit 20 und mit 15 Beweglichkeit
	{ 13932, 13934 }, -- Essen mit 40 Angriffskraft
	{ 250067, 250075 }, { 250076, 18254 }, -- Essen mit 20 und mit 15 Intelligenz
	{ 13935, 13933 }, { 13931, 6887 }, -- Essen mit 28 und mit 22 Zaubermacht
	{ 250081, 250068 }, { 12218, 17222, 16766 }, -- Essen mit 20 und mit 15 Ausdauer
	{ 250070, 250071, 20452 }, -- Essen mit 20 Stärke
	{ 12662, 20520 }, -- Dämonenrune, Dunkle Rune: dieselbe Wirkung, dieselbe Abklingzeit
}
local EQUAL_OF = {}
for _, group in ipairs(RAID_EQUAL) do
	for _, id in ipairs(group) do EQUAL_OF[id] = group end
end

-- Woher man bekommt, was das Auktionshaus nicht oder selten führt (Quests und Beute wie bei Wowhead für WoW
-- Forever verzeichnet, Stand 12/2026). "bound": beim Aufheben gebunden, also nie im Auktionshaus; "parts": die
-- Teile der Quest in den Verwüsteten Landen (Gegenstands-IDs und Stückzahl), ihre Namen liefert das Spiel.
local JOWL, LUNG, PINCER, BRAIN, GIZZARD = 8391, 8392, 8393, 8394, 8396
local BLASTED = L["Blasted Lands: hand in %s to Bloodmage Drazial or Bloodmage Lynnore. The parts drop from the hyenas, boars, scorpoks, basilisks and vultures there."]
local EKO = L["E'ko only drops while you carry the Cache of Mau'ari from his quest."]
local RAID_SOURCES = {
	[12451] = { bound = true, text = L["Winterfall E'ko from the Winterfall furbolgs in Winterspring, east of Everlook. Hand them in to Witch Doctor Mau'ari in Everlook: 3 E'ko give 3 Juju."] .. " " .. EKO },
	[12460] = { bound = true, text = L["Frostmaul E'ko from the Frostmaul giants in the south of Winterspring. Hand them in to Witch Doctor Mau'ari in Everlook: 3 E'ko give 3 Juju."] .. " " .. EKO },
	[12450] = { bound = true, text = L["Frostsaber E'ko from the Frostsaber cats in Winterspring, north of Everlook. Hand them in to Witch Doctor Mau'ari in Everlook: 3 E'ko give 3 Juju."] .. " " .. EKO },
	[8410] = { bound = true, text = BLASTED, parts = { { JOWL, 3 }, { LUNG, 2 }, { PINCER, 1 } } },
	[8411] = { bound = true, text = BLASTED, parts = { { LUNG, 3 }, { PINCER, 2 }, { BRAIN, 1 } } },
	[8412] = { bound = true, text = BLASTED, parts = { { PINCER, 3 }, { GIZZARD, 2 }, { LUNG, 1 } } },
	[8423] = { bound = true, text = BLASTED, parts = { { BRAIN, 10 }, { GIZZARD, 2 } } },
	[8424] = { bound = true, text = BLASTED, parts = { { GIZZARD, 10 }, { JOWL, 2 } } },
	[12662] = { bound = true, text = L["Drops from demons and satyrs: fastest from the Legashi satyrs in the north of Azshara, also in Felwood and in Dire Maul East."] },
	[17048] = { bound = true, text = L["Reward of the repeatable quest \"Whiskey Slim's Lost Grog\" in Stranglethorn."] },
	[18269] = { bound = true, text = L["Sold by Stomper Kreeg in Dire Maul North once you are king of the Gordok (tribute run)."] },
	[5206] = { text = L["Drops from Boglings, Nightsabers and Webwood Lurkers in Teldrassil."] },
	[12820] = { text = L["Drops from the Winterfall furbolgs in Winterspring, the same ones that carry the E'ko for Juju Power."] },
	[20520] = { text = L["Drops in Scholomance."] },
}
local PART_NAMES = { [JOWL] = "Snickerfang Jowl", [LUNG] = "Blasted Boar Lung", [PINCER] = "Scorpok Pincer", [BRAIN] = "Basilisk Brain", [GIZZARD] = "Vulture Gizzard" }

-- Der Hinweis zu einem Gegenstand, oder nil
function Supplies.RaidSource(id)
	local source = RAID_SOURCES[id]
	if not source then return nil end
	if not source.parts then return source.text end
	local parts = {}
	for _, part in ipairs(source.parts) do
		parts[#parts + 1] = ("%d× %s"):format(part[2], itemName(part[1]) or PART_NAMES[part[1]])
	end
	return source.text:format(table.concat(parts, ", "))
end

-- Ist der Gegenstand beim Aufheben gebunden (dann führt ihn kein Auktionshaus)? Erst fragt es das Spiel,
-- sonst gilt, was oben verzeichnet ist. nil heißt: unbekannt.
function Supplies.RaidBound(id)
	local lookup = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if lookup then
		local ok, _, _, _, _, _, _, _, _, _, _, _, _, _, bind = pcall(lookup, id)
		if ok and type(bind) == "number" and not (issecretvalue and issecretvalue(bind)) then return bind == 1 or bind == 4 end
	end
	if RAID_SOURCES[id] and RAID_SOURCES[id].bound then return true end
	return nil
end

-- Der Preis im Auktionshaus in Kupfer, wie Auctionator ihn zuletzt gesehen hat, oder nil
function Supplies.AuctionPrice(id)
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not (api and api.GetAuctionPriceByItemID) then return nil end
	local ok, price = pcall(api.GetAuctionPriceByItemID, "ShamanAlerts", id)
	if ok and type(price) == "number" and price > 0 then return price end
	return nil
end

-- Die Elixiere, Rollen und Jujus decken Werte ab (2.79.9, nach der Regel der Sim R-0054): Je Wert zählt nur der
-- stärkste, das Krit nur einmal, und je Gruppe wirkt nur eines. Gesucht ist die billigste Auswahl, die jeden Wert
-- so hoch bringt wie das, was angehakt ist. Nur Gegenstände, die nichts außer diesen Werten geben, nehmen teil;
-- der Rest (Geschenk des Arthas, Boglingwurzel ...) zählt für sich.
local POOL_STATS = { str = true, agi = true, sta = true, int = true, spi = true, ap = true, rap = true, crit = true, sp = true, heal = true,
	arcane = true, fire = true, frost = true, holy = true, nature = true, shadow = true, hp = true, armor = true, mp5 = true, mana = true }
local STAT_ORDER = { "str", "agi", "ap", "rap", "crit", "sp", "heal", "arcane", "fire", "frost", "holy", "nature", "shadow", "sta", "int", "spi", "hp", "armor", "mp5", "mana" }
local function pooled(id)
	local fx = RAID_FX[id]
	if not fx or fx.c ~= "e" then return nil end
	for stat in pairs(fx.s) do
		if not POOL_STATS[stat] then return nil end
	end
	return fx
end
Supplies.RaidFX = function(id) return RAID_FX[id] end
-- Wie viel von einem Gegenstand in den Taschen liegt, Gleichwertiges mitgezählt
function Supplies.RaidCarried(id)
	local total = 0
	for _, member in ipairs(EQUAL_OF[id] or { id }) do total = total + itemCount(member) end
	return total
end

-------------------------------------------------------------------------------
-- 2.79.13: Was auf die Waffe kommt (Öl, Wetzstein, Gewichtsstein), nach den Vorgaben der Sim je Spezialisierung.
-- Auf WoW Forever wirkt es neben dem Waffenzauber des Schamanen: Die Sim gibt dem Verstärker Schattenöl
-- zur Waffe des Windzorns. Wer beim Waffenvorrat selbst Sorten gewählt hat, bekommt die.
-------------------------------------------------------------------------------
local RAID_WEAPON = {
	WARRIOR = { arms = { 12643, 12404 }, fury = { 12643, 12404 }, protection = { 12643 } },
	PALADIN = { holy = { 20747 }, protection = { 20750 }, retribution = { 3824 } },
	HUNTER = { all = { 12404 } },
	ROGUE = { all = { 12643, 12404 } },
	PRIEST = { discipline = { 20747 }, holy = { 20747 }, shadow = { 20750 } },
	SHAMAN = { elemental = { 20750 }, enhancement = { 3824 }, restoration = { 20747 } },
	MAGE = { all = { 20750, 277502 } },
	WARLOCK = { all = { 20750 } },
	DRUID = { balance = { 20750 }, feral = { 12643 }, restoration = { 20747 } },
}
local WEAPON_FAMILY_ITEM = { sharp = 12404, blunt = 12643, wizard = 20750, mana = 20747, shadow = 3824 }
local WEAPON_ITEMS = { [12404] = true, [12643] = true, [20750] = true, [20747] = true, [3824] = true, [277502] = true, [18262] = true, [3829] = true, [8928] = true, [8985] = true }
Supplies.WEAPON_NAMES = { [12404] = "Dense Sharpening Stone", [12643] = "Dense Weightstone", [20750] = "Wizard Oil", [20747] = "Lesser Mana Oil", [3824] = "Shadow Oil", [277502] = "Scroll of Imbue Precision",
	[8928] = "Instant Poison VI", [8985] = "Deadly Poison IV" }
function Supplies.RaidWeapon(class, spec)
	local own = "SHAMAN"
	local list = {}
	if (class == nil or class == own) and Supplies.StockChosen and Supplies.StockChosen() then
		for _, key in ipairs(Supplies.WEAPON_ORDER) do
			if Supplies.StockWanted(key) and WEAPON_FAMILY_ITEM[key] then list[#list + 1] = WEAPON_FAMILY_ITEM[key] end
		end
		return list
	end
	local lists = RAID_WEAPON[class or own or ""]
	if not lists then return list end
	if lists.all then return lists.all end
	local key = spec or ((class == nil or class == own) and ns.currentSpec and ns.currentSpec() or nil)
	if key and lists[key] then return lists[key] end
	local keys, seen = {}, {}
	for name in pairs(lists) do keys[#keys + 1] = name end
	table.sort(keys)
	for _, name in ipairs(keys) do
		for _, id in ipairs(lists[name]) do
			if not seen[id] then seen[id] = true; list[#list + 1] = id end
		end
	end
	return list
end

-- 2.81.1: Was auf die Waffe in dieser Hand passt, für die Buff-Leiste. wanted: was die Sim (oder die eigene
-- Wahl beim Waffenvorrat) vorgibt; items: dazu die übrigen Stufen derselben Sorten, die stärkste zuerst.
-- Steine nach der Art der Waffe, Zauber- und Manaöl nur auf die Waffenhand, Schattenöl auf jede.
-- nil: keine Waffe in der Hand, oder es gehört nichts darauf.
local WEAPON_FAMILY_OF = {}
for family, id in pairs(WEAPON_FAMILY_ITEM) do WEAPON_FAMILY_OF[id] = family end
local function weaponShape(invSlot)
	local link = GetInventoryItemLink and GetInventoryItemLink("player", invSlot)
	if not link or (issecretvalue and issecretvalue(link)) then return nil end
	local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if not instant then return nil end
	local ok, _, _, _, _, _, classID, subclassID = pcall(instant, link)
	if not ok or classID ~= 2 or subclassID == 20 then return nil end
	return BLADES[subclassID] and "sharp" or BLUNT[subclassID] and "blunt" or "other"
end
function Supplies.WeaponChoices(invSlot, class, spec)
	local shape = weaponShape(invSlot)
	if not shape then return nil end
	local function fits(family)
		if family == "sharp" or family == "blunt" then return family == shape end
		if family == "wizard" or family == "mana" then return invSlot == 16 end
		return family == "shadow"
	end
	local wanted, families, seen, stone = {}, {}, {}, false
	for _, id in ipairs(Supplies.RaidWeapon(class, spec)) do
		local family = WEAPON_FAMILY_OF[id]
		if family == "sharp" or family == "blunt" then stone = true end
		if family and fits(family) and not seen[id] then
			seen[id], families[family] = true, true
			wanted[#wanted + 1] = id
		end
	end
	-- die Sim nennt den Stein zu ihrer Waffe; zur eigenen gehört der, der auf sie passt
	if #wanted == 0 and stone and WEAPON_FAMILY_ITEM[shape] then
		local id = WEAPON_FAMILY_ITEM[shape]
		seen[id], families[shape] = true, true
		wanted[1] = id
	end
	if #wanted == 0 then return nil end
	local items = {}
	for _, id in ipairs(wanted) do items[#items + 1] = id end
	for _, family in ipairs(Supplies.WEAPON_ORDER) do
		local list = families[family] and WEAPON_SUPPLIES[family] and WEAPON_SUPPLIES[family].items
		for index = list and #list or 0, 1, -1 do
			local id = list[index][1]
			if not seen[id] then
				seen[id] = true
				items[#items + 1] = id
			end
		end
	end
	return wanted, items
end

-- Gegenstände, die einen Beruf verlangen (laut Datenbank der Sim): { Fertigkeit des Spiels, nötiger Wert }.
-- 202 ist Ingenieurskunst. Wer den Beruf nicht hat, kann sie nicht benutzen, also zählen sie für ihn nicht.
local RAID_PROFESSION = { [10646] = { 202, 205 }, [15993] = { 202, 260 }, [16005] = { 202, 285 }, [18641] = { 202, 250 } }
-- Wert des Charakters in einer Fertigkeit; 0: hat er nicht; nil: Das Spiel verrät es nicht.
function Supplies.SkillRank(skillLine)
	local byLine = C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID
	if byLine then
		local ok, info = pcall(byLine, skillLine)
		if ok and type(info) == "table" and type(info.skillLevel) == "number" and not (issecretvalue and issecretvalue(info.skillLevel)) then
			return info.skillLevel
		end
	end
	if GetProfessions and GetProfessionInfo then
		local ok, found = pcall(function()
			local best
			for _, index in ipairs({ GetProfessions() }) do
				if index then
					local _, _, rank, _, _, _, line = GetProfessionInfo(index)
					best = best or 0
					if line == skillLine and type(rank) == "number" then return rank end
				end
			end
			return best
		end)
		if ok and found ~= nil then return found end
	end
	return nil
end
-- false nur, wenn sicher ist, dass der Charakter den Gegenstand nicht benutzen kann
function Supplies.RaidUsable(id)
	local need = RAID_PROFESSION[id]
	if not need then return true end
	local rank = Supplies.SkillRank(need[1])
	if rank == nil then return true end
	return rank >= need[2]
end

-------------------------------------------------------------------------------
-- Mengen für einen Raidabend: wie lange er dauert, wie viele Bosse und wie viele Wipes. Buffs zählen nach
-- ihrer Dauer, dazu einer je Wipe (der Tod nimmt sie; ein Fläschchen übersteht ihn). Was man im Kampf
-- einnimmt, zählt je Versuch: Tränke und Runen zweimal (zwei Minuten Abklingzeit, getrennt voneinander),
-- Bomben und Dynamit dreimal (eine Minute), alles andere einmal.
-------------------------------------------------------------------------------
local PLAN = { planHours = { 4, 1, 8 }, planBosses = { 10, 1, 20 }, planWipes = { 4, 0, 100 } } -- ab Werk, kleinster, größter
Supplies.PLAN = PLAN
function Supplies.RaidPlan(key)
	local stored = settings and Supplies.KINDS.raid and kindSettings(Supplies.KINDS.raid)
	local value = stored and stored[key]
	if type(value) ~= "number" or value < PLAN[key][2] or value > PLAN[key][3] then value = PLAN[key][1] end
	return value
end
function Supplies.SetRaidPlan(key, value)
	if not PLAN[key] or type(value) ~= "number" then return end
	value = math.max(PLAN[key][2], math.min(PLAN[key][3], math.floor(value + 0.5)))
	kindSettings(Supplies.KINDS.raid)[key] = value ~= PLAN[key][1] and value or nil
end
local RAID_USES = {
	[12662] = 2, [20520] = 2, [13442] = 2, [13444] = 2, [13446] = 2, [18253] = 2, [13455] = 2,
	[13456] = 2, [13457] = 2, [13458] = 2, [13459] = 2, [13460] = 2, [13461] = 2,
	-- 2.81.1: auch die Kampftränke von WoW Forever teilen die Abklingzeit der Tränke (2 Minuten)
	[250937] = 2, [250943] = 2, [250949] = 2, [250951] = 2, [250954] = 2, [250955] = 2, [9224] = 2, [282011] = 2, [282013] = 2,
	[12450] = 3, -- Juju-Schlaghagel: 1 Minute Abklingzeit
	[15993] = 3, [16005] = 3, [18588] = 3, [18641] = 3, [260805] = 3, [260809] = 3, [260814] = 3, [260816] = 3, [260817] = 3, [284868] = 3,
}
-- Dauer der Buffs in Sekunden, wie in Classic. Was das Addon auf dem Charakter gesehen hat, geht vor
-- (Supplies.NoteDuration), denn WoW Forever kann davon abweichen.
local RAID_DURATIONS = {
	[12217] = 600,
	flask = 7200, food = 900, hitfood = 900, zanza = 3600, rum = 900, e = 3600,
	[12451] = 1800, [12460] = 600, [12820] = 1200, [246948] = 1200, [5206] = 600, [9088] = 1800, [9155] = 1800,
	[9264] = 1800, [6373] = 1800, [17708] = 1800, [21546] = 1800, [250343] = 1800,
	[20004] = 3600, [20007] = 3600, [20079] = 7200, -- Trollblut, Magierblut, Geist von Zanza: nicht in der Sim
}
local function durationKey(id)
	local fx = RAID_FX[id]
	return (fx and (fx.c == "food" or fx.c == "hitfood")) and "food" or id
end
-- Merkt sich, wie lange ein Buff wirklich hält (key: Gegenstand, oder "food" für Essen)
function Supplies.NoteDuration(key, seconds)
	if not settings or type(seconds) ~= "number" or seconds < 60 then return end
	if type(settings.durations) ~= "table" then settings.durations = {} end
	settings.durations[key] = math.floor(seconds + 0.5)
end
-- Dauer des Buffs eines Gegenstands und ob sie gesehen (true) oder angenommen ist; nil: kein Buff auf Zeit
function Supplies.RaidDuration(id)
	local fx = RAID_FX[id]
	if not fx and not RAID_DURATIONS[id] then return nil end
	local seen = settings and type(settings.durations) == "table" and settings.durations[durationKey(id)]
	if type(seen) == "number" and seen >= 60 then return seen, true end
	if RAID_DURATIONS[id] then return RAID_DURATIONS[id], false end
	if fx.g:sub(1, 6) == "scroll" then return 1800, false end
	return RAID_DURATIONS[fx.c] or 3600, false
end
-- Wie viele man für den Raidabend braucht. Dazu die Art ("flask", "timed", "try"), die Dauer in
-- Sekunden oder die Zahl je Versuch, und ob die Dauer gesehen ist.
function Supplies.RaidNeed(id)
	local hours, bosses, wipes = Supplies.RaidPlan("planHours"), Supplies.RaidPlan("planBosses"), Supplies.RaidPlan("planWipes")
	if WEAPON_ITEMS[id] then -- hält eine halbe Stunde auf der Waffe und übersteht den Tod
		return math.ceil(hours * 3600 / 1800), "weapon", 1800, true
	end
	local duration, seen = Supplies.RaidDuration(id)
	if duration then
		local count = math.ceil(hours * 3600 / duration)
		local fx = RAID_FX[id]
		if fx and fx.c == "flask" then return count, "flask", duration, seen end
		return count + wipes, "timed", duration, seen
	end
	local uses = RAID_USES[id] or 1
	return uses * (bosses + wipes), "try", uses, true
end
-- Dasselbe als Satz für den Tooltip
function Supplies.RaidNeedText(id)
	local _, kind, detail, seen = Supplies.RaidNeed(id)
	if kind == "try" then
		return (L["%d per try, for %d bosses and %d wipes."]):format(detail, Supplies.RaidPlan("planBosses"), Supplies.RaidPlan("planWipes"))
	end
	local minutes = (L["%d min"]):format(math.floor(detail / 60 + 0.5))
	if kind == "weapon" then return (L["Lasts %s on the weapon and survives death."]):format(minutes) end
	local text = (kind == "flask" and L["Lasts %s and survives death."] or L["Lasts %s; one more for each wipe."]):format(minutes)
	if not seen then text = text .. " " .. L["The duration is assumed until the addon has seen the buff on you."] end
	return text
end
Supplies.RAID_FX = RAID_FX

-- Name eines Gegenstands der Einkaufsliste: vom Spiel, sonst der englische aus der Sim
local function shoppingName(id)
	return itemName(id) or RAID_NAMES[id] or (RAID_FX[id] and RAID_FX[id].n) or ("#" .. tostring(id))
end

-- Die billigste Auswahl aus "candidates" ({ id, fx, cost }), die jedes Ziel in "target" erreicht, höchstens ein
-- Gegenstand je Gruppe. Liefert die IDs. Die angehakten selbst erfüllen das Ziel immer.
local function cheapestCover(target, candidates)
	local stats = {}
	for _, stat in ipairs(STAT_ORDER) do
		if target[stat] then stats[#stats + 1] = stat end
	end
	local best, bestCost
	local picked, groups = {}, {}
	local function covered(stat)
		for _, c in ipairs(picked) do
			if (c.fx.s[stat] or 0) >= target[stat] then return true end
		end
		return false
	end
	local function search(cost)
		if bestCost and cost >= bestCost then return end
		local open
		for _, stat in ipairs(stats) do
			if not covered(stat) then open = stat break end
		end
		if not open then
			best, bestCost = {}, cost
			for index, c in ipairs(picked) do best[index] = c.id end
			return
		end
		for _, c in ipairs(candidates) do
			if (c.fx.s[open] or 0) >= target[open] and not groups[c.fx.g] then
				picked[#picked + 1], groups[c.fx.g] = c, true
				search(cost + c.cost)
				picked[#picked], groups[c.fx.g] = nil, nil
			end
		end
	end
	search(0)
	return best or {}
end

-- Für einen gebundenen Gegenstand: was das Auktionshaus stattdessen hergibt. Liefert { id, price, gives, of }
-- (so viel statt so viel vom ersten Wert des Gegenstands), oder nil.
local RAID_SUBSTITUTES = { [12662] = 20520 } -- Dämonenrune: die Dunkle Rune wirkt gleich
local function boughtInstead(id, priceFor)
	local fx = RAID_FX[id]
	local same = RAID_SUBSTITUTES[id]
	if same then
		-- auch ohne bekannten Preis: Die Dunkle Rune ist der Weg, eine Rune zu kaufen
		return { id = same, price = priceFor(same) }
	end
	if not fx then return nil end
	local main
	for _, stat in ipairs(STAT_ORDER) do
		if fx.s[stat] then main = stat break end
	end
	if not main then return nil end
	local found
	for other, otherFX in pairs(RAID_FX) do
		local fits = other ~= id and (otherFX.s[main] or 0) > 0 and (fx.c == "e" and pooled(other) ~= nil or (fx.c ~= "e" and otherFX.c == fx.c))
		if fits and Supplies.RaidUsable(other) and Supplies.RaidBound(other) ~= true then
			local price = priceFor(other)
			if price and (not found or otherFX.s[main] > found.gives or (otherFX.s[main] == found.gives and price < found.price)) then
				found = { id = other, price = price, gives = otherFX.s[main], of = fx.s[main] }
			end
		end
	end
	return found
end

-- Einkaufen nach den eigenen Haken statt nach der Liste der Sim? Ab Werk nein.
function Supplies.ShoppingManual()
	local stored = Supplies.KINDS.raid and kindSettings(Supplies.KINDS.raid)
	return stored ~= nil and stored.shoppingManual == true
end
function Supplies.SetShoppingManual(flag)
	local stored = kindSettings(Supplies.KINDS.raid)
	stored.shoppingManual = flag and true or nil
	if ns.Buffs then ns.Buffs.Refresh() end
end

-- Was für Einkauf und Buff-Leiste zählt: ab Werk alles, was die Sim für die Spezialisierung nimmt, dazu
-- was man selbst dazugehakt hat (etwa Rum). Mit "nur was ich angehakt habe" zählen allein die Haken.
function Supplies.ShoppingItems(class, spec)
	local manual, list = Supplies.ShoppingManual(), {}
	for _, id in ipairs(Supplies.RaidPresets(class, spec)) do
		if not manual or Supplies.RaidWanted(id, class, spec) then list[#list + 1] = id end
	end
	for _, id in ipairs(Supplies.RaidExtras(class, spec)) do
		if Supplies.RaidWanted(id, class, spec) then list[#list + 1] = id end
	end
	return list
end

-- Die Einkaufsliste. Elixiere, Rollen und Jujus: die billigste Auswahl, die jeden Wert der angehakten abdeckt
-- (siehe oben). Alles andere je Gegenstand ein Eintrag, von gleichwertigen der billigste ("instead": für wen er
-- einspringt). Gebundene tragen "bound" und kaufen sich nicht; "alt" nennt, was das Auktionshaus stattdessen hat.
-- Liefert die Einträge, die Summe für je ein Stück, die Zahl der Einträge ohne Preis und die angehakten
-- Gegenstände, die die Auswahl überflüssig macht.
function Supplies.Shopping(class, spec)
	local entries, done, total, unpriced, dropped, evening = {}, {}, 0, 0, {}, 0
	-- 2.79.11: Ab Werk zählt, was die Sim für die Spezialisierung nimmt, ganz ohne Anhaken. Die Haken der
	-- Taschenwarnung (Vorräte, Raid-Verbrauchsgüter) gelten nur, wenn man das im Fenster so einstellt.
	local manual = Supplies.ShoppingManual()
	local items, weapon = {}, {}
	for _, id in ipairs(Supplies.ShoppingItems(class, spec)) do items[#items + 1] = id end
	-- 2.79.13: dazu, was auf die Waffe kommt; und nichts, wofür dem Charakter der Beruf fehlt
	-- (mit "nur was ich angehakt habe" nur, wenn man beim Waffenvorrat selbst Sorten gewählt hat)
	if not manual or (Supplies.StockChosen and Supplies.StockChosen()) then
		for _, id in ipairs(Supplies.RaidWeapon(class, spec)) do
			if not weapon[id] then weapon[id] = true; items[#items + 1] = id end
		end
	end
	-- Nur für diesen Durchlauf merken: Ein neuer Taschenstand oder Scan zählt sofort.
	local prices, carried, needs = {}, {}, {}
	local function priceFor(id)
		if prices[id] == nil then prices[id] = Supplies.AuctionPrice(id) or false end
		return prices[id] or nil
	end
	local function have(id)
		local group = EQUAL_OF[id] or id
		if carried[group] == nil then carried[group] = Supplies.RaidCarried(id) end
		return carried[group]
	end
	local function need(id)
		if not needs[id] then needs[id] = Supplies.RaidNeed(id) end
		return needs[id]
	end
	local function counts(id)
		return Supplies.RaidUsable(id) ~= false
	end
	local function add(entry)
		entry.bound = Supplies.RaidBound(entry.buy) == true
		entry.source = Supplies.RaidSource(entry.buy)
		-- 2.79.12: wie viele der Raidabend braucht und wie viele davon noch fehlen
		entry.need = need(entry.buy)
		entry.missing = math.max(0, entry.need - entry.have)
		if entry.bound then
			entry.price = nil
			entry.alt = boughtInstead(entry.buy, priceFor)
		elseif entry.price then
			total = total + entry.price
			evening = evening + entry.price * entry.missing
		else
			if entry.missing > 0 then unpriced = unpriced + 1 end
			if RAID_SUBSTITUTES[entry.buy] then entry.alt = boughtInstead(entry.buy, priceFor) end
		end
		entries[#entries + 1] = entry
	end
	-- 1. Elixiere, Rollen, Jujus: Werte abdecken
	local wanted, target, any = {}, {}, false
	for _, id in ipairs(items) do
		local fx = counts(id) and pooled(id)
		if fx then
			wanted[id], any = true, true
			for stat, amount in pairs(fx.s) do
				if amount > (target[stat] or 0) then target[stat] = amount end
			end
		end
	end
	local pool = {}
	if any then
		local candidates = {}
		for id in pairs(RAID_FX) do
			local fx = pooled(id)
			-- Nur Kandidaten prüfen, die mindestens einen Zielwert erreichen.
			local useful = false
			if fx then
				for stat, amount in pairs(fx.s) do
					if target[stat] and amount >= target[stat] then useful = true break end
				end
			end
			if useful and counts(id) then
				local missing = math.max(0, need(id) - have(id))
				local cost
				if missing == 0 then
					cost = 0
				elseif Supplies.RaidBound(id) then
					if wanted[id] then cost = 1e9 end
				else
					local price = priceFor(id)
					if price then cost = price * missing elseif wanted[id] then cost = 5e8 end
				end
				if cost then
					-- Bei Gleichstand die ursprünglich ausgewählten Gegenstände bevorzugen.
					candidates[#candidates + 1] = { id = id, fx = fx, cost = cost + (wanted[id] and 0 or 0.001) }
				end
			end
		end
		table.sort(candidates, function(x, y) if x.cost ~= y.cost then return x.cost < y.cost end return x.id < y.id end)
		for _, id in ipairs(cheapestCover(target, candidates)) do pool[id] = true end
	end
	-- 2. in der Reihenfolge der Liste: erst was angehakt ist, dann was die Auswahl dazugeholt hat
	for _, id in ipairs(items) do
		if counts(id) and not done[id] then
			if wanted[id] then
				done[id] = true
				if pool[id] then
					pool[id] = nil
					add({ id = id, buy = id, have = have(id), price = priceFor(id) })
				else
					dropped[#dropped + 1] = id
				end
			else
				local group = EQUAL_OF[id] or { id }
				local entry = { id = id, buy = id, have = have(id) }
				for _, member in ipairs(group) do
					done[member] = true
					local price = counts(member) and not Supplies.RaidBound(member) and priceFor(member)
					if price and (not entry.price or price < entry.price) then entry.price, entry.buy = price, member end
				end
				if entry.buy ~= id then entry.instead = id end
				add(entry)
			end
		end
	end
	local extra = {}
	for id in pairs(pool) do extra[#extra + 1] = id end
	table.sort(extra)
	for _, id in ipairs(extra) do
		add({ id = id, buy = id, have = have(id), price = priceFor(id), extra = true })
	end
	return entries, total, unpriced, dropped, evening
end

local function coins(copper)
	local text = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or GetCoinTextureString
	if text then
		local ok, result = pcall(text, copper)
		if ok and type(result) == "string" then return result end
	end
	return ("%d g %d s %d %s"):format(math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100, ns.locale == "deDE" and "k" or "c")
end

-- Legt die Liste in Auctionator an (eine gleichnamige wird ersetzt) und nennt im Chat, was sie kostet und
-- woher kommt, was es nicht zu kaufen gibt. Liefert die Zahl der Einträge der Liste, oder nil ohne Auctionator.
Supplies.SHOPPING_LIST = "ShamanAlerts Raid"
Supplies.Coins, Supplies.ShoppingName = coins, shoppingName
-- "quiet": nur die eine Zeile, dass die Liste angelegt ist (das Einkaufsfenster zeigt den Rest selbst)
function Supplies.CreateShoppingList(class, quiet, spec)
	local msg = ns.msg or print
	local api = Auctionator and Auctionator.API and Auctionator.API.v1
	if not (api and api.CreateShoppingList and api.ConvertToSearchString) then
		msg(L["The shopping list needs the addon Auctionator: it is not installed or too old."])
		return nil
	end
	local entries, total, unpriced, dropped, evening = Supplies.Shopping(class, spec)
	if #entries == 0 then
		msg(Supplies.ShoppingManual() and L["No raid consumables count for this character: tick some under Supplies, Raid consumables."] or L["The sim has no list of raid consumables for this class."])
		return 0
	end
	local terms, listed, lines, farm = {}, {}, {}, {}
	local incomplete = false
	local function list(id, quantity)
		local name = itemName(id)
		if not name then incomplete = true return false end
		if listed[id] then return true end
		local ok, term = pcall(api.ConvertToSearchString, "ShamanAlerts", { searchString = name, isExact = true, quantity = quantity })
		if not ok or type(term) ~= "string" or term == "" then incomplete = true return false end
		terms[#terms + 1], listed[id] = term, true
		return true
	end
	for _, entry in ipairs(entries) do
		if entry.missing == 0 then
			-- genug in den Taschen: nichts zu kaufen, nichts zu farmen
			lines[#lines + 1] = "  " .. shoppingName(entry.buy) .. ": " .. (L["enough in your bags (%d of %d)"]):format(entry.have, entry.need)
		elseif entry.bound then
			farm[#farm + 1] = entry
		elseif list(entry.buy, entry.missing) then
			local line = "  " .. entry.missing .. " × " .. shoppingName(entry.buy) .. ": " .. (entry.price and coins(entry.price) or L["no price known"])
			if entry.instead then line = line .. " " .. (L["(cheaper than %s)"]):format(Supplies.RaidName(entry.instead)) end
			if entry.extra then line = line .. " " .. L["(covers the same for less)"] end
			if entry.have > 0 then line = line .. " " .. (L["(in your bags: %d)"]):format(entry.have) end
			lines[#lines + 1] = line
			if not entry.price and entry.source then farm[#farm + 1] = entry end
		end
	end
	-- was man statt des Gebundenen kaufen kann, steht mit auf der Liste
	for _, entry in ipairs(farm) do
		if entry.alt and entry.missing > 0 and not listed[entry.alt.id] then list(entry.alt.id, entry.missing) end
	end
	-- Die gleichnamige Liste erst ersetzen, wenn alle Suchbegriffe bereit sind.
	if incomplete then
		msg(L["Could not prepare every item. The Auctionator list is unchanged. Try again."])
		return nil
	end
	if #terms == 0 then
		msg(L["Nothing to buy. The Auctionator list is unchanged."])
		return 0
	end
	local ok, result = pcall(api.CreateShoppingList, "ShamanAlerts", Supplies.SHOPPING_LIST, terms)
	if not ok or result == false then
		msg(L["The shopping list needs the addon Auctionator: it is not installed or too old."])
		return nil
	end
	msg(L["Shopping list \"%s\" created in Auctionator: %d items, of equal ones the cheapest."], Supplies.SHOPPING_LIST, #terms)
	if quiet then return #terms end
	for _, line in ipairs(lines) do print(line) end
	print((L["  For the raid night that costs %s."]):format(coins(evening)) .. (unpriced > 0 and (" " .. (L["%d without a known price: scan the auction house with Auctionator."]):format(unpriced)) or ""))
	if #dropped > 0 then
		local names = {}
		for index, id in ipairs(dropped) do names[index] = shoppingName(id) end
		print((L["  Not needed, the ones above already cover what they give: %s"]):format(table.concat(names, ", ")))
	end
	if #farm > 0 then
		print(L["  Not in the auction house, where to get it:"])
		for _, entry in ipairs(farm) do
			local line = "  " .. entry.missing .. " × " .. shoppingName(entry.buy) .. ": " .. (entry.source or L["bound to you, no source on record."])
			local alt = entry.alt
			if alt and alt.gives and alt.gives ~= alt.of then
				line = line .. " " .. (L["Or buy %s for %s: it gives %d instead of %d and is on the list."]):format(shoppingName(alt.id), coins(alt.price), alt.gives, alt.of)
			elseif alt and not alt.price then
				line = line .. " " .. (L["Or buy %s: it does the same and is on the list. Its price is not known yet."]):format(shoppingName(alt.id))
			elseif alt then
				line = line .. " " .. (L["Or buy %s for %s: it does the same and is on the list."]):format(shoppingName(alt.id), coins(alt.price))
			end
			print(line)
		end
	end
	return #terms
end

-- Schaltet eine Warnung ein oder aus.
function Supplies.SetEnabled(kind, flag)
	local stored = kindSettings(kind)
	stored.enabled = flag == true
	return stored
end

-- Waffenvorrat: welche Sorten er zählt. Ohne Wahl (nil) die zur angelegten Waffe
-- und Spezialisierung passende; sonst die angehakten, als Liste von Schlüsseln.
function Supplies.StockChosen()
	local stored = Supplies.KINDS.weaponstock and kindSettings(Supplies.KINDS.weaponstock)
	local list = stored and stored.families
	return type(list) == "string" and list ~= "" and list or nil
end

function Supplies.StockWanted(key)
	local list = Supplies.StockChosen()
	return list ~= nil and ("," .. list .. ","):find("," .. key .. ",", 1, true) ~= nil
end

-- on = nil: zurück auf "passend zur Waffe"
function Supplies.SetStockWanted(key, on)
	local stored = kindSettings(Supplies.KINDS.weaponstock)
	if key == nil then stored.families = nil return end
	local wanted = {}
	for _, name in ipairs(Supplies.WEAPON_ORDER) do
		local keep = Supplies.StockWanted(name)
		if name == key then keep = on and true or false end
		if keep then wanted[#wanted + 1] = name end
	end
	stored.families = #wanted > 0 and table.concat(wanted, ",") or nil
end

-- Liegt ein Buff von Essen auf dir? nil: Das Spiel hält die Auren gerade geheim (im Kampf).
-- Erkannt wird er an seinem Zauber (FOOD_BUFFS), an dem Namen, den das Spiel
-- dem Buff "Satt" (Well Fed) gibt, oder am Symbol des Essens.
local FOOD_ICONS = { [133943] = true, [136000] = true } -- inv_misc_food_01 (Forever), spell_misc_food
function Supplies.FoodBuffName()
	if C_Spell and C_Spell.GetSpellName then
		local ok, name = pcall(C_Spell.GetSpellName, WELL_FED_SPELL)
		if ok and type(name) == "string" and not (issecretvalue and issecretvalue(name)) and name ~= "" then return name end
	end
	return L["Well Fed"]
end

function Supplies.IsFoodBuff(id, name, icon, fedName)
	return FOOD_BUFFS[id] or name == fedName or (not (issecretvalue and issecretvalue(icon)) and FOOD_ICONS[icon])
end

function Supplies.WellFed()
	local secret = C_Secrets and C_Secrets.ShouldAurasBeSecret
	if secret then
		local ok, restricted = pcall(secret)
		if ok and restricted == true then return nil end
	end
	local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	if not get then return nil end
	local fedName = Supplies.FoodBuffName()
	local found, unknown, expires, lasts = false, false, nil, nil
	local ok = pcall(function()
		for index = 1, 80 do
			local aura = get("player", index, "HELPFUL")
			if not aura then break end
			local id, name, icon = aura.spellId, aura.name, aura.icon
			if (issecretvalue and (issecretvalue(id) or issecretvalue(name))) then
				unknown = true
			elseif Supplies.IsFoodBuff(id, name, icon, fedName) then
				found = true
				local ends = aura.expirationTime -- für die Buff-Leiste: bis wann er hält
				if type(ends) == "number" and not (issecretvalue and issecretvalue(ends)) and ends > 0 then expires = ends end
				local length = aura.duration
				if type(length) == "number" and not (issecretvalue and issecretvalue(length)) and length > 0 then lasts = length end
				break
			end
		end
	end)
	if not ok then return nil end
	if found then return true, expires, lasts end
	if unknown then return nil end
	return false
end

-- Stand eines Vorrats: { kind, value, detail, applies, low }
-- Der Text einer Warnung. Bei den Waffensteinen richtet er sich nach der angelegten
-- Waffe und der Spezialisierung: Wetzstein, Gewichtsstein, Zauberöl oder Manaöl.
function Supplies.Text(kind)
	local info = kind.words and kind.words() or nil
	return info and info.text or kind.text
end

function Supplies.Check(kind)
	local level = playerLevel()
	local value, extra, older, info = kind.measure(level)
	-- auch ohne Anlass (Test, Platzieren) der Text zur angelegten Waffe
	if info == nil and kind.words then info = kind.words() end
	local stored = kindSettings(kind)
	local entry = { kind = kind, value = value, detail = extra, older = older, info = info, applies = value ~= nil }
	if value ~= nil and stored.enabled then
		if kind.missing then
			entry.low = value > 0
		else
			entry.low = value <= stored.at
			-- genug von einer schwächeren Sorte: nur ein Hinweis, kein Alarm
			if entry.low and (older or 0) > 0 and value + older > stored.at then
				entry.low, entry.weak = false, true
			end
		end
	end
	return entry
end

local function isShaman()
	if not UnitClass then return false end
	local _, class = UnitClass("player")
	return class == "SHAMAN"
end

local HIDDEN_INSTANCES = { party = true, raid = true, pvp = true, arena = true, scenario = true }
local function inGroupContent()
	if not IsInInstance then return false end
	local ok, inside, kind = pcall(IsInInstance)
	return ok and inside and HIDDEN_INSTANCES[kind] or false
end

-- In einer Schlachtzugsgruppe oder in einem Schlachtzug?
local function inRaid()
	if IsInRaid then
		local ok, raid = pcall(IsInRaid)
		if ok and raid == true then return true end
	end
	if IsInInstance then
		local ok, inside, kind = pcall(IsInInstance)
		if ok and inside and kind == "raid" then return true end
	end
	return false
end

local function inCombat()
	if InCombatLockdown and InCombatLockdown() then return true end
	if UnitAffectingCombat then
		local ok, fighting = pcall(UnitAffectingCombat, "player")
		if ok and fighting == true then return true end
	end
	return false
end

-- Darf gerade gewarnt werden? Ohne "kind" nur das, was für alle Vorräte gilt.
function Supplies.Allowed(kind)
	if not (settings and ready and isShaman()) then return false end
	if UnitIsDeadOrGhost then
		local ok, dead = pcall(UnitIsDeadOrGhost, "player")
		if ok and dead == true then return false end
	end
	if kind then
		local stored = kindSettings(kind)
		if stored.combatHide and inCombat() then return false end
		if stored.instanceHide and inGroupContent() then return false end
		if stored.instanceOnly and not inGroupContent() then return false end
		-- Raid-Verbrauchsgüter, Waffen- und Essensbuff: nur in einer Schlachtzugsgruppe oder einem Schlachtzug
		if kind.raidOnly and not inRaid() then return false end
		if ns.specAllows and not ns.specAllows({ s = stored }) then return false end
	end
	return true
end

local function detailText(entry)
	local kind, stored = entry.kind, kindSettings(entry.kind)
	if kind.missing then
		local label = entry.info and entry.info.label or kind.label
		if entry.detail and entry.detail ~= "" then return label .. ": " .. entry.detail end
		return label
	end
	local value = entry.value or 0
	if kind.percent then return ("%s: %d %%"):format(kind.label, value) end
	local text = ("%s: %d / %d"):format(entry.info and entry.info.label or kind.label, value, stored.at)
	if (entry.older or 0) > 0 then text = text .. (" (+%d %s)"):format(entry.older, L["weaker"]) end
	return text
end

-- Der Klang eines Vorrats: der eigene oder der ausgewählte (auch aus anderen Addons)
function Supplies.SoundFile(kind)
	local chosen = settings and settings.kinds[kind.key] and settings.kinds[kind.key].sound
	if chosen ~= nil and chosen ~= "" then return chosen end
	return MEDIA .. kind.sound
end

local function playKind(kind)
	lastAny = GetTime and GetTime() or 0
	if PlaySoundFile then pcall(PlaySoundFile, Supplies.SoundFile(kind), "Master") end
end
function Supplies.PlayKind(kind)
	lastAny = GetTime and GetTime() or 0
	ns.playSample(Supplies.SoundFile(kind))
end

-- Für diese Vorräte gibt es gemalte Bilder in drei Stilen: Media/<Stil>/supply_<Schlüssel>.png.
-- Eigene Vorräte haben keines und zeigen immer das Symbol ihres Gegenstands.
local SUPPLY_ART = { water = true, food = true, healing = true, mana = true, bandage = true, ankh = true, totems = true, hearth = true,
	repair = true, bags = true, stones = true, weaponstock = true, ammo = true, reagents = true, healthstone = true, shards = true }
-- Weitere Motive: für die Sorten der Waffenvorräte und der Munition, und zur Wahl bei eigenen Vorräten.
local EXTRA_ART = {
	{ "sharp", L["Sharpening stones"] }, { "blunt", L["Weightstones"] }, { "wizardoil", L["Wizard oil"] }, { "manaoil", L["Mana oil"] },
	{ "arrows", L["Arrows"] }, { "bullets", L["Bullets"] }, { "poison", L["Poison"] }, { "elixir", L["Elixir"] },
	{ "scroll", L["Scroll"] }, { "rune", L["Rune"] }, { "candle", L["Candle"] }, { "powder", L["Powder"] },
	{ "key", L["Key"] }, { "bomb", L["Bomb"] }, { "petfood", L["Pet food"] }, { "gem", L["Gem"] },
}
for _, entry in ipairs(EXTRA_ART) do SUPPLY_ART[entry[1]] = true end
local ART_FOLDERS = { wow = "Wow", art = "Art", simple = "Simple" }

-- Alle Motive mit ihrem Namen, für die Bildwahl eines eigenen Vorrats: erst die der eingebauten Vorräte, dann die weiteren.
function Supplies.Pictures()
	local list = {}
	for _, kind in ipairs(Supplies.KINDS) do
		if not kind.custom and SUPPLY_ART[kind.key] then list[#list + 1] = { kind.key, kind.label } end
	end
	for _, entry in ipairs(EXTRA_ART) do list[#list + 1] = { entry[1], entry[2] } end
	return list
end
Supplies.ART_ORDER = { "wow", "art", "simple", "item", "none" }
Supplies.ART_NAMES = { wow = L["WoW style"], art = L["Painted"], simple = L["Simple"], item = L["icon of the item"], none = L["no picture"] }

-- Das gemalte Bild eines Vorrats im gewählten Stil, oder nil: Dann zeigt die Warnung das Symbol des Gegenstands.
-- "info" nennt die Sorte, um die es gerade geht (Manaöl statt Wetzstein, Pfeile statt Kugeln).
-- Ein eigener Vorrat zeigt, was für ihn gewählt wurde: eines der Motive (im
-- gewählten Stil, sonst im WoW-Stil) oder eine eigene Datei; die zweite Antwort
-- sagt dann, ob es ein Symbol aus dem Spiel ist (quadratisch, mit Rand).
function Supplies.Picture(kind, info)
	if not kind then return nil end
	local folder = settings and ART_FOLDERS[settings.art or "wow"]
	if kind.custom then
		local chosen = kind.spec and kind.spec.picture
		if type(chosen) ~= "string" or chosen == "" then return nil end
		local motif = chosen:match("^supply:(%a+)$")
		if motif then
			if not SUPPLY_ART[motif] then return nil end
			return MEDIA .. (folder or "Wow") .. "\\supply_" .. motif .. ".png"
		end
		local asIcon = tonumber(chosen) ~= nil or chosen:lower():find("\\icons\\", 1, true) ~= nil
		return tonumber(chosen) or ns.picturePath(chosen), asIcon
	end
	if not folder then return nil end
	if info and info.art == false then return nil end -- Sorte ohne eigenes Bild: Symbol des Gegenstands
	local motif = info and info.art and SUPPLY_ART[info.art] and info.art or kind.art or kind.key
	if not SUPPLY_ART[motif] then return nil end
	return MEDIA .. folder .. "\\supply_" .. motif .. ".png"
end

-- Das Bild eines eigenen Vorrats: "" (Symbol des ersten Gegenstands), "supply:<Motiv>" oder ein Dateipfad.
function Supplies.SetCustomPicture(kind, value)
	if not (kind and kind.custom and kind.spec) then return end
	kind.spec.picture = type(value) == "string" and value or ""
	Supplies.Update()
end

-- Was vor dem Text steht, als ein Wert für die Auswahl im Optionsfenster
function Supplies.ArtChoice()
	if not settings.icons then return "none" end
	return ART_FOLDERS[settings.art or "wow"] and settings.art or (settings.art == "item" and "item") or "wow"
end
function Supplies.SetArtChoice(choice)
	if choice == "none" then
		settings.icons = false
	elseif Supplies.ART_NAMES[choice] then
		settings.icons = true
		settings.art = choice
	end
	Supplies.Update()
end

-- Bild des Vorrats: das Symbol eines passenden Gegenstands aus dem Spiel
function Supplies.Icon(kind)
	if type(kind.icon) == "number" then
		local lookup = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
		if lookup then
			local ok, icon = pcall(lookup, kind.icon)
			if ok and icon then return icon end
		end
		return "Interface\\Icons\\INV_Misc_QuestionMark"
	end
	return kind.icon
end

local function sharedMedia()
	if not LibStub then return nil end
	local ok, media = pcall(LibStub, "LibSharedMedia-3.0", true)
	return ok and media or nil
end

-- Zur Auswahl: die Klänge der Vorräte, die übrigen Klänge des Addons und
-- alles, was andere Addons bei LibSharedMedia angemeldet haben.
function Supplies.SoundChoices()
	local list, seen = {}, {}
	local function add(name, file)
		if file ~= nil and file ~= "" and not seen[file] then
			list[#list + 1] = { name = name, file = file }
			seen[file] = true
		end
	end
	-- Ein Klang, den es auch für die Alarme gibt, trägt dessen Namen (er steht weiter unten).
	for _, kind in ipairs(Supplies.KINDS) do
		if not kind.sharedSound then add(kind.label, MEDIA .. kind.sound) end
	end
	for _, sound in ipairs(ns.SOUNDS or {}) do add(sound.name, sound.file) end
	local media = sharedMedia()
	if media then
		local ok, names = pcall(media.List, media, "sound")
		if ok and type(names) == "table" then
			for _, name in ipairs(names) do
				local fetched, file = pcall(media.Fetch, media, "sound", name, true)
				local usable = fetched and (type(file) == "string" and file ~= "" or type(file) == "number" and file > 1)
				if usable and name ~= "None" then add(name, file) end
			end
		end
	end
	return list
end

-- Die eigenen Klänge bei LibSharedMedia anmelden, damit andere Addons sie auch anbieten können.
local function registerSounds()
	local media = sharedMedia()
	if not (media and media.Register) then return end
	for _, kind in ipairs(Supplies.KINDS) do
		if not kind.sharedSound then pcall(media.Register, media, "sound", "ShamanAlerts: " .. kind.text, MEDIA .. kind.sound) end
	end
	for _, sound in ipairs(ns.SOUNDS or {}) do
		if type(sound.file) == "string" and sound.file:find(ADDON_NAME, 1, true) then
			pcall(media.Register, media, "sound", "ShamanAlerts: " .. sound.name, sound.file)
		end
	end
end

-------------------------------------------------------------------------------
-- Anzeige
-------------------------------------------------------------------------------

local function fontPath()
	if ns.resolveFont then
		local ok, path = pcall(ns.resolveFont)
		if ok and type(path) == "string" and path ~= "" then return path end
	end
	return STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
end

local function setFont(fontString, size)
	local ok = pcall(fontString.SetFont, fontString, fontPath(), size, "THICKOUTLINE")
	if not ok or not fontString:GetFont() then
		pcall(fontString.SetFont, fontString, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "THICKOUTLINE")
	end
end

local function line(index)
	local fontString = lines[index]
	if not fontString then
		fontString = frame:CreateFontString(nil, "OVERLAY")
		fontString:SetPoint("TOP", index == 1 and frame or lines[index - 1], index == 1 and "TOP" or "BOTTOM", 0, index == 1 and 0 or -4)
		fontString.icon = frame:CreateTexture(nil, "ARTWORK")
		fontString.icon:SetPoint("RIGHT", fontString, "LEFT", -8, 0)
		if fontString.icon.SetTexCoord then fontString.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
		lines[index] = fontString
	end
	setFont(fontString, settings.size)
	fontString.icon:SetSize(settings.size, settings.size)
	return fontString
end

local function position()
	frame:ClearAllPoints()
	frame:SetPoint("TOP", UIParent, "TOP", settings.x, settings.y)
end

function Supplies.Update()
	if not (settings and frame) then return end
	local now = GetTime and GetTime() or 0
	if (loading or now < quietUntil) and not (unlocked or (testUntil and now < testUntil)) then return end
	local shown, due = {}, nil
	local pulsing, poll = false, false
	local testing = testUntil ~= nil and now < testUntil
	local preview = unlocked or testing
	local measured = preview and {} or nil
	warning = {}
	for _, kind in ipairs(Supplies.KINDS) do
		local stored = settings.kinds[kind.key] or kindSettings(kind)
		local allowed = stored.enabled and Supplies.Allowed(kind)
		if allowed and kind.poll then poll = true end
		local entry = allowed and Supplies.Check(kind)
		if measured then measured[kind] = entry end
		local state = entry and (entry.low and "low" or entry.weak and "weak") or nil
		if wasLow[kind.key] ~= state then
			played[kind.key], lastPlayed[kind.key] = 0, nil -- neu aufgetaucht: Klänge zählen von vorn
		end
		wasLow[kind.key] = state
		if state then
			-- Ein Hinweis auf eine schwächere Sorte klingt nur einmal.
			local limit = state == "weak" and 1 or stored.repeats
			local count, last = played[kind.key] or 0, lastPlayed[kind.key]
			local done = limit > 0 and count >= limit
			if state == "low" then warning[#warning + 1] = entry end
			-- Auf Wunsch verschwindet der Text, wenn nach dem letzten Klang der Abstand um ist.
			local hidden = done and stored.hideAfter and (not settings.sound or last == nil or now - last >= stored.interval)
			if not hidden then
				shown[#shown + 1] = entry
				if state == "low" then pulsing = true end
			end
			if not done and not due and (last == nil or now - last >= stored.interval) then due = kind end
		end
	end
	-- Nur sichtbare Warnungen jede Sekunde prüfen. Buffs können auch ohne
	-- Ereignis ablaufen, deshalb bei Bedarf alle fünf Sekunden nachsehen.
	local interval = #shown > 0 and 1 or poll and 5 or nil
	if pollDriver.interval ~= interval then
		pollDriver.interval, pollDriver.elapsed = interval, 0
		pollDriver:SetShown(interval ~= nil)
	end
	if testing or (unlocked and #shown == 0) then
		local kinds = Supplies.KINDS
		shown = {}
		for _, kind in ipairs(kinds) do
			if kindSettings(kind).enabled then shown[#shown + 1] = measured[kind] or Supplies.Check(kind) end
		end
		-- Nichts eingeschaltet: als Beispiel der Vorrat, der im Optionsfenster gewählt ist
		local sample = (testKind and Supplies.KINDS[testKind.key] == testKind and testKind) or Supplies.KINDS[1]
		if #shown == 0 then shown[1] = Supplies.Check(sample) end
	end
	-- Beim Testen und Platzieren liegt die Warnung über allem, auch über dem
	-- Optionsfenster, das sonst die Bildschirmmitte verdecken kann.
	local strata = preview and "FULLSCREEN_DIALOG" or "HIGH"
	if frame.strata ~= strata then
		frame.strata = strata
		frame:SetFrameStrata(strata)
	end

	local width = 200
	for index, entry in ipairs(shown) do
		local fontString = line(index)
		local color = entry.kind.color
		if entry.weak then
			-- nur ein Hinweis: kleiner und blasser
			local size = math.max(14, math.floor(settings.size * 0.55 + 0.5))
			setFont(fontString, size)
			fontString.iconSize = size
			fontString:SetTextColor(color[1] * 0.8, color[2] * 0.8, color[3] * 0.8)
			fontString:SetText(L["%s: only a weaker kind left (%d)"]:format(entry.info and entry.info.label or entry.kind.label, entry.older or 0))
		else
			fontString:SetTextColor(color[1], color[2], color[3])
			fontString:SetText(entry.info and entry.info.text or entry.kind.text)
		end
		fontString:Show()
		-- Ein gemaltes Bild hat einen durchsichtigen Rand und darf deshalb größer sein als ein Symbol.
		local picture, asIcon = Supplies.Picture(entry.kind, entry.info)
		local iconSize = fontString.iconSize or settings.size
		fontString.iconSize = nil
		if picture and asIcon then
			-- ein Symbol aus dem Spiel, für einen eigenen Vorrat gewählt
			fontString.icon:SetTexture(picture)
			if fontString.icon.SetTexCoord then fontString.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
			fontString.icon:SetSize(iconSize, iconSize)
		elseif picture then
			fontString.icon:SetTexture(picture)
			if fontString.icon.SetTexCoord then fontString.icon:SetTexCoord(0, 1, 0, 1) end
			fontString.icon:SetSize(math.floor(iconSize * 1.5 + 0.5), math.floor(iconSize * 1.5 + 0.5))
		else
			fontString.icon:SetTexture(Supplies.Icon(entry.info and entry.info.icon and entry.info or entry.kind))
			if fontString.icon.SetTexCoord then fontString.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93) end
			fontString.icon:SetSize(iconSize, iconSize)
		end
		fontString.icon:SetShown(settings.icons)
		width = math.max(width, fontString:GetStringWidth() or 0)
	end
	for index = #shown + 1, #lines do
		lines[index]:Hide()
		lines[index].icon:Hide()
	end

	local parts = {}
	for _, entry in ipairs(shown) do parts[#parts + 1] = detailText(entry) end
	local subSize = math.max(12, math.floor(settings.size / 3 + 0.5))
	setFont(detail, subSize)
	detail:ClearAllPoints()
	detail:SetPoint("TOP", lines[#shown] or frame, #shown > 0 and "BOTTOM" or "TOP", 0, -6)
	detail:SetText(unlocked and L["Drag to move, then click \"Place\" again"] or table.concat(parts, "   ·   "))
	frame:SetSize(width, math.max(1, #shown) * (settings.size + 4) + subSize + 16)
	frame.backdrop:SetShown(unlocked)
	frame:EnableMouse(unlocked)
	frame:SetShown(#shown > 0)

	-- Pulsieren nur bei echten Warnungen, nicht bei Hinweisen
	if frame.pulse then
		pcall(function()
			if settings.pulse and (pulsing or preview) then
				if not frame.pulse:IsPlaying() then frame.pulse:Play() end
			else
				frame.pulse:Stop()
				frame:SetAlpha(1)
			end
		end)
	end

	-- Klang: sofort, wenn etwas neu knapp wird, danach im Abstand des Vorrats,
	-- so oft wie eingestellt. Zwei Vorräte klingen nicht gleichzeitig.
	if not testing and settings.sound and due and (lastAny == nil or now - lastAny >= SOUND_GAP) then
		played[due.key] = (played[due.key] or 0) + 1
		lastPlayed[due.key] = now
		playKind(due)
	end
	if ns.RefreshSupplyOptions then ns.RefreshSupplyOptions() end
end

function Supplies.Warnings() return warning end

function Supplies.SetUnlocked(value)
	unlocked = value and true or false
	if frame then frame:SetMovable(unlocked) end
	Supplies.Update()
end

function Supplies.IsUnlocked() return unlocked end

-- Zeigt die eingeschalteten Warnungen sechs Sekunden lang, mit dem Klang der ersten.
-- Für einen Vorrat allein: nur sein Klang.
-- "sample": der im Optionsfenster gewählte Vorrat; ihn zeigt der Test, wenn keine Warnung eingeschaltet ist.
function Supplies.Test(sample)
	testKind = type(sample) == "table" and sample or nil
	testUntil = (GetTime and GetTime() or 0) + 6
	Supplies.Update()
	local sounded = false
	for _, kind in ipairs(Supplies.KINDS) do
		if kindSettings(kind).enabled then
			Supplies.PlayKind(kind)
			sounded = true
			break
		end
	end
	if not sounded and testKind then Supplies.PlayKind(testKind) end
	if C_Timer and C_Timer.After then C_Timer.After(6.1, Supplies.Update) end
end

function Supplies.Reset()
	if not settings then return end
	local custom = type(settings.custom) == "table" and settings.custom or {}
	for key in pairs(settings) do settings[key] = nil end
	for key, value in pairs(DEFAULTS) do settings[key] = value end
	settings.kinds = {}
	settings.custom = custom -- eigene Vorräte bleiben, nur ihre Einstellungen gehen zurück
	settings.migrated265 = true
	rebuildKinds()
	for _, kind in ipairs(Supplies.KINDS) do kindSettings(kind) end
	if frame then position() end
	Supplies.Update()
end

-------------------------------------------------------------------------------
-- Start
-------------------------------------------------------------------------------

function Supplies.Init(db)
	wasLow, played, lastPlayed = {}, {}, {}
	db.supplies = type(db.supplies) == "table" and db.supplies or {}
	settings = db.supplies
	for key, value in pairs(DEFAULTS) do
		if type(settings[key]) ~= type(value) then settings[key] = value end
	end
	if type(settings.kinds) ~= "table" then settings.kinds = {} end
	if type(settings.custom) ~= "table" then settings.custom = {} end
	Supplies.Migrate265(settings)
	settings.levelRevision = nil -- aus der einen Version mit der Stufenregel
	rebuildKinds()
	for _, kind in ipairs(Supplies.KINDS) do kindSettings(kind) end
	settings.combatHide, settings.instanceHide, settings.interval = nil, nil, nil -- steht jetzt je Vorrat
	Supplies.settings = settings
	if ns.Buffs and ns.Buffs.Init then pcall(ns.Buffs.Init) end

	if not frame then
		registerSounds()
		frame = CreateFrame("Frame", "ShamanAlertsSupplies", UIParent)
		frame:SetFrameStrata("HIGH")
		frame.strata = "HIGH"
		frame:SetClampedToScreen(true)
		frame:RegisterForDrag("LeftButton")
		frame:Hide()
		frame.backdrop = frame:CreateTexture(nil, "BACKGROUND")
		frame.backdrop:SetAllPoints(frame)
		frame.backdrop:SetColorTexture(0.2, 0.6, 1, 0.25)
		frame.backdrop:Hide()
		detail = frame:CreateFontString(nil, "OVERLAY")
		detail:SetTextColor(1, 0.85, 0.2)
		frame:SetScript("OnDragStart", function(self)
			if unlocked then self:StartMoving() end
		end)
		frame:SetScript("OnDragStop", function(self)
			self:StopMovingOrSizing()
			local centerX = self:GetCenter()
			local parentX = UIParent:GetCenter()
			local top, parentTop = self:GetTop(), UIParent:GetTop()
			if centerX and parentX and top and parentTop then
				settings.x = math.floor(centerX - parentX + 0.5)
				settings.y = math.floor(top - parentTop + 0.5)
			end
			position()
		end)
		-- Pulsieren wie ein Alarm
		local ok, pulse = pcall(frame.CreateAnimationGroup, frame)
		if ok and pulse then
			pcall(function()
				pulse:SetLooping("BOUNCE")
				local fade = pulse:CreateAnimation("Alpha")
				fade:SetFromAlpha(1)
				fade:SetToAlpha(0.35)
				fade:SetDuration(0.6)
				fade:SetSmoothing("IN_OUT")
				frame:SetScript("OnHide", function() pulse:Stop() end)
				frame.pulse = pulse
			end)
		end
		pollDriver = CreateFrame("Frame")
		pollDriver:Hide()
		pollDriver:SetScript("OnUpdate", function(self, elapsed)
			self.elapsed = self.elapsed + elapsed
			if self.elapsed >= self.interval then
				self.elapsed = 0
				Supplies.Update()
			end
		end)
		local events = CreateFrame("Frame")
		for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "GROUP_ROSTER_UPDATE", "PLAYER_LEVEL_UP", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED",
			"UPDATE_INVENTORY_DURABILITY", "SPELLS_CHANGED", "ZONE_CHANGED_NEW_AREA", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST",
			"PLAYER_LEAVING_WORLD", "LOADING_SCREEN_ENABLED", "LOADING_SCREEN_DISABLED", "PLAYER_EQUIPMENT_CHANGED", "WEAPON_ENCHANT_CHANGED" }) do
			pcall(events.RegisterEvent, events, event)
		end
		events:SetScript("OnEvent", function(_, event)
			if event == "PLAYER_LEAVING_WORLD" or event == "LOADING_SCREEN_ENABLED" then
				loading = true
				return
			end
			if event == "PLAYER_ENTERING_WORLD" or event == "LOADING_SCREEN_DISABLED" then
				loading = false
				quietUntil = (GetTime and GetTime() or 0) + QUIET_AFTER_LOADING
				if ready and C_Timer and C_Timer.After then C_Timer.After(QUIET_AFTER_LOADING + 0.1, Supplies.Update) end
			end
			if event == "PLAYER_REGEN_ENABLED" and C_Timer and C_Timer.After then
				-- Kampfende kommt beim Betreten eines Dungeons oft vor dem Ladebildschirm:
				-- kurz warten, ob einer folgt.
				C_Timer.After(1.5, Supplies.Update)
				return
			end
			if event == "PLAYER_ENTERING_WORLD" and not ready then
				-- Das Gepäck ist beim Betreten der Welt noch nicht ganz geladen.
				if C_Timer and C_Timer.After then
					C_Timer.After(QUIET_AFTER_LOADING + 0.1, function()
						ready = true
						Supplies.Update()
					end)
				else
					ready = true
				end
				return
			end
			if event == "PLAYER_LEVEL_UP" and C_Timer and C_Timer.After then
				C_Timer.After(1, Supplies.Update) -- die neue Stufe steht erst einen Moment später fest
				return
			end
			Supplies.Update()
		end)
		Supplies.frame = frame
	end
	position()
	Supplies.Update()
end

-- Für die Tests: als wäre das Gepäck geladen
function Supplies.MarkReady()
	ready = true
end

-------------------------------------------------------------------------------
-- Befehle: /sha supplies
-------------------------------------------------------------------------------

local function onOff(word)
	word = (word or ""):lower()
	if word == "on" or word == "an" or word == "1" or word == "true" then return true end
	if word == "off" or word == "aus" or word == "0" or word == "false" then return false end
	return nil
end

-- "immer wieder alle 10 s" oder "3× alle 10 s"
function Supplies.RepeatText(stored)
	local times = stored.repeats == 0 and L["again and again"] or ("%d×"):format(stored.repeats)
	return L["sound %s, every %d s"]:format(times, stored.interval)
end

local function printStatus()
	local msg = ns.msg or print
	msg(L["Supplies: sounds %s, pulsing %s."], settings.sound and L["on"] or L["off"], settings.pulse and L["on"] or L["off"])
	for _, kind in ipairs(Supplies.KINDS) do
		local entry, stored = Supplies.Check(kind), kindSettings(kind)
		local state
		if not stored.enabled then
			state = L["off"]
		elseif not entry.applies then
			state = L["not for this character or level"]
		elseif entry.low then
			state = L["warns now"]
		elseif entry.weak then
			state = L["only a weaker kind"]
		else
			state = L["enough"]
		end
		local limit = kind.missing and "" or (kind.percent and (" (" .. L["at most"] .. " " .. stored.at .. " %)") or (" (" .. L["at most"] .. " " .. stored.at .. ")"))
		local places = {}
		if stored.combatHide then places[#places + 1] = L["Only out of combat"] end
		if stored.instanceHide then places[#places + 1] = L["Not in instances"] end
		if stored.instanceOnly then places[#places + 1] = L["Only in instances"] end
		if stored.specs ~= "" and ns.specText then places[#places + 1] = L["only as %s"]:format(ns.specText({ s = stored })) end
		places[#places + 1] = Supplies.RepeatText(stored)
		if stored.hideAfter then places[#places + 1] = L["text hides after the last sound"] end
		state = state .. " (" .. table.concat(places, ", ") .. ")"
		msg("  %s [%s]%s: %s – %s", Supplies.Text(kind), kind.key, limit, entry.applies and detailText(entry) or "-", state)
	end
end

local function supplyCommand(rest)
	if not settings then return end
	local msg = ns.msg or print
	local word, value = (rest or ""):match("^%s*(%S*)%s*(.-)%s*$")
	word = (word or ""):lower()
	if word == "" or word == "status" then
		return printStatus()
	elseif word == "test" then
		return Supplies.Test()
	elseif word == "move" or word == "place" then
		Supplies.SetUnlocked(not unlocked)
		return msg(unlocked and L["Supplies warning unlocked: drag it with the mouse, then /sha supplies move again."] or L["Supplies warning locked."])
	elseif word == "sound" or word == "pulse" or word == "combat" or word == "instances" then
		local flag = onOff(value)
		if flag == nil then return msg(L["Please enter on or off."]) end
		if word == "sound" or word == "pulse" then
			settings[word] = flag
		else
			-- ohne Vorrat: für alle auf einmal
			for _, kind in ipairs(Supplies.KINDS) do
				kindSettings(kind)[word == "combat" and "combatHide" or "instanceHide"] = not flag
			end
		end
		Supplies.Update()
		return printStatus()
	end
	if word == "new" then
		local kind = Supplies.AddCustom(value)
		if not kind then return msg(L["At most %d own supplies."], Supplies.MAX_CUSTOM) end
		msg(L["Own supply \"%s\" created (key %s). Add its items with /sha supplies %s items <names, IDs or links>."], kind.text, kind.key, kind.key)
		if ns.RefreshOptions then ns.RefreshOptions() end
		return
	elseif word == "delete" then
		local kind = Supplies.KINDS[(value or ""):lower()]
		if not (kind and kind.custom) then return msg(L["Only own supplies can be deleted."]) end
		Supplies.DeleteCustom(kind)
		if ns.RefreshOptions then ns.RefreshOptions() end
		return msg(L["Own supply \"%s\" deleted."], kind.text)
	end
	local kind = Supplies.KINDS[word]
	if not kind then
		local keys = {}
		for _, entry in ipairs(Supplies.KINDS) do keys[#keys + 1] = entry.key end
		return msg(L["Unknown supply. Available: %s."], table.concat(keys, ", "))
	end
	local stored = kindSettings(kind)
	local textOption, textValue = (value or ""):match("^(%a+)%s+(.+)$")
	if kind.custom and textOption and (textOption:lower() == "items" or textOption:lower() == "text") then
		if textOption:lower() == "text" then
			Supplies.SetCustomText(kind, textValue)
		else
			local missing = Supplies.SetCustomItems(kind, textValue)
			if #missing > 0 then msg(L["Not found: %s. Enter an ID or a link instead (shift-click the item)."], table.concat(missing, ", ")) end
		end
		if ns.RefreshOptions then ns.RefreshOptions() end
		return printStatus()
	end
	local option, optionValue = (value or ""):lower():match("^(%a+)%s+(%S+)$")
	if option == "combat" or option == "instances" or option == "hide" or option == "inside" then
		local flag = onOff(optionValue)
		if flag == nil then return msg(L["Please enter on or off."]) end
		if option == "hide" then
			stored.hideAfter = flag
		elseif option == "inside" then
			stored.instanceOnly = flag
			if flag then stored.instanceHide = false end
		else
			if option == "instances" and not flag then stored.instanceOnly = false end
			stored[option == "combat" and "combatHide" or "instanceHide"] = not flag
		end
		Supplies.Update()
		return printStatus()
	elseif option == "spec" then
		-- "all" oder Anfänge der Namen, durch Komma getrennt: spec ele,enh
		local list = {}
		if optionValue ~= "all" and optionValue ~= "alle" then
			for part in optionValue:gmatch("[^,]+") do
				local match
				for _, spec in ipairs(ns.SPECS or {}) do
					if #part >= 3 and spec:sub(1, #part) == part then match = spec end
				end
				if not match then return msg(L["Please enter all or elemental, enhancement, restoration, separated by commas."]) end
				list[#list + 1] = match
			end
		end
		local keep = {}
		for _, spec in ipairs(ns.SPECS or {}) do
			for _, chosen in ipairs(list) do
				if chosen == spec then keep[#keep + 1] = spec break end
			end
		end
		stored.specs = (#keep == 0 or #keep == #(ns.SPECS or {})) and "" or table.concat(keep, ",")
		Supplies.Update()
		if ns.RefreshOptions then ns.RefreshOptions() end
		return printStatus()
	elseif option == "repeat" or option == "interval" then
		local number = tonumber(optionValue)
		local low, high = option == "repeat" and 0 or 5, option == "repeat" and 20 or 120
		if not number or number < low or number > high then return msg(L["Please enter a number from %d to %d."], low, high) end
		stored[option == "repeat" and "repeats" or "interval"] = math.floor(number)
		Supplies.Update()
		return printStatus()
	end
	local flag, number = onOff(value), tonumber((value or ""):gsub(",", "."), 10)
	if flag ~= nil then
		Supplies.SetEnabled(kind, flag)
	elseif number and not kind.missing and number >= 0 and number <= kind.max then
		stored.at = math.floor(number)
		Supplies.SetEnabled(kind, true)
	else
		return msg(kind.missing and L["Please enter on or off."] or (L["Please enter on, off or a number from 0 to %d."]):format(kind.max))
	end
	Supplies.Update()
	printStatus()
end

if ns.commands then
	ns.commands.supplies = supplyCommand
	ns.commands.vorrat = supplyCommand
	ns.commands["vorräte"] = supplyCommand
end

Supplies.internals = { DRINKS = DRINKS, HEALING = HEALING, MANA = MANA, FOOD = FOOD, BANDAGES = BANDAGES, LADDER = LADDER, TOTEMS = TOTEMS, countFor = countFor }
