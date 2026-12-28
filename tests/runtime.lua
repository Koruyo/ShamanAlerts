-- Lua 5.1, from the addon root. No live character data required.
local ns, frames = dofile("tests/setup.lua")
-- A full import re-evaluates the complete alert set once.
local overlap, calls = ns.updateOverlap, 0
ns.updateOverlap = function() calls = calls + 1; overlap() end
assert(ns.Profiles.Import(ns.Profiles.Export()))
assert(calls == 1, "unexpected full refresh count: " .. calls)
ns.updateOverlap = overlap

-- Samples may replace one another, but must never stop real warnings.
do
	local play, stop, timer = PlaySoundFile, StopSound, C_Timer
	local stopped, callbacks, handle = {}, {}, 0
	PlaySoundFile = function() handle = handle + 1; return true, handle end
	StopSound = function(id) stopped[#stopped + 1] = id end
	C_Timer = { After = function(_, fn) callbacks[#callbacks + 1] = fn end }
	local alert = ns.alerts[1]
	ns.setMoving(nil)
	ns.playSample("sample")
	ns.playAlertSound(alert)
	ns.Supplies.PlayKind(ns.Supplies.KINDS[1])
	ns.stopSample()
	ns.stopSample()
	assert(#stopped == 2 and stopped[1] == 1 and stopped[2] == 3)
	ns.commands.test(alert.key)
	ns.commands.test(alert.key)
	callbacks[1]()
	assert(alert.testing and alert.preview:IsShown())
	callbacks[2]()
	assert(not alert.testing and not alert.preview:IsShown())
	ns.stopSample()
	PlaySoundFile, StopSound, C_Timer = play, stop, timer
end

local S = ns.Supplies
-- Equivalent consumables share one stock count. Prices only apply to missing units.
do
	local items, weapon, price, need = S.ShoppingItems, S.RaidWeapon, S.AuctionPrice, S.RaidNeed
	local oldItems, oldAH = C_Item, Auctionator
	local bag, prices, calls, requested = {}, {}, {}, {12820}
	C_Item = {
		GetItemCount = function(id) return bag[id] or 0 end,
		GetItemNameByID = function(id) return "Sehr langer Gegenstandsname für den Raidabend " .. id end,
	}
	S.ShoppingItems = function() return requested end
	S.RaidWeapon = function() return {} end
	S.RaidNeed = function() return 5, "timed", 1200, true end
	S.AuctionPrice = function(id)
		calls[id] = (calls[id] or 0) + 1
		return prices[id]
	end
	local function check(id, have, cost)
		calls = {}
		local entries, _, unpriced, _, evening = S.Shopping()
		assert(#entries == 1 and entries[1].buy == id, entries[1] and entries[1].buy)
		assert(entries[1].have == have and entries[1].missing == math.max(0, 5 - have))
		assert(evening == cost and unpriced == 0)
		for _, count in pairs(calls) do assert(count == 1) end
	end
	bag[12820], bag[246948] = 1, 2
	prices[12820], prices[246948] = 100, 40
	check(246948, 3, 80)
	local quantity, written
	Auctionator = { API = { v1 = {
		ConvertToSearchString = function(_, term) quantity = term.quantity; return term.searchString end,
		CreateShoppingList = function(_, _, terms) written = terms end,
	} } }
	assert(S.CreateShoppingList(nil, true) == 1 and quantity == 2 and written[1] == C_Item.GetItemNameByID(246948))
	local shop = ns.ShowShopping()
	local row = shop.view.rows[1]
	assert(row.stock:GetText() == "3/5" and row.name:GetText() == C_Item.GetItemNameByID(246948))
	assert(shop.view.onlyMissing.label:GetText():find("(1/1)", 1, true))
	local line, addLine = nil, GameTooltip.AddLine
	GameTooltip.AddLine = function(_, text) if text:find("2 × ", 1, true) then line = text end end
	row.scripts.OnEnter(row)
	assert(line == "2 × " .. S.Coins(40) .. " = " .. S.Coins(80) and S.Coins(40) ~= S.Coins(80))
	GameTooltip.AddLine = addLine
	bag[12820] = 3
	ns.RefreshShopping()
	assert(row.stock:GetText() == "5/5" and shop.view.onlyMissing.label:GetText():find("(0/1)", 1, true))
	shop:Hide()
	check(12820, 5, 0)
	written = nil
	assert(S.CreateShoppingList(nil, true) == 0 and not written)
	requested, bag, prices = {9187}, {[9187] = 4}, {[9187] = 100, [13452] = 30}
	check(9187, 4, 100)
	bag[9187] = 0
	check(13452, 0, 150)
	bag[9187], prices[9187] = 5, nil
	check(9187, 5, 0)
	requested, bag, prices = {12662, 20520}, {[12662] = 2, [20520] = 1}, {[12662] = 1, [20520] = 80}
	check(20520, 3, 160)
	S.ShoppingItems, S.RaidWeapon, S.AuctionPrice, S.RaidNeed = items, weapon, price, need
	C_Item, Auctionator = oldItems, oldAH
end

S.MarkReady()
S.settings.sound = false
local checks, expired = 0, false
for _, kind in ipairs(S.KINDS) do
	S.kindSettings(kind).enabled = false
	kind.measure = function() error("disabled supply measured: " .. kind.key) end
end
S.Update()
assert(not S.frame:IsShown())
local stones = S.KINDS.stones
stones.classes = nil
stones.words = nil
stones.measure = function()
	checks = checks + 1
	return expired and 1 or 0
end
local settings = S.kindSettings(stones)
settings.enabled, settings.specs = true, ""
function IsInInstance() return true, "raid" end
function IsInRaid() return true end
S.Update()
assert(checks == 1 and not S.frame:IsShown())
local driver
for _, f in ipairs(frames) do
	if f.interval == 5 and f.scripts.OnUpdate then driver = f end
end
assert(driver and driver:IsShown() and driver ~= S.frame)
local function advance(seconds)
	if driver:IsShown() then driver.scripts.OnUpdate(driver, seconds) end
end
expired = true
advance(4)
assert(checks == 1)
advance(1)
assert(S.frame:IsShown() and S.Warnings()[1].kind == stones and checks == 2)
expired = false
advance(1)
assert(not S.frame:IsShown() and checks == 3)
settings.enabled = false
S.Update()
advance(6)
assert(not driver:IsShown() and checks == 3)

-- Repeated alerts for a given unit and filter share one scan, never across events.
local reads, id = {}, 900001
C_UnitAuras = { GetAuraDataByIndex = function(unit, index, filter)
	local key = unit .. ":" .. (filter or "")
	reads[key] = (reads[key] or 0) + 1
	if index == 1 then return {name = "Runtime test", spellId = id, duration = 8} end
end }
local first, second = ns.alerts[1], ns.alerts[2]
for _, alert in ipairs({first, second}) do
	alert.def.kind, alert.def.class, alert.def.unit, alert.def.filter = "active", nil, "player", "HELPFUL"
	alert.s.auraName, alert.s.enabled = "Runtime test", false
end
local function scan()
	ns.state.lastScan = 0
	for _, f in ipairs(frames) do
		if f.scripts.OnEvent then f.scripts.OnEvent(f,"UNIT_AURA","player") end
	end
end
scan()
assert(first.s.spellIDs[id] and second.s.spellIDs[id])
assert(reads["player:HELPFUL"] == 2)
id = id + 1
scan()
assert(first.s.spellIDs[id] and second.s.spellIDs[id])
assert(reads["player:HELPFUL"] == 4)
C_Secrets = {ShouldAurasBeSecret = function() return true end}
scan()
assert(reads["player:HELPFUL"] == 4)
-- Buff bar: hidden timers and weapon buffs must return when they expire.
assert(loadfile("Buffs.lua"))("ShamanAlerts", ns)
local B = ns.Buffs
local tm, reads, combat = 100, 0, false
GetTime = function() return tm end
InCombatLockdown = function() return combat end
C_Secrets = nil
C_UnitAuras.GetAuraDataByIndex = function(_, index)
	reads = reads + 1
	if index == 1 and tm < 510 then
		return { spellId = 19705, icon = 133943, name = "Food", expirationTime = 510, duration = 1800 }
	end
end
GetInventoryItemLink = function() return "weapon" end
GetWeaponEnchantInfo = function() return false, nil, nil, nil, true, 60000, nil, 900000 end
assert(ns.weaponStone(16) == false)
assert(select(2, ns.weaponStone(17)) == 60)
GetWeaponEnchantInfo = function() return true, nil, nil, nil, true, 60000, nil, 900000 end
assert(ns.weaponStone(16) == nil)
B.Init()
do
	local wanted, counts, scan, manual = B.Wanted, S.itemCount, B.Scan, S.ShoppingManual
	local items, bag, buffs = {12460}, {}, {}
	B.Wanted = function() return items end
	S.itemCount = function(id) return bag[id] or 0 end
	S.ShoppingManual = function() return false end
	B.Scan = function() return buffs end
	local function ap(class)
		local selected
		for _,slot in ipairs(B.Slots(class or "SHAMAN")) do
			if slot.has[12460] or slot.has[12820] or slot.has[246948] then
				assert(not selected, "duplicate attack power slot")
				selected=slot
			end
		end
		assert(selected)
		B.Fill({selected})
		return selected
	end
	bag[12820]=2
	local slot=ap()
	assert(slot.state=="missing" and slot.shown==12820 and slot.use==12820 and slot.count==2)
	assert(not ap("HUNTER").has[12820])
	bag[12820],bag[246948]=nil,1
	assert(ap().use==246948)
	buffs[12820]={expires=tm+800}
	buffs[246948]=buffs[12820]
	slot=ap()
	assert(slot.active==246948 and slot.state=="active" and slot.expires==tm+800)
	bag[12460]=3
	slot=ap()
	assert(slot.use==12460 and slot.active==246948 and slot.has[12820] and slot.has[246948])
	buffs[12460]={expires=tm+400}
	assert(ap().active==12460)
	S.ShoppingManual=function() return true end
	assert(not ap().has[12820])
	items={12460,12820,246948}
	assert(ap().active==12460)
	-- Exercise the unmodified shopping list and the actual aura scanner, too.
	B.Wanted,B.Scan=wanted,scan
	S.ShoppingManual=function() return false end
	local spec, get = ns.currentSpec,C_UnitAuras.GetAuraDataByIndex
	ns.currentSpec=function() return "enhancement" end
	C_UnitAuras.GetAuraDataByIndex=function(_,i)
		if i==1 then return {spellId=17038,name="Feuerwasser der Winterfelle",expirationTime=tm+720,duration=1200} end
	end
	bag={[12820]=2}
	slot=ap()
	assert(slot.state=="active" and slot.shown==12820 and slot.expires==tm+720)
	local chili,food
	local list=B.Slots("SHAMAN")
	for _,entry in ipairs(list) do
		if entry.has[12217] then assert(not chili);chili=entry end
		if entry.cat=="food" or entry.cat=="hitfood" then food=entry end
	end
	assert(chili and food and chili~=food and S.RaidDuration(12217)==600)
	bag[12217]=3
	local effect
	C_UnitAuras.GetAuraDataByIndex=function(_,i)
		if i==1 then return {spellId=19705,name="Satt",icon=133943,expirationTime=tm+800} end
		if i==2 then return effect end
	end
	B.Fill(list)
	assert(food.state=="active" and chili.state=="missing" and chili.use==12217 and chili.count==3)
	effect={spellId=15852,expirationTime=tm+520,duration=600}
	B.Fill(list)
	assert(chili.active==12217 and chili.expires==tm+520 and food.expires==tm+800)
	effect={name="Drachenodemchili",expirationTime=tm+300}
	B.Fill(list)
	assert(chili.active==12217 and chili.expires==tm+300)
	ns.currentSpec,C_UnitAuras.GetAuraDataByIndex=spec,get
	S.itemCount,S.ShoppingManual=counts,manual
end
local barDriver = B.internals.driver()
local function tick(dt)
	tm = tm + dt
	barDriver.scripts.OnUpdate(barDriver, dt)
end
B.SetEnabled(false)
tick(1)
assert(reads == 2)
tick(1)
assert(reads == 2, "disabled bar scanned without an event")
local stone = true
ns.weaponStone = function() return stone end
S.itemCount = function() return 2 end
local weapon = {key="w16", cat="weapon", hand=16, wanted={3824}, items={3824,12404}}
local food = {key="food",cat="food",wanted={13932},items={13932,13934}}
B.Slots = function() return {food, weapon} end
local barSettings = B.Settings()
barSettings.onlyMissing = true
B.SetEnabled(true)
tick(1)
assert(#B.internals.shown() == 0 and reads == 4)
stone = false
tick(1)
tick(0.25)
assert(B.internals.shown()[1] == weapon)
local button = B.internals.buttons[1]
B.openFlyout(button)
assert(B.internals.flyout():IsShown())
B.Refresh(false)
B.Update()
assert(B.internals.flyout():IsShown(), "unchanged layout closed choices")
tm = 511
tick(1)
tick(0.25)
assert(B.internals.shown()[1] == food and button.plain)
barSettings.onlyMissing = false
tm = 100
B.Refresh()
B.Update()
assert(button.timeTone == "white" and not button.plain)
tm = 260
tick(1)
tick(0.25)
assert(button.timeTone == "gold" and button.plain)
tm = 480
tick(1)
assert(button.timeTone == "red" and B.timeText(0.3) == "1")
button.SetAttribute = function() error("protected action changed in combat") end
combat = true
B.Refresh(false)
B.Update()
button.SetAttribute = nil
io.write("Supply polling, aura and buff bar checks passed\n")

-- Cooldown icons must not inherit state from their previous occupant.
do
	local T = ns.Totems
	local frame = assert(_G["ShamanAlertsTotemBar"])
	local lookups, reads, learned, texture = 0, 0, true, 123
	combat = false
	C_Spell = {
		GetSpellInfo = function(id)
			lookups = lookups + 1
			if learned then return {spellID = id, name = "Test", iconID = texture} end
		end,
		GetSpellCooldown = function(id)
			reads = reads + 1
			if id == 72 then return {} end
			return {startTime = 20, duration = 180}
		end,
	}
	local function event(name) frame.scripts.OnEvent(frame, name) end
	tm = 100
	T.settings.enabled, T.settings.cooldowns, T.settings.cdSpells = true, true, "71, 72"
	T.Apply()
	local first = T.cdIcons[1]
	assert(first.running and first.binding == 71)
	tm=200
	T.UpdateCooldowns()
	assert(first.running==false,"expired spell timer")
	tm=100
	local writes=0
	first.cooldown.SetCooldown=function() writes=writes+1 end
	T.UpdateCooldowns()
	T.UpdateCooldowns()
	assert(first.running and writes==1)
	tm=200
	T.UpdateCooldowns()
	tm=100
	T.UpdateCooldowns()
	assert(writes==2)
	local cleared, alpha, art = 0
	first.cooldown.Clear = function() cleared = cleared + 1 end
	first.icon.SetAlpha = function(_, value) alpha = value end
	first.icon.SetTexture = function(_, value) art = value end
	T.settings.cdSpells = "72, 71"
	T.Apply()
	assert(cleared == 1 and alpha == 1 and first.binding == 72 and not first.running)
	lookups, reads = 0, 0
	event("BAG_UPDATE_DELAYED")
	event("BAG_UPDATE_COOLDOWN")
	event("GET_ITEM_INFO_RECEIVED")
	assert(lookups == 0 and reads == 0)
	first.cooldown.scripts.OnCooldownDone()
	assert(reads == 1)
	texture = 456
	event("SPELLS_CHANGED")
	assert(art == texture)
	learned = false
	event("SPELLS_CHANGED")
	assert(#T.cdSpells == 0 and not first:IsShown())
	if T.withTotems == false then assert(not frame:IsShown()) end
	learned = true
	event("SPELLS_CHANGED")
	assert(first:IsShown() and frame:IsShown())
	T.settings.enabled = false
	T.Apply()
	lookups, reads = 0, 0
	event("SPELL_UPDATE_COOLDOWN")
	event("SPELLS_CHANGED")
	assert(reads == 0 and lookups == 0)

	-- Legacy bars should count down without another event and stop at zero.
	ns.state.class, ns.state.isShaman = "SHAMAN", true
	T.Init(ns.db)
	tm = 101
	GetTotemInfo = function(i) return i == 1, "Fire", 100, 10, 123 end
	T.settings.enabled, T.settings.style = true, "bars"
	T.Apply()
	local bar = T.slots[1].bar
	local left
	bar.SetValue = function(_, value) left = value end
	assert(T.IsActive(1) and bar.scripts.OnUpdate)
	tm = 105
	bar.scripts.OnUpdate(bar, 0.2)
	assert(left == 5)
	tm = 111
	bar.scripts.OnUpdate(bar, 0.2)
	assert(left == 0 and not bar.scripts.OnUpdate and not T.IsActive(1))
	tm=101
	T.settings.style="icons"
	T.Apply()
	assert(T.slots[1].activeTotem and not bar.scripts.OnUpdate)
	tm=111
	T.slots[1].cooldown.scripts.OnCooldownDone()
	assert(not T.slots[1].activeTotem)
end
io.write("Cooldown and totem checks passed\n")

-- Only an explicit click may send a request. Recheck both the roster and auras.
do
	local members, auras, sent, raid = {}, {}, {}, false
	ns.currentSpec = function() return "enhancement" end
	UnitClass = function(unit) return "Test", unit == "player" and "SHAMAN" or members[tonumber(unit:match("%d+"))] end
	GetNumGroupMembers = function() return #members + (raid and 0 or 1) end
	IsInRaid = function() return raid end
	C_ChatInfo = { SendChatMessage = function(msg, channel) sent[#sent+1] = {msg, channel} end }
	C_UnitAuras.GetAuraDataByIndex = function(_, i)
		if auras[i] then return { spellId = auras[i], name = "Test" .. auras[i] } end
	end
	local function request(i) return _G["ShamanAlertsClassBuffRequest" .. i] end
	B.Settings().classBuffs = true
	B.SetEnabled(true)
	B.Update()
	assert(not request(1))
	members = {"PALADIN"}
	B.Update()
	local button = request(1)
	assert(button:IsShown() and button.buff[1] == 20217 and not request(2) and #sent == 0)
	button.scripts.OnClick(button)
	button.scripts.OnClick(button)
	assert(#sent == 1 and sent[1][2] == "PARTY" and button.badge.text == 5)
	tm = tm + 6
	auras = {25898}
	button.scripts.OnClick(button)
	B.Update()
	assert(#sent == 1 and not button:IsShown())
	button.scripts.OnMouseDown(button)
	members, raid = {"PALADIN","PALADIN","PALADIN","DRUID","MAGE","PRIEST"}, true
	B.Update()
	assert(button.buff[1] == 19740 and request(2).buff[1] == 19742 and request(5).buff[1] == 1243)
	button.scripts.OnClick(button)
	assert(#sent == 1) -- Different buff under the cursor since mouse-down.
	button.scripts.OnMouseDown(button)
	button.scripts.OnClick(button)
	assert(#sent == 2 and sent[2][2] == "RAID")
	tm = tm + 6
	combat = true
	barDriver.scripts.OnEvent(barDriver,"PLAYER_REGEN_DISABLED")
	button.scripts.OnClick(button)
	assert(not button:IsShown() and #sent == 2)
	combat = false
	C_Secrets = {ShouldAurasBeSecret = function() return true end}
	B.Update()
	assert(not button:IsShown())
	C_Secrets = nil
	auras = {20217,25916,25918,21850,23028,21564}
	B.Update()
	assert(not button:IsShown())
	auras = {}
	local cfg = B.Preferences("enhancement")
	assert(not cfg.auto and cfg.order == "KMW")
	members, raid = {"PALADIN"}, false
	local function aura(...)
		auras = {...}
		barDriver.scripts.OnEvent(barDriver, "UNIT_AURA", "player")
		B.Update()
	end
	tm = tm + 65
	aura()
	aura(19742)
	assert(#sent == 2)
	cfg.auto = true
	B.ResetRequests()
	aura(19742) -- no message on enabling
	assert(#sent == 2)
	aura()
	aura(25894)
	assert(#sent == 3 and sent[3][2] == "PARTY")
	assert(sent[3][1]:find(B.classSpells.K.label, 1, true) and sent[3][1]:find(B.classSpells.W.label, 1, true))
	tm = tm + 6
	aura()
	aura(19740)
	assert(#sent == 3)
	tm = tm + 61
	aura(19740)
	assert(#sent == 3)
	members, raid = {"PALADIN","PALADIN","MAGE"}, true
	barDriver.scripts.OnEvent(barDriver,"GROUP_ROSTER_UPDATE")
	aura(25898)
	aura(25898,19742)
	assert(#sent == 4 and sent[4][2] == "RAID" and sent[4][1]:find(B.classSpells.M.label,1,true))
	tm = tm + 61
	B.SetEnabled(false)
	cfg.order = "WKM"
	aura(25898,19742)
	aura(25898,19740)
	assert(#sent == 5 and sent[5][1]:find(B.classSpells.W.label,1,true))
	cfg.auto = false
	B.SetEnabled(true)
	B.Settings().classBuffs = false
	B.Update()
	assert(not button:IsShown())
end
io.write("Class buff request checks passed\n")

-- A failed localized spell lookup must not poison later buff checks.
do
 local oldSpell,oldAuras=C_Spell,C_UnitAuras
 local calls=0
 S.RAID_FX[990099]={b=990098}
 C_UnitAuras={GetAuraDataByIndex=function(_,i)
  if i==1 then return {spellId=990097,name="Ranked test buff"} end
 end}
 C_Spell={GetSpellName=function(id)
  if id==990098 then
   calls=calls+1
   if calls==1 then error("loading") end
   return "Ranked test buff"
  end
 end}
 assert(not B.Scan()[990099] and not B.Scan()[990099] and calls==1)
 tm=tm+6
 assert(B.Scan()[990099] and B.Scan()[990099] and calls==2)
 S.RAID_FX[990099]=nil
 C_Spell,C_UnitAuras=oldSpell,oldAuras
end
