-- ShamanAlerts: Totem-Leiste
--
-- Zeigt die gestellten Totems mit ihrer Restzeit, als Symbole nebeneinander
-- oder als Balken untereinander. Die Leiste lässt sich frei platzieren.
--
-- Die Restzeit liefert Forever als "Dauer-Objekt" (GetTotemDuration). Das Addon
-- rechnet damit nicht selbst, sondern reicht es an eine Abklingzeit-Anzeige und
-- einen Balken weiter, die das Spiel herunterzählt. Das funktioniert auch im
-- Kampf.
--
-- An der Leiste hängt außerdem eine Reihe kleiner Symbole für Totems mit
-- Abklingzeit (Erdung, Erdbindung, Steinklaue ...): hell heißt bereit, grau mit
-- Zahl heißt Abklingzeit. Welche Zauber dort stehen, ist einstellbar.

local ADDON_NAME, ns = ...
local L = ns.L

local Totems = {}
ns.Totems = Totems

local ART = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Art\\"

-- Reihenfolge der Totem-Plätze im klassischen Spiel. "art" ist das gemalte
-- Totem, das einen leeren Platz und die Beispiele beim Platzieren darstellt.
local ELEMENTS = {
	{ name = L["Fire"], color = { 1, 0.42, 0.1 }, art = ART .. "totem_fire.png" },
	{ name = L["Earth"], color = { 0.62, 0.45, 0.25 }, art = ART .. "totem_earth.png" },
	{ name = L["Water"], color = { 0.25, 0.6, 1 }, art = ART .. "totem_water.png" },
	{ name = L["Air"], color = { 0.75, 0.9, 1 }, art = ART .. "totem_air.png" },
}

local DEFAULTS = {
	enabled = true,
	x = 2, y = -379, -- Mitte der Leiste, Abstand von der Bildschirmmitte
	style = "icons", -- "icons" = Symbole in einer Reihe, "bars" = Balken untereinander
	growth = "RIGHT", -- Reihenfolge der Plätze: RIGHT, LEFT, DOWN, UP
	iconSize = 32,
	fontSize = 12, -- wie die Abklingzeit-Zahlen der Aktionsleisten
	spacing = 6,
	barWidth = 120,
	showNames = false,
	markDuplicates = true,
	showEmpty = false, -- leere Plätze als blasses, graues Totem des Elements zeigen
	alpha = 1,
	cooldowns = true, -- Abklingzeiten wichtiger Totems als kleine Symbole an der Leiste
	cdSize = 28,
	cdSide = "TOP", -- wo die Symbole an der Leiste hängen: BOTTOM, TOP, LEFT, RIGHT
	cdPerRow = 0, -- nach so vielen Symbolen beginnt eine neue Reihe (0 = alle in einer)
	cdGap = 3, -- Abstand der Symbole untereinander
	cdItemRow = false, -- Gegenstände beginnen hinter den Zaubern eine eigene Reihe
	-- Namen aus dem Zauberbuch, durch Komma getrennt. Unbekannte Zauber bleiben weg.
	itemRevision = 1, -- die Gegenstände stehen schon in der Liste (siehe Totems.Init); ein geladenes Profil behält seine Liste
	-- Ab Werk leer: Welche Abklingzeiten die Reihe zeigt, wählt man selbst. Der
	-- Knopf "Voreinstellung" trägt den Vorschlag ein (Totems.preset).
	cdSpells = "",
	hotkeys = true, -- die Taste des Zaubers auf den Symbolen der Abklingzeit-Reihe zeigen
	hotkeySize = 0, -- Schriftgröße dieser Tasten (0 = passend zur Symbolgröße)
	locked = false, -- gesperrt lässt sich die Leiste nur verschieben, solange ihre Seite offen ist
}

