-- ShamanAlerts (WoW Forever, Interface 16001)
--
-- Zeigt Texturen für Schamanen-Ereignisse. Diese Alarme sind eingebaut:
--   * Waffe des Mahlstroms hat eine einstellbare Stapelzahl erreicht.
--   * Auf dem Ziel fehlt der eigene Flammenschock.
--   * Auf dem Schamanen selbst fehlt das Schild (Blitzschlag- oder Wasserschild).
--   * Auf der Waffe fehlt die Verzauberung (Windzorn, Flammenzunge usw.). Das
--     fragt das Addon direkt ab, dafür braucht es keinen AuraContainer.
--   * Sturmschlag ist bereit. Auch das fragt das Addon direkt ab.
--   * Erdschock ist bereit und Flammenschock muss nicht erneuert werden.
--   * Feuernova ist bereit.
--   * Freizaubern oder Schlaghagel ist aktiv.
--   * Kochendes Blut (Orcs) oder Berserker (Trolle) ist bereit.
-- Die Totem-Leiste steht in Totems.lua, das Optionsfenster in Options.lua.
--
-- Im Kampf darf ein Addon auf Forever keine Auren lesen. Beide Anzeigen laufen
-- deshalb über Blizzards AuraContainer, ohne dass das Addon die Auren selbst
-- liest:
--   * Stapel: Das Spiel schreibt die Stapelzahl in eine unsichtbare Leiste. Die
--     Textur hängt am Ende der Füllung, ein Ausschnitt lässt sie erst sichtbar
--     werden, wenn die Leiste voll ist.
--   * Fehlt: Ein Container wird so breit wie die Textur, sobald der Debuff da
--     ist, und schiebt damit den sichtbaren Ausschnitt von der Textur weg.

local ADDON_NAME, ns = ...
local L = ns.L
ns = type(ns) == "table" and ns or {}
local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
local TAG = "|cff4db8ffShamanAlerts|r: "

local CONTAINER_ADDON = "Blizzard_AuraContainer"
local CONTAINER_TEMPLATE = "CustomAuraContainerTemplate"
local HOST_TEMPLATE = "DisableUntrustedLayoutScriptsTemplate"
local STEP_GAP = 8 -- Sicherheitsabstand, damit unter der Schwelle nichts hereinragt

-------------------------------------------------------------------------------
-- Texturen und Sounds
-------------------------------------------------------------------------------

-- Die Grafiken des Addons: gemalte Bilder mit eigenen Farben. "colored" heißt:
-- Das Bild enthält eigene Farben. Erst eine ausdrückliche Farbwahl ersetzt sie.
-- Ein dritter Wert im Eintrag nennt die Zahl der Teile: Dann gibt es neben dem
-- ganzen Bild die Dateien <Name>_1.png bis <Name>_<Zahl>.png, jede so groß wie
-- das ganze Bild und nur mit ihrem Teil gefüllt. Ein Stapel-Alarm setzt das
-- Bild daraus Stapel für Stapel zusammen.
-- Ein Eintrag mit "blend" legt die Überblendung für Auto fest. Wer etwas anderes zeigen
-- will, trägt im Optionsfenster den Pfad einer eigenen Datei ein.
local TEXTURES = {}
local CATEGORY_ART = { name = L["Painted"], keys = {} }
local CATEGORY_WOW = { name = L["WoW style"], keys = {} }
local TEXTURE_CATEGORIES = { CATEGORY_ART, CATEGORY_WOW, { name = L["Simple"], keys = {} }, { name = L["In parts"], keys = {} } }

local function registerTextures(category, folder, prefix, entries, colored, blend)
	for _, entry in ipairs(entries) do
		local key = prefix .. entry[1]:lower()
		TEXTURES[key] = { name = entry[2], path = MEDIA .. folder .. "\\" .. entry[1] .. ".png", colored = colored, blend = blend }
		if entry[3] then
			TEXTURES[key].parts = entry[3]
			TEXTURES[key].partPath = MEDIA .. folder .. "\\" .. entry[1] .. "_%d.png"
		end
		table.insert(category.keys, key)
	end
end

-- Gemalte Grafiken mit eigenen Farben. Sie werden normal deckend gezeigt.
registerTextures(CATEGORY_ART, "Art", "art_", {
	{ "orb", L["Lightning orb"] },
	{ "bolt", L["Lightning bolt"] },
	{ "storm_ring", L["Lightning ring"] },
	{ "flame", L["Flame"] },
	{ "fire_ring", L["Fire ring"] },
	{ "lightning_shield", L["Lightning Shield"] },
	{ "water_shield", L["Water Shield"] },
	{ "windfury_weapon", L["Windfury Weapon"] },
	{ "flametongue_weapon", L["Flametongue Weapon"] },
	{ "chain_lightning", L["Chain Lightning"] },
	{ "lightning_arc", L["Lightning arc"] },
	{ "lightning_burst", L["Lightning star"] },
	{ "spark", L["Spark"] },
	{ "thunder_cloud", L["Thundercloud"] },
	{ "fireball", L["Fireball"] },
	{ "lava_burst", L["Lava Burst"] },
	{ "flame_crescent", L["Flame arc"] },
	{ "ember_swirl", L["Ember swirl"] },
	{ "spirit_flame", L["Spirit flame"] },
	{ "frost_shard", L["Ice crystals"] },
	{ "earth_rock", L["Chunk of earth"] },
	{ "water_drop", L["Water drop"] },
	{ "wind_swirl", L["Wind swirl"] },
	{ "spirit_wolf", L["Ghost Wolf"] },
	{ "totem_fire", L["Fire totem"] },
	{ "totem_earth", L["Earth totem"] },
	{ "totem_water", L["Water totem"] },
	{ "totem_air", L["Air totem"] },
	-- Schamane
	{ "stormstrike", L["Stormstrike"] },
	{ "earth_shock", L["Earth Shock"] },
	{ "earth_shock_crack", L["Earth Shock: Lightning crack"] },
	{ "earth_shock_burst", L["Earth Shock: Explosion"] },
	{ "earth_shock_impact", L["Earth Shock: Shockwave"] },
	{ "earth_shock_spikes", L["Earth Shock: Rock spikes"] },
	{ "earth_shock_fist", L["Earth Shock: Stone fist"] },
	{ "flame_shock_burst", L["Flame Shock: Explosion"] },
	{ "fire_shock_ball", L["Flame Shock: Fireball"] },
	{ "fire_shock_comet", L["Flame Shock: Comet"] },
	{ "fire_shock_blast", L["Flame Shock: Impact"] },
	{ "fire_shock_core", L["Flame Shock: Lava orb"] },
	{ "fire_shock_spiral", L["Flame Shock: Fire spiral"] },
	{ "fire_shock_skull", L["Flame Shock: Fire face"] },
	{ "shock_zap", L["Shock: Lightning bolt"] },
	{ "shock_bolt", L["Shock: Lightning strike"] },
	{ "shock_strike", L["Shock: Impact"] },
	{ "shock_burst", L["Shock: Discharge"] },
	{ "shock_orb", L["Shock: Electric orb"] },
	{ "shock_ring", L["Shock: Lightning ring"] },
	{ "storm_strike_axes", L["Stormstrike: Crossed axes"] },
	{ "storm_strike_slash", L["Stormstrike: Lightning slashes"] },
	{ "storm_strike_blade", L["Stormstrike: Axe blow"] },
	{ "storm_strike_hammer", L["Stormstrike: Maces"] },
	{ "storm_strike_fist", L["Stormstrike: Lightning fist"] },
	{ "storm_strike_vortex", L["Stormstrike: Storm vortex"] },
	{ "clearcast_orb", L["Clearcasting: Mana orb"] },
	{ "clearcast_star", L["Clearcasting: Star"] },
	{ "clearcast_crystal", L["Clearcasting: Crystal"] },
	{ "clearcast_drop", L["Clearcasting: Mana drop"] },
	{ "clearcast_swirl", L["Clearcasting: Mana ring"] },
	{ "clearcast_eye", L["Clearcasting: Spirit eye"] },
	{ "flurry_slashes", L["Flurry: Slashes"] },
	{ "flurry_claws", L["Flurry: Claws"] },
	{ "flurry_whirl", L["Flurry: Blade whirl"] },
	{ "flurry_axes", L["Flurry: Axes"] },
	{ "flurry_fists", L["Flurry: Fists"] },
	{ "flurry_burst", L["Flurry: Hail of blows"] },
	{ "blood_fury_fist", L["Blood Fury: Fist"] },
	{ "blood_fury_drop", L["Blood Fury: Blood drop"] },
	{ "blood_fury_roar", L["Blood Fury: War mask"] },
	{ "blood_fury_axes", L["Blood Fury: War axes"] },
	{ "blood_fury_aura", L["Blood Fury: Flame of wrath"] },
	{ "blood_fury_sigil", L["Blood Fury: War sigil"] },
	{ "berserking_troll", L["Berserking: Troll grimace"] },
	{ "berserking_mask", L["Berserking: Voodoo mask"] },
	{ "berserking_spears", L["Berserking: Spears"] },
	{ "berserking_heart", L["Berserking: Racing heart"] },
	{ "berserking_frenzy", L["Berserking: Frenzy"] },
	{ "berserking_tusks", L["Berserking: Tusks"] },
	{ "frost_shock", L["Frost Shock"] },
	{ "healing_wave", L["Healing Wave"] },
	{ "chain_heal", L["Chain Heal"] },
	{ "bloodlust", L["Bloodlust"] },
	{ "ankh", L["Ankh"] },
	{ "rockbiter_weapon", L["Rockbiter Weapon"] },
	{ "frostbrand_weapon", L["Frostbrand Weapon"] },
	{ "earth_shield", L["Earth Shield"] },
	{ "ghost_wolf", L["Ghost Wolf, running"] },
	{ "mana_tide", L["Mana Tide"] },
	-- Bögen und Ringe zum Einrahmen
	{ "water_crescent", L["Water arc"] },
	{ "wind_crescent", L["Wind arc"] },
	{ "earth_crescent", L["Earth arc"] },
	{ "frost_ring", L["Frost ring"] },
	{ "water_ring", L["Water ring"] },
	{ "wind_ring", L["Wind ring"] },
	-- allgemeine Zeichen
	{ "warning", L["Exclamation mark"] },
	{ "skull", L["Skull"] },
	{ "heart", L["Heart"] },
	{ "hourglass", L["Hourglass"] },
	{ "eye", L["Eye"] },
	{ "crossed_swords", L["Crossed swords"] },
	-- Magieschulen
	{ "arcane_orb", L["Arcane orb"] },
	{ "shadow_orb", L["Shadow orb"] },
	{ "holy_light", L["Holy Light"] },
	{ "nature_leaf", L["Nature leaf"] },
	{ "poison_drop", L["Poison drop"] },
	{ "snowflake", L["Snowflake"] },
	-- Zorn des Scharfsehers, Schnelligkeit der Natur, Totem der Manaquelle
	{ "farseer_mask", L["Rage of the Farseer"] .. ": " .. L["Mask"] },
	{ "farseer_wolf", L["Rage of the Farseer"] .. ": " .. L["Wolf"] },
	{ "farseer_storm", L["Rage of the Farseer"] .. ": " .. L["Storm"] },
	{ "swiftness_feather", L["Nature's Swiftness"] .. ": " .. L["Feather"] },
	{ "swiftness_hourglass", L["Nature's Swiftness"] .. ": " .. L["Hourglass"] },
	{ "swiftness_bolt", L["Nature's Swiftness"] .. ": " .. L["Lightning bolt"] },
	{ "manatide_totem", L["Mana Tide Totem"] .. ": " .. L["Totem"] },
	{ "manatide_wave", L["Mana Tide Totem"] .. ": " .. L["Wave"] },
	{ "manatide_bowl", L["Mana Tide Totem"] .. ": " .. L["Bowl"] },
	-- Springflut und Wasserschild
	{ "riptide_wave", L["Riptide"] .. ": " .. L["Wave"] },
	{ "riptide_spiral", L["Riptide"] .. ": " .. L["Spiral"] },
	{ "riptide_ring", L["Riptide"] .. ": " .. L["Ring"] },
	{ "watershield_bubble", L["Water Shield"] .. ": " .. L["Bubble"] },
	{ "watershield_orbs", L["Water Shield"] .. ": " .. L["Orbs"] },
	{ "watershield_crest", L["Water Shield"] .. ": " .. L["Crest"] },
	-- dieselben Alarme wie im WoW-Stil (2.69.0)
	{ "maelstrom_vortex", L["Maelstrom: Storm vortex"] },
	{ "maelstrom_weapon", L["Maelstrom: Mace"] },
	{ "firenova_ring", L["Fire Nova: Fire ring"] },
	{ "firenova_totem", L["Fire Nova: Totem"] },
	{ "interrupt_fist", L["Interrupt: Stone fist"] },
	{ "interrupt_rune", L["Interrupt: Shattered rune"] },
	{ "purge_shatter", L["Purge"] .. ": " .. L["Shattered shield"] },
	{ "purge_grasp", L["Purge"] .. ": " .. L["Lightning hand"] },
	{ "totemrange_fading", L["Totem range"] .. ": " .. L["Fading totem"] },
	{ "totemrange_tether", L["Totem range"] .. ": " .. L["Torn thread"] },
	{ "innervate_bloom", L["Innervate"] .. ": " .. L["Bloom"] },
	{ "innervate_leaves", L["Innervate"] .. ": " .. L["Leaf"] },
	{ "powerinfusion_burst", L["Power Infusion"] .. ": " .. L["Burst"] },
	{ "powerinfusion_orb", L["Power Infusion"] .. ": " .. L["Orb"] },
	{ "bop_shield", L["Blessing of Protection"] .. ": " .. L["Shield"] },
	{ "bop_dome", L["Blessing of Protection"] .. ": " .. L["Dome"] },
	{ "freedom_chains", L["Blessing of Freedom"] .. ": " .. L["Chains"] },
	{ "freedom_wings", L["Blessing of Freedom"] .. ": " .. L["Wings"] },
	{ "gift_blessing", L["Helpful buff"] .. ": " .. L["Blessing"] },
	{ "gift_star", L["Helpful buff"] .. ": " .. L["Star"] },
}, true, "BLEND")

-- Dieselben Motive noch einmal im Stil der Fähigkeitssymbole: mindestens drei
-- pro Alarm, in der Reihenfolge der eingebauten Alarme.
registerTextures(CATEGORY_WOW, "Wow", "wow_", {
	{ "maelstrom_vortex", L["Maelstrom: Storm vortex"] },
	{ "maelstrom_weapon", L["Maelstrom: Mace"] },
	{ "maelstrom_bolt", L["Maelstrom: Lightning bolt"] },
	{ "flame_shock_blast", L["Flame Shock: Explosion"] },
	{ "flame_shock_bolt", L["Flame Shock: Fireball"] },
	{ "flame_shock_brand", L["Flame Shock: Flame brand"] },
	{ "flame_shock_meteor", L["Flame Shock: Ember chunk"] },
	{ "flame_shock_fist", L["Flame Shock: Lava fist"] },
	{ "flame_shock_arrow", L["Flame Shock: Fire spearhead"] },
	{ "flame_shock_skull", L["Flame Shock: Flaming skull"] },
	{ "flame_shock_phoenix", L["Flame Shock: Firebird"] },
	{ "flame_shock_rune", L["Flame Shock: Shock rune"] },
	{ "flame_shock_runearrow", L["Flame Shock: Rune arrow"] },
	{ "flame_shock_runeseal", L["Flame Shock: Rune seal"] },
	{ "flame_shock_runestone", L["Flame Shock: Rune stone"] },
	{ "flame_shock_runebolt", L["Flame Shock: Rune bolt"] },
	{ "shield_lightning", L["Shield: Lightning orbs"] },
	{ "shield_water", L["Shield: Water orbs"] },
	{ "shield_ward", L["Shield: Rune ward"] },
	{ "weapon_windfury", L["Weapon: Windfury"] },
	{ "weapon_flametongue", L["Weapon: Flametongue"] },
	{ "weapon_rune", L["Weapon: Rune stone"] },
	{ "stormstrike_axe", L["Stormstrike: Axe blow"] },
	{ "stormstrike_maces", L["Stormstrike: Maces"] },
	{ "stormstrike_cloud", L["Stormstrike: Thunderstorm"] },
	{ "earth_shock_strike", L["Earth Shock: Impact"] },
	{ "earth_shock_burst", L["Earth Shock: Shockwave"] },
	{ "earth_shock_fist", L["Earth Shock: Stone fist"] },
	{ "earth_shock_runearrow", L["Earth Shock: Rune arrow"] },
	{ "earth_shock_runebolt", L["Earth Shock: Rune bolt"] },
	{ "frost_shock_runearrow", L["Frost Shock: Rune arrow"] },
	{ "frost_shock_runebolt", L["Frost Shock: Rune bolt"] },
	{ "shock_arrow", L["Shock (all three): Elemental arrow"] },
	{ "shock_burst", L["Shock (all three): Impact"] },
	{ "shock_rune", L["Shock (all three): Lightning bolt"] },
	{ "firenova_ring", L["Fire Nova: Fire ring"] },
	{ "firenova_totem", L["Fire Nova: Totem"] },
	{ "firenova_burst", L["Fire Nova: Fire star"] },
	{ "interrupt_fist", L["Interrupt: Stone fist"] },
	{ "interrupt_shatter", L["Interrupt: Shattered rune"] },
	{ "interrupt_hand", L["Interrupt: Stop"] },
	{ "clearcast_orb", L["Clearcasting: Mana orb"] },
	{ "clearcast_mind", L["Clearcasting: Eye"] },
	{ "clearcast_crystal", L["Clearcasting: Crystal"] },
	{ "flurry_blades", L["Flurry: Slashes"] },
	{ "flurry_claw", L["Flurry: Claw"] },
	{ "flurry_axes", L["Flurry: Axe whirl"] },
	{ "bloodfury_fist", L["Blood Fury: Fist"] },
	{ "bloodfury_face", L["Blood Fury: Orc"] },
	{ "bloodfury_blade", L["Blood Fury: War axe"] },
	{ "berserking_face", L["Berserking: Troll"] },
	{ "berserking_mask", L["Berserking: Voodoo mask"] },
	{ "berserking_tusks", L["Berserking: Tusks"] },
	{ "farseer_wolf", L["Rage of the Farseer"] .. ": " .. L["Wolf"] },
	{ "farseer_eye", L["Rage of the Farseer"] .. ": " .. L["Eye"] },
	{ "farseer_axes", L["Rage of the Farseer"] .. ": " .. L["Axes"] },
	{ "swiftness_leaf", L["Nature's Swiftness"] .. ": " .. L["Leaf"] },
	{ "swiftness_raven", L["Nature's Swiftness"] .. ": " .. L["Raven"] },
	{ "swiftness_vortex", L["Nature's Swiftness"] .. ": " .. L["Vortex"] },
	{ "manatide_totem", L["Mana Tide Totem"] .. ": " .. L["Totem"] },
	{ "manatide_drop", L["Mana Tide Totem"] .. ": " .. L["Water drop"] },
	{ "manatide_fountain", L["Mana Tide Totem"] .. ": " .. L["Fountain"] },
	{ "riptide_wave", L["Riptide"] .. ": " .. L["Wave"] },
	{ "riptide_vortex", L["Riptide"] .. ": " .. L["Vortex"] },
	{ "riptide_heart", L["Riptide"] .. ": " .. L["Heart"] },
	{ "watershield_bubble", L["Water Shield"] .. ": " .. L["Bubble"] },
	{ "watershield_orbs", L["Water Shield"] .. ": " .. L["Orbs"] },
	{ "watershield_crest", L["Water Shield"] .. ": " .. L["Crest"] },
	{ "purge_shatter", L["Purge"] .. ": " .. L["Shattered shield"] },
	{ "purge_vortex", L["Purge"] .. ": " .. L["Vortex"] },
	{ "purge_grasp", L["Purge"] .. ": " .. L["Lightning hand"] },
	{ "totemrange_ring", L["Totem range"] .. ": " .. L["Broken ring"] },
	{ "totemrange_tether", L["Totem range"] .. ": " .. L["Torn thread"] },
	{ "totemrange_fading", L["Totem range"] .. ": " .. L["Fading totem"] },
	{ "innervate_bloom", L["Innervate"] .. ": " .. L["Bloom"] },
	{ "innervate_spiral", L["Innervate"] .. ": " .. L["Spiral"] },
	{ "powerinfusion_burst", L["Power Infusion"] .. ": " .. L["Burst"] },
	{ "powerinfusion_hands", L["Power Infusion"] .. ": " .. L["Hands"] },
	{ "bop_shield", L["Blessing of Protection"] .. ": " .. L["Shield"] },
	{ "bop_dome", L["Blessing of Protection"] .. ": " .. L["Dome"] },
	{ "freedom_chains", L["Blessing of Freedom"] .. ": " .. L["Chains"] },
	{ "freedom_wings", L["Blessing of Freedom"] .. ": " .. L["Wings"] },
	{ "gift_blessing", L["Helpful buff"] .. ": " .. L["Blessing"] },
	{ "gift_star", L["Helpful buff"] .. ": " .. L["Star"] },
	{ "gift_orb", L["Helpful buff"] .. ": " .. L["Orb"] },
	-- 2.79.11: ein schlichtes Feuertotem (nicht das Magmatotem), für "Feuertotem fehlt" zur Wahl
	{ "totem_fire", L["Fire totem"] },
	{ "totem_fire_2", L["Fire totem"] .. " 2" },
}, true, "BLEND")

-- Schlichte Motive im selben gemalten Stil: je Alarm ein einzelner, klarer Gegenstand.
registerTextures(TEXTURE_CATEGORIES[3], "Simple", "simple_", {
	{ "maelstrom", L["Maelstrom Weapon"] },
	{ "flame_shock", L["Flame Shock"] },
	{ "frost_shock", L["Frost Shock"] },
	{ "earth_shock", L["Earth Shock"] },
	{ "shock", L["Shock (all three)"] },
	{ "interrupt", L["Interrupt"] },
	{ "stormstrike", L["Stormstrike"] },
	{ "shield", L["Lightning Shield"] },
	{ "weapon", L["Windfury Weapon"] },
	{ "firenova", L["Fire Nova"] },
	{ "clearcast", L["Clearcasting"] },
	{ "flurry", L["Flurry"] },
	{ "bloodfury", L["Blood Fury"] },
	{ "berserking", L["Berserking"] },
	{ "farseer", L["Rage of the Farseer"] },
	{ "farseer_eye", L["Rage of the Farseer"] .. ": " .. L["Eye"] },
	{ "swiftness", L["Nature's Swiftness"] },
	{ "swiftness_feather", L["Nature's Swiftness"] .. ": " .. L["Feather"] },
	{ "manatide", L["Mana Tide Totem"] },
	{ "manatide_drop", L["Mana Tide Totem"] .. ": " .. L["Water drop"] },
	{ "riptide", L["Riptide"] },
	{ "riptide_drop", L["Riptide"] .. ": " .. L["Water drop"] },
	{ "watershield", L["Water Shield"] },
	{ "watershield_crest", L["Water Shield"] .. ": " .. L["Crest"] },
	{ "purge", L["Purge"] },
	{ "totemrange", L["Totem range"] },
	{ "innervate", L["Innervate"] },
	{ "powerinfusion", L["Power Infusion"] },
	{ "bop", L["Blessing of Protection"] },
	{ "freedom", L["Blessing of Freedom"] },
	{ "gift", L["Helpful buff"] },
	{ "totem_fire", L["Fire totem"] }, -- 2.79.11
}, true, "BLEND")

-- Bilder in fünf Teilen für die Waffe des Mahlstroms: Ein Stapel-Alarm setzt
-- sie Stapel für Stapel zusammen, bei fünf Stapeln steht das ganze Bild.
registerTextures(TEXTURE_CATEGORIES[4], "Parts", "parts_", {
	{ "orb", L["Storm orb"], 5 },
	{ "crescent", L["Crescent"], 5 },
	{ "ring", L["Ring"], 5 },
	{ "bolt", L["Lightning bolt"], 5 },
	{ "claws", L["Claws"], 5 },
	{ "vortex", L["Vortex"], 5 },
	{ "crown", L["Crown"], 5 },
	{ "star", L["Star"], 5 },
	{ "column", L["Column"], 5 },
	{ "runes", L["Runes"], 5 },
	{ "chain", L["Chain"], 5 },
	{ "wings", L["Wings"], 5 },
	-- Schlichtere Formen, von kompakt bis breit gefächert
	{ "dots", L["Dots"], 5 },
	{ "sparks", L["Sparks"], 5 },
	{ "shortbolt", L["Short bolt"], 5 },
	{ "gem", L["Gem"], 5 },
	{ "orbit", L["Orbit"], 5 },
	{ "fan", L["Fan"], 5 },
	{ "arch", L["Arch"], 5 },
	{ "chevrons", L["Chevrons"], 5 },
	{ "spiral", L["Spiral"], 5 },
	{ "compass", L["Compass star"], 5 },
	{ "arrow", L["Arrow"], 5 },
	{ "row", L["Row of bolts"], 5 },
	{ "burst", L["Starburst"], 5 },
	{ "frame", L["Frame"], 5 },
	{ "vee", L["V shape"], 5 },
	{ "roots", L["Roots"], 5 },
	-- die Form, die andere Addons für die fünf Stapel zeigen: ein Mittelstück und je zwei Schwingen
	{ "stormwing", L["Storm wing"], 5 },
	{ "widewing", L["Wide wing"], 5 },
	{ "thunderbird", L["Thunderbird"], 5 },
	{ "wingarc", L["Raised wings"], 5 },
	{ "stormcrest", L["Storm crest"], 5 },
	{ "sockets", L["Storm sockets"], 5 },
}, true, "BLEND")

local DEFAULT_SOUND = MEDIA .. "alert.ogg"
local SOUNDS = {
	{ name = L["Ding"], file = DEFAULT_SOUND },
	{ name = L["Chime"], file = MEDIA .. "chime.ogg" },
	{ name = L["Bell"], file = MEDIA .. "bell.ogg" },
	{ name = L["Gong"], file = MEDIA .. "gong.ogg" },
	{ name = L["Pop"], file = MEDIA .. "pop.ogg" },
	{ name = L["Alarm"], file = MEDIA .. "alarm.ogg" },
	{ name = L["Lightning strike"], file = MEDIA .. "zap.ogg" },
	{ name = L["Power up"], file = MEDIA .. "powerup.ogg" },
	-- thematische Effekte
	{ name = L["Thunderclap"], file = MEDIA .. "thunder.ogg" },
	{ name = L["Lightning impact"], file = MEDIA .. "zap2.ogg" },
	{ name = L["Power surge"], file = MEDIA .. "power_surge.ogg" },
	{ name = L["Fire blast"], file = MEDIA .. "fire_whoosh.ogg" },
	{ name = L["Ignite"], file = MEDIA .. "flame_ignite.ogg" },
	{ name = L["Gust of wind"], file = MEDIA .. "wind_gust.ogg" },
	{ name = L["Water splash"], file = MEDIA .. "water_splash.ogg" },
	{ name = L["Totem drum"], file = MEDIA .. "totem_drum.ogg" },
	{ name = L["Shield chime"], file = MEDIA .. "shield_chime.ogg" },
	{ name = L["War horn"], file = MEDIA .. "war_horn.ogg" },
	{ name = L["Earth thud"], file = MEDIA .. "earth_thud.ogg" },
	{ name = L["Ice crack"], file = MEDIA .. "frost_crack.ogg" },
}

-------------------------------------------------------------------------------
-- Alarme
-------------------------------------------------------------------------------

-- kind "stacks": Textur erscheint ab einer Stapelzahl eines eigenen Buffs.
-- kind "missing": Textur erscheint, solange die Aura auf der Einheit fehlt.
-- kind "active": Textur erscheint, solange die Aura auf der Einheit aktiv ist.
-- kind "weapon": Textur erscheint, solange eine Waffe keine zeitlich begrenzte Verzauberung hat.
-- kind "ready": Textur erscheint, solange ein Zauber nicht abklingt, also bereit ist.
-- Die eingebauten Alarme gelten nur für Schamanen ("class"). Eigene Alarme legt
-- der Spieler selbst an, sie gelten für jede Klasse.
-- Ein Buff, den ein anderer Spieler auf den Schamanen wirkt: zeigt sich, solange er
-- wirkt, mit einem Klang, wenn er ankommt, und der Restzeit.
local function helpBuff(key, title, icon, texture, sound, ids)
	local spellIDs = {}
	for _, id in ipairs(ids) do spellIDs[id] = true end
	return {
		key = key,
		class = "SHAMAN",
		title = title,
		kind = "active",
		unit = "player",
		filter = "HELPFUL",
		learnNames = {}, -- die Namen der Buffs liest das Spiel aus den IDs
		defaultIcon = "Interface\\Icons\\" .. icon,
		defaults = {
			enabled = true,
			threshold = 1,
			size = 110, x = 0, y = 0, alpha = 1,
			layout = "top", count = 1, distance = 280, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = texture,
			color = { 1, 1, 1 },
			additive = true,
			pulse = true,
			sound = "added", -- "off" | "added" | "removed"
			soundFile = MEDIA .. sound,
			icon = false,
			combatOnly = false,
			needUsable = false,
			needAggro = false,
			needReady = false,
			lead = 1, leadRevision = 1,
			refresh = 0, auraDuration = 0,
			minHealth = 0,
			timer = true,
			auraName = "",
			spellIDs = spellIDs,
		},
	}
end

local ALERT_DEFS = {
	{
		key = "maelstrom",
		class = "SHAMAN",
		maxStacks = 5,
		title = L["Maelstrom Weapon"],
		kind = "stacks",
		unit = "player",
		filter = "HELPFUL",
		learnNames = { "Maelstrom Weapon", "Waffe des Mahlstroms" },
		talentSpell = 408498, -- das Talent heißt wie der Buff, daraus kommt der lokalisierte Name
		defaultIcon = "Interface\\Icons\\Spell_Shaman_MaelstromWeapon",
		defaults = {
			reachDim = true, -- je weiter das Ziel weg ist, desto blasser
			enabled = true,
			threshold = 5,
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "sides", count = 1, distance = 100, spread = 5, rotate = false, angle = 0, flip = true, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_maelstrom_bolt",
			textureRevision = 1,
			color = { 0.45, 0.8, 1 },
			additive = true,
			pulse = false, -- 2.82.2: ab Werk ohne Pulsieren, wie der Autor es spielt
			sound = "off", -- "off" | "stack"
			soundFile = MEDIA .. "zap2.ogg",
			icon = false,
			combatOnly = false,
			needUsable = false, -- mit vollen Stapeln kostet der Blitz kein Mana
			needAggro = false,
			minHealth = 0,
			auraName = L["Maelstrom Weapon"],
			-- Buff-IDs: Forever/SoD, Wrath, Retail. Weitere lernt das Addon selbst.
			spellIDs = { [408505] = true, [53817] = true, [344179] = true },
		},
	},
	{
		key = "flameshock",
		class = "SHAMAN",
		title = L["Flame Shock missing"],
		kind = "missing",
		unit = "target",
		filter = "HARMFUL|PLAYER", -- nur der eigene Debuff zählt
		learnNames = { "Flame Shock", "Flammenschock" },
		useSpellbook = true, -- bei Flammenschock ist die Zauber-ID auch die Debuff-ID
		requireKnown = true, -- erst warnen, wenn der Charakter den Zauber gelernt hat
		-- Ruf der Flamme verlängert den Debuff je Rang um 3 Sekunden.
		talentDuration = { base = 12, spell = 16038, node = 104770, perRank = 3 },
		defaultIcon = "Interface\\Icons\\Spell_Fire_FlameShock",
		defaults = {
			reachDim = true, -- je weiter das Ziel weg ist, desto blasser
			enabled = true,
			threshold = 1,
			-- Lage und Größe teilt er mit den anderen Schocks ("placeLike").
			size = 120, x = 0, y = 10, alpha = 1,
			layout = "sides", count = 1, distance = 115, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			placeLike = "earthshock",
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_flame_shock_runearrow",
			textureRevision = 3,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "removed"
			soundFile = MEDIA .. "fire_whoosh.ogg",
			icon = false,
			combatOnly = false,
			needUsable = true, -- nur warnen, wenn das Mana für Flammenschock reicht
			needAggro = false,
			noPlayer = true, -- gegen Spieler lohnt sich der Flammenschock nicht
			needReady = true, -- nicht warnen, solange die Schocks noch abklingen
			lead = 1, leadRevision = 1, -- so viele Sekunden vor "bereit" schon anzeigen
			behind = "interrupt,frostshock", -- Unterbrechen und (gegen Spieler) Frostschock gehen vor
			refresh = 2, -- schon warnen, wenn der Debuff nur noch so viele Sekunden läuft
			auraDuration = 12, -- so lange läuft der Debuff; daran misst die eigene Uhr
			talentDuration = 0, -- die Laufzeit, die zuletzt aus den Talenten gelesen wurde (0 = noch nie)
			minHealth = 50, -- nur warnen, wenn das Ziel noch so viel Prozent Leben hat
			bossAlways = true, -- bei einem Boss gilt diese Schwelle nicht: Fehlt der Flammenschock, wird er immer vorgeschlagen
			maxTargets = 3, -- seit 2.79.6: höchstens auf drei Zielen zugleich, wie in den Listen der Sim (multidot max_dots=3)
			auraName = L["Flame Shock"],
			-- Alle Ränge auf Forever, dazu die Retail-ID
			spellIDs = { [8050] = true, [8052] = true, [8053] = true, [10447] = true, [10448] = true, [29228] = true, [188389] = true },
		},
	},
	{
		key = "shield",
		class = "SHAMAN",
		title = L["Lightning Shield missing"],
		kind = "missing",
		unit = "player",
		filter = "HELPFUL",
		-- Nur das Blitzschlagschild. Für das Wasserschild gibt es den eigenen Alarm "watershield".
		learnNames = { "Lightning Shield", "Blitzschlagschild" },
		useSpellbook = true, -- die Zauber-ID ist auch die Buff-ID
		requireKnown = true,
		unlessKnown = "watershield", -- wer das Wasserschild gelernt hat, trägt es (so auch die Sim): dann schweigt dieser Alarm
		defaultIcon = "Interface\\Icons\\Spell_Nature_LightningShield",
		defaults = {
			enabled = true, -- 2.82.2: wie der Autor es spielt (seit 0.8 bzw. 2.78 ab Werk aus, weil die Listen der Sim es nie wirken)
			threshold = 1,
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "top", count = 1, distance = 280, spread = 20, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_shield_lightning",
			textureRevision = 1,
			color = { 0.45, 0.8, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "removed"
			soundFile = MEDIA .. "shield_chime.ogg",
			icon = false,
			combatOnly = true,
			needUsable = true,
			needAggro = true, -- im Kampf zählt das Schild nur, wenn Gegner auf den Schamanen einschlagen
			needReach = true, -- nur mit einem Ziel in Blitzschlag-Reichweite
			needReady = false,
			lead = 1, leadRevision = 1,
			refresh = 0, auraDuration = 600, -- nicht schon vor dem Ablauf warnen
			minHealth = 0,
			auraName = L["Lightning Shield"],
			shieldRevision = 1, -- seit 2.47 zählt hier nur noch das Blitzschlagschild
			specs = "elemental,enhancement", -- Heiler tragen das Wasserschild, siehe den Alarm "watershield"
			-- Blitzschlagschild (alle Ränge), dazu die Retail-ID
			spellIDs = {
				[324] = true, [325] = true, [905] = true, [945] = true, [8134] = true, [10431] = true, [10432] = true,
				[192106] = true,
			},
		},
	},
	{
		key = "weapon",
		class = "SHAMAN",
		title = L["Weapon enchant missing"],
		kind = "weapon",
		unit = "player",
		learnNames = {},
		defaultIcon = "Interface\\Icons\\Spell_Nature_Cyclone", -- Symbol von Waffe des Windzorns
		defaults = {
			enabled = true,
			specs = "elemental,enhancement",
			threshold = 1,
			size = 140, x = 0, y = 0, alpha = 1,
			layout = "top", count = 1, distance = 280, spread = 20, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_weapon_windfury",
			textureRevision = 1,
			color = { 1, 0.82, 0.3 },
			additive = true,
			pulse = true,
			sound = "off", -- "off" | "removed"
			soundFile = MEDIA .. "war_horn.ogg",
			icon = false,
			combatOnly = false,
			needUsable = false,
			needAggro = false,
			minHealth = 0,
			offhand = true, -- auch eine Waffe in der Nebenhand prüfen
			mainImbue = "", offImbue = "", -- welche Verzauberung die Hand tragen soll ("" = irgendeine)
			auraName = "",
			spellIDs = {},
		},
	},
	{
		key = "stormstrike",
		class = "SHAMAN",
		title = L["Stormstrike ready"],
		kind = "ready",
		unit = "player",
		learnNames = { "Stormstrike", "Sturmschlag" },
		useSpellbook = true,
		requireKnown = true, -- Sturmschlag ist ein Talent
		defaultIcon = "Interface\\Icons\\Ability_Shaman_Stormstrike",
		defaults = {
			reachDim = true, -- je weiter das Ziel weg ist, desto blasser
			enabled = true,
			threshold = 1,
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 135, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_stormstrike_axe",
			textureRevision = 2,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "zap2.ogg",
			icon = false,
			combatOnly = false,
			needUsable = true,
			needAggro = false,
			needTarget = true, -- nur mit einem angreifbaren Ziel
			needRange = true, -- nur wenn das Ziel in Reichweite ist
			needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
			needFireTotem = false, -- nur solange ein Feuertotem steht
			needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
			yieldTo = "",
			lead = 1, leadRevision = 1, -- so viele Sekunden vor "bereit" schon anzeigen
			minHealth = 0,
			auraName = L["Stormstrike"],
			spellIDs = { [17364] = true },
		},
	},
	{
		key = "earthshock",
		class = "SHAMAN",
		title = L["Earth Shock ready"],
		kind = "ready",
		unit = "player",
		learnNames = { "Earth Shock", "Erdschock" },
		useSpellbook = true,
		requireKnown = true,
		defaultIcon = "Interface\\Icons\\Spell_Nature_EarthShock",
		defaults = {
			reachDim = true, -- je weiter das Ziel weg ist, desto blasser
			enabled = true,
			threshold = 1,
			-- Gibt die Stelle für die Schocks vor: Flammenschock und Frostschock
			-- teilen Lage und Größe mit ihm, es wechselt nur das Bild.
			size = 120, x = 0, y = 10, alpha = 1,
			layout = "sides", count = 1, distance = 115, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_earth_shock_runearrow",
			textureRevision = 4,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "earth_thud.ogg",
			icon = false,
			combatOnly = false,
			needUsable = true,
			needAggro = false,
			needTarget = true,
			needRange = true,
			needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
			needFireTotem = false, -- nur solange ein Feuertotem steht
			needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
			castFirst = true, -- zaubert das Ziel etwas Unterbrechbares, geht der Erdschock allen Schocks vor
			yieldTo = "flameshock", -- erst zeigen, wenn Flammenschock nicht erneuert werden muss
			-- Seit 2.79.6 nicht als Elementar: Dessen Liste in der Sim kennt nur den Flammenschock, auf möglichst vielen Zielen.
			specs = "enhancement,restoration", eleRevision = 1,
			behind = "interrupt,frostshock", -- Unterbrechen und (gegen Spieler) Frostschock gehen vor
			lead = 1, leadRevision = 1,
			minHealth = 0,
			auraName = L["Earth Shock"],
			spellIDs = { [8042] = true, [8044] = true, [8045] = true, [8046] = true, [10412] = true, [10413] = true, [10414] = true },
		},
	},
	{
		key = "interrupt",
		class = "SHAMAN",
		title = L["Interrupt"],
		kind = "ready",
		unit = "player",
		learnNames = { "Earth Shock", "Erdschock" },
		useSpellbook = true,
		requireKnown = true,
		defaultIcon = "Interface\\Icons\\Spell_Nature_EarthShock",
		defaults = {
			enabled = false,
			threshold = 1,
			-- Dicht über dem Charakter und für sich: Das Ziel zaubert und der Erdschock
			-- ist bereit. Lage und Größe teilt er nicht mit den Schocks.
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "top", count = 1, distance = 195, spread = 26, rotate = false, angle = 0, flip = true, perStack = false,
			placeRevision = 1,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_interrupt_fist",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = true,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "alarm.ogg",
			icon = false,
			combatOnly = false,
			needUsable = true,
			needAggro = false,
			needTarget = true,
			needRange = true,
			needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
			needFireTotem = false, -- nur solange ein Feuertotem steht
			needCasting = true, -- nur solange das Ziel etwas Unterbrechbares zaubert
			yieldTo = "",
			lead = 1, leadRevision = 1,
			minHealth = 0,
			auraName = L["Earth Shock"],
			spellIDs = { [8042] = true, [8044] = true, [8045] = true, [8046] = true, [10412] = true, [10413] = true, [10414] = true },
		},
	},
	{
		key = "firenova",
		class = "SHAMAN",
		title = L["Fire Nova ready"],
		kind = "ready",
		unit = "player",
		learnNames = { "Fire Nova", "Feuernova" },
		useSpellbook = true,
		requireKnown = true, -- gibt es erst ab einer bestimmten Stufe
		strictUsable = true, -- auch ohne Feuertotem nicht wirkbar, nicht nur ohne Mana
		defaultIcon = "Interface\\Icons\\Spell_Fire_SealOfFire",
		defaults = {
			reachDim = true, -- je weiter das Ziel weg ist, desto blasser
			enabled = true,
			specs = "elemental,enhancement", -- 2.82.2: wie der Autor es spielt (vorher in jeder Spezialisierung)
			threshold = 1,
			-- Groß über dem Charakter, über dem Schild
			size = 100, x = 0, y = 0, alpha = 1, -- 2.82.2: etwas kleiner und ohne Pulsieren
			layout = "bottom", count = 1, distance = 230, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_firenova_totem",
			textureRevision = 2,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "flame_ignite.ogg",
			icon = false,
			combatOnly = true,
			needUsable = true, -- braucht Mana und je nach Spielversion ein Feuertotem
			needAggro = false,
			needTarget = true, -- nur mit einem angreifbaren Ziel
			needRange = false, -- Fire Nova is cast from the totem, not at the target.
			simRevision = 3,
			needEnemies = false, minEnemies = 2, enemyRange = 10,
			minMana = 0, manaEnemies = 3,
			bossEnemies = 0, eleEnemies = 0,
			frontEnemies = 2, -- priority only
			needFireTotem = true, -- nur solange ein Feuertotem steht
			-- Seit 2.78.6 ab Werk aus: An das Feuertotem erinnert der eigene Alarm "Feuertotem fehlt" (sha_totemfire), der
			-- an derselben Stelle steht und nicht an den Bedingungen der Feuernova hängt. Gespeicherte Einstellungen bleiben.
			totemHint = false, -- ohne Feuertotem statt der Grafik das Bild eines Feuertotems zeigen: erst stellen, dann Feuernova
			needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
			yieldTo = "",
			lead = 1, leadRevision = 1, -- so viele Sekunden vor "bereit" schon anzeigen
			minHealth = 0,
			auraName = L["Fire Nova"],
			spellIDs = { [1535] = true, [8498] = true, [8499] = true, [11314] = true, [11315] = true, [408343] = true, [408344] = true, [408345] = true },
		},
	},
	{
		key = "clearcast",
		class = "SHAMAN",
		title = L["Clearcasting active"],
		kind = "active",
		unit = "player",
		filter = "HELPFUL",
		learnNames = { "Clearcasting", "Freizaubern" },
		defaultIcon = "Interface\\Icons\\Spell_Shadow_ManaBurn",
		defaults = {
			enabled = true, -- 2.82.2: wie der Autor es spielt (vorher ab Werk aus, weil es in keiner Prioritätsliste der Sim steht)
			threshold = 1,
			-- Proc aus dem Talent Elementarfokus: unter dem Sturmschlag-Alarm
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 135, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_clearcast_crystal",
			textureRevision = 2,
			color = { 1, 1, 1 },
			additive = true,
			pulse = true,
			sound = "off", -- "off" | "added" | "removed"
			soundFile = MEDIA .. "chime.ogg",
			icon = false,
			combatOnly = false,
			needUsable = false,
			needAggro = false,
			minHealth = 0,
			timer = false, -- Restzeit unter der Grafik
			auraName = L["Clearcasting"],
			spellIDs = { [16246] = true },
		},
	},
	{
		key = "flurry",
		class = "SHAMAN",
		title = L["Flurry active"],
		kind = "active",
		unit = "player",
		filter = "HELPFUL",
		learnNames = { "Flurry", "Schlaghagel" },
		talentSpell = 16256, -- das Talent heißt wie der Buff, daraus kommt der lokalisierte Name
		defaultIcon = "Interface\\Icons\\Ability_GhoulFrenzy",
		defaults = {
			enabled = false,
			threshold = 1,
			-- Proc nach einem kritischen Nahkampftreffer. Von Haus aus abgeschaltet, er
			-- teilt sich den Platz mit dem Freizaubern-Alarm.
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 230, spread = 27, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_flurry_blades",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "added" | "removed"
			soundFile = MEDIA .. "wind_gust.ogg",
			icon = false,
			combatOnly = true,
			needUsable = false,
			needAggro = false,
			minHealth = 0,
			timer = false, -- Restzeit unter der Grafik
			auraName = L["Flurry"],
			spellIDs = { [16257] = true, [16277] = true, [16278] = true, [16279] = true, [16280] = true },
		},
	},
	{
		key = "bloodfury",
		class = "SHAMAN",
		title = L["Blood Fury ready"],
		kind = "ready",
		unit = "player",
		learnNames = { "Blood Fury", "Kochendes Blut" },
		useSpellbook = true,
		requireKnown = true, -- Volksfähigkeit der Orcs: ohne sie bleibt der Alarm still
		defaultIcon = "Interface\\Icons\\Racial_Orc_BerserkerStrength",
		defaults = {
			enabled = true,
			specs = "elemental,enhancement",
			threshold = 1,
			-- Lange Abklingzeit: unter dem Sturmschlag-Alarm
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 230, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_bloodfury_face",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "war_horn.ogg",
			icon = false,
			combatOnly = true,
			needUsable = false, -- kostet nichts
			needAggro = false,
			needTarget = true, -- nur mit einem angreifbaren Ziel
			needRange = false, -- wirkt auf den Schamanen selbst, eine Reichweite gibt es nicht
			needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
			needFireTotem = false, -- nur solange ein Feuertotem steht
			needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
			yieldTo = "",
			lead = 1, leadRevision = 1, -- so viele Sekunden vor "bereit" schon anzeigen
			minHealth = 0,
			auraName = L["Blood Fury"],
			-- Classic, dazu die späteren Fassungen für Nahkämpfer und Zauberer
			spellIDs = { [20572] = true, [33697] = true, [33702] = true },
		},
	},
	{
		key = "berserking",
		class = "SHAMAN",
		title = L["Berserking ready"],
		kind = "ready",
		unit = "player",
		learnNames = { "Berserking", "Berserker" },
		useSpellbook = true,
		requireKnown = true, -- Volksfähigkeit der Trolle: ohne sie bleibt der Alarm still
		defaultIcon = "Interface\\Icons\\Racial_Troll_Berserk",
		defaults = {
			enabled = false,
			specs = "elemental,enhancement",
			threshold = 1,
			-- Derselbe Platz wie Kochendes Blut: Ein Charakter hat nur eine der beiden Fähigkeiten.
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 225, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_berserking_face",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "war_horn.ogg",
			icon = false,
			combatOnly = true,
			needUsable = true, -- kostet in Classic etwas Mana
			needAggro = false,
			needTarget = true, -- nur mit einem angreifbaren Ziel
			needRange = false, -- wirkt auf den Schamanen selbst, eine Reichweite gibt es nicht
			needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
			needFireTotem = false, -- nur solange ein Feuertotem steht
			needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
			yieldTo = "",
			lead = 1, leadRevision = 1, -- so viele Sekunden vor "bereit" schon anzeigen
			minHealth = 0,
			auraName = L["Berserking"],
			-- Classic: je eine Fassung für Mana, Wut und Energie
			spellIDs = { [20554] = true, [26296] = true, [26297] = true },
		},
	},
	{
		key = "frostshock",
		class = "SHAMAN",
		title = L["Frost Shock missing"],
		kind = "missing",
		unit = "target",
		filter = "HARMFUL|PLAYER", -- nur die eigene Verlangsamung zählt
		learnNames = { "Frost Shock", "Frostschock" },
		useSpellbook = true, -- bei Frostschock ist die Zauber-ID auch die Debuff-ID
		requireKnown = true,
		defaultIcon = "Interface\\Icons\\Spell_Frost_FrostShock",
		defaults = {
			reachDim = true, -- je weiter das Ziel weg ist, desto blasser
			enabled = true,
			threshold = 1,
			size = 120, x = 0, y = 10, alpha = 1,
			layout = "sides", count = 1, distance = 115, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			placeLike = "earthshock",
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_frost_shock_runearrow",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "removed"
			soundFile = MEDIA .. "alarm.ogg",
			icon = false,
			combatOnly = false,
			needUsable = true, -- nur warnen, wenn das Mana für Frostschock reicht
			needAggro = false,
			needPlayer = true, -- nur gegen Spieler: Die Verlangsamung lohnt sich im PvP
			behind = "interrupt", -- Unterbrechen geht vor
			needReady = true, -- nicht warnen, solange die Schocks noch abklingen
			lead = 1, leadRevision = 1,
			refresh = 0, auraDuration = 8, -- nicht schon vor dem Ablauf warnen
			minHealth = 0,
			auraName = L["Frost Shock"],
			-- Alle Ränge auf Forever, dazu die Retail-ID
			spellIDs = { [8056] = true, [8058] = true, [10472] = true, [10473] = true, [25464] = true, [196840] = true },
		},
	},
	{
		key = "farseer",
		class = "SHAMAN",
		title = L["Rage of the Farseer ready"],
		kind = "ready",
		unit = "player",
		learnNames = { "Rage of the Farseer", "Zorn des Scharfsehers" },
		useSpellbook = true,
		requireKnown = true, -- ein Talent: ohne es bleibt der Alarm still
		defaultIcon = "Interface\\Icons\\Spell_Nature_BloodLust",
		defaults = {
			enabled = true,
			specs = "elemental,enhancement",
			threshold = 1,
			-- Talent auf Forever: 30 % Angriffstempo für 25 Sekunden. Links und rechts außen neben den Schocks.
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 230, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_farseer_wolf",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "war_horn.ogg",
			icon = false,
			combatOnly = true,
			needUsable = true,
			needAggro = false,
			needTarget = true, -- nur mit einem angreifbaren Ziel
			needRange = false, -- wirkt auf den Schamanen selbst
			needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
			needFireTotem = false, -- nur solange ein Feuertotem steht
			needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
			yieldTo = "",
			lead = 1, leadRevision = 1, -- so viele Sekunden vor "bereit" schon anzeigen
			minHealth = 0,
			auraName = L["Rage of the Farseer"],
			spellIDs = { [425336] = true },
		},
	},
	{
		key = "swiftness",
		class = "SHAMAN",
		title = L["Nature's Swiftness ready"],
		kind = "ready",
		unit = "player",
		learnNames = { "Nature's Swiftness", "Schnelligkeit der Natur" },
		useSpellbook = true,
		requireKnown = true, -- ein Talent: ohne es bleibt der Alarm still
		defaultIcon = "Interface\\Icons\\Spell_Nature_RavenForm",
		defaults = {
			enabled = false,
			threshold = 1,
			-- Der nächste Naturzauber ist ein Spontanzauber. Unter den anderen Alarmen am unteren Rand.
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 230, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_swiftness_leaf",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "chime.ogg",
			icon = false,
			combatOnly = true,
			needUsable = false, -- kostet nichts
			needAggro = false,
			needTarget = false, -- auch für Heilzauber
			needRange = false, -- wirkt auf den Schamanen selbst
			needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
			needFireTotem = false, -- nur solange ein Feuertotem steht
			needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
			yieldTo = "",
			lead = 1, leadRevision = 1, -- so viele Sekunden vor "bereit" schon anzeigen
			minHealth = 0,
			auraName = L["Nature's Swiftness"],
			spellIDs = { [16188] = true },
		},
	},
	{
		key = "manatide",
		class = "SHAMAN",
		title = L["Mana Tide Totem ready"],
		kind = "ready",
		unit = "player",
		learnNames = { "Mana Tide Totem", "Totem der Manaflut" },
		useSpellbook = true,
		requireKnown = true,
		defaultIcon = "Interface\\Icons\\Spell_Frost_SummonWaterElemental",
		defaults = {
			enabled = true,
			specs = "elemental,restoration", -- seit 2.78.3 auch als Elementar, wie in der Sim
			simRevision = 1,
			threshold = 1,
			-- Lange Abklingzeit, lohnt sich erst bei wenig Mana: deshalb die Mana-Schwelle.
			size = 140, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 230, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_manatide_totem",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = true,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "water_splash.ogg",
			icon = false,
			combatOnly = true,
			needUsable = true,
			needAggro = false,
			needTarget = false, -- wirkt auf den Schamanen und seine Gruppe
			needRange = false,
			needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
			needFireTotem = false, -- nur solange ein Feuertotem steht
			needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
			yieldTo = "",
			lead = 1, leadRevision = 1, -- so viele Sekunden vor "bereit" schon anzeigen
			maxMana = 50, -- nur zeigen, solange das eigene Mana höchstens so viel Prozent hat (0 = immer)
			minHealth = 0,
			auraName = L["Mana Tide Totem"],
			spellIDs = { [16190] = true, [17354] = true, [17359] = true, [1325256] = true },
		},
	},
	{
		key = "watershield",
		class = "SHAMAN",
		title = L["Water Shield missing"],
		kind = "missing",
		unit = "player",
		filter = "HELPFUL",
		learnNames = { "Water Shield", "Wasserschild" },
		-- Auf Forever ein Talent: gelernt ist es nur, wenn das Spiel es per ID als
		-- gelernt meldet. Die Suche nach dem Namen findet auch nicht geskillte Talente.
		talentOnly = true,
		useSpellbook = true, -- die Zauber-ID ist auch die Buff-ID
		requireKnown = true,
		defaultIcon = "Interface\\Icons\\Ability_Shaman_WaterShield",
		defaults = {
			enabled = true,
			specs = "enhancement,restoration", -- 2.82.2: wie der Autor es spielt (vorher in jeder Spezialisierung)
			shieldSpecRevision = 1,
			threshold = 1,
			size = 104, x = 0, y = 0, alpha = 1,
			layout = "top", count = 1, distance = 350, spread = 20, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_watershield_orbs",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = false,
			sound = "off", -- "off" | "removed"
			soundFile = MEDIA .. "water_splash.ogg",
			icon = false,
			combatOnly = false,
			needUsable = true,
			needAggro = false,
			needReady = false,
			lead = 1, leadRevision = 1,
			refresh = 0, auraDuration = 600, -- nicht schon vor dem Ablauf warnen
			minHealth = 0,
			auraName = L["Water Shield"],
			-- Wasserschild auf Forever, dazu die Retail-ID
			spellIDs = { [408510] = true, [52127] = true },
		},
	},
	{
		-- Reinigen: Auf dem Ziel liegt ein Buff, den der Schamane entfernen kann. Welche
		-- das sind, entscheidet das Spiel über den Filter, auch im Kampf.
		key = "purge",
		class = "SHAMAN",
		title = L["Purge: buff on the target"],
		kind = "active",
		unit = "target",
		filter = "HELPFUL|RAID_PLAYER_DISPELLABLE",
		anyAura = true,
		learnNames = { "Purge", "Reinigung" }, -- nur, um zu prüfen, ob der Zauber bekannt ist
		castIDs = { 370, 8012 }, -- Reinigung, für den Namen in jeder Sprache
		requireKnown = true,
		defaultIcon = "Interface\\Icons\\Spell_Nature_Purge",
		defaults = {
			enabled = true,
			threshold = 1,
			size = 110, x = 0, y = 0, alpha = 1,
			layout = "top", count = 1, distance = 350, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_purge_shatter",
			color = { 1, 1, 1 },
			additive = true,
			pulse = true,
			sound = "off",
			soundFile = MEDIA .. "zap.ogg",
			icon = false,
			combatOnly = false,
			needUsable = false,
			needAggro = false,
			needReady = false,
			lead = 1, leadRevision = 1,
			refresh = 0, auraDuration = 0,
			minHealth = 0,
			timer = false,
			auraName = "",
			spellIDs = {}, -- bleibt leer: der Filter entscheidet
		},
	},
	{
		-- Außer Reichweite der eigenen Totems: Ihr Buff fehlt, obwohl ein Totem steht,
		-- das einen gibt. Welches Totem steht, merkt sich die Totem-Leiste beim Setzen.
		key = "totemrange",
		class = "SHAMAN",
		title = L["Out of totem range"],
		kind = "missing",
		unit = "player",
		filter = "HELPFUL",
		learnNames = {}, -- die Namen der Buffs liest das Spiel aus den IDs unten
		needBuffTotem = true,
		defaultIcon = "Interface\\Icons\\Spell_Nature_StoneSkinTotem",
		defaults = {
			enabled = true,
			threshold = 1,
			size = 110, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 230, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_totemrange_tether",
			color = { 1, 1, 1 },
			additive = true,
			pulse = true,
			sound = "off", -- "off" | "removed"
			soundFile = MEDIA .. "totem_drum.ogg",
			icon = false,
			combatOnly = true, -- nach dem Kampf läuft man ohnehin von den Totems weg
			needUsable = false,
			needAggro = false,
			needReady = false,
			lead = 1, leadRevision = 1,
			refresh = 0, auraDuration = 0,
			minHealth = 0,
			auraName = "",
			-- Die Buffs der Totems (alle Ränge): Stärke der Erde, Steinhaut, Anmut der Luft,
			-- Manaquelle, Heilender Fluss, Feuer-, Frost- und Naturwiderstand, Windmauer, Beruhigende Winde
			spellIDs = {
				[8076] = true, [8162] = true, [8163] = true, [10441] = true, [25362] = true,
				[8072] = true, [8156] = true, [8157] = true, [10403] = true, [10404] = true, [10405] = true,
				[8836] = true, [10626] = true, [25360] = true,
				[5677] = true, [10491] = true, [10493] = true, [10494] = true,
				[5672] = true, [6371] = true, [6372] = true, [10460] = true, [10461] = true,
				[8185] = true, [10534] = true, [10535] = true,
				[8182] = true, [10476] = true, [10477] = true,
				[10596] = true, [10598] = true, [10599] = true,
				[15108] = true, [15109] = true, [15110] = true,
				[25909] = true,
			},
		},
	},
	-- Hilfe von außen: Ein anderer Spieler hat einen starken Buff auf den Schamanen
	-- gewirkt. Je Buff ein eigener Alarm mit eigener Grafik und eigenem Klang.
	helpBuff("innervate", L["Innervate received"], "Spell_Nature_Lightning", "wow_innervate_spiral", "powerup.ogg", { 29166 }), -- Anregen
	helpBuff("powerinfusion", L["Power Infusion received"], "Spell_Holy_PowerInfusion", "wow_powerinfusion_burst", "power_surge.ogg", { 10060 }), -- Seele der Macht
	helpBuff("protection", L["Blessing of Protection received"], "Spell_Holy_SealOfProtection", "wow_bop_shield", "shield_chime.ogg", { 1022, 5599, 10278 }), -- Segen des Schutzes
	helpBuff("freedom", L["Blessing of Freedom received"], "Spell_Holy_SealOfValor", "wow_freedom_chains", "wind_gust.ogg", { 1044 }), -- Segen der Freiheit
	{
		key = "riptide",
		class = "SHAMAN",
		title = L["Riptide ready"],
		kind = "ready",
		unit = "player",
		learnNames = { "Riptide", "Springflut" },
		useSpellbook = true,
		requireKnown = true,
		defaultIcon = "Interface\\Icons\\Spell_Nature_Riptide",
		defaults = {
			enabled = true,
			specs = "restoration", -- kurze Abklingzeit: stünde bei den anderen fast immer da
			threshold = 1,
			-- Heilzauber mit kurzer Abklingzeit, links und rechts weit außen.
			size = 120, x = 0, y = 0, alpha = 1,
			layout = "bottom", count = 1, distance = 230, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_riptide_wave",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = true,
			sound = "off", -- "off" | "added"
			soundFile = MEDIA .. "water_splash.ogg",
			icon = false,
			combatOnly = true,
			needUsable = true,
			needAggro = false,
			needTarget = false, -- wirkt auf den Schamanen und seine Gruppe
			needRange = false,
			needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
			needFireTotem = false, -- nur solange ein Feuertotem steht
			needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
			yieldTo = "",
			lead = 1, leadRevision = 1, -- so viele Sekunden vor "bereit" schon anzeigen
			maxMana = 0, -- nur zeigen, solange das eigene Mana höchstens so viel Prozent hat (0 = immer)
			minHealth = 0,
			auraName = L["Riptide"],
			spellIDs = { [408521] = true, [1239242] = true, [1239243] = true },
		},
	},
	{
		key = "flametongue",
		class = "SHAMAN",
		title = L["Flametongue Weapon missing"],
		kind = "weapon",
		unit = "player",
		learnNames = {},
		defaultIcon = "Interface\\Icons\\Spell_Fire_FlameTounge",
		defaults = {
			enabled = true,
			specs = "elemental", -- 2.82.2: wie der Autor es spielt (vorher für Wiederherstellung)
			threshold = 1,
			size = 140, x = 0, y = 0, alpha = 1,
			layout = "top", count = 1, distance = 350, spread = 20, rotate = false, angle = 0, flip = false, perStack = false,
			display = "texture", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
			texture = "wow_weapon_flametongue",
			textureRevision = 1,
			color = { 1, 1, 1 },
			additive = true,
			pulse = true,
			sound = "off", -- "off" | "removed"
			soundFile = MEDIA .. "war_horn.ogg",
			icon = false,
			combatOnly = false,
			needUsable = false,
			needAggro = false,
			minHealth = 0,
			offhand = true,
			mainImbue = "flametongue", offImbue = "", -- welche Verzauberung die Hand tragen soll ("" = irgendeine)
			auraName = "",
			spellIDs = {},
		},
	},
}

-- Voreinstellungen, die nicht in den einzelnen Einträgen stehen (2.69.0):
-- die Reihenfolge der Ebenen (höher = weiter vorne) und Seele der Macht nur für Heiler und Elementare.
do
	-- 2.82.2: die Reihenfolge, auf die sich der Autor eingespielt hat. Die ergänzten Alarme (ab 2.77) bekommen
	-- ihren Rang weiter unten (ns.ADDED_LAYERS); Volksfähigkeiten, Manatrank und Rune bleiben ohne Rang ganz hinten.
	local LAYERS = {
		maelstrom = 41, stormstrike = 40, firenova = 39, watershield = 38, weapon = 37, riptide = 36,
		flametongue = 35, flurry = 34, earthshock = 33, flameshock = 32, frostshock = 30,
		interrupt = 29, swiftness = 28, manatide = 27, shield = 26, farseer = 25, bloodfury = 24, purge = 23,
		berserking = 22, totemrange = 21, clearcast = 20, innervate = 19, powerinfusion = 18, protection = 17, freedom = 15,
	}
	ns.ADDED_LAYERS = { sha_flamespread = 31, sha_chainlightning = 16, sha_devastation = 13, sha_grounding = 11, sha_cleanse = 8,
		sha_totemearth = 7, sha_totemwater = 6, sha_totemair = 5, sha_mastery = 4, sha_lightningbolt = 3 }
	for _, def in ipairs(ALERT_DEFS) do
		if LAYERS[def.key] then def.defaults.layer = LAYERS[def.key] end
		if def.key == "powerinfusion" then def.defaults.specs = "elemental,restoration" end
	end
end

-- Reihenfolge nach der Prioritätsliste der Sim (wowsims Forever, Stand 12/2026): Ist ein Zauber
-- weiter vorn in der Liste bereit, schweigen die dahinter, so dass von diesen Alarmen immer nur der
-- nächste Zauber zu sehen ist. Das geht nur zwischen "Zauber bereit"-Alarmen: Stapel und Procs zeichnet
-- das Spiel selbst, und bei Debuffs weiß das Addon im Kampf nicht sicher, ob sie fehlen.
ns.ROTATION_ORDER = {
	{ "flameshock", "stormstrike", "earthshock", "firenova" },
}
-- Die Listen der ersten Fassung: Wer deren Rangfolge nie geändert hat, zieht auf die heutige um.
local ROTATION_ORDER_1 = {
	{ "stormstrike", "earthshock", "firenova" },
}
do
	local byKey, base = {}, {}
	for _, def in ipairs(ALERT_DEFS) do
		byKey[def.key] = def
		base[def.key] = def.defaults.behind or ""
	end
	-- Jeder Alarm einer Liste steht hinter allen davor. Wem er schon über "yieldTo" den Vortritt lässt
	-- (Erdschock dem Flammenschock), der steht nicht noch einmal in der Rangfolge.
	local function build(lists)
		local result = {}
		for _, list in ipairs(lists) do
			for index, key in ipairs(list) do
				local def = byKey[key]
				if def and index > 1 then
					local ahead = {}
					if base[key] ~= "" then ahead[1] = base[key] end
					for before = 1, index - 1 do
						local other = list[before]
						if byKey[other] and other ~= (def.defaults.yieldTo or "") then ahead[#ahead + 1] = other end
					end
					result[key] = table.concat(ahead, ",")
				end
			end
		end
		return result
	end
	local first, now = build(ROTATION_ORDER_1), build(ns.ROTATION_ORDER)
	for key, behind in pairs(now) do
		local def = byKey[key]
		def.oldBehind = base[key]
		def.behindHistory = { [0] = base[key], [1] = first[key] or base[key] } -- je Revision, was damals voreingestellt war
		def.defaults.behind = behind
		def.defaults.orderRevision = 2
		def.defaults.manualBehind = false
	end
end

-- Voreinstellungen eines selbst angelegten Alarms
local CUSTOM_DEFAULTS = {
	animation = "",
	recolor = false,
	blendMode = "AUTO",
	artEffect = "NONE",
	whileCooling = "", whileReady = "",
	caption = "",
	enabled = true,
	threshold = 3,
	size = 56, x = 0, y = 0, alpha = 1,
	layout = "right", count = 1, distance = 180, spread = 26, rotate = false, angle = 0, flip = false, perStack = false,
	display = "icon", iconZoom = 8, iconBorder = 1, iconBorderColor = { 0, 0, 0 }, iconSpell = "",
	texture = "art_spark",
	color = { 1, 1, 1 },
	additive = true,
	pulse = true,
	sound = "off",
	soundFile = DEFAULT_SOUND,
	icon = false,
	combatOnly = false,
	needUsable = false,
	needAggro = false,
	needTarget = true, -- nur bei "Zauber bereit": angreifbares Ziel nötig
	needRange = false, -- nur bei "Zauber bereit": Ziel muss in Reichweite sein
	reachDim = false, -- je weiter das Ziel weg ist, desto blasser zeigen (siehe ns.reachBand)
	needReach = false, -- nur mit einem angreifbaren Ziel in Reichweite des weitesten Schadenszaubers (meist Blitzschlag)
	totemHint = false, -- nur bei "Zauber bereit": ohne Feuertotem das Bild eines Feuertotems zeigen
	needEnemies = false, minEnemies = 3, enemyRange = 10, -- nur bei so vielen Gegnern in diesem Umkreis (Namensplaketten)
	needFireTotem = false, -- nur solange ein Feuertotem steht
	needCasting = false, -- nur solange das Ziel etwas Unterbrechbares zaubert
	castFirst = false, -- nur bei "Zauber bereit": Vorrang an seiner Stelle, solange das Ziel etwas Unterbrechbares zaubert
	maxMana = 0, -- nur zeigen, solange das eigene Mana höchstens so viel Prozent hat (0 = immer)
	minMana = 0, -- nur zeigen, solange das eigene Mana mindestens so viel Prozent hat (0 = immer)
	manaEnemies = 0, -- ab so vielen Gegnern im Umkreis gilt "minMana" nicht (0 = gilt immer)
	showFor = 0, -- die Grafik steht höchstens so viele Sekunden (0 = solange die Bedingung gilt)
	maxOwnHealth = 0, -- nur zeigen, solange das eigene Leben höchstens so viel Prozent hat (0 = immer)
	minOwnHealth = 0, -- nur zeigen, solange das eigene Leben mindestens so viel Prozent hat (0 = immer)
	where = "", -- nur hier: "group" (Gruppe oder Schlachtzug), "raid", "instance", "solo" ("" = überall)
	needBoss = false, -- nur solange das Ziel ein Boss ist
	bossEnemies = 0, -- nur bei "Zauber bereit": ist das Ziel ein Boss, erst ab so vielen Gegnern im Umkreis (0 = egal)
	frontEnemies = 0, -- nur bei "Zauber bereit": ab so vielen Gegnern im Umkreis hinter keinem Alarm zurückstehen (0 = aus)
	eleEnemies = 0, -- nur bei "Zauber bereit": als Elementar-Schamane erst ab so vielen Gegnern im Umkreis (0 = aus)
	-- nur bei "Zauber bereit": nach dem Wirken der Zauber dieser Alarme so viele Sekunden schweigen (2.79.8, Kettenblitz
	-- während der Blitzbeherrschung); ab "pauseEnemies" Gegnern im Umkreis gilt die Pause nicht (0 = sie gilt immer)
	pauseAfter = "", pauseSeconds = 0, pauseEnemies = 0,
	maxTargets = 0, -- nur bei "fehlt" auf dem Ziel: den Debuff auf höchstens so vielen Gegnern zugleich halten (0 = ohne Grenze)
	specs = "", -- nur in diesen Spezialisierungen zeigen (Schlüssel durch Komma getrennt, "" = in jeder)
	needPlayer = false, -- nur solange das Ziel ein Spieler ist (PvP)
	noPlayer = false, -- nicht, solange das Ziel ein Spieler ist
	bossAlways = false, -- nur bei Alarmen auf das Ziel: Bei einem Boss gilt die Lebens-Schwelle nicht
	placeLike = "", -- Lage und Größe mit diesem Alarm teilen (Schlüssel)
	yieldTo = "", -- nur bei "Zauber bereit": hinter diesem Alarm zurückstehen
	behind = "", -- Rangfolge: hinter diesen Alarmen ganz zurückstehen (Schlüssel durch Komma getrennt)
	needReady = false, -- nur bei "fehlt": nicht anzeigen, solange der Zauber abklingt
	lead = 1, leadRevision = 1, -- Sekunden Vorlauf vor dem Ende der Abklingzeit
	refresh = 0, -- nur bei "fehlt": schon anzeigen, wenn die Aura nur noch so viele Sekunden läuft
	auraDuration = 0, -- Laufzeit der Aura in Sekunden, für die eigene Uhr (0 = unbekannt)
	minHealth = 0,
	timer = true, -- Restzeit unter der Grafik: bei "ist aktiv", umgekehrt auch bei "fehlt" und "Zauber bereit"
	invert = false, -- umgekehrte Anzeige: "fehlt" zeigt, solange die Aura da ist, "Zauber bereit", solange er abklingt
	auraName = "",
	spellIDs = {},
	blockedIDs = {}, -- von Hand entfernte IDs: werden nicht wieder gelernt
	layer = 0, -- Ebene: höher liegt vor niedrigeren Alarmen (0 = neu, ganz hinten)
}

local CUSTOM_KINDS = { "active", "missing", "stacks", "ready" }
local INVERTIBLE_KINDS = { missing = true, active = true, ready = true } -- Arten mit umgekehrter Anzeige
local KIND_NAMES = { active = L["Is active"], missing = L["Missing"], stacks = L["From X stacks"], ready = L["Spell ready"], weapon = L["Weapon"], totem = L["Totem"] }

-- Alarme, die das Addon mit eigenen Frames zeigt und selbst ein- und ausblendet
local PLAIN_KINDS = { weapon = true, ready = true, totem = true }

-- Welche Auren zählen: eigene Buffs, alle Debuffs oder nur die selbst gewirkten
local function customFilter(spec)
	if not spec.harmful then return "HELPFUL" end
	return spec.mine and "HARMFUL|PLAYER" or "HARMFUL"
end

-- Baut aus den gespeicherten Angaben eines eigenen Alarms dessen Definition.
local function customDef(spec)
	return {
		key = spec.key,
		title = spec.title,
		kind = spec.kind,
		unit = spec.unit,
		filter = customFilter(spec),
		learnNames = {},
		useSpellbook = true, -- oft ist die Zauber-ID auch die Aura-ID
		custom = true,
		spec = spec,
		defaults = CUSTOM_DEFAULTS,
	}
end

-- Jeder Alarm lässt sich auf Spezialisierungen beschränken ("" = in jeder)
-- und außer Angriffsreichweite blasser zeigen.
for _, def in ipairs(ALERT_DEFS) do
	def.defaults.animation = ""
	def.defaults.recolor = false
	def.defaults.blendMode = "AUTO"
	def.defaults.artEffect = "NONE"
	-- 2.79.5: umgekehrte Anzeige, dazu die Restzeit auch bei "fehlt" und "Zauber bereit" (sie zählt nur umgekehrt)
	if def.kind == "ready" and def.defaults.frontEnemies == nil then def.defaults.frontEnemies = 0 end
	if def.kind == "ready" and def.defaults.eleEnemies == nil then def.defaults.eleEnemies = 0 end
	if def.kind == "missing" and def.unit == "target" and def.defaults.maxTargets == nil then def.defaults.maxTargets = 0 end
	if INVERTIBLE_KINDS[def.kind] then
		if def.defaults.invert == nil then def.defaults.invert = false end
		if def.defaults.timer == nil then def.defaults.timer = true end
	end
	def.defaults.caption = ""
	if def.kind == "ready" then def.defaults.whileCooling, def.defaults.whileReady = "", "" end
	if def.defaults.specs == nil then def.defaults.specs = "" end
	if def.defaults.reachDim == nil then def.defaults.reachDim = false end
end

local db
local alerts = {} -- Liste der Alarme in fester Reihenfolge, zusätzlich alerts[key]
local state = {
	leadActive = {}, -- nur laufende Überblendungen brauchen den schnellen Takt
	containerOK = nil, -- nil = noch nicht geprüft
	pendingSounds = false,
	lastScan = 0,
	moving = nil, -- Alarm, dessen Vorschau gerade verschoben wird
}

local function msg(text, ...)
	if select("#", ...) > 0 then text = text:format(...) end
	print(TAG .. text)
end

local function isSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) or false
end

local function copyTable(source)
	local result = {}
	for key, value in pairs(source) do
		result[key] = type(value) == "table" and copyTable(value) or value
	end
	return result
end

-------------------------------------------------------------------------------
-- 2.77: weitere Alarme. Jeder leitet sich von einem vorhandenen gleicher Art ab
-- und trägt nur, was bei ihm anders ist. Bis auf den Kriegsdonner der Tauren
-- starten alle ausgeschaltet. Die Schlüssel sind dieselben wie in ClassAlerts.
-------------------------------------------------------------------------------
do
	local function gameName(id, fallback)
		local lookup = C_Spell and C_Spell.GetSpellName
		if lookup and id then
			local ok, name = pcall(lookup, id)
			if ok and type(name) == "string" and name ~= "" then return name end
		end
		return fallback
	end
	local STYLES = { { CATEGORY_WOW, "Wow", "wow_" }, { CATEGORY_ART, "Art", "art_" }, { TEXTURE_CATEGORIES[3], "Simple", "simple_" } }
	local added = {}
	local function derive(base, key, o)
		local source
		for _, def in ipairs(ALERT_DEFS) do
			if def.key == base then source = def end
		end
		local def = copyTable(source)
		def.key = key
		def.titlePattern, def.titleID, def.titleFallback = o.pattern, o.id, o.fallback
		def.learnNames = o.names or {}
		def.rankOrder = o.ids
		def.castIDs, def.talentSpell, def.defaultIcon = nil, nil, o.icon
		for field, value in pairs(o.def or {}) do def[field] = value end
		local d = def.defaults
		d.textureRevision, d.placeRevision, d.specs = nil, nil, "" -- für jede Spezialisierung
		d.layer = nil -- neu: liegt hinter den bisherigen, bis man die Ebenen ordnet
		d.reachDim = false -- "blasser mit der Entfernung" bleibt den sechs Schadens-Alarmen vorbehalten
		d.enabled = o.on == true
		d.auraName = ""
		d.spellIDs = {}
		for _, id in ipairs(o.ids or {}) do d.spellIDs[id] = true end
		d.display = "texture"
		d.texture = o.texture or ("wow_" .. (o.art or key))
		for field, value in pairs(o.set or {}) do d[field] = value end
		def.title = o.title or o.pattern:format(gameName(o.id, o.fallback))
		def.noteName = o.title and nil or gameName(o.id, o.fallback) -- für den Satz im Kopf des Optionsfensters
		ALERT_DEFS[#ALERT_DEFS + 1] = def
		added[#added + 1] = { def = def, art = not o.texture and (o.art or key) or nil, o = o }
		-- die drei Bilder des Alarms, benannt nach seinem Zauber
		if not o.texture then
			for _, style in ipairs(STYLES) do
				if style[3] ~= o.skipStyle then
					registerTextures(style[1], style[2], style[3], { { o.art or key, o.artName or o.title or gameName(o.id, o.fallback) } }, true, "BLEND")
				end
			end
		end
		return def
	end

	derive("swiftness", "sha_mastery", { pattern = L["%s ready"], id = 16166, fallback = "Lightning Mastery", ids = { 16166 },
		names = { "Lightning Mastery", "Elemental Mastery", "Elementarbeherrschung" }, icon = "Interface\\Icons\\Spell_Nature_WispHeal",
		on = true, -- 2.79.6: als Elementar ab Werk an, wie in der Liste der Sim (vorher aus, in jeder Spezialisierung)
		set = { layout = "bottom", distance = 230, x = 0, size = 110, soundFile = MEDIA .. "power_surge.ogg", specs = "elemental", eleRevision = 1 } }) -- 2.82.2: in der Mitte
	derive("stormstrike", "sha_lightningbolt", { pattern = L["%s ready"], id = 403, fallback = "Lightning Bolt",
		ids = { 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208 },
		names = { "Lightning Bolt", "Blitzschlag" }, icon = "Interface\\Icons\\Spell_Nature_Lightning",
		set = { specs = "elemental", behind = "flameshock,sha_chainlightning", combatOnly = true,
			needUsable = true, needTarget = true, needRange = true, pulse = false, soundFile = MEDIA .. "thunder.ogg" } })
	derive("stormstrike", "sha_chainlightning", { pattern = L["%s ready"], id = 421, fallback = "Chain Lightning", ids = { 421, 930, 2860, 10605 },
		names = { "Chain Lightning", "Kettenblitzschlag" }, icon = "Interface\\Icons\\Spell_Nature_ChainLightning",
		on = true, -- 2.79.6: als Elementar ab Werk an
		set = { layout = "bottom", distance = 135, x = 0, size = 110, needUsable = true, needTarget = true, needRange = true, combatOnly = false, pulse = false, soundFile = MEDIA .. "thunder.ogg",
			specs = "elemental", eleRevision = 1,
			-- 2.79.8: wie in der Liste der Sim (chain_lightning if multi_target or not aura(elemental_mastery).is_active):
			-- gegen ein Ziel schweigt der Alarm, solange die Blitzbeherrschung läuft (15 Sekunden; sie nimmt dem
			-- Kettenblitz die Abklingzeit). Ab zwei Gegnern im Umkreis von 20 Metern gilt die Pause nicht.
			pauseAfter = "sha_mastery", pauseSeconds = 15, pauseEnemies = 2, enemyRange = 20, pauseRevision = 1 } })
	-- 2.79.6: Flammenschock auf möglichst viele Ziele. Trägt das eigene Ziel ihn schon und ein anderer Gegner im
	-- Umkreis nicht, fordert dieser Alarm zum Zielwechsel auf (ns.spreadWanted). Er steht an der Stelle der Schocks.
	do
		local def = derive("earthshock", "sha_flamespread", { title = L["Flame Shock: switch target"], ids = { 8050, 8052, 8053, 10447, 10448, 29228 }, on = true,
			names = { "Flame Shock", "Flammenschock" }, icon = "Interface\\Icons\\Spell_Fire_FlameShock",
			def = { spreadOf = "flameshock" }, -- die Uhr dieses Fehlt-Alarms sagt, welche Ziele den Debuff tragen
			set = { specs = "elemental,enhancement", combatOnly = true, needUsable = true, needTarget = true, needRange = false, enemyRange = 20, pulse = true, castFirst = false, yieldTo = "",
				behind = "", placeLike = "earthshock", soundFile = MEDIA .. "fire_whoosh.ogg" } })
		def.defaults.eleRevision = nil -- die Umstellung gespeicherter Einstellungen gilt dem Erdschock, nicht diesem neuen Alarm
	end
	-- 2.82.0: Manatrank und Rune beim Boss. Der Alarm steht nur, solange ein Stück in der Tasche liegt ("items",
	-- das beste zuerst), es nicht abklingt, das Ziel ein Boss ist und das Mana unter der Schwelle liegt. Die
	-- Schwellen sind die der Sim: Trank unter 75 % (Elementar unter 80 %, "specMana"), Rune unter 70 %. Trank
	-- und Rune klingen getrennt ab, je zwei Minuten. Die IDs sind die Zauber der Stücke: Daran erkennt das Addon,
	-- dass eines benutzt wurde (eigene Uhr, wenn das Spiel die Abklingzeit nicht verrät).
	for _, entry in ipairs({
		{ "use_manapotion", L["Mana potion: drink now"], "supply_usemana", { 17531, 1312702, 17530, 11903, 2023, 438, 437 }, { 13444, 282013, 13443, 18841, 6149, 3827, 3385, 2455 },
			75, 0, "Interface\\Icons\\INV_Potion_76", "water_splash.ogg", { elemental = 80 } },
		{ "use_manarune", L["Rune: use now"], "supply_userune", { 16666, 27869 }, { 12662, 20520 }, 70, 0, "Interface\\Icons\\INV_Misc_Rune_04", "power_surge.ogg" },
	}) do
		local def = derive("manatide", entry[1], { title = entry[2], artName = entry[2], art = entry[3], ids = entry[4], on = true, icon = entry[8],
			names = entry[1] == "use_manapotion" and { "Major Mana Potion", "Erheblicher Manatrank" } or { "Demonic Rune", "Dämonische Rune" },
			def = { items = entry[5], itemCooldown = 120, specMana = entry[10], requireKnown = false, manaUser = true },
			set = { layout = "top", distance = 350, x = entry[7], y = 0, size = 120, combatOnly = true, needUsable = false, needTarget = true, needBoss = true, -- 2.82.2: hoch über dem Charakter
				maxMana = entry[6], lead = 0, pulse = true, soundFile = MEDIA .. entry[9],
				showFor = 10, showRevision = 1 } }) -- 2.82.1: wer den Alarm zehn Sekunden übergeht, sieht ihn nicht länger
		def.defaults.simRevision = nil -- die Umstellung gespeicherter Einstellungen gilt dem Totem der Manaflut
	end
	-- Totem der Erdung, sobald das Ziel einen Zauber wirkt: Das Totem fängt ihn ab.
	derive("interrupt", "sha_grounding", { pattern = L["Interrupt: %s"], id = 8177, fallback = "Grounding Totem", ids = { 8177 },
		names = { "Grounding Totem", "Totem der Erdung" }, icon = "Interface\\Icons\\Spell_Nature_GroundingTotem",
		-- 2.82.2: wie der Autor es spielt: nur im Kampf, nur wenn wirkbar, mit Vorrang, solange das Ziel zaubert
		set = { layout = "top", distance = 195, x = 0, size = 120, needUsable = true, combatOnly = true, castFirst = true, needRange = false, soundFile = MEDIA .. "totem_drum.ogg" } })
	-- Kriegsdonner der Tauren, sobald das Ziel etwas Unterbrechbares zaubert. Wer kein Taure ist, kennt ihn nicht.
	derive("interrupt", "race_warstomp", { pattern = L["Interrupt: %s"], id = 20549, fallback = "War Stomp", ids = { 20549 }, on = true,
		names = { "War Stomp", "Kriegsdonner" }, icon = "Interface\\Icons\\Ability_WarStomp",
		set = { layout = "top", distance = 195, x = 0, size = 120, needUsable = false, needRange = false, soundFile = MEDIA .. "earth_thud.ogg" } })
	derive("clearcast", "sha_devastation", { pattern = L["%s active"], id = 30165, fallback = "Elemental Devastation", ids = { 30165, 29177, 29178 },
		names = { "Elemental Devastation", "Elementare Verwüstung" }, icon = "Interface\\Icons\\Spell_Fire_ElementalDevastation",
		set = { layout = "bottom", distance = 230, x = 0, size = 110, timer = true, soundFile = MEDIA .. "fire_whoosh.ogg" } }) -- 2.82.2: in der Mitte
	-- Gift oder Krankheit auf dem Schamanen, die er selbst heilen kann. Welche Debuffs
	-- zählen, entscheidet das Spiel über den Filter, auch im Kampf (wie bei Reinigen).
	derive("purge", "sha_cleanse", { title = L["Poison or disease on you"], names = { "Cure Poison", "Vergiftung heilen", "Cure Disease", "Krankheit heilen" },
		icon = "Interface\\Icons\\Spell_Nature_NullifyPoison",
		def = { unit = "player", filter = "HARMFUL|RAID_PLAYER_DISPELLABLE", castIDs = { 526, 2870 } },
		set = { layout = "top", distance = 350, x = 0, size = 110, soundFile = MEDIA .. "spell_break.ogg" } })
	-- Kein Totem eines Elements steht: je Element ein Alarm, nur im Kampf.
	for element, entry in ipairs({
		{ "sha_totemfire", L["Fire totem"], "art_totem_fire", 10 },
		{ "sha_totemearth", L["Earth totem"], "art_totem_earth", 4 },
		{ "sha_totemwater", L["Water totem"], "art_totem_water", 20 },
		{ "sha_totemair", L["Air totem"], "art_totem_air", 30 },
	}) do
		local set = { layout = "bottom", distance = 300, x = (element - 2.5) * 72, size = 64, combatOnly = true, needTarget = false, lead = 0, pulse = false }
		-- 2.82.2: Erd-, Wasser- und Lufttotem stehen ab Werk unter dem Charakter, so groß wie die Feuernova
		if element ~= 1 then set.x, set.distance, set.size = 0, 135, 100 end
		-- 2.79.6: "Feuertotem fehlt" nur mit einem Gegner im Umkreis der Feuernova. Wer auf Abstand kämpft, braucht es nicht.
		set.needEnemies, set.enemyRange = element == 1, 10
		-- Seit 2.78.6 ist "Feuertotem fehlt" ab Werk an und ersetzt den Feuertotem-Hinweis der Feuernova: Das
		-- Magmatotem lohnt fast immer (Sim), die Feuernova nur bei genug Mana. Der Alarm steht an der Stelle der
		-- Feuernova ("placeLike") und ganz vorne, fragt nach dem Mana für das Totem ("needUsable",
		-- ns.fireTotemAffordable) und prüft, ob der Charakter Feuertotems kennt.
		local fire = element == 1
		if fire then
			set.needUsable, set.pulse, set.placeLike, set.layer = true, true, "firenova", 99 -- vor allen anderen
			set.texture = "wow_totem_fire" -- 2.82.2: ab Werk das schlichte Feuertotem
			set.splitRevision = 1 -- gespeicherte Einstellungen von vorher behalten ihren eigenen Platz (upgradeSettings)
			for _, def in ipairs(ALERT_DEFS) do
				if def.key == "firenova" then
					for _, key in ipairs({ "layout", "count", "distance", "spread", "size", "x", "y" }) do set[key] = def.defaults[key] end
				end
			end
		end
		-- 2.79.7: Erd-, Wasser- und Lufttotem haben eigene Bilder im WoW- und im schlichten Stil; gemalt bleibt das alte.
		set.totemArtRevision = not fire and 1 or nil
		derive("swiftness", entry[1], { title = L["%s missing"]:format(entry[2]), on = fire, skipStyle = not fire and "art_" or nil,
			artName = fire and L["Magma Totem"] or entry[2],
			def = { kind = "totem", element = element, elementName = entry[2], minLevel = entry[4], requireKnown = false, useSpellbook = nil },
			set = set })
	end

	for _, entry in ipairs(added) do
		local layer = ns.ADDED_LAYERS[entry.def.key]
		if layer then entry.def.defaults.layer = layer end
	end

	-- Beim Laden kennt das Spiel die Namen mancher Zauber noch nicht: bei der Anmeldung noch einmal lesen.
	function ns.refreshAddedTitles()
		for _, entry in ipairs(added) do
			local def, o = entry.def, entry.o
			if def.titlePattern then
				local name = gameName(def.titleID, def.titleFallback)
				def.title, def.noteName = def.titlePattern:format(name), name
				if entry.art then
					for _, style in ipairs(STYLES) do
						if TEXTURES[style[3] .. entry.art] then TEXTURES[style[3] .. entry.art].name = name end
					end
				end
			end
		end
	end
end

local function inCombat()
	return InCombatLockdown and InCombatLockdown() or false
end

-- Gilt der Alarm für die Klasse dieses Charakters?
-- Manatrank und Rune (2.82.0): für jede Klasse mit Mana, also nicht für Krieger und Schurken.
ns.NO_MANA = { WARRIOR = true, ROGUE = true }
function ns.alertEnabled(alert)
	if ns.Studio then return ns.Studio.Enabled(alert) end
	return alert.s.enabled
end
local function classOK(alert)
	if ns.Studio and ns.Studio.Replaced(alert) then return false end
	if alert.def.manaUser and ns.NO_MANA[state.class or ""] then return false end
	return alert.def.class == nil or alert.def.class == state.class
end

-- Sind Auren gerade generell gesperrt (Kampf, Boss, M+ usw.)?
local function aurasRestricted()
	local check = C_Secrets and C_Secrets.ShouldAurasBeSecret
	if not check then return false end
	local ok, restricted = pcall(check)
	return ok and restricted == true
end

-- Darf diese eine Aura gerade gelesen werden? Einzelne Zauber können vom
-- Spiel freigegeben sein, auch wenn Auren sonst gesperrt sind.
local function spellReadable(spellID)
	if not aurasRestricted() then return true end
	local check = C_Secrets and C_Secrets.ShouldSpellAuraBeSecret
	if not check then return false end
	local ok, secret = pcall(check, spellID)
	return ok and secret == false
end

-- Ältere Profile können statt eines Bildschlüssels den vollständigen TGA-Pfad enthalten.
function ns.picturePath(path)
	if type(path) ~= "string" or not path:lower():match("%.tga$") then return path end
	local normalized = path:lower():gsub("/", "\\")
	local prefix = MEDIA:lower()
	if normalized:sub(1, #prefix) == prefix then
		local relative = normalized:sub(#prefix + 1)
		local folder = relative:match("^([^\\]+)\\[^\\]+$")
		if relative == "icon.tga" or folder == "art" or folder == "wow" or folder == "simple" or folder == "parts" then
			return path:sub(1, -5) .. ".png"
		end
	end
	return path
end

-- Explicit choices override even artwork with its own recommended blend mode.
-- Auto preserves legacy settings, including the fallback for custom textures.
ns.blendModes={AUTO=true,BLEND=true,ADD=true,MOD=true,ALPHAKEY=true,DISABLE=true}
ns.artEffects={NONE=true,GLOW=true,SHADOW=true,NEON=true}

function ns.setArtBlend(texture,mode)
	if mode=="BLEND" or mode=="ADD" then
		texture:SetBlendMode(mode)
	elseif not pcall(texture.SetBlendMode,texture,mode) then
		texture:SetBlendMode("BLEND")
	end
end

function ns.artworkBlend(settings, preset)
	local mode = settings.blendMode
	if mode ~= "AUTO" and ns.blendModes[mode] then return mode end
	return (preset and preset.blend) or (settings.additive and "ADD" or "BLEND")
end

local function resolveTexture(settings)
	local preset = TEXTURES[settings.texture]
	local path = preset and preset.path or ns.picturePath(settings.texture)
	return path, ns.artworkBlend(settings, preset)
end

local function sortedSpellIDs(alert)
	local ids = {}
	for id in pairs(alert.s.spellIDs) do ids[#ids + 1] = id end
	table.sort(ids)
	return ids
end

-------------------------------------------------------------------------------
-- Sound
-------------------------------------------------------------------------------

-- Nur manuelle Hörproben teilen sich einen Kanal. Echte Warnungen laufen unabhängig.
function ns.stopSample()
	local handle = state.sampleHandle
	state.sampleHandle = nil
	if handle and StopSound then pcall(StopSound, handle) end
end

function ns.playSample(file)
	ns.stopSample()
	if not PlaySoundFile or not file or file == "" then return end
	local ok, played, handle = pcall(PlaySoundFile, file, "Master")
	if ok and played and type(handle) == "number" and handle > 0 then state.sampleHandle = handle end
end

local function playAlertSound(alert)
	local file = alert.s.soundFile
	if file == nil or file == "" then return end
	if PlaySoundFile then PlaySoundFile(file, "Master") end
end

-- Sounds, die das Spiel selbst abspielt. Das geht auch im Kampf, kennt aber
-- keine Stapel-Schwelle: "stack" = bei jedem neuen Stapel, "added" = wenn die
-- Aura erscheint, "removed" = wenn sie endet.
local function updateEngineSounds()
	if inCombat() or aurasRestricted() then
		state.pendingSounds = true
		return
	end
	state.pendingSounds = false
	local auras = C_UnitAuras
	local triggers = Enum and Enum.UnitAuraSoundTrigger
	local supported = auras and auras.AddAuraSound and triggers
	for _, alert in ipairs(alerts) do
		if auras and auras.RemoveAuraSound then
			for i = 1, #alert.soundRegs do pcall(auras.RemoveAuraSound, alert.soundRegs[i]) end
		end
		alert.soundRegs = {}
		local kind, sound = alert.def.kind, alert.s.sound
		local perStack = kind == "stacks" and sound == "stack"
		local onArrival = kind == "active" and sound == "added"
		local onRemoval = (kind == "missing" or kind == "active") and sound == "removed"
		local wanted = {}
		if ns.alertEnabled(alert) and classOK(alert) and (perStack or onArrival or onRemoval) then
			if supported then
				wanted = perStack and { triggers.Added, triggers.ApplicationsIncreased } or onArrival and { triggers.Added } or { triggers.Removed }
			else
				msg(L["This client cannot play aura sounds, the sound for \"%s\" stays silent."], alert.def.title)
			end
		end
		for _, trigger in ipairs(wanted) do
			for id in pairs(alert.s.spellIDs) do
				local info = { unitToken = alert.def.unit, spellID = id, outputChannel = "Master" }
				local file = alert.s.soundFile
				if type(file) == "number" then info.soundFileID = file else info.soundFileName = file end
				local ok, registration = pcall(auras.AddAuraSound, trigger, info)
				if ok and registration then alert.soundRegs[#alert.soundRegs + 1] = registration end
			end
		end
	end
end

-------------------------------------------------------------------------------
-- Auren direkt lesen (nur wenn das Spiel es erlaubt)
-------------------------------------------------------------------------------

-- Liefert die Stapelzahl, 0 wenn der Buff fehlt, oder nil wenn unbekannt.
local function readStacks(alert)
	if not alert.s or not alert.s.spellIDs then return nil end
	local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
	if not get or alert.def.unit ~= "player" then return nil end
	local allReadable = true
	local found
	local ok = pcall(function()
		for id in pairs(alert.s.spellIDs) do
			if spellReadable(id) then
				local aura = get(id)
				if aura then
					local count = aura.applications
					if isSecret(count) or type(count) ~= "number" then
						allReadable = false
					else
						found = count > 0 and count or 1
					end
					return
				end
			else
				allReadable = false
			end
		end
	end)
	if not ok then return nil end
	if found then return found end
	if allReadable then return 0 end
	return nil
end

-- Die Namen der eingebauten Zauber in der Sprache des Spiels, gelesen über ihre
-- IDs. So findet das Addon seine Zauber in jeder Sprache, nicht nur auf Deutsch
-- und Englisch. Das Ergebnis bleibt am Alarm gespeichert.
function ns.gameNames(def)
	if def.gameNames then return def.gameNames end
	local names, found = {}, false
	local lookup = C_Spell and C_Spell.GetSpellName
	local ids = def.defaults and def.defaults.spellIDs
	if lookup and type(ids) == "table" then
		for id in pairs(ids) do
			local ok, name = pcall(lookup, id)
			if ok and type(name) == "string" and not isSecret(name) and name ~= "" then
				names[name] = true
				found = true
			end
		end
		-- Heißt der Zauber anders als seine Aura (Totems), kommen seine Ränge dazu.
		for _, id in ipairs(def.castIDs or {}) do
			local ok, name = pcall(lookup, id)
			if ok and type(name) == "string" and not isSecret(name) and name ~= "" then names[name] = true end
		end
	end
	-- Liefert das Spiel kurz nach dem Start noch nichts, später noch einmal versuchen.
	def.gameNameTries = (def.gameNameTries or 0) + 1
	if found or def.gameNameTries >= 10 then def.gameNames = names end
	return names
end

local function auraNames(alert)
	local game, custom = ns.gameNames(alert.def), alert.s.auraName
	-- Cast tracking checks many alerts against the same localized spell names.
	if not alert.def.talentSpell and alert.nameSource == game and alert.nameCustom == custom then
		return alert.nameSet
	end
	local names = {}
	for _, name in ipairs(alert.def.learnNames) do names[name] = true end
	for name in pairs(game) do names[name] = true end
	if type(custom) == "string" and custom ~= "" then names[custom] = true end
	if alert.def.talentSpell and C_Spell and C_Spell.GetSpellName then
		local ok, name = pcall(C_Spell.GetSpellName, alert.def.talentSpell)
		if ok and type(name) == "string" and not isSecret(name) and name ~= "" then names[name] = true end
	end
	if not alert.def.talentSpell then
		alert.nameSource, alert.nameCustom, alert.nameSet = game, custom, names
	end
	return names
end

local function forEachReadableAura(unit, filter, callback, scan)
	local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	if not get or aurasRestricted() then return false end
	return pcall(function()
		-- Nur innerhalb eines Lernlaufs teilen sich Alarme dieselbe Abfrage.
		-- Der nächste Lauf liest auch bei gleichbleibendem Ziel wieder frisch.
		local rows, key
		if scan then
			key = (unit or "") .. ":" .. (filter or "")
			rows = scan[key]
			if rows then
				for _, row in ipairs(rows) do callback(row[1], row[2], nil, row[3]) end
				return
			end
			rows = {}
		end
		for index = 1, 80 do
			local aura = get(unit, index, filter)
			if not aura then break end
			local name, spellID = aura.name, aura.spellId
			if not isSecret(name) and not isSecret(spellID) and type(spellID) == "number" then
				if rows then
					local duration = aura.duration
					if isSecret(duration) then duration = nil end
					rows[#rows + 1] = { name, spellID, duration }
					callback(name, spellID, nil, duration)
				else
					callback(name, spellID, aura.applications, aura.duration)
				end
			end
		end
		if rows then scan[key] = rows end
	end)
end

local Build -- weiter unten definiert

-- Aura-IDs automatisch lernen: außerhalb des Kampfes nach dem Namen suchen.
local function learnSpellIDs()
	local now = GetTime and GetTime() or 0
	if now - state.lastScan < 1 then return end
	state.lastScan = now
	local scan = {}
	local changed = false
	for _, alert in ipairs(alerts) do
		local names = (alert.def.kind ~= "weapon" and not alert.def.anyAura) and auraNames(alert) or {}
		local learned, needsBuild
		-- Bei "Zauber bereit" zählt nur das Zauberbuch, keine Aura mit gleichem Namen.
		if next(names) and alert.def.kind ~= "ready" then
			forEachReadableAura(alert.def.unit, alert.def.filter, function(name, spellID, _, duration)
				if names[name] and not alert.s.spellIDs[spellID] and not alert.s.blockedIDs[spellID] then
					alert.s.spellIDs[spellID] = true
					learned = spellID
				end
				-- Die Laufzeit der Aura für die eigene Uhr des frühen Auffrischens mitlernen
				if alert.def.kind == "missing" and (names[name] or alert.s.spellIDs[spellID]) and type(duration) == "number" and not isSecret(duration)
					and duration > 0 and math.abs(duration - (alert.s.auraDuration or 0)) > 0.05 then
					local known = (alert.s.auraDuration or 0) > 0
					alert.s.auraDuration = math.floor(duration * 10 + 0.5) / 10
					if (alert.s.refresh or 0) > 0 then
						msg(L["%s: learned an aura duration of %s s."], alert.def.title, tostring(alert.s.auraDuration))
						if not known then needsBuild = true end -- erst jetzt lässt sich die Kopie zum frühen Auffrischen aufbauen
					end
					changed = true
				end
			end, scan)
		end
		-- Den eigenen Rang aus dem Zauberbuch ergänzen
		if alert.def.useSpellbook and C_Spell and C_Spell.GetSpellInfo then
			for name in pairs(names) do
				local ok, info = pcall(C_Spell.GetSpellInfo, name)
				local spellID = ok and type(info) == "table" and info.spellID
				if type(spellID) == "number" and not isSecret(spellID) and not alert.s.spellIDs[spellID] and not alert.s.blockedIDs[spellID] then
					alert.s.spellIDs[spellID] = true
					learned = spellID
				end
			end
		end
		if learned then
			alert.known, alert.readySpell, alert.rotationID = nil, nil, nil
			msg(L["%s: learned aura ID %d, rebuilding the display."], alert.def.title, learned)
			Build(alert)
			if state.moving == alert and alert.preview then ns.applyPreview(alert) end -- das Symbol kann sich geändert haben
			changed = true
		elseif needsBuild then
			Build(alert)
		end
	end
	if changed then
		updateEngineSounds()
		if ns.RefreshOptions then ns.RefreshOptions() end
	end
end

-------------------------------------------------------------------------------
-- Anordnung: Kopien der Textur auf einem Kreis um den Charakter
-------------------------------------------------------------------------------

-- Winkel in Grad: 0 = rechts, 90 = oben, 180 = links, 270 = unten.
-- "groups" sind die Richtungen, um die sich je "Anzahl" Kopien als Bogen legen.
local LAYOUTS = {
	{ key = "center", name = L["Center"] },
	{ key = "bottom", name = L["Arc below"], groups = { 270 } },
	{ key = "top", name = L["Arc above"], groups = { 90 } },
	{ key = "left", name = L["Arc on the left"], groups = { 180 } },
	{ key = "right", name = L["Arc on the right"], groups = { 0 } },
	{ key = "sides", name = L["Left and right"], groups = { 180, 0 } },
	{ key = "topbottom", name = L["Above and below"], groups = { 90, 270 } },
	{ key = "around", name = L["All around"], ring = true },
}
for _, layout in ipairs(LAYOUTS) do LAYOUTS[layout.key] = layout end

-- Liefert die Kopien eines Alarms: Versatz zur Mitte der Anordnung, Drehung
-- (Bogenmaß) und ob die Kopie gespiegelt wird.
-- Offsets are relative to the chosen layout, never to a particular screen resolution.
function ns.validOffsets(t)
	if type(t)~="table" then return false end
	for k,v in pairs(t) do
		local i=tonumber(k)
		if not i or i<1 or i>16 or tostring(math.floor(i))~=k or type(v)~="table" then return false end
		for field,num in pairs(v) do
			if field~="x" and field~="y" and field~="size" then return false end
			if type(num)~="number" or num~=math.floor(num) or math.abs(num)>8000 then return false end
			if field=="size" and (num<12 or num>1000) then return false end
		end
	end
	return true
end

local function computeSpots(settings)
	local layout = LAYOUTS[settings.layout] or LAYOUTS.center
	local angles = {}
	if layout.ring then
		local count = math.max(2, settings.count)
		for index = 1, count do angles[#angles + 1] = 90 + (index - 1) * 360 / count end
	elseif layout.groups then
		for _, direction in ipairs(layout.groups) do
			for index = 1, settings.count do
				angles[#angles + 1] = direction + (index - (settings.count + 1) / 2) * settings.spread
			end
		end
	else
		return { { x = 0, y = 0, rotation = 0, mirror = false } }
	end
	local spots = {}
	for _, angle in ipairs(angles) do
		local radians = math.rad(angle)
		local cosine, sine = math.cos(radians), math.sin(radians)
		spots[#spots + 1] = {
			x = math.floor(cosine * settings.distance + 0.5),
			y = math.floor(sine * settings.distance + 0.5),
			-- Gedreht zeigt die Oberkante der Textur vom Charakter weg.
			rotation = settings.rotate and math.rad(angle - 90) or 0,
			-- Ungedreht werden die Kopien rechts gespiegelt, damit beide Seiten zueinander passen.
			mirror = not settings.rotate and cosine > 0.01,
		}
	end
	if settings.copyOffsets and ns.validOffsets(settings.copyOffsets) then
		for i,spot in ipairs(spots) do
			local p=settings.copyOffsets[tostring(i)]
			if p then
				spot.x,spot.y=spot.x+(p.x or 0),spot.y+(p.y or 0)
				spot.size=p.size
			end
		end
	end
	return spots
end

-- Richtet eine Textur aus: gespiegelt (von selbst auf der rechten Seite, oder
-- weil "Spiegeln" gewählt ist) und gedreht (nach außen plus die eingestellte
-- Drehung). Bei gespiegelten Kopien läuft die Drehung andersherum, damit links
-- und rechts spiegelbildlich bleiben.
function ns.stackOrientation(spot,settings)
	local mirrored = spot.mirror ~= (settings.flip == true)
	local rotation = spot.rotation + math.rad(settings.angle or 0) * (mirrored and -1 or 1)
	return mirrored,rotation
end
local function orientTexture(texture, spot, settings)
	local mirrored,rotation=ns.stackOrientation(spot,settings)
	if mirrored then texture:SetTexCoord(1, 0, 0, 1) end
	if rotation ~= 0 and texture.SetRotation then texture:SetRotation(rotation) end
end

-- Alpha-weighted centers in Media/Parts, relative to the image center (percent).
ns.partCenters={
	parts_arch={-26,-11,-17,3,0,13,18,3,26,-11},
	parts_arrow={0,27,0,16,0,5,0,-6,0,-19},
	parts_bolt={3,32,-5,15,-5,-2,-5,-17,-7,-35},
	parts_burst={0,23,26,5,19,-26,-19,-26,-26,5},
	parts_chain={-35,4,-19,-3,0,3,17,-3,35,2},
	parts_chevrons={0,-24,0,-11,0,2,0,15,0,26},
	parts_claws={-37,8,-25,4,-6,4,11,0,26,-3},
	parts_column={0,-35,0,-19,0,-2,0,14,0,30},
	parts_compass={0,18,18,0,0,-18,-18,0,0,0},
	parts_crescent={7,-36,-10,-22,-17,0,-9,21,8,36},
	parts_crown={-36,-19,36,-19,-18,-9,17,-8,-1,-1},
	parts_dots={-29,0,-14,0,0,0,14,0,29,0},
	parts_fan={-23,-10,-14,0,0,5,14,0,23,-10},
	parts_frame={32,31,32,-30,-32,-30,-32,31,0,0},
	parts_gem={0,14,14,0,0,-14,-14,0,0,0},
	parts_orb={-27,-28,27,-27,-28,26,26,28,0,0},
	parts_orbit={0,18,18,0,0,-18,-18,0,0,0},
	parts_ring={20,28,32,-10,0,-33,-32,-10,-20,28},
	parts_roots={-33,14,-20,2,-1,-3,19,2,33,14},
	parts_row={-39,2,40,2,-21,2,22,2,0,3},
	parts_runes={-1,24,26,5,17,-26,-18,-26,-27,5},
	parts_shortbolt={3,17,-9,7,2,-3,-2,-12,-9,-19},
	parts_sockets={-38,-2,-19,0,0,2,19,0,38,-2},
	parts_sparks={0,14,14,2,9,-15,-10,-15,-15,2},
	parts_spiral={-2,-4,1,9,9,20,9,-22,-26,0},
	parts_star={0,17,21,2,14,-22,-15,-22,-21,2},
	parts_stormcrest={0,-1,-17,-5,17,-5,-36,1,36,1},
	parts_stormwing={0,1,-14,-9,14,-9,-36,5,36,5},
	parts_thunderbird={0,-2,-20,-3,20,-3,-38,1,38,1},
	parts_vee={0,-23,17,-6,-17,-5,35,17,-35,18},
	parts_vortex={-3,26,22,9,13,-19,-16,-20,-27,6},
	parts_widewing={0,0,-16,0,16,0,-36,0,36,0},
	parts_wingarc={1,3,-18,-4,18,-4,-36,1,36,1},
	parts_wings={-27,7,27,7,-27,-14,27,-14,0,-22},
}
-- Assign thresholds independently of the saved copy indices and the image files.
ns.stackOrders={original=true,forward=true,reverse=true,inward=true,outward=true}
ns.stackFinishes={off=true,glow=true,pulse=true}
function ns.stackVertical(points)
	local left,right,top,bottom=math.huge,-math.huge,-math.huge,math.huge
	for _,p in ipairs(points) do
		left,right=math.min(left,p.x),math.max(right,p.x)
		top,bottom=math.max(top,p.y),math.min(bottom,p.y)
	end
	return top-bottom>right-left
end
function ns.stackBefore(points,i,j,vertical)
	local a,b=points[i],points[j]
	if vertical then
		if a.y~=b.y then return a.y>b.y end
		if a.x~=b.x then return a.x<b.x end
	else
		if a.x~=b.x then return a.x<b.x end
		if a.y~=b.y then return a.y>b.y end
	end
	return i<j
end
do
local function rank(points,order)
	local vertical=ns.stackVertical(points)
	local n=#points
	local sorted={}
	for i=1,n do sorted[i]=i end
	table.sort(sorted,function(i,j) return ns.stackBefore(points,i,j,vertical) end)
	local result={}
	for i=1,n do
		local j=i
		if order=="reverse" then j=n+1-i
		elseif order=="inward" then j=i%2==1 and (i+1)/2 or n+1-i/2
		elseif order=="outward" then
			if n%2==1 then j=math.ceil(n/2)+(i%2==1 and (i-1)/2 or -i/2)
			else j=n/2+(i%2==1 and -(i-1)/2 or i/2) end
		end
		result[sorted[j]]=i
	end
	return result
end
function ns.stackPoints(s,spot)
	local centers=ns.partCenters[s.texture]
	if not centers or s.display=="icon" then return end
	local flip,rotation=ns.stackOrientation(spot,s)
	local c,d=math.cos(rotation),math.sin(rotation)
	local points={}
	for j=1,#centers,2 do
		local x,y=centers[j]*(flip and -1 or 1),centers[j+1]
		points[#points+1]={x=math.floor((x*c-y*d)*100+.5),y=math.floor((y*c+x*d)*100+.5)}
	end
	return points
end
function ns.planStacks(s,spots,parts)
	local order=s.stackOrder
	local custom=ns.stackOrders[order] and order~="original"
	local effect=ns.stackFinishes[s.stackFinish] and s.stackFinish~="off"
	local ranks=custom and parts==1 and s.perStack and rank(spots,order)
	for i,spot in ipairs(spots) do
		spot.rank=ranks and ranks[i] or i
		spot.partRanks,spot.finalPart=nil,nil
		if parts>1 then
			local points=custom and ns.stackPoints(s,spot)
			if points and #points==parts then spot.partRanks=rank(points,order) end
			if effect then
				for j=1,parts do
					if (spot.partRanks and spot.partRanks[j] or j)==parts then spot.finalPart=j end
				end
			end
		elseif effect and (not s.perStack or spot.rank==#spots) then
			spot.finalPart=1
		end
	end
end
end

-- Ab wie vielen Stapeln die Kopie mit dieser Nummer erscheint.
local function spotThreshold(settings, index, total, spot, part, parts)
	if parts and parts>1 then
		local rank=spot.partRanks and spot.partRanks[part] or part
		return math.max(1,math.ceil(rank*settings.threshold/parts))
	end
	if not settings.perStack then return settings.threshold end
	return math.max(1, math.ceil((spot and spot.rank or index) * settings.threshold / total))
end

-------------------------------------------------------------------------------
-- Schrift für Zahlen und Namen (Totem-Leiste, Restzeit, Stapelzahl)
-------------------------------------------------------------------------------

local OUTLINE_FLAGS = { none = "", outline = "OUTLINE", thick = "THICKOUTLINE" }
local OUTLINE_ORDER = { "auto", "none", "outline", "thick" }
local OUTLINE_NAMES = { auto = L["like the action bars"], none = L["shadow only"], outline = L["outline"], thick = L["thick outline"] }

local function sharedMedia()
	return LibStub and LibStub("LibSharedMedia-3.0", true) or nil
end

-- Liefert Schriftdatei, Umriss-Angabe und ob die Schrift von EllesmereUI kommt.
-- "auto" folgt der Schrift der EllesmereUI-Aktionsleisten, sonst der des Spiels.
local function resolveFont()
	local font = db.font
	local eui = _G.EllesmereUI
	local path, flags, fromEUI
	if font.face == "auto" then
		if eui and eui.GetFontPath then
			local ok, found = pcall(eui.GetFontPath, "actionBars")
			if ok and type(found) == "string" and found ~= "" then path, fromEUI = found, true end
		end
	else
		local media = sharedMedia()
		if media then
			local ok, found = pcall(media.Fetch, media, "font", font.face, true)
			if ok and type(found) == "string" and found ~= "" then path = found end
		end
		if not path and font.face:find("[\\/]") then path = font.face end
	end
	path = path or STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
	if font.outline == "auto" then
		if eui and eui.GetFontOutlineFlag then
			local ok, found = pcall(eui.GetFontOutlineFlag, "actionBars")
			if ok and type(found) == "string" then flags = found end
		end
		flags = flags or "OUTLINE"
	else
		flags = OUTLINE_FLAGS[font.outline] or "OUTLINE"
	end
	return path, flags, fromEUI and font.outline == "auto"
end

-- Setzt die gewählte Schrift auf einen Text. Ohne Umriss bekommt er einen Schatten.
local function applyFont(fontString, size)
	if not (fontString and fontString.SetFont) then return end
	local path, flags, likeActionBars = resolveFont()
	local eui = _G.EllesmereUI
	-- EllesmereUI stellt Zahlen auf Symbolen selbst genau so ein wie auf den Aktionsleisten.
	if likeActionBars and eui and eui.ApplyIconTextFont and pcall(eui.ApplyIconTextFont, fontString, path, size, "actionBars") then return end
	local ok = pcall(fontString.SetFont, fontString, path, size, flags)
	if not ok or not fontString:GetFont() then
		pcall(fontString.SetFont, fontString, STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size, "OUTLINE")
		return
	end
	if flags == "" then
		fontString:SetShadowOffset(1, -1)
		fontString:SetShadowColor(0, 0, 0, 1)
	else
		fontString:SetShadowOffset(0, 0)
	end
end

-- Auswahl im Optionsfenster: automatisch, Schrift des Spiels, dann alle bei
-- LibSharedMedia angemeldeten Schriften
local function fontChoices()
	local list = { { key = "auto", name = L["Automatic (like the action bars)"] } }
	local media = sharedMedia()
	if media then
		local ok, names = pcall(media.List, media, "font")
		if ok and type(names) == "table" then
			for _, name in ipairs(names) do list[#list + 1] = { key = name, name = name } end
		end
	end
	return list
end

-------------------------------------------------------------------------------
-- Grafik eines Alarms: Textur oder Zaubersymbol
-------------------------------------------------------------------------------

-- Welches Symbol zeigt der Alarm in der Darstellung "Zaubersymbol"? Leer heißt:
-- das übliche Symbol des Alarms. Sonst ein Texturpfad, eine Zauber-ID oder ein
-- Zaubername, dessen Symbol das Spiel liefert.
function ns.visualSettings(alert)
	return ns.Studio and ns.Studio.VisualSettings(alert) or alert.s
end
local function resolveIcon(alert)
	local custom = ns.visualSettings(alert).iconSpell
	if type(custom) == "string" and custom ~= "" then
		if custom:find("[\\/]") then return custom end
		local lookup = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture
		if lookup then
			local ok, icon = pcall(lookup, tonumber(custom) or custom)
			if ok and icon ~= nil and not isSecret(icon) then return icon end
		end
	end
	if alert.def.defaultIcon then return alert.def.defaultIcon end
	-- Eigene Alarme: das Symbol der ersten bekannten Aura
	local lookup = (C_Spell and C_Spell.GetSpellTexture) or GetSpellTexture
	if lookup then
		for _, id in ipairs(sortedSpellIDs(alert)) do
			local ok, icon = pcall(lookup, id)
			if ok and icon ~= nil and not isSecret(icon) then return icon end
		end
	end
	return "Interface\\Icons\\INV_Misc_QuestionMark"
end

function ns.motion(settings)
	if settings.animation=="fade" or settings.animation=="bounce" then return settings.animation end
	return settings.pulse and "pulse" or "none"
end

-- Cache animation groups on reusable preview regions. Live regions play on show.
function ns.animateGraphic(region,kind)
	if region.alertMotion==kind then return end
	region.alertMotion=kind
	if region.motionGroup then region.motionGroup:Stop();region.motionGroup=nil end
	if kind=="none" then return end
	region.motionGroups=region.motionGroups or {}
	local group=region.motionGroups[kind]
	if not group then
		group=region:CreateAnimationGroup()
		if not group then return end
		region.motionGroups[kind]=group
		if kind=="bounce" then
			local move=group:CreateAnimation("Translation")
			move:SetOffset(0,10)
			move:SetDuration(.6)
			move:SetSmoothing("IN_OUT")
			group:SetLooping("BOUNCE")
		else
			local fade=group:CreateAnimation("Alpha")
			fade:SetFromAlpha(kind=="fade" and 0 or 1)
			fade:SetToAlpha(kind=="fade" and 1 or .45)
			fade:SetDuration(kind=="fade" and .25 or .45)
			fade:SetSmoothing("IN_OUT")
			if kind=="pulse" then group:SetLooping("BOUNCE") end
		end
		local host=region:GetParent()
		if not region.motionHook and host and host.HookScript then
			region.motionHook=true
			host:HookScript("OnShow",function() if region.motionGroup then region.motionGroup:Stop();region.motionGroup:Play() end end)
		end
	end
	region.motionGroup=group
	group:Play()
end
-- Eine Grafik besteht aus zwei Texturen: "back" ist die Fläche, die der Aufrufer
-- platziert (in der Symbol-Darstellung der Rahmen), "main" das Bild darin.
local function newGraphic(owner)
	return { owner = owner, back = owner:CreateTexture(nil, "ARTWORK"), main = owner:CreateTexture(nil, "OVERLAY") }
end

-- Richtet eine Grafik nach den Einstellungen ein. Mit "animate" pulsiert sie.
-- "partPath" zeigt statt des ganzen Bildes eines seiner Teile.
function ns.artworkColor(texture,settings,alpha)
	local enabled=settings.recolor==true
	if texture.SetDesaturated then texture:SetDesaturated(enabled) end
	if enabled then
		local c=settings.color
		texture:SetVertexColor(c[1],c[2],c[3],alpha)
	else
		texture:SetVertexColor(1,1,1,alpha)
	end
end

-- Keep the optional layers on the same host as the picture for clipping and alpha.
-- Reuse them across preview changes. No per-frame work or extra files.
function ns.hideArtLayers(texture,first,styling)
	if not first and not styling then
		if texture.stackGlow then ns.animateGraphic(texture.stackGlow,"none");texture.stackGlow:Hide() end
		if texture.stackPulse then ns.animateGraphic(texture,"none");texture.stackPulse=nil end
	end
	local layers=texture.artLayers
	if not layers then return end
	for i=first or 1,#layers do
		ns.animateGraphic(layers[i],"none")
		layers[i]:Hide()
	end
end

function ns.paintArt(texture,owner,path,s,alpha,blend,spot,animate,anchor)
	ns.setArtBlend(texture,blend)
	ns.artworkColor(texture,s,alpha)
	local effect=s.artEffect
	if texture.activeArtEffect~=effect then
		ns.hideArtLayers(texture,nil,true)
		texture.activeArtEffect=effect
		if animate then ns.animateGraphic(texture,"none") end
	end
	if not ns.artEffects[effect] or effect=="NONE" then
		ns.hideArtLayers(texture,nil,true)
		return
	end
	local layers=texture.artLayers or {}
	texture.artLayers=layers
	local size=anchor and math.min(8,math.max(1,(s.size or 100)*.022)) or 1
	local motion=animate and ns.motion(s) or "none"
	local count=0
	local function layer(dx,dy,pad,r,g,b,strength,mode,gray)
		count=count+1
		local t=layers[count]
		if not t then
			t=owner:CreateTexture(nil,"ARTWORK",nil,-1)
			layers[count]=t
		end
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT",anchor or texture,"TOPLEFT",(dx-pad)*size,(dy+pad)*size)
		t:SetPoint("BOTTOMRIGHT",anchor or texture,"BOTTOMRIGHT",(dx+pad)*size,(dy-pad)*size)
		t:SetTexture(path)
		t:SetTexCoord(0,1,0,1)
		if t.SetRotation then t:SetRotation(0) end
		if spot then orientTexture(t,spot,s) end
		t:SetBlendMode(mode)
		if t.SetDesaturated then t:SetDesaturated(gray) end
		t:SetVertexColor(r,g,b,alpha*strength)
		t:Show()
		ns.animateGraphic(t,motion)
	end
	if effect=="SHADOW" then
		layer(1.3,-1.3,.25,0,0,0,.8,"BLEND",false)
	elseif effect=="GLOW" then
		local tint=s.recolor==true
		local r,g,b=1,1,1
		if tint then r,g,b=s.color[1],s.color[2],s.color[3] end
		layer(0,0,2.4,r,g,b,.18,"ADD",tint)
		layer(0,0,1.3,r,g,b,.32,"ADD",tint)
		layer(0,0,.55,r,g,b,.56,"ADD",tint)
	else
		layer(-1,0,.45,.04,.94,1,.95,"ADD",true)
		layer(1,0,.45,1,.06,.65,.95,"ADD",true)
		layer(0,0,1.9,.45,.24,1,.34,"ADD",true)
	end
	ns.hideArtLayers(texture,count+1)
end

-- The highlight belongs to the threshold-gated texture. Its alpha follows
-- the artwork, so transparent parts never light up their entire bounding box.
function ns.stackHighlight(graphic,settings,spot,part,path,animate)
	local main=graphic.main
	local effect=spot.finalPart==(part or 1) and settings.stackFinish
	if effect=="glow" then
		local glow=main.stackGlow or graphic.owner:CreateTexture(nil,"OVERLAY",nil,2)
		main.stackGlow=glow
		glow:ClearAllPoints()
		glow:SetAllPoints(main)
		glow:SetTexture(path)
		glow:SetBlendMode("ADD")
		glow:SetVertexColor(1,.82,.34,settings.alpha)
		if glow.SetDesaturated then glow:SetDesaturated(true) end
		glow:SetTexCoord(0,1,0,1)
		if glow.SetRotation then glow:SetRotation(0) end
		if settings.display=="icon" then
			local crop=settings.iconZoom/100
			glow:SetTexCoord(crop,1-crop,crop,1-crop)
			graphic.back:SetColorTexture(1,.73,.19,settings.iconBorder>0 and settings.alpha or 0)
		else orientTexture(glow,spot,settings) end
		ns.animateGraphic(glow,animate and ns.motion(settings) or "none")
		glow:Show()
	elseif main.stackGlow then
		ns.animateGraphic(main.stackGlow,"none")
		main.stackGlow:Hide()
	end
	if effect=="pulse" then
		main.stackPulse=true
		ns.animateGraphic(main,"pulse")
	elseif main.stackPulse then
		main.stackPulse=nil
		ns.animateGraphic(main,animate and ns.motion(settings) or "none")
	end
end

local function styleGraphic(graphic, alert, spot, animate, partPath, part)
	local settings = ns.visualSettings(alert)
	local back, main = graphic.back, graphic.main
	local picture
	main:ClearAllPoints()
	main:SetTexCoord(0, 1, 0, 1)
	if main.SetRotation then main:SetRotation(0) end
	if settings.display == "icon" then
		-- Zaubersymbol im Stil von EllesmereUI: quadratisch, herangezoomt, dünner Rahmen
		local border = settings.iconBorder
		local color = settings.iconBorderColor
		back:SetColorTexture(color[1], color[2], color[3], border > 0 and settings.alpha or 0)
		main:SetPoint("TOPLEFT", back, "TOPLEFT", border, -border)
		main:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT", -border, border)
		ns.hideArtLayers(main,nil,true)
		picture=resolveIcon(alert)
		main:SetTexture(picture)
		main:SetBlendMode("BLEND")
		if main.SetDesaturated then main:SetDesaturated(false) end
		main:SetVertexColor(1, 1, 1, settings.alpha)
		local crop = settings.iconZoom / 100
		main:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
	else
		local path, blend = resolveTexture(settings)
		back:SetColorTexture(0, 0, 0, 0)
		main:SetAllPoints(back)
		picture=partPath or path
		main:SetTexture(picture)
		ns.paintArt(main,graphic.owner,partPath or path,settings,settings.alpha,blend,spot,animate,back)
		orientTexture(main, spot, settings)
	end
	-- Am Bild verankern, damit der Ausschnitt des Spiels den Text mit ausblendet.
	-- Bei mehrteiligen Bildern genügt der erste Teil.
	if type(settings.caption) == "string" and settings.caption ~= "" and (not part or part == 1) then
		local label = graphic.caption or graphic.owner:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
		graphic.caption = label
		label:ClearAllPoints()
		label:SetPoint("TOP", back, "TOP", 0, -3)
		label:SetWidth(math.max(1, (spot.size or settings.size) - 4))
		if label.SetWordWrap then label:SetWordWrap(false) end
		applyFont(label, math.max(10, math.min(18, math.floor((spot.size or settings.size) / 5))))
		label:SetText((settings.caption:gsub("|", "||"):gsub("[\r\n]", " ")))
		label:SetAlpha(settings.alpha)
		label:Show()
	elseif graphic.caption then
		graphic.caption:Hide()
	end
	if animate then
		local kind=ns.motion(settings)
		if spot.finalPart~=(part or 1) or settings.stackFinish~="pulse" then ns.animateGraphic(main,kind) end
		ns.animateGraphic(back,settings.display=="icon" and kind or "none")
	end
	ns.stackHighlight(graphic,settings,spot,part,picture,animate)
end

-------------------------------------------------------------------------------
-- Vorschau (zum Verschieben und Testen) und Notfall-Anzeige ohne AuraContainer
-------------------------------------------------------------------------------

-- Die Vorschau deckt alle Kopien ab. "offset" ist der Abstand ihrer Mitte zur
-- Mitte der Anordnung, zum Beispiel bei einem Bogen, der nur unten liegt.
local function previewBounds(settings)
	local spots = computeSpots(settings)
	local minX,maxX,minY,maxY=math.huge,-math.huge,math.huge,-math.huge
	for _,spot in ipairs(spots) do
		local r=(spot.size or settings.size)/2
		minX,maxX=math.min(minX,spot.x-r),math.max(maxX,spot.x+r)
		minY,maxY=math.min(minY,spot.y-r),math.max(maxY,spot.y+r)
	end
	return spots,(minX+maxX)/2,(minY+maxY)/2,maxX-minX,maxY-minY
end

-- Ein Schritt pro Alarm, nur für die aktuelle Konfiguration und nie in den SavedVariables.
function ns.movePreview(alert, x, y)
	local s = alert.s
	if x == s.x and y == s.y then return false end
	alert.lastMove = { settings = s, x = s.x, y = s.y, toX = x, toY = y }
	s.x, s.y = x, y
	return true
end

local function getPreview(alert)
	if alert.preview then return alert.preview end
	local preview = CreateFrame("Frame", "ShamanAlertsPreview_" .. alert.key, UIParent)
	preview:Hide()
	preview:SetFrameStrata("HIGH")
	preview:SetClampedToScreen(true)
	preview.graphics = {}
	preview.textures = {} -- die Bilder der Grafiken, in derselben Reihenfolge
	preview.label = preview:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	preview.label:SetPoint("TOP", preview, "BOTTOM", 0, -4)
	preview.label:SetText(alert.def.title .. L[": drag to move"])
	preview.label:Hide()
	preview:RegisterForDrag("LeftButton")
	preview:SetScript("OnDragStart", function(self)
		if state.moving == alert then
			self.dragSettings = alert.s
			self:StartMoving()
		end
	end)
	preview:SetScript("OnDragStop", function(self)
		local settings = self.dragSettings
		if not settings then return end
		self.dragSettings = nil
		self:StopMovingOrSizing()
		if state.moving ~= alert or settings ~= alert.s or alerts[alert.key] ~= alert then return end
		local centerX, centerY = self:GetCenter()
		local parentX, parentY = UIParent:GetCenter()
		local _, offsetX, offsetY = previewBounds(alert.s)
		local moved = centerX and parentX and ns.movePreview(alert,
			math.floor(centerX - parentX - offsetX + 0.5),
			math.floor(centerY - parentY - offsetY + 0.5))
		self:ClearAllPoints()
		self:SetPoint("CENTER", UIParent, "CENTER", alert.s.x + offsetX, alert.s.y + offsetY)
		if not moved then return end
		if ns.RefreshOptions then ns.RefreshOptions() end
		if ns.scheduleBuild then ns.scheduleBuild(alert) end
	end)
	alert.preview = preview
	return preview
end

function ns.hidePiece(g)
	g.back:Hide()
	g.main:Hide()
	ns.hideArtLayers(g.main)
	if g.caption then g.caption:Hide() end
end

local function applyPreview(alert, stacks)
	local preview = getPreview(alert)
	local settings = stacks and ns.visualSettings(alert) or alert.s
	local spots, offsetX, offsetY, width, height = previewBounds(settings)
	local stacked=alert.def.kind=="stacks" or alert.def.kind=="combo"
	local stepped=ns.Proc.phase(preview,{s=settings,def=alert.def},stacks,1,alert.buildToken or settings,offsetX,offsetY)
	local preset=stacked and settings.display~="icon" and TEXTURES[settings.texture]
	local parts=preset and preset.parts or 1
	if stacked then ns.planStacks(settings,spots,parts) end
	preview:SetSize(width, height)
	preview:ClearAllPoints()
	preview:SetPoint("CENTER", UIParent, "CENTER", settings.x + offsetX, settings.y + offsetY)
	for index, spot in ipairs(spots) do
		local graphic = preview.graphics[index]
		if not graphic then
			graphic = newGraphic(preview)
			preview.graphics[index] = graphic
			preview.textures[index] = graphic.main
		end
		graphic.back:ClearAllPoints()
		graphic.back:SetSize(spot.size or settings.size, spot.size or settings.size)
		graphic.back:SetPoint("CENTER", preview, "CENTER", spot.x - offsetX, spot.y - offsetY)
		for part=1,parts do
			local piece=graphic
			if part>1 then
				graphic.pieces=graphic.pieces or {}
				piece=graphic.pieces[part-1]
				if not piece then
					piece=newGraphic(preview)
					piece.back:SetAllPoints(graphic.back)
					graphic.pieces[part-1]=piece
				end
			end
			local visible=not stepped and (not stacks or stacks>=spotThreshold(settings,index,#spots,spot,part,parts))
			if visible then
				styleGraphic(piece,alert,spot,true,parts>1 and preset.partPath:format(part) or nil,part)
				piece.back:Show()
				piece.main:Show()
			else ns.hidePiece(piece) end
		end
		if graphic.pieces then
			for i=parts,#graphic.pieces do ns.hidePiece(graphic.pieces[i]) end
		end
	end
	for index = #spots + 1, #preview.graphics do
		local g=preview.graphics[index]
		ns.hidePiece(g)
		if g.pieces then for _,piece in ipairs(g.pieces) do ns.hidePiece(piece) end end
	end
	preview.texture = preview.textures[1]
	ns.Proc.labels(preview,alert,stacks,offsetX,offsetY)
	if stepped and preview.procCount then preview.procCount:Hide() end
	if ns.Studio and ns.Studio.PositionNormal then ns.Studio.PositionNormal(preview,alert,spots) end
end

-- Zeigt die Vorschau eines Alarms zum Verschieben. nil beendet das Verschieben.
local function setMoving(alert)
	local previous = state.moving
	state.moving = alert
	if previous and previous ~= alert and previous.preview then
		if previous.preview.dragSettings then
			previous.preview.dragSettings = nil
			previous.preview:StopMovingOrSizing()
		end
		previous.preview:SetMovable(false)
		previous.preview:EnableMouse(false)
		previous.preview.label:Hide()
		if previous.preview.placement then previous.preview.placement:Hide() end
		previous.preview:Hide()
	end
	if alert then
		local preview = getPreview(alert)
		applyPreview(alert)
		preview:SetMovable(true)
		preview:EnableMouse(true)
		preview.label:Hide()
		preview:Show()
	end
end

-------------------------------------------------------------------------------
-- Anzeige über Blizzards AuraContainer
-------------------------------------------------------------------------------

local function ensureContainerSupport(slotsOnly)
	if state.containerOK ~= nil then
		if slotsOnly then return state.stackSlotsOK end
		return state.containerOK
	end
	if C_AddOns and C_AddOns.IsAddOnLoaded and not C_AddOns.IsAddOnLoaded(CONTAINER_ADDON) then
		if inCombat() then return false end -- später erneut versuchen
		if C_AddOns.LoadAddOn then pcall(C_AddOns.LoadAddOn, CONTAINER_ADDON) end
	end
	local ok, probe = pcall(CreateFrame, "AuraContainer", nil, UIParent, CONTAINER_TEMPLATE)
	local supported = ok and probe ~= nil
		and type(probe.AddAuraSlot) == "function"
		and type(probe.SetUnit) == "function"
		and type(probe.SetEnabled) == "function"
		and type(probe.UpdateAllAuras) == "function"
	if ok and probe then
		pcall(probe.SetEnabled, probe, false)
		pcall(probe.Hide, probe)
	end
	-- Stapel benötigen nur Slots. Die direkte Ersatzausgabe kann im Kampf gesperrt sein.
	state.stackSlotsOK = supported and true or false
	state.containerOK = supported and type(probe.AddAuraGroup) == "function" or false
	if slotsOnly then return state.stackSlotsOK end
	return state.containerOK
end

-- Frames, deren Lage von einem AuraButton abhängt, brauchen diese Vorlage.
local function createLayoutFrame(parent)
	local ok, frame = pcall(CreateFrame, "Frame", nil, parent, HOST_TEMPLATE)
	if not ok or not frame then frame = CreateFrame("Frame", nil, parent) end
	frame:EnableMouse(false)
	return frame
end

local function quietButton(button)
	button:EnableMouse(false)
	if button.SetMouseClickEnabled then button:SetMouseClickEnabled(false) end
	if button.SetMouseMotionEnabled then button:SetMouseMotionEnabled(false) end
end

local function spellFilter(alert)
	-- Ohne Liste: Das Spiel wählt selbst über den Filter (etwa jeden Buff, den man reinigen kann).
	if alert.def.anyAura then return nil end
	return { includeSpellIDs = copyTable(alert.s.spellIDs) }
end

-- Stapel-Alarm. Jede Kopie ist ein eigener AuraButton an ihrem Platz. Alles am
-- AuraButton muss im Initializer eingerichtet werden, danach sperrt das Spiel ihn.
-- Besteht das gewählte Bild aus Teilen, liegt an jedem Platz je Teil eine Ebene:
-- Teil 1 erscheint mit den ersten Stapeln, das letzte Teil an der Schwelle.
local function buildStacks(alert, countOnly)
	local settings = ns.visualSettings(alert)
	local spots = computeSpots(settings)

	-- Keep opacity on our own parent. The client owns the aura slots in combat.
	local wrap = CreateFrame("Frame", nil, UIParent)
	wrap:SetAllPoints(UIParent)
	wrap:EnableMouse(false)
	local container = CreateFrame("AuraContainer", nil, wrap, CONTAINER_TEMPLATE)
	alert.current = { container = container, containers = { container }, frames = { wrap }, visuals = {}, stackWrap = wrap, countOnly = countOnly }
	container:SetAllPoints(UIParent)
	container:SetUnit(alert.def.unit)

	local preset = settings.display ~= "icon" and TEXTURES[settings.texture] or nil
	local parts = preset and preset.parts or 1
	alert.current.parts = parts
	ns.planStacks(settings,spots,parts)
	local function procHost(w,h,x,y)
		local host=createLayoutFrame(UIParent)
		host:SetSize(w,h)
		host:SetPoint("CENTER",UIParent,"CENTER",x,y)
		table.insert(alert.current.frames,host)
		return host
	end
	local special = countOnly or ns.Proc.stack(alert,settings,container,spellFilter(alert),spots,procHost)
	for index, spot in ipairs(spots) do
		if special then break end
		local size=spot.size or settings.size
		local step=size+STEP_GAP
		local host = createLayoutFrame(UIParent)
		host:SetSize(size, size)
		host:SetPoint("CENTER", UIParent, "CENTER", settings.x + spot.x, settings.y + spot.y)
		table.insert(alert.current.frames, host)

		for part = 1, parts do
		local threshold = spotThreshold(settings,index,#spots,spot,part,parts)
		local partPath = nil
		if parts > 1 then
			partPath = preset.partPath:format(part)
		end
		local initialized
		local slot = container:AddAuraSlot((index == 1 and "alert" or ("alert" .. index)) .. (part == 1 and "" or ("p" .. part)), alert.def.filter, {
			candidateFilters = spellFilter(alert),
			initializeFrame = function(button)
				local ok, err = pcall(function()
					button:ClearAllPoints()
					button:SetAllPoints(host)
					quietButton(button)

					local clip = CreateFrame("Frame", nil, button)
					clip:SetAllPoints(button)
					clip:SetClipsChildren(true)

					-- Unsichtbare Leiste, deren Füllung pro Stapel um "step" nach rechts wächst.
					-- Ihr rechtes Ende liegt genau am rechten Rand des sichtbaren Ausschnitts.
					local bar = CreateFrame("StatusBar", nil, clip)
					bar:SetSize(step * threshold, size)
					bar:SetPoint("RIGHT", clip, "RIGHT", 0, 0)
					bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
					bar:SetStatusBarColor(0, 0, 0, 0)
					bar:SetMinMaxValues(0, threshold)
					bar:SetValue(0)

					-- Die Textur hängt am Ende der Füllung. Unter der Schwelle steht sie
					-- links außerhalb des Ausschnitts, ab der Schwelle genau darin.
					local graphic = newGraphic(bar)
					graphic.back:SetSize(size, size)
					graphic.back:SetPoint("RIGHT", bar:GetStatusBarTexture(), "RIGHT", 0, 0)
					styleGraphic(graphic, alert, spot, true, partPath, part)

					local immediate = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
					local set = pcall(button.SetApplicationBar, button, bar, { maxApplications = threshold, interpolation = immediate })
					if not set then button:SetApplicationBar(bar, { maxApplications = threshold }) end
				end)
				if ok then initialized=true else alert.initError = tostring(err) end
			end,
		})
		if not slot and not initialized then error(L["AddAuraSlot did not return a button"]) end
		end
	end

	if alert.initError then error(alert.initError) end
	if settings.icon or countOnly then
		local iconHost = createLayoutFrame(UIParent)
		iconHost:SetSize(36, 36)
		iconHost:SetPoint("CENTER", UIParent, "CENTER", settings.x, settings.y)
		table.insert(alert.current.frames, iconHost)
		local initialized
		local slot = container:AddAuraSlot("icon", alert.def.filter, {
			candidateFilters = spellFilter(alert),
			initializeFrame = function(button)
				local ok, err = pcall(function()
					button:ClearAllPoints()
					button:SetAllPoints(iconHost)
					quietButton(button)
					local icon = button:CreateTexture(nil, "ARTWORK")
					icon:SetAllPoints(button)
					icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
					button:SetIcon(icon)
					local count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalLarge")
					count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 2)
					applyFont(count, db.font.timerSize)
					button:SetApplicationCount(count)
				end)
				if ok then initialized=true else alert.initError = alert.initError or tostring(err) end
			end,
		})
		if countOnly and (alert.initError or not (slot or initialized)) then
			error(alert.initError or "No stack counter")
		end
	end

	container:SetEnabled(true)
	container:Show()
	container:UpdateAllAuras()
end

-- Früh auffrischen: Ein Fehlt-Alarm kann schon erscheinen, wenn die Aura nur
-- noch wenige Sekunden läuft. Die Restzeit verrät das Spiel im Kampf nicht,
-- deshalb stoppt das Addon selbst mit: Die Uhr startet, sobald der Spieler den
-- Zauber des Alarms wirkt, und läuft so lange, wie die Aura dauert.
-- Umgekehrte Anzeige (2.79.5): Ein Fehlt-Alarm zeigt sich, solange die Aura da ist, ein "ist aktiv"-Alarm,
-- solange sie fehlt, ein "Zauber bereit"-Alarm, solange der Zauber abklingt. Was sagt, ob sich der Zauber
-- gerade lohnt oder wirken lässt (Mana, Leben des Ziels, Gegnerzahl, Rangfolge), gilt dann nicht.
ns.INVERTIBLE = INVERTIBLE_KINDS
function ns.inverted(alert)
	return alert.s.invert == true and INVERTIBLE_KINDS[alert.def.kind] == true
end
-- Zeigt der Aura-Alarm, solange die Aura da ist? Dann kann er ihre Restzeit zeigen.
function ns.showsPresent(alert)
	return (alert.def.kind == "active") ~= ns.inverted(alert)
end
-- Zeigt der Alarm eine Restzeit: die der Aura oder, umgekehrt bei "Zauber bereit", die der Abklingzeit?
function ns.showsTimer(alert)
	local kind = alert.def.kind
	if not ns.visualSettings(alert).timer then return false end
	if kind == "ready" then return ns.inverted(alert) end
	return (kind == "active" or kind == "missing") and ns.showsPresent(alert)
end

local function refreshSeconds(alert)
	if alert.def.kind ~= "missing" or ns.inverted(alert) then return 0 end
	local seconds, duration = alert.s.refresh or 0, alert.s.auraDuration or 0
	if seconds <= 0 or duration <= 0 then return 0 end
	return seconds
end

local function targetGUID()
	if type(UnitGUID) ~= "function" then return nil end
	local ok, guid = pcall(UnitGUID, "target")
	if not ok or guid == nil or isSecret(guid) then return nil end
	return guid
end

-- Der Spieler hat einen Zauber gewirkt: bei den passenden Alarmen die Uhr starten.
local function noteCast(spellID)
	if isSecret(spellID) or type(spellID) ~= "number" then return end
	local name
	if C_Spell and C_Spell.GetSpellName then
		local ok, found = pcall(C_Spell.GetSpellName, spellID)
		if ok and type(found) == "string" and not isSecret(found) then name = found end
	end
	local at = GetTime and GetTime() or 0
	for _, alert in ipairs(alerts) do
		-- 2.79.8: merken, wann der Zauber eines "Zauber bereit"-Alarms zuletzt gewirkt wurde (für "Pause nach", ns.pausedNow)
		if alert.def.kind == "ready" and (alert.s.spellIDs[spellID] or (name and auraNames(alert)[name])) then
			alert.usedAt = at
		end
		if alert.def.kind == "missing" and (alert.s.spellIDs[spellID] or (name and auraNames(alert)[name])) then
			alert.castAt = at
			-- false heißt: Das Spiel verrät nicht, auf wen der Zauber ging.
			alert.castTarget = nil
			if alert.def.unit == "target" then
				alert.castTarget = targetGUID() or false
				-- Nur noch laufende Uhren behalten, einschließlich der kurzen Nachfrist in refreshDue.
				local cutoff = alert.castAt - (alert.s.auraDuration or 0) - 1
				for key, at in pairs(alert.dots or {}) do if at <= cutoff then alert.dots[key] = nil end end
				for key, at in pairs(alert.visits or {}) do if at <= cutoff then alert.visits[key] = nil end end
				-- je Ziel merken, wann der Debuff zuletzt gewirkt wurde (für "Ziel wechseln", ns.spreadWanted)
				if alert.castTarget then
					alert.dots = alert.dots or {}
					alert.dots[alert.castTarget] = alert.castAt
				end
				-- 2.79.7: Verrät das Spiel nicht, wer das Ziel ist, zählt stattdessen der Zielwechsel (ns.dotVisits)
				alert.visits = alert.visits or {}
				alert.visits[state.targetEpoch or 0] = alert.castAt
			end
		end
	end
end

-- Bei verborgener Ziel-ID gilt der letzte Treffer nur bis zum Zielwechsel.
function ns.castOnUnit(alert, guid)
	if alert.castTarget == false and alert.castAt then return alert.castAt end
	if guid and guid ~= alert.castTarget then return alert.dots and alert.dots[guid] end
	if guid == alert.castTarget then return alert.castAt end
end

-- Wie viele Sekunden läuft die Aura nach der eigenen Uhr noch? nil heißt: Die
-- Uhr läuft nicht, oder sie gilt einem anderen Ziel.
local function refreshRemaining(alert)
	local castAt = alert.castAt
	if alert.def.unit == "target" then castAt = ns.castOnUnit(alert, targetGUID()) end
	if not castAt then return nil end
	return castAt + (alert.s.auraDuration or 0) - (GetTime and GetTime() or 0)
end

-- Ist jetzt die Zeit zum frühen Auffrischen? Nach dem Ablauf gilt das noch
-- einen Moment weiter, bis das Spiel die Aura wirklich entfernt hat.
local function refreshDue(alert)
	local seconds = refreshSeconds(alert)
	if seconds <= 0 then return false end
	local remaining = refreshRemaining(alert)
	return remaining ~= nil and remaining <= seconds and remaining > -1
end

-- Taste an der Grafik: Auf Wunsch steht bei jedem Alarm, auf welcher Taste sein
-- Zauber liegt, in einer Ecke, an einer Seite oder in der Mitte des Bildes.
-- Der Text hängt an der Grafik und erscheint mit ihr.
ns.HOTKEY_PLACES = { "BOTTOMRIGHT", "BOTTOM", "BOTTOMLEFT", "LEFT", "TOPLEFT", "TOP", "TOPRIGHT", "RIGHT", "CENTER" }
ns.HOTKEY_PLACE_NAMES = {
	BOTTOMRIGHT = L["bottom right"], BOTTOM = L["bottom"], BOTTOMLEFT = L["bottom left"], LEFT = L["left"], TOPLEFT = L["top left"],
	TOP = L["top"], TOPRIGHT = L["top right"], RIGHT = L["right"], CENTER = L["center"],
}

function ns.placeHotkey(text, visual)
	local place = ns.HOTKEY_PLACE_NAMES[db.hotkeyPlace] and db.hotkeyPlace or "BOTTOMRIGHT"
	local inset = 4
	local x = place:find("LEFT", 1, true) and inset or (place:find("RIGHT", 1, true) and -inset or 0)
	local y = place:find("TOP", 1, true) and -inset or (place:find("BOTTOM", 1, true) and inset or 0)
	text:ClearAllPoints()
	text:SetPoint(place, visual, place, x, y)
end

function ns.attachHotkey(visual)
	local text = visual:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
	ns.placeHotkey(text, visual)
	text:SetText("")
	visual.hotkey = text
	state.hotkeysDirty = true
end

-- Die Zauber, die ein Alarm zum Wirken nahelegt: Namen und IDs, oder nil.
function ns.hotkeySpells(alert)
	local kind = alert.def.kind
	if kind == "weapon" then
		local id = ns.IMBUE_SPELLS[alert.s.mainImbue or ""]
		if not id then return nil end
		return nil, { [id] = true }
	end
	if kind ~= "ready" and kind ~= "missing" then return nil end
	if ns.inverted(alert) then return nil end -- zeigt, was läuft, und fordert zu nichts auf
	local preferred = kind == "ready" and not alert.def.items and ns.readySpellOf(alert) or nil
	return auraNames(alert), alert.s.spellIDs, preferred
end

-- Alle Grafiken eines Alarms, auch die Kopien, die hinter einem anderen Alarm zurückstehen.
function ns.allVisuals(current)
	local list = {}
	for _, visual in ipairs(current.visuals or {}) do list[#list + 1] = visual end
	if current.gated then
		for _, visual in ipairs(current.gated.present or {}) do list[#list + 1] = visual end
		for _, visual in ipairs(current.gated.low or {}) do list[#list + 1] = visual end
	end
	return list
end

-- Schreibt die Tasten unter die Grafiken (oder leert sie, wenn ausgeschaltet).
function ns.refreshHotkeys()
	for _, alert in ipairs(alerts) do
		if alert.current and alert.current.visuals then
			local key = ""
			if db.hotkeys and ns.Hotkeys then
				local names, ids, preferred = ns.hotkeySpells(alert)
				if names or ids then key = ns.Hotkeys.ForSpells(names, ids, preferred) or "" end
				if alert.def.items and ns.Hotkeys.ForItems then key = ns.Hotkeys.ForItems(alert.def.items) or key end
			end
			alert.hotkey = key
			for _, visual in ipairs(ns.allVisuals(alert.current)) do
				if visual.hotkey then
					applyFont(visual.hotkey, db.font.hotkeySize or db.font.timerSize)
					if visual.hotkey.SetTextColor then visual.hotkey:SetTextColor(1, 1, 1) end
					ns.placeHotkey(visual.hotkey, visual)
					visual.hotkey:SetText(key)
				end
			end
		end
	end
	if ns.Totems and ns.Totems.RefreshHotkeys then ns.Totems.RefreshHotkeys() end
end

-- Alarme "fehlt" und "ist aktiv". Der Container enthält höchstens ein Element,
-- das so breit ist wie die Grafik, und passt seine Breite dem Inhalt an. Der
-- sichtbare Ausschnitt hängt an seiner rechten Kante:
--   fehlt:     Ohne Aura liegt der Ausschnitt über der Grafik. Ist die Aura da,
--              rutscht er um eine Grafikbreite weiter und verdeckt sie.
--   ist aktiv: Der Ausschnitt liegt eine Grafikbreite links. Erst wenn die Aura
--              da ist, rutscht er über die Grafik.
local function buildPresence(alert)
	local settings = ns.visualSettings(alert)
	local active = ns.showsPresent(alert) -- "ist aktiv", oder "fehlt" mit umgekehrter Anzeige
	local axis = AnchorUtil and AnchorUtil.FlowLayoutAxis and AnchorUtil.FlowLayoutAxis.Horizontal
	if axis == nil then error(L["AnchorUtil.FlowLayoutAxis is missing in this client"]) end

	alert.current = { containers = {}, frames = {}, visuals = {}, leads = {} }
	local hosts = {}
	local spots = computeSpots(settings)
	for _, spot in ipairs(spots) do
		local size=spot.size or settings.size
		local host = createLayoutFrame(UIParent)
		host:SetSize(size, size)
		host:SetPoint("CENTER", UIParent, "CENTER", settings.x + spot.x, settings.y + spot.y)
		hosts[#hosts + 1] = host

		local container = CreateFrame("AuraContainer", nil, UIParent, CONTAINER_TEMPLATE .. "," .. HOST_TEMPLATE)
		local clip = createLayoutFrame(UIParent)
		table.insert(alert.current.containers, container)
		table.insert(alert.current.frames, host)
		table.insert(alert.current.frames, clip)
		container:SetEnabled(false)
		container:Hide()
		container:SetAlpha(0)
		container:ClearAllPoints()
		container:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)

		clip:SetClipsChildren(true)
		clip:SetSize(size, size)
		clip:ClearAllPoints()
		clip:SetPoint("TOPLEFT", container, "TOPRIGHT", active and -(size + 1) or -1, 0)

		-- Der Inhalt hängt am festen Host, nur der Ausschnitt bewegt sich.
		local content = createLayoutFrame(clip)
		content:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
		content:SetSize(size, size)
		table.insert(alert.current.leads, content) -- trägt die Deckkraft der Vorlaufzeit

		-- Diesen Rahmen blendet das Addon selbst ein und aus (Kampf, Ziel).
		local wrap = ns.reachWrap(content, true)
		local visual = createLayoutFrame(wrap)
		visual.reachWrap = wrap
		visual:SetAllPoints(content)
		visual:Hide()
		local graphic = newGraphic(visual)
		graphic.back:SetAllPoints(visual)
		styleGraphic(graphic, alert, spot, true)
		table.insert(alert.current.visuals, visual)
		ns.attachHotkey(visual)

		container:SetFlowLayoutAxis(axis)
		container:SetFlowLayoutAnchorPoint("TOPLEFT")
		container:SetFlowLayoutGrowthDirection(1, -1)
		container:SetFlowLayoutPadding(0, 0, 0, 0)
		container:SetFlowLayoutMaximumLineSize(size + 2)
		container:AddAuraGroup("present", alert.def.filter, {
			maxFrameCount = 1,
			candidateFilters = spellFilter(alert),
			layout = { elementWidth = size + 1, elementHeight = size, elementSpacing = 0, lineSpacing = 0, groupSpacing = 0, groupLineSpacing = 0 },
			initializeFrame = function(button)
				button:SetSize(1, 1)
				button:EnableMouse(false)
			end,
		})
		if container.SetAuraGroupMaxFrameCount then pcall(container.SetAuraGroupMaxFrameCount, container, "present", 1) end

		container:SetUnit(alert.def.unit)
		container:SetEnabled(true)
		container:Show()
		container:UpdateAllAuras()
	end
	alert.current.container = alert.current.containers[1]
	alert.current.visual = alert.current.visuals[1]

	-- Früh auffrischen: je Stelle eine weitere Kopie der Grafik im Ausschnitt
	-- "Aura ist da". Das Addon blendet sie nur ein, solange seine Uhr die letzten
	-- Sekunden anzeigt. Fehlt die Aura trotzdem (verfehlt, widerstanden), bleibt
	-- sie unsichtbar und die gewöhnliche Kopie zeigt den Alarm.
	if refreshSeconds(alert) > 0 then
		alert.current.early = {}
		for index, host in ipairs(hosts) do
			local size=spots[index].size or settings.size
			local clip = createLayoutFrame(UIParent)
			table.insert(alert.current.frames, clip)
			clip:SetClipsChildren(true)
			clip:SetSize(size, size)
			clip:ClearAllPoints()
			clip:SetPoint("TOPLEFT", alert.current.containers[index], "TOPRIGHT", -(size + 1), 0)
			local content = createLayoutFrame(clip)
			content:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
			content:SetSize(size, size)
			table.insert(alert.current.leads, content)
			local wrap = ns.reachWrap(content, true)
			local visual = createLayoutFrame(wrap)
			visual.reachWrap = wrap
			visual:SetAllPoints(content)
			visual:Hide()
			local graphic = newGraphic(visual)
			graphic.back:SetAllPoints(visual)
			styleGraphic(graphic, alert, spots[index], true)
			table.insert(alert.current.visuals, visual)
			alert.current.early[visual] = true
			ns.attachHotkey(visual)
		end
	end

	-- Restzeit: Ein eigener Container mit einem AuraButton je Kopie. Das Spiel
	-- schreibt die herunterzählende Zeit selbst in den Text unter der Grafik.
	if ns.showsTimer(alert) then
		local timers = CreateFrame("AuraContainer", nil, UIParent, CONTAINER_TEMPLATE)
		table.insert(alert.current.containers, timers)
		alert.current.timers = timers
		timers:SetAllPoints(UIParent)
		timers:SetUnit(alert.def.unit)
		for index, host in ipairs(hosts) do
			timers:AddAuraSlot("timer" .. index, alert.def.filter, {
				candidateFilters = spellFilter(alert),
				initializeFrame = function(button)
					local ok, err = pcall(function()
						button:ClearAllPoints()
						button:SetAllPoints(host)
						quietButton(button)
						local text = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
						text:SetPoint("TOP", button, "BOTTOM", 0, -2)
						applyFont(text, db.font.timerSize)
						ns.Proc.time(text,button,settings,db.font.timerSize)
						button:SetDurationText(text)
					end)
					if not ok then alert.initError = alert.initError or tostring(err) end
				end,
			})
		end
		timers:SetEnabled(true)
		timers:Show()
		timers:UpdateAllAuras()
	end
end

-- Waffen-Alarm und "Zauber bereit": einfache eigene Frames, die das Addon
-- selbst ein- und ausblendet.
local function buildPlain(alert)
	local settings = ns.visualSettings(alert)
	alert.current = { containers = {}, frames = {}, visuals = {}, leads = {} }
	for _, spot in ipairs(computeSpots(settings)) do
		-- "lead" trägt die Deckkraft der Vorlaufzeit, "visual" wird ein- und ausgeblendet.
		local lead = CreateFrame("Frame", nil, UIParent)
		lead:SetSize(spot.size or settings.size, spot.size or settings.size)
		lead:SetPoint("CENTER", UIParent, "CENTER", settings.x + spot.x, settings.y + spot.y)
		lead:EnableMouse(false)
		local wrap = ns.reachWrap(lead)
		local visual = CreateFrame("Frame", nil, wrap)
		visual.reachWrap = wrap
		visual:SetAllPoints(lead)
		visual:EnableMouse(false)
		visual:Hide()
		local graphic = newGraphic(visual)
		graphic.back:SetAllPoints(visual)
		styleGraphic(graphic, alert, spot, true)
		-- Feuertotem-Hinweis: eine zweite Grafik an derselben Stelle, die statt
		-- der gewöhnlichen erscheint, solange kein Feuertotem steht.
		local hintArt = TEXTURES.wow_sha_totemfire or TEXTURES.art_totem_fire -- seit 2.78.6 das Magmatotem
		if settings.totemHint and alert.def.kind == "ready" and hintArt and not ns.inverted(alert) then
			local hint = CreateFrame("Frame", nil, wrap)
			hint:SetAllPoints(lead)
			hint:EnableMouse(false)
			hint:Hide()
			local art = newGraphic(hint)
			art.back:SetAllPoints(hint)
			art.back:SetColorTexture(0, 0, 0, 0)
			art.main:SetAllPoints(art.back)
			art.main:SetTexture(hintArt.path)
			art.main:SetBlendMode("BLEND")
			art.main:SetVertexColor(1, 1, 1, settings.alpha)
			ns.animateGraphic(art.main,ns.motion(settings))
			alert.current.hints = alert.current.hints or {}
			table.insert(alert.current.hints, hint)
		end
		-- Umgekehrt bei "Zauber bereit": Die Abklingzeit zählt das Spiel als Zahl unter der Grafik herunter.
		if alert.def.kind == "ready" and ns.showsTimer(alert) then
			-- Der Rahmen liegt über der Grafik und zeichnet selbst nichts; seine Zahl rückt unter die Grafik.
			-- Gibt der Client die Zahl nicht her, bleibt sie in der Mitte der Grafik stehen.
			local cooldown = CreateFrame("Cooldown", nil, visual, "CooldownFrameTemplate")
			cooldown:SetAllPoints(visual)
			cooldown:EnableMouse(false)
			for _, switch in ipairs({ "SetDrawSwipe", "SetDrawEdge", "SetDrawBling", "SetHideCountdownNumbers" }) do
				if cooldown[switch] then pcall(cooldown[switch], cooldown, false) end
			end
			pcall(function()
				local text = cooldown.GetCountdownFontString and cooldown:GetCountdownFontString()
				if not text and cooldown.GetRegions then
					for _, region in ipairs({ cooldown:GetRegions() }) do
						if not text and region and region.GetObjectType and region:GetObjectType() == "FontString" then text = region end
					end
				end
				if not text then return end
				text:ClearAllPoints()
				text:SetPoint("TOP", visual, "BOTTOM", 0, -2)
				applyFont(text, db.font.timerSize)
				ns.Proc.time(text,visual,settings,db.font.timerSize)
			end)
			alert.current.cooldowns = alert.current.cooldowns or {}
			table.insert(alert.current.cooldowns, cooldown)
		end
		table.insert(alert.current.frames, lead)
		table.insert(alert.current.leads, lead)
		table.insert(alert.current.visuals, visual)
		ns.attachHotkey(visual)
	end
	alert.current.visual = alert.current.visuals[1]
end

-- Gibt den Zahlen unter einem umgekehrten "Zauber bereit"-Alarm die laufende Abklingzeit. Die Restzeit
-- ist im Kampf geheim; das Dauer-Objekt des Spiels geht deshalb ungelesen an die Anzeige.
function ns.updateCooldownTimers(alert, show)
	local cooldowns = alert.current and alert.current.cooldowns
	if not cooldowns then return end
	local id = show and ns.readySpellOf(alert) or nil
	local duration, start, length
	if id then
		local getDuration = C_Spell and C_Spell.GetSpellCooldownDuration
		if getDuration then
			local ok, value = pcall(getDuration, id)
			if ok and value ~= nil then duration = value end
		end
		if not duration and C_Spell and C_Spell.GetSpellCooldown then
			local ok, info = pcall(C_Spell.GetSpellCooldown, id)
			if ok and type(info) == "table" and not isSecret(info) then start, length = info.startTime, info.duration end
		end
	end
	for _, cooldown in ipairs(cooldowns) do
		if duration and cooldown.SetCooldownFromDurationObject then
			pcall(cooldown.SetCooldownFromDurationObject, cooldown, duration)
		elseif start ~= nil and length ~= nil then
			pcall(cooldown.SetCooldown, cooldown, start, length)
		else
			pcall(cooldown.Clear, cooldown)
		end
	end
end

-- Die Waffenverzauberungen des Schamanen. Welche auf der Waffe liegt, verrät
-- die Kennung der Verzauberung (alle Ränge, dazu die Kennungen von WoW Forever).
ns.IMBUES = { "windfury", "flametongue", "rockbiter", "frostbrand" }
ns.IMBUE_NAMES = { windfury = L["Windfury Weapon"], flametongue = L["Flametongue Weapon"], rockbiter = L["Rockbiter Weapon"], frostbrand = L["Frostbrand Weapon"] }
-- der erste Rang des Zaubers, für den Namen und die Taste
ns.IMBUE_SPELLS = { windfury = 8232, flametongue = 8024, rockbiter = 8017, frostbrand = 8033 }
ns.IMBUE_IDS = {}
for family, ids in pairs({
	windfury = { 283, 284, 525, 1669, 7569 },
	flametongue = { 3, 4, 5, 523, 1665, 1666, 7567 },
	rockbiter = { 1, 6, 29, 503, 683, 1663, 1664, 7568 },
	frostbrand = { 2, 12, 524, 1667, 1668, 7566 },
}) do
	for _, id in ipairs(ids) do ns.IMBUE_IDS[id] = family end
end

-- Name der erwarteten Verzauberung für Texte.
function ns.imbueName(key)
	return ns.IMBUE_NAMES[key or ""] or L["any enchant"]
end

-- Trägt eine Hand die erwartete Verzauberung? "families" nennt, was auf der
-- Waffe liegt. true/false, oder nil, wenn es sich nicht erkennen lässt.
function ns.imbueFits(families, expected)
	if not ns.IMBUE_NAMES[expected or ""] then return true end
	if type(families) ~= "table" then return nil end
	if families[expected] then return true end
	if families.unknown then return nil end
	return false
end

-- Setzt die erwartete Verzauberung einer Hand ("mainImbue" oder "offImbue").
function ns.setImbue(alert, field, text)
	if alert.def.kind ~= "weapon" then return false, L["This exists for weapon alerts only."] end
	local word = tostring(text or ""):lower()
	if word == "" or word == "any" or word == "egal" then
		alert.s[field] = ""
		return true
	end
	for _, family in ipairs(ns.IMBUES) do
		if #word >= 3 and family:sub(1, #word) == word then
			alert.s[field] = family
			return true
		end
	end
	return false, L["Please enter any, windfury, flametongue, rockbiter or frostbrand."]
end

-- Hat die Waffe in diesem Platz eine zeitlich begrenzte Verzauberung?
-- true/false, oder nil, wenn das Spiel es gerade nicht verrät. Bei true dazu
-- die Arten, die auf der Waffe liegen: { windfury = true, other = true, unknown = true }.
local function slotImbued(invSlot)
	local slots, kinds = Enum and Enum.WeaponSlot, Enum and Enum.ItemEnchantType
	if C_Item and C_Item.GetWeaponEnchantInfo and slots and kinds then
		local ok, enchants = pcall(C_Item.GetWeaponEnchantInfo, invSlot == 16 and slots.MainHand or slots.OffHand)
		if not ok or isSecret(enchants) or type(enchants) ~= "table" then return nil end
		local unknown, found, families = false, false, {}
		for _, enchant in pairs(enchants) do
			if isSecret(enchant) or type(enchant) ~= "table" then
				unknown = true
			else
				local active, kind = enchant.hasEnchant, enchant.enchantType
				if isSecret(active) or isSecret(kind) or active == nil then
					unknown = true
				elseif active == true and (kind == kinds.Temporary or kind == kinds.Imbue) then
					found = true
					local id = enchant.enchantID
					if id == nil or isSecret(id) then families.unknown = true else families[ns.IMBUE_IDS[id] or "other"] = true end
				end
			end
		end
		if found then
			if unknown then families.unknown = true end
			return true, families
		end
		if unknown then return nil end
		return false
	end
	if GetWeaponEnchantInfo then -- ältere Schnittstelle
		local ok, hasMain, _, _, mainID, hasOff, _, _, offID = pcall(GetWeaponEnchantInfo)
		local has, id = hasMain, mainID
		if invSlot == 17 then has, id = hasOff, offID end
		if not ok or isSecret(has) then return nil end
		if not has then return false end
		local families = {}
		if id == nil or isSecret(id) then families.unknown = true else families[ns.IMBUE_IDS[id] or "other"] = true end
		return true, families
	end
	return nil
end

-- Steckt in diesem Platz eine Waffe (kein Schild, keine Angel)?
local function slotHasWeapon(invSlot)
	local link = GetInventoryItemLink and GetInventoryItemLink("player", invSlot)
	if not link or isSecret(link) then return false end
	local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if not instant then return true end
	local ok, _, _, _, _, _, classID, subclassID = pcall(instant, link)
	if not ok or classID == nil then return true end
	return classID == 2 and subclassID ~= 20
end

-- Liegt ein Wetzstein, Gewichtsstein oder ein Öl auf der Waffe? Das zählt als jede
-- zeitlich begrenzte Verzauberung, die keine Verzauberung des Schamanen ist; in
-- WoW Forever liegen beide nebeneinander. true/false, nil wenn es sich nicht
-- erkennen lässt, "none" ohne Waffe in diesem Platz. Bei true dazu, wie viele Sekunden
-- es noch hält (nil, wenn das Spiel es nicht sagt).
function ns.weaponStone(invSlot)
	if not slotHasWeapon(invSlot) then return "none" end
	local slots, kinds = Enum and Enum.WeaponSlot, Enum and Enum.ItemEnchantType
	if C_Item and C_Item.GetWeaponEnchantInfo and slots and kinds then
		local ok, enchants = pcall(C_Item.GetWeaponEnchantInfo, invSlot == 16 and slots.MainHand or slots.OffHand)
		if not ok or isSecret(enchants) or type(enchants) ~= "table" then return nil end
		local unknown = false
		for _, enchant in pairs(enchants) do
			if isSecret(enchant) or type(enchant) ~= "table" then
				unknown = true
			else
				local active, kind, id = enchant.hasEnchant, enchant.enchantType, enchant.enchantID
				if isSecret(active) or isSecret(kind) or active == nil then
					unknown = true
				elseif active == true and kind == kinds.Temporary then
					if id == nil or isSecret(id) then
						unknown = true
					elseif not ns.IMBUE_IDS[id] then
						local left = enchant.timeLeft -- Millisekunden
						return true, (type(left) == "number" and not isSecret(left) and left > 0) and left / 1000 or nil
					end
				end
			end
		end
		if unknown then return nil end
		return false
	end
	if GetWeaponEnchantInfo then -- ältere Schnittstelle: nur eine Verzauberung je Hand
		local ok, hasMain, mainLeft, _, mainID, hasOff, offLeft, _, offID = pcall(GetWeaponEnchantInfo)
		local has, id, left = hasMain, mainID, mainLeft
		if invSlot == 17 then has, id, left = hasOff, offID, offLeft end
		if not ok or isSecret(has) then return nil end
		if not has then return false end
		if id == nil or isSecret(id) then return nil end
		if ns.IMBUE_IDS[id] then return false end
		return true, (type(left) == "number" and not isSecret(left) and left > 0) and left / 1000 or nil
	end
	return nil
end

-- Ein Waffen-Alarm, der irgendeine Verzauberung gelten lässt, schweigt, solange
-- ein anderer gerade eine bestimmte vermisst: Der sagt genauer, was fehlt.
function ns.weaponCovered(alert)
	if (alert.s.mainImbue or "") ~= "" or (alert.s.offImbue or "") ~= "" then return false end
	for _, other in ipairs(alerts) do
		if other ~= alert and other.def.kind == "weapon" and other.s.enabled and other.current and other.weaponMissing == true
			and ((other.s.mainImbue or "") ~= "" or (other.s.offImbue or "") ~= "") and ns.internals.conditionMet(other) then
			return true
		end
	end
	return false
end

-- Aktualisiert "Verzauberung fehlt" für jeden Waffen-Alarm. Ist der Zustand
-- gerade nicht lesbar, gilt der zuletzt bekannte.
local function updateWeaponState()
	for _, alert in ipairs(alerts) do
		if alert.def.kind == "weapon" then
			local anyMissing, anyUnknown = false, false
			for _, invSlot in ipairs({ 16, 17 }) do
				if (invSlot == 16 or alert.s.offhand) and slotHasWeapon(invSlot) then
					local imbued, families = slotImbued(invSlot)
					if imbued == true then
						-- verzaubert, aber womöglich nicht mit dem, was die Hand tragen soll
						imbued = ns.imbueFits(families, invSlot == 16 and alert.s.mainImbue or alert.s.offImbue)
					end
					if imbued == false then anyMissing = true elseif imbued == nil then anyUnknown = true end
				end
			end
			local missing = alert.weaponMissing
			if anyMissing then missing = true elseif not anyUnknown then missing = false end
			if alert.weaponMissing == false and missing == true and ns.alertEnabled(alert) and classOK(alert) and alert.s.sound == "removed" then
				if PlaySoundFile and alert.s.soundFile and alert.s.soundFile ~= "" then PlaySoundFile(alert.s.soundFile, "Master") end
			end
			alert.weaponMissing = missing
		end
	end
end

-- Vorrang: Ein "Zauber bereit"-Alarm kann hinter einem anderen Alarm
-- zurückstehen. Er erscheint dann nur, solange der andere nichts zeigen will.
local function partnerOf(alert)
	local key = alert.s.yieldTo
	if alert.def.kind ~= "ready" or type(key) ~= "string" or key == "" then return nil end
	local partner = alerts[key]
	if not partner or partner == alert or not ns.alertEnabled(partner) or not classOK(partner) then return nil end
	if partner.def.kind ~= "missing" and not PLAIN_KINDS[partner.def.kind] then return nil end
	-- Umgekehrt zeigen beide nur, was läuft: Dann gibt es keinen Vorrang.
	if ns.inverted(alert) or ns.inverted(partner) then return nil end
	return partner
end

-- "Zauber bereit" mit Vorrang hinter einem Fehlt-Alarm. Ob dessen Aura fehlt,
-- darf das Addon im Kampf nicht lesen. Deshalb liegen an jeder Stelle bis zu
-- drei gleiche Grafiken, von denen höchstens eine sichtbar ist:
--   plain:   ohne Ausschnitt, für den Fall, dass der andere Alarm aus Gründen
--            schweigt, die das Addon kennt (kein Mana, kein Kampf ...)
--   present: im Ausschnitt "Aura ist da"
--   low:     im Ausschnitt "Aura fehlt", aber nur sichtbar, wenn das Ziel unter
--            der Lebens-Schwelle des anderen Alarms liegt (dann lohnt sich
--            dessen Zauber nicht mehr)
local function buildReady(alert)
	local partner = partnerOf(alert)
	-- "Ziel wechseln": Die Kopie "Aura ist da" hängt am Debuff, um den es geht (ns.spreadWanted, "unsure").
	local spread = alert.def.spreadOf and alerts[alert.def.spreadOf]
	if alert.def.spreadOf then
		partner = nil
		if spread and spread ~= alert and ns.alertEnabled(spread) and classOK(spread) and not ns.inverted(alert) and not ns.inverted(spread) then partner = spread end
	end
	if not (partner and partner.def.kind == "missing" and next(partner.s.spellIDs) ~= nil and ensureContainerSupport()) then
		return buildPlain(alert)
	end
	local settings = ns.visualSettings(alert)
	local axis = AnchorUtil and AnchorUtil.FlowLayoutAxis and AnchorUtil.FlowLayoutAxis.Horizontal
	if axis == nil then return buildPlain(alert) end
	local withLow = partner.def.unit == "target" and partner.s.minHealth > 0 and not alert.def.spreadOf

	alert.current = { containers = {}, frames = {}, visuals = {}, leads = {}, gated = { present = {}, low = {} }, unit = partner.def.unit, partner = partner,
		spreadGate = alert.def.spreadOf and true or nil }
	local function clippedVisual(container, host, offset, spot)
		local size=spot.size or settings.size
		local clip = createLayoutFrame(UIParent)
		clip:SetClipsChildren(true)
		clip:SetSize(size, size)
		clip:ClearAllPoints()
		clip:SetPoint("TOPLEFT", container, "TOPRIGHT", offset, 0)
		local content = createLayoutFrame(clip)
		content:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
		content:SetSize(size, size)
		table.insert(alert.current.leads, content) -- trägt die Deckkraft der Vorlaufzeit
		local wrap = ns.reachWrap(content, true)
		local visual = createLayoutFrame(wrap)
		visual.reachWrap = wrap
		visual:SetAllPoints(content)
		visual:Hide()
		local graphic = newGraphic(visual)
		graphic.back:SetAllPoints(visual)
		styleGraphic(graphic, alert, spot, true)
		ns.attachHotkey(visual)
		table.insert(alert.current.frames, clip)
		return visual
	end
	for _, spot in ipairs(computeSpots(settings)) do
		local size=spot.size or settings.size
		local host = createLayoutFrame(UIParent)
		host:SetSize(size, size)
		host:SetPoint("CENTER", UIParent, "CENTER", settings.x + spot.x, settings.y + spot.y)
		table.insert(alert.current.frames, host)

		-- Ein gewöhnlicher Frame darf sich nicht an den Host hängen (das Spiel lehnt
		-- das ab), deshalb bekommt er dieselbe Lage direkt.
		local plainLead = CreateFrame("Frame", nil, UIParent)
		plainLead:SetSize(size, size)
		plainLead:SetPoint("CENTER", UIParent, "CENTER", settings.x + spot.x, settings.y + spot.y)
		plainLead:EnableMouse(false)
		local plainWrap = ns.reachWrap(plainLead)
		local plainVisual = CreateFrame("Frame", nil, plainWrap)
		plainVisual.reachWrap = plainWrap
		plainVisual:SetAllPoints(plainLead)
		plainVisual:EnableMouse(false)
		plainVisual:Hide()
		local graphic = newGraphic(plainVisual)
		graphic.back:SetAllPoints(plainVisual)
		styleGraphic(graphic, alert, spot, true)
		ns.attachHotkey(plainVisual)
		table.insert(alert.current.frames, plainLead)
		table.insert(alert.current.leads, plainLead)
		table.insert(alert.current.visuals, plainVisual)

		local container = CreateFrame("AuraContainer", nil, UIParent, CONTAINER_TEMPLATE .. "," .. HOST_TEMPLATE)
		table.insert(alert.current.containers, container)
		container:SetEnabled(false)
		container:Hide()
		container:SetAlpha(0)
		container:ClearAllPoints()
		container:SetPoint("TOPLEFT", host, "TOPLEFT", 0, 0)
		table.insert(alert.current.gated.present, clippedVisual(container, host, -(size + 1), spot))
		if withLow then table.insert(alert.current.gated.low, clippedVisual(container, host, -1, spot)) end

		container:SetFlowLayoutAxis(axis)
		container:SetFlowLayoutAnchorPoint("TOPLEFT")
		container:SetFlowLayoutGrowthDirection(1, -1)
		container:SetFlowLayoutPadding(0, 0, 0, 0)
		container:SetFlowLayoutMaximumLineSize(size + 2)
		container:AddAuraGroup("present", partner.def.filter, {
			maxFrameCount = 1,
			candidateFilters = spellFilter(partner),
			layout = { elementWidth = size + 1, elementHeight = size, elementSpacing = 0, lineSpacing = 0, groupSpacing = 0, groupLineSpacing = 0 },
			initializeFrame = function(button)
				button:SetSize(1, 1)
				button:EnableMouse(false)
			end,
		})
		if container.SetAuraGroupMaxFrameCount then pcall(container.SetAuraGroupMaxFrameCount, container, "present", 1) end
		container:SetUnit(partner.def.unit)
		container:SetEnabled(true)
		container:Show()
		container:UpdateAllAuras()
	end
	alert.current.container = alert.current.containers[1]
	alert.current.visual = alert.current.visuals[1]
end

local function disableCurrent(alert)
	state.leadActive[alert] = nil
	alert.cooling, alert.behindLeader = false, nil
	local current = alert.current
	if not current then return end
	for _, container in ipairs(current.containers or {}) do
		pcall(container.SetEnabled, container, false)
		pcall(container.Hide, container)
	end
	for _, frame in ipairs(current.frames) do frame:Hide() end
	alert.current = nil
end

-- Gilt die Bedingung eines Fehlt-Alarms? Geheime Werte zählen als "ja", damit
-- die Anzeige im Zweifel erscheint.
local function plain(value, fallback)
	if isSecret(value) then return fallback end
	return value
end

-- Kennt der Charakter einen der Zauber des Alarms? Geprüft wird über den Namen
-- (findet nur Zauber aus dem eigenen Zauberbuch) und über die Zauber-IDs. Gibt
-- es keine der Funktionen, gilt "ja".
local function spellKnown(alert)
	-- "unlessKnown": Kann der Charakter den Zauber des anderen Alarms (und ist der eingeschaltet), schweigt dieser.
	local rival = alert.def.unlessKnown and alerts[alert.def.unlessKnown]
	if rival and rival ~= alert and rival.s.enabled and spellKnown(rival) then return false end
	if not alert.def.requireKnown then return true end
	if alert.known == nil then
		local known, checked = false, false
		local talentOnly = alert.def.talentOnly and type(IsPlayerSpell) == "function"
		local lookup = not talentOnly and C_Spell and C_Spell.GetSpellInfo
		if lookup then
			checked = true
			for name in pairs(auraNames(alert)) do
				local ok, info = pcall(lookup, name)
				if ok and info ~= nil then known = true end
			end
		end
		local byIDs = talentOnly and { IsPlayerSpell } or { IsPlayerSpell, IsSpellKnown, C_SpellBook and C_SpellBook.IsSpellKnown }
		for _, byID in pairs(byIDs) do
			if type(byID) == "function" then
				checked = true
				for id in pairs(alert.s.spellIDs) do
					local ok, result = pcall(byID, id)
					if ok and not isSecret(result) and result == true then known = true end
				end
				for _, id in ipairs(alert.def.castIDs or {}) do
					local ok, result = pcall(byID, id)
					if ok and not isSecret(result) and result == true then known = true end
				end
			end
		end
		alert.known = known or not checked
	end
	return alert.known
end
ns.spellKnown = spellKnown

-- Ist der Zauber des Alarms gerade wirkbar? false heißt: bekannt, aber das Mana
-- reicht nicht. nil heißt: unbekannt oder vom Spiel nicht verraten. Das Spiel
-- rechnet dabei selbst ein, ob der nächste Zauber gratis ist (Freizaubern).
-- Mit "strictUsable" zählt bei einem Zauber aus dem Zauberbuch jedes "nicht
-- wirkbar" als false, etwa weil das nötige Totem fehlt. "lenient" schaltet das
-- ab: Dann zählt nur fehlendes Mana (für den Feuertotem-Hinweis, der gerade
-- dann erscheinen soll, wenn das Totem fehlt).
local function spellUsable(alert, lenient)
	local check = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
	if not check then return nil end
	-- A readable ID result takes precedence over a conflicting localized name.
	-- Ordinary alerts only require resources. Reactive ones require a usable spell.
	local strict = alert.def.strictUsable and not lenient
	if alert.def.kind == "ready" and not alert.def.items then
		local id = ns.readySpellOf(alert)
		if id then
			-- Cache the raw outcome only. A totem hint and a strict alert
			-- interpret the same negative answer differently.
			local cache = state.readyCache
			local outcome = cache and cache.usability and cache.usability[id]
			if not outcome then
				local ok, usable, noMana = pcall(check, id)
				outcome = "unknown"
				if ok then
					if not isSecret(usable) and usable == true then outcome = "usable"
					elseif not isSecret(noMana) and noMana == true then outcome = "resource"
					elseif not isSecret(usable) and usable == false then outcome = "blocked" end
				end
				if cache then
					cache.usability = cache.usability or {}
					cache.usability[id] = outcome
				end
			end
			if outcome == "usable" then return true end
			if outcome == "resource" then return false end
			if outcome == "blocked" then
				if strict then return false end
				return nil
			end
		end
	end
	local lacksMana = false
	local lookup = strict and C_Spell and C_Spell.GetSpellInfo
	for name in pairs(auraNames(alert)) do
		local ok, usable, noMana = pcall(check, name)
		if ok and not isSecret(usable) and usable ~= nil then
			if usable == true then return true end
			if not isSecret(noMana) and noMana == true then lacksMana = true end
			if lookup then
				local found, info = pcall(lookup, name)
				if found and info ~= nil then lacksMana = true end
			end
		end
	end
	if lacksMana then return false end
	return nil
end

-- A missing or restricted API is not evidence that a spell is unlearned.
function ns.learnedSpellID(id)
	local result
	local function knows(fn)
		if type(fn) ~= "function" then return end
		local ok, yes = pcall(fn, id)
		if ok and not isSecret(yes) then
			if yes == true then return true end
			if yes == false then result = false end
		end
	end
	return knows(IsPlayerSpell) or knows(IsSpellKnown) or knows(C_SpellBook and C_SpellBook.IsSpellKnown) or result
end

-- Cooldown, range and usability must refer to the same learned spell.
local function readySpell(alert)
	if alert.readySpell ~= nil then return alert.readySpell or nil end
	local def, s = alert.def, alert.s
	local lookup = C_Spell and C_Spell.GetSpellInfo
	local named
	if lookup then
		local function resolve(name)
			local ok, info = pcall(lookup, name)
			if not ok or isSecret(info) or type(info) ~= "table" then return end
			local id = info.spellID
			if not isSecret(id) and type(id) == "number" and id > 0
				and not (s.blockedIDs and s.blockedIDs[id]) then return id end
		end
		if s.auraName and s.auraName ~= "" then named = resolve(s.auraName) end
		if not named then
			for name in pairs(auraNames(alert)) do
				local id = resolve(name)
				if id and (not named or s.spellIDs[id]) then named = id end
				if named and s.spellIDs[named] then break end
			end
		end
	end

	local found
	if def.kind == "ready" and not def.items then
		local ids = sortedSpellIDs(alert)
		local order = {}
		for i, id in ipairs(def.rankOrder or ids) do order[id] = i end
		local subtext = C_Spell and C_Spell.GetSpellSubtext or GetSpellSubtext
		local bestRank, bestOrder = -1, -1
		if named and not s.spellIDs[named] then ids[#ids+1] = named end
		for _, id in ipairs(ids) do
			if not (s.blockedIDs and s.blockedIDs[id]) and ns.learnedSpellID(id) then
				local rank = 0
				if subtext and #ids > 1 then
					local ok, text = pcall(subtext, id)
					if ok and not isSecret(text) and type(text) == "string" then
						rank = tonumber(text:match("%d+")) or 0
					end
				end
				-- Declared rank order handles descending IDs (Hammer of Wrath).
				local priority = order[id] or (id == named and #ids+1 or 0)
				if rank > bestRank or (rank == bestRank and priority > bestOrder) then
					found, bestRank, bestOrder = id, rank, priority
				end
			end
		end
	else
		-- An aura ID can differ from the spell used to apply it.
		found = named
		if not found then
			for _, id in ipairs(sortedSpellIDs(alert)) do
				if ns.learnedSpellID(id) then found = id; break end
			end
		end
	end
	alert.readySpell = found or named or false
	return alert.readySpell or nil
end
ns.readySpellOf = readySpell

-- Ist der Zauber bereit, also nicht in einer echten Abklingzeit? Die globale
-- Abklingzeit zählt nicht. Das Spiel verrät dafür zwei einfache Ja/Nein-Werte,
-- auch im Kampf. Die genaue Restzeit bleibt geheim und wird nicht gebraucht.
-- nil heißt: unbekannter Zauber oder vom Spiel nicht verraten.
function ns.readSpellReady(id)
	local lookup = C_Spell and C_Spell.GetSpellCooldown
	if not (id and lookup) then return nil end
	local ok, info = pcall(lookup, id)
	if not ok then return nil end
	if isSecret(info) then return nil end
	if info == nil then return true end
	if type(info) ~= "table" or isSecret(info.isEnabled) or info.isEnabled == false or info.isEnabled == 0 then return nil end
	local active, onGCD = info.isActive, info.isOnGCD
	if isSecret(active) or isSecret(onGCD) then return nil end
	if active == nil then
		-- ältere Schnittstelle: Start und Dauer als Zahlen
		local start, duration = info.startTime, info.duration
		if isSecret(start) or isSecret(duration) or type(duration) ~= "number" then return nil end
		if duration <= 1.6 then return true end
		if type(start) ~= "number" then return nil end
		return start <= 0 or start + duration <= GetTime()
	end
	return not (active and not onGCD)
end

-- Mehrere Alarme und ihre Rangfolgen fragen denselben Zauber im selben Durchlauf ab.
local function spellReady(alert)
	-- Alarm auf einen Gegenstand (Manatrank, Rune): Es zählt die Abklingzeit des Stücks in der Tasche.
	if alert.def.items then
		local item = ns.readyItem(alert)
		if not item then return nil end
		return ns.readItemReady(alert, item)
	end
	local id = readySpell(alert)
	if not id then return nil end
	local cache = state.readyCache
	if not cache then return ns.readSpellReady(id) end
	if cache[id] == "unknown" then return nil end
	if cache[id] ~= nil then return cache[id] end
	local ready = ns.readSpellReady(id)
	cache[id] = ready == nil and "unknown" or ready
	return ready
end

-- Ist das Ziel für den Zauber in Reichweite? nil heißt: verrät das Spiel nicht.
local function spellInRange(alert)
	local id = readySpell(alert)
	local check = C_Spell and C_Spell.IsSpellInRange
	if not (id and check) then return nil end
	local cache = state.readyCache
	local ranges = cache and cache.ranges
	if ranges and ranges[id] ~= nil then
		if ranges[id] == "unknown" then return nil end
		return ranges[id]
	end
	local ok, result = pcall(check, id, "target")
	local value
	if ok and not isSecret(result) and result ~= nil then value = result == true or result == 1 end
	if cache then
		if not ranges then ranges = {}; cache.ranges = ranges end
		ranges[id] = value == nil and "unknown" or value
	end
	return value
end

-- Hat der Spieler gerade Aggro (ein Gegner greift ihn an)? nil heißt: Das
-- verrät das Spiel gerade nicht.
local function hasAggro()
	if type(UnitThreatSituation) ~= "function" then return nil end
	local ok, status = pcall(UnitThreatSituation, "player")
	if not ok or isSecret(status) then return nil end
	return status ~= nil and status >= 2
end

-- Wie viele Gegner stehen im Umkreis? Gezählt werden die Namensplaketten
-- angreifbarer, lebender Einheiten. Den Abstand misst das Spiel über die
-- Reichweite bestimmter Gegenstände (5, 10 oder 20 Meter), das geht auch im
-- Kampf. Verrät es das nicht, dient ein Zauber als Ersatz: der Sturmschlag für
-- die Nähe, ein Schock für 20 Meter. nil heißt: nicht feststellbar, etwa weil
-- gegnerische Namensplaketten ausgeschaltet sind.
local RANGE_ITEMS = { [5] = 8149, [10] = 17626, [20] = 1191 }
local RANGE_SPELLS = {
	-- Eine Zahl ist eine Zauber-ID: Über sie kommt der Name in der Sprache des Spiels dazu.
	near = { "Stormstrike", "Sturmschlag", 17364 },
	far = { "Earth Shock", "Erdschock", "Flame Shock", "Flammenschock", "Frost Shock", "Frostschock", 8042, 8050, 8056 },
}
local MAX_NAMEPLATES = 40
local ENEMY_METHODS = { item = L["range of an item"], spell = L["range of a spell"], combat = L["combat state only"] }

local function rangeSpell(kind)
	state.rangeSpells = state.rangeSpells or {}
	if state.rangeSpells[kind] == nil then
		state.rangeSpells[kind] = false
		local lookup = C_Spell and C_Spell.GetSpellInfo
		if lookup then
			for _, name in ipairs(RANGE_SPELLS[kind]) do
				if type(name) == "number" and C_Spell.GetSpellName then
					local found, localName = pcall(C_Spell.GetSpellName, name)
					name = found and type(localName) == "string" and not isSecret(localName) and localName or name
				end
				local ok, info = pcall(lookup, name)
				if ok and type(info) == "table" and type(info.spellID) == "number" and not isSecret(info.spellID) then
					state.rangeSpells[kind] = info.spellID
					break
				end
			end
		end
	end
	return state.rangeSpells[kind] or nil
end

-- Bittet das Spiel, die Daten der Mess-Gegenstände zu laden. Ohne sie gibt die
-- Reichweiten-Abfrage nichts her.
local function loadRangeItems()
	local request = C_Item and C_Item.RequestLoadItemDataByID
	if not request then return end
	for _, item in pairs(RANGE_ITEMS) do pcall(request, item) end
end

-- Ist die Einheit näher als "yards"? Liefert zusätzlich, womit gemessen wurde.
-- nil heißt: Das Spiel verrät es nicht.
local function unitWithin(unit, yards)
	local item = RANGE_ITEMS[yards]
	if item and C_Item and C_Item.IsItemInRange then
		local cached = true
		if C_Item.IsItemDataCachedByID then
			local ok, result = pcall(C_Item.IsItemDataCachedByID, item)
			cached = ok and result == true
		end
		if cached then
			local ok, result = pcall(C_Item.IsItemInRange, item, unit)
			if ok and type(result) == "boolean" and not isSecret(result) then return result, "item" end
		elseif (state.rangeItemsAsked or 0) + 5 < (GetTime and GetTime() or 0) then
			state.rangeItemsAsked = GetTime and GetTime() or 0
			loadRangeItems()
		end
	end
	local spell, check = rangeSpell(yards >= 20 and "far" or "near"), C_Spell and C_Spell.IsSpellInRange
	if spell and check then
		local ok, result = pcall(check, spell, unit)
		if ok and result ~= nil and not isSecret(result) then return result == true or result == 1, "spell" end
	end
	return nil
end

-- Hält das Spiel etwas davon geheim, lässt sich nicht zählen: nil.
local function enemyNearby(unit, combat, yards)
	local exists = UnitExists(unit)
	if isSecret(exists) then return nil end
	if not exists then return false end
	local attackable, dead = UnitCanAttack("player", unit), UnitIsDeadOrGhost(unit)
	if isSecret(attackable) or isSecret(dead) then return nil end
	if not attackable or dead then return false end
	local fighting
	if UnitAffectingCombat then
		local ok, result = pcall(UnitAffectingCombat, unit)
		if ok and not isSecret(result) then fighting = result and true or false end
	end
	-- Im Kampf zählt nicht, wer unbeteiligt daneben steht.
	if combat and fighting == false then return false end
	local near, method = unitWithin(unit, yards)
	if near ~= nil then return near, method end
	if fighting ~= nil then return fighting, "combat" end
	return true, "combat"
end

-- yards: 5, 10 oder 20. Liefert die Zahl und womit zuletzt gemessen wurde.
local function nearbyEnemies(yards)
	yards = RANGE_ITEMS[yards] and yards or 10
	local now = GetTime and GetTime() or 0
	if state.enemiesAt ~= now then
		state.enemiesAt = now
		state.enemies = {}
	end
	local cached = state.enemies[yards]
	if cached ~= nil then return cached or nil, state.enemyMethod end
	state.enemies[yards] = false
	if not (UnitExists and UnitCanAttack and UnitIsDeadOrGhost) then return nil end
	if GetCVar then
		local ok, shown = pcall(GetCVar, "nameplateShowEnemies")
		if ok and (shown == "0" or shown == 0) then return nil end
	end
	local combat = inCombat()
	local ok, count, method = pcall(function()
		local total, used = 0
		for index = 1, MAX_NAMEPLATES do
			local near, how = enemyNearby("nameplate" .. index, combat, yards)
			if near == nil then return nil end
			if how then used = how end
			if near then total = total + 1 end
		end
		return total, used
	end)
	if not ok or count == nil then return nil end
	state.enemies[yards] = count
	state.enemyMethod = method
	return count, method
end

-- "Ziel wechseln" (2.79.6): Auf wie vielen Gegnern im Umkreis läuft der eigene Debuff eines Fehlt-Alarms nach
-- der Uhr des Addons nicht? Die Uhr kennt nur die eigenen Zauber: je Ziel den Zeitpunkt des letzten. nil heißt:
-- Die Namensplaketten sind aus, oder das Spiel verrät nicht, wer hinter einer steckt.
function ns.undottedEnemies(alert, yards)
	yards = RANGE_ITEMS[yards] and yards or 20
	local duration = alert.s.auraDuration or 0
	if duration <= 0 or type(UnitGUID) ~= "function" then return nil end
	if not (UnitExists and UnitCanAttack and UnitIsDeadOrGhost) then return nil end
	if GetCVar then
		local ok, shown = pcall(GetCVar, "nameplateShowEnemies")
		if ok and (shown == "0" or shown == 0) then return nil end
	end
	local dots, now, combat = alert.dots or {}, GetTime and GetTime() or 0, inCombat()
	-- zweite Antwort: wie viele lebende Gegner ihn gerade tragen, in jeder Entfernung (für "höchstens auf N Zielen")
	-- das Spiel verrät nicht, wer das Ziel ist oder wer hinter einer Plakette steckt: dann zählen die Zielwechsel
	local hidden = plain(UnitExists("target"), false) and targetGUID() == nil
	local ok, count, carrying = pcall(function()
		if hidden then return nil end
		local total, carriers = 0, 0
		for index = 1, MAX_NAMEPLATES do
			local unit = "nameplate" .. index
			local near = enemyNearby(unit, combat, yards)
			if near == nil then return nil end
			local alive = near
			if not near and plain(UnitExists(unit), false) and plain(UnitCanAttack("player", unit), false) and not plain(UnitIsDeadOrGhost(unit), false) then alive = true end
			if alive then
				local guid = UnitGUID(unit)
				if guid == nil or isSecret(guid) then hidden = true; return nil end
				local castAt = dots[guid]
				if castAt and castAt + duration > now then
					carriers = carriers + 1
				elseif near then
					total = total + 1
				end
			end
		end
		return total, carriers
	end)
	if ok and count == nil and hidden then
		-- 2.79.7: ohne Namen der Gegner zählen: so viele Gegner stehen im Umkreis, auf so viele Ziele ging der Zauber
		-- zuletzt. Ein gestorbener Träger zählt bis zum Ablauf mit, der Hinweis kommt dann eher zu selten als zu oft.
		local near = nearbyEnemies(yards)
		if near == nil then return nil end
		local carriers = ns.dotVisits(alert)
		return math.max(0, near - carriers), carriers, true
	end
	if not ok or count == nil then return nil end
	return count, carrying
end

-- 2.79.7: Verrät das Spiel dem Addon nicht, wer ein Gegner ist (kein Name hinter Ziel und Plakette), zählt es
-- die Zielwechsel: Jeder Wechsel eröffnet einen neuen Besuch, und der Zauber gilt dem Besuch, in dem er gewirkt
-- wurde. Liefert, auf wie vielen Besuchen der Debuff nach der Uhr noch läuft, und wann er auf das jetzige Ziel
-- ging (nil: seit dem letzten Zielwechsel nicht). Wer zu einem Ziel zurückkehrt, gilt als neues Ziel.
function ns.dotVisits(alert)
	local visits, now, duration = alert.visits, GetTime and GetTime() or 0, alert.s.auraDuration or 0
	if not visits then return 0, nil end
	local running = 0
	for epoch, castAt in pairs(visits) do
		if castAt + duration > now then running = running + 1 else visits[epoch] = nil end
	end
	return running, visits[state.targetEpoch or 0]
end

-- Wann ging der Debuff eines Fehlt-Alarms auf das jetzige Ziel? Nach dem Namen des Ziels, sonst nach dem Besuch.
function ns.dotOnTarget(alert)
	local guid = targetGUID()
	if guid then return alert.dots and alert.dots[guid] end
	return select(2, ns.dotVisits(alert))
end

-- "Höchstens auf N Zielen" (2.79.6, wie multidot max_dots=3 in der Sim): Tragen schon so viele lebende Gegner den
-- eigenen Debuff, schweigen der Fehlt-Alarm und der Hinweis "Ziel wechseln". "others": Das eigene Ziel zählt
-- nicht mit (beim Fehlt-Alarm, der ja gerade nach ihm fragt). Verrät das Spiel die Plaketten nicht, gilt das nicht.
function ns.targetsFull(alert, others)
	local most = alert.s.maxTargets or 0
	if most <= 0 then return false end
	local _, carrying = ns.undottedEnemies(alert, 20)
	if carrying == nil then return false end
	if others then
		local castAt = ns.dotOnTarget(alert)
		if castAt and castAt + (alert.s.auraDuration or 0) > (GetTime and GetTime() or 0) then carrying = math.max(0, carrying - 1) end
	end
	return carrying >= most, carrying
end

-- "Pause nach" (2.79.8): Wurde einer der Zauber der genannten Alarme vor weniger als "pauseSeconds" Sekunden gewirkt,
-- schweigt der Alarm. So folgt Kettenblitz der Liste der Sim für den Elementar: gegen ein Ziel nicht, solange die
-- Blitzbeherrschung läuft (15 Sekunden nach ihrem Wirken, die eigene Uhr des Addons). Ab "pauseEnemies" Gegnern im
-- Umkreis gilt die Pause nicht; ist die Zahl unbekannt, gilt sie.
function ns.pausedNow(alert)
	local seconds, list = alert.s.pauseSeconds or 0, alert.s.pauseAfter
	if seconds <= 0 or type(list) ~= "string" or list == "" then return false end
	local now, by = GetTime and GetTime() or 0, nil
	for key in list:gmatch("[^,%s]+") do
		local other = alerts[key]
		if other and other ~= alert and other.usedAt and now - other.usedAt < seconds then by = other end
	end
	if not by then return false end
	local most = alert.s.pauseEnemies or 0
	if most > 0 then
		local enemies = nearbyEnemies(alert.s.enemyRange)
		if enemies ~= nil and enemies >= most then return false end
	end
	return true, by
end

-- Soll der Hinweis "Ziel wechseln" erscheinen? Das eigene Ziel trägt den Debuff noch länger, als das frühe
-- Auffrischen verlangt, und mindestens ein anderer Gegner im Umkreis trägt ihn nicht. Solange er auf dem
-- eigenen Ziel fehlt oder gleich ausläuft, zeigt sich stattdessen der Fehlt-Alarm selbst.
--
-- 2.81.3: Dritte Antwort "unsure". Verrät das Spiel nicht, wer das Ziel ist, erkennt das Addon ein Ziel nicht
-- wieder, zu dem man zurückkehrt: Bis dahin schwieg der Hinweis dort, und ein dritter Gegner wurde nie
-- vorgeschlagen, solange man auf einem der ersten beiden stand. Jetzt gilt: Läuft der Debuff nach der Uhr auf
-- einem anderen Besuch und steht noch ein Gegner offen, darf der Hinweis erscheinen. Ob das jetzige Ziel den
-- Debuff trägt, entscheidet dann das Spiel selbst über die Kopie im Ausschnitt "Aura ist da" (buildReady).
function ns.spreadWanted(alert)
	local source = alerts[alert.def.spreadOf or ""]
	if not source then return false end
	local castAt = ns.dotOnTarget(source)
	local unsure = false
	if not castAt then
		if targetGUID() ~= nil or not (alert.current and alert.current.spreadGate) then return false end
		if not (UnitExists and plain(UnitExists("target"), false)) then return false end
		unsure = true
	else
		local remaining = castAt + (source.s.auraDuration or 0) - (GetTime and GetTime() or 0)
		if remaining <= math.max(source.s.refresh or 0, 0) then return false end
	end
	if ns.targetsFull(source, false) then return false end -- schon auf so vielen Zielen, wie der Fehlt-Alarm erlaubt
	local open, carrying = ns.undottedEnemies(source, alert.s.enemyRange)
	if unsure and not (carrying ~= nil and carrying >= 1) then return false end
	if not (open ~= nil and open >= 1) then return false, open end
	return true, open, unsure
end

local function bagCount(itemID)
	local lookup = (C_Item and C_Item.GetItemCount) or GetItemCount
	if type(lookup) ~= "function" then return nil end
	local ok, count = pcall(lookup, itemID)
	if not ok or isSecret(count) or type(count) ~= "number" then return nil end
	return count
end

-- 2.82.0: Alarme auf einen Gegenstand ("def.items", das beste Stück zuerst): Manatrank und Rune. Welches Stück
-- liegt in der Tasche? nil: keines (oder das Spiel verrät es nicht), dann schweigt der Alarm.
function ns.readyItem(alert)
	local items = alert.def.items
	if not items then return nil end
	local now = GetTime and GetTime() or 0
	if alert.itemSeenAt and now - alert.itemSeenAt < 0.5 and now >= alert.itemSeenAt then return alert.itemSeen or nil end
	local found = false
	for _, id in ipairs(items) do
		local count = bagCount(id)
		if count and count > 0 then found = id break end
	end
	alert.itemSeenAt, alert.itemSeen = now, found
	return found or nil
end

-- Ist der Gegenstand bereit? Erst die Abklingzeit, die das Spiel nennt; verrät es sie nicht, die eigene Uhr:
-- seit dem letzten Benutzen (alert.usedAt, noteCast) muss die Abklingzeit des Stücks um sein.
function ns.readItemReady(alert, itemID)
	local now = GetTime and GetTime() or 0
	local left
	local lookup = (C_Container and C_Container.GetItemCooldown) or (C_Item and C_Item.GetItemCooldown) or GetItemCooldown
	if type(lookup) == "function" then
		local ok, start, duration = pcall(lookup, itemID)
		if ok and not isSecret(start) and not isSecret(duration) and type(duration) == "number" then
			if duration > 1.6 and type(start) == "number" and start > 0 then left = start + duration - now else left = 0 end
		end
	end
	if left == nil then
		left = alert.usedAt and (alert.usedAt + (alert.def.itemCooldown or 120) - now) or 0
	end
	if left <= 0 then return true end
	-- Das Ende einer Abklingzeit meldet das Spiel nicht: selbst nachsehen, sobald sie um ist.
	local due = now + left
	if C_Timer and C_Timer.After and (alert.itemDue == nil or alert.itemDue < now or math.abs(alert.itemDue - due) > 0.5) then
		alert.itemDue = due
		C_Timer.After(left + 0.05, function()
			if alert.itemDue == due then
				alert.itemDue = nil
				if ns.updateConditions then ns.updateConditions() end
			end
		end)
	end
	return false
end

-- Zeigt ein Hinweis "Ziel wechseln" an der Stelle dieses Alarms gerade nur über die Kopie, die am Debuff des
-- Ziels hängt? Dann weiß das Addon nicht, ob er zu sehen ist: Wer an derselben Aura hängt, versteckt seine
-- eigene Kopie "Aura ist da" (sonst lägen dort wieder zwei Bilder übereinander), alles andere bleibt, wie es ist.
function ns.spreadUnsureAt(alert)
	for _, other in ipairs(alerts) do
		local place = other.def.spreadOf and other.s.placeLike or ""
		if place ~= "" and other ~= alert and (alert.key == place or alert.s.placeLike == place)
			and ns.alertEnabled(other) and classOK(other) and other.current and other.current.spreadGate
			and not ns.inverted(other) and not ns.displayExpired(other) and ns.conditionMet(other) and select(3, ns.spreadWanted(other)) then
			return other
		end
	end
end

-- Für die Diagnose (/sha debug): was das Spiel über die Namensplaketten und
-- ihre Entfernung verrät. Geheime Werte erscheinen nur als "<geheim>".
local function enemyReport()
	local function show(value)
		if isSecret(value) then return "<geheim>" end
		return tostring(value)
	end
	local function call(fn, ...)
		if type(fn) ~= "function" then return "<fehlt>" end
		local ok, result = pcall(fn, ...)
		if not ok then return "<Fehler>" end
		return show(result)
	end
	local cached = {}
	for _, yards in ipairs({ 5, 10, 20 }) do
		cached[#cached + 1] = ("%dm=%s"):format(yards, call(C_Item and C_Item.IsItemDataCachedByID, RANGE_ITEMS[yards]))
	end
	local near, far = rangeSpell("near"), rangeSpell("far")
	local inRange = C_Spell and C_Spell.IsSpellInRange
	local lines = { ("plaketten: cvar=%s gegenstandsdaten(%s) sturmschlag=%s schock=%s gezählt 5/10/20 m=%s/%s/%s"):format(
		call(GetCVar, "nameplateShowEnemies"), table.concat(cached, " "), show(near), show(far),
		show((nearbyEnemies(5))), show((nearbyEnemies(10))), show((nearbyEnemies(20)))) }
	local listed = 0
	for index = 1, MAX_NAMEPLATES do
		local unit = "nameplate" .. index
		local ok, exists = pcall(UnitExists, unit)
		if ok and (isSecret(exists) or exists) and listed < 8 then
			listed = listed + 1
			lines[#lines + 1] = ("  %s: existiert=%s angreifbar=%s tot=%s kampf=%s item5=%s item10=%s item20=%s sturmschlag=%s schock=%s"):format(
				unit, show(exists), call(UnitCanAttack, "player", unit), call(UnitIsDeadOrGhost, unit), call(UnitAffectingCombat, unit),
				call(C_Item and C_Item.IsItemInRange, RANGE_ITEMS[5], unit), call(C_Item and C_Item.IsItemInRange, RANGE_ITEMS[10], unit),
				call(C_Item and C_Item.IsItemInRange, RANGE_ITEMS[20], unit),
				near and call(inRange, near, unit) or "-", far and call(inRange, far, unit) or "-")
		end
	end
	return lines
end

-- Zaubert das Ziel gerade etwas, das sich unterbrechen lässt? Das Spiel nennt
-- den Zauber und ob er geschützt ist. Sind diese Angaben im Kampf geheim, zählt
-- ein geheimer Name als "zaubert" und ein geheimer Schutz als "unterbrechbar",
-- damit der Alarm im Zweifel erscheint. Rückgabe je Abfrage: true (zaubert),
-- false (zaubert nicht oder geschützt), nil (Abfrage fehlt).
local CAST_QUERIES = {
	{ label = "zauber", fn = "UnitCastingInfo", shield = 8 },
	{ label = "kanal", fn = "UnitChannelInfo", shield = 7 },
}

local function castState(query)
	local fn = _G[query.fn]
	if type(fn) ~= "function" then return nil end
	local ok, name, _, _, _, _, _, seventh, eighth = pcall(fn, "target")
	if not ok then return nil end
	local shielded = eighth
	if query.shield == 7 then shielded = seventh end
	if not isSecret(name) and name == nil then return false, name, shielded end
	if not isSecret(shielded) and shielded == true then return false, name, shielded end
	return true, name, shielded
end

local function targetCasting()
	local known = false
	for _, query in ipairs(CAST_QUERIES) do
		local casting = castState(query)
		if casting then return true end
		if casting == false then known = true end
	end
	if known then return false end
	return nil
end

-- Für die Diagnose (/sha debug): was das Spiel über den Zauber des Ziels verrät.
local function castReport()
	local function show(value)
		if isSecret(value) then return "<geheim>" end
		return tostring(value)
	end
	local parts = {}
	for _, query in ipairs(CAST_QUERIES) do
		local casting, name, shielded = castState(query)
		parts[#parts + 1] = ("%s=%s name=%s geschützt=%s"):format(query.label, casting == nil and "<fehlt>" or tostring(casting),
			isSecret(name) and "<geheim>" or (name == nil and "nil" or "<lesbar>"), show(shielded))
	end
	return ("zielzauber: unterbrechbar=%s %s"):format(tostring(targetCasting()), table.concat(parts, " "))
end

-- Ist das Ziel ein Boss? Als Boss gilt, was das Spiel selbst so einstuft
-- (Rang "worldboss", Boss-Kennzeichen), was einen der Boss-Rahmen belegt und
-- was als Stufe den Totenkopf trägt. Rückgabe: true, false oder nil (das Spiel
-- verrät es gerade nicht). Ein Ja gilt, bis das Ziel wechselt. Ein Nein kann
-- noch kippen, weil die Boss-Rahmen erst mit dem Kampfbeginn belegt werden.
local BOSS_UNITS = 8

local function targetIsBoss()
	if state.targetBoss then return true end
	-- Im selben Augenblick fragen mehrere Alarme: dann genügt eine Abfrage.
	local now = GetTime and GetTime() or 0
	if state.bossAt == now then return state.bossSeen end
	state.bossAt, state.bossSeen = now, nil
	local unknown = false
	-- Fehlt eine Abfrage in diesem Client, zählt sie nicht. Scheitert sie oder
	-- ist ihr Ergebnis geheim, bleibt die Antwort offen.
	local function ask(fn, ...)
		if type(fn) ~= "function" then return nil end
		local ok, result = pcall(fn, ...)
		if not ok or isSecret(result) then
			unknown = true
			return nil
		end
		return result
	end
	local exists = ask(UnitExists, "target")
	if exists == nil then return nil end
	if not exists then
		state.bossSeen = false
		return false
	end
	local boss = ask(UnitClassification, "target") == "worldboss"
		or ask(UnitLevel, "target") == -1
		or ask(UnitIsBossMob, "target") == true
	for index = 1, BOSS_UNITS do
		if boss then break end
		local unit = "boss" .. index
		if ask(UnitExists, unit) then
			local same = ask(UnitIsUnit, "target", unit)
			boss = same == true or same == 1
		end
	end
	if boss then
		state.targetBoss = true
		return true
	end
	if unknown then return nil end
	state.bossSeen = false
	return false
end

-- Leben des Ziels: Die Prozentzahl ist im Kampf geheim. Erlaubt ist aber, sie
-- vom Spiel über eine Stufenkurve in eine Deckkraft umrechnen zu lassen (0
-- unter der Schwelle, 1 darüber) und diese direkt an den Rahmen zu geben.
local function healthCurve(alert)
	local threshold = alert.s.minHealth
	if alert.def.unit ~= "target" or threshold <= 0 then return nil end
	if not (UnitHealthPercent and C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType) then return nil end
	if alert.healthCurve == nil or alert.healthCurveAt ~= threshold then
		local ok, curve = pcall(function()
			local created = C_CurveUtil.CreateCurve()
			created:SetType(Enum.LuaCurveType.Step)
			created:AddPoint(0, 0)
			created:AddPoint(threshold / 100, 1)
			return created
		end)
		alert.healthCurve = ok and curve or false
		alert.healthCurveAt = threshold
	end
	return alert.healthCurve or nil
end

-- Mana-Schwelle: sichtbar nur, solange das eigene Mana höchstens so viel
-- Prozent hat. Der Wert ist im Kampf geheim, deshalb rechnet ihn das Spiel über
-- eine Stufenkurve selbst in eine Deckkraft um, wie bei der Lebens-Schwelle.
-- Spezialisierung. WoW Forever kennt keine wählbare Spezialisierung: Die drei
-- Talentbäume liegen als Gruppen in einem einzigen Baum, und als Spezialisierung
-- gilt hier der Baum mit den meisten Punkten (bei Gleichstand der linke).
ns.SPECS = { "elemental", "enhancement", "restoration" }
ns.SPEC_NAMES = { elemental = L["Elemental"], enhancement = L["Enhancement"], restoration = L["Restoration"] }

-- Liest die Punkte je Baum. Rückgabe: Schlüssel der Spezialisierung oder nil,
-- dazu die Punkte je Baum (Tabelle) oder der Grund, warum es nicht ging (Text).
function ns.readSpec()
	if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo
		and C_Traits.GetGroupDisplayInfoByTreeID and C_Traits.GetGroupCurrencyInfo) then
		return nil, "api"
	end
	local ok, spec, points = pcall(function()
		local configID = C_ClassTalents.GetActiveConfigID()
		local config = configID and C_Traits.GetConfigInfo(configID)
		local treeID = config and config.treeIDs and config.treeIDs[1]
		if not treeID then return nil, "config" end
		local groups = C_Traits.GetGroupDisplayInfoByTreeID(treeID)
		if type(groups) ~= "table" or #groups == 0 then return nil, "groups" end
		table.sort(groups, function(a, b) return (a.orderIndex or 0) < (b.orderIndex or 0) end)
		local ids = {}
		for index, group in ipairs(groups) do ids[index] = group.groupID end
		local spent = {}
		for _, group in ipairs(C_Traits.GetGroupCurrencyInfo(configID, ids) or {}) do
			local currency = group.currencyInfos and group.currencyInfos[1]
			if currency then spent[group.traitNodeGroupID] = tonumber(currency.spent) end
		end
		local best, lead, counts = 0, nil, {}
		for index, id in ipairs(ids) do
			counts[index] = spent[id] or 0
			if counts[index] > best then best, lead = counts[index], index end
		end
		return lead and ns.SPECS[lead] or nil, counts
	end)
	if not ok then return nil, "error" end
	return spec, points
end

-- Die Spezialisierung des Schamanen oder nil, wenn sie sich nicht erkennen
-- lässt. Von Hand festgelegt (/sha spec) geht vor. Gemerkt bis zum nächsten
-- Talent-Ereignis; ein Fehlschlag wird nach ein paar Sekunden neu versucht.
function ns.currentSpec()
	local forced = db and db.specOverride
	if forced and ns.SPEC_NAMES[forced] then return forced end
	local now = GetTime and GetTime() or 0
	if state.spec == nil or (state.spec == false and now - (state.specAt or 0) >= 5) then
		local spec, points = ns.readSpec()
		-- Punkte lesbar, aber noch keiner vergeben (unter Stufe 10): Dann gilt
		-- Verstärkung, der Baum, mit dem die meisten Schamanen aufsteigen.
		state.specAssumed = spec == nil and type(points) == "table"
		if state.specAssumed then spec = "enhancement" end
		state.spec, state.specPoints, state.specAt = spec or false, points, now
	end
	return state.spec or nil
end

-- Angriffsreichweite: Auf Wunsch zeigt ein Alarm seine Grafik umso blasser, je
-- weiter das Ziel weg ist (in Stufen, siehe ns.reachBand), und gar nicht mehr,
-- wenn es außer Reichweite des Schadenszaubers steht, der am weitesten reicht
-- (meist der Blitzschlag). Ohne Ziel ist sie ebenso unsichtbar. Blendet sie nach
-- dem Kampf oder ohne Ziel aus, behält sie dabei die Stärke von zuletzt. Das geht
-- bei jedem Alarm, auch bei denen ohne eigenen Zauber auf das Ziel.

-- Ausblenden über Zeit: Endet der Kampf oder fällt das Ziel weg, verschwinden
-- die gerade sichtbaren Grafiken nicht schlagartig, sondern verblassen über
-- "db.fadeOut" Sekunden. Geht der Kampf weiter oder kommt ein neues Ziel, sind
-- sie sofort wieder voll da. Verschwindet eine Grafik aus einem anderen Grund
-- (Zauber gewirkt, Ziel zaubert nicht mehr), bleibt es beim sofortigen Ausblenden.
-- Nachblenden darf nur, was wirklich zu sehen war: nichts, dessen Zauber gerade
-- abklingt, und kein Fehlt-Alarm, dessen Aura auf dem Ziel lag.

-- Ist gerade Kampfende oder kein angreifbares Ziel da?
function ns.fadeCause()
	if not inCombat() then return true end
	if not plain(UnitExists("target"), true) then return true end
	if type(UnitIsDeadOrGhost) == "function" and plain(UnitIsDeadOrGhost("target"), false) then return true end
	if type(UnitCanAttack) == "function" and not plain(UnitCanAttack("player", "target"), true) then return true end
	return false
end

-- Fehlt-Alarm auf das Ziel: Ob seine Grafik zu sehen war, entscheidet das Spiel
-- (Aura da oder nicht) und verrät es nicht. Ist das Ziel weg, gibt es keine Aura
-- mehr, und der Ausschnitt gäbe die Grafik in jedem Fall frei. Deshalb zählt hier
-- die eigene Uhr: Nachblenden nur, wenn die Aura nach ihr nicht auf dem Ziel lag.
function ns.fadeHonest(alert)
	if alert.def.kind ~= "missing" or alert.def.unit ~= "target" or ns.inverted(alert) then return true end
	-- Das Ziel steht noch (nur der Kampf ist vorbei): Der Ausschnitt stimmt weiter.
	if plain(UnitExists("target"), false) and not plain(UnitIsDeadOrGhost("target"), false) then return true end
	local duration = alert.s.auraDuration or 0
	if duration <= 0 then return false end -- ohne bekannte Laufzeit läuft keine Uhr
	local castAt = ns.castOnUnit(alert, alert.lastTarget)
	if not castAt then return true end
	return castAt + duration - (GetTime and GetTime() or 0) <= 0
end

-- Läuft nach dem gewöhnlichen Ein- und Ausblenden eines Alarms. "met" sagt, ob
-- seine Bedingungen erfüllt sind, "own", ob er davon abgesehen etwas zu zeigen
-- hätte (Zauber bereit oder in der Vorlaufzeit, Waffe unverzaubert).
function ns.applyFade(alert, met, own)
	local current = alert.current
	local list = ns.allVisuals(current)
	for _, hint in ipairs(current.hints or {}) do list[#list + 1] = hint end
	local shown
	for _, visual in ipairs(list) do
		if visual:IsShown() then
			shown = shown or {}
			shown[visual] = true
		end
	end
	if shown then
		-- gewöhnlich sichtbar: merken, was steht, und ein laufendes Ausblenden beenden
		alert.fade, alert.fadeFactor = nil, nil
		alert.lastShown, alert.lastShownIn = shown, current
		if alert.def.unit == "target" then alert.lastTarget = targetGUID() end
		return
	end
	local duration = tonumber(db.fadeOut) or 0
	local now = GetTime and GetTime() or 0
	local fade = alert.fade
	-- Nur solange der Grund anhält und der Alarm sonst etwas zu zeigen hätte.
	local allowed = duration > 0 and met == false and own == true and ns.fadeCause()
	if not fade and allowed and alert.lastShown and alert.lastShownIn == current and ns.fadeHonest(alert) then
		fade = { visuals = alert.lastShown, ends = now + duration, duration = duration, current = current, reach = alert.lastReach }
		alert.fade = fade
	end
	alert.lastShown = nil
	if not fade then return end
	local left = fade.ends - now
	if left <= 0 or not allowed or fade.current ~= current then
		alert.fade, alert.fadeFactor = nil, nil
		return
	end
	for visual in pairs(fade.visuals) do visual:Show() end
	alert.fadeFactor = left / fade.duration
end

-- Rahmen zwischen Alarm und Grafik, der nur diese Deckkraft trägt. Die übrigen
-- Deckkräfte (Vorlaufzeit, Lebens-Schwelle) liegen auf eigenen Rahmen, weil
-- das Spiel sie im Kampf als geheime Zahl liefert.
function ns.reachWrap(parent, layout)
	-- Darüber ein weiterer Rahmen für das Verblassen in der Vorlaufzeit eines vorrangigen Alarms
	-- (ns.applyBehindLead): Auch diese Deckkraft ist im Kampf eine geheime Zahl und braucht ihren eigenen
	-- Rahmen. An einem Aura-Container gibt es ihn nicht; dort darf nur ein Rahmen derselben Art hängen.
	local outer
	if not layout then
		outer = CreateFrame("Frame", nil, parent)
		outer:SetAllPoints(parent)
		if outer.EnableMouse then outer:EnableMouse(false) end
	end
	local wrap = layout and createLayoutFrame(parent) or CreateFrame("Frame", nil, outer)
	wrap:SetAllPoints(parent)
	if wrap.EnableMouse then wrap:EnableMouse(false) end
	wrap.behindWrap = outer
	return wrap
end

-- Stellt die Deckkraft nach, sobald sich "in Reichweite" ändert oder der Alarm neu aufgebaut ist.
function ns.applyReach(alert)
	local current = alert.current
	if not current then return end
	local reach = ns.reachAlpha(alert)
	if alert.fade then
		-- Beim Ausblenden bleibt die Stärke von zuletzt, sonst wäre sie ohne Ziel sofort 0.
		reach = alert.fade.reach or reach
	else
		alert.lastReach = reach
	end
	-- dieselben Rahmen tragen auch das Ausblenden nach dem Kampf
	if alert.def.kind=="stacks" and ns.Studio and not ns.Studio.Allowed(alert) then reach=0 end
	local alpha = reach * (alert.fadeFactor or 1) * (alert.overlapFactor or 1) * (alert.behindFactor or 1)
	if current.wrapAlpha == alpha then return end
	current.wrapAlpha = alpha
	if current.screenEdge and not pcall(current.screenEdge.SetAlpha,current.screenEdge,alpha) then current.wrapAlpha = nil end
	if alert.def.kind == "stacks" then
		local wrap = current.stackWrap or current.container
		if wrap and not pcall(wrap.SetAlpha, wrap, alpha) then
			current.wrapAlpha = nil -- beim nächsten Durchlauf erneut versuchen
		end
	else
		for _, visual in ipairs(ns.allVisuals(current)) do
			if visual.reachWrap and not pcall(visual.reachWrap.SetAlpha, visual.reachWrap, alpha) then current.wrapAlpha = nil end
		end
	end
end
ns.REACH_SPELLS = {
	{ 403, "Lightning Bolt", "Blitzschlag" }, { 421, "Chain Lightning", "Kettenblitzschlag" }, { 8042, "Earth Shock", "Erdschock" },
	{ 8050, "Flame Shock", "Flammenschock" }, { 8056, "Frost Shock", "Frostschock" }, { 17364, "Stormstrike", "Sturmschlag" },
}

-- Der bekannte Schadenszauber mit der größten Reichweite: ID und Name, oder nil.
function ns.reachSpell()
	if state.reachSpell == nil then
		local best, bestRange, bestName = false, -1, nil
		local lookup = C_Spell and C_Spell.GetSpellInfo
		for _, candidate in ipairs(ns.REACH_SPELLS) do
			local names = { candidate[2], candidate[3] }
			if C_Spell and C_Spell.GetSpellName then
				local ok, name = pcall(C_Spell.GetSpellName, candidate[1])
				if ok and type(name) == "string" and not isSecret(name) then table.insert(names, 1, name) end
			end
			for _, name in ipairs(names) do
				local ok, info = false, nil
				if lookup then ok, info = pcall(lookup, name) end
				if ok and type(info) == "table" and type(info.spellID) == "number" and not isSecret(info.spellID) then
					-- Ohne Angabe zur Reichweite zählt die Reihenfolge der Liste.
					local range = type(info.maxRange) == "number" and not isSecret(info.maxRange) and info.maxRange or 0
					if range > bestRange then best, bestRange, bestName = info.spellID, range, name end
					break
				end
			end
		end
		state.reachSpell, state.reachName = best, bestName
	end
	return state.reachSpell or nil, state.reachName
end

-- Steht ein angreifbares Ziel in Angriffsreichweite? Ohne Ziel: false.
-- nil heißt: Das verrät das Spiel gerade nicht.
function ns.inReach()
	local now = GetTime and GetTime() or 0
	if state.reachAt == now then return state.reachValue end
	local value
	if not plain(UnitExists("target"), false) then
		value = false
	elseif type(UnitCanAttack) == "function" and not plain(UnitCanAttack("player", "target"), true) then
		value = false
	else
		local id = ns.reachSpell()
		local check = C_Spell and C_Spell.IsSpellInRange
		if id and check then
			local ok, result = pcall(check, id, "target")
			if ok and result ~= nil and not isSecret(result) then value = (result == true or result == 1) end
		end
	end
	state.reachAt, state.reachValue = now, value
	return value
end

-- Entfernung in Stufen. Die genaue Entfernung verrät das Spiel nicht, wohl aber,
-- ob ein Zauber reicht. Daraus ergeben sich vier Stufen:
--   1 Nahkampf, 2 bis 20 Meter (Schocks), 3 in Reichweite des weitesten
--   Schadenszaubers (meist Blitzschlag), 4 weiter weg.
-- Ein Alarm ist voll zu sehen, solange das Ziel so nah steht, wie sein eigener
-- Zauber reicht. Mit jeder Stufe darüber wird er blasser, in Stufe 4 und ohne
-- Ziel ist er unsichtbar.
-- Die Waffe des Mahlstroms dient dem Blitzschlag: voll, so weit der reicht.
ns.REACH_OWN = { stormstrike = 1, earthshock = 2, flameshock = 2, frostshock = 2, interrupt = 2, maelstrom = 3 }

-- Die Stufe des Ziels. nil heißt: kein angreifbares Ziel, oder das Spiel verrät es nicht.
function ns.reachBand()
	local now = GetTime and GetTime() or 0
	if state.bandAt == now then return state.bandValue or nil end
	local band = false
	local attackable = type(UnitCanAttack) ~= "function" or plain(UnitCanAttack("player", "target"), true)
	if plain(UnitExists("target"), false) and attackable then
		local far = ns.inReach()
		if far == false then
			band = 4
		else
			-- Zuerst der Zauber (der Sturmschlag misst die echte Nahkampfreichweite), sonst der Mess-Gegenstand.
			local function within(kind, yards)
				local spell, check = rangeSpell(kind), C_Spell and C_Spell.IsSpellInRange
				if spell and check then
					local ok, result = pcall(check, spell, "target")
					if ok and result ~= nil and not isSecret(result) then return result == true or result == 1 end
				end
				return (unitWithin("target", yards))
			end
			local near, mid = within("near", 5), within("far", 20)
			-- Was sich nicht messen lässt, zählt zur näheren Stufe: Im Zweifel bleibt die Grafik kräftiger.
			if near == true then
				band = 1
			elseif mid == true then
				band = near == false and 2 or 1
			elseif mid == false then
				band = 3
			elseif near == false then
				band = 2
			elseif far == true then
				band = 1
			end
		end
	end
	state.bandAt, state.bandValue = now, band
	return band or nil
end

-- Bis zu welcher Stufe ein Alarm voll zu sehen ist: so weit, wie sein eigener Zauber reicht.
function ns.ownBand(alert)
	local fixed = ns.REACH_OWN[alert.def.key]
	if fixed then return fixed end
	local id = readySpell(alert)
	local lookup = C_Spell and C_Spell.GetSpellInfo
	if id and lookup then
		local ok, info = pcall(lookup, id)
		local range = ok and type(info) == "table" and info.maxRange
		if type(range) == "number" and not isSecret(range) and range > 0 then
			return range <= 8 and 1 or range <= 25 and 2 or 3
		end
	end
	-- Ohne eigene Reichweite (Schilde, Procs, Abklingzeiten) zählt, wo der Schamane kämpft.
	return ns.currentSpec() == "enhancement" and 1 or 3
end

-- Die Deckkraft eines Alarms nach der Entfernung des Ziels (1 = voll).
function ns.reachAlpha(alert)
	if alert.s.reachDim ~= true then return 1 end
	-- Auch beim Zielwechsel im Kampf müssen verbrauchbare Mahlstrom-Stapel erkennbar bleiben.
	local distant = (alert.def.key == "maelstrom" or alert.key == "firenova" or alert.key == "sha_totemfire") and inCombat() and 0.5 or 0
	local band = ns.reachBand()
	if band == nil then
		-- kein Ziel: unsichtbar wie außer Reichweite; nicht feststellbar: nichts ändern
		return ns.inReach() == false and distant or 1
	end
	if band >= 4 then return distant end
	local own = ns.ownBand(alert)
	if band <= own then return 1 end
	return (4 - band) / (4 - own)
end

-- Rang eines Talents. Auf WoW Forever sind Talente Knoten eines Baums; der
-- Knoten zählt nur, wenn er auch diesen Zauber trägt (ein Hotfix kann Knoten neu
-- belegen), sonst wird der Baum nach dem Zauber abgesucht. nil = nicht lesbar.
function ns.talentRank(spellID, nodeID)
	if not (C_ClassTalents and C_ClassTalents.GetActiveConfigID and C_Traits and C_Traits.GetConfigInfo and C_Traits.GetNodeInfo
		and C_Traits.GetEntryInfo and C_Traits.GetDefinitionInfo) then
		return nil
	end
	local ok, rank = pcall(function()
		local configID = C_ClassTalents.GetActiveConfigID()
		local config = configID and C_Traits.GetConfigInfo(configID)
		local treeID = config and config.treeIDs and config.treeIDs[1]
		if not treeID then return nil end
		local function read(id)
			local node = id and C_Traits.GetNodeInfo(configID, id)
			if type(node) ~= "table" then return nil end
			local entryID = (node.activeEntry and node.activeEntry.entryID) or (node.entryIDs and node.entryIDs[1])
			local entry = entryID and C_Traits.GetEntryInfo(configID, entryID)
			local definition = entry and entry.definitionID and C_Traits.GetDefinitionInfo(entry.definitionID)
			if not definition or (definition.spellID ~= spellID and definition.overriddenSpellID ~= spellID) then return nil end
			return tonumber(node.activeRank or node.ranksPurchased or node.currentRank) or 0
		end
		state.talentNodes = state.talentNodes or {}
		local found = read(state.talentNodes[spellID] or nodeID)
		if found == nil and C_Traits.GetTreeNodes then
			for _, id in ipairs(C_Traits.GetTreeNodes(treeID) or {}) do
				found = read(id)
				if found ~= nil then
					state.talentNodes[spellID] = id
					break
				end
			end
		end
		return found
	end)
	if not ok then return nil end
	return rank
end

-- Verlängert ein Talent die Aura eines Alarms, stellt das Addon die Laufzeit
-- selbst nach, sobald sich der Rang ändert. Was von Hand eingestellt oder
-- außerhalb des Kampfes gelernt ist, bleibt bis zur nächsten Änderung stehen.
function ns.applyTalentDurations()
	for _, alert in ipairs(alerts) do
		local rule = alert.def.talentDuration
		if rule and (alert.def.class == nil or alert.def.class == state.class) then
			local rank = ns.talentRank(rule.spell, rule.node)
			if rank then
				local wanted = rule.base + rank * rule.perRank
				local first = (alert.s.talentDuration or 0) == 0
				if alert.s.talentDuration ~= wanted then
					alert.s.talentDuration = wanted
					-- Beim ersten Mal ohne das Talent bleibt die eingestellte Laufzeit.
					if not (first and rank == 0) and alert.s.auraDuration ~= wanted then
						alert.s.auraDuration = wanted
						msg(L["%s: aura duration set to %s s from your talents."], alert.def.title, tostring(wanted))
						if ns.RefreshOptions then pcall(ns.RefreshOptions) end
					end
				end
			end
		end
	end
end

-- Gilt der Alarm in dieser Spezialisierung? "specs" nennt die erlaubten
-- Schlüssel, "" heißt: in jeder.
function ns.specWanted(alert, key)
	local wanted = alert.s.specs
	return type(wanted) ~= "string" or wanted == "" or wanted:find(key, 1, true) ~= nil
end

-- Darf der Alarm gerade erscheinen? Lässt sich die Spezialisierung nicht
-- erkennen, gilt keine Beschränkung. In den ersten Sekunden nach der Anmeldung
-- kennt das Spiel die Talente womöglich noch nicht: Solange wartet ein
-- beschränkter Alarm, statt kurz aufzublitzen.
function ns.specAllows(alert)
	local wanted = alert.s.specs
	if type(wanted) ~= "string" or wanted == "" then return true end
	local spec = ns.currentSpec()
	if not spec then return (GetTime and GetTime() or 0) - (state.loginAt or 0) >= 10 end
	return wanted:find(spec, 1, true) ~= nil
end

-- Hakt eine Spezialisierung für den Alarm an oder ab. Mindestens eine bleibt.
function ns.setSpecWanted(alert, key, on)
	local list = {}
	for _, spec in ipairs(ns.SPECS) do
		local keep = ns.specWanted(alert, spec)
		if spec == key then keep = on and true or false end
		if keep then list[#list + 1] = spec end
	end
	if #list == 0 then return false end
	alert.s.specs = #list == #ns.SPECS and "" or table.concat(list, ",")
	return true
end

-- Die erlaubten Spezialisierungen eines Alarms als Text.
function ns.specText(alert)
	local names = {}
	for _, spec in ipairs(ns.SPECS) do
		if ns.specWanted(alert, spec) then names[#names + 1] = ns.SPEC_NAMES[spec] end
	end
	return table.concat(names, ", ")
end

-- Eine Stufenkurve für beide Mana-Schwellen: 1 zwischen "mindestens" und
-- "höchstens", sonst 0. Das Mana ist geheim; das Spiel wertet die Kurve selbst aus.
function ns.manaCurve(alert)
	local low = alert.s.minMana or 0
	local high = alert.s.maxMana or 0
	-- Die Sim nimmt den Manatrank je Spezialisierung bei anderem Mana: Das gilt, solange der Wert ab Werk steht.
	local bySpec = alert.def.specMana
	if bySpec and high == alert.def.defaults.maxMana and ns.currentSpec then high = bySpec[ns.currentSpec() or ""] or high end
	if high >= 100 then high = 0 end
	if low >= 100 then low = 0 end
	-- Gegen eine Gruppe gilt "mindestens" auf Wunsch nicht. Verrät das Spiel die Zahl nicht, bleibt die Schwelle.
	if low > 0 and (alert.s.manaEnemies or 0) > 0 then
		local enemies = nearbyEnemies(alert.s.enemyRange)
		if enemies ~= nil and enemies >= alert.s.manaEnemies then low = 0 end
	end
	if low <= 0 and high <= 0 then return nil end
	if not (UnitPowerPercent and C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType) then return nil, true end
	local key = low .. ":" .. high
	if alert.manaCurve == nil or alert.manaCurveAt ~= key then
		local ok, curve = pcall(function()
			local created = C_CurveUtil.CreateCurve()
			created:SetType(Enum.LuaCurveType.Step)
			created:AddPoint(0, low > 0 and 0 or 1)
			if low > 0 then created:AddPoint(low / 100, 1) end
			if high > 0 then created:AddPoint(math.max(high, low + 1) / 100, 0) end
			return created
		end)
		alert.manaCurve = ok and curve or false
		alert.manaCurveAt = key
	end
	return alert.manaCurve or nil, true
end

-- Weitere Bedingungen: eigenes Leben mindestens und höchstens X % und der Ort (Gruppe, Schlachtzug,
-- Instanz, allein). Das eigene Leben kann im Kampf geheim sein: Dann rechnet das
-- Spiel es über eine Stufenkurve in eine Deckkraft um, die ungelesen an die Grafik geht.
do
	local curves = {}
	local function ownHealth()
		if type(UnitHealth) ~= "function" or type(UnitHealthMax) ~= "function" then return nil end
		local ok, value, most = pcall(function() return UnitHealth("player"), UnitHealthMax("player") end)
		if ok and type(value) == "number" and type(most) == "number" and not isSecret(value) and not isSecret(most) and most > 0 then
			return value / most * 100
		end
		return nil
	end
	-- Untere und obere Schwelle eines Alarms (0 = keine)
	local function limits(alert)
		local kind = alert.def.kind
		if kind ~= "ready" and kind ~= "missing" then return 0, 0 end
		local low = math.max(0, math.min(tonumber(alert.s.minOwnHealth) or 0, 100))
		local high = math.max(0, math.min(tonumber(alert.s.maxOwnHealth) or 0, 100))
		return low, high
	end
	-- Deckkraft der Grafik nach dem eigenen Leben; nil ohne diese Bedingung
	function ns.ownHealthGate(alert)
		local low, high = limits(alert)
		if low <= 0 and high <= 0 then return nil end
		local value = ownHealth()
		if value ~= nil then return (value >= low and (high <= 0 or value <= high)) and 1 or 0 end
		local key = low .. ":" .. high
		if curves[key] == nil then
			curves[key] = false
			if UnitHealthPercent and C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType then
				local ok, curve = pcall(function()
					-- Stufenkurve: 1 zwischen "mindestens" und "höchstens", sonst 0
					local created = C_CurveUtil.CreateCurve()
					created:SetType(Enum.LuaCurveType.Step)
					created:AddPoint(0, low > 0 and 0 or 1)
					if low > 0 then created:AddPoint((low - 0.5) / 100, 1) end
					if high > 0 and high < 100 then created:AddPoint((math.max(high, low) + 0.5) / 100, 0) end
					return created
				end)
				if ok and curve then curves[key] = curve end
			end
		end
		if curves[key] then
			local ok, alpha = pcall(UnitHealthPercent, "player", false, curves[key])
			if ok and alpha ~= nil then return alpha end
		end
		return 1 -- nicht zu ermitteln: lieber zeigen als verschweigen
	end
	-- Kennt das Addon das eigene Leben, entscheidet es selbst.
	function ns.ownHealthAllows(alert)
		local low, high = limits(alert)
		if low <= 0 and high <= 0 then return true end
		local value = ownHealth()
		return value == nil or (value >= low and (high <= 0 or value <= high))
	end
	-- Gruppe, Schlachtzug, Instanz oder allein: gilt der Alarm hier?
	function ns.placeAllows(alert)
		local where = alert.s.where or ""
		if where == "" then return true end
		local function ask(fn)
			if type(fn) ~= "function" then return nil end
			local ok, result = pcall(fn)
			if not ok or isSecret(result) then return nil end
			return result and true or false
		end
		local raid, group, instance = ask(IsInRaid), ask(IsInGroup), ask(IsInInstance)
		if where == "raid" then return raid ~= false end
		if where == "group" then return group ~= false or raid == true end
		if where == "instance" then return instance ~= false end
		if where == "solo" then return not (group == true or raid == true) end
		return true
	end
end

-- Lässt die Mana-Schwelle die Grafik gerade durch? true: ja (oder es gibt keine Schwelle), false: nein, das Spiel
-- hält sie unsichtbar. nil: Das Spiel verrät es nicht (geheimes Mana) oder kann die Kurve nicht auswerten.
function ns.manaPasses(alert)
	if ns.inverted(alert) then return true end
	local curve, restricted = ns.manaCurve(alert)
	if not curve then
		if restricted then return nil end
		return true
	end
	local ok, pass = pcall(UnitPowerPercent, "player", 0, true, curve)
	if not ok or pass == nil or isSecret(pass) or type(pass) ~= "number" then return nil end
	return pass >= 0.5
end

local function applyHealthGate(alert)
	local visuals = alert.current and alert.current.visuals
	if not visuals or #visuals == 0 then return end
	-- Umgekehrt gelten die Schwellen für Leben und Mana nicht.
	local inverted = ns.inverted(alert)
	local curve = not inverted and healthCurve(alert) or nil
	-- Bei einem Boss gilt die Schwelle auf Wunsch nicht ("bossAlways").
	if curve and alert.s.bossAlways and targetIsBoss() then curve = nil end
	local alpha = 1
	if curve then
		local ok, value = pcall(UnitHealthPercent, "target", false, curve)
		if ok and value ~= nil then alpha = value end
	end
	-- Die Mana-Schwelle gibt es nur bei Alarmen auf den Schamanen selbst; dort
	-- gibt es keine Lebens-Schwelle, die beiden kommen sich also nicht in die Quere.
	local mana = not inverted and ns.manaCurve(alert) or nil
	if mana then
		local ok, value = pcall(UnitPowerPercent, "player", 0, true, mana) -- 0 = Mana
		if ok and value ~= nil then alpha = value end
	end
	-- Die Bedingung an das eigene Leben geht einer Mana-Schwelle vor.
	local own = ns.ownHealthGate(alert)
	if own ~= nil then alpha = own end
	for _, visual in ipairs(visuals) do pcall(visual.SetAlpha, visual, alpha) end
end

-- Vorlaufzeit: Ein Alarm, der an einer Abklingzeit hängt, kann schon kurz vor
-- deren Ende erscheinen. Die Restzeit ist geheim, aber das Spiel rechnet sie
-- über eine Stufenkurve in eine Deckkraft um: 1, sobald höchstens "lead"
-- Sekunden fehlen, sonst 0. Diese Zahl geht ungelesen an die Rahmen.
local function leadAlpha(alert)
	local lead = alert.s.lead or 0
	local id = readySpell(alert)
	local getDuration = C_Spell and C_Spell.GetSpellCooldownDuration
	if not (lead > 0 and id and getDuration and C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType) then return 0 end
	if alert.leadCurve == nil or alert.leadCurveAt ~= lead then
		local ok, curve = pcall(function()
			local created = C_CurveUtil.CreateCurve()
			created:SetType(Enum.LuaCurveType.Step)
			created:AddPoint(0, 1)
			created:AddPoint(lead, 0)
			return created
		end)
		alert.leadCurve = ok and curve or false
		alert.leadCurveAt = lead
	end
	if not alert.leadCurve then return 0 end
	local ok, duration = pcall(getDuration, id)
	if not ok or duration == nil then return 0 end
	local evaluated, alpha = pcall(function() return duration:EvaluateRemainingDuration(alert.leadCurve, 0) end)
	if not evaluated or alpha == nil then return 0 end
	return alpha
end

-- cooling: Der Zauber klingt noch ab, die Grafik hängt an der Vorlaufzeit.
local function setLeadAlpha(alert, cooling)
	local current = alert.current
	local leads = current and current.leads
	if not leads then return end
	if not cooling and current.leadCooling == false then return end -- steht schon auf voll sichtbar
	current.leadCooling = cooling
	local alpha = cooling and leadAlpha(alert) or 1
	for _, frame in ipairs(leads) do pcall(frame.SetAlpha, frame, alpha) end
end

local conditionMet -- weiter unten definiert

-- Will der Vorrang-Alarm gerade etwas zeigen, soweit das Addon es beurteilen
-- kann? Bei einem Fehlt-Alarm bleibt offen, ob die Aura wirklich fehlt.
function ns.displayExpired(alert)
	local limit = ns.SHOW_FOR_KINDS[alert.def.kind] and tonumber(alert.s.showFor) or 0
	return limit > 0 and alert.shownAt ~= nil and (GetTime and GetTime() or 0) - alert.shownAt >= limit
end

local function partnerWants(partner)
	if ns.displayExpired(partner) or not conditionMet(partner) then return false end
	local kind = partner.def.kind
	if kind == "weapon" then return partner.weaponMissing == true and not ns.weaponCovered(partner) end
	if kind == "totem" then return ns.Totems ~= nil and ns.Totems.IsActive(partner.def.element) == false end
	if partner.def.kind == "ready" then return spellReady(partner) == true end
	-- Klingt der Zauber des Fehlt-Alarms noch ab, zeigt er höchstens in seiner Vorlaufzeit etwas.
	if partner.def.kind == "missing" and partner.s.needReady and (partner.s.lead or 0) <= 0 and spellReady(partner) == false then return false end
	return true
end

-- Verweise auf andere Alarme, auch in Profilen und beim Umnummerieren eigener Alarme.
ns.alertReferences = { "placeLike", "yieldTo", "behind", "whileReady", "whileCooling", "pauseAfter", "shotSince", "useSince" }

function ns.referenceList(text, mapping, remove)
	local keys, seen = {}, {}
	for key in text:gmatch("[^,%s]+") do
		if mapping and key:match("^custom%d+$") then key = mapping[key] end
		if key and key ~= remove and not seen[key] then
			seen[key] = true
			keys[#keys + 1] = key
		end
	end
	return table.concat(keys, ",")
end

-- Nur im Editor prüfen. Auch gemischte Ketten aus Rangfolge und Vorrang verfolgen.
function ns.rotationConflict(alert, field, key)
	local other = alerts[key]
	if not other then return L["Missing alert: %s"]:format(key) end
	if field == "whileReady" or field == "whileCooling" then
		local opposite = field == "whileReady" and "whileCooling" or "whileReady"
		for ref in (alert.s[opposite] or ""):gmatch("[^,%s]+") do
			if ref == key then return L["Check both cooldown rules for %s."]:format(other.def.title) end
		end
	elseif field == "behind" or field == "yieldTo" then
		local seen = {}
		local function path(node)
			if not node then return end
			if node == alert then return node.def.title end
			if seen[node] then return end
			seen[node] = true
			local links = (node.s.behind or "") .. "," .. (node.s.yieldTo or "")
			for ref in links:gmatch("[^,%s]+") do
				local rest = path(alerts[ref])
				if rest then return node.def.title .. " → " .. rest end
			end
		end
		local chain = path(other)
		if chain then return L["Priority loop: %s"]:format(alert.def.title .. " → " .. chain) end
	end
end

-- Rangfolge: Ein Alarm kann hinter mehreren anderen zurückstehen ("behind",
-- Schlüssel durch Komma getrennt). Anders als beim Vorrang über die Aura
-- entscheidet hier allein, was das Addon selbst weiß:
--   Zauber bereit / Waffe: ob der andere Alarm gerade etwas zeigt
--   fehlt:                 ob seine Bedingungen gelten und die eigene Uhr sagt,
--                          dass die Aura nicht (mehr) auf dem Ziel liegt
-- So lässt sich etwa festlegen: Unterbrechen vor Frostschock vor Flammenschock
-- vor dem allgemeinen Schock.
-- Ab so vielen Gegnern im Umkreis steht der Alarm hinter keinem zurück (2.79.6): In den Listen der Sim rückt die
-- Feuernova gegen mehrere Gegner nach vorne. Verrät das Spiel die Zahl nicht, bleibt die Rangfolge.
function ns.frontNow(alert)
	local wanted = alert.s.frontEnemies or 0
	if wanted <= 0 or alert.def.kind ~= "ready" then return false end
	local enemies = nearbyEnemies(alert.s.enemyRange)
	return enemies ~= nil and enemies >= wanted
end

local standsBehind -- gleich darunter definiert

-- Für Vorlauf und Vorrang gilt dasselbe Fenster wie für das frühe Auffrischen.
function ns.missingCanLead(other)
	if (other.s.auraDuration or 0) <= 0 then return false end
	local remaining = refreshRemaining(other)
	if remaining and remaining > refreshSeconds(other) then return false end
	return other.def.unit ~= "target" or (other.s.minHealth or 0) <= 0 or (other.s.bossAlways and targetIsBoss())
end

local function claimsPriority(other, depth)
	if not ns.alertEnabled(other) or not classOK(other) or not other.current then return false end
	if ns.inverted(other) then return false end -- zeigt nur, was läuft
	if not partnerWants(other) then return false end
	if other.def.kind == "missing" then
		if not ns.missingCanLead(other) then return false end
		if other.s.needReady and spellReady(other) == false then return false end
	end
	-- Steht der andere selbst gerade zurück, zeigt er nichts und hat keinen Vorrang.
	return not standsBehind(other, depth + 1)
end

-- Vorrang beim Unterbrechen ("castFirst"): Zaubert das Ziel etwas
-- Unterbrechbares und ist der Zauber dieses Alarms bereit, erscheint er sofort.
-- Die Alarme, hinter denen er sonst zurücksteht ("behind" und "yieldTo"),
-- schweigen so lange. Das gilt unabhängig davon, wo die Alarme stehen.
function ns.castPriority(alert)
	if ns.inverted(alert) or ns.displayExpired(alert) then return false end
	if not alert.s.castFirst or alert.def.kind ~= "ready" then return false end
	if not ns.alertEnabled(alert) or not classOK(alert) or not alert.current then return false end
	if targetCasting() ~= true then return false end
	return conditionMet(alert) and spellReady(alert) == true
end

function standsBehind(alert, depth)
	depth = depth or 0
	if ns.inverted(alert) then return false end -- umgekehrt steht er hinter keinem zurück
	-- "Ziel wechseln" (2.79.6) teilt seinen Platz mit den Schocks und geht dort vor: Solange seine Bedingungen
	-- gelten, stehen die anderen Alarme dieser Stelle zurück, auch als Verstärker der Erdschock (in der Liste der
	-- Sim kommt der Flammenschock auf weitere Ziele vor dem Erdschock). Unterbrechen geht weiter allem vor.
	if depth == 0 and not alert.def.spreadOf and not alert.s.needCasting then
		for _, other in ipairs(alerts) do
			local place = other.def.spreadOf and other.s.placeLike or ""
			if place ~= "" and other ~= alert and (alert.key == place or alert.s.placeLike == place)
				and ns.alertEnabled(other) and classOK(other) and other.current and not ns.inverted(other) and not ns.displayExpired(other) and conditionMet(other)
				and not select(3, ns.spreadWanted(other)) then
				return true, other, 1
			end
		end
	end
	if depth == 0 and not alert.s.needCasting then
		for _, other in ipairs(alerts) do
			if other ~= alert and other.s.castFirst and ns.castPriority(other) then
				local leads = "," .. ((other.s.behind or ""):gsub("%s+", "")) .. "," .. (other.s.yieldTo or "") .. ","
				if leads:find("," .. alert.key .. ",", 1, true) then return true, other end
			end
		end
	end
	if ns.frontNow(alert) then return false end -- gegen eine Gruppe vorne: hinter keinem aus der Rangfolge
	local list = alert.s.behind
	if depth > 3 or type(list) ~= "string" or list == "" then return false end
	-- dritte Antwort: wie viele Alarme gerade vor diesem stehen (für die Abstufung der Deckkraft)
	local first, count, counted = nil, 0, nil
	for key in list:gmatch("[^,%s]+") do
		local other = alerts[key]
		if other and other ~= alert and not (counted and counted[key]) and claimsPriority(other, depth) then
			if depth == 0 then
				counted = counted or {}
				counted[key] = true
			end
			first = first or other
			count = count + 1
			if depth > 0 then break end -- in der Tiefe zählt nur, ob überhaupt einer davor steht
		end
	end
	if first then return true, first, count end
	return false
end

-- Vorlaufzeit in der Rangfolge: Ein Alarm weiter vorn, dessen Zauber gleich bereit ist, zeigt sich
-- schon in seiner Vorlaufzeit. Damit der nachrangige nicht erst verblasst, wenn der vordere wirklich
-- bereit ist, sucht das Addon den ersten solchen Alarm. Ob dessen Abklingzeit schon in der
-- Vorlaufzeit steckt, verrät das Spiel nur als geheime Zahl; die rechnet es über eine Stufenkurve
-- selbst in die Deckkraft um (ns.behindLeadAlpha), und die geht ungelesen an einen eigenen Rahmen.
function ns.leaderInLead(alert)
	if ns.inverted(alert) then return nil end
	local list = alert.s.behind
	if type(list) ~= "string" or list == "" or ns.frontNow(alert) then return nil end
	for key in list:gmatch("[^,%s]+") do
		local other = alerts[key]
		if other and other ~= alert and ns.alertEnabled(other) and classOK(other) and other.current and (other.s.lead or 0) > 0 then
			local kind = other.def.kind
			local timed = kind == "ready" or (kind == "missing" and other.s.needReady == true)
			if timed and not ns.inverted(other) and not (kind == "ready" and other.s.ignoreCooldown)
				and spellReady(other) == false and conditionMet(other)
				and (kind ~= "missing" or ns.missingCanLead(other)) then return other end
		end
	end
	return nil
end

-- Die Deckkraft für den nachrangigen Alarm: "dim", sobald dem vorderen höchstens seine Vorlaufzeit
-- fehlt, sonst 1. Geht nichts davon, bleibt es bei 1.
function ns.behindLeadAlpha(leader, dim)
	local lead = leader.s.lead or 0
	local id = readySpell(leader)
	local getDuration = C_Spell and C_Spell.GetSpellCooldownDuration
	if not (lead > 0 and id and getDuration and C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType) then return 1 end
	local key = lead .. ":" .. dim
	if leader.behindCurve == nil or leader.behindCurveAt ~= key then
		local ok, curve = pcall(function()
			local created = C_CurveUtil.CreateCurve()
			created:SetType(Enum.LuaCurveType.Step)
			created:AddPoint(0, dim)
			created:AddPoint(lead, 1)
			return created
		end)
		leader.behindCurve = ok and curve or false
		leader.behindCurveAt = key
	end
	if not leader.behindCurve then return 1 end
	local ok, duration = pcall(getDuration, id)
	if not ok or duration == nil then return 1 end
	local evaluated, alpha = pcall(function() return duration:EvaluateRemainingDuration(leader.behindCurve, 1) end)
	if not evaluated or alpha == nil then return 1 end
	return alpha
end

-- Stellt diese Deckkraft nach: laufend, solange ein Alarm weiter vorn abklingt ("alert.behindLeader").
function ns.applyBehindLead(alert)
	local current = alert.current
	if not current then return end
	local leader = alert.behindLeader
	if not leader and current.behindLeadOff then return end -- steht schon auf voll sichtbar
	current.behindLeadOff = leader == nil
	local alpha = 1
	if leader then alpha = ns.behindLeadAlpha(leader, math.max(0, math.min(0.8, tonumber(db and db.behindAlpha) or 0))) end
	for _, visual in ipairs(ns.allVisuals(current)) do
		local wrap = visual.reachWrap and visual.reachWrap.behindWrap
		if wrap then pcall(wrap.SetAlpha, wrap, alpha) end
	end
end

-- Gegenstück zur Lebens-Schwelle des Vorrang-Alarms: sichtbar nur, wenn das
-- Ziel unter der Schwelle liegt.
local function applyLowGate(alert)
	local current = alert.current
	local low = current and current.gated and current.gated.low
	if not low or #low == 0 then return end
	local threshold = current.partner.s.minHealth
	if alert.lowCurve == nil or alert.lowCurveAt ~= threshold then
		local ok, curve = pcall(function()
			local created = C_CurveUtil.CreateCurve()
			created:SetType(Enum.LuaCurveType.Step)
			created:AddPoint(0, 1)
			created:AddPoint(threshold / 100, 0)
			return created
		end)
		alert.lowCurve = ok and curve or false
		alert.lowCurveAt = threshold
	end
	local alpha = 0 -- ohne Kurve bleibt diese Kopie unsichtbar
	-- Gilt die Schwelle des anderen Alarms bei einem Boss nicht ("bossAlways"),
	-- warnt er dort selbst, und diese Kopie bleibt ebenfalls unsichtbar.
	local lifted = current.partner.s.bossAlways and targetIsBoss()
	if not lifted and alert.lowCurve and UnitHealthPercent then
		local ok, value = pcall(UnitHealthPercent, "target", false, alert.lowCurve)
		if ok and value ~= nil then alpha = value end
	end
	for _, visual in ipairs(low) do pcall(visual.SetAlpha, visual, alpha) end
end

-- Ist das Ziel ein Spieler? Verrät das Spiel es nicht, gilt "ifUnknown" (ohne
-- Angabe "ja"). Jede Bedingung fragt so, dass die Anzeige im Zweifel erscheint.
local function targetIsPlayer(ifUnknown)
	if ifUnknown == nil then ifUnknown = true end
	if type(UnitIsPlayer) ~= "function" then return ifUnknown end
	local ok, result = pcall(UnitIsPlayer, "target")
	if not ok then return ifUnknown end
	return plain(result, ifUnknown) and true or false
end

-- Reicht das Mana für das Feuertotem, das zur Feuernova gehört? Geprüft wird das höchste gelernte Totem des
-- glühenden Magmas (das hält der Verstärker in der Sim immer oben), sonst das Totem der Verbrennung.
-- true oder false; nil, wenn keines gelernt ist oder das Spiel es nicht verrät.
ns.FIRE_TOTEM_IDS = { 10587, 10586, 10585, 8190, 10438, 10437, 6365, 6364, 6363, 3599 }
function ns.fireTotemAffordable()
	local check = (C_Spell and C_Spell.IsSpellUsable) or IsUsableSpell
	if not check then return nil end
	for _, id in ipairs(ns.FIRE_TOTEM_IDS) do
		if ns.learnedSpellID(id) then
			local ok, usable, noMana = pcall(check, id)
			if not ok or isSecret(usable) or usable == nil then return nil end
			if usable == true then return true end
			if not isSecret(noMana) and noMana == true then return false end
			return nil
		end
	end
	return nil
end

function ns.othersAvailable(alert)
	local list = alert.s.whileCooling
	if type(list) ~= "string" or list == "" then return false end
	for key in list:gmatch("[^,%s]+") do
		local other = alerts[key]
		if other and other ~= alert and spellReady(other) == true then
			local usable = spellUsable(other)
			if usable == true or (usable == nil and not other.def.strictUsable) then return true, other end
		end
	end
	return false
end

function ns.othersCooling(alert)
	local list = alert.s.whileReady
	if type(list) ~= "string" or list == "" then return false end
	for key in list:gmatch("[^,%s]+") do
		local other = alerts[key]
		if other and other ~= alert and spellReady(other) == false then return true, other end
	end
	return false
end

-- Missing totem and ready spell are two different states of the same alert.
function ns.novaHint(alert)
	return alert.key == "firenova" and alert.current and alert.current.hints ~= nil
		and ns.Totems and ns.Totems.IsActive(1) == false
end

function conditionMet(alert)
	if ns.Studio and not ns.Studio.Allowed(alert) then return false end
	local combat = inCombat()
	if alert.s.combatOnly and not combat then return false end
	if not spellKnown(alert) then return false end
	-- Manatrank und Rune: nur, wenn einer in der Tasche liegt
	if alert.def.items and not ns.readyItem(alert) then return false end
	-- Manche Alarme gelten erst ab einer Stufe (das erste Totem eines Elements).
	if alert.def.minLevel and type(UnitLevel) == "function" then
		local level = UnitLevel("player")
		if type(level) == "number" and not isSecret(level) and level < alert.def.minLevel then return false end
	end
	-- Feuertotem-Hinweis: Ohne Feuertotem ist die Feuernova nicht wirkbar. Genau dann soll das Totem-Bild erscheinen.
	local hintTotem = alert.current ~= nil and alert.current.hints ~= nil and ns.Totems ~= nil and ns.Totems.IsActive(1) == false
	-- Umgekehrte Anzeige: Was nur sagt, ob sich der Zauber gerade wirken lässt oder lohnt, gilt nicht.
	local inverted = ns.inverted(alert)
	if alert.s.needUsable and not inverted and not (hintTotem and alert.key == "firenova") then
		local usable = spellUsable(alert, hintTotem)
		if usable == false or (alert.def.strictUsable and not hintTotem and usable == nil) then return false end
	end
	-- The combined reminder is explicitly enabled. The standalone reminder
	-- also works before the first cast if the spellbook confirms a fire totem.
	local fireAlert = alert.def.kind == "totem" and alert.def.element == 1
	if (alert.s.needFireTotem or fireAlert) and db and not db.fireTotemUsed and ns.Totems and ns.Totems.IsActive(1) == true then db.fireTotemUsed = true end
	if hintTotem or fireAlert then
		local affordable = ns.fireTotemAffordable()
		if not hintTotem and not (db and db.fireTotemUsed) and affordable == nil then return false end
		if alert.s.needUsable and affordable == false then return false end
	end
	if not ns.specAllows(alert) then return false end
	-- Die Aggro-Bedingung gilt nur im Kampf. Außerhalb darf der Alarm ans Nachbuffen erinnern.
	if alert.s.needAggro and combat and hasAggro() == false then return false end
	local ready = alert.def.kind == "ready" and not inverted
	if ready and (ns.othersAvailable(alert) or ns.othersCooling(alert)) then return false end
	if alert.def.unit == "target" or (ready and alert.s.needTarget) then
		if not plain(UnitExists("target"), true) then return false end
		if plain(UnitIsDeadOrGhost("target"), false) then return false end
		if not plain(UnitCanAttack("player", "target"), true) then return false end
	end
	-- Nur gegen Spieler: für Zauber, die sich nur im PvP lohnen (Frostschock als Bremse)
	if alert.s.needPlayer and not targetIsPlayer() then return false end
	-- Eigenes Leben höchstens X %, der Ort, nur gegen Bosse
	if not ns.ownHealthAllows(alert) then return false end
	if not ns.placeAllows(alert) then return false end
	if alert.s.needBoss and not targetIsBoss() then return false end
	-- Nicht gegen Spieler: für Zauber, die sich im PvP nicht lohnen (Flammenschock)
	if alert.s.noPlayer and targetIsPlayer(false) then return false end
	if ready and alert.s.needRange and not (hintTotem and alert.key == "firenova") and spellInRange(alert) == false then return false end
	-- Angriffsreichweite: ohne Ziel oder außer Reichweite des weitesten Schadenszaubers unsichtbar
	if alert.s.needReach and ns.inReach() == false then return false end
	if ready and alert.s.needEnemies then
		local enemies = nearbyEnemies(alert.s.enemyRange)
		if enemies ~= nil and enemies < (alert.s.minEnemies or 3) then return false end
	end
	-- Totem-Alarme auf Wunsch nur mit einem Gegner im Umkreis: Wer auf Abstand kämpft, braucht etwa das Feuertotem
	-- für die Feuernova nicht. Gezählt werden die Namensplaketten; daneben zählt das eigene Ziel, wenn es nah genug
	-- steht. Verrät das Spiel weder das eine noch das andere, gilt die Bedingung nicht.
	if alert.def.kind == "totem" and alert.s.needEnemies then
		local yards = RANGE_ITEMS[alert.s.enemyRange] and alert.s.enemyRange or 10
		-- Als Elementar genügt beim Feuertotem ein Gegner in 20 m: Gegen ein einzelnes Ziel stellt die Sim das Totem
		-- der Verbrennung, und das reicht so weit.
		if alert.def.element == 1 and yards < 20 and ns.currentSpec() == "elemental" then yards = 20 end
		local enemies = nearbyEnemies(yards)
		if not (enemies ~= nil and enemies >= 1) then
			local near
			if plain(UnitExists("target"), false) and plain(UnitCanAttack("player", "target"), false) and not plain(UnitIsDeadOrGhost("target"), false) then
				near = unitWithin("target", yards)
			end
			if near == false or (near == nil and enemies ~= nil) then return false end
		end
	end
	-- Höchstens auf so vielen Zielen zugleich: Tragen schon so viele andere Gegner den Debuff, fragt der Fehlt-Alarm nicht.
	if alert.def.kind == "missing" and alert.def.unit == "target" and not inverted and ns.targetsFull(alert, true) then return false end
	-- Als Elementar erst ab so vielen Gegnern: In dessen Liste der Sim steht die Feuernova nur gegen mehrere Ziele.
	if ready and (alert.s.eleEnemies or 0) > 0 and ns.currentSpec() == "elemental" then
		local enemies = nearbyEnemies(alert.s.enemyRange)
		if enemies ~= nil and enemies < alert.s.eleEnemies then return false end
	end
	-- Pause nach einem anderen Zauber (Kettenblitz während der Blitzbeherrschung)
	if ready and not inverted and ns.pausedNow(alert) then return false end
	-- "Ziel wechseln": nur solange ein anderer Gegner im Umkreis den Debuff nicht trägt
	if ready and alert.def.spreadOf and not ns.spreadWanted(alert) then return false end
	-- Ist das Ziel ein Boss: erst ab so vielen Gegnern im Umkreis. Verrät das Spiel die Zahl nicht, gilt das nicht.
	if ready and (alert.s.bossEnemies or 0) > 0 and targetIsBoss() then
		local enemies = nearbyEnemies(alert.s.enemyRange)
		if enemies ~= nil and enemies < alert.s.bossEnemies then return false end
	end
	-- Mit dem Feuertotem-Hinweis verschwindet der Alarm ohne Totem nicht, er zeigt das Totem-Bild.
	if ready and alert.s.needFireTotem and not (alert.current and alert.current.hints) and ns.Totems and ns.Totems.IsActive(1) == false then return false end
	-- Außer Totem-Reichweite: nur solange ein eigenes Totem steht, das einen Buff gibt
	if alert.def.needBuffTotem and not (ns.Totems and ns.Totems.BuffTotemStanding and ns.Totems.BuffTotemStanding()) then return false end
	-- Ohne Auskunft des Spiels bliebe der Alarm dauernd stehen, deshalb zählt nur ein klares Ja.
	if ready and alert.s.needCasting and targetCasting() ~= true then return false end
	if alert.def.unit ~= "target" then
		if plain(UnitIsDeadOrGhost("player"), false) then return false end
		-- Außerhalb des Kampfes nicht in Städten, auf dem Reittier oder im Flug nerven
		if not combat then
			if IsResting and plain(IsResting(), false) then return false end
			if IsMounted and plain(IsMounted(), false) then return false end
			if UnitOnTaxi and plain(UnitOnTaxi("player"), false) then return false end
		end
	end
	return true
end

-- Alarme, die das Addon selbst ein- und ausschaltet: Nur bei ihnen kennt es den
-- Moment des Erscheinens und kann die Anzeige nach einer Zeit beenden.
ns.conditionMet = function(alert) return conditionMet(alert) end
ns.SHOW_FOR_KINDS = { ready = true, weapon = true, totem = true }

local function updateAlert(alert)
	local visuals = alert.current and alert.current.visuals
	if visuals and #visuals > 0 then
		local kind = alert.def.kind
		-- Hängt die Anzeige an einer Abklingzeit? Immer bei "Zauber bereit",
		-- bei Fehlt-Alarmen auf Wunsch (Flammenschock während der Schock-Abklingzeit).
		local inverted = ns.inverted(alert)
		local timed = kind == "ready" or (kind == "missing" and alert.s.needReady == true and not inverted)
		local ready
		if timed then ready = spellReady(alert) end
		-- Mit Vorlaufzeit bleibt die Grafik auch während der Abklingzeit
		-- "eingeblendet"; sichtbar macht sie dann erst die Deckkraft.
		local placeFire = not inverted and ns.novaHint(alert)
		local cooling = timed and not placeFire and ready == false and (alert.s.lead or 0) > 0 and not inverted
		local met = conditionMet(alert)
		-- Was außer den Bedingungen gelten muss: Waffe unverzaubert, Zauber bereit oder in der Vorlaufzeit.
		local own = kind ~= "weapon" or (alert.weaponMissing == true and not ns.weaponCovered(alert))
		-- Totem-Alarm: kein Totem dieses Elements steht; verrät das Spiel es nicht, bleibt er still
		if kind == "totem" then own = ns.Totems ~= nil and ns.Totems.IsActive(alert.def.element) == false end
		if kind == "ready" and inverted then
			-- umgekehrt: nur solange der Zauber wirklich abklingt (verrät das Spiel es nicht, bleibt er still)
			own = own and ready == false
		elseif kind == "ready" then
			own = own and (placeFire or ready == true or cooling)
		elseif timed then
			-- Verrät das Spiel die Abklingzeit nicht, warnt der Alarm wie bisher.
			own = own and (ready ~= false or cooling)
		end
		-- "Ziel wechseln" ohne Kennung des Ziels: nur die Kopie am Debuff des Ziels (ns.spreadWanted)
		local unsure = met and alert.def.spreadOf ~= nil and select(3, ns.spreadWanted(alert)) == true
		if db.rotationCount > 0 and met and own and not cooling and not placeFire and not unsure and (kind == "ready" or kind == "missing") then
			alert.rotationReady = true
		end
		local show = met and own
		-- Vorrang beim Unterbrechen: Dann gilt für diesen Alarm keine Rangfolge,
		-- außer hinter einem Alarm, der selbst auf den Zauber des Ziels wartet
		-- (dem eigenen Unterbrechen-Alarm, falls er eingeschaltet ist).
		local first = show and ns.castPriority(alert)
		-- Rangfolge: Zeigt ein wichtigerer Alarm gerade etwas, steht dieser zurück: blass
		-- ("behindAlpha", für alle Alarme gemeinsam) oder mit 0 ganz unsichtbar.
		local behindDim
		if show and not placeFire then
			local hidden, by, ahead = standsBehind(alert)
			if hidden and not (first and not (by and by.s.needCasting)) then
				local dim = tonumber(db and db.behindAlpha) or 0
				-- "Ziel wechseln" steht an derselben Stelle wie die Schocks. Blass dahinter hieße hier: zwei Bilder
				-- genau übereinander, und der Hinweis sähe durchsichtig aus. Die Schocks weichen deshalb ganz.
				if by and by.def.spreadOf then dim = 0 end
				-- je Alarm, der davor steht, einmal blasser: mit 50 % also 50, 25, 12 %
				if dim > 0 then behindDim = math.max(0.1, dim ^ math.max(1, ahead or 1)) else show = false end
				first = false
			end
		end
		if alert.behindFactor ~= behindDim then
			alert.behindFactor = behindDim
			pcall(ns.applyReach, alert)
		end
		-- Ist ein Alarm weiter vorn gleich bereit, verblasst dieser schon in dessen Vorlaufzeit.
		alert.behindLeader = show and not placeFire and not first and ns.leaderInLead(alert) or nil
		ns.applyBehindLead(alert)
		-- Anzeigedauer: Die Grafik steht höchstens so viele Sekunden. Sie kommt erst
		-- wieder, wenn ihr Anlass zwischendurch weg war (der Zauber gewirkt wurde und
		-- erneut bereit ist). Das geht bei den Alarmen, die das Addon selbst schaltet.
		local limit = ns.SHOW_FOR_KINDS[kind] and (tonumber(alert.s.showFor) or 0) or 0
		-- 2.82.1: Hält die Mana-Schwelle die Grafik unsichtbar, läuft die Anzeigedauer nicht: Sie beginnt, sobald das
		-- Mana unter der Schwelle liegt (Manatrank, Rune: zehn Sekunden, dann ausblenden). Verrät das Spiel das Mana
		-- nicht, kennt das Addon diesen Moment nicht; bei Trank und Rune bleibt die Grafik dann stehen.
		local unseen = false
		if limit > 0 and show and ((alert.s.maxMana or 0) > 0 or (alert.s.minMana or 0) > 0) then
			local passes = ns.manaPasses(alert)
			unseen = passes == false or (passes == nil and alert.def.items ~= nil)
		end
		if limit > 0 and show and not unseen and not behindDim and (kind ~= "ready" or ready == true or inverted) then
			local now = GetTime and GetTime() or 0
			if not alert.shownAt then
				alert.shownAt = now
				if C_Timer and C_Timer.After then
					C_Timer.After(limit + 0.05, function()
						if alert.shownAt == now and alert.current then ns.updateConditions() end
					end)
				end
			end
			if now - alert.shownAt >= limit then
				show = false
				first = false
			end
		else
			alert.shownAt = nil
		end
		-- Vorrang: Will der andere Alarm etwas zeigen, bleibt nur die Kopie, die
		-- an dessen Aura hängt.
		local wants = false
		if kind == "ready" and show and not first then
			local partner = partnerOf(alert)
			wants = partner ~= nil and partnerWants(partner)
		end
		if alert.def.spreadOf then wants = show and unsure and alert.current.gated ~= nil end
		-- Die Kopien zum frühen Auffrischen erscheinen nur in den letzten Sekunden der Aura.
		local early = alert.current.early
		local due = early ~= nil and refreshDue(alert)
		-- Feuertotem-Hinweis: Fehlt das Feuertotem, erscheint statt der Grafik das Totem-Bild.
		local hints = alert.current.hints
		local hinting = hints ~= nil and show and not wants and ns.Totems ~= nil and ns.Totems.IsActive(1) == false
		alert.hinting = hinting or nil
		for _, visual in ipairs(visuals) do visual:SetShown(show and not wants and not hinting and (due or not (early and early[visual]))) end
		if alert.current.screenEdge then alert.current.screenEdge:SetShown(show and not wants and not hinting) end
		if hints then
			for _, hint in ipairs(hints) do hint:SetShown(hinting) end
		end
		local gated = alert.current.gated
		if gated then
			-- Soll der andere Alarm gerade früh auffrischen, steht dieser auch dann zurück.
			local partnerDue = wants and refreshDue(alert.current.partner)
			-- Liegt hier ein Hinweis "Ziel wechseln" an derselben Aura, gehört ihm der Ausschnitt "Aura ist da".
			local taken = show and wants and not alert.def.spreadOf and ns.spreadUnsureAt(alert)
			if taken and taken.current.partner ~= alert.current.partner then taken = nil end
			for _, visual in ipairs(gated.present) do visual:SetShown(show and wants and not partnerDue and not taken) end
			for _, visual in ipairs(gated.low) do visual:SetShown(show and wants) end
			if show and wants then applyLowGate(alert) end
		end
		if kind == "ready" then
			-- Sound in dem Moment, in dem der Zauber wirklich bereit ist
			local isReady = met and not placeFire and ready == true and not unsure
			local now = GetTime and GetTime() or 0
			if alert.current.resetFX then ns.Proc.storm(alert,ready,now) end
			if isReady and alert.readyShown == false and alert.s.sound == "added" and now - (alert.readySoundAt or 0) > 1 then
				alert.readySoundAt = now
				playAlertSound(alert)
			end
			alert.readyShown = isReady
		end
		if show then applyHealthGate(alert) end
		ns.applyFade(alert, met, own)
		-- Auch beim Nachblenden entscheidet die Vorlaufzeit, ob die Grafik zu sehen ist.
		local leading = (show or alert.fade ~= nil) and cooling
		setLeadAlpha(alert, leading)
		alert.cooling = leading
		if leading or alert.behindLeader then
			if not state.leadActive[alert] then
				state.leadActive[alert] = true
				state.leadDriver:Show()
			end
		else
			state.leadActive[alert] = nil
		end
		-- Die Restzeit folgt derselben Bedingung wie die Grafik.
		local timers = alert.current.timers
		if timers and alert.current.timersShown ~= show then
			alert.current.timersShown = show
			pcall(timers.SetEnabled, timers, show)
			pcall(show and timers.Show or timers.Hide, timers)
		end
		if alert.current.cooldowns then ns.updateCooldownTimers(alert, show and not placeFire) end
	end
end

-- Momentaufnahme der Rotation. Nur die im laufenden Durchgang geprüften Alarme
-- verwenden. Der nächste Treffer, Proc oder Ressourcenstand wird nicht erraten.
do
	-- Nur die Vorschlagsleiste. Die gespeicherten Alarmregeln bleiben unverändert.
	local plans, fallback = {}, {}
	local function plan(class, spec, keys)
		local order = {}
		for i, key in ipairs(keys) do
			order[key] = i
			fallback[key] = fallback[key] or i
		end
		plans[class] = plans[class] or {}
		plans[class][spec] = order
	end
	plan("SHAMAN", "elemental", { "sha_mastery", "flameshock", "sha_chainlightning", "firenova", "sha_lightningbolt" })
	plan("SHAMAN", "enhancement", { "flameshock", "stormstrike", "earthshock", "firenova" })
	plan("SHAMAN", "restoration", { "riptide", "flameshock", "earthshock", "firenova" })

	-- Die alten, automatisch erzeugten Vorgänger dürfen eine neue Rangfolge
	-- nicht umkehren. Manuelle Regeln und zusätzliche Bedingungen gehen vor.
	local function predecessors(alert, rank)
		local def, saved = alert.def, alert.s.behind or ""
		if rank ~= fallback and rank[alert.key] and def.behindHistory
			and not alert.s.manualBehind and saved == def.defaults.behind then
			return def.oldBehind or ""
		end
		return saved
	end

	local function inPlan(alert, rank, behind)
		local def, s = alert.def, alert.s
		return rank[alert.key] or def.custom or (behind ~= "" and (s.manualBehind or behind ~= def.defaults.behind))
			or (fallback[alert.key] and s.specs ~= def.defaults.specs)
	end

	-- Verschiedene Ränge desselben Zaubers belegen nur einen Platz.
	local function spellKey(alert, id)
		if alert.rotationID ~= id then
			alert.rotationID, alert.rotationKey = id, id
			if C_Spell and C_Spell.GetSpellName then
				local ok, name = pcall(C_Spell.GetSpellName, id)
				if ok and not isSecret(name) and type(name) == "string" and name ~= "" then alert.rotationKey = name end
			end
		end
		return alert.rotationKey
	end

	local function candidate(alert, rank)
		local s, def = alert.s, alert.def
		if not alert.rotationReady or not ns.alertEnabled(alert) or not classOK(alert) or ns.inverted(alert)
			or def.spreadOf or s.outOfRange or ns.displayExpired(alert) then return end
		local interrupt = s.needCasting or ns.castPriority(alert)
		local behind = predecessors(alert, rank)
		if not (interrupt or inPlan(alert, rank, behind)) then return end
		local low = def.unit == "target" and (s.minHealth or 0) or 0
		-- Nur offene Ergebnisse der gleichen Stufenkurven wie bei den Alarmgrafiken verwenden.
		if low > 0 and not (s.bossAlways and targetIsBoss()) then
			local curve = healthCurve(alert)
			if not curve then return end
			local ok, pass = pcall(UnitHealthPercent, "target", false, curve)
			if not ok or isSecret(pass) or pass ~= 1 then return end
		end
		local own = ns.ownHealthGate(alert)
		if isSecret(own) or (own ~= nil and own ~= 1) then return end
		local mana, restricted = ns.manaCurve(alert)
		if restricted then
			if not mana then return end
			local ok, pass = pcall(UnitPowerPercent, "player", 0, true, mana)
			if not ok or isSecret(pass) or pass ~= 1 then return end
		end
		if s.needFireTotem and (not ns.Totems or ns.Totems.IsActive(1) ~= true) then return end
		if def.kind == "missing" and not refreshDue(alert) then return end
		local id = readySpell(alert)
		if not id or spellReady(alert) ~= true or spellInRange(alert) == false then return end
		local partner = partnerOf(alert)
		if not interrupt and partner and partnerWants(partner) then
			if partner.def.kind ~= "missing" then return end
			local left = refreshRemaining(partner)
			if not left or left <= refreshSeconds(partner) then return end
		end
		local front = interrupt or ns.frontNow(alert)
		return { alert = alert, id = spellKey(alert, id), tier = interrupt and 1 or front and 2 or 3,
			order = rank[alert.key] or 100, behind = not front and behind or "" }
	end

	-- Je Platz den ersten Kandidaten ohne ausstehenden Vorgänger nehmen.
	-- Bei zyklischen Benutzerregeln entscheidet die stabile Grundreihenfolge.
	local function nextAction(pending, chosen)
		local best, fallback
		for _, item in ipairs(pending) do
			if not chosen[item.id] then
				fallback = fallback or item
				local blocked = false
				for key in item.behind:gmatch("[^,%s]+") do
					local other = pending[key]
					if other and other.id ~= item.id and not chosen[other.id] then blocked = true; break end
				end
				if not blocked and (not best or item.tier < best.tier or
					(item.tier == best.tier and item.order < best.order)) then best = item end
			end
		end
		return best or fallback
	end

	local function makeStrip()
		local strip = CreateFrame("Frame", nil, UIParent)
		strip:SetSize(1, 1)
		strip.sample = strip:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		strip.sample:SetPoint("BOTTOM", strip, "CENTER", 0, 27)
		strip.sample:SetText(L["Test"])
		strip:Hide()
		for i = 1, 3 do
			local slot = CreateFrame("Frame", nil, strip)
			local size = i == 1 and 44 or 34
			slot:SetSize(size, size)
			local edge = slot:CreateTexture(nil, "BACKGROUND")
			edge:SetAllPoints(slot)
			if i == 1 then edge:SetColorTexture(1, 0.74, 0.22, 1)
			else edge:SetColorTexture(0.12, 0.12, 0.14, 1) end
			local icon = slot:CreateTexture(nil, "ARTWORK")
			icon:SetPoint("TOPLEFT", slot, "TOPLEFT", 2, -2)
			icon:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 2)
			icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
			local key = slot:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
			key:SetPoint("TOP", slot, "BOTTOM", 0, -2)
			slot.icon, slot.key = icon, key
			strip[i] = slot
		end
		return strip
	end

	-- Im Test entfallen nur die momentanen Kampfbedingungen. Für fremde
	-- Klassen gibt es weder ein lesbares Zauberbuch noch einen aktiven Baum.
	local function sampleCandidate(alert, rank, class)
		local def, s = alert.def, alert.s
		if def.class ~= class and not (def.custom and not def.class and class == state.class) then return end
		if not s.enabled or ns.inverted(alert) or def.spreadOf or s.outOfRange
			or (def.kind ~= "ready" and def.kind ~= "missing") then return end
		local behind = predecessors(alert, rank)
		if not inPlan(alert, rank, behind) then return end
		local id = alert.key
		if class == state.class then
			if not ns.specAllows(alert) or not spellKnown(alert) then return end
			local spell = readySpell(alert)
			if not spell then return end
			id = spellKey(alert, spell)
		end
		return { alert = alert, id = id, tier = 3, order = rank[alert.key] or 100, behind = behind }
	end

	local function rotationPicks(count, sample)
		local class = state.class
		local spec = class == state.class and ns.currentSpec()
		local rank = plans[class] and plans[class][spec] or fallback
		local pending, chosen, picks = {}, {}, {}
		for _, alert in ipairs(alerts) do
			local item
			if sample then item = sampleCandidate(alert, rank, class)
			else item = candidate(alert, rank) end
			if item then
				pending[#pending + 1] = item
				pending[alert.key] = item
			end
		end
		for i = 1, count do
			local item = nextAction(pending, chosen)
			if not item then break end
			picks[i], chosen[item.id] = item.alert, true
		end
		return picks
	end

	function ns.testRotation()
		if inCombat() or not C_Timer or not C_Timer.After then return end
		local token = {}
		state.rotationTest = token
		ns.refreshRotation()
		if not ns.rotationStrip or not ns.rotationStrip:IsShown() then
			state.rotationTest = nil
			msg(L["No matching alerts"])
			return
		end
		C_Timer.After(5, function()
			if state.rotationTest == token then
				state.rotationTest = nil
				ns.refreshRotation()
			end
		end)
	end

	function ns.refreshRotation()
		local count = db.rotationCount or 0
		local strip = ns.rotationStrip
		local combat = inCombat()
		if combat then state.rotationTest = nil end
		local sample = state.rotationTest ~= nil
		local picks
		if sample then
			picks = rotationPicks(count > 0 and count or 3, true)
		elseif count > 0 and combat and plain(UnitExists("target"), false)
			and plain(UnitCanAttack("player", "target"), false) and not plain(UnitIsDeadOrGhost("target"), true)
			and not plain(UnitIsDeadOrGhost("player"), true) then
			picks = rotationPicks(count, false)
		end
		if not picks or #picks == 0 then
			if strip then strip:Hide() end
			return
		end
		if not strip then strip = makeStrip(); ns.rotationStrip = strip end
		local strata = sample and "FULLSCREEN" or db.strata
		if strip.strata ~= strata then strip:SetFrameStrata(strata); strip.strata = strata end
		strip.sample:SetShown(sample)
		if strip.offset ~= db.rotationY or strip.xOffset ~= db.rotationX or strip.scalePercent ~= db.rotationScale then
			local scale = db.rotationScale / 100
			strip:ClearAllPoints()
			strip:SetScale(scale)
			strip:SetPoint("CENTER", UIParent, "CENTER", db.rotationX / scale, db.rotationY / scale)
			strip.offset, strip.xOffset, strip.scalePercent = db.rotationY, db.rotationX, db.rotationScale
		end
		for i = 1, 3 do
			local slot, alert = strip[i], picks[i]
			if alert then
				if strip.total ~= #picks then
					slot:ClearAllPoints()
					slot:SetPoint("CENTER", strip, "CENTER", (i - 1) * 40 - (#picks - 1) * 20 + (i > 1 and 5 or 0), 0)
				end
				local texture = resolveIcon(alert)
				if slot.texture ~= texture then slot.icon:SetTexture(texture); slot.texture = texture end
				local text = db.hotkeys and alert.hotkey or ""
				if slot.binding ~= text then slot.key:SetText(text); slot.binding = text end
			end
			slot.alert = alert
			slot:SetShown(alert ~= nil)
		end
		strip.total = #picks
		strip:Show()
	end
end

-- Jeder Alarm für sich: Ein Fehler bei einem darf die übrigen nicht anhalten.
-- Er wird einmal gemeldet und steht danach in /sha status und /sha debug.
local function updateConditions()
	if state.hotkeysDirty then
		state.hotkeysDirty = nil
		pcall(ns.refreshHotkeys)
	end
	updateWeaponState()
	local previous = state.readyCache
	state.readyCache = {}
	for _, alert in ipairs(alerts) do
		alert.rotationReady = nil
		local ok, err = true
		if alert.current then
			ok, err = pcall(updateAlert, alert)
			pcall(ns.applyReach, alert)
		end
		if not ok and alert.runError == nil then
			alert.runError = tostring(err)
			msg(L["Error in \"%s\". Please record /sha debug. Reason: %s"], alert.def.title, alert.runError:sub(1, 200))
		end
	end
	if db.rotationCount > 0 or state.rotationTest or (ns.rotationStrip and ns.rotationStrip:IsShown()) then
		local ok, err = pcall(ns.refreshRotation)
		if not ok then
			if ns.rotationStrip then ns.rotationStrip:Hide() end
			if not state.rotationError then
				state.rotationError = tostring(err)
				msg(L["Error in \"%s\". Please record /sha debug. Reason: %s"], L["Rotation"], state.rotationError:sub(1, 200))
			end
		end
	end
	state.readyCache = previous
	-- Erst wenn feststeht, was gerade zu sehen ist: Verdeckte Grafiken werden blasser.
	if ns.updateOverlap then pcall(ns.updateOverlap) end
end

-- Deckkraft der Alarme, die in der Rangfolge gerade zurückstehen (0 bis 0.8; 0 blendet sie ganz aus)
function ns.setBehindAlpha(value)
	value = tonumber(value) or 0
	db.behindAlpha = math.max(0, math.min(0.8, value))
	updateConditions()
end

-- Gemeinsame Lage: Ein Alarm kann Lage und Größe mit einem anderen teilen
-- ("placeLike" nennt dessen Schlüssel). So stehen alle Schocks an derselben
-- Stelle und es wechselt nur das Bild. Die Werte liegen bei jedem Alarm
-- gespeichert; wird einer geändert, übernehmen ihn die übrigen der Gruppe.
local PLACE_KEYS = { "layout", "count", "distance", "spread", "size", "x", "y", "copyOffsets" }

-- Der Alarm, dessen Lage dieser teilt, oder nil.
local function placeLeader(alert)
	local key = alert.s.placeLike
	if type(key) ~= "string" or key == "" or key == alert.key then return nil end
	local leader = alerts[key]
	-- Ketten gibt es nicht: Wer selbst einem anderen folgt, gibt keine Lage vor.
	if not leader or (leader.s.placeLike or "") ~= "" then return nil end
	return leader
end

-- Alle Alarme, die ihre Lage mit diesem teilen (ohne ihn selbst), und der
-- Alarm, der die Gruppe anführt. Steht der Alarm für sich: leere Liste, nil.
local function placeMates(alert)
	local leader = placeLeader(alert)
	local mates = {}
	if not leader then
		for _, other in ipairs(alerts) do
			if other ~= alert and placeLeader(other) == alert then leader = alert end
		end
		if not leader then return mates, nil end
	end
	for _, other in ipairs(alerts) do
		if other ~= alert and (other == leader or placeLeader(other) == leader) then mates[#mates + 1] = other end
	end
	return mates, leader
end

-- Der Stand, auf den sich die Gruppe geeinigt hat. Beim ersten Mal zählt der
-- Alarm, der sie anführt.
local function sharedPlacement(leader)
	state.placement = state.placement or {}
	local shared = state.placement[leader.key]
	if not shared then
		shared = {}
		for _, key in ipairs(PLACE_KEYS) do shared[key] = leader.s[key] end
		state.placement[leader.key] = shared
	end
	return shared
end

-- Übernimmt die Lage der Gruppe, etwa beim Laden oder wenn ein Alarm dazukommt.
local function joinPlacement(alert)
	local leader = placeLeader(alert)
	if not leader then return false end
	local shared = sharedPlacement(leader)
	for _, key in ipairs(PLACE_KEYS) do alert.s[key] = shared[key] end
	return true
end

-- Vor jedem Aufbau: Weicht dieser Alarm vom Stand der Gruppe ab, wurde er
-- gerade geändert. Dann gilt sein Wert für alle, und die übrigen bauen neu.
local function sharePlacement(alert)
	local mates, leader = placeMates(alert)
	if not leader then return end
	local shared = sharedPlacement(leader)
	local differs = false
	for _, key in ipairs(PLACE_KEYS) do
		if alert.s[key] ~= shared[key] then
			shared[key] = alert.s[key]
			differs = true
		end
	end
	if not differs then return end
	for _, other in ipairs(mates) do
		for _, key in ipairs(PLACE_KEYS) do other.s[key] = shared[key] end
	end
	for _, other in ipairs(mates) do
		other.buildToken = (other.buildToken or 0) + 1 -- ein noch wartender Aufbau wäre doppelt
		other.buildScheduled = false
		Build(other)
	end
end

-- Alarme, die hinter diesem zurückstehen, hängen an dessen Aura-Filter und
-- Lebens-Schwelle und müssen deshalb mit ihm neu aufgebaut werden.
local function rebuildDependents(alert)
	if state.rebuildingDependents then return end
	state.rebuildingDependents = true
	for _, other in ipairs(alerts) do
		if other ~= alert and other.def.kind == "ready" and (other.s.yieldTo == alert.key or other.def.spreadOf == alert.key) and other.s.enabled then Build(other) end
	end
	state.rebuildingDependents = false
end

-- Ebenen: Die Alarme stehen in einer Reihenfolge, der erste liegt ganz vorne.
-- s.layer ist der Rang von hinten (1 = ganz hinten). Nur die aufgebauten Alarme
-- bekommen Frame-Level, lückenlos ab 1: Der hinterste liegt so tief wie vor den
-- Ebenen, Einheitenfenster und andere Leisten bleiben davor. Die Schicht
-- (db.strata) legt alle Alarme zusammen vor oder hinter andere Teile der Oberfläche.
local LAYER_STEP = 4
ns.STRATA_ORDER = { "BACKGROUND", "LOW", "MEDIUM", "HIGH" }
ns.STRATA_NAMES = {
	BACKGROUND = L["Background (behind almost everything)"], LOW = L["Low"],
	MEDIUM = L["Medium (standard)"], HIGH = L["High (in front of most)"],
}

local function strataOf()
	local strata = db and db.strata
	return ns.STRATA_NAMES[strata] and strata or "MEDIUM"
end

-- level fehlt: wie bei allen gerade aufgebauten Alarmen ausgerechnet
local function layerLevel(alert)
	local rank = 0
	local order = ns.layerOrder()
	for index = #order, 1, -1 do
		local other = order[index]
		if other.current or other == alert then rank = rank + 1 end
		if other == alert then break end
	end
	return 1 + (math.max(1, rank) - 1) * LAYER_STEP
end
ns.layerLevel = layerLevel

local function applyLayer(alert, level)
	local current = alert.current
	if not current then return end
	level = level or layerLevel(alert)
	local strata, seen = strataOf(), {}
	local function visit(value, depth)
		if type(value) ~= "table" or seen[value] then return end
		seen[value] = true
		if value.SetFrameLevel and value.GetParent then
			local ok, parent = pcall(value.GetParent, value)
			if ok and parent == UIParent then
				if value.SetFrameStrata then pcall(value.SetFrameStrata, value, strata) end
				pcall(value.SetFrameLevel, value, level)
			end
			return
		end
		if depth < 2 then
			for _, inner in pairs(value) do visit(inner, depth + 1) end
		end
	end
	for key, value in pairs(current) do
		if key ~= "partner" then visit(value, 0) end
	end
end
ns.applyLayer = applyLayer

-- Alle aufgebauten Alarme neu schichten (nur außerhalb des Kampfes)
local function applyLayers()
	local order, level = ns.layerOrder(), 1
	for index = #order, 1, -1 do
		local alert = order[index]
		if alert.current then
			applyLayer(alert, level)
			level = level + LAYER_STEP
		end
	end
end
ns.applyLayers = applyLayers

-- Die Alarme von vorne nach hinten. Gleiche Ränge (neue Alarme, alte Werte)
-- stehen in der Reihenfolge der Liste links.
-------------------------------------------------------------------------------
-- Überlagerung: Liegen mehrere Grafiken an derselben Stelle, wird die hintere
-- blasser, je mehr Grafiken vor ihr liegen. So bleibt die vordere lesbar und
-- man sieht trotzdem, dass dahinter noch etwas ansteht. Vorne und hinten gibt
-- die Reihenfolge der Ebenen vor.
-- Als "davor" zählt nur, was das Addon selbst ein- und ausblendet (Zauber
-- bereit, Waffe). Ob die Grafik eines Buffs oder Debuffs gerade zu
-- sehen ist, entscheidet im Kampf das Spiel und verrät es nicht.
-------------------------------------------------------------------------------

local OVERLAP_KINDS = { ready = true, weapon = true, totem = true }
local OVERLAP_FLOOR = 0.15 -- ganz verschwinden soll nichts
local OVERLAP_NEAR = 0.6 -- Mitten näher als dieser Anteil der beiden Halbmesser: überdeckt

-- Die Kreise, die ein Alarm auf dem Bildschirm belegt: { x, y, Halbmesser }.
-- Resolve each geometry once per overlap pass. Editor offsets are mutable,
-- so compare coordinates and size rather than the identity of their table.
local function overlapCircles(alert, pass)
	if pass and pass[alert] then return pass[alert] end
	local s = ns.visualSettings(alert)
	local circles = alert.overlapCircles
	local offsets = s.copyOffsets and ns.validOffsets(s.copyOffsets) and s.copyOffsets or nil
	local same = circles and circles.layout == s.layout and circles.count == s.count
		and circles.distance == s.distance and circles.spread == s.spread
		and circles.size == s.size and circles.x == s.x and circles.y == s.y
	if same and (offsets or circles.custom) then
		for i,c in ipairs(circles) do
			local p = offsets and offsets[tostring(i)]
			if c.ox ~= (p and p.x) or c.oy ~= (p and p.y) or c.size ~= (p and p.size) then
				same = false
				break
			end
		end
	end
	if not same then
		circles = { layout=s.layout, count=s.count, distance=s.distance, spread=s.spread,
			size=s.size, x=s.x, y=s.y, custom=offsets~=nil }
		for i,spot in ipairs(computeSpots(s)) do
			local p = offsets and offsets[tostring(i)]
			circles[i] = { (s.x or 0)+spot.x, (s.y or 0)+spot.y, (spot.size or s.size or 0)/2,
				ox=p and p.x, oy=p and p.y, size=p and p.size }
		end
		alert.overlapCircles = circles
	end
	if pass then pass[alert] = circles end
	return circles
end

function ns.alertsOverlap(first, second, pass)
	local left, right = overlapCircles(first,pass), overlapCircles(second,pass)
	for _, a in ipairs(left) do
		for _, b in ipairs(right) do
			local dx, dy = a[1] - b[1], a[2] - b[2]
			local near = (a[3] + b[3]) * OVERLAP_NEAR
			if dx * dx + dy * dy < near * near then return true end
		end
	end
	return false
end

-- Zeigt der Alarm gerade sicher etwas? Nur bei den Arten, die das Addon selbst schaltet.
function ns.knownShowing(alert)
	if not OVERLAP_KINDS[alert.def.kind] or alert.cooling then return false end
	local current = alert.current
	if not (current and current.visuals) or current.wrapAlpha == 0 then return false end
	-- Mit einer Mana-Schwelle schaltet das Spiel die Deckkraft: Ob die Grafik zu sehen ist, weiß das Addon nicht.
	if alert.def.items and ((alert.s.maxMana or 0) > 0 or (alert.s.minMana or 0) > 0) then return false end
	-- Nur die Grafiken ohne Ausschnitt: Ob eine Kopie zu sehen ist, die an einer Aura des Ziels hängt, weiß
	-- das Addon nicht (2.81.3; vorher verblasste dahinter etwa der Hinweis "Ziel wechseln" ohne Grund).
	for _, visual in ipairs(current.visuals) do
		if visual:IsShown() then return true end
	end
	for _, hint in ipairs(current.hints or {}) do
		if hint:IsShown() then return true end
	end
	return false
end

function ns.updateOverlap()
	local strength = tonumber(db and db.overlapDim) or 0
	-- Ohne Abdunklung nur eventuell noch gesetzte Faktoren zurücknehmen.
	if strength <= 0 then
		for _, alert in ipairs(alerts) do
			if alert.overlapFactor then
				alert.overlapFactor = nil
				pcall(ns.applyReach, alert)
			end
		end
		return
	end
	-- Die Reihenfolge ändert sich viel seltener als Auren und Abklingzeiten.
	local order = state.overlapOrder
	if not order then
		order = ns.layerOrder()
		state.overlapOrder = order
	end
	local front, geometry = {}, {} -- was weiter vorne liegt und gerade sicher zu sehen ist
	for _, alert in ipairs(order) do
		local factor = 1
		if alert.current then
			if #front > 0 then
				local covered = 0
				for _, other in ipairs(front) do
					if ns.alertsOverlap(other, alert, geometry) then covered = covered + 1 end
				end
				if covered > 0 then factor = math.max(OVERLAP_FLOOR, (1 - strength) ^ covered) end
			end
			if ns.knownShowing(alert) then front[#front + 1] = alert end
		end
		if (alert.overlapFactor or 1) ~= factor then
			alert.overlapFactor = factor ~= 1 and factor or nil
			pcall(ns.applyReach, alert)
		end
	end
end

function ns.layerOrder()
	local listed, position = {}, {}
	for _, group in ipairs(ns.groupedAlerts and ns.groupedAlerts() or {}) do
		for _, alert in ipairs(group.alerts) do
			listed[#listed + 1] = alert
			position[alert] = #listed
		end
	end
	for _, alert in ipairs(alerts) do
		if not position[alert] then
			listed[#listed + 1] = alert
			position[alert] = #listed
		end
	end
	table.sort(listed, function(a, b)
		local la, lb = tonumber(a.s.layer) or 0, tonumber(b.s.layer) or 0
		if la ~= lb then return la > lb end
		return position[a] < position[b]
	end)
	return listed
end

-- Vergibt die Ränge lückenlos neu und hebt die Frames gleich an.
local function setLayerOrder(order)
	state.overlapOrder = nil
	for index, alert in ipairs(order) do alert.s.layer = #order - index + 1 end
	if not inCombat() then return applyLayers() end
	for _, alert in ipairs(order) do
		if alert.current then alert.pendingBuild = true end
	end
end
ns.setLayerOrder = setLayerOrder

-- Schiebt einen Alarm an einen Platz der Reihenfolge (1 = ganz vorne).
function ns.moveLayer(alert, position)
	local order = ns.layerOrder()
	for index, other in ipairs(order) do
		if other == alert then table.remove(order, index) break end
	end
	position = math.max(1, math.min(#order + 1, math.floor(position)))
	table.insert(order, position, alert)
	setLayerOrder(order)
end

function ns.layerPosition(alert)
	for index, other in ipairs(ns.layerOrder()) do
		if other == alert then return index end
	end
	return nil
end

-- Beim Login und beim vollständigen Profilwechsel kommt jeder Alarm einmal
-- an die Reihe. Ebenen und Bedingungen erst danach gemeinsam aktualisieren.
function ns.buildStackDisplay(alert)
	local ok, err = pcall(buildStacks, alert)
	if ok then return end
	-- A failed application bar must not leave a blank native container.
	-- The client can still draw the aura icon and count without exposing stacks.
	disableCurrent(alert)
	alert.initError = nil
	alert.stackBarError = tostring(err)
	buildStacks(alert, true)
end

function Build(alert, buildingAll)
	sharePlacement(alert)
	if inCombat() then
		alert.pendingBuild = true
		return false
	end
	alert.pendingBuild = false
	alert.stackRetried, alert.stackBarError = nil, nil
	disableCurrent(alert)
	alert.initError = nil
	alert.runError = nil
	if not ns.alertEnabled(alert) or not classOK(alert) then
		if not buildingAll then rebuildDependents(alert) end
		return true
	end
	local kind = alert.def.kind
	alert.readyShown = nil
	alert.cooling = false
	if not PLAIN_KINDS[kind] then
		-- Ohne bekannte Aura-ID würde der Filter jede Aura durchlassen.
		if next(alert.s.spellIDs) == nil and not alert.def.anyAura then
			alert.initError = L["no aura ID known yet"]
			return false
		end
		if not ensureContainerSupport(kind == "stacks") then return false end
	end

	local ok, err = pcall(kind == "ready" and buildReady or (kind == "weapon" or kind == "totem") and buildPlain or kind == "stacks" and ns.buildStackDisplay or buildPresence, alert)
	if not ok then
		alert.initError = tostring(err)
		disableCurrent(alert)
		return false
	end
	if alert.current and ns.visualSettings(alert).proc then
		local good,reason=pcall(ns.Proc.attach,alert,createLayoutFrame,spellFilter(alert),CONTAINER_TEMPLATE..","..HOST_TEMPLATE)
		if not good then alert.initError=tostring(reason) end
	end
	if not buildingAll then
		applyLayers()
		updateConditions()
		rebuildDependents(alert)
	end
	return true
end

-- Während eine Abklingzeit läuft, muss die Vorlauf-Deckkraft laufend neu
-- ausgewertet werden, sonst käme der Wechsel zu spät.
local leadDriver = CreateFrame("Frame")
state.leadDriver = leadDriver
leadDriver:Hide()
local leadElapsed = 0
leadDriver:SetScript("OnUpdate", function(_, elapsed)
	leadElapsed = leadElapsed + (elapsed or 0)
	if leadElapsed < 0.03 then return end
	leadElapsed = 0
	if not next(state.leadActive) then leadDriver:Hide() return end
	for alert in pairs(state.leadActive) do
		if alert.current and alerts[alert.key] == alert then
			if alert.cooling then setLeadAlpha(alert, true) end
			if alert.behindLeader then ns.applyBehindLead(alert) end
		else
			state.leadActive[alert] = nil
		end
	end
end)

-- Für Schieberegler: erst neu aufbauen, wenn kurz nichts mehr geändert wurde.
-- Jeder Aufbau legt neue Frames an, deshalb nicht bei jedem Zwischenwert.
local function scheduleBuild(alert)
	alert.buildToken = (alert.buildToken or 0) + 1
	alert.buildScheduled = true
	local token = alert.buildToken
	C_Timer.After(0.3, function()
		if token == alert.buildToken then
			alert.buildScheduled = false
			Build(alert)
		end
	end)
end

-- Sofort aufbauen und einen noch wartenden Aufbau verwerfen.
local function flushBuild(alert, buildingAll)
	alert.buildToken = (alert.buildToken or 0) + 1
	alert.buildScheduled = false
	return Build(alert, buildingAll)
end

-- Nur aufbauen, wo noch eine Änderung wartet.
local function flushScheduledBuilds()
	for _, alert in ipairs(alerts) do
		if alert.buildScheduled then flushBuild(alert) end
	end
end

-------------------------------------------------------------------------------
-- Ereignisse
-------------------------------------------------------------------------------

local function onAuraChanged()
	if not aurasRestricted() then learnSpellIDs() end
	for _, alert in ipairs(alerts) do
		if alert.def.kind == "stacks" then
			-- Native application bars already track stacks, including restricted combat values.
			alert.lastStacks = nil
			-- Notfall-Anzeige, falls der Client keinen AuraContainer hat.
			if not alert.current and (state.stackSlotsOK == false or alert.initError) and ns.alertEnabled(alert) and ns.Studio.Allowed(alert) and classOK(alert) and state.moving ~= alert and not alert.testing then
				local stacks = readStacks(alert)
				local settings = ns.visualSettings(alert)
				alert.lastStacks = stacks
				local preset=settings.display~="icon" and TEXTURES[settings.texture]
				local total=preset and preset.parts or (settings.perStack and #computeSpots(settings) or 1)
				local p=settings.proc
				local first=math.max(1,math.ceil(settings.threshold/total))
				if p and (p.ghost==1 or (p.mode or 1)>1) then first=1 end
				if p then first=math.max(first,math.min(settings.threshold,p.start or 1)) end
				local show = stacks ~= nil and stacks >= first
				if show then applyPreview(alert,stacks) end
				getPreview(alert):SetShown(show)
				alert.stackFallback = show
			elseif alert.stackFallback then
				alert.stackFallback = nil
				if state.moving ~= alert and not alert.testing then getPreview(alert):Hide() end
			end
		end
	end
end

-- Container, die am Ziel hängen, nach einem Zielwechsel neu einlesen.
local function onTargetChanged()
	state.bandAt, state.reachAt = nil, nil -- target may change within the same frame
	state.targetBoss, state.bossAt = nil, nil -- ob das neue Ziel ein Boss ist, wird neu gefragt
	for _, alert in ipairs(alerts) do
		-- Ohne Kennung des Ziels gilt die Uhr nur, bis das Ziel wechselt.
		if alert.castTarget == false then alert.castAt = nil end
		local current = alert.current
		if current and (current.unit or alert.def.unit) == "target" then
			for _, container in ipairs(current.containers) do
				pcall(container.SetUnit, container, "target")
				pcall(container.UpdateAllAuras, container)
			end
		end
	end
	updateConditions()
end

-- Version 2.2 hatte andere Voreinstellungen und nur selbst erzeugte Texturen.
-- Wer diese Werte nie geändert hat, bekommt die neuen samt gemalter Grafik.
local OLD_DEFAULTS = {
	maelstrom = { size = 80, x = 0, texture = "lightning_orb" },
	flameshock = { size = 96, x = 0, texture = "flame" },
	shield = { size = 96, x = -55, texture = "lightning_shield" },
	weapon = { size = 80, x = 55, texture = "aura19" },
}

local function migrateSettings(def, stored)
	local old = OLD_DEFAULTS[def.key]
	if type(stored) ~= "table" or stored.display ~= nil or stored.layout == nil or not old then return end
	if stored.size == old.size then stored.size = def.defaults.size end
	if stored.texture == old.texture then stored.texture = def.defaults.texture end
	if stored.x == old.x then stored.x = def.defaults.x end
	if stored.distance == 190 then stored.distance = def.defaults.distance end
	if stored.spread == 32 then stored.spread = def.defaults.spread end
end

-- Voreingestellte Grafiken, die später durch eine bessere ersetzt wurden. Wer
-- die alte nie geändert hat, bekommt einmalig die neue; die Kennzahl
-- "textureRevision" in den Voreinstellungen verhindert eine Wiederholung.
local REPLACED_TEXTURES = {
	maelstrom = { revision = 1, old = { art_chain_lightning = true } },
	flameshock = { revision = 3, old = { art_flame = true, art_fire_shock_comet = true, wow_flame_shock_bolt = true } },
	shield = { revision = 1, old = { art_lightning_shield = true } },
	weapon = { revision = 1, old = { art_windfury_weapon = true } },
	stormstrike = { revision = 2, old = { art_stormstrike = true, art_storm_strike_blade = true } },
	earthshock = { revision = 4, old = { art_earth_shock = true, art_earth_shock_crack = true, art_shock_zap = true, wow_earth_shock_strike = true } },
	firenova = { revision = 2, old = { wow_firenova_ring = true } },
	clearcast = { revision = 2, old = { art_clearcast_orb = true, wow_clearcast_orb = true } },
	flurry = { revision = 1, old = { art_flurry_slashes = true } },
	bloodfury = { revision = 1, old = { art_blood_fury_fist = true } },
	berserking = { revision = 1, old = { art_berserking_troll = true } },
}

local function upgradeSettings(def, stored)
	if type(stored) ~= "table" then return end
	-- Bis 2.46 galt beim Schild-Alarm jedes Schild. Seit 2.47 heißt er
	-- "Blitzschlagschild fehlt"; Wasserschild und Erdschild zählen dort nicht mehr.
	if def.key == "shield" and stored.shieldRevision == nil and type(stored.spellIDs) == "table" then
		for _, id in ipairs({ 408510, 52127, 974 }) do stored.spellIDs[id] = nil end
	end
	local replaced = REPLACED_TEXTURES[def.key]
	if replaced and (tonumber(stored.textureRevision) or 0) < replaced.revision then
		if replaced.old[stored.texture] then stored.texture = def.defaults.texture end
		stored.textureRevision = replaced.revision
	end
	-- Seit 2.24 gibt es nur noch die gemalten Grafiken. Wer eine der entfernten
	-- gewählt hatte, bekommt die Voreinstellung. Ein eigener Dateipfad bleibt.
	local texture = stored.texture
	if type(texture) == "string" and TEXTURES[texture] == nil and not texture:find("[\\/]") then
		stored.texture = def.defaults.texture
	end
	-- 2.39 legte "Unterbrechen" an die Stelle der Schocks. Seit 2.40 steht er
	-- wieder für sich, an seinem Platz über dem Charakter.
	if def.key == "interrupt" and stored.placeRevision == nil and stored.placeLike == "earthshock" then
		stored.placeLike = ""
		for _, key in ipairs(PLACE_KEYS) do stored[key] = def.defaults[key] end
	end
	-- Die Vorlaufzeit stand anfangs auf einer halben Sekunde; gewünscht ist eine ganze.
	if stored.leadRevision == nil and stored.lead == 0.5 then stored.lead = def.defaults.lead end
	-- Seit 2.78 folgt die Rangfolge den Prioritätslisten der Sim (ns.ROTATION_ORDER).
	-- Wer sie nie geändert hat, bekommt einmalig die neue.
	if def.defaults.orderRevision and (tonumber(stored.orderRevision) or 0) < def.defaults.orderRevision then
		local was = def.behindHistory and def.behindHistory[tonumber(stored.orderRevision) or 0] or ""
		if (stored.behind or "") == was then stored.behind = def.defaults.behind end
		stored.orderRevision = def.defaults.orderRevision
	end
	-- Seit 2.78.3 wie in der Sim: Feuernova auch auf ein Ziel, Manaflut auch als Elementar und ab 50 % Mana.
	if def.key == "firenova" and (tonumber(stored.simRevision) or 0) < 2 then
		-- wem 2.78.3 die Gegnerzahl abgeschaltet hat, der bekommt sie zurück (die Zahl selbst blieb gespeichert)
		if stored.simRevision == 1 and stored.needEnemies == false then stored.needEnemies = true end
		stored.simRevision = 2
	end
	-- 2.78.6 trennt das Feuertotem von der Feuernova, aber nur in neuen Einstellungen. Wer die Alarme schon
	-- gespeichert hat, behält den Hinweis in der Feuernova und "Feuertotem fehlt" an seinem eigenen Platz und auf
	-- seiner Ebene. Wer den Alarm schon eingeschaltet hatte, gilt als jemand, der Feuertotems stellt.
	-- 2.79.8: Kettenblitz pausiert als Elementar während der Blitzbeherrschung, außer gegen mehrere Gegner. Die zählt
	-- er im Umkreis von 20 Metern; wer den alten Umkreis nie für eine Gegnerzahl benutzt hat, bekommt den neuen.
	-- 2.82.1: Manatrank und Rune blenden nach zehn Sekunden wieder aus. Wer die Anzeigedauer nie eingestellt hat, bekommt sie.
	if def.defaults.showRevision and stored.showRevision == nil then
		if (tonumber(stored.showFor) or 0) == 0 then stored.showFor = def.defaults.showFor end
		stored.showRevision = 1
	end
	if def.defaults.pauseRevision and stored.pauseRevision == nil then
		if stored.enemyRange == 10 and not stored.needEnemies then stored.enemyRange = def.defaults.enemyRange end
		stored.pauseRevision = 1
	end
	-- Bis 2.79.6 zeigten Erd-, Wasser- und Lufttotem das gemalte Bild, weil es kein anderes gab. Wer es nie
	-- geändert hat, bekommt einmalig das neue im WoW-Stil.
	if def.defaults.totemArtRevision and stored.totemArtRevision == nil then
		local old = ({ sha_totemearth = "art_totem_earth", sha_totemwater = "art_totem_water", sha_totemair = "art_totem_air" })[def.key]
		if stored.texture == old then stored.texture = def.defaults.texture end
		stored.totemArtRevision = 1
	end
	if def.key == "sha_totemfire" and stored.splitRevision == nil then
		if stored.placeLike == nil then stored.placeLike = "" end
		if stored.layer == nil then stored.layer = 0 end
		if stored.enabled == true and db and db.fireTotemUsed == nil then db.fireTotemUsed = true end
		stored.splitRevision = 1
	end
	-- Die Mana-Schwelle der Feuernova (ab Werk 50 %) gilt nur für neue Einstellungen: Wer den Alarm schon
	-- gespeichert hat, behält ihn ohne Schwelle. Ohne diese Zeile füllte initSettings den fehlenden Wert auf.
	if def.key == "firenova" and stored.minMana == nil then stored.minMana = 0 end
	-- 2.79.3: Die Ausnahme "ab drei Gegnern" gilt nur, wo die Schwelle noch ab Werk steht (50) oder aus ist (0).
	-- Wer sich eine eigene Schwelle gesetzt hat, behält sie gegen jede Gegnerzahl.
	if def.key == "firenova" and stored.manaEnemies == nil then
		stored.manaEnemies = (stored.minMana == 50 or stored.minMana == 0) and 3 or 0
	end
	if def.key == "firenova" then
		-- Only migrate the old paired defaults or an explicitly enabled exception.
		if stored.novaOnBoss or (stored.simRevision == 2 and stored.bossEnemies == 3 and stored.eleEnemies == 2) then
			stored.bossEnemies, stored.eleEnemies = 0, 0
		end
		if stored.novaOnBoss then stored.needEnemies = false end
		stored.novaOnBoss = nil
		stored.simRevision = 3
		if stored.frontEnemies == nil then stored.frontEnemies = stored.behind == def.defaults.behind and 2 or 0 end
	end
	if def.key == "manatide" and stored.simRevision == nil then
		if stored.specs == "restoration" then stored.specs = def.defaults.specs end
		if stored.maxMana == 40 then stored.maxMana = def.defaults.maxMana end
		stored.simRevision = 1
	end
	-- 2.79.6, Elementar nach der Liste der Sim: kein Erdschock, dafür Elementarbeherrschung und Kettenblitzschlag.
	-- Umgestellt wird nur, was noch auf der alten Voreinstellung steht.
	if def.defaults.eleRevision and stored.eleRevision == nil then
		if def.key == "earthshock" then
			if (stored.specs or "") == "" then stored.specs = def.defaults.specs end
		elseif stored.enabled == false and (stored.specs or "") == "" then
			stored.enabled, stored.specs = true, def.defaults.specs
		end
		stored.eleRevision = 1
	end
	-- Seit 2.78 gilt der Wasserschild-Alarm in jeder Spezialisierung (vorher nur für Heiler).
	if def.key == "watershield" and stored.shieldSpecRevision == nil then
		if stored.specs == "restoration" then stored.specs = def.defaults.specs end
		stored.shieldSpecRevision = 1
	end
end

local function initSettings(def, stored)
	if type(stored)=="table" and stored.proc~=nil and not ns.Proc.valid(stored.proc) then stored.proc=nil end
	local settings = type(stored) == "table" and stored or {}
	-- Old color pictures ignored RGB. Only migrate a deliberate tint on monochrome artwork.
	if settings.copyOffsets and not ns.validOffsets(settings.copyOffsets) then settings.copyOffsets=nil end
	if settings.recolor==nil and type(settings.color)=="table" then
		local preset=TEXTURES[settings.texture or def.defaults.texture]
		local c,d=settings.color,def.defaults.color
		if d and not (preset and preset.colored) and (c[1]~=d[1] or c[2]~=d[2] or c[3]~=d[3]) then
			settings.recolor=true
		end
	end
	for key, value in pairs(def.defaults) do
		if settings[key] == nil or (type(settings[key]) ~= type(value) and key ~= "soundFile" and key ~= "texture") then
			settings[key] = type(value) == "table" and copyTable(value) or value
		end
	end
	if type(settings.color) ~= "table" or #settings.color < 3 then settings.color = copyTable(def.defaults.color) end
	if type(settings.iconBorderColor) ~= "table" or #settings.iconBorderColor < 3 then settings.iconBorderColor = copyTable(def.defaults.iconBorderColor) end
	if settings.display ~= "icon" and settings.display ~= "texture" then settings.display = def.defaults.display end
	if next(settings.spellIDs) == nil then settings.spellIDs = copyTable(def.defaults.spellIDs) end
	if type(settings.blockedIDs) ~= "table" then settings.blockedIDs = {} end
	if type(settings.layer) ~= "number" then settings.layer = 0 end
	if def.custom then settings.sound = settings.sound or "off" end
	-- "An der Schwelle" gibt es nicht mehr: Im Kampf verbirgt das Spiel die Stapelzahl,
	-- der Klang blieb dort stumm. Übrig bleibt "bei jedem Stapel".
	if settings.sound == "threshold" then settings.sound = "off" end
	return settings
end

-- Stellt die Liste der Alarme zusammen: erst die eingebauten, dann die eigenen.
-- Bestehende Alarm-Objekte bleiben erhalten, damit ihre Anzeige weiterläuft.
local function rebuildAlertList()
	state.overlapOrder = nil
	local byKey = {}
	for index = #alerts, 1, -1 do
		local old = alerts[index]
		if not old.def.custom or db.alerts[old.key] == old.s then byKey[old.key] = old end
		alerts[index] = nil
	end
	for key in pairs(alerts) do alerts[key] = nil end
	local function add(def)
		migrateSettings(def, db.alerts[def.key])
		upgradeSettings(def, db.alerts[def.key])
		db.alerts[def.key] = initSettings(def, db.alerts[def.key])
		local alert = byKey[def.key] or { key = def.key, soundRegs = {} }
		alert.def = def
		alert.s = db.alerts[def.key]
		alert.known, alert.readySpell, alert.rotationID = nil, nil, nil
		alerts[#alerts + 1] = alert
		alerts[def.key] = alert
	end
	for _, def in ipairs(ALERT_DEFS) do add(def) end
	for _, spec in ipairs(db.custom) do add(customDef(spec)) end
	-- Wer seine Lage mit einem anderen teilt, steht von Anfang an dort.
	for _, alert in ipairs(alerts) do joinPlacement(alert) end
	-- Ebenen lückenlos durchzählen (neue Alarme kommen nach hinten)
	if ns.layerOrder then setLayerOrder(ns.layerOrder()) end
end

-- Gemeinsame Grenzen für Anmeldung, gespeicherte Profile und Textimport.
function ns.loadRotation(values)
	local function number(key, default, low, high)
		local n = tonumber(values[key]) or default
		if n ~= n then n = default end
		return math.max(low, math.min(high, math.floor(n)))
	end
	db.rotationCount = number("rotationCount", 0, 0, 3)
	db.rotationY = number("rotationY", -195, -450, 450)
	db.rotationX = number("rotationX", 0, -600, 600)
	db.rotationScale = number("rotationScale", 100, 50, 200)
	state.rotationTest = nil
end

local function initDB()
	local fresh = ShamanAlertsDB == nil or (type(ShamanAlertsDB)=="table" and not next(ShamanAlertsDB))
	ShamanAlertsDB = type(ShamanAlertsDB) == "table" and ShamanAlertsDB or {}
	db = ShamanAlertsDB
	if fresh then db.firstLook=true end
	db.alerts = type(db.alerts) == "table" and db.alerts or {}
	db.custom = type(db.custom) == "table" and db.custom or {}
	db.font = type(db.font) == "table" and db.font or {}
	if type(db.font.face) ~= "string" or db.font.face == "" then db.font.face = "auto" end
	if not OUTLINE_NAMES[db.font.outline] then db.font.outline = "outline" end
	if type(db.font.timerSize) ~= "number" then db.font.timerSize = 14 end
	if type(db.font.hotkeySize) ~= "number" then db.font.hotkeySize = db.font.timerSize end -- Tasten an den Grafiken
	if type(db.hotkeys) ~= "boolean" then db.hotkeys = false end -- Taste an den Grafiken zeigen
	if not ns.HOTKEY_PLACE_NAMES[db.hotkeyPlace] then db.hotkeyPlace = "BOTTOMRIGHT" end
	if type(db.fadeOut) ~= "number" or db.fadeOut < 0 or db.fadeOut > 15 then db.fadeOut = 5 end -- Sekunden, 0 = sofort ausblenden
	if not ns.STRATA_NAMES[db.strata] then db.strata = "MEDIUM" end -- Schicht aller Alarme
	-- Um diesen Anteil wird eine Grafik blasser je Grafik, die vor ihr liegt und sie überdeckt (0 = aus)
	if type(db.overlapDim) ~= "number" or db.overlapDim < 0 or db.overlapDim > 0.8 then db.overlapDim = 0.3 end
	ns.loadRotation(db)
	-- Rangfolge: so deckend zeigt sich ein Alarm, der gerade hinter einem anderen zurücksteht (0 = gar nicht)
	if type(db.behindAlpha) ~= "number" or db.behindAlpha < 0 or db.behindAlpha > 0.8 then db.behindAlpha = 0.5 end
	-- Seit 2.78.1 stuft die Deckkraft je Rang ab; ab Werk sind es 50 % statt der 30 % aus der Version davor.
	if db.behindRevision == nil then
		if db.behindAlpha == 0.3 then db.behindAlpha = 0.5 end
		db.behindRevision = 1
	end
	-- Das Optionsfenster: Maßstab (0.5 bis 1.5) und Aussehen ("classic" mit den Rahmen des Spiels, "modern" flach und dunkel)
	if type(db.optionsScale) ~= "number" or db.optionsScale < 0.5 or db.optionsScale > 1.5 then db.optionsScale = 1 end
	-- Modern ist die Voreinstellung (einmalig auch für alle, die den Zwischenstand mit "classic" hatten)
	if db.lookRevision ~= 1 then
		db.lookRevision = 1
		db.optionsStyle = "modern"
	end
	if db.optionsStyle ~= "classic" then db.optionsStyle = "modern" end
	-- Schrift des Fensters: "auto" (die von EllesmereUI, sonst die des Spiels), "game" oder ein Name von LibSharedMedia
	if type(db.optionsFont) ~= "string" or db.optionsFont == "" then db.optionsFont = "auto" end
	if type(db.optionsArt) ~= "boolean" then db.optionsArt = false end -- gemalter Hintergrund im modernen Fenster
	-- Die geführte Tour stellt sich beim ersten Öffnen des Fensters einmal vor
	if type(db.tourSeen) ~= "boolean" then db.tourSeen = false end
	-- Ein Zwischenstand von 2.52 hatte einen gemeinsamen Schalter für Grafiken und
	-- Abklingzeit-Reihe und übernahm dabei den der Reihe. Das wird zurückgestellt.
	if db.hotkeys == true and type(db.totems) == "table" and db.totems.hotkeys == nil and db.totems.enabled ~= nil then
		db.totems.hotkeys = true
		db.hotkeys = false
	end
	-- Unvollständige Einträge würden den Aufbau stören.
	for index = #db.custom, 1, -1 do
		local spec = db.custom[index]
		local valid = type(spec) == "table" and type(spec.key) == "string" and KIND_NAMES[spec.kind] and spec.kind ~= "weapon"
			and (spec.unit == "player" or spec.unit == "target")
		if valid then
			if type(spec.title) ~= "string" or spec.title == "" then spec.title = spec.key end
		else
			table.remove(db.custom, index)
		end
	end
	-- Einstellungen und Profile aus der Zeit vor 2.48 kennen keine Beschränkung auf
	-- Spezialisierungen. Sie bleiben ohne, auch wo die Voreinstellung heute eine nennt.
	if db.specsRevision == nil then
		local function keep(list)
			if type(list) ~= "table" then return end
			for _, stored in pairs(list) do
				if type(stored) == "table" and stored.specs == nil then stored.specs = "" end
			end
		end
		keep(db.alerts)
		if type(db.profiles) == "table" then
			for _, profile in pairs(db.profiles) do
				if type(profile) == "table" then keep(profile.alerts) end
			end
		end
		db.specsRevision = 1
	end
	state.placement = nil -- die gemeinsame Lage richtet sich nach den geladenen Werten
	rebuildAlertList()
	ns.db = db
end

local events = CreateFrame("Frame")
local CAST_EVENTS = {
	"UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
	"UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
	"UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
}
local IS_CAST_EVENT = {}
for _, name in ipairs(CAST_EVENTS) do IS_CAST_EVENT[name] = true end

events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(self, event, arg1, _, arg3)
	if event == "PLAYER_LOGIN" then
		state.loginAt = GetTime and GetTime() or 0
		if ns.refreshAddedTitles then pcall(ns.refreshAddedTitles) end
		initDB()
		if ns.db.firstLook and C_Timer and C_Timer.After then C_Timer.After(1,function() ns.Proc.welcome() end) end
		if ns.Minimap then pcall(ns.Minimap.Init) end
		-- Auf anderen Klassen bleibt das Addon still.
		local _, class = UnitClass("player")
		state.class = class
		loadRangeItems()
		state.isShaman = class == "SHAMAN"
		self:RegisterEvent("SPELLS_CHANGED")
		self:RegisterEvent("WEAPON_ENCHANT_CHANGED")
		self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
		self:RegisterUnitEvent("UNIT_AURA", "player", "target")
		self:RegisterUnitEvent("UNIT_FACTION", "target")
		self:RegisterUnitEvent("UNIT_HEALTH", "target", "player") -- das eigene Leben für "nur bis X % Leben"
		for _, name in ipairs({ "GROUP_ROSTER_UPDATE", "ZONE_CHANGED_NEW_AREA", "BAG_UPDATE_DELAYED" }) do pcall(self.RegisterEvent, self, name) end
		self:RegisterUnitEvent("UNIT_THREAT_SITUATION_UPDATE", "player")
		pcall(self.RegisterUnitEvent, self, "UNIT_POWER_UPDATE", "player") -- für die Mana-Schwelle
		-- Talente geändert: für die Beschränkung auf eine Spezialisierung
		for _, name in ipairs({ "TRAIT_CONFIG_UPDATED", "PLAYER_TALENT_UPDATE", "ACTIVE_COMBAT_CONFIG_CHANGED", "TRAIT_TREE_CURRENCY_INFO_UPDATED" }) do
			pcall(self.RegisterEvent, self, name)
		end
		-- Zauber des Ziels: für den Unterbrechen-Alarm ohne Verzögerung
		for _, name in ipairs(CAST_EVENTS) do pcall(self.RegisterUnitEvent, self, name, "target") end
		pcall(self.RegisterUnitEvent, self, "UNIT_SPELLCAST_SUCCEEDED", "player") -- startet die Uhr zum frühen Auffrischen
		self:RegisterEvent("SPELL_UPDATE_COOLDOWN")
		self:RegisterEvent("SPELL_UPDATE_USABLE")
		self:RegisterEvent("PLAYER_TARGET_CHANGED")
		self:RegisterEvent("PLAYER_REGEN_DISABLED")
		self:RegisterEvent("PLAYER_REGEN_ENABLED")
		self:RegisterEvent("PLAYER_ENTERING_WORLD")
		for _, alert in ipairs(alerts) do
			Build(alert, true)
			if alert.initError and alert.initError ~= L["no aura ID known yet"] then
				msg(L["\"%s\" could not be built. Please record /sha debug. Reason: %s"], alert.def.title, alert.initError:sub(1, 160))
			end
		end
		if not inCombat() then
			applyLayers()
			updateConditions()
		end
		updateEngineSounds()
		if ns.Totems then ns.Totems.Init(db) end
		if ns.Supplies then ns.Supplies.Init(db) end
		-- Ob das Ziel noch lebt und angreifbar ist, meldet kein einzelnes Ereignis
		-- zuverlässig. Auch das Ende einer Abklingzeit meldet das Spiel nicht.
		if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(0.15, updateConditions) end
	elseif event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_ENTERING_WORLD" then
		-- Beim Login kann die Blizzard-Vorlage noch fehlen. Außerhalb des Kampfes erneut prüfen.
		local retry = state.containerOK == nil
		if state.stackSlotsOK == false and not inCombat() then
			state.containerOK, state.stackSlotsOK = nil, nil
			retry = ensureContainerSupport(true)
		end
		for _, alert in ipairs(alerts) do
			local retryStacks = not alert.stackRetried and alert.def.kind=="stacks" and ns.alertEnabled(alert) and classOK(alert)
				and (alert.current and alert.current.countOnly or not alert.current and alert.initError)
			if alert.pendingBuild or retryStacks or (retry and ns.alertEnabled(alert) and not alert.current and not PLAIN_KINDS[alert.def.kind]) then
				Build(alert)
				if retryStacks then alert.stackRetried=true end
			end
		end
		if state.pendingSounds then updateEngineSounds() end
		if event == "PLAYER_ENTERING_WORLD" then
			pcall(ns.applyTalentDurations)
			if not state.specChoiceAtLogin and ns.scheduleSpecChoice then
				state.specChoiceAtLogin = true
				ns.scheduleSpecChoice(6)
			end
		end
		updateConditions()
		onAuraChanged()
	elseif event == "PLAYER_REGEN_DISABLED" or event == "UNIT_FACTION" or event == "WEAPON_ENCHANT_CHANGED" or event == "PLAYER_EQUIPMENT_CHANGED"
		or event == "UNIT_THREAT_SITUATION_UPDATE" or event == "SPELL_UPDATE_COOLDOWN" or event == "SPELL_UPDATE_USABLE" or IS_CAST_EVENT[event] then
		updateConditions()
	elseif event == "SPELLS_CHANGED" then
		-- Neuer Zauber oder Rang gelernt: "bekannt" neu prüfen und die ID nachtragen
		for _, alert in ipairs(alerts) do
			alert.known, alert.readySpell, alert.rotationID = nil, nil, nil
			if alert.def.gameNames and not next(alert.def.gameNames) then
				alert.def.gameNames, alert.def.gameNameTries = nil, nil
			end
		end
		state.rangeSpells = nil
		state.reachSpell = nil
		state.spec = nil
		pcall(ns.applyTalentDurations)
		state.lastScan = 0
		onAuraChanged()
		updateConditions()
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		if arg1 == "player" then
			noteCast(arg3)
			updateConditions()
		end
	elseif event == "PLAYER_TARGET_CHANGED" then
		state.targetEpoch = (state.targetEpoch or 0) + 1 -- ein neuer Besuch (ns.dotVisits)
		onTargetChanged()
	elseif event == "UNIT_HEALTH" then
		-- häufiges Ereignis: nur die Lebens-Schwelle nachführen
		for _, alert in ipairs(alerts) do
			if alert.current then
				if arg1 ~= "player" then
					if alert.def.unit == "target" and alert.s.minHealth > 0 then applyHealthGate(alert) end
					applyLowGate(alert)
				end
				if arg1 ~= "target" and ((alert.s.maxOwnHealth or 0) > 0 or (alert.s.minOwnHealth or 0) > 0) then updateAlert(alert) end
			end
		end
	elseif event == "TRAIT_CONFIG_UPDATED" or event == "PLAYER_TALENT_UPDATE" or event == "ACTIVE_COMBAT_CONFIG_CHANGED" or event == "TRAIT_TREE_CURRENCY_INFO_UPDATED" then
		-- Talente geändert: Spezialisierung neu lesen
		for _, alert in ipairs(alerts) do alert.known, alert.readySpell, alert.rotationID = nil, nil, nil end
		state.spec = nil
		pcall(ns.applyTalentDurations)
		updateConditions()
		if ns.Supplies and ns.Supplies.Update then pcall(ns.Supplies.Update) end
		if ns.Buffs then pcall(ns.Buffs.Refresh) end
		if ns.RefreshOptions then pcall(ns.RefreshOptions) end
		if ns.scheduleSpecChoice then ns.scheduleSpecChoice(1.5) end -- Mischskillung: nachfragen, was gespielt wird
	elseif event == "UNIT_POWER_UPDATE" then
		-- häufiges Ereignis: nur die Mana-Schwelle nachführen
		for _, alert in ipairs(alerts) do
			if alert.current and ((alert.s.maxMana or 0) > 0 or (alert.s.minMana or 0) > 0) then
				applyHealthGate(alert)
				-- die Anzeigedauer beginnt mit dem Unterschreiten der Schwelle (ns.manaPasses)
				if alert.def.items and (tonumber(alert.s.showFor) or 0) > 0 then updateAlert(alert) end
			end
		end
	elseif event == "GROUP_ROSTER_UPDATE" or event == "ZONE_CHANGED_NEW_AREA" or event == "BAG_UPDATE_DELAYED" then
		if event == "BAG_UPDATE_DELAYED" then
			for _, alert in ipairs(alerts) do
				if alert.def.items then alert.itemSeenAt = nil end
			end
		end
		updateConditions()
	elseif event == "UNIT_AURA" then
		onAuraChanged()
	end
end)

-------------------------------------------------------------------------------
-- Einstellungen ändern (von Befehlen und vom Optionsfenster genutzt)
-------------------------------------------------------------------------------

local function toNumber(text)
	if type(text) ~= "string" then return nil end
	return tonumber((text:gsub(",", ".")))
end

local function toBoolean(text, current)
	text = (text or ""):lower()
	if text == "on" or text == "an" or text == "1" or text == "ja" then return true end
	if text == "off" or text == "aus" or text == "0" or text == "nein" then return false end
	return not current
end

local SOUND_WORDS = {
	off = "off", aus = "off",
	stack = "stack", stapel = "stack",
	removed = "removed", ende = "removed",
	added = "added", start = "added",
}

-- Welche Sound-Modi ein Alarm kennt
local function soundModes(alert)
	local kind = alert.def.kind
	if kind == "stacks" then return { "off", "stack" } end
	if kind == "active" then return { "off", "added", "removed" } end
	if kind == "ready" then return { "off", "added" } end
	if kind == "totem" then return { "off" } end
	return { "off", "removed" }
end

local function setSoundMode(alert, mode)
	alert.s.sound = mode
	alert.lastStacks = nil
	updateEngineSounds()
end

local function setSoundFile(alert, file)
	alert.s.soundFile = file
	updateEngineSounds()
	ns.playSample(file)
end

local function numberField(key, minimum, maximum, integer)
	return function(alert, text)
		local value = toNumber(text)
		if not value or value < minimum or value > maximum then
			return false, (L["Please enter a number from %s to %s."]):format(minimum, maximum)
		end
		alert.s[key] = integer and math.floor(value + 0.5) or value
		return true
	end
end

local function booleanField(key)
	return function(alert, text)
		local current = alert.s[key]
		if key == "additive" then current = ns.artworkBlend(alert.s, TEXTURES[alert.s.texture]) == "ADD" end
		alert.s[key] = toBoolean(text, current)
		if key == "additive" then alert.s.blendMode = alert.s.additive and "ADD" or "BLEND" end
		return true
	end
end

-- Feldname im Befehl -> Funktion, die den Wert prüft und setzt
local FIELDS = {
	enabled = booleanField("enabled"),
	threshold = numberField("threshold", 1, 20, true),
	size = numberField("size", 16, 1000, true),
	x = numberField("x", -4000, 4000, true),
	y = numberField("y", -4000, 4000, true),
	alpha = numberField("alpha", 0.05, 1, false),
	layer = function(alert, text)
		local position = toNumber(text)
		if not position or position < 1 or position > #alerts then
			return false, (L["Please enter a number from %s to %s."]):format(1, #alerts)
		end
		ns.moveLayer(alert, position)
		return true
	end,
	pulse = booleanField("pulse"),
	additive = booleanField("additive"),
	icon = booleanField("icon"),
	combatonly = booleanField("combatOnly"),
	offhand = booleanField("offhand"),
	mainimbue = function(alert, text) return ns.setImbue(alert, "mainImbue", text) end,
	offimbue = function(alert, text) return ns.setImbue(alert, "offImbue", text) end,
	timer = booleanField("timer"),
	invert = function(alert, text)
		if not INVERTIBLE_KINDS[alert.def.kind] then return false, L["The reversed display exists for \"missing\", \"is active\" and \"spell ready\" alerts only."] end
		alert.s.invert = toBoolean(text, alert.s.invert)
		alert.shownAt = nil
		return true
	end,
	needusable = booleanField("needUsable"),
	needaggro = booleanField("needAggro"),
	needplayer = function(alert, text)
		alert.s.needPlayer = toBoolean(text, alert.s.needPlayer)
		if alert.s.needPlayer then alert.s.noPlayer = false end -- beides zugleich ginge nie auf
		return true
	end,
	noplayer = function(alert, text)
		alert.s.noPlayer = toBoolean(text, alert.s.noPlayer)
		if alert.s.noPlayer then alert.s.needPlayer = false end
		return true
	end,
	placelike = function(alert, text)
		local wanted = text:lower():gsub("%s+", "")
		if wanted == "" or wanted == "none" or wanted == "kein" or wanted == "keiner" or wanted == "keinem" then
			alert.s.placeLike = ""
			return true
		end
		local leader = alerts[wanted]
		if not leader or leader == alert then return false, L["Please enter the key of another alert (for example earthshock), or none."] end
		if (leader.s.placeLike or "") ~= "" then
			return false, (L["\"%s\" itself shares its place with \"%s\". Please enter that key."]):format(leader.def.title, leader.s.placeLike)
		end
		for _, other in ipairs(alerts) do
			if other ~= alert and other.s.placeLike == alert.key then
				return false, (L["That does not work while \"%s\" shares its place with this alert."]):format(other.def.title)
			end
		end
		alert.s.placeLike = leader.key
		joinPlacement(alert)
		return true
	end,
	needtarget = booleanField("needTarget"),
	needrange = booleanField("needRange"),
	reachdim = booleanField("reachDim"),
	needreach = booleanField("needReach"),
	totemhint = function(alert, text)
		if alert.def.kind ~= "ready" then return false, L["The fire totem hint exists for spell-ready alerts only."] end
		alert.s.totemHint = toBoolean(text, alert.s.totemHint)
		return true
	end,
	needenemies = function(alert, text)
		if alert.def.kind ~= "ready" and alert.def.kind ~= "totem" then return false, L["This exists for \"spell ready\" alerts only."] end
		alert.s.needEnemies = toBoolean(text, alert.s.needEnemies)
		return true
	end,
	minenemies = numberField("minEnemies", 2, 10, true),
	needfiretotem = function(alert, text)
		if alert.def.kind ~= "ready" then return false, L["This exists for \"spell ready\" alerts only."] end
		alert.s.needFireTotem = toBoolean(text, alert.s.needFireTotem)
		return true
	end,
	needcasting = function(alert, text)
		if alert.def.kind ~= "ready" then return false, L["This exists for \"spell ready\" alerts only."] end
		alert.s.needCasting = toBoolean(text, alert.s.needCasting)
		return true
	end,
	castfirst = function(alert, text)
		if alert.def.kind ~= "ready" then return false, L["This exists for \"spell ready\" alerts only."] end
		alert.s.castFirst = toBoolean(text, alert.s.castFirst)
		return true
	end,
	enemyrange = function(alert, text)
		local yards = toNumber(text)
		if not (yards and RANGE_ITEMS[yards]) then return false, L["Allowed: 5, 10 or 20 (yards)."] end
		alert.s.enemyRange = yards
		return true
	end,
	needready = function(alert, text)
		if alert.def.kind ~= "missing" then return false, L["This exists for \"missing\" alerts only. \"Spell ready\" alerts always watch the cooldown."] end
		alert.s.needReady = toBoolean(text, alert.s.needReady)
		return true
	end,
	lead = numberField("lead", 0, 5, false),
	refresh = function(alert, text)
		if alert.def.kind ~= "missing" then return false, L["Early refresh exists for \"missing\" alerts only."] end
		local value = toNumber(text)
		if not value or value < 0 or value > 10 then return false, L["Please enter a number from 0 to 10 (seconds, 0 switches it off)."] end
		alert.s.refresh = math.floor(value * 10 + 0.5) / 10
		return true
	end,
	whileready = function(alert, text)
		local wanted = text:lower():gsub("%s+", "")
		if wanted == "" or wanted == "none" or wanted == "kein" or wanted == "keiner" or wanted == "keinem" then
			alert.s.whileReady = ""
			return true
		end
		local keys = {}
		for key in wanted:gmatch("[^,]+") do
			local other = alerts[key]
			if not other or other.def.kind ~= "ready" then return false, (L["There is no \"spell ready\" alert \"%s\". Please enter keys like stormstrike,earthshock, or none."]):format(key) end
			keys[#keys + 1] = key
		end
		alert.s.whileReady = ns.referenceList(table.concat(keys, ","))
		return true
	end,
	whilecooling = function(alert, text)
		local wanted = text:lower():gsub("%s+", "")
		if wanted == "" or wanted == "none" or wanted == "kein" or wanted == "keiner" or wanted == "keinem" then
			alert.s.whileCooling = ""
			return true
		end
		local keys = {}
		for key in wanted:gmatch("[^,]+") do
			local other = alerts[key]
			if not other or other.def.kind ~= "ready" then return false, (L["There is no \"spell ready\" alert \"%s\". Please enter keys like stormstrike,earthshock, or none."]):format(key) end
			keys[#keys + 1] = key
		end
		alert.s.whileCooling = ns.referenceList(table.concat(keys, ","))
		return true
	end,
	behind = function(alert, text)
		local wanted = text:lower():gsub("%s+", "")
		if wanted == "" or wanted == "none" or wanted == "kein" or wanted == "keiner" or wanted == "keinem" then
			alert.s.behind = ""
			if alert.def.behindHistory then alert.s.manualBehind = false end
			return true
		end
		local keys = {}
		for key in wanted:gmatch("[^,]+") do
			local other = alerts[key]
			if not other then return false, (L["There is no alert \"%s\". Please enter keys like interrupt,frostshock, or none."]):format(key) end
			if other == alert then return false, L["An alert cannot stand behind itself."] end
			if other.def.kind ~= "missing" and not PLAIN_KINDS[other.def.kind] then
				return false, (L["That does not work behind \"%s\": stack and active alerts are drawn by the game itself."]):format(other.def.title)
			end
			keys[#keys + 1] = key
		end
		alert.s.behind = ns.referenceList(table.concat(keys, ","))
		if alert.def.behindHistory then alert.s.manualBehind = true end
		return true
	end,
	duration = function(alert, text)
		if alert.def.kind ~= "missing" then return false, L["Only a \"missing\" alert needs the aura duration, for the early refresh."] end
		local value = toNumber(text)
		if not value or value < 0 or value > 3600 then return false, L["Please enter a number from 0 to 3600 (seconds)."] end
		alert.s.auraDuration = math.floor(value * 10 + 0.5) / 10
		return true
	end,
	yieldto = function(alert, text)
		if alert.def.kind ~= "ready" then return false, L["Priority exists for \"spell ready\" alerts only."] end
		local wanted = text:lower()
		if wanted == "" or wanted == "none" or wanted == "kein" or wanted == "keiner" then
			alert.s.yieldTo = ""
			return true
		end
		local partner = alerts[wanted]
		if not partner or partner == alert or (partner.def.kind ~= "missing" and not PLAIN_KINDS[partner.def.kind]) then
			return false, L["Please enter the key of a missing, weapon or spell-ready alert, or none."]
		end
		alert.s.yieldTo = partner.key
		return true
	end,
	minhealth = numberField("minHealth", 0, 95, true),
	showfor = function(alert, text)
		if not ns.SHOW_FOR_KINDS[alert.def.kind] then
			return false, L["A display time exists for alerts the addon switches itself: spell ready, weapon, pet, totem and counters."]
		end
		local value = toNumber(text)
		if not value or value < 0 or value > 60 then return false, (L["Please enter a number from %s to %s."]):format(0, 60) end
		alert.s.showFor = math.floor(value * 2 + 0.5) / 2
		alert.shownAt = nil
		return true
	end,
	maxownhealth = numberField("maxOwnHealth", 0, 95, true), minownhealth = numberField("minOwnHealth", 0, 95, true),
	bossenemies = numberField("bossEnemies", 0, 10, true),
	frontenemies = numberField("frontEnemies", 0, 10, true),
	eleenemies = numberField("eleEnemies", 0, 10, true),
	pauseseconds = numberField("pauseSeconds", 0, 60, true), pauseenemies = numberField("pauseEnemies", 0, 10, true),
	pauseafter = function(alert, text)
		local wanted = text:lower():gsub("%s+", "")
		if wanted == "" or wanted == "none" or wanted == "kein" or wanted == "keiner" or wanted == "keinem" then
			alert.s.pauseAfter = ""
			return true
		end
		local keys = {}
		for key in wanted:gmatch("[^,]+") do
			local other = alerts[key]
			if not other or other.def.kind ~= "ready" then return false, (L["There is no alert \"%s\". Please enter keys like interrupt,frostshock, or none."]):format(key) end
			keys[#keys + 1] = key
		end
		alert.s.pauseAfter = ns.referenceList(table.concat(keys, ","))
		return true
	end,
	maxtargets = numberField("maxTargets", 0, 10, true),
	needboss = function(alert, text)
		alert.s.needBoss = toBoolean(text, alert.s.needBoss)
		return true
	end,
	where = function(alert, text)
		local wanted = (text or ""):lower():match("^%s*(%S*)")
		if wanted == "everywhere" or wanted == "any" or wanted == "überall" then wanted = "" end
		if wanted ~= "" and wanted ~= "group" and wanted ~= "raid" and wanted ~= "instance" and wanted ~= "solo" then
			return false, L["Allowed: everywhere, group, raid, instance, solo."]
		end
		alert.s.where = wanted
		return true
	end,
	maxmana = function(alert, text)
		if alert.def.unit ~= "player" or (alert.def.kind ~= "ready" and alert.def.kind ~= "missing") then
			return false, L["The mana threshold exists for spell-ready and missing alerts on yourself only."]
		end
		local value = toNumber(text)
		if not value or value < 0 or value > 100 then return false, (L["Please enter a number from %s to %s."]):format(0, 100) end
		alert.s.maxMana = math.floor(value + 0.5)
		return true
	end,
	minmana = function(alert, text)
		if alert.def.unit ~= "player" or (alert.def.kind ~= "ready" and alert.def.kind ~= "missing") then
			return false, L["The mana threshold exists for spell-ready and missing alerts on yourself only."]
		end
		local value = toNumber(text)
		if not value or value < 0 or value > 100 then return false, (L["Please enter a number from %s to %s."]):format(0, 100) end
		alert.s.minMana = math.floor(value + 0.5)
		return true
	end,
	manaenemies = numberField("manaEnemies", 0, 10, true),
	specs = function(alert, text)
		if alert.def.kind == "stacks" then return false, L["Stack alerts cannot be limited to a specialization."] end
		local lowered = text:lower()
		if lowered == "" or lowered == "all" or lowered == "alle" then
			alert.s.specs = ""
			return true
		end
		local chosen, count = {}, 0
		for word in lowered:gmatch("[^,%s]+") do
			local match
			for _, spec in ipairs(ns.SPECS) do
				if #word >= 3 and spec:sub(1, #word) == word then match = spec end
			end
			if not match then return false, L["Please enter all, or one or more of: elemental, enhancement, restoration."] end
			if not chosen[match] then chosen[match] = true; count = count + 1 end
		end
		if count == 0 then return false, L["Please enter all, or one or more of: elemental, enhancement, restoration."] end
		local list = {}
		for _, spec in ipairs(ns.SPECS) do
			if chosen[spec] then list[#list + 1] = spec end
		end
		alert.s.specs = count == #ns.SPECS and "" or table.concat(list, ",")
		return true
	end,
	bossalways = function(alert, text)
		if alert.def.unit ~= "target" then return false, L["This exists for alerts on the target only."] end
		alert.s.bossAlways = toBoolean(text, alert.s.bossAlways)
		return true
	end,
	title = function(alert, text)
		if not alert.def.custom then return false, L["Only your own alerts can be renamed."] end
		if text == "" then return false, L["Please enter a title."] end
		alert.def.spec.title, alert.def.title = text, text
		if alert.preview then alert.preview.label:SetText(text .. L[": drag to move"]) end
		return true
	end,
	kind = function(alert, text)
		if not alert.def.custom then return false, L["The kind can only be changed for your own alerts."] end
		local wanted = text:lower()
		for _, kind in ipairs(CUSTOM_KINDS) do
			if kind == wanted or KIND_NAMES[kind]:lower() == wanted then
				alert.def.spec.kind, alert.def.kind = kind, kind
				local allowed = false
				for _, mode in ipairs(soundModes(alert)) do allowed = allowed or mode == alert.s.sound end
				if not allowed then alert.s.sound = "off" end
				alert.known, alert.readySpell = nil, nil
				if kind == "ready" then
					-- "Zauber bereit" hängt am Spieler, nicht an einer Aura auf dem Ziel.
					alert.def.spec.unit, alert.def.unit = "player", "player"
				end
				return true
			end
		end
		return false, L["Allowed: active (is active), missing (is missing), stacks (from X stacks), ready (spell ready)."]
	end,
	unit = function(alert, text)
		if not alert.def.custom then return false, L["The unit can only be changed for your own alerts."] end
		local wanted = text:lower()
		if wanted == "spieler" then wanted = "player" elseif wanted == "ziel" then wanted = "target" end
		if wanted ~= "player" and wanted ~= "target" then return false, L["Allowed: player or target."] end
		alert.def.spec.unit, alert.def.unit = wanted, wanted
		return true
	end,
	auratype = function(alert, text)
		if not alert.def.custom then return false, L["The aura type can only be changed for your own alerts."] end
		local wanted = text:lower()
		local spec = alert.def.spec
		if wanted == "buff" then
			spec.harmful, spec.mine = false, false
		elseif wanted == "debuff" then
			spec.harmful, spec.mine = true, false
		elseif wanted == "mine" or wanted == "eigener" or wanted == "eigener debuff" then
			spec.harmful, spec.mine = true, true
		else
			return false, L["Allowed: buff, debuff or mine (your own debuff only)."]
		end
		alert.def.filter = customFilter(spec)
		return true
	end,
	iconzoom = numberField("iconZoom", 0, 40, true),
	iconborder = numberField("iconBorder", 0, 8, true),
	display = function(alert, text)
		local wanted = text:lower()
		if wanted == "symbol" or wanted == "zaubersymbol" then wanted = "icon" elseif wanted == "textur" then wanted = "texture" end
		if wanted ~= "icon" and wanted ~= "texture" then return false, L["Allowed: icon (spell icon) or texture (picture)."] end
		alert.s.display = wanted
		return true
	end,
	iconspell = function(alert, text)
		alert.s.iconSpell = text:lower() == "auto" and "" or text
		return true
	end,
	bordercolor = function(alert, text)
		local r, g, b = text:match("^(%S+)%s+(%S+)%s+(%S+)$")
		r, g, b = toNumber(r), toNumber(g), toNumber(b)
		if not (r and g and b) then return false, L["Example: bordercolor 0 0 0."] end
		if r > 1 or g > 1 or b > 1 then r, g, b = r / 255, g / 255, b / 255 end
		alert.s.iconBorderColor = { math.min(1, math.max(0, r)), math.min(1, math.max(0, g)), math.min(1, math.max(0, b)) }
		return true
	end,
	count = numberField("count", 1, 8, true),
	distance = numberField("distance", 0, 1000, true),
	spread = numberField("spread", 5, 120, true),
	rotate = booleanField("rotate"),
	angle = numberField("angle", 0, 359, true),
	flip = booleanField("flip"),
	perstack = booleanField("perStack"),
	layout = function(alert, text)
		local wanted = text:lower()
		for _, layout in ipairs(LAYOUTS) do
			if layout.key == wanted or layout.name:lower() == wanted then
				alert.s.layout = layout.key
				return true
			end
		end
		local keys = {}
		for _, layout in ipairs(LAYOUTS) do keys[#keys + 1] = layout.key end
		return false, L["Allowed: "] .. table.concat(keys, ", ") .. "."
	end,
	texture = function(alert, text)
		if text == "" then return false, L["Please enter a texture name or a path."] end
		alert.s.texture = TEXTURES[text:lower()] and text:lower() or text
		return true
	end,
	color = function(alert, text)
		local r, g, b = text:match("^(%S+)%s+(%S+)%s+(%S+)$")
		r, g, b = toNumber(r), toNumber(g), toNumber(b)
		if not (r and g and b) then return false, L["Example: color 115 204 255."] end
		if r > 1 or g > 1 or b > 1 then r, g, b = r / 255, g / 255, b / 255 end
		alert.s.recolor = true
		alert.s.color = { math.min(1, math.max(0, r)), math.min(1, math.max(0, g)), math.min(1, math.max(0, b)) }
		return true
	end,
	sound = function(alert, text)
		local mode = SOUND_WORDS[text:lower()]
		local allowed = false
		for _, known in ipairs(soundModes(alert)) do allowed = allowed or known == mode end
		if not allowed then return false, L["Allowed: "] .. table.concat(soundModes(alert), ", ") .. "." end
		setSoundMode(alert, mode)
		return true
	end,
	soundfile = function(alert, text)
		if text == "" then return false, L["Please enter a path, a file ID or default."] end
		setSoundFile(alert, text:lower() == "default" and alert.def.defaults.soundFile or tonumber(text) or text)
		return true
	end,
	name = function(alert, text)
		if text == "" then return false, L["Please enter an aura name."] end
		alert.s.auraName = text
		alert.known, alert.readySpell = nil, nil
		state.lastScan = 0
		return true
	end,
}

local function afterChange(alert)
	alert.lastStacks = nil
	if state.moving == alert then applyPreview(alert) end
	updateEngineSounds()
	if ns.RefreshOptions then ns.RefreshOptions(true) end
	return flushBuild(alert)
end

local function resetAlert(alert)
	local settings = alert.s
	local shared = placeLeader(alert) ~= nil
	local layer = settings.layer -- der Platz in der Reihenfolge der Ebenen bleibt
	for key in pairs(settings) do settings[key] = nil end
	initSettings(alert.def, settings)
	settings.layer = layer or 0
	-- Teilte der Alarm seine Lage schon, setzt er sie für die ganze Gruppe
	-- zurück. Kommt er erst durch das Zurücksetzen wieder dazu, übernimmt er ihre.
	if not shared then joinPlacement(alert) end
end

-- Legt einen eigenen Alarm an. Er erscheint erst, wenn eine Aura-ID bekannt ist.
-- Auch alte, noch nicht bereinigte Profile dürfen keine Regeln an neue Alarme vererben.
function ns.reserveReferences(used, replaced)
	for key, saved in pairs(db.alerts) do
		if not (replaced and replaced[key]) and type(saved) == "table" then
			for _, field in ipairs(ns.alertReferences) do
				for ref in (type(saved[field]) == "string" and saved[field] or ""):gmatch("[^,%s]+") do
					if ref:match("^custom%d+$") then used[ref] = true end
				end
			end
		end
	end
end

-- Titel und Profilnamen in Zeichen kürzen, ohne mehrbyteige Buchstaben zu teilen.
function ns.shortName(text, limit)
	local count = 0
	for pos in text:gmatch("()[%z\1-\127\194-\244][\128-\191]*") do
		count = count + 1
		if count > limit then return text:sub(1, pos - 1) end
	end
	return text
end

local function createCustomAlert(title, deferBuild, source)
	local number, reserved = 1, {}
	ns.reserveReferences(reserved)
	while db.alerts["custom" .. number] or alerts["custom" .. number] or reserved["custom" .. number] do number = number + 1 end
	local key = "custom" .. number
	if type(title) ~= "string" or title == "" then title = L["Custom alert "] .. number end
	-- Ein neuer eigener Alarm gehört der Klasse, die das Optionsfenster gerade zeigt.
	local spec = source and copyTable(source.def.spec) or
		{ kind = "active", unit = "player", harmful = false, mine = false }
	spec.key, spec.title = key, title
	if source then
		local settings = copyTable(source.s)
		-- Keine doppelten Klänge, keine gemeinsame Bewegung mit dem Original.
		settings.enabled, settings.placeLike, settings.layer = false, "", 0
		db.alerts[key] = settings
	end
	table.insert(db.custom, spec)
	rebuildAlertList()
	local alert = alerts[key]
	if not deferBuild then Build(alert) end
	return alert
end

function ns.duplicateAlert(source)
	if not source or not source.def.custom or alerts[source.key] ~= source then return end
	local taken, n = {}, 1
	for _, spec in ipairs(db.custom) do taken[spec.title] = true end
	local title
	repeat
		local suffix = n == 1 and "" or (" (" .. n .. ")")
		title = ns.shortName(L["Copy of %s"]:format(source.def.title), 60 - #suffix) .. suffix
		n = n + 1
	until not taken[title]
	local alert = createCustomAlert(title, true, source)
	updateEngineSounds()
	if ns.SelectAlert then ns.SelectAlert(alert, "aura") end
	return alert
end

-- Vorlagen speichern ausschließlich die vorhandenen Felder eines eigenen Alarms.
ns.quickRules = {
	{ label = L["Buff on me"], kind = "active", event = L["When it appears"] },
	{ label = L["On cooldown"], kind = "ready", invert = true, event = L["When ready"] },
	{ label = L["Spell ready"], kind = "ready", event = L["When ready"] },
	{ label = L["Buff missing on me"], kind = "missing", event = L["When it ends"] },
	{ label = L["Debuff on me"], kind = "active", harmful = true, event = L["When it appears"] },
	{ label = L["My debuff on the target"], kind = "active", target = true, harmful = true, mine = true, event = L["When it appears"] },
	{ label = L["My debuff missing on the target"], kind = "missing", target = true, harmful = true, mine = true, event = L["When it ends"] },
	{ label = L["Buff on the target"], kind = "active", target = true, event = L["When it appears"] },
	{ label = L["Debuff on the target"], kind = "active", target = true, harmful = true, event = L["When it appears"] },
	{ label = L["From X stacks"], kind = "stacks", event = L["On every stack"] },
}

function ns.quickSpell(value)
	if not C_Spell or value == "" then return end
	local key = tonumber(value) or value
	if type(key) == "number" and (key < 1 or key > 2147483647 or key ~= math.floor(key)) then return end
	local ok, info = pcall(C_Spell.GetSpellInfo or error, key)
	if not ok or isSecret(info) or type(info) ~= "table" then info = {} end
	local id = info.spellID
	if isSecret(id) then return end
	id = id or tonumber(value)
	if type(id) ~= "number" or id <= 0 or id > 2147483647 or id ~= math.floor(id) then return end
	local name = info.name
	if isSecret(name) then return end
	if not name and C_Spell.GetSpellName then
		ok, name = pcall(C_Spell.GetSpellName, id)
		if not ok or isSecret(name) then return end
	end
	if type(name) ~= "string" or name == "" then return end
	local icon = info.iconID
	if isSecret(icon) then icon = nil end
	if not icon and C_Spell.GetSpellTexture then
		ok, icon = pcall(C_Spell.GetSpellTexture, id)
		if not ok or isSecret(icon) then icon = nil end
	end
	return { id = id, name = name, icon = icon }
end

function ns.quickAuras()
	if inCombat() or aurasRestricted() then return nil end
	local list, seen = {}, {}
	-- Die eigene Aura zuerst aufnehmen, falls sie auch in der allgemeinen Liste vorkommt.
	for _, index in ipairs({ 1, 5, 6, 8, 9 }) do
		local rule = ns.quickRules[index]
		local unit = rule.target and "target" or "player"
		forEachReadableAura(unit, customFilter(rule), function(name, id)
			local key = unit .. ":" .. id
			if type(name) ~= "string" or name == "" or seen[key] then return end
			seen[key] = true
			local spell = ns.quickSpell(id)
			list[#list + 1] = { name = name, id = id, rule = index, icon = spell and spell.icon }
		end)
	end
	return list
end

function ns.quickAlert(spell, index, sound, combat, threshold)
	local rule = ns.quickRules[index]
	if not rule or not spell then return end
	local alert = createCustomAlert(spell.name, true)
	local s = alert.s
	FIELDS.kind(alert, rule.kind)
	FIELDS.unit(alert, rule.target and "target" or "player")
	FIELDS.auratype(alert, rule.mine and "mine" or (rule.harmful and "debuff" or "buff"))
	s.spellIDs[spell.id], s.auraName = true, spell.name
	s.needTarget, s.invert, s.combatOnly = false, rule.invert == true, combat == true
	s.lead, s.pulse = 0, not rule.invert
	if rule.kind == "stacks" then s.threshold = math.max(1, math.min(10, math.floor(tonumber(threshold) or 3))) end
	if sound then s.sound = rule.kind == "stacks" and "stack" or (rule.kind == "missing" and "removed" or "added") end
	afterChange(alert)
	return alert
end

local function deleteCustomAlert(alert, deferRebuild)
	if not deferRebuild and ns.Studio and ns.Studio.Linked(alert,alert.def.class or state.class) then return false end
	if not alert.def.custom then return false end
	if state.moving == alert then setMoving(nil) end
	disableCurrent(alert)
	alert.buildToken = (alert.buildToken or 0) + 1 -- verwirft einen noch wartenden Aufbau
	alert.buildScheduled, alert.pendingBuild = false, false
	if alert.preview then alert.preview:Hide() end
	if C_UnitAuras and C_UnitAuras.RemoveAuraSound then
		for i = 1, #alert.soundRegs do pcall(C_UnitAuras.RemoveAuraSound, alert.soundRegs[i]) end
	end
	alert.soundRegs = {}
	for index, spec in ipairs(db.custom) do
		if spec.key == alert.key then
			table.remove(db.custom, index)
			break
		end
	end
	db.alerts[alert.key] = nil
	if not deferRebuild then
		-- Die nächste Neuanlage kann dieselbe Nummer bekommen. Auch die gespeicherten
		-- Alarme der gerade nicht geladenen Klassen dürfen nicht auf sie verweisen.
		local rebuild = {}
		for key, saved in pairs(db.alerts) do
			if type(saved) == "table" then
				for _, field in ipairs(ns.alertReferences) do
					local value = saved[field]
					if type(value) == "string" and ("," .. value:gsub("%s+", ",") .. ","):find("," .. alert.key .. ",", 1, true) then
						saved[field] = ns.referenceList(value, nil, alert.key)
						if field == "yieldTo" or field == "placeLike" then rebuild[key] = true end
					end
				end
			end
		end
		if state.placement then state.placement[alert.key] = nil end
		rebuildAlertList()
		for key in pairs(rebuild) do
			if alerts[key] and alerts[key].current then flushBuild(alerts[key]) end
		end
		updateConditions()
	end
	return true
end

-------------------------------------------------------------------------------
-- Befehle
-------------------------------------------------------------------------------

local function yesNo(value) return value and L["yes"] or L["no"] end

local function findAlert(text, unique)
	text = (text or ""):lower()
	if alerts[text] then return alerts[text] end
	local match
	for _, alert in ipairs(alerts) do
		if alert.key:sub(1, #text) == text and text ~= "" then
			if not unique then return alert end
			if match then return nil end
			match = alert
		end
	end
	return match
end

local function alertKeys()
	local keys = {}
	for _, alert in ipairs(alerts) do keys[#keys + 1] = alert.key end
	return table.concat(keys, ", ")
end

-- /sha status [alarm]: mit einem Schlüssel nur die Zeilen dieses einen Alarms
local function printStatus(rest)
	local only = alerts[tostring(rest or ""):lower():match("^%s*(%a[%w_]*)") or ""]
	if not only then
		local _, _, _, interface = GetBuildInfo()
		msg(L["Client interface %s, AuraContainer: %s, auras restricted right now: %s."],
			tostring(interface), state.containerOK == nil and L["not checked"] or yesNo(state.containerOK), yesNo(aurasRestricted()))
		if not state.isShaman then msg(L["This character is not a shaman: the built-in alerts and the totem bar stay silent, your own alerts work."]) end
		if ns.Totems then ns.Totems.Status() end
	end
	for _, alert in ipairs(only and { only } or ns.sortedAlerts()) do
		local settings = alert.s
		msg(L["%s (%s): enabled %s, display built %s, size %d, %s, sound %s."],
			alert.def.title, alert.key, yesNo(settings.enabled), yesNo(alert.current ~= nil), settings.size,
			settings.display == "icon" and (L["spell icon "] .. tostring(resolveIcon(alert))) or (L["texture "] .. tostring(settings.texture)), settings.sound)
		msg(L["  Layout %s, %d copies, distance %d, center %d/%d."],
			(LAYOUTS[settings.layout] or LAYOUTS.center).name, #computeSpots(settings), settings.distance, settings.x, settings.y)
		local mates = placeMates(alert)
		if #mates > 0 then
			local names = {}
			for _, other in ipairs(mates) do names[#names + 1] = other.def.title end
			msg(L["  Place and size shared with: %s."], table.concat(names, ", "))
		end
		if alert.initError then msg(L["  Error while building: %s"], alert.initError) end
		if alert.runError then msg(L["  Error while running: %s"], alert.runError) end
		local ids = {}
		for _, id in ipairs(sortedSpellIDs(alert)) do
			ids[#ids + 1] = ("%d%s"):format(id, spellReadable(id) and "" or L[" (restricted)"])
		end
		if alert.def.kind == "weapon" then
			local function describe(invSlot)
				if not slotHasWeapon(invSlot) then return L["no weapon"] end
				local imbued, families = slotImbued(invSlot)
				if imbued == nil then return L["not readable"] end
				if not imbued then return L["not enchanted"] end
				local names = {}
				for _, family in ipairs(ns.IMBUES) do
					if families and families[family] then names[#names + 1] = ns.IMBUE_NAMES[family] end
				end
				if families and families.other then names[#names + 1] = L["another enchant"] end
				return L["enchanted"] .. (#names > 0 and (" (" .. table.concat(names, ", ") .. ")") or "")
			end
			msg(L["  Main hand: %s, off hand: %s (checked: %s), condition met right now: %s."],
				describe(16), describe(17), yesNo(settings.offhand), yesNo(conditionMet(alert)))
			if (settings.mainImbue or "") ~= "" or (settings.offImbue or "") ~= "" then
				msg(L["  Expected: main hand %s, off hand %s."], ns.imbueName(settings.mainImbue), ns.imbueName(settings.offImbue))
			end
		else
			msg(L["  Aura IDs: %s"], table.concat(ids, ", "))
		end
		if alert.def.custom then
			msg(L["  Custom alert: kind %s, unit %s, filter %s, aura name \"%s\"."],
				KIND_NAMES[alert.def.kind], alert.def.unit == "player" and L["Player"] or L["Target"], alert.def.filter, tostring(settings.auraName))
		end
		if alert.def.kind == "ready" then
			local id, ready, range = readySpell(alert), spellReady(alert), spellInRange(alert)
			msg(L["  Spell ID %s, ready: %s, in range: %s, target needed: %s, range needed: %s."],
				tostring(id or L["unknown"]), ready == nil and L["unknown"] or yesNo(ready), range == nil and L["unknown"] or yesNo(range),
				yesNo(settings.needTarget), yesNo(settings.needRange))
			msg(L["  Lead time: %.1f s (%s)."], settings.lead or 0,
				(C_Spell and C_Spell.GetSpellCooldownDuration) and L["supported by the game"] or L["not possible in this client"])
			local partner = partnerOf(alert)
			if partner then
				msg(L["  Stands behind \"%s\" (wants to show right now: %s)."], partner.def.title, yesNo(partnerWants(partner)))
			end
		end
		if settings.reachDim then
			local band, _, name = ns.reachBand(), ns.reachSpell()
			msg(L["  Fainter with distance: step %s of 4 right now (1 = melee, 2 = 20 yards, 3 = %s, 4 = beyond), full strength up to step %d, strength now %d%%."],
				band and tostring(band) or "-", tostring(name or L["unknown"]), ns.ownBand(alert), math.floor(ns.reachAlpha(alert) * 100 + 0.5))
		end
		if (settings.specs or "") ~= "" then
			local spec = ns.currentSpec()
			msg(L["  Only as: %s (your specialization right now: %s)."], ns.specText(alert), spec and ns.SPEC_NAMES[spec] or L["unknown"])
		end
		if alert.def.kind == "weapon" then
			-- schon oben ausgegeben
		elseif alert.def.kind == "stacks" then
			local stacks = readStacks(alert)
			msg(L["  Threshold %d, stacks read directly: %s."], settings.threshold, stacks and tostring(stacks) or L["unknown"])
			if ns.Studio then
				msg(ns.Studio.L("  Native stack display built %s, range opacity %d%%.", "  Native Stapelanzeige aufgebaut %s, Deckkraft nach Reichweite %d%%."),
					yesNo(alert.current and alert.current.container and not alert.initError), math.floor(ns.reachAlpha(alert) * 100 + 0.5))
			end
		else
			msg(L["  In combat only: %s, spell known: %s, condition met right now: %s."],
				yesNo(settings.combatOnly), yesNo(spellKnown(alert)), yesNo(conditionMet(alert)))
			local usable = spellUsable(alert)
			local aggro = hasAggro()
			if (settings.behind or "") ~= "" then
				local hidden, by = standsBehind(alert)
				msg(L["  Order: stands behind %s (right now: %s)."], settings.behind, hidden and (L["yes, behind \""] .. by.def.title .. "\"") or L["no"])
			end
			msg(L["  In combat only with aggro: %s (aggro right now: %s)."], yesNo(settings.needAggro), aggro == nil and L["unknown"] or yesNo(aggro))
			if settings.needPlayer then msg(L["  Only against players: yes (target is a player right now: %s)."], yesNo(targetIsPlayer())) end
			if settings.noPlayer then msg(L["  Not against players: yes (target is a player right now: %s)."], yesNo(targetIsPlayer(false))) end
			if alert.def.kind == "ready" then
				local enemies, method = nearbyEnemies(settings.enemyRange)
				if alert.def.spreadOf and alerts[alert.def.spreadOf] then
					local open = ns.undottedEnemies(alerts[alert.def.spreadOf], settings.enemyRange)
					msg(L["  Switch target: enemies within %d yd without your debuff by the addon's clock: %s (shows right now: %s)."], settings.enemyRange or 20,
						open == nil and L["cannot be determined, enemy nameplates must be switched on"] or tostring(open), yesNo(ns.spreadWanted(alert)))
				end
				msg(L["  Only with %d or more enemies within %d yd: %s (counted right now: %s%s)."], settings.minEnemies or 3, settings.enemyRange or 10, yesNo(settings.needEnemies),
					enemies == nil and L["cannot be determined, enemy nameplates must be switched on"] or tostring(enemies),
					method and (L[", measured by: "] .. ENEMY_METHODS[method]) or "")
				local fireTotem = ns.Totems and ns.Totems.IsActive(1)
				msg(L["  Only while a fire totem stands: %s (right now: %s)."], yesNo(settings.needFireTotem), fireTotem == nil and L["unknown"] or (fireTotem and L["standing"] or L["none"]))
				if settings.totemHint then msg(L["  Without a fire totem the totem picture shows instead: yes (showing it right now: %s)."], yesNo(alert.hinting == true)) end
				local casting = targetCasting()
				msg(L["  Only while the target casts: %s (right now: %s)."], yesNo(settings.needCasting), casting == nil and L["the game does not tell"] or (casting and L["casting"] or L["not casting"]))
				if settings.castFirst then msg(L["  Priority while the target casts: %s (right now: %s)."], yesNo(true), yesNo(ns.castPriority(alert))) end
				if (settings.maxMana or 0) > 0 then msg(L["  Only with at most %d %% mana: %s."], settings.maxMana, ns.manaCurve(alert) and L["supported by the game"] or L["not possible in this client"]) end
				if (settings.minMana or 0) > 0 then
					local lifted = (settings.manaEnemies or 0) > 0 and (nearbyEnemies(settings.enemyRange) or 0) >= settings.manaEnemies
					msg(L["  Only with at least %d %% mana: %s."], settings.minMana, (lifted or ns.manaCurve(alert)) and L["supported by the game"] or L["not possible in this client"])
					if (settings.manaEnemies or 0) > 0 then msg(L["  From %d enemies the mana minimum does not apply (right now: %s)."], settings.manaEnemies, yesNo(lifted)) end
				end
			end
			if ns.inverted(alert) then msg(L["  Reversed display: it shows while the aura is there, or while the spell is cooling down. Conditions on mana, target health, enemies and priority do not apply."]) end
			if alert.def.kind == "missing" and (settings.maxTargets or 0) > 0 then
				local _, carrying = ns.undottedEnemies(alert, 20)
				msg(L["  On at most %d targets (enemies carrying it right now by the addon's clock: %s)."], settings.maxTargets,
					carrying == nil and L["cannot be determined, enemy nameplates must be switched on"] or tostring(carrying))
			end
			if alert.def.kind == "missing" then
				local ready = spellReady(alert)
				msg(L["  Not during the cooldown: %s (ready right now: %s), lead time %.1f s."],
					yesNo(settings.needReady), ready == nil and L["unknown"] or yesNo(ready), settings.lead or 0)
				local refresh, duration = settings.refresh or 0, settings.auraDuration or 0
				if alert.def.talentDuration then
					local rank = ns.talentRank(alert.def.talentDuration.spell, alert.def.talentDuration.node)
					msg(L["  Aura duration %s s; talent that extends it: rank %s."], tostring(duration), rank and tostring(rank) or L["unknown"])
				end
				if refresh <= 0 then
					msg(L["  Early refresh: off."])
				elseif duration <= 0 then
					msg(L["  Early refresh: from %.1f s remaining, but the aura duration is unknown (/sha set %s duration 12)."], refresh, alert.key)
				else
					local remaining = refreshRemaining(alert)
					msg(L["  Early refresh: from %.1f s remaining, aura duration %.1f s, own clock: %s."], refresh, duration,
						remaining == nil and L["not running"] or remaining > 0 and (L["%.1f s left"]):format(remaining) or L["expired"])
				end
			end
			msg(L["  Only with enough mana: %s (usable right now: %s), target health at least: %s."],
				yesNo(settings.needUsable), usable == nil and L["unknown"] or yesNo(usable),
				settings.minHealth > 0 and (settings.minHealth .. " %" .. (healthCurve(alert) and "" or L[", not possible in this client"])) or L["off"])
			if settings.bossAlways and alert.def.unit == "target" then
				local boss = targetIsBoss()
				msg(L["  Always against bosses: %s (target is a boss right now: %s)."], yesNo(true), boss == nil and L["unknown"] or yesNo(boss))
			end
			if (settings.bossEnemies or 0) > 0 then
				local boss = targetIsBoss()
				msg(L["  Against a boss only from %d enemies (target is a boss right now: %s)."], settings.bossEnemies, boss == nil and L["unknown"] or yesNo(boss))
			end
			if (settings.pauseSeconds or 0) > 0 and (settings.pauseAfter or "") ~= "" then
				msg(L["  Pause for %d s after %s, not from %d enemies (paused right now: %s)."], settings.pauseSeconds, settings.pauseAfter, settings.pauseEnemies or 0, yesNo(ns.pausedNow(alert)))
			end
			if (settings.eleEnemies or 0) > 0 then msg(L["  As Elemental only from %d enemies (your specialization right now: %s)."], settings.eleEnemies, tostring(ns.currentSpec() or L["unknown"])) end
			if (settings.frontEnemies or 0) > 0 then msg(L["  From %d enemies it does not stand back behind other alerts (right now: %s)."], settings.frontEnemies, yesNo(ns.frontNow(alert))) end
		end
	end
end

local function printHelp()
	msg(L["Commands (alerts: %s):"], alertKeys())
	print(L["  /sha - open or close the options window"])
	print(L["  /sha test [alert] - preview for 3 seconds, with the sound"])
	print(L["  /sha set <alert> <field> <value> - e.g. /sha set maelstrom threshold 4"])
	print(L["     Fields: enabled, threshold, size, alpha, texture, color, additive, pulse, icon, combatonly, needusable, needaggro, needplayer, noplayer, needtarget, needrange, needenemies, minenemies, enemyrange, needfiretotem, needcasting, castfirst, needready, lead, refresh, duration, yieldto, behind, placelike, minhealth, minmana, maxmana, bossalways, specs, reachdim, needreach, totemhint, offhand, mainimbue, offimbue, sound, soundfile, name"])
	print(L["     Display: display (icon, texture), iconzoom, iconborder, bordercolor, iconspell (spell ID, name, path or auto)"])
	print(L["     Reversed: invert (shows while the aura is there, or while the spell cools down), timer (time left below the graphic)"])
	print(L["     Layout: layout (center, bottom, top, left, right, sides, topbottom, around), count, distance, spread, rotate, angle, flip, perstack, x, y"])
	print(L["  /sha id <alert> <aura ID|-aura ID|reset> - add an aura ID, remove one (with a minus) or reset the IDs"])
	print(L["  /sha new [title] - create your own alert; /sha delete <alert> - delete one of your own alerts"])
	print(L["     Custom alerts: title, kind (active, missing, stacks, ready), unit (player, target), auratype (buff, debuff, mine), timer"])
	print(L["  /sha scan - list your buffs and your debuffs on the target with their IDs"])
	print(L["  /sha minimap [on|off] - show or hide the minimap button"])
	print(L["  /sha tour - guided tour through the options window"])
	print(L["  /sha hotkeys [on|off|bottomright|top|center ...] - show the key of the spell at the graphics; /sha totem hotkeys on for the cooldown icons"])
	print(L["  /sha reach [on|off] - show all alerts fainter while no target is in attack range (per alert: reachdim)"])
	print(L["  /sha fade <seconds> - let the graphics fade out after combat or without a target instead of vanishing (0 = off)"])
	print(L["  /sha strata background|low|medium|high - put all alerts behind or in front of other parts of the interface, e.g. unit frames"])
	print(L["  /sha supplies [test|move|<supply> on|off|<number>] - warnings when water, ankh and other supplies run low"])
	print(L["  /sha supplies <supply> combat|instances|inside|hide on|off, repeat <0-20>, interval <5-120> - per supply: in combat, in instances, only in instances, hide the text after the last sound, how often and how far apart the sound comes"])
	print(L["  /sha supplies <supply> spec ele,enh,resto|all - per supply: only in these specializations"])
	print(L["  /sha supplies new [text], <supply> items <names, IDs or links>, <supply> text <text>, delete <supply> - your own supplies"])
	print(L["  /sha shopping - an Auctionator shopping list of your raid consumables, of equal ones the cheapest; with hints where to get what is not sold"])
	print(L["  /sha buffs [on|off|options] - the buff bar: which raid consumables are missing on you, a click takes them"])
	print(L["  /sha news - what is new in the addon"])
	print(L["  /sha spec [auto|elemental|enhancement|restoration] - show your specialization or set it by hand"])
	print(L["  /sha spec ask - with a mixed build: the window that asks what you play"])
	print(L["  /sha profile - page for profiles and sharing; /sha profile save|load|delete <name>, /sha profile list"])
	print(L["  /sha export - the settings as text to pass on"])
	print(L["  /sha totem - settings of the totem bar; /sha totem <field> <value> or /sha totem reset"])
	print(L["  /sha font <auto|font name>, /sha font outline <auto|none|outline|thick>, /sha font timersize <number>"])
	print(L["  /sha status, /sha reset [alert]"])
	print(L["  /sha debug - record 30 seconds of diagnostics (then /reload), /sha debug clear deletes them"])
end

local commands = {}
commands.styles = function() ns.Proc.welcome(true) end
commands.procs = function() ns.ToggleOptions(true); ns.Proc.open(ns.alerts.maelstrom or ns.alerts[1],"help") end

commands.set = function(rest)
	local alertText, field, value = rest:match("^(%S+)%s+(%S+)%s*(.-)$")
	local alert = findAlert(alertText)
	local setter = field and FIELDS[field:lower()]
	if not alert then return msg(L["Unknown alert. Available: %s."], alertKeys()) end
	if not setter then return msg(L["Unknown field. /sha help shows the list."]) end
	local ok, problem = setter(alert, value or "")
	if not ok then return msg(problem) end
	local built = afterChange(alert)
	msg(L["%s: %s changed."], alert.def.title, field:lower())
	if alert.pendingBuild then
		msg(L["You are in combat, the change takes effect after combat."])
	elseif not built then
		msg(L["The display could not be built: %s"], tostring(alert.initError or L["no AuraContainer in this client"]))
	end
end

-- Entfernt eine ID und merkt sie sich, damit sie nicht gleich wieder gelernt wird.
function ns.removeSpellID(alert, id)
	if not alert.s.spellIDs[id] then return false end
	alert.s.spellIDs[id] = nil
	alert.s.blockedIDs[id] = true
	alert.known, alert.readySpell, alert.rotationID = nil, nil, nil
	return true
end

commands.id = function(rest)
	local alertText, value = (rest or ""):match("^(%S+)%s+(.-)%s*$")
	local alert = findAlert(alertText)
	if not alert or not value or value == "" then return msg(L["Example: /sha id flameshock 8050. Alerts: %s."], alertKeys()) end
	local word, removeText = value:match("^(%S+)%s+(%S+)$")
	if word and (word:lower() == "remove" or word:lower() == "del") then value = "-" .. removeText end
	if value:lower() == "reset" then
		alert.s.spellIDs = copyTable(alert.def.defaults.spellIDs)
		alert.s.blockedIDs = {}
	elseif value:sub(1, 1) == "-" then
		local id = tonumber(value:sub(2))
		if not id or not ns.removeSpellID(alert, math.floor(id)) then
			return msg(L["%s does not track the ID %s."], alert.def.title, value:sub(2))
		end
	else
		-- Erst alle IDs prüfen. Bei einem Tippfehler bleibt die Liste unverändert.
		local ids = {}
		for token in value:gmatch("[^,;%s]+") do
			local id = token:match("^%d+$") and tonumber(token)
			if not id or id < 1 or id > 2147483647 then return msg(L["Please enter an aura ID or reset."]) end
			ids[id] = true
		end
		if not next(ids) then return msg(L["Please enter an aura ID or reset."]) end
		for id in pairs(ids) do
			alert.s.spellIDs[id], alert.s.blockedIDs[id] = true, nil
		end
	end
	alert.readySpell, alert.known, alert.rotationID = nil, nil, nil
	afterChange(alert)
	msg(L["%s: aura IDs %s."], alert.def.title, table.concat(sortedSpellIDs(alert), ", "))
	return true
end

commands.scan = function()
	if aurasRestricted() then return msg(L["Auras are restricted right now (combat). Please scan out of combat."]) end
	local function tracked(spellID)
		for _, alert in ipairs(alerts) do
			if alert.s.spellIDs[spellID] then return "  <- " .. alert.def.title end
		end
		return ""
	end
	local function list(title, unit, filter)
		msg(title)
		local ok = forEachReadableAura(unit, filter, function(name, spellID, count)
			local stacks = (not isSecret(count) and type(count) == "number" and count > 0) and (" x" .. count) or ""
			print(("  %d  %s%s%s"):format(spellID, tostring(name), stacks, tracked(spellID)))
		end)
		if not ok then print(L["  not readable"]) end
	end
	list(L["Your buffs:"], "player", "HELPFUL")
	list(L["Your debuffs on the target:"], "target", "HARMFUL|PLAYER")
end

commands.test = function(rest)
	local alert = findAlert(rest) or alerts[1]
	if state.moving ~= alert then
		local test = {}
		alert.testing = test
		applyPreview(alert)
		getPreview(alert):Show()
		C_Timer.After(3, function()
			if alert.testing ~= test then return end
			alert.testing = false
			if state.moving ~= alert then getPreview(alert):Hide() end
		end)
	end
	ns.playSample(alert.s.soundFile)
	msg(L["Test for \"%s\": this is what the display looks like (3 seconds), with the sound."], alert.def.title)
end

commands.status = printStatus

commands.reset = function(rest)
	local only = findAlert(rest, true)
	if not only and rest ~= "" then return msg(L["Enter a unique alert key. Nothing changed."]) end
	for _, alert in ipairs(alerts) do
		if not only or only == alert then
			resetAlert(alert)
			afterChange(alert)
		end
	end
	if not only then
		-- Alles zurück: auch die Ebenen wieder in der Reihenfolge der Liste
		for _, alert in ipairs(alerts) do alert.s.layer = 0 end
		setLayerOrder(ns.layerOrder())
	end
	if not only and ns.Totems then
		ns.Totems.Reset()
		if ns.RefreshTotemOptions then ns.RefreshTotemOptions() end
	end
	if not only and ns.Supplies then ns.Supplies.Reset() end
	msg(only and (L["Settings for \""] .. only.def.title .. L["\" reset."]) or L["All settings reset."])
end

commands.new = function(rest)
	local alert = createCustomAlert(rest)
	updateEngineSounds()
	if ns.SelectAlert then ns.SelectAlert(alert, "aura") end
	msg(L["Custom alert \"%s\" created (key %s). Enter the name of the aura in the options window."], alert.def.title, alert.key)
end

commands.delete = function(rest)
	local alert = findAlert(rest, true)
	if not alert then return msg(L["Enter a unique alert key. Nothing changed."]) end
	if not alert.def.custom then return msg(L["\"%s\" is built in and can only be switched off, not deleted."], alert.def.title) end
	local title = alert.def.title
	deleteCustomAlert(alert)
	if ns.SelectAlert then ns.SelectAlert(alerts[1]) end
	msg(L["Custom alert \"%s\" deleted."], title)
end

-- Baut alles neu auf, was Text zeigt: Totem-Leiste, Restzeit, Stapelzahl.
local function refreshTexts()
	for _, alert in ipairs(alerts) do
		local shows = ns.showsTimer(alert) or (alert.def.kind == "stacks" and alert.s.icon)
		if shows and alert.current then flushBuild(alert) end
	end
	if ns.Totems then ns.Totems.Apply() end
	if ns.RefreshTotemOptions then ns.RefreshTotemOptions() end
	if ns.RefreshOptions then ns.RefreshOptions() end -- die Schrift steht auf der Seite "Allgemein"
	state.hotkeysDirty = true
end

-- /sha font <auto|Schriftname>, /sha font outline <auto|none|outline|thick>, /sha font timersize <Zahl>
commands.font = function(rest)
	local first, value = rest:match("^(%S*)%s*(.-)$")
	if first:lower() == "outline" then
		if not OUTLINE_NAMES[value:lower()] then return msg(L["Allowed: auto, none, outline, thick."]) end
		db.font.outline = value:lower()
	elseif first:lower() == "timersize" then
		local size = toNumber(value)
		if not size or size < 6 or size > 40 then return msg(L["Please enter a size from 6 to 40."]) end
		db.font.timerSize = math.floor(size + 0.5)
	elseif rest == "" then
		local path, flags = resolveFont()
		return msg(L["Font: %s (%s), outline: %s, timer size %d."], db.font.face, path, flags == "" and L["none (shadow)"] or flags, db.font.timerSize)
	else
		db.font.face = rest:lower() == "auto" and "auto" or rest
	end
	refreshTexts()
	msg(L["Font changed."])
end

-- 2.79.8: Einkaufsliste der Raid-Verbrauchsgüter für Auctionator
-- 2.79.10: /sha shopping öffnet das Einkaufsfenster; "/sha shopping chat" legt die Liste gleich an und nennt alles im Chat
commands.shopping = function(rest)
	local word = (rest or ""):lower()
	if word ~= "chat" and word ~= "list" and word ~= "liste" and ns.ShowShopping then
		-- mit einer Spezialisierung dahinter: deren Liste, etwa "shopping ele"
		local spec
		for _, key in ipairs(ns.SPECS or {}) do
			if #word >= 3 and key:sub(1, #word) == word then spec = key end
		end
		ns.ShowShopping(nil, spec)
	elseif ns.Supplies and ns.Supplies.CreateShoppingList then
		ns.Supplies.CreateShoppingList()
	end
end
commands.einkauf = commands.shopping

-- 2.79.11: /sha buffs schaltet die Buff-Leiste, "/sha buffs options" öffnet ihre Einstellungen
commands.buffs = function(rest)
	local B = ns.Buffs
	if not B then return end
	local word = (rest or ""):lower():match("^%s*(%S*)")
	if word == "options" or word == "optionen" or word == "config" then
		if ns.ShowBuffOptions then ns.ShowBuffOptions() end
		return
	end
	if word == "on" or word == "an" then
		B.SetEnabled(true)
	elseif word == "off" or word == "aus" then
		B.SetEnabled(false)
	else
		B.SetEnabled(not B.Enabled())
	end
	msg(B.Enabled() and L["Buff bar on. Drag it by the blue handle; a right-click on the handle opens its settings."] or L["Buff bar off."])
	if ns.RefreshBuffOptions then ns.RefreshBuffOptions() end
end
commands.buffbar = commands.buffs
-- 2.79.13: was es Neues gibt
commands.news = function() if ns.ShowNews then ns.ShowNews(true) end end
commands.neu = commands.news
commands.whatsnew = commands.news
commands.leiste = commands.buffs
commands.help = printHelp
commands.hilfe = printHelp

commands.options = function()
	if ns.ToggleOptions then ns.ToggleOptions() else printHelp() end
end
commands.config = commands.options

-- /sha fade <Sekunden>: Grafiken nach Kampfende oder Zielverlust über diese Zeit ausblenden (0 = sofort)
commands.fade = function(rest)
	local word = (rest or ""):match("^%s*(%S*)")
	if word ~= "" then
		local value = toNumber(word)
		if not value or value < 0 or value > 15 then return msg(L["Please enter a number from %s to %s."], 0, 15) end
		db.fadeOut = math.floor(value * 2 + 0.5) / 2
		if ns.RefreshOptions then ns.RefreshOptions() end
	end
	msg(L["Fade out after combat or without a target: %s."], db.fadeOut > 0 and (("%.1f s"):format(db.fadeOut):gsub("%.", L["."])) or L["(off)"])
end
commands.ausblenden = commands.fade

-- /sha strata <background|low|medium|high>: alle Alarme vor oder hinter andere Teile der Oberfläche legen
local STRATA_WORDS = {
	background = "BACKGROUND", hintergrund = "BACKGROUND", ["1"] = "BACKGROUND",
	low = "LOW", niedrig = "LOW", ["2"] = "LOW",
	medium = "MEDIUM", mittel = "MEDIUM", ["3"] = "MEDIUM",
	high = "HIGH", hoch = "HIGH", ["4"] = "HIGH",
}
function ns.setStrata(strata)
	if not ns.STRATA_NAMES[strata] then return false end
	db.strata = strata
	if inCombat() then
		for _, alert in ipairs(alerts) do
			if alert.current then alert.pendingBuild = true end
		end
	else
		applyLayers()
	end
	if ns.RefreshOptions then ns.RefreshOptions() end
	return true
end
commands.strata = function(rest)
	local word = (rest or ""):lower():match("^%s*(%S*)")
	if word ~= "" and not ns.setStrata(STRATA_WORDS[word]) then
		return msg(L["Unknown strata. Possible: background, low, medium, high."])
	end
	msg(L["All alerts lie in the strata: %s."], ns.STRATA_NAMES[strataOf()])
end
commands.schicht = commands.strata

-- /sha reach <on|off>: "außer Angriffsreichweite blasser" bei allen Alarmen auf einmal ein- oder ausschalten
commands.reach = function(rest)
	local word = (rest or ""):lower():match("^%s*(%S*)")
	if word ~= "" then
		local on, off = toBoolean(word, false), toBoolean(word, true)
		if on ~= off then return msg(L["Please enter on or off."]) end -- ein unbekanntes Wort würde nur umschalten
		local value = on
		for _, alert in ipairs(alerts) do alert.s.reachDim = value end
		updateConditions()
		if ns.RefreshOptions then ns.RefreshOptions() end
	end
	local count = 0
	for _, alert in ipairs(alerts) do
		if alert.s.reachDim then count = count + 1 end
	end
	local reach, _, name = ns.inReach(), ns.reachSpell()
	msg(L["Fainter out of attack range: switched on for %d of %d alerts. Measured by %s, target in range right now: %s."], count, #alerts, tostring(name or L["unknown"]), reach == nil and L["unknown"] or yesNo(reach))
end
commands.reichweite = commands.reach

-- /sha hotkeys [on|off|Lage]: die Taste des Zaubers an den Grafiken zeigen
local HOTKEY_WORDS = {
	bottomright = "BOTTOMRIGHT", untenrechts = "BOTTOMRIGHT", bottom = "BOTTOM", unten = "BOTTOM", bottomleft = "BOTTOMLEFT", untenlinks = "BOTTOMLEFT",
	left = "LEFT", links = "LEFT", topleft = "TOPLEFT", obenlinks = "TOPLEFT", top = "TOP", oben = "TOP", topright = "TOPRIGHT", obenrechts = "TOPRIGHT",
	right = "RIGHT", rechts = "RIGHT", center = "CENTER", mitte = "CENTER",
}
commands.hotkeys = function(rest)
	local word = (rest or ""):lower():gsub("[%s%-_]", "")
	if HOTKEY_WORDS[word] then
		db.hotkeyPlace = HOTKEY_WORDS[word]
		db.hotkeys = true
	else
		db.hotkeys = toBoolean(rest, db.hotkeys)
	end
	if ns.Hotkeys then ns.Hotkeys.Invalidate() end
	ns.refreshHotkeys()
	state.hotkeysDirty = nil
	msg(L["Hotkeys at the graphics: %s, place: %s."], db.hotkeys and L["visible"] or L["hidden"], ns.HOTKEY_PLACE_NAMES[db.hotkeyPlace])
	if ns.RefreshOptions then ns.RefreshOptions() end
end
commands.tasten = commands.hotkeys

-- /sha minimap [on|off]: Knopf an der Minimap zeigen oder verbergen
commands.minimap = function(rest)
	if not ns.Minimap then return end
	ns.Minimap.SetShown(toBoolean(rest, ns.Minimap.IsShown()))
	msg(L["Minimap button: %s."], ns.Minimap.IsShown() and L["visible"] or L["hidden"])
	if ns.RefreshOptions then ns.RefreshOptions(true) end
end

-- /sha spec [auto|elemental|enhancement|restoration]: Spezialisierung zeigen
-- oder von Hand festlegen, falls das Spiel sie nicht verrät.
-- Legt die Spezialisierung von Hand fest (nil: wieder aus den Talenten lesen).
-- Sie gilt für alle Alarme und Vorräte.
function ns.setSpecOverride(key)
	db.specOverride = (type(key) == "string" and ns.SPEC_NAMES[key]) and key or nil
	-- Bei einer Mischskillung gehört die Wahl zu dieser Verteilung: Sie gilt wieder, sobald die Talente
	-- wieder so stehen, und weicht, wenn sie anders stehen (siehe ns.checkSpecChoice).
	local shape = ns.specShape(select(2, ns.readSpec()))
	if shape then
		if type(db.specChoices) ~= "table" then db.specChoices = {} end
		db.specChoices[shape] = db.specOverride or "auto"
		db.specByBuild = db.specOverride and shape or nil
	else
		db.specByBuild = nil
	end
	state.spec = nil
	updateConditions()
	if ns.Supplies and ns.Supplies.Update then pcall(ns.Supplies.Update) end
	if ns.Buffs then pcall(ns.Buffs.Refresh) end
	if ns.RefreshShopping then pcall(ns.RefreshShopping) end
	if ns.RefreshOptions then ns.RefreshOptions() end
end

-- Mischskillung: Liegt in einem zweiten Baum mindestens halb so viel wie im stärksten, verraten die
-- Punkte nicht sicher, was gespielt wird. Liefert dann die Bäume, die in Frage kommen, der stärkste
-- zuerst, als Text ("enhancement>elemental") und als Liste; sonst nil.
function ns.specShape(points)
	if type(points) ~= "table" then return nil end
	local order = {}
	for index, count in ipairs(points) do
		if ns.SPECS[index] then order[#order + 1] = { key = ns.SPECS[index], count = tonumber(count) or 0, index = index } end
	end
	table.sort(order, function(a, b)
		if a.count ~= b.count then return a.count > b.count end
		return a.index < b.index
	end)
	local lead = order[1]
	if not lead or lead.count <= 0 then return nil end
	local names = { lead.key }
	for index = 2, #order do
		if order[index].count * 2 >= lead.count then names[#names + 1] = order[index].key end
	end
	if #names < 2 then return nil end
	return table.concat(names, ">"), names
end

-- Nach einem Talentwechsel (und einmal nach dem Einloggen): Bei einer Mischskillung gilt, was man für
-- diese Verteilung schon gewählt hat; ohne Wahl fragt ein Fenster. Bei einer klaren Skillung gilt wieder
-- der stärkste Baum. Was man bei klarer Skillung von Hand festgelegt hat, bleibt. force: in jedem Fall fragen.
function ns.checkSpecChoice(force)
	if not db then return false end
	if inCombat() then
		if ns.scheduleSpecChoice then ns.scheduleSpecChoice(5) end
		return false
	end
	local _, points = ns.readSpec()
	local shape, names = ns.specShape(points)
	if not force then
		if type(points) ~= "table" then return false end -- Talente gerade nicht lesbar: nichts anfassen
		if not shape then
			if db.specByBuild then ns.setSpecOverride(nil) end
			return false
		end
		if db.specOverride and ns.SPEC_NAMES[db.specOverride] and not db.specByBuild then return false end
		local answer = type(db.specChoices) == "table" and db.specChoices[shape] or nil
		if answer then
			local want = (answer ~= "auto" and ns.SPEC_NAMES[answer]) and answer or nil
			if want ~= db.specOverride or (want and db.specByBuild ~= shape) then ns.setSpecOverride(want) end
			return false
		end
	end
	if not ns.ShowSpecChoice then return false end
	ns.ShowSpecChoice(names, points, function(choice)
		ns.setSpecOverride(choice)
		local spec = ns.currentSpec()
		if choice then
			msg(L["Specialization set by hand: %s. /sha spec auto reads it from your talents again."], ns.SPEC_NAMES[choice])
		elseif spec then
			msg(L["Specialization: %s, read from your talents. /sha spec ask asks again."], ns.SPEC_NAMES[spec])
		end
	end)
	return true
end

-- Talente ändern sich Punkt für Punkt: erst fragen, wenn eine Weile Ruhe ist
function ns.scheduleSpecChoice(delay)
	state.specChoiceToken = (state.specChoiceToken or 0) + 1
	local token = state.specChoiceToken
	if not (C_Timer and C_Timer.After) then return end
	C_Timer.After(delay or 1.5, function()
		if token ~= state.specChoiceToken then return end
		state.spec = nil
		pcall(ns.checkSpecChoice)
	end)
end
function ns.specOverride() return db and db.specOverride and ns.SPEC_NAMES[db.specOverride] and db.specOverride or nil end

commands.spec = function(rest)
	local word = (rest or ""):lower():match("^%s*(%S*)")
	if word ~= "" then
		local match
		for _, spec in ipairs(ns.SPECS) do
			if #word >= 3 and spec:sub(1, #word) == word then match = spec end
		end
		if word == "ask" or word == "frage" or word == "fragen" then
			ns.checkSpecChoice(true)
			return
		elseif word == "auto" then
			ns.setSpecOverride(nil)
		elseif match then
			ns.setSpecOverride(match)
		else
			msg(L["Please enter auto, elemental, enhancement or restoration."])
			return
		end
	end
	if db.specOverride and ns.SPEC_NAMES[db.specOverride] then
		msg(L["Specialization set by hand: %s. /sha spec auto reads it from your talents again."], ns.SPEC_NAMES[db.specOverride])
		return
	end
	state.spec = nil
	local spec = ns.currentSpec()
	local points = state.specPoints
	local detail
	if type(points) == "table" then
		local parts = {}
		for index, count in ipairs(points) do
			parts[#parts + 1] = (ns.SPEC_NAMES[ns.SPECS[index] or ""] or ("#" .. index)) .. " " .. tostring(count)
		end
		detail = table.concat(parts, ", ")
	else
		detail = tostring(points)
	end
	if spec and state.specAssumed then
		msg(L["Specialization: no talent points spent yet, so %s is assumed."], ns.SPEC_NAMES[spec])
	elseif spec then
		msg(L["Specialization: %s (talent points: %s)."], ns.SPEC_NAMES[spec], detail)
	else
		msg(L["Specialization: not recognizable (%s). Alerts limited to a specialization show in every one then. /sha spec enhancement sets it by hand."], detail)
	end
end
commands.spezialisierung = commands.spec
commands.optionen = commands.options

-------------------------------------------------------------------------------
-- Der ganze Stand der Einstellungen, für Profile und den Austausch (Profiles.lua)
-------------------------------------------------------------------------------

function ns.takeSnapshot()
	return {
		alerts = copyTable(db.alerts),
		custom = copyTable(db.custom),
		studio = copyTable(db.studio or {}),
		totems = copyTable(db.totems or {}),
		font = copyTable(db.font),
		rotation = { rotationCount = db.rotationCount, rotationX = db.rotationX,
			rotationY = db.rotationY, rotationScale = db.rotationScale },
	}
end

-- Übernimmt aus fremden Daten nur, was ein Alarm kennt und was von der
-- richtigen Art ist. Alles andere füllt später die Voreinstellung.
local function cleanSettings(def, source)
	local result = {}
	if type(source) ~= "table" then return result end
	ns.Proc.clean(source,result)
	local function take(key, value)
		local wanted = source[key]
		if wanted == nil then
			-- fehlt: Voreinstellung
		elseif key == "spellIDs" or key == "blockedIDs" then
			if type(wanted) == "table" then
				result[key] = {}
				for id, on in pairs(wanted) do
					if type(id) == "number" and on == true then result[key][id] = true end
				end
			end
		elseif key == "color" or key == "iconBorderColor" then
			if type(wanted) == "table" and type(wanted[1]) == "number" and type(wanted[2]) == "number" and type(wanted[3]) == "number" then
				result[key] = { wanted[1], wanted[2], wanted[3] }
			end
		elseif key == "soundFile" then
			if type(wanted) == "string" or type(wanted) == "number" then result[key] = wanted end
		elseif type(wanted) == type(value) and type(wanted) ~= "table" then
			result[key] = wanted
		end
	end
	for key, value in pairs(def.defaults) do take(key, value) end
	-- Felder, die ein eingebauter Alarm nicht von sich aus hat, die sich aber
	-- per Befehl setzen lassen (Rangfolge, gemeinsame Lage, Spieler-Bedingung ...)
	for key, value in pairs(CUSTOM_DEFAULTS) do
		if def.defaults[key] == nil then take(key, value) end
	end
	return result
end

-- Ersetzt alle Einstellungen durch den Stand aus "snapshot". Die Tabellen der
-- eingebauten Alarme bleiben dieselben, damit jeder Verweis gültig bleibt.
function ns.applySnapshot(snapshot, localProfile)
	if not localProfile and type(snapshot) == "table" and type(snapshot.custom) == "table" and #snapshot.custom > 40 then
		return false, L["Text import supports up to 40 custom alerts. Nothing changed."]
	end
	if inCombat() then return false, L["That does not work in combat. Please try again after combat."] end
	if type(snapshot) ~= "table" or type(snapshot.alerts) ~= "table" then return false, L["There are no ShamanAlerts settings in it."] end
	local studio
	if ns.Studio and snapshot.studio ~= nil then
		studio = ns.Studio.Plan(snapshot.studio, false)
		if not studio then return false, L["Invalid advanced alerts"] end
	end
	setMoving(nil)
	for index = #alerts, 1, -1 do
		if alerts[index].def.custom then deleteCustomAlert(alerts[index], true) end
	end
	for _, def in ipairs(ALERT_DEFS) do
		local stored = db.alerts[def.key]
		for key in pairs(stored) do stored[key] = nil end
		for key, value in pairs(cleanSettings(def, snapshot.alerts[def.key])) do stored[key] = value end
	end
	if type(snapshot.custom) == "table" then
		for _, spec in ipairs(snapshot.custom) do
			local valid = type(spec) == "table" and type(spec.key) == "string" and spec.key:find("^custom%d+$") and not db.alerts[spec.key]
				and KIND_NAMES[spec.kind] and spec.kind ~= "weapon" and (spec.unit == "player" or spec.unit == "target")
			if valid then
				local copy = { key = spec.key, kind = spec.kind, unit = spec.unit, harmful = spec.harmful == true, mine = spec.mine == true,
					title = type(spec.title) == "string" and spec.title ~= "" and ns.shortName(spec.title, 60) or spec.key }
				table.insert(db.custom, copy)
				db.alerts[spec.key] = cleanSettings(customDef(copy), snapshot.alerts[spec.key])
			end
		end
	end
	if type(snapshot.rotation) == "table" then ns.loadRotation(snapshot.rotation) end
	if type(snapshot.font) == "table" then
		local font = snapshot.font
		db.font.face = type(font.face) == "string" and font.face ~= "" and font.face or "auto"
		db.font.outline = OUTLINE_NAMES[font.outline] and font.outline or "outline"
		db.font.timerSize = type(font.timerSize) == "number" and math.min(40, math.max(6, font.timerSize)) or 14
		db.font.hotkeySize = type(font.hotkeySize) == "number" and math.min(40, math.max(6, font.hotkeySize)) or db.font.timerSize
	end
	state.placement = nil -- die gemeinsame Lage richtet sich nach den neuen Werten
	rebuildAlertList()
	if ns.Totems and ns.Totems.Load and type(snapshot.totems) == "table" then ns.Totems.Load(snapshot.totems) end
	updateEngineSounds()
	for _, alert in ipairs(alerts) do
		alert.lastStacks, alert.castAt, alert.castTarget = nil, nil, nil
		alert.rotationID, alert.rotationKey, alert.dots, alert.visits, alert.shownAt, alert.lastTarget = nil, nil, nil, nil, nil, nil
		flushBuild(alert, true)
	end
	applyLayers()
	updateConditions()
	if studio then
		db.studio = studio
		ns.Studio.history, ns.Studio.redo = {}, {}
		ns.Studio.Restart()
		if ns.Studio.window then
			ns.Studio.window:Hide()
			ns.Studio.window.profileChanged = true
		end
	end
	if ns.RefreshTotemOptions then ns.RefreshTotemOptions() end
	if ns.RefreshOptions then ns.RefreshOptions(true) end
	return true
end

-- Schnittstelle für Options.lua
ns.alerts = alerts
ns.state = state
ns.msg = msg
ns.TEXTURES = TEXTURES
ns.TEXTURE_CATEGORIES = TEXTURE_CATEGORIES
ns.LAYOUTS = LAYOUTS
-- für Debug.lua
ns.studioEnemies = nearbyEnemies
ns.ALERT_DEFS = ALERT_DEFS

-- Reihenfolge im Fenster und bei /sha status: nach Themen, die Schocks
-- untereinander. Die letzte Gruppe ohne Schlüssel nimmt den Rest auf, also die
-- eigenen Alarme.
ns.ALERT_GROUPS = {
	{ name = L["Attacks & procs"], keys = { "maelstrom", "stormstrike", "firenova", "clearcast", "flurry", "sha_chainlightning", "sha_lightningbolt", "sha_devastation" } },
	{ name = L["Shocks"], keys = { "earthshock", "flameshock", "sha_flamespread", "frostshock", "interrupt", "purge", "sha_grounding", "race_warstomp" } },
	{ name = L["Shields & weapons"], keys = { "shield", "watershield", "weapon", "flametongue", "totemrange", "sha_cleanse", "sha_totemfire", "sha_totemearth", "sha_totemwater", "sha_totemair" } },
	{ name = L["Cooldowns"], keys = { "farseer", "swiftness", "manatide", "riptide", "sha_mastery", "use_manapotion", "use_manarune", "bloodfury", "berserking" } },
	{ name = L["Buffs from others"], keys = { "innervate", "powerinfusion", "protection", "freedom" } },
	{ name = L["Custom alerts"] },
}

-- Die Alarme nach Gruppen: { { name = ..., alerts = { ... } }, ... }. Leere Gruppen fehlen.
function ns.groupedAlerts()
	local placed, result = {}, {}
	for _, group in ipairs(ns.ALERT_GROUPS) do
		local entry = { name = group.name, alerts = {} }
		for _, key in ipairs(group.keys or {}) do
			local alert = alerts[key]
			if alert and not placed[alert] then
				entry.alerts[#entry.alerts + 1] = alert
				placed[alert] = true
			end
		end
		if not group.keys then
			for _, alert in ipairs(alerts) do
				if not placed[alert] then entry.alerts[#entry.alerts + 1] = alert end
			end
		end
		if #entry.alerts > 0 then result[#result + 1] = entry end
	end
	return result
end

-- Dieselbe Reihenfolge als einfache Liste
function ns.canLead(alert)
	return alert.def.kind == "missing" or PLAIN_KINDS[alert.def.kind] == true
end
function ns.alertSpellName(key)
	local alert = alerts[key]
	return alert and (alert.def.noteName or alert.def.title) or nil
end

function ns.sortedAlerts()
	local list = {}
	for _, group in ipairs(ns.groupedAlerts()) do
		for _, alert in ipairs(group.alerts) do list[#list + 1] = alert end
	end
	return list
end
ns.internals = {
	upgradeSettings = upgradeSettings, conditionMet = conditionMet, spellKnown = spellKnown, spellUsable = spellUsable, hasAggro = hasAggro,
	readySpell = readySpell, spellReady = spellReady, spellInRange = spellInRange, nearbyEnemies = nearbyEnemies, enemyReport = enemyReport, targetCasting = targetCasting, castReport = castReport,
	partnerOf = partnerOf, partnerWants = partnerWants, standsBehind = standsBehind, targetIsPlayer = targetIsPlayer, targetIsBoss = targetIsBoss, placeLeader = placeLeader, placeMates = placeMates, joinPlacement = joinPlacement, refreshRemaining = refreshRemaining, refreshDue = refreshDue, noteCast = noteCast,
}
ns.CUSTOM_KINDS = CUSTOM_KINDS
ns.PLAIN_KINDS = PLAIN_KINDS
ns.KIND_NAMES = KIND_NAMES
ns.resolveIcon = resolveIcon
ns.computeSpots = computeSpots
ns.studioGraphics = { bounds=previewBounds, create=newGraphic, style=styleGraphic, threshold=spotThreshold }
ns.SOUNDS = SOUNDS
ns.applyPreview = applyPreview
ns.setMoving = setMoving
ns.scheduleBuild = scheduleBuild
ns.flushBuild = flushBuild
ns.updateConditions = updateConditions
ns.flushScheduledBuilds = flushScheduledBuilds
ns.playAlertSound = playAlertSound
ns.soundModes = soundModes
ns.setSoundMode = setSoundMode
ns.setSoundFile = setSoundFile
ns.updateEngineSounds = updateEngineSounds
ns.onAuraChanged = onAuraChanged
ns.sortedSpellIDs = sortedSpellIDs
ns.commands = commands
ns.FIELDS = FIELDS
ns.afterChange = afterChange
ns.applyFont = applyFont
ns.procRelease = disableCurrent
function ns.procBuild(proxy)
	local stacks=proxy.def.kind=="stacks"
	if inCombat() or not ensureContainerSupport(stacks) then return false end
	local ok=pcall(stacks and ns.buildStackDisplay or buildPresence,proxy)
	if ok and not stacks and proxy.s.proc then
		ok=pcall(ns.Proc.attach,proxy,createLayoutFrame,spellFilter(proxy),CONTAINER_TEMPLATE..","..HOST_TEMPLATE)
	end
	if not ok or proxy.initError then disableCurrent(proxy);return false end
	ns.Proc.backupVisible(proxy,false)
	return true
end
ns.resolveFont = resolveFont
ns.fontChoices = fontChoices
ns.refreshTexts = refreshTexts
ns.OUTLINE_ORDER = OUTLINE_ORDER
ns.OUTLINE_NAMES = OUTLINE_NAMES

SLASH_SHAMANALERTS1 = "/sha"
SLASH_SHAMANALERTS2 = "/shamanalerts"
SLASH_SHAMANALERTS3 = "/mwa"
SlashCmdList.SHAMANALERTS = function(input)
	if not db then return end
	local command, rest = (input or ""):match("^%s*(%S*)%s*(.-)%s*$")
	command = (command or ""):lower()
	local handler = commands[command]
	if handler then
		handler(rest or "")
	elseif command == "" and ns.ToggleOptions then
		ns.ToggleOptions()
	else
		printHelp()
	end
end
