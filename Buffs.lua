-- Buff-Leiste: die Raid-Verbrauchsgüter, die auf dem Charakter liegen sollten, als Reihe von Symbolen.
--
-- Je Stapelgruppe ein Platz (Fläschchen, Essen, die Gruppe aus den Verwüsteten Landen, Rum und je Gruppe der
-- Elixiere, Rollen und Jujus einer), nach der Liste der Sim für die Spezialisierung, oder nach den eigenen
-- Haken, wenn der Raid-Einkauf so eingestellt ist. Ein Platz zeigt, ob der Buff liegt, wie lange noch und
-- wie viel davon in den Taschen ist. Ein Klick nimmt ein, was fehlt; liegt der Buff schon, nimmt erst
-- Umschalt-Klick nach. Unter der Maus klappt aus, was sonst noch auf den Platz passt.
--
-- Dahinter je Waffenhand ein Platz für Öl oder Stein: Er zeigt, ob etwas auf der Waffe liegt (der
-- Waffenzauber des Schamanen zählt nicht, er liegt in WoW Forever daneben), und ein Klick trägt es auf.
--
-- Die Knöpfe sind sichere Knöpfe: Was sie einnehmen und wo sie stehen, lässt sich nur außerhalb des
-- Kampfes ändern. Im Kampf hält das Spiel die Auren zudem geheim; dann gilt der Stand von vorher.

local ADDON, ns = ...
local L = ns.L
local Supplies = ns.Supplies

local Buffs = {}
ns.Buffs = Buffs

local DEFAULTS = {
	enabled = false, show = "always", onlyMissing = false, hideEmpty = false, combatHide = false,
	size = 32, vertical = false, locked = false, x = 0, y = -200,
	weapons = true, -- auch Öl und Stein je Waffenhand
}
Buffs.DEFAULTS = DEFAULTS
Buffs.SHOW_ORDER = { "always", "missing", "mouseover" }
Buffs.SHOW_NAMES = { always = L["always"], missing = L["only while something is missing"], mouseover = L["only under the mouse"] }
local CAT_ORDER = { flask = 1, food = 2, hitfood = 3, zanza = 4, rum = 5, e = 6, weapon = 7 }
local CAT_NAMES = { flask = L["Flask"], food = L["Food"], hitfood = L["Food"], zanza = L["Blasted Lands"], rum = L["Rum"] }
local SPACING, HANDLE = 3, 12
local NEAR_END = 300 -- Sekunden: darunter nimmt ein einfacher Klick schon nach

local bar, handle, flyout, driver
local buttons, flyButtons = {}, {}
local slots, shown = {}, {}
local dirty, layoutPending, slotsStale = true, true, true
local remembered = {} -- Stand je Platz, solange das Spiel die Auren geheim hält
local spellNames = {}

local function settings()
	local all = Supplies.settings
	if type(all) ~= "table" then return nil end
	if type(all.bar) ~= "table" then all.bar = {} end
	for key, value in pairs(DEFAULTS) do
		if type(all.bar[key]) ~= type(value) then all.bar[key] = value end
	end
	return all.bar
end
Buffs.Settings = settings

local function inCombat()
	return InCombatLockdown and InCombatLockdown() or false
end

local function secret(value)
	return issecretvalue ~= nil and issecretvalue(value) or false
end

local function now()
	return GetTime and GetTime() or 0
end

local function itemIcon(id)
	local lookup = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
	if lookup then
		local ok, icon = pcall(lookup, id)
		if ok and icon then return icon end
	end
	return "Interface\\Icons\\INV_Misc_QuestionMark"
end

local function spellName(id)
	if spellNames[id] == nil then
		local name = C_Spell and C_Spell.GetSpellName and select(2, pcall(C_Spell.GetSpellName, id)) or nil
		spellNames[id] = (type(name) == "string" and name ~= "" and not secret(name)) and name or false
	end
	return spellNames[id] or nil
end

-------------------------------------------------------------------------------
-- Die Plätze
-------------------------------------------------------------------------------

local function slotKey(fx)
	return fx.c == "e" and ("e:" .. fx.g) or fx.c
end

-- Was zählt: wie beim Raid-Einkauf die Liste der Sim (oder davon nur, was angehakt ist), dazu in jedem
-- Fall, was man unter Vorräte, Raid-Verbrauchsgüter selbst dazugehakt hat, etwa Rum.
function Buffs.Wanted(class)
	return Supplies.ShoppingItems(class)
