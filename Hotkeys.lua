-- ShamanAlerts: Tasten zu Zaubern
--
-- Sucht auf den Aktionsleisten, auf welcher Taste ein Zauber liegt, auch wenn
-- er in einem Makro steckt. Die Alarme zeigen die Taste auf Wunsch unter ihrer
-- Grafik, die Abklingzeit-Reihe der Totem-Leiste auf ihren Symbolen.
local ADDON, ns = ...

local H = {}
ns.Hotkeys = H

-- Leisten mit eigener Tastenbelegung: Befehl der Belegung, Platz vor dem
-- ersten Knopf. Die Hauptleiste richtet sich nach ihrer Seite.
local BARS = {
	{ "ACTIONBUTTON", 0, main = true },
	{ "MULTIACTIONBAR1BUTTON", 60 },
	{ "MULTIACTIONBAR2BUTTON", 48 },
	{ "MULTIACTIONBAR3BUTTON", 24 },
	{ "MULTIACTIONBAR4BUTTON", 36 },
	{ "MULTIACTIONBAR5BUTTON", 144 },
	{ "MULTIACTIONBAR6BUTTON", 156 },
	{ "MULTIACTIONBAR7BUTTON", 168 },
}

local cache -- { names = { [Name] = Taste }, ids = { [Zauber-ID] = Taste } }

local function isSecret(value)
	return type(issecretvalue) == "function" and issecretvalue(value) == true
end

local WORDS = {
	{ "MOUSEWHEELUP", "MWU" }, { "MOUSEWHEELDOWN", "MWD" }, { "BUTTON", "M" }, { "NUMPADDIVIDE", "N/" }, { "NUMPADMULTIPLY", "N*" },
	{ "NUMPADMINUS", "N-" }, { "NUMPADPLUS", "N+" }, { "NUMPADDECIMAL", "N." }, { "NUMPAD", "N" }, { "SPACE", "Spc" },
	{ "BACKSPACE", "Bks" }, { "DELETE", "Del" }, { "INSERT", "Ins" }, { "PAGEUP", "PgU" }, { "PAGEDOWN", "PgD" },
	{ "CAPSLOCK", "Cap" }, { "ESCAPE", "Esc" }, { "ENTER", "Ent" },
}