-- In anderen Sprachen als Deutsch und Englisch kommen die Namen der drei
-- Totems aus dem Spiel selbst (über ihre IDs), damit die Reihe sicher gefunden wird.
local PRESET_ITEMS = ", #trinket1, #trinket2, #healpotion, #manapotion, #healthstone"
Totems.preset = L["Grounding Totem, Earthbind Totem, Mana Tide Totem"] .. PRESET_ITEMS
Totems.START_EMPTY = true -- die Abklingzeit-Reihe ist ab Werk leer
do
	local lookup = C_Spell and C_Spell.GetSpellName
	if lookup and ns.locale ~= "deDE" and ns.locale ~= "enUS" and ns.locale ~= "enGB" then
		local names = {}
		for _, id in ipairs({ 8177, 2484, 16190 }) do
			local ok, name = pcall(lookup, id)
			if ok and type(name) == "string" and name ~= "" then names[#names + 1] = name end
		end
		if #names == 3 then Totems.preset = table.concat(names, ", ") .. PRESET_ITEMS end
	end
end

local GROWTH_NAMES = { RIGHT = L["to the right"], LEFT = L["to the left"], DOWN = L["downwards"], UP = L["upwards"] }
local GROWTH_ORDER = { "RIGHT", "LEFT", "DOWN", "UP" }
local STYLE_NAMES = { icons = L["Icons"], bars = L["Bars"] }
local CD_SIDE_NAMES = { BOTTOM = L["below the bar"], TOP = L["above the bar"], LEFT = L["to its left"], RIGHT = L["to its right"] }
local CD_SIDE_ORDER = { "BOTTOM", "TOP", "LEFT", "RIGHT" }
local CD_GAP = 4 -- Abstand der Symbole untereinander
local CD_OFFSET = 6 -- Abstand zur Leiste
-- Für englische Clients: die Voreinstellung nennt die deutschen Namen.
local CD_ALIASES = {
	["totem der erdung"] = "Grounding Totem",
	["totem der erdbindung"] = "Earthbind Totem",
	["totem der steinklaue"] = "Stoneclaw Totem",
	["totem der manaflut"] = "Mana Tide Totem",
}

local settings
local frame
local slots = {}
local cdIcons = {} -- die Symbole der Abklingzeit-Reihe
local cdSpells = {} -- was sie gerade zeigen: { id, name, icon } oder ein Beispiel
local unlocked = false

local function isSecret(value)
	return issecretvalue ~= nil and issecretvalue(value) or false
end

local function slotCount()
	local count = (GetNumTotemSlots and GetNumTotemSlots()) or MAX_TOTEMS or 4
	if isSecret(count) or type(count) ~= "number" or count < 1 then count = 4 end
	return math.min(count, #ELEMENTS)
end

-------------------------------------------------------------------------------
-- Aufbau
-------------------------------------------------------------------------------

local function createSlot(index)
	local element = ELEMENTS[index]
	local slot = CreateFrame("Frame", nil, frame)
	slot:EnableMouse(false)

	-- gemaltes Totem des Elements für einen leeren Platz
	slot.empty = slot:CreateTexture(nil, "BACKGROUND")
	slot.empty:SetTexture(element.art)

	-- dünner dunkler Rahmen hinter Symbol und Balken
	slot.iconBorder = slot:CreateTexture(nil, "BACKGROUND", nil, -1)
	slot.iconBorder:SetColorTexture(0, 0, 0, 1)
	slot.icon = slot:CreateTexture(nil, "ARTWORK")
	slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

	-- Die Abklingzeit-Anzeige zählt die Restzeit als Zahl herunter.
	slot.cooldown = CreateFrame("Cooldown", nil, slot, "CooldownFrameTemplate")
	slot.cooldown:EnableMouse(false)
	slot.cooldown:SetDrawEdge(false)
	slot.cooldown:SetDrawBling(false)
	slot.cooldown:SetReverse(true)
	slot.cooldown:SetHideCountdownNumbers(false)
	-- Legacy icon layouts have no ticking status bar to notice expiration.
	slot.cooldown:SetScript("OnCooldownDone", function()
		if slot.iconEndsAt and GetTime()>=slot.iconEndsAt then
			slot.iconEndsAt=nil
			Totems.Update()
		end
	end)

	slot.bar = CreateFrame("StatusBar", nil, slot)
	slot.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
	slot.bar:SetStatusBarColor(element.color[1], element.color[2], element.color[3], 0.9)
	slot.bar:SetMinMaxValues(0, 1)
	slot.bar:SetValue(0)
	slot.barBackground = slot.bar:CreateTexture(nil, "BACKGROUND")
	slot.barBackground:SetPoint("TOPLEFT", slot.bar, "TOPLEFT", -1, 1)
	slot.barBackground:SetPoint("BOTTOMRIGHT", slot.bar, "BOTTOMRIGHT", 1, -1)
	slot.barBackground:SetColorTexture(0, 0, 0, 0.7)

	-- Texte liegen über Balken und Abklingzeit
	slot.textLayer = CreateFrame("Frame", nil, slot)
	slot.textLayer:SetAllPoints(slot)
	slot.textLayer:SetFrameLevel((slot:GetFrameLevel() or 0) + 5)
	slot.textLayer:EnableMouse(false)
	slot.tint = slot:CreateTexture(nil, "OVERLAY")
	slot.tint:SetAllPoints(slot.icon)
	slot.tint:SetColorTexture(1, 0, 0, .42)
	slot.tint:Hide()
	slot.warning = slot.textLayer:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	slot.warning:SetPoint("TOPRIGHT", slot.icon, "TOPRIGHT", 1, 2)
	slot.warning:SetTextColor(1, .24, .12)
	slot.warning:SetShadowColor(0, 0, 0, 1)
	slot.warning:SetShadowOffset(1, -1)
	slot.warning:SetText("!")
	slot.warning:Hide()
	slot.name = slot.textLayer:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	slot.name:SetWordWrap(false)
	slots[index] = slot
	return slot
end

-- Der Text, in den die Abklingzeit-Anzeige ihre Zahl schreibt
local function countdownText(cooldown)
	if cooldown.GetCountdownFontString then
		local text = cooldown:GetCountdownFontString()
		if text then return text end
	end
	if cooldown.GetRegions then
		for _, region in ipairs({ cooldown:GetRegions() }) do
			if region and region.GetObjectType and region:GetObjectType() == "FontString" then return region end
		end
	end
	return nil
end

-- Die Symbole der Abklingzeit-Reihe, verteilt auf Reihen: je Reihe die Nummern
-- ihrer Symbole. Eine neue Reihe beginnt, wenn die eingestellte Zahl je Reihe
-- voll ist, und auf Wunsch beim ersten Gegenstand hinter den Zaubern.
local function cooldownRows()
	local rows, row = {}, {}
	local per = tonumber(settings.cdPerRow) or 0
	local itemsBegun = false
	for index, spell in ipairs(cdSpells) do
		local newRow = per > 0 and #row >= per
		if settings.cdItemRow and spell.extra and not itemsBegun then
			itemsBegun = true
			if #row > 0 then newRow = true end
		end
		if newRow then
			rows[#rows + 1] = row
			row = {}
		end
		row[#row + 1] = index
	end
	if #row > 0 then rows[#rows + 1] = row end
	return rows
end
Totems.CooldownRows = cooldownRows

-- Größe, Lage und Aussehen aller Plätze nach den Einstellungen
local function layout()
	local size, spacing = settings.iconSize, settings.spacing
	local bars = settings.style == "bars"
	local count = slotCount()
	local slotWidth = bars and (size + 4 + settings.barWidth) or size
	local slotHeight = size
	-- Balken stehen immer untereinander oder übereinander.
	local growth = settings.growth
	if bars and (growth == "RIGHT" or growth == "LEFT") then growth = "DOWN" end
	local horizontal = growth == "RIGHT" or growth == "LEFT"
	local direction = (growth == "LEFT" or growth == "DOWN") and -1 or 1
	local stepX = horizontal and (slotWidth + spacing) or 0
	local stepY = horizontal and 0 or (slotHeight + spacing)
	local totalWidth = slotWidth + stepX * (count - 1)
	local totalHeight = slotHeight + stepY * (count - 1)

	frame:SetSize(totalWidth, totalHeight)
	frame:ClearAllPoints()
	frame:SetPoint("CENTER", UIParent, "CENTER", settings.x, settings.y)
	frame:SetAlpha(settings.alpha)

	for index = 1, #ELEMENTS do
		local slot = slots[index] or createSlot(index)
		if index > count then
			slot:Hide()
		else
			slot:Show()
			slot:SetSize(slotWidth, slotHeight)
			-- Der erste Platz liegt an dem Ende, von dem aus die Leiste wächst.
			local offsetX = (index - 1) * stepX * direction - (totalWidth - slotWidth) / 2 * direction
			local offsetY = (index - 1) * stepY * direction - (totalHeight - slotHeight) / 2 * direction
			slot:ClearAllPoints()
			slot:SetPoint("CENTER", frame, "CENTER", horizontal and offsetX or 0, horizontal and 0 or offsetY)

			slot.icon:ClearAllPoints()
			slot.icon:SetSize(size, size)
			slot.icon:SetPoint("LEFT", slot, "LEFT", 0, 0)
			slot.iconBorder:ClearAllPoints()
			slot.iconBorder:SetPoint("TOPLEFT", slot.icon, "TOPLEFT", -1, 1)
			slot.iconBorder:SetPoint("BOTTOMRIGHT", slot.icon, "BOTTOMRIGHT", 1, -1)
			slot.empty:ClearAllPoints()
			slot.empty:SetAllPoints(slot.icon)
			slot.cooldown:ClearAllPoints()
			slot.cooldown:SetAllPoints(slot.icon)
			slot.cooldown:SetDrawSwipe(not bars)

			slot.bar:SetShown(bars)
			slot.bar:ClearAllPoints()
			slot.bar:SetPoint("LEFT", slot.icon, "RIGHT", 4, 0)
			slot.bar:SetSize(settings.barWidth, size)

			slot.name:ClearAllPoints()
			if bars then
				slot.name:SetPoint("LEFT", slot.bar, "LEFT", 4, 0)
				slot.name:SetWidth(math.max(10, settings.barWidth - 44))
				slot.name:SetJustifyH("LEFT")
			else
				slot.name:SetPoint("TOP", slot.icon, "BOTTOM", 0, -2)
				slot.name:SetWidth(size + spacing + 20)
				slot.name:SetJustifyH("CENTER")
			end
			slot.name:SetShown(settings.showNames or bars)

			ns.applyFont(slot.name, math.max(6, settings.fontSize - 2))

			-- Die herunterzählende Zahl: mittig im Symbol oder rechts im Balken
			local timer = countdownText(slot.cooldown)
			if timer then
				ns.applyFont(timer, settings.fontSize)
				if timer:GetParent() ~= slot.textLayer then timer:SetParent(slot.textLayer) end
				timer:ClearAllPoints()
				if bars then
					timer:SetPoint("RIGHT", slot.bar, "RIGHT", -4, 0)
				else
					timer:SetPoint("CENTER", slot.icon, "CENTER", 0, 0)
				end
			end
		end
	end
end

-------------------------------------------------------------------------------
-- Abklingzeiten wichtiger Totems
-------------------------------------------------------------------------------

-- Die eingestellten Namen, ohne Leerraum und ohne Doppelte
local function cooldownNames()
	local names, seen = {}, {}
	for name in tostring(settings.cdSpells or ""):gmatch("[^,;\n]+") do
		name = name:match("^%s*(.-)%s*$")
		if name ~= "" and not seen[name:lower()] then
			seen[name:lower()] = true
			names[#names + 1] = name
		end
	end
	return names
end

-- Neben Zaubern stehen in der Reihe auch Gegenstände: die beiden Schmuckstücke,
-- der beste Heil- und Manatrank im Gepäck und der Gesundheitsstein. In den
-- Einstellungen stehen sie mit einem "#" vor ihrem Schlüssel zwischen den Zaubern.
-- Zu sehen ist ein Gegenstand nur, solange es ihn gibt (angelegt, im Gepäck).
local ITEM_SAMPLE = "Interface\\Icons\\INV_Misc_QuestionMark"
-- Gesundheitssteine aller Ränge, auch die verbesserten aus dem Talent des Hexenmeisters
local HEALTHSTONES = { 5512, 19004, 19005, 5511, 19006, 19007, 5509, 19008, 19009, 5510, 19010, 19011, 9421, 19012, 19013 }
local EXTRAS = {
	{ key = "#trinket1", name = L["Trinket 1"], slot = 13, sample = "Interface\\Icons\\INV_Jewelry_Talisman_07" },
	{ key = "#trinket2", name = L["Trinket 2"], slot = 14, sample = "Interface\\Icons\\INV_Jewelry_Talisman_08" },
	{ key = "#healpotion", name = L["Healing potion"], potion = "healing", sample = 929 },
	{ key = "#manapotion", name = L["Mana potion"], potion = "mana", sample = 3827 },
	{ key = "#healthstone", name = L["Healthstone"], stone = true, sample = 5512 },
}
for _, extra in ipairs(EXTRAS) do EXTRAS[extra.key] = extra end
Totems.EXTRAS = EXTRAS

local function bagCount(itemID)
	local count = ns.Supplies and ns.Supplies.itemCount and ns.Supplies.itemCount(itemID)
	return type(count) == "number" and count or 0
end

local function itemIcon(itemID)
	local lookup = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
	if type(lookup) ~= "function" then return ITEM_SAMPLE end
	local ok, icon = pcall(lookup, itemID)
	return (ok and icon ~= nil and not isSecret(icon) and icon) or ITEM_SAMPLE
end

-- Das Symbol eines Gegenstands für die Auswahl im Optionsfenster
local function extraSample(extra)
	if type(extra.sample) == "number" then return itemIcon(extra.sample) end
	return extra.sample or ITEM_SAMPLE
end

-- Was die Reihe für einen Gegenstand gerade zeigt, oder nil, wenn es ihn nicht gibt.
local function lookupExtra(extra)
	if extra.slot then
		if type(GetInventoryItemID) ~= "function" then return nil end
		local ok, item = pcall(GetInventoryItemID, "player", extra.slot)
		if not ok or isSecret(item) or type(item) ~= "number" then return nil end
		-- Nur Schmuckstücke, die man benutzen kann. Verrät das Spiel es nicht, zählt es als benutzbar.
		local useSpell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
		if type(useSpell) == "function" then
			local okSpell, spell = pcall(useSpell, item)
			if okSpell and spell == nil then return nil end
		end
		local icon
		if type(GetInventoryItemTexture) == "function" then
			local okIcon, texture = pcall(GetInventoryItemTexture, "player", extra.slot)
			if okIcon and texture ~= nil and not isSecret(texture) then icon = texture end
		end
		return { id = extra.key .. ":" .. item, extra = extra, item = item, name = extra.name, icon = icon or itemIcon(item) }
	elseif extra.potion then
		local item, count = nil, nil
		if ns.Supplies and ns.Supplies.BestPotion then item, count = ns.Supplies.BestPotion(extra.potion) end
		if not item then return nil end
		return { id = extra.key .. ":" .. item, extra = extra, item = item, count = count, name = extra.name, icon = itemIcon(item) }
	elseif extra.stone then
		for _, item in ipairs(HEALTHSTONES) do
			if bagCount(item) > 0 then return { id = extra.key .. ":" .. item, extra = extra, item = item, name = extra.name, icon = itemIcon(item) } end
		end
	end
	return nil
end

-- Sucht einen Zauber über seinen Namen. Das findet nur Zauber aus dem eigenen
-- Zauberbuch, unbekannte fallen also von selbst weg. Eine Zahl gilt als ID.
local function lookupSpell(name)
	local lookup = C_Spell and C_Spell.GetSpellInfo
	if not lookup then return nil end
	for _, candidate in ipairs({ tonumber(name) or name, CD_ALIASES[name:lower()] }) do
		local ok, info = pcall(lookup, candidate)
		if ok and type(info) == "table" and type(info.spellID) == "number" and not isSecret(info.spellID) then
			return info.spellID, info.name, info.iconID
		end
	end
	return nil
end

-- Liest die Liste neu aus dem Zauberbuch. Liefert true, wenn sie sich geändert hat.
local function refreshCooldownSpells()
	local list, seen = {}, {}
	if settings.cooldowns then
		for _, name in ipairs(cooldownNames()) do
			local extra = EXTRAS[name:lower()]
			if extra then
				local entry = lookupExtra(extra)
				if entry and not seen[extra.key] then
					seen[extra.key] = true
					list[#list + 1] = entry
				end
			else
				local id, spellName, icon = lookupSpell(name)
				if id and not seen[id] then
					seen[id] = true
					list[#list + 1] = { id = id, name = (not isSecret(spellName) and spellName) or name, icon = icon }
				end
			end
		end
		-- Beim Platzieren ohne bekannten Zauber: drei Beispiele, damit man die Reihe sieht
		if unlocked and #list == 0 then
			for index = 2, 4 do list[#list + 1] = { sample = index, name = ELEMENTS[index].name, icon = ELEMENTS[index].art } end
		end
	end
	local changed = #list ~= #cdSpells
	for index, spell in ipairs(list) do
		local old = cdSpells[index]
		if not old or old.id ~= spell.id or old.sample ~= spell.sample or old.count ~= spell.count
			or old.name ~= spell.name or isSecret(old.icon) or isSecret(spell.icon) or old.icon ~= spell.icon then
			changed = true
		end
	end
	cdSpells = list
	Totems.cdSpells = list
	return changed
end

local function createCooldownIcon(index)
	local icon = CreateFrame("Frame", nil, frame)
	icon:EnableMouse(false)
	icon.border = icon:CreateTexture(nil, "BACKGROUND")
	icon.border:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
	icon.border:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
	icon.border:SetColorTexture(0, 0, 0, 1)
	icon.icon = icon:CreateTexture(nil, "ARTWORK")
	icon.icon:SetAllPoints(icon)
	icon.cooldown = CreateFrame("Cooldown", nil, icon, "CooldownFrameTemplate")
	icon.cooldown:SetAllPoints(icon)
	icon.cooldown:EnableMouse(false)
	icon.cooldown:SetDrawEdge(false)
	icon.cooldown:SetHideCountdownNumbers(false)
	-- Läuft die Abklingzeit ab, wird das Symbol wieder hell.
	icon.cooldown:SetScript("OnCooldownDone", function()
		if not icon.resetting and icon.binding then
			icon.timerStart,icon.timerLength=nil,nil
			Totems.UpdateCooldowns(index)
		end
	end)
	-- Die Taste des Zaubers steht oben rechts, über der Abklingzeit-Anzeige.
	icon.textLayer = CreateFrame("Frame", nil, icon)
	icon.textLayer:SetAllPoints(icon)
	icon.textLayer:EnableMouse(false)
	if icon.textLayer.SetFrameLevel and icon.cooldown.GetFrameLevel then icon.textLayer:SetFrameLevel((icon.cooldown:GetFrameLevel() or 1) + 2) end
	icon.hotkey = icon.textLayer:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	icon.hotkey:SetPoint("TOPRIGHT", icon, "TOPRIGHT", 1, -1)
	-- Bei Gegenständen unten rechts: wie viele davon im Gepäck sind
	icon.count = icon.textLayer:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	icon.count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 1)
	cdIcons[index] = icon
	return icon
end

-- Größe und Lage der Reihe: mittig an einer Seite der Leiste
local function setHotkey(icon, spell)
	local key
	if settings.hotkeys and not spell.sample and ns.Hotkeys then
		if spell.extra then
			if spell.item then key=ns.Hotkeys.ForItems({spell.item},spell.extra.slot) end
		else
			key=ns.Hotkeys.ForSpell(spell.id,spell.name)
		end
	end
	icon.hotkey:SetText(key or "")
end

local function layoutCooldowns()
	local size, count = settings.cdSize, #cdSpells
	local side = settings.cdSide
	local gap = settings.cdGap or CD_GAP
	-- wo jedes Symbol steht: seine Reihe, sein Platz darin und wie lang die Reihe ist
	local rows, place = cooldownRows(), {}
	for line, row in ipairs(rows) do
		for position, index in ipairs(row) do place[index] = { line = line, position = position, length = #row } end
	end
	-- Totem-Namen stehen unter den Symbolen der Leiste: Platz lassen.
	local namesBelow = settings.showNames and settings.style ~= "bars"
	for index = 1, math.max(count, #cdIcons) do
		local icon = cdIcons[index] or createCooldownIcon(index)
		-- Ein wiederverwendeter Platz darf keinen fremden Timer anzeigen.
		local spell = cdSpells[index]
		local binding = spell and (spell.id or ("sample:" .. spell.sample))
		if icon.binding ~= binding or icon.ownerSettings ~= settings then
			icon.binding, icon.running = nil, nil
			icon.timerStart,icon.timerLength=nil,nil
			icon.cooldown:Clear()
			icon.icon:SetDesaturated(false)
			icon.icon:SetAlpha(1)
			icon.binding, icon.ownerSettings = binding, settings
		end
		if index > count then
			icon:Hide()
		else
			-- "along": Platz in der Reihe, jede Reihe für sich mittig. "out": wie weit die Reihe von der Leiste weg liegt.
			local at = place[index]
			local along = (at.position - 1) * (size + gap) - (at.length - 1) * (size + gap) / 2
			local out = (at.line - 1) * (size + gap)
			icon:SetSize(size, size)
			icon:ClearAllPoints()
			if side == "TOP" then
				icon:SetPoint("BOTTOM", frame, "TOP", along, CD_OFFSET + out)
			elseif side == "LEFT" then
				icon:SetPoint("RIGHT", frame, "LEFT", -(CD_OFFSET + out), -along)
			elseif side == "RIGHT" then
				icon:SetPoint("LEFT", frame, "RIGHT", CD_OFFSET + out, -along)
			else
				icon:SetPoint("TOP", frame, "BOTTOM", along, -(CD_OFFSET + (namesBelow and 14 or 0) + out))
			end
			icon.icon:SetTexture(spell.icon)
			if spell.sample then icon.icon:SetTexCoord(0, 1, 0, 1) else icon.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
			icon.border:SetShown(not spell.sample)
			local timer = countdownText(icon.cooldown)
			if timer then ns.applyFont(timer, math.max(6, math.floor(settings.fontSize * size / settings.iconSize + 0.5))) end
			local keySize = settings.hotkeySize or 0
			ns.applyFont(icon.hotkey, keySize >= 6 and keySize or math.max(6, math.floor(size * 0.4 + 0.5)))
			if icon.hotkey.SetTextColor then icon.hotkey:SetTextColor(1, 1, 1) end -- weiß wie auf den Aktionsleisten
			setHotkey(icon, spell)
			ns.applyFont(icon.count, math.max(6, math.floor(size * 0.42 + 0.5)))
			if icon.count.SetTextColor then icon.count:SetTextColor(1, 1, 1) end
			icon.count:SetText(spell.count and spell.count > 1 and tostring(spell.count) or "")
			icon:Show()
		end
	end
	-- Der Hinweis beim Verschieben rückt über eine Reihe, die oben hängt.
	frame.label:ClearAllPoints()
	frame.label:SetPoint("BOTTOM", frame, "TOP", 0, 6 + ((side == "TOP" and count > 0) and (#rows * (size + gap) - gap + CD_OFFSET) or 0))
end

-- Läuft für den Zauber eine echte Abklingzeit? Die globale Abklingzeit zählt
-- nicht. Liefert zusätzlich, was die Anzeige herunterzählen soll: ein
-- Dauer-Objekt oder Start und Länge. nil heißt: Das Spiel verrät es nicht.
local function cooldownState(id)
	local lookup = C_Spell and C_Spell.GetSpellCooldown
	if not lookup then return nil end
	local ok, info = pcall(lookup, id)
	if not ok then return nil end
	if isSecret(info) then return nil end
	if info == nil then return false end
	if type(info) ~= "table" or isSecret(info.isEnabled) or info.isEnabled == false or info.isEnabled == 0 then return nil end
	local active, onGCD = info.isActive, info.isOnGCD
	if isSecret(active) or isSecret(onGCD) then return nil end
	local start, length = info.startTime, info.duration
	local readable = not isSecret(start) and not isSecret(length) and type(start) == "number" and type(length) == "number"
	if active == nil then
		-- ältere Schnittstelle: Start und Dauer als Zahlen
		if not readable then return nil end
		if length > 1.6 and start > 0 and start + length > GetTime() then return true, nil, start, length end
		return false
	end
	if not active or onGCD then return false end
	local getDuration = C_Spell.GetSpellCooldownDuration
	if getDuration then
		local durationOK, duration = pcall(getDuration, id)
		if durationOK and duration ~= nil then return true, duration end
	end
	if readable then return true, nil, start, length end
	return true
end

-- Die Abklingzeit eines Gegenstands: wie cooldownState. Verrät das Spiel die
-- Zahlen nicht, kommen sie als dritte und vierte Antwort ungelesen zurück, und
-- die Anzeige zählt sie selbst herunter.
local function itemCooldown(spell)
	local extra = spell.extra
	local ok, start, length
	if extra.slot then
		if type(GetInventoryItemCooldown) ~= "function" then return nil end
		ok, start, length = pcall(GetInventoryItemCooldown, "player", extra.slot)
	else
		local lookup = (C_Container and C_Container.GetItemCooldown) or (C_Item and C_Item.GetItemCooldown) or GetItemCooldown
		if type(lookup) ~= "function" or not spell.item then return nil end
		ok, start, length = pcall(lookup, spell.item)
	end
	if not ok then return nil end
	if isSecret(start) or isSecret(length) then return nil, nil, start, length end
	if type(start) == "number" and type(length) == "number" and start > 0 and length > 1.6 and start + length > GetTime() then return true, nil, start, length end
	return false
end

function Totems.UpdateCooldowns(only)
	if not frame or not frame:IsShown() or not settings.cooldowns then return end
	for index, spell in ipairs(cdSpells) do
		local icon = cdIcons[index]
		if icon and (not only or only == index or (only == "items" and spell.extra)) then
			local running, duration, start, length
			if spell.sample then
				-- Beispiel zum Platzieren: das mittlere Symbol läuft gerade ab
				if spell.sample == 3 then running, start, length = true, GetTime() - 5, 15 else running = false end
			elseif spell.extra then
				running, duration, start, length = itemCooldown(spell)
				-- geheime Zahlen: ungelesen an die Anzeige, das Symbol bleibt, wie es ist
				if running == nil and (isSecret(start) or start ~= nil) then
					icon.running,icon.timerStart,icon.timerLength = nil,nil,nil
					pcall(icon.cooldown.SetCooldown, icon.cooldown, start, length)
				end
			else
				running, duration, start, length = cooldownState(spell.id)
			end
			if running ~= nil then -- unbekannt: so lassen, wie es ist
				if running and duration then
					icon.timerStart,icon.timerLength=nil,nil
					icon.cooldown:SetCooldownFromDurationObject(duration)
				elseif running and start then
					-- Several events can report the same timer in a single frame.
					if icon.timerStart~=start or icon.timerLength~=length then
						icon.cooldown:SetCooldown(start, length)
						icon.timerStart,icon.timerLength=start,length
					end
				elseif icon.running ~= false then
					icon.timerStart,icon.timerLength=nil,nil
					icon.resetting = true
					icon.cooldown:Clear()
					icon.resetting = nil
				end
				if icon.running ~= running then
					icon.icon:SetDesaturated(running and true or false)
					icon.icon:SetAlpha(running and 0.6 or 1)
					icon.running = running
				end
			end
		end
	end
end

-------------------------------------------------------------------------------
-- Zustand der Totems
-------------------------------------------------------------------------------

local function showSample(slot, index)
	-- Beispiel zum Platzieren: läuft je Platz unterschiedlich lange
	local length = 30 + index * 15
	slot.icon:SetTexture(nil)
	slot.iconBorder:Hide()
	slot.empty:Show()
	slot.empty:SetDesaturated(false)
	slot.cooldown:SetCooldown(GetTime() - 5, length)
	slot.bar:SetMinMaxValues(0, length)
	slot.bar:SetValue(length - 5)
	slot.name:SetText(ELEMENTS[index].name)
	slot:SetAlpha(1)
end

-- Nur die ältere Schnittstelle liefert Zahlen statt eines selbst laufenden Timers.
local function tickBar(bar, elapsed)
	bar.elapsed = bar.elapsed + elapsed
	if bar.elapsed < 0.1 then return end
	bar.elapsed = 0
	local left = bar.endsAt - GetTime()
	bar:SetValue(math.max(0, left))
	if left <= 0 then
		bar:SetScript("OnUpdate", nil)
		bar.endsAt = nil
		Totems.Update()
	end
end

local placed = {} -- most recent own cast per element
local function updateSlot(index)
	local slot = slots[index]
	if not slot then return end
	slot.iconEndsAt=nil
	if slot.bar.endsAt then
		slot.bar:SetScript("OnUpdate", nil)
		slot.bar.endsAt = nil
	end
	if unlocked then return showSample(slot, index) end

	local active, name, start, length, icon, duration = false
	if GetTotemDuration then
		local ok, object = pcall(GetTotemDuration, index)
		duration = ok and object or nil
		active = duration ~= nil
		if active and GetTotemInfo then
			local infoOK, _, totemName, _, total, totemIcon = pcall(GetTotemInfo, index)
			if infoOK and not isSecret(total) and type(total)=="number" then length=total end
			if infoOK then name, icon = totemName, totemIcon end
		end
	elseif GetTotemInfo then
		-- Ältere Schnittstelle mit gewöhnlichen Zahlen
		local ok, has, totemName, startTime, totalTime, totemIcon = pcall(GetTotemInfo, index)
		if ok and not isSecret(has) and has and not isSecret(totalTime) and not isSecret(startTime)
			and type(totalTime) == "number" and type(startTime) == "number" and totalTime > 0 and startTime + totalTime > GetTime() then
			active, name, start, length, icon = true, totemName, startTime, totalTime, totemIcon
		end
	end

	if slot.activeTotem and not active then placed[index]=nil end
	slot.activeTotem = active
	slot.liveName = active and not isSecret(name) and type(name)=="string" and name~="" and name or nil
	slot.liveLength = length and length>0 and length or nil
	if active then
		slot.icon:SetTexture(icon)
		slot.iconBorder:Show()
		slot.empty:Hide()
		if duration then
			slot.cooldown:SetCooldownFromDurationObject(duration)
			if settings.style == "bars" and slot.bar.SetTimerDuration then
				local immediate = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
				local remaining = Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime
				pcall(slot.bar.SetTimerDuration, slot.bar, duration, immediate, remaining)
			end
		else
			if settings.style=="icons" then slot.iconEndsAt=start+length end
			slot.cooldown:SetCooldown(start, length)
			slot.bar:SetMinMaxValues(0, length)
			slot.bar:SetValue(math.max(0, start + length - GetTime()))
			if settings.style == "bars" then
				slot.bar.endsAt, slot.bar.elapsed = start + length, 0
				slot.bar:SetScript("OnUpdate", tickBar)
			end
		end
		slot.name:SetText(name or "")
		slot:SetAlpha(1)
	else
		slot.icon:SetTexture(nil)
		slot.cooldown:Clear()
		slot.bar:SetMinMaxValues(0, 1)
		slot.bar:SetValue(0)
		slot.name:SetText(settings.showEmpty and ELEMENTS[index].name or "")
		slot.iconBorder:Hide()
		slot.empty:Show()
		slot.empty:SetDesaturated(true) -- grau und blass: hier steht gerade kein Totem
		slot:SetAlpha(settings.showEmpty and 0.6 or 0)
	end
end

-- Steht auf dem Platz gerade ein Totem (1 = Feuer)? nil heißt: Das verrät das
-- Spiel nicht.
-- Totems, die einen sichtbaren Buff geben. Geht man außer Reichweite, verschwindet
-- der Buff; daran erkennt der Alarm "Außer Totem-Reichweite", dass man zu weit weg
-- ist. Je Element der erste Rang; die übrigen Ränge heißen gleich.
local TOTEM_SPELLS = {
	{ 3599, 1535, 8190, 8181, 8227 }, -- Feuer: Verbrennen, Feuernova, Magma, Frostwiderstand, Flammenzunge
	{ 8071, 2484, 8075, 5730, 8143 }, -- Erde: Steinhaut, Erdbindung, Stärke der Erde, Steinklaue, Erzittern
	{ 5394, 5675, 8166, 8170, 8184, 16190 }, -- Wasser: Heilender Fluss, Manaquelle, Gift, Krankheit, Feuerwiderstand, Manaflut
	{ 8177, 8512, 10595, 15107, 8835, 6495, 25908 }, -- Luft: Erdung, Windzorn, Naturwiderstand, Windmauer, Anmut der Luft, Wachposten, Beruhigende Winde
}
local BUFF_TOTEMS = { [8181] = true, [8071] = true, [8075] = true, [5394] = true, [5675] = true, [8184] = true, [10595] = true, [15107] = true, [8835] = true, [25908] = true }
Totems.BUFF_GRACE = 3 -- Sekunden nach dem Setzen, bis der Buff sicher da ist
-- Resolve known IDs without a name lookup. Retry only names that were
-- unavailable during login, even if other spells were already loaded.
local byID, byName, retryNames = {}, {}, 0
for element,ids in ipairs(TOTEM_SPELLS) do
	for _,id in ipairs(ids) do
		byID[id]={id=id,element=element,buff=BUFF_TOTEMS[id]==true}
	end
end
local function namedTotem(name)
	if not name or name=="" then return end
	local now=GetTime()
	local lookup=C_Spell and C_Spell.GetSpellName
	if lookup and now>=retryNames then
		retryNames=math.huge
		for id,t in pairs(byID) do
			if not t.loaded then
				local ok,label=pcall(lookup,id)
				if ok and not isSecret(label) and type(label)=="string" and label~="" then
					byName[label],t.loaded=t,true
				else
					retryNames=now+5
				end
			end
		end
	end
	return byName[name] or byName[name:gsub("%s+[IVX%d]+$","")]
end
local function castTotem(id)
	if isSecret(id) or type(id)~="number" then return end
	if byID[id] then return byID[id] end
	local lookup=C_Spell and C_Spell.GetSpellName
	if not lookup then return end
	local ok,name=pcall(lookup,id)
	if ok and not isSecret(name) and type(name)=="string" then return namedTotem(name) end
end

function Totems.NoteCast(spellID)
	local totem=castTotem(spellID)
	if not totem or totem.id==1535 then return false end
	placed[totem.element] = { id=totem.id, element=totem.element, buff = totem.buff, at = GetTime and GetTime() or 0 }
	return true
end

-- Steht gerade ein eigenes Totem, das einen Buff gibt, und ist es lange genug
-- da, dass der Buff angekommen sein müsste? true/false.
function Totems.BuffTotemStanding()
	local now = GetTime and GetTime() or 0
	for element = 1, 4 do
		local entry = placed[element]
		if entry then
			if Totems.IsActive(element) == false then
				placed[element] = nil
			elseif entry.buff and now - entry.at >= Totems.BUFF_GRACE then
				return true
			end
		end
	end
	return false
end

local function readActive(index)
	if GetTotemDuration then
		local ok, object = pcall(GetTotemDuration, index)
		if ok and not isSecret(object) then return object ~= nil end
	end
	if GetTotemInfo then
		local ok, has, _, start, totalTime = pcall(GetTotemInfo, index)
		if not ok or isSecret(has) or has==nil then return nil end
		if not has then return false end
		if isSecret(totalTime) or type(totalTime) ~= "number" then return has==true or nil end
		if type(start) == "number" and not isSecret(start) then return totalTime > 0 and start + totalTime > GetTime() end
		return totalTime > 0
	end
	return nil
end

-- The rotation and alerts share one snapshot per update. Spell keys are numeric.
local slotKeys = { "totem1", "totem2", "totem3", "totem4" }
function Totems.IsActive(index)
	local cache = ns.state and ns.state.readyCache
	local key = slotKeys[index]
	if not cache or not key then return readActive(index) end
	local active = cache[key]
	if active == "unknown" then return nil end
	if active ~= nil then return active end
	active = readActive(index)
	cache[key] = active == nil and "unknown" or active
	return active
end

-- Observe local group casts only. Foreign totem lifetimes are not exposed
-- by GetTotemInfo. Use our own readable duration or a bounded hint.
local excluded = { [8177]=true, [2484]=true, [8143]=true }
local effects = {
	[8075]={8076,8162,8163,10441,25362}, [8071]={8072,8156,8157,10403,10404,10405},
	[8835]={8836,10626,25360}, [5675]={5677,10491,10493,10494},
	[5394]={5672,6371,6372,10460,10461}, [8184]={8185,10534,10535},
	[8181]={8182,10476,10477}, [10595]={10596,10598,10599},
	[15107]={15108,15109,15110}, [25908]={25909},
}
local observer, members, casts = nil, {}, {}
local function roster()
	local group = {}
	if not settings or not settings.markDuplicates or not settings.enabled or not ns.state.isShaman
		or not GetNumGroupMembers or not UnitClass then return group end
	local raid = IsInRaid and IsInRaid()
	local me = raid and UnitInRaid and UnitInRaid("player")
	local own = me and GetRaidRosterInfo and select(3,GetRaidRosterInfo(me))
	if raid and (isSecret(own) or not own) then return group end
	for i=1,GetNumGroupMembers()-(raid and 0 or 1) do
		local unit = (raid and "raid" or "party")..i
		local sub = raid and select(3,GetRaidRosterInfo(i))
		if i~=me and (not raid or (not isSecret(sub) and sub==own))
			and select(2,UnitClass(unit))=="SHAMAN" and (not UnitIsConnected or UnitIsConnected(unit)) then
			local guid = UnitGUID and UnitGUID(unit)
			group[unit] = not isSecret(guid) and guid or unit
			-- The same raid member may be reported with a party token.
			if raid and UnitIsUnit then
				for j=1,4 do
					local same=UnitIsUnit(unit,"party"..j)
					if not isSecret(same) and same then group["party"..j]=group[unit] end
				end
			end
		end
	end
	return group
end
local function foreignAura(id)
	local get = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
	if not get or not effects[id] then return false end
	if C_Secrets and C_Secrets.ShouldAurasBeSecret then
		local ok,hidden=pcall(C_Secrets.ShouldAurasBeSecret)
		if not ok or isSecret(hidden) or hidden then return false end
	end
	for _,spell in ipairs(effects[id]) do
		local ok,aura = pcall(get,spell)
		if ok and not isSecret(aura) and type(aura)=="table" then
			local unit = aura.sourceUnit
			if not isSecret(unit) and members[unit] then return true end
		end
	end
	return false
end
local function duplicate(index,slot,now)
	if unlocked then return settings.markDuplicates and index==2 end
	if not slot.activeTotem or not next(members) then return false end
	local name = slot.liveName
	local t = namedTotem(name)
	if not t and (not name or (placed[index] and now-placed[index].at<2)) then t=placed[index] end
	if not t and name and retryNames>now and retryNames<math.huge then return false,retryNames end
	if not t or t.element~=index or excluded[t.id] then return false end
	local untilTime
	for _,rows in pairs(casts) do
		local other = rows[index]
		if other and other.id==t.id then
			local ends = other.at + (slot.liveLength or 30)
			if ends>now and (not untilTime or ends>untilTime) then untilTime=ends end
		end
	end
	if untilTime then return true,untilTime end
	if effects[t.id] then return foreignAura(t.id),nil,true end
	return false
end

-- Sleep between relevant events. A timer is needed only for a cast estimate
-- or a short burst of player aura events.
local nextExpiry, auraDue, watchingAuras
local function refreshMarks()
	local now = GetTime()
	local needsAura = false
	nextExpiry,auraDue=nil,nil
	for i,slot in ipairs(slots) do
		local mark,expires,watch=false
		if settings.enabled and settings.markDuplicates then mark,expires,watch=duplicate(i,slot,now) end
		if expires and (not nextExpiry or expires<nextExpiry) then nextExpiry=expires end
		if watch then needsAura=true end
		if slot.marked~=mark then
			slot.marked=mark
			slot.tint:SetShown(mark)
			slot.warning:SetShown(mark)
			slot.iconBorder:SetColorTexture(mark and 1 or 0,0,0,1)
			local c=ELEMENTS[i].color
			if mark then slot.bar:SetStatusBarColor(1,.08,.04,.95)
			else slot.bar:SetStatusBarColor(c[1],c[2],c[3],.9) end
		end
	end
	if not observer then return end
	if watchingAuras~=needsAura then
		watchingAuras=needsAura
		if needsAura then
			if observer.RegisterUnitEvent then observer:RegisterUnitEvent("UNIT_AURA","player")
			else observer:RegisterEvent("UNIT_AURA") end
			observer:RegisterEvent("PLAYER_REGEN_ENABLED")
		else
			observer:UnregisterEvent("UNIT_AURA")
			observer:UnregisterEvent("PLAYER_REGEN_ENABLED")
		end
	end
	observer:SetShown(nextExpiry~=nil)
end
local function observe(self,event,unit,castID,spellID)
	if event=="UNIT_AURA" or event=="PLAYER_REGEN_ENABLED" then
		if watchingAuras and not auraDue and (event~="UNIT_AURA" or unit=="player") then
			auraDue=GetTime()+.1
			self:Show()
		end
		return
	end
	if event=="UNIT_SPELLCAST_SUCCEEDED" then
		if isSecret(unit) or not members[unit] or isSecret(spellID) or type(spellID)~="number" then return end
		local key=members[unit]
		local t=castTotem(spellID)
		if not t or t.id==1535 then return end -- Fire Nova does not replace a fire totem.
		casts[key]=casts[key] or {}
		casts[key][t.element]={id=t.id,at=GetTime()}
	else
		if event=="PLAYER_ENTERING_WORLD" then casts={} end
		local ok,group=pcall(roster)
		members=ok and group or {}
		local keep={}
		for _,key in pairs(members) do keep[key]=casts[key] end
		casts=keep
		if next(members) then observer:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
		else observer:UnregisterEvent("UNIT_SPELLCAST_SUCCEEDED") end
	end
	refreshMarks()
end
local function trackGroup()
	if not observer and not ns.state.isShaman then return end
	if not observer then
		observer=CreateFrame("Frame")
		observer:SetScript("OnEvent",observe)
		observer:SetScript("OnUpdate",function()
			local now=GetTime()
			if (auraDue and now>=auraDue) or (nextExpiry and now>=nextExpiry) then refreshMarks() end
		end)
		Totems.observer=observer
	end
	for _,event in ipairs({"GROUP_ROSTER_UPDATE","UNIT_CONNECTION","PLAYER_ENTERING_WORLD"}) do
		if settings.enabled and settings.markDuplicates and ns.state.isShaman then observer:RegisterEvent(event)
		else observer:UnregisterEvent(event) end
	end
	observe(observer,"refresh")
end

function Totems.Update()
	if not frame then return end
	local visible = (settings.enabled and ns.state.isShaman) or unlocked
	frame:SetShown(visible and true or false)
	if not visible then return end
	for index = 1, slotCount() do updateSlot(index) end
	refreshMarks()
	Totems.UpdateCooldowns()
end

local applyMouse -- steht unten bei „Verschieben“

-- Nach jeder Änderung der Einstellungen
function Totems.Apply()
	if not frame then return end
	trackGroup()
	refreshCooldownSpells()
	layout()
	layoutCooldowns()
	applyMouse()
	Totems.Update()
end

-- Tastenbelegung oder Aktionsleisten haben sich geändert.
function Totems.RefreshHotkeys()
	if not frame or not frame:IsShown() or not settings.hotkeys then return end
	for index, spell in ipairs(cdSpells) do
		if cdIcons[index] then setHotkey(cdIcons[index], spell) end
	end
end

-------------------------------------------------------------------------------
-- Verschieben
-------------------------------------------------------------------------------

-- Ziehen lässt sich die Leiste, solange ihre Seite offen ist, und sonst, solange
-- sie nicht gesperrt ist.
local function canMove()
	return unlocked or not (settings and settings.locked)
end

applyMouse = function()
	if not frame then return end
	local movable = canMove()
	frame:SetMovable(movable)
	frame:EnableMouse(movable)
end

-- Entsperrt zeigt die Leiste Beispiel-Totems und lässt sich mit der Maus ziehen.
function Totems.SetUnlocked(value)
	if not frame then return end
	unlocked = value and true or false
	frame.label:SetShown(unlocked)
	frame.backdrop:SetShown(unlocked)
	Totems.Apply()
end

function Totems.IsUnlocked() return unlocked end

-------------------------------------------------------------------------------
-- Start, Befehle
-------------------------------------------------------------------------------

-------------------------------------------------------------------------------
-- Auswahl der Zauber im Optionsfenster: anklicken statt Namen tippen
-------------------------------------------------------------------------------

local QUESTION_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
-- Was zur Auswahl steht: die Totems der Voreinstellung, Schnelligkeit der Natur,
-- Elementarbeherrschung, Totem der Steinklaue und die Fähigkeiten der Völker.
local CHOICE_IDS = { 8177, 2484, 16190, 16188, 16166, 5730 }
local RACIAL_IDS = { 20572, 20554, 20549 }

local function spellIcon(id)
	local texture = C_Spell and C_Spell.GetSpellTexture
	local ok, icon = pcall(texture or error, id)
	return (ok and icon ~= nil and not isSecret(icon) and icon) or QUESTION_ICON
end

-- Name -> ID, die Namen in ihrer Reihenfolge und welche davon Rassenfähigkeiten sind
local function spellChoices()
	local map, order, racial = {}, {}, {}
	local lookup = C_Spell and C_Spell.GetSpellName
	local function add(id, isRacial)
		local ok, name = pcall(lookup or error, id)
		if ok and type(name) == "string" and name ~= "" and not isSecret(name) and not map[name:lower()] then
			map[name:lower()] = id
			order[#order + 1] = name
			if isRacial then racial[name:lower()] = true end
		end
	end
	for _, id in ipairs(CHOICE_IDS) do add(id, false) end
	for _, id in ipairs(RACIAL_IDS) do add(id, true) end
	return map, order, racial
end

-- Alles, was in der Leiste steht (in ihrer Reihenfolge), und dahinter, was sonst
-- noch zur Auswahl steht. Je Eintrag: key (so steht er in den Einstellungen),
-- name, id, icon, active und known (im Zauberbuch).
function Totems.SpellChoices()
	local list, seen = {}, {}
	local map, order, racial = spellChoices()
	local spellName = C_Spell and C_Spell.GetSpellName
	for _, name in ipairs(cooldownNames()) do
		local extra = EXTRAS[name:lower()]
		if extra then
			-- ein Gegenstand: "missing" heißt, dass es ihn gerade nicht gibt
			local live = lookupExtra(extra)
			list[#list + 1] = { key = extra.key, name = extra.name, icon = live and live.icon or extraSample(extra), active = true, item = true, missing = not live or nil }
			seen[extra.key] = true
		else
			local id, shown, icon = lookupSpell(name)
			local known = id ~= nil
			if not id then
				id = map[name:lower()] or tonumber(name)
				icon = id and spellIcon(id)
			end
			shown = (type(shown) == "string" and not isSecret(shown) and shown) or name
			if tonumber(shown) and spellName then
				local ok, real = pcall(spellName, tonumber(shown))
				if ok and type(real) == "string" and real ~= "" and not isSecret(real) then shown = real end
			end
			list[#list + 1] = { key = name, name = shown, id = id, icon = icon or QUESTION_ICON, active = true, known = known }
			seen[name:lower()] = true
			if id then seen[id] = true end
		end
	end
	for _, name in ipairs(order) do
		local id = map[name:lower()]
		if not seen[name:lower()] and not seen[id] then
			local known = lookupSpell(name) ~= nil
			-- Rassenfähigkeiten anderer Völker stehen nicht zur Auswahl.
			if known or not racial[name:lower()] then
				list[#list + 1] = { key = name, name = name, id = id, icon = spellIcon(id), active = false, known = known }
			end
		end
	end
	-- dahinter die Gegenstände, die noch nicht in der Leiste stehen
	for _, extra in ipairs(EXTRAS) do
		if not seen[extra.key] then
			list[#list + 1] = { key = extra.key, name = extra.name, icon = extraSample(extra), active = false, item = true }
		end
	end
	return list
end

-- Kurzer Verlauf je Leiste, nur für diese Sitzung und außerhalb der SavedVariables.
local spellHistory = setmetatable({}, { __mode = "k" })

function Totems.CanUndoSpells()
	local history = spellHistory[settings]
	return history ~= nil and history.current == settings.cdSpells and #history > 0
end

function Totems.UndoSpells()
	if not Totems.CanUndoSpells() then return end
	local history = spellHistory[settings]
	settings.cdSpells = table.remove(history)
	history.current = settings.cdSpells
	Totems.Apply()
	if ns.RefreshTotemOptions then ns.RefreshTotemOptions() end
end

local function storeSpells(names)
	local value = type(names) == "string" and names or table.concat(names, ", ")
	if value == settings.cdSpells then return end
	local history = spellHistory[settings]
	if not history or history.current ~= settings.cdSpells then
		history = {}
		spellHistory[settings] = history
	end
	if #history >= 10 then table.remove(history, 1) end
	history[#history + 1] = settings.cdSpells
	history.current, settings.cdSpells = value, value
	Totems.Apply()
	if ns.RefreshTotemOptions then ns.RefreshTotemOptions() end
end

local function spellIndex(names, key)
	key = tostring(key or ""):lower()
	for index, name in ipairs(names) do
		if name:lower() == key then return index end
	end
end

-- Nimmt einen Zauber in die Leiste auf oder aus ihr heraus.
function Totems.ToggleSpell(key)
	if type(key) ~= "string" or key == "" then return end
	local names = cooldownNames()
	local index = spellIndex(names, key)
	if index then table.remove(names, index) else names[#names + 1] = key end
	storeSpells(names)
end

-- Rückt einen Zauber der Leiste um einen Platz nach vorn (-1) oder hinten (1).
function Totems.MoveSpell(key, delta)
	local names = cooldownNames()
	local index = spellIndex(names, key)
	local target = index and index + delta
	if not target or target < 1 or target > #names then return end
	names[index], names[target] = names[target], names[index]
	storeSpells(names)
end

-- Hängt Zauber an, die nicht zur Auswahl stehen (Name oder ID, mehrere durch Komma).
-- Liefert, wie viele dazugekommen sind.
function Totems.AddSpells(text)
	local choiceMap = spellChoices()
	local names, added, seen = cooldownNames(), 0, {}
	-- Name und ID desselben Zaubers belegen nur einen Platz.
	local function identity(name)
		local key = name:lower()
		if EXTRAS[key] then return key end
		return lookupSpell(name) or choiceMap[key] or tonumber(name) or key
	end
	for _, name in ipairs(names) do seen[identity(name)] = true end
	for name in tostring(text or ""):gmatch("[^,;\n]+") do
		name = name:match("^%s*(.-)%s*$")
		local key = name ~= "" and identity(name)
		if key and not seen[key] and not spellIndex(names, name) then
			seen[key] = true
			names[#names + 1] = name
			added = added + 1
		end
	end
	if added > 0 then storeSpells(names) end
	return added
end

-- Trägt den Vorschlag ein: die drei Totems und die Gegenstände.
function Totems.PresetSpells()
	storeSpells(Totems.preset)
end

function Totems.Init(db)
	db.totems = type(db.totems) == "table" and db.totems or {}
	settings = db.totems
	-- Für die Tests: als stünde der Vorschlag ab Werk in der Reihe.
	DEFAULTS.cdSpells = Totems.START_EMPTY and "" or Totems.preset
	-- Seit 2.75 stehen ab Werk auch Gegenstände in der Reihe. Wer schon eine Liste
	-- hat, bekommt sie einmalig angehängt; eine leere Liste bleibt leer.
	if (tonumber(settings.itemRevision) or 0) < 1 then
		if type(settings.cdSpells) == "string" and settings.cdSpells ~= "" then
			local list = settings.cdSpells
			for _, extra in ipairs(EXTRAS) do
				if not list:lower():find(extra.key, 1, true) then list = list .. ", " .. extra.key end
			end
			settings.cdSpells = list
		end
		settings.itemRevision = 1
	end
	for key, value in pairs(DEFAULTS) do
		if settings[key] == nil or type(settings[key]) ~= type(value) then settings[key] = value end
	end
	if not GROWTH_NAMES[settings.growth] then settings.growth = DEFAULTS.growth end
	if not STYLE_NAMES[settings.style] then settings.style = DEFAULTS.style end
	if not CD_SIDE_NAMES[settings.cdSide] then settings.cdSide = DEFAULTS.cdSide end
	Totems.settings = settings

	if not frame then
		frame = CreateFrame("Frame", "ShamanAlertsTotemBar", UIParent)
		frame:SetFrameStrata("MEDIUM")
		frame:SetClampedToScreen(true)
		frame:RegisterForDrag("LeftButton")
		frame.backdrop = frame:CreateTexture(nil, "BACKGROUND")
		frame.backdrop:SetPoint("TOPLEFT", frame, "TOPLEFT", -4, 4)
		frame.backdrop:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 4, -4)
		frame.backdrop:SetColorTexture(1, 1, 1, 0.12)
		frame.backdrop:Hide()
		frame.label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		frame.label:SetPoint("BOTTOM", frame, "TOP", 0, 6)
		frame.label:SetText(L["Totem bar: drag to move"])
		frame.label:Hide()
		frame:SetScript("OnDragStart", function(self)
			if canMove() then
				self.dragging = true
				self:StartMoving()
			end
		end)
		frame:SetScript("OnDragStop", function(self)
			if not self.dragging then return end
			self.dragging = false
			self:StopMovingOrSizing()
			local centerX, centerY = self:GetCenter()
			local parentX, parentY = UIParent:GetCenter()
			if centerX and parentX then
				settings.x = math.floor(centerX - parentX + 0.5)
				settings.y = math.floor(centerY - parentY + 0.5)
			end
			Totems.Apply()
			if ns.RefreshTotemOptions then ns.RefreshTotemOptions() end
		end)
		frame:RegisterEvent("PLAYER_TOTEM_UPDATE")
		frame:RegisterEvent("PLAYER_ENTERING_WORLD")
		frame:RegisterEvent("SPELLS_CHANGED")
		frame:RegisterEvent("SPELL_UPDATE_COOLDOWN")
		-- Gepäck, Ausrüstung und die Abklingzeiten der Gegenstände
		for _, name in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BAG_UPDATE_COOLDOWN", "GET_ITEM_INFO_RECEIVED" }) do
			pcall(frame.RegisterEvent, frame, name)
		end
		if frame.RegisterUnitEvent then pcall(frame.RegisterUnitEvent, frame, "UNIT_SPELLCAST_SUCCEEDED", "player") end
		frame:SetScript("OnEvent", function(_, event, unit, _, spellID)
			if event == "UNIT_SPELLCAST_SUCCEEDED" then
				-- Ein gesetztes Totem: nach der Wartezeit den Reichweiten-Alarm neu prüfen
				if unit == "player" and Totems.NoteCast(spellID) then
					if next(members) then refreshMarks() end
					if C_Timer and C_Timer.After and ns.updateConditions then C_Timer.After(Totems.BUFF_GRACE + 0.1, ns.updateConditions) end
				end
				return
			end
			if event == "SPELLS_CHANGED" then retryNames=0 end
			if event == "PLAYER_ENTERING_WORLD" then placed={} end
			if event == "PLAYER_TOTEM_UPDATE" and ns.updateConditions then pcall(ns.updateConditions) end
			if event == "SPELL_UPDATE_COOLDOWN" or event == "BAG_UPDATE_COOLDOWN" then
				Totems.UpdateCooldowns(event == "BAG_UPDATE_COOLDOWN" and "items" or nil)
			elseif event == "SPELLS_CHANGED" or event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" or event == "GET_ITEM_INFO_RECEIVED" then
				if not settings.cooldowns or not (settings.enabled or unlocked) then return end
				local itemsOnly = event ~= "SPELLS_CHANGED"
				if itemsOnly and not settings.cdSpells:find("#", 1, true) then return end
				if refreshCooldownSpells() then
					layoutCooldowns()
					Totems.Update()
					if ns.RefreshTotemOptions then ns.RefreshTotemOptions() end
				else
					Totems.UpdateCooldowns(itemsOnly and "items" or nil)
				end
			elseif event == "PLAYER_ENTERING_WORLD" then
				Totems.Apply() -- beim Start ist das Zauberbuch manchmal noch leer
			else
				Totems.Update()
			end
		end)
	end
	Totems.Apply()
end

-- Ersetzt alle Einstellungen der Leiste, etwa beim Laden eines Profils.
-- Fehlendes und Werte der falschen Art fallen auf die Voreinstellung zurück.
function Totems.Load(values)
	if settings then spellHistory[settings] = nil end
	if not settings then return end
	for key in pairs(settings) do settings[key] = nil end
	for key, value in pairs(DEFAULTS) do
		local wanted
		if type(values) == "table" then wanted = values[key] end
		if wanted ~= nil and type(wanted) == type(value) then settings[key] = wanted else settings[key] = value end
	end
	if not GROWTH_NAMES[settings.growth] then settings.growth = DEFAULTS.growth end
	if not STYLE_NAMES[settings.style] then settings.style = DEFAULTS.style end
	if not CD_SIDE_NAMES[settings.cdSide] then settings.cdSide = DEFAULTS.cdSide end
	Totems.Apply()
end

function Totems.Reset()
	spellHistory[settings] = nil
	for key in pairs(settings) do settings[key] = nil end
	for key, value in pairs(DEFAULTS) do settings[key] = value end
	Totems.Apply()
end

local function toNumber(text)
	return tonumber(((text or ""):gsub(",", ".")))
end

local function toBoolean(text, current)
	text = (text or ""):lower()
	if text == "on" or text == "an" or text == "1" or text == "ja" then return true end
	if text == "off" or text == "aus" or text == "0" or text == "nein" then return false end
	return not current
end

local NUMBER_FIELDS = {
	size = { "iconSize", 16, 80 },
	fontsize = { "fontSize", 6, 40 },
	spacing = { "spacing", 0, 40 },
	barwidth = { "barWidth", 40, 400 },
	x = { "x", -4000, 4000 },
	y = { "y", -4000, 4000 },
	alpha = { "alpha", 0.1, 1 },
	cdsize = { "cdSize", 12, 60 },
	cdperrow = { "cdPerRow", 0, 20 },
	cdgap = { "cdGap", 0, 30 },
}
local BOOLEAN_FIELDS = { enabled = "enabled", names = "showNames", empty = "showEmpty", cooldowns = "cooldowns", hotkeys = "hotkeys", locked = "locked", lock = "locked", itemrow = "cdItemRow" }
local CD_SIDE_WORDS = { bottom = "BOTTOM", unten = "BOTTOM", top = "TOP", oben = "TOP", left = "LEFT", links = "LEFT", right = "RIGHT", rechts = "RIGHT" }

-- Setzt ein Feld aus dem Befehl /sha totem <Feld> <Wert>. Liefert false und einen Hinweis bei Fehlern.
function Totems.SetField(field, value)
	field = (field or ""):lower()
	if NUMBER_FIELDS[field] then
		local key, minimum, maximum = NUMBER_FIELDS[field][1], NUMBER_FIELDS[field][2], NUMBER_FIELDS[field][3]
		local number = toNumber(value)
		if not number or number < minimum or number > maximum then
			return false, (L["Please enter a number from %s to %s."]):format(minimum, maximum)
		end
		settings[key] = key == "alpha" and number or math.floor(number + 0.5)
	elseif BOOLEAN_FIELDS[field] then
		settings[BOOLEAN_FIELDS[field]] = toBoolean(value, settings[BOOLEAN_FIELDS[field]])
	elseif field == "style" then
		local wanted = (value or ""):lower()
		if wanted == "symbole" then wanted = "icons" elseif wanted == "balken" then wanted = "bars" end
		if not STYLE_NAMES[wanted] then return false, L["Allowed: icons or bars."] end
		settings.style = wanted
	elseif field == "growth" then
		local wanted = (value or ""):upper()
		if not GROWTH_NAMES[wanted] then return false, L["Allowed: right, left, down, up."] end
		settings.growth = wanted
	elseif field == "cdside" then
		local wanted = CD_SIDE_WORDS[(value or ""):lower()]
		if not wanted then return false, L["Allowed: bottom, top, left, right."] end
		settings.cdSide = wanted
	elseif field == "cdspells" then
		-- leer = wieder die Voreinstellung (ab Werk: keine Symbole)
		local list = (value or ""):match("^%s*(.-)%s*$")
		spellHistory[settings] = nil
		settings.cdSpells = list ~= "" and list or DEFAULTS.cdSpells
	else
		return false, L["Fields: enabled, style, growth, size, fontsize, spacing, barwidth, names, empty, alpha, x, y, cooldowns, cdsize, cdside, cdspells, hotkeys, locked."]
	end
	Totems.Apply()
	if ns.RefreshTotemOptions then ns.RefreshTotemOptions() end
	return true
end

function Totems.Status()
	local active = {}
	for index = 1, slotCount() do
		local has = false
		if GetTotemDuration then
			local ok, object = pcall(GetTotemDuration, index)
			has = ok and object ~= nil
		end
		active[#active + 1] = ELEMENTS[index].name .. (has and L[" standing"] or L[" empty"])
	end
	ns.msg(L["Totem bar: enabled %s, style %s, position %d/%d, interface for totem duration: %s."],
		settings.enabled and L["yes"] or L["no"], STYLE_NAMES[settings.style], settings.x, settings.y,
		GetTotemDuration and L["available"] or (GetTotemInfo and L["only the older one"] or L["missing"]))
	ns.msg("  %s.", table.concat(active, ", "))
	ns.msg(L["  Cooldowns: %s."], Totems.CooldownSummary())
end

-- Welche der eingestellten Zauber das Zauberbuch kennt, als Text
function Totems.CooldownSummary()
	if not settings.cooldowns then return L["switched off"] end
	local known = {}
	for _, name in ipairs(cooldownNames()) do
		local extra = EXTRAS[name:lower()]
		if extra then
			if lookupExtra(extra) then known[#known + 1] = extra.name end
		else
			local id, spellName = lookupSpell(name)
			if id then known[#known + 1] = (not isSecret(spellName) and spellName) or name end
		end
	end
	if #known == 0 then return L["none of the configured spells is in your spellbook"] end
	return table.concat(known, ", ")
end

Totems.slots = slots
Totems.ELEMENTS = ELEMENTS
Totems.GROWTH_NAMES = GROWTH_NAMES
Totems.GROWTH_ORDER = GROWTH_ORDER
Totems.STYLE_NAMES = STYLE_NAMES
Totems.CD_SIDE_NAMES = CD_SIDE_NAMES
Totems.CD_SIDE_ORDER = CD_SIDE_ORDER
Totems.DEFAULTS = DEFAULTS
Totems.cdIcons = cdIcons
Totems.cdSpells = cdSpells

ns.commands.totem = function(rest)
	local field, value = (rest or ""):match("^(%S*)%s*(.-)$")
	if field == "" then
		if ns.ToggleTotemOptions then return ns.ToggleTotemOptions() end
		return Totems.Status()
	end
	if field:lower() == "reset" then
		Totems.Reset()
		if ns.RefreshTotemOptions then ns.RefreshTotemOptions() end
		return ns.msg(L["Totem bar reset."])
	end
	local ok, problem = Totems.SetField(field, value)
	if ok then ns.msg(L["Totem bar: %s changed."], field:lower()) else ns.msg(problem) end
end
ns.commands.totems = ns.commands.totem