end

-- Für welche Spezialisierung die Leiste gerade gilt (Name), oder nil
function Buffs.SpecName()
	local spec = ns.currentSpec and ns.currentSpec() or nil
	return spec and ns.SPEC_NAMES and ns.SPEC_NAMES[spec] or nil
end

local sortedIDs
local function allIDs()
	if not sortedIDs then
		sortedIDs = {}
		for id in pairs(Supplies.RAID_FX) do sortedIDs[#sortedIDs + 1] = id end
		table.sort(sortedIDs)
	end
	return sortedIDs
end

-- Gibt "fx" jeden Wert der gewünschten Gegenstände des Platzes mindestens so hoch?
local function covers(fx, slot)
	local FX, any = Supplies.RAID_FX, false
	for _, id in ipairs(slot.wanted) do
		for stat, value in pairs(FX[id].s) do
			if (fx.s[stat] or 0) < value then return false end
			any = true
		end
	end
	return any
end

-- Die Plätze für die Waffen: je Hand mit einer Waffe, auf die laut Sim (oder eigener Wahl beim Waffenvorrat)
-- ein Öl oder Stein gehört. Nur für den eigenen Charakter; mit "nur was ich angehakt habe" im Raid-Einkauf
-- nur, wenn beim Waffenvorrat selbst Sorten gewählt sind (wie auf der Einkaufsliste).
function Buffs.WeaponSlots(class)
	local list = {}
	local s = settings()
	if not (s and s.weapons and Supplies.WeaponChoices) then return list end
	if class ~= nil and UnitClass and class ~= select(2, UnitClass("player")) then return list end
	if Supplies.ShoppingManual and Supplies.ShoppingManual() and not (Supplies.StockChosen and Supplies.StockChosen()) then return list end
	for _, hand in ipairs({ 16, 17 }) do
		local wanted, items = Supplies.WeaponChoices(hand)
		if wanted then
			list[#list + 1] = { key = "w" .. hand, cat = "weapon", hand = hand, wanted = wanted, items = items, has = {} }
		end
	end
	return list
end

-- Die Plätze der Leiste: { key, cat, wanted = { IDs }, items = { IDs zur Wahl, die gewünschten zuerst } }
function Buffs.Slots(class)
	local FX = Supplies.RAID_FX
	local list, byKey = {}, {}
	for _, id in ipairs(Buffs.Wanted(class)) do
		local fx = FX[id]
		if fx then
			local key = slotKey(fx)
			local slot = byKey[key]
			if not slot then
				slot = { key = key, cat = fx.c, wanted = {}, items = {}, has = {}, order = #list + 1 }
				byKey[key] = slot
				list[#list + 1] = slot
			end
			if not slot.has[id] then
				slot.has[id] = true
				slot.wanted[#slot.wanted + 1] = id
				slot.items[#slot.items + 1] = id
			end
		end
	end
	local function offer(slot, id)
		if slot and not slot.has[id] then
			slot.has[id] = true
			slot.items[#slot.items + 1] = id
		end
	end
	-- dazu, was aus derselben Gruppe in den Taschen liegt, und was einen Platz ohne eigene Gruppe ganz ersetzt
	for _, id in ipairs(allIDs()) do
		if Supplies.itemCount(id) > 0 then
			local fx = FX[id]
			local own = byKey[slotKey(fx)]
			if own then
				offer(own, id)
			elseif fx.c == "e" then
				for _, slot in ipairs(list) do
					if slot.cat == "e" and covers(fx, slot) then offer(slot, id) end
				end
			end
		end
	end
	-- und was sonst zur Rolle passt, auch wenn es gerade nicht in den Taschen liegt
	for _, id in ipairs(Supplies.RaidItems(class)) do
		local fx = FX[id]
		if fx then offer(byKey[slotKey(fx)], id) end
	end
	for _, slot in ipairs(Buffs.WeaponSlots(class)) do
		slot.order = #list + 1
		list[#list + 1] = slot
	end
	table.sort(list, function(a, b)
		local left, right = CAT_ORDER[a.cat] or 9, CAT_ORDER[b.cat] or 9
		if left ~= right then return left < right end
		return a.order < b.order
	end)
	return list
end

-- Was liegt gerade auf dem Charakter? Je Gegenstand der Sim-Tabelle { expires }, dazu das Essen.
-- nil: Das Spiel hält die Auren geheim.
function Buffs.Scan()
	local check = C_Secrets and C_Secrets.ShouldAurasBeSecret
	if check then
		local ok, restricted = pcall(check)
		if ok and restricted == true then return nil end
	end
	local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	if not get then return nil end
	local byID, byName, unknown = {}, {}, false
	local ok = pcall(function()
		for index = 1, 80 do
			local aura = get("player", index, "HELPFUL")
			if not aura then break end
			local id, name, expires, lasts = aura.spellId, aura.name, aura.expirationTime, aura.duration
			if secret(id) or secret(name) then
				unknown = true
			else
				local entry = { expires = (type(expires) == "number" and not secret(expires) and expires > 0) and expires or nil,
					lasts = (type(lasts) == "number" and not secret(lasts) and lasts > 0) and lasts or nil }
				if id then byID[id] = entry end
				if type(name) == "string" then byName[name] = byName[name] or entry end
			end
		end
	end)
	if not ok or unknown then return nil end
	local active = {}
	for id, fx in pairs(Supplies.RAID_FX) do
		if fx.b then
			local name = spellName(fx.b)
			local aura = byID[fx.b] or (name and byName[name])
			if aura then
				active[id] = aura
				-- wie lange der Buff wirklich hält, merkt sich der Raid-Einkauf für seine Mengen
				if aura.lasts and byID[fx.b] then Supplies.NoteDuration(id, aura.lasts) end
			end
		end
	end
	local fed, fedExpires, fedLasts = Supplies.WellFed()
	if fed and fedLasts then Supplies.NoteDuration("food", fedLasts) end
	return active, fed, fedExpires
end

-- Trägt den Stand in die Plätze ein: state ("active", "missing", "unknown"), active (der Gegenstand, dessen
-- Buff liegt), expires, use (was ein Klick einnimmt) und count (wie viel davon in den Taschen ist).
function Buffs.Fill(list)
	local FX = Supplies.RAID_FX
	local active, fed, fedExpires = Buffs.Scan()
	local byKey, strongest = {}, {}
	if active then
		for id, aura in pairs(active) do
			local fx = FX[id]
			local key = slotKey(fx)
			if not byKey[key] or (aura.expires or 0) > (byKey[key].expires or 0) then byKey[key] = { id = id, expires = aura.expires } end
			if fx.c == "e" then
				for stat, value in pairs(fx.s) do
					if value > (strongest[stat] or 0) then strongest[stat] = value end
				end
			end
		end
	end
	for _, slot in ipairs(list) do
		slot.use, slot.count = nil, 0
		for _, id in ipairs(slot.items) do
			local count = Supplies.itemCount(id)
			if count > 0 then
				slot.use, slot.count = id, count
				break
			end
		end
		local state, item, expires
		if slot.cat == "weapon" then
			-- Öl oder Stein auf der Waffe: Das sagt das Spiel auch im Kampf
			local stone, left
			if ns.weaponStone then stone, left = ns.weaponStone(slot.hand) end
			if stone == true then
				state, expires = "active", left and (now() + left) or nil
			elseif stone == false then
				state = "missing"
			end
		elseif slot.cat == "food" or slot.cat == "hitfood" then
			if fed ~= nil then state, expires = fed and "active" or "missing", fedExpires end
		elseif active then
			local found = byKey[slot.key]
			if found then
				state, item, expires = "active", found.id, found.expires
			else
				state = "missing"
				if slot.cat == "e" then
					-- ohne Buff der eigenen Gruppe: liegt jeder Wert trotzdem schon so hoch?
					local done = #slot.wanted > 0
					for _, id in ipairs(slot.wanted) do
						for stat, value in pairs(FX[id].s) do
							if (strongest[stat] or 0) < value then done = false end
						end
					end
					if done then state = "active" end
				end
			end
		end
		if state then
			remembered[slot.key] = { state = state, item = item, expires = expires }
		else
			local last = remembered[slot.key]
			state, item, expires = last and last.state or "unknown", last and last.item, last and last.expires
		end
		-- ein Buff, dessen Zeit nach der eigenen Uhr um ist, liegt nicht mehr
		if state == "active" and expires and expires <= now() then state, item, expires = "missing", nil, nil end
		slot.state, slot.active, slot.expires = state, item, expires
		slot.near = (state == "active" and expires ~= nil and expires - now() < NEAR_END) or nil
		slot.shown = item or slot.use or slot.wanted[1]
	end
	return list
end

-- Fehlt etwas von dem, was die Leiste zeigt? Zweite Rückgabe: fehlt etwas, das in den Taschen liegt?
function Buffs.Missing()
	local any, carried = false, false
	for _, slot in ipairs(shown) do
		if slot.state == "missing" then
			any = true
			if slot.use then carried = true end
		end
	end
	return any, carried
end

-------------------------------------------------------------------------------
-- Die Leiste
-------------------------------------------------------------------------------

local function timeText(seconds)
	local minutes = math.floor(seconds / 60 + 0.5)
	if minutes >= 100 then return ("%dh"):format(math.floor(seconds / 3600 + 0.5)) end -- bis 99 Minuten genau, darüber in Stunden
	if seconds >= 60 then return ("%dm"):format(minutes) end
	return ("%d"):format(math.max(0, math.floor(seconds)))
end
Buffs.timeText = timeText

local function hideTip()
	if GameTooltip then GameTooltip:Hide() end
end

local function showItem(owner, id)
	GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
	local done = false
	if GameTooltip.SetItemByID then done = pcall(GameTooltip.SetItemByID, GameTooltip, id) end
	if not done and GameTooltip.SetHyperlink then done = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. id) end
	if not done then GameTooltip:SetText(Supplies.ShoppingName(id)) end
end

-- Die Zeilen unter dem Gegenstand: wie es um den Platz steht und was ein Klick tut
local function slotLines(slot)
	local lines = {}
	local weapon = slot.cat == "weapon"
	local again = weapon and L["Shift-click applies it again."] or L["Shift-click takes another one."]
	if slot.state == "active" then
		local left = slot.expires and (slot.expires - now()) or nil
		lines[#lines + 1] = { left and (L["Active, %s left."]):format(timeText(left)) or L["Active."], 0.4, 1, 0.4 }
		if slot.active == nil and slot.cat == "e" then lines[#lines + 1] = { L["Other buffs on you already give as much."], 0.7, 0.9, 1 } end
		if slot.use then lines[#lines + 1] = { again, 0.8, 0.8, 0.8 } end
	elseif slot.state == "missing" then
		if slot.use then
			lines[#lines + 1] = { weapon and L["Missing. A click applies it."] or L["Missing. A click takes it."], 1, 0.3, 0.3 }
		else
			lines[#lines + 1] = { L["Missing, and none in your bags."], 1, 0.3, 0.3 }
			local source = slot.shown and Supplies.RaidSource(slot.shown)
			if source then lines[#lines + 1] = { source, 1, 0.82, 0 } end
		end
	else
		lines[#lines + 1] = { L["The game keeps your buffs secret in combat."], 0.8, 0.8, 0.8 }
		if slot.use then lines[#lines + 1] = { again, 0.8, 0.8, 0.8 } end
	end
	if slot.count > 0 then lines[#lines + 1] = { (L["(in your bags: %d)"]):format(slot.count), 0.8, 0.8, 0.8 } end
	return lines
end
Buffs.slotLines = slotLines

local function slotTip(button)
	local slot = button.slot
	if not (slot and slot.shown and GameTooltip) then return end
	showItem(button, slot.shown)
	GameTooltip:AddLine(" ")
	if slot.cat == "weapon" then
		GameTooltip:AddLine(L["Weapon buff"] .. ": " .. (slot.hand == 16 and L["main hand"] or L["off hand"]), 1, 0.82, 0)
	elseif CAT_NAMES[slot.cat] then
		GameTooltip:AddLine(CAT_NAMES[slot.cat], 1, 0.82, 0)
	end
	for _, line in ipairs(slotLines(slot)) do GameTooltip:AddLine(line[1], line[2], line[3], line[4], true) end
	GameTooltip:Show()
end

local function flyTip(button)
	if not (button.item and GameTooltip) then return end
	showItem(button, button.item)
	GameTooltip:AddLine(" ")
	local count = Supplies.itemCount(button.item)
	if count > 0 then
		GameTooltip:AddLine(button.hand and L["A click applies it."] or L["A click takes it."], 0.4, 1, 0.4)
		GameTooltip:AddLine((L["(in your bags: %d)"]):format(count), 0.8, 0.8, 0.8)
	else
		GameTooltip:AddLine(L["None in your bags."], 1, 0.3, 0.3)
		local source = Supplies.RaidSource(button.item)
		if source then GameTooltip:AddLine(source, 1, 0.82, 0, true) end
	end
	GameTooltip:Show()
end

-- Ein Knopf, der einen Gegenstand benutzt. Ohne die sichere Vorlage (im Testgerüst, in einem alten Spiel)
-- bleibt es ein Knopf, der nur anzeigt.
local function newButton(name, parent)
	local ok, button = pcall(CreateFrame, "Button", name, parent, "SecureActionButtonTemplate")
	if not ok or not button then button = CreateFrame("Button", name, parent) end
	if button.RegisterForClicks then pcall(button.RegisterForClicks, button, "AnyUp", "AnyDown") end
	button.icon = button:CreateTexture(nil, "ARTWORK")
	button.icon:SetAllPoints(button)
	button.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	button.edge = {}
	for index = 1, 4 do button.edge[index] = button:CreateTexture(nil, "OVERLAY") end
	button.edge[1]:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1); button.edge[1]:SetPoint("TOPRIGHT", button, "TOPRIGHT", 1, 1); button.edge[1]:SetHeight(2)
	button.edge[2]:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", -1, -1); button.edge[2]:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1); button.edge[2]:SetHeight(2)
	button.edge[3]:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1); button.edge[3]:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", -1, -1); button.edge[3]:SetWidth(2)
	button.edge[4]:SetPoint("TOPRIGHT", button, "TOPRIGHT", 1, 1); button.edge[4]:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 1, -1); button.edge[4]:SetWidth(2)
	button.count = button:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	button.count:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -1, 1)
	button.time = button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	button.time:SetPoint("TOP", button, "TOP", 0, -2)
	local glow = button:CreateTexture(nil, "HIGHLIGHT")
	glow:SetAllPoints(button)
	glow:SetColorTexture(1, 1, 1, 0.15)
	button:Hide()
	return button
end

local function setEdge(button, r, g, b, a)
	for index = 1, 4 do button.edge[index]:SetColorTexture(r, g, b, a) end
end

-- Was der Knopf einnimmt. plain: schon mit einfachem Klick; sonst nur mit Umschalt.
-- hand: der Platz der Waffe (16, 17), auf die der Gegenstand aufgetragen wird.
local function setUse(button, item, plain, hand)
	if not button.SetAttribute then return end
	button.use, button.plain, button.hand = item, item and plain or false, item and hand or nil
	button:SetAttribute("target-slot", item and hand or nil)
	local text = item and ("item:" .. item) or nil
	button:SetAttribute("type1", (item and plain) and "item" or nil)
	button:SetAttribute("item1", (item and plain) and text or nil)
	button:SetAttribute("shift-type1", item and "item" or nil)
	button:SetAttribute("shift-item1", text)
end

local function plainUse(slot)
	if not slot.use then return false end
	if slot.state == "missing" then return true end
	if slot.state == "active" and slot.expires then return slot.expires - now() < NEAR_END end
	return false
end

local function hideFlyout()
	if flyout and flyout:IsShown() and not inCombat() then
		flyout:Hide()
		flyout.owner = nil
	end
end

-- Klappt aus, was sonst noch auf den Platz passt: zuerst, was in den Taschen liegt
local function openFlyout(button)
	if inCombat() or not flyout then return end
	local slot, s = button.slot, settings()
	local others = {}
	for _, id in ipairs(slot and slot.items or {}) do
		if id ~= slot.use and Supplies.itemCount(id) > 0 then others[#others + 1] = id end
	end
	for _, id in ipairs(slot and slot.items or {}) do
		if id ~= slot.use and id ~= slot.shown and Supplies.itemCount(id) == 0 then others[#others + 1] = id end
	end
	if #others == 0 then return hideFlyout() end
	local size = s.size
	local _, barY = bar:GetCenter()
	local barX = bar:GetCenter()
	local screenX, screenY = UIParent:GetCenter()
	local up = (barY or 0) <= (screenY or 0)
	local right = (barX or 0) <= (screenX or 0)
	for index, id in ipairs(others) do
		local fly = flyButtons[index]
		if not fly then
			fly = newButton(ADDON .. "BuffBarChoice" .. index, flyout)
			fly:SetScript("OnEnter", flyTip)
			fly:SetScript("OnLeave", hideTip)
			flyButtons[index] = fly
		end
		local count = Supplies.itemCount(id)
		fly.item, fly.hand = id, slot.hand
		fly:SetSize(size, size)
		fly:ClearAllPoints()
		local offset = (index - 1) * (size + SPACING)
		if s.vertical then
			fly:SetPoint(right and "LEFT" or "RIGHT", flyout, right and "LEFT" or "RIGHT", right and offset or -offset, 0)
		else
			fly:SetPoint(up and "BOTTOM" or "TOP", flyout, up and "BOTTOM" or "TOP", 0, up and offset or -offset)
		end
		fly.icon:SetTexture(itemIcon(id))
		fly.icon:SetDesaturated(count == 0)
		fly.icon:SetAlpha(count > 0 and 1 or 0.5)
		fly.count:SetText(count > 0 and count or "")
		fly.time:SetText("")
		setEdge(fly, 0, 0, 0, 0.8)
		setUse(fly, count > 0 and id or nil, true, slot.hand)
		fly:Show()
	end
	for index = #others + 1, #flyButtons do flyButtons[index]:Hide() end
	local long = #others * (size + SPACING) - SPACING
	flyout:ClearAllPoints()
	if s.vertical then
		flyout:SetSize(long, size)
		flyout:SetPoint(right and "LEFT" or "RIGHT", button, right and "RIGHT" or "LEFT", right and SPACING or -SPACING, 0)
	else
		flyout:SetSize(size, long)
		flyout:SetPoint(up and "BOTTOM" or "TOP", button, up and "TOP" or "BOTTOM", 0, up and SPACING or -SPACING)
	end
	flyout.owner, flyout.count, flyout.leftAt = button, #others, nil
	flyout:Show()
end
Buffs.openFlyout = openFlyout

local function over(region)
	if not (region and region.IsMouseOver and region:IsShown()) then return false end
	local ok, inside = pcall(region.IsMouseOver, region)
	return ok and inside == true
end

local function savePosition()
	local s = settings()
	local x, y = bar:GetCenter()
	local parentX, parentY = UIParent:GetCenter()
	if x and parentX then s.x, s.y = math.floor(x - parentX + 0.5), math.floor(y - parentY + 0.5) end
end

local function create()
	bar = CreateFrame("Frame", ADDON .. "BuffBar", UIParent)
	bar:SetSize(32, 32)
	bar:SetFrameStrata("MEDIUM")
	bar:SetClampedToScreen(true)
	bar:SetMovable(true)
	bar:Hide()
	handle = CreateFrame("Button", nil, bar)
	handle:RegisterForDrag("LeftButton")
	if handle.RegisterForClicks then handle:RegisterForClicks("RightButtonUp") end
	handle.fill = handle:CreateTexture(nil, "BACKGROUND")
	handle.fill:SetAllPoints(handle)
	handle.fill:SetColorTexture(0.2, 0.6, 1, 0.7)
	handle:SetScript("OnDragStart", function()
		if not inCombat() then bar:StartMoving() end
	end)
	handle:SetScript("OnDragStop", function()
		bar:StopMovingOrSizing()
		savePosition()
	end)
	handle:SetScript("OnClick", function()
		if ns.ShowBuffOptions then ns.ShowBuffOptions() end
	end)
	handle:SetScript("OnEnter", function(self)
		if not GameTooltip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Buff bar"], 1, 0.82, 0)
		GameTooltip:AddLine(L["Drag to move the bar. Right-click opens its settings."], 1, 1, 1, true)
		local spec = Buffs.SpecName()
		if spec then GameTooltip:AddLine((L["It shows what the sim takes for: %s"]):format(spec), 0.7, 0.9, 1, true) end
		GameTooltip:Show()
	end)
	handle:SetScript("OnLeave", hideTip)
	flyout = CreateFrame("Frame", ADDON .. "BuffBarChoices", bar)
	flyout:SetFrameStrata("HIGH")
	flyout:Hide()
end

-- Stellt Knöpfe und Größe der Leiste. Nur außerhalb des Kampfes.
local function layout()
	local s = settings()
	local size = s.size
	local count = 0
	shown = {}
	for _, slot in ipairs(slots) do
		local visible = not (s.onlyMissing and slot.state == "active") and not (s.hideEmpty and slot.state ~= "active" and not slot.use)
		if visible then
			count = count + 1
			shown[count] = slot
			local button = buttons[count]
			if not button then
				button = newButton(ADDON .. "BuffBarButton" .. count, bar)
				button:SetScript("OnEnter", function(self)
					slotTip(self)
					openFlyout(self)
				end)
				button:SetScript("OnLeave", hideTip)
				buttons[count] = button
			end
			button.slot = slot
			button:SetSize(size, size)
			button:ClearAllPoints()
			local offset = (count - 1) * (size + SPACING) + (s.locked and 0 or HANDLE + SPACING)
			if s.vertical then
				button:SetPoint("TOP", bar, "TOP", 0, -offset)
			else
				button:SetPoint("LEFT", bar, "LEFT", offset, 0)
			end
			setUse(button, slot.use, plainUse(slot), slot.hand)
			button:Show()
		end
	end
	for index = count + 1, #buttons do
		buttons[index].slot = nil
		setUse(buttons[index], nil)
		buttons[index]:Hide()
	end
	local long = math.max(count, 1) * (size + SPACING) - SPACING + (s.locked and 0 or HANDLE + SPACING)
	bar:SetSize(s.vertical and size or long, s.vertical and long or size)
	bar:ClearAllPoints()
	bar:SetPoint("CENTER", UIParent, "CENTER", s.x, s.y)
	handle:ClearAllPoints()
	if s.vertical then
		handle:SetSize(size, HANDLE)
		handle:SetPoint("TOP", bar, "TOP", 0, 0)
	else
		handle:SetSize(HANDLE, size)
		handle:SetPoint("LEFT", bar, "LEFT", 0, 0)
	end
	handle:SetShown(not s.locked)
	-- im Kampf weg: das regelt das Spiel selbst, Addons dürfen die Leiste dann nicht anfassen
	if RegisterStateDriver and UnregisterStateDriver then
		if s.combatHide and bar.stateDriver ~= true then
			pcall(RegisterStateDriver, bar, "visibility", "[combat] hide; show")
			bar.stateDriver = true
		elseif not s.combatHide and bar.stateDriver then
			pcall(UnregisterStateDriver, bar, "visibility")
			bar.stateDriver = nil
		end
	end
	bar:Show()
	hideFlyout()
	layoutPending = false
end

-- Bild, Rand, Zahl und Zeit je Knopf. Das geht auch im Kampf.
local function paint()
	for index, slot in ipairs(shown) do
		local button = buttons[index]
		if button and button.slot == slot then
			button.icon:SetTexture(itemIcon(slot.shown))
			local empty = slot.state ~= "active" and not slot.use
			button.icon:SetDesaturated(empty)
			button.icon:SetAlpha(empty and 0.55 or 1)
			if slot.state == "active" then
				setEdge(button, 0.2, 0.9, 0.3, 0.9)
			elseif slot.state == "missing" then
				setEdge(button, 1, 0.15, 0.15, slot.use and 1 or 0.6)
			else
				setEdge(button, 0.6, 0.6, 0.6, 0.6)
			end
			button.count:SetText(slot.count > 0 and slot.count or "")
			local left = slot.state == "active" and slot.expires and (slot.expires - now()) or nil
			button.time:SetText(left and timeText(left) or "")
		end
	end
end

local function fade()
	if not (bar and bar:IsShown()) then return end
	local s = settings()
	local alpha = 1
	if s.show ~= "always" then
		local hover = over(bar) or (flyout ~= nil and flyout:IsShown())
		if s.show == "mouseover" then
			alpha = hover and 1 or 0
		else
			alpha = (hover or Buffs.Missing()) and 1 or 0
		end
	end
	if bar.alpha ~= alpha then
		bar.alpha = alpha
		bar:SetAlpha(alpha)
	end
end

-- Der ganze Stand neu. Was die Knöpfe einnehmen und wo sie stehen, wartet im Kampf auf dessen Ende.
function Buffs.Update()
	dirty = false
	local s = settings()
	if not s then return end
	if not s.enabled then
		if not inCombat() then pcall(Buffs.Scan) end -- auch ohne Leiste: die Dauer der Buffs lernen
		if bar and not inCombat() then
			if bar.stateDriver and UnregisterStateDriver then
				pcall(UnregisterStateDriver, bar, "visibility")
				bar.stateDriver = nil
			end
			bar:Hide()
			layoutPending = false
		elseif bar then
			layoutPending = true
		end
		return
	end
	if not bar then
		if inCombat() then
			dirty = true
			return
		end
		create()
	end
	if inCombat() then
		Buffs.Fill(slots)
		layoutPending = true
	else
		if slotsStale then
			slots = Buffs.Slots()
			slotsStale = false
		end
		Buffs.Fill(slots)
		if #slots == 0 then
			bar:Hide()
			shown = {}
			return
		end
		layout()
	end
	paint()
	fade()
end

-- Etwas hat sich geändert: beim nächsten Bild neu rechnen. again: auch die Plätze selbst (Taschen, Talente, Wahl).
function Buffs.Refresh(again)
	dirty = true
	if again ~= false then slotsStale = true end
end

function Buffs.SetEnabled(flag)
	local s = settings()
	if not s then return end
	s.enabled = flag and true or false
	Buffs.Refresh()
end

function Buffs.Enabled()
	local s = settings()
	return s ~= nil and s.enabled == true
end

function Buffs.Init()
	if not settings() then return end
	remembered = {}
	if not driver then
		driver = CreateFrame("Frame", nil, UIParent)
		for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "GET_ITEM_INFO_RECEIVED",
			"PLAYER_EQUIPMENT_CHANGED", "WEAPON_ENCHANT_CHANGED" }) do
			pcall(driver.RegisterEvent, driver, event)
		end
		if driver.RegisterUnitEvent then pcall(driver.RegisterUnitEvent, driver, "UNIT_AURA", "player") end
		driver:SetScript("OnEvent", function(_, event)
			if event == "PLAYER_REGEN_DISABLED" then
				-- der letzte Augenblick, in dem das Ausklappfeld noch zugehen darf
				if flyout and flyout:IsShown() then
					flyout:Hide()
					flyout.owner = nil
				end
				return
			end
			Buffs.Refresh(event ~= "UNIT_AURA" and event ~= "WEAPON_ENCHANT_CHANGED")
		end)
		local sinceFade, sinceTick, sinceUpdate = 0, 0, 1
		driver:SetScript("OnUpdate", function(_, elapsed)
			sinceFade, sinceTick, sinceUpdate = sinceFade + elapsed, sinceTick + elapsed, sinceUpdate + elapsed
			-- höchstens fünfmal je Sekunde: Auren ändern sich im Raid in Schüben
			if sinceUpdate >= 0.2 and (dirty or (layoutPending and not inCombat())) then
				sinceUpdate = 0
				Buffs.Update()
			end
			if sinceFade >= 0.1 then
				sinceFade = 0
				fade()
				if flyout and flyout:IsShown() and not inCombat() then
					if over(flyout) or over(flyout.owner) then
						flyout.leftAt = nil
					else
						flyout.leftAt = flyout.leftAt or now()
						if now() - flyout.leftAt >= 0.25 then hideFlyout() end
					end
				end
			end
			if sinceTick >= 1 then
				sinceTick = 0
				if bar and bar:IsShown() then
					-- läuft ein Buff ab oder kommt er dem Ende nah, ändert sich, was ein Klick tut
					for _, slot in ipairs(shown) do
						-- ein Stein meldet sich nicht immer: die Waffe jede Sekunde neu lesen
						if slot.cat == "weapon" then dirty = true end
						if slot.state == "active" and slot.expires then
							local left = slot.expires - now()
							if left <= 0 or (left < NEAR_END and not slot.near) then
								slot.near = true
								dirty = true
							end
						end
					end
					if not dirty then paint() end
				end
			end
		end)
	end
	Buffs.Refresh()
end

Buffs.internals = {
	bar = function() return bar end, handle = function() return handle end, flyout = function() return flyout end,
	buttons = buttons, flyButtons = flyButtons, slots = function() return slots end, shown = function() return shown end,
	fade = fade, paint = paint, plainUse = plainUse, driver = function() return driver end,
}