-- Kürzt eine Belegung für die Anzeige: "SHIFT-BUTTON4" wird "S-M4".
function H.Shorten(key)
	if type(key) ~= "string" or key == "" then return nil end
	local prefix = ""
	local rest = key:upper()
	for _, modifier in ipairs({ { "ALT%-", "A" }, { "CTRL%-", "C" }, { "SHIFT%-", "S" }, { "META%-", "M" } }) do
		local found
		rest, found = rest:gsub(modifier[1], "")
		if found > 0 then prefix = prefix .. modifier[2] end
	end
	for _, word in ipairs(WORDS) do
		if rest:sub(1, #word[1]) == word[1] then
			rest = word[2] .. rest:sub(#word[1] + 1)
			break
		end
	end
	if rest == "" then return nil end
	return prefix ~= "" and (prefix .. "-" .. rest) or rest
end

local function spellName(id)
	if not (C_Spell and C_Spell.GetSpellName) then return nil end
	local ok, name = pcall(C_Spell.GetSpellName, id)
	if ok and type(name) == "string" and not isSecret(name) and name ~= "" then return name end
	return nil
end

-- Platz vor dem ersten Knopf der Hauptleiste: ihre Seite, oder die Leiste einer Haltung.
local function mainOffset()
	local page = type(GetActionBarPage) == "function" and tonumber(GetActionBarPage()) or 1
	local bonus = type(GetBonusBarOffset) == "function" and tonumber(GetBonusBarOffset()) or 0
	if page == 1 and bonus > 0 then return (5 + bonus) * 12 end
	return (math.max(1, page) - 1) * 12
end

-- Macro labels can show an unrelated icon. Prefer the actual commands.
local commands = { ["/cast"]="cast", ["/wirken"]="cast", ["/zauber"]="cast",
	["/use"]="use", ["/benutzen"]="use", ["/castsequence"]="sequence" }
for kind,alias in pairs({CAST="cast",USE="use",CASTSEQUENCE="sequence"}) do
	for i=1,8 do
		local word=_G["SLASH_"..kind..i]
		if type(word)=="string" then commands[word:lower()]=alias end
	end
end

function H.MacroSpells(body)
	local names,labels,slots,items = {},{},{},{}
	if type(body)~="string" then return names,slots,items end
	local action=false
	for line in body:gmatch("[^\r\n]+") do
		local command,rest=line:match("^%s*([#/]%S+)%s+(.+)$")
		command=command and command:lower()
		local kind=commands[command]
		if kind or command=="#showtooltip" or command=="#show" then
			if kind then action=true end
			local list=kind and names or labels
			for piece in rest:gmatch("[^;]+") do
				piece=piece:gsub("%b[]","")
				if kind=="sequence" then piece=piece:gsub("reset=%S+","") end
				for name in piece:gmatch("[^,]+") do
					name=name:gsub("%([^()]*%)%s*$",""):gsub("^[%s!]+",""):gsub("%s+$","")
					local slot=kind=="use" and tonumber(name)
					local item=name:match("^item:(%d+)")
					if slot and (slot==13 or slot==14) then slots[slot]=true
					elseif item and kind then items[tonumber(item)]=true
					elseif name~="" then list[#list+1]=name end
				end
			end
		end
	end
	return action and names or labels,slots,items
end

-- Der Text des Makros auf einem Platz. Der Client nennt je nach Version die
-- Nummer des Makros oder nur seinen Namen.
local function macroBody(slot, id)
	if type(GetMacroBody) ~= "function" then return nil end
	local index
	if id and type(GetMacroInfo) == "function" then
		local ok, name = pcall(GetMacroInfo, id)
		if ok and type(name) == "string" and not isSecret(name) then index = id end
	end
	if not index and type(GetActionText) == "function" and type(GetMacroIndexByName) == "function" then
		local ok, name = pcall(GetActionText, slot)
		if ok and type(name) == "string" and not isSecret(name) and name ~= "" then
			local found, byName = pcall(GetMacroIndexByName, name)
			if found and not isSecret(byName) and type(byName) == "number" and byName > 0 then index = byName end
		end
	end
	if not index then return nil end
	local ok, body = pcall(GetMacroBody, index)
	if ok and type(body) == "string" and not isSecret(body) then return body end
	return nil
end

-- Was ein Platz der Aktionsleiste auslöst: die Zauber-ID (oder nil) und, bei
-- einem Makro, die Zaubernamen aus seinem Text.
local function slotSpell(slot)
	local ok, kind, id, subType = pcall(GetActionInfo, slot)
	if not ok or isSecret(kind) or isSecret(id) or type(id) ~= "number" then return nil end
	if kind == "spell" then return id end
	if kind == "item" then return nil, nil, id end -- ein Gegenstand (Manatrank, Rune)
	if kind == "macro" then
		local spell
		if isSecret(subType) then return nil end
		if subType == "spell" then
			spell = id -- neuere Clients nennen gleich den Zauber des Makros
		elseif type(GetMacroSpell) == "function" then
			local found, result = pcall(GetMacroSpell, id)
			if found and type(result) == "number" and not isSecret(result) then spell = result end
		end
		-- A spell ID is not a macro index, even when both numbers happen to match.
		local index=id
		if subType=="spell" then index=nil end
		local names,slots,items = H.MacroSpells(macroBody(slot,index))
		return spell,names,nil,slots,items
	end
	return nil
end

local function scan()
	cache = { names = {}, ids = {}, items = {}, slots = {} }
	if type(GetActionInfo) ~= "function" or type(GetBindingKey) ~= "function" then return end
	for _, bar in ipairs(BARS) do
		local first = bar.main and mainOffset() or bar[2]
		for index = 1, 12 do
			local ok, key = pcall(GetBindingKey, bar[1] .. index)
			local text = ok and not isSecret(key) and H.Shorten(key) or nil
			if text then
				local id, names, item, slots, items = slotSpell(first + index)
				if slots then
					for slot in pairs(slots) do cache.slots[slot]=cache.slots[slot] or text end
					for entry in pairs(items) do cache.items[entry]=cache.items[entry] or text end
				end
				if item and cache.items[item] == nil then cache.items[item] = text end
				if id then
					if cache.ids[id] == nil then cache.ids[id] = text end
					local name = spellName(id)
					if name and cache.names[name] == nil then cache.names[name] = text end
				end
				for _, name in ipairs(names or {}) do
					if cache.names[name] == nil then cache.names[name] = text end
				end
			end
		end
	end
end

-- Only direct spell and item buttons can corroborate availability. A macro can
-- change its spell depending on modifiers, target or combat state.
local direct
function H.DirectSlot(kindWanted,id)
	if not GetActionInfo then return end
	if not direct then
		direct={spell={},item={}}
		for _,bar in ipairs(BARS) do
			local first=bar.main and mainOffset() or bar[2]
			for i=1,12 do
				local ok,kind,spell=pcall(GetActionInfo,first+i)
				if ok and not isSecret(kind) and direct[kind] and not isSecret(spell) and type(spell)=="number" then
					direct[kind][spell]=first+i
				end
			end
		end
	end
	local slot=direct[kindWanted][id]
	if slot then
		local ok,kind,spell=pcall(GetActionInfo,slot)
		if ok and not isSecret(kind) and kind==kindWanted and not isSecret(spell) and spell==id then return slot end
	end
end

-- Beim nächsten Nachfragen neu suchen und die Anzeigen auffrischen.
function H.Invalidate()
	cache,direct = nil,nil
	if ns.state then ns.state.hotkeysDirty = true end
end

-- Die Taste eines Zaubers, nach ID oder Namen. nil: liegt auf keiner Taste.
function H.ForSpell(id, name)
	if not cache then scan() end
	if id and cache.ids[id] then return cache.ids[id] end
	name = name or (id and spellName(id))
	return name and cache.names[name] or nil
end

-- Die Taste zu einer Menge von Namen und IDs (ein Alarm kennt oft mehrere Ränge).
-- Die Taste eines Gegenstands aus der Liste (der erste, der auf einer Leiste liegt), auch über ein Makro mit
-- seinem Namen. nil: liegt auf keiner Taste.
function H.ForItems(items,slot)
	if not cache then scan() end
	if slot and cache.slots[slot] then return cache.slots[slot] end
	for _, id in ipairs(items or {}) do
		if cache.items[id] then return cache.items[id] end
	end
	local lookup = (C_Item and C_Item.GetItemNameByID) or GetItemInfo
	if type(lookup) ~= "function" then return nil end
	for _, id in ipairs(items or {}) do
		local ok, name = pcall(lookup, id)
		if ok and type(name) == "string" and not isSecret(name) and cache.names[name] then return cache.names[name] end
	end
	return nil
end

function H.ForSpells(names, ids, preferred)
	if not cache then scan() end
	if preferred and cache.ids[preferred] then return cache.ids[preferred] end
	for id in pairs(ids or {}) do
		if cache.ids[id] then return cache.ids[id] end
	end
	for name in pairs(names or {}) do
		if cache.names[name] then return cache.names[name] end
	end
	for id in pairs(ids or {}) do
		local name = spellName(id)
		if name and cache.names[name] then return cache.names[name] end
	end
	return nil
end

local events = CreateFrame("Frame")
for _, name in ipairs({ "UPDATE_BINDINGS", "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "UPDATE_MACROS", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED" }) do
	pcall(events.RegisterEvent, events, name)
end
events:SetScript("OnEvent", H.Invalidate)
