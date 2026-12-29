-- Advanced alerts have their own schema. No script fields, arbitrary paths or chat actions on import.
local addon, ns = ...
local de = ns.locale == "deDE"
local function L(en, german) return de and german or en end
local S = { L = L, limit = 80, state = {}, history = {}, redo = {} }
ns.Studio = S
local function copy(t)
	if type(t) ~= "table" then return t end
	local v = {}
	for k, item in pairs(t) do v[k] = copy(item) end
	return v
end
S.Copy = copy
local function locked() return InCombatLockdown and InCombatLockdown() end
S.Locked = locked
local function secret(v) return issecretvalue and issecretvalue(v) end
local function safe(v) if not secret(v) then return v end end
local function now() return GetTime and GetTime() or 0 end
local function owner() return addon == "ShamanAlerts" and "SHAMAN" or ns.state.class or "SHAMAN" end
S.Owner = owner
local function array(t, cap)
	if type(t) ~= "table" or #t > cap then return false end
	local n = 0
	for k in pairs(t) do
		if type(k) ~= "number" or k ~= math.floor(k) or k < 1 or k > #t then return false end
		n = n + 1
	end
	return n == #t
end
local function contains(list, v)
	for _, x in ipairs(list) do if v == x then return true end end
	return false
end
local function number(v, lo, hi)
	return type(v) == "number" and v >= lo and v <= hi and v == math.floor(v)
end
local function plain(v, size)
	return type(v) == "string" and #v <= size and not v:find("[%c|]")
end
S.types = { "buff", "debuff", "stacks", "time", "ready", "cooldown", "charges", "item", "count", "equipped",
	"health", "mana", "power", "combat", "cast", "interrupt", "enemies", "totem", "range", "usable", "boss",
	"cdm", "event", "weapon", "set", "exists", "debuffTime", "cdmBuff", "talent" }
S.units = { "player", "target", "focus", "pet", "mouseover", "targettarget" }
for _, row in ipairs({{"party",4},{"boss",5},{"raid",40},{"arena",5}}) do
	for i = 1, row[2] do S.units[#S.units+1] = row[1] .. i end
end
S.ops = { ">=", "<=", "=", ">", "<", "!=" }
S.views = { "icon", "bar", "ring", "text", "art" }
S.colors = { "blue", "gold", "red", "green", "white", "purple", "orange" }
S.animations = { "none", "pulse", "fade", "bounce" }
S.layouts = { "row", "column", "fixed", "first" }
S.areas = { "all", "solo", "party", "raid", "instance", "pvp" }
S.events = { "cast", "success", "interrupted", "combatStart", "combatEnd", "death" }
S.needsID = {}
for k in ("buff debuff stacks time ready cooldown charges item count equipped range usable cdm set debuffTime cdmBuff talent"):gmatch("%S+") do S.needsID[k] = true end
function S.Trigger(kind, id)
	return { kind = kind or "buff", id = id or 0, unit = "player", op = ">=", value = 1, join = "and", mine = false, event = "success", seconds = 5 }
end
function S.New(name, id)
	return { name = name or L("New alert","Neuer Alarm"), class = owner(), spec = "", enabled = false,
		rules = { S.Trigger("buff",id) }, effects = {}, source = 1, area = "all", zone = "", talent = 0, gear = 0,
		group = "", layout = "fixed", priority = 10, x = 0, y = 110, scale = 100, gap = 6,
		view = "icon", size = 48, width = 190, icon = 0, art = "", text = "{name} {value}", color = "blue",
		animation = "none", sound = 0, notice = false, cooldown = 3, chat = "", maximum = 100 }
end
function S.Effect()
	return { trigger = 1, op = ">=", value = 1, color = "gold", animation = "pulse", scale = 115, icon = 0, sound = 0 }
end
local function validateFields(t, prototype)
	if type(t) ~= "table" then return false end
	for k, v in pairs(t) do if type(prototype[k]) ~= type(v) then return false end end
	for k,v in pairs(prototype) do if type(t[k]) ~= type(v) then return false end end
	return true
end
local function style(t)
	return contains(S.colors,t.color) and contains(S.animations,t.animation) and number(t.icon,0,9999999)
		and number(t.scale,25,250) and number(t.sound,0,#ns.SOUNDS)
end
-- Saved artwork is data only. Keep the normal editor's settings separate from its runtime objects.
local defaults={ display="texture",texture="art_spark",color={1,1,1},alpha=1,additive=true,
	iconZoom=8,iconBorder=1,iconBorderColor={0,0,0},iconSpell="",caption="",icon=false,timer=false,
	layout="center",count=1,distance=100,spread=26,rotate=false,angle=0,flip=false,perStack=false }
local function rgb(c)
	if not array(c,3) or #c~=3 then return false end
	for _,v in ipairs(c) do if type(v)~="number" or not (v>=0 and v<=1) then return false end end
	return true
end
local function validGraphics(g)
	local schema=defaults
	if g.proc~=nil or g.recolor~=nil or g.blendMode~=nil or g.artEffect~=nil or g.copyOffsets~=nil or g.stackOrder~=nil or g.stackFinish~=nil then
		schema=copy(defaults)
		if g.proc~=nil then
			if not ns.Proc.valid(g.proc) then return false end
			schema.proc={}
		end
		if g.stackOrder~=nil then
			if not ns.stackOrders[g.stackOrder] then return false end
			schema.stackOrder="original"
		end
		if g.stackFinish~=nil then
			if not ns.stackFinishes[g.stackFinish] then return false end
			schema.stackFinish="off"
		end
		if g.copyOffsets~=nil then
			if not ns.validOffsets(g.copyOffsets) then return false end
			schema.copyOffsets={}
		end
		if g.recolor~=nil then schema.recolor=false end
		if g.artEffect~=nil then
			if not ns.artEffects[g.artEffect] then return false end
			schema.artEffect="NONE"
		end
		if g.blendMode~=nil then
			if not ns.blendModes[g.blendMode] then return false end
			schema.blendMode="AUTO"
		end
	end
	return validateFields(g,schema) and (g.display=="texture" or g.display=="icon")
		and plain(g.texture,512) and plain(g.iconSpell,512) and plain(g.caption,128)
		and rgb(g.color) and rgb(g.iconBorderColor) and g.alpha>=0 and g.alpha<=1
		and number(g.iconZoom,0,40) and number(g.iconBorder,0,8) and ns.LAYOUTS[g.layout]~=nil
		and number(g.count,1,8) and number(g.distance,0,500) and number(g.spread,0,360) and number(g.angle,0,360)
end
local function validMeter(m)
	if type(m)~="table" then return false end
	local allowed={fill=true,track=true,edge=true,ink=true,iconEdge=true,thickness=true,border=true,iconBorder=true,
		alpha=true,segments=true,reverse=true,side=true,shape=true,number=true,start=true,height=true,font=true,zoom=true}
	for k in pairs(m) do if not allowed[k] then return false end end
	return rgb(m.fill) and rgb(m.track) and rgb(m.edge) and rgb(m.ink) and rgb(m.iconEdge)
		and number(m.thickness,1,48) and number(m.border,0,10) and number(m.iconBorder,0,8)
		and number(m.alpha,0,100) and number(m.segments,1,20) and type(m.reverse)=="boolean"
		and contains({"off","left","right","center"},m.side) and contains({"round","square"},m.shape)
		and contains({"off","value","ratio","percent","text","time"},m.number)
		and number(m.start,0,359) and number(m.height,12,512) and number(m.font,8,36) and number(m.zoom,0,35)
end
local layerFields={view=true,size=true,width=true,icon=true,art=true,text=true,color=true,animation=true,maximum=true,
	source=true,x=true,y=true,scale=true,graphics=true,barStyle=true,ringStyle=true,visual=true}
function S.Layer(a,i)
	local layer=a.layers and a.layers[i]
	if not layer then return a end
	return setmetatable({},{
		__index=function(_,k)
			if layerFields[k] then return layer[k] end
			if k=="name" or k=="class" or k=="rules" or k=="effects" then return a[k] end
		end,
		__newindex=layer,
	})
end
function S.AddLayer(a,kind)
	a.layers=a.layers or {}
	if #a.layers>=3 then return end
	local n=#a.layers+1
	local l={view=kind,source=a.source,maximum=a.maximum,animation="none",color="white",x=0,y=-52*n,
		scale=100,icon=0,art="",size=42,width=220,text=kind=="text" and "{value}" or ""}
	a.layers[n]=l
	if kind=="bar" or kind=="ring" then l[kind.."Style"]=S.Meter(S.Layer(a,n),kind) end
	return n
end
local function validate(a)
	local schema=S.New()
	if type(a)=="table" and a.layers~=nil then
		if not array(a.layers,3) then return false end
		for _,layer in ipairs(a.layers) do
			if type(layer)~="table" then return false end
			local item=S.New()
			item.rules=a.rules
			for k,v in pairs(layer) do
				if not layerFields[k] then return false end
				item[k]=v
			end
			for k in pairs(layerFields) do
				if schema[k]~=nil and layer[k]==nil then return false end
			end
			if not validate(item) then return false end
		end
		schema.layers={}
	end
	for _,key in ipairs({"barStyle","ringStyle"}) do
		if type(a)=="table" and a[key]~=nil then
			if not validMeter(a[key]) then return false end
			schema[key]={}
		end
	end
	if type(a)=="table" and a.graphics~=nil then
		if not validGraphics(a.graphics) then return false end
		schema.graphics={}
	end
	if type(a)=="table" and a.native~=nil then
		if not a.classic or type(a.rules)~="table" or not number(a.native,1,#a.rules) then return false end
		schema.native=1
	end
	if type(a)=="table" and a.visual~=nil then
		if not plain(a.visual,100) or not a.visual:match("^[%w_%-]+$") then return false end
		schema.visual=""
	end
	if type(a)=="table" and a.classic~=nil then
		if not plain(a.classic,100) or not a.classic:match("^[%w_%-]+$") then return false end
		schema.classic=""
	end
	if not validateFields(a,schema) or not plain(a.name,80) or not a.name:find("%S")
		or not plain(a.group,40) or not plain(a.chat,180) or not plain(a.text,180) or not plain(a.zone,90)
		or not plain(a.art,80) or not a.art:match("^[%w_%-]*$") or not a.class:match("^[A-Z]+$") or not a.spec:match("^[%a]*$")
		or not array(a.rules,12) or not number(a.source,1,#a.rules) or not array(a.effects,12)
		or not (contains(S.views,a.view) or a.view=="original" and (a.visual or a.classic)) or not contains(S.layouts,a.layout) or not contains(S.areas,a.area) or not style(a)
		or not number(a.x,-4000,4000) or not number(a.y,-4000,4000) or not number(a.priority,0,999)
		or not number(a.size,12,1000) or not number(a.width,40,800) or not number(a.maximum,1,10000000)
		or not number(a.cooldown,0,600) or not number(a.talent,0,9999999) or not number(a.gear,0,9999999)
		or not number(a.gap,0,100) then return false end
	for index,r in ipairs(a.rules) do
		if not validateFields(r,S.Trigger()) or not (contains(S.types,r.kind) or r.kind=="normal" and index==1 and a.classic) or not contains(S.ops,r.op)
			or not contains(S.units,r.unit) or not contains(S.events,r.event) or not number(r.value,0,10000000)
			or not number(r.seconds,1,3600) or not number(r.id,S.needsID[r.kind] and 1 or 0,9999999)
			or (r.join ~= "and" and r.join ~= "or" and (r.join ~= "data" or index == 1)) then return false end
	end
	for _,e in ipairs(a.effects) do
		if not validateFields(e,S.Effect()) or not style(e) or not number(e.trigger,1,#a.rules)
			or not contains(S.ops,e.op) or not number(e.value,0,10000000) then return false end
	end
	return true
end
S.Valid = validate
local empty = {}
local function data() return ns.db and type(ns.db.studio) == "table" and ns.db.studio or empty end
S.Data = data
local links={}
-- A linked alert either uses its entire native engine, with optional extra gates,
-- or the studio renderer. Never run both for the same key.
local native, replaced = {},{}
local overrides={}
function S.VisualSettings(alert)
	local entry=overrides[alert.key]
	if entry and ns.alerts[alert.key]==alert then
		if entry.base~=alert.s then
			entry.base=alert.s
			setmetatable(entry.settings,{__index=alert.s})
		end
		return entry.settings
	end
	return alert.s
end
function S.Replaced(alert) return replaced[alert.key] end
function S.Enabled(alert)
	local a=native[alert.key]
	if a then return a.enabled end
	return alert.s.enabled
end
function S.Allowed(alert)
	local a=native[alert.key]
	if not a then return true end
	if not a.enabled then return false end
	local st=S.state[S.Linked(alert,owner())]
	return st and st.pass
end
function S.Linked(alert,class)
	return class and links[class] and links[class][alert.key]
end
local function unique(list)
	local seen={}
	for _,a in ipairs(list) do
		if a.classic then
			local key=a.class..":"..a.classic
			if seen[key] then return false end
			seen[key]=true
		end
	end
	return true
end
function S.Plan(list, shaman)
	if list == nil then return data() end
	if not array(list,S.limit) then return nil end
	local out = {}
	if shaman then
		for _,a in ipairs(data()) do if a.class ~= "SHAMAN" then out[#out+1] = copy(a) end end
	end
	for _,a in ipairs(list) do
		if not validate(a) then return nil end
		if not shaman or a.class == "SHAMAN" then out[#out+1] = copy(a) end
	end
	if #out <= S.limit and unique(out) then return out end
end
local function push(stack)
	stack[#stack+1] = copy(data())
	if #stack > 15 then table.remove(stack,1) end
end
-- History owns deep copies. Keep references for untouched alerts so their
-- animations and native graphics survive an edit in another row.
local function editList()
	local list={}
	for i,a in ipairs(data()) do list[i]=a end
	return list
end
local function store(list,changed,deleted)
	ns.db.studio = list
	S.Restart(changed,deleted)
end
function S.Commit(i,a)
	if locked() or (a and not validate(a)) or not number(i,1,math.min(#data()+1,S.limit)) then return false end
	local list = editList()
	if not a and not list[i] then return false end
	if a and a.rules[1].kind=="normal" and not a.native then return false end
	if a and a.classic then
		for j,b in ipairs(list) do if j~=i and b.classic==a.classic and b.class==a.class then return false end end
	end
	push(S.history)
	S.redo = {}
	if a then
		list[i] = copy(a)
		if a.group ~= "" then
			for j,b in ipairs(list) do
				if j~=i and b.group == a.group and b.class == a.class then
					b=copy(b)
					list[j]=b
					b.x,b.y,b.scale,b.layout,b.gap = a.x,a.y,a.scale,a.layout,a.gap
				end
			end
		end
	else table.remove(list,i) end
	store(list,i,not a)
	return true
end
function S.Toggle(i)
	if locked() or not data()[i] then return false end
	local nextList = editList()
	nextList[i] = copy(nextList[i])
	push(S.history)
	S.redo = {}
	nextList[i].enabled = not nextList[i].enabled
	store(nextList,i)
	if S.window and S.window.toggled then S.window.toggled(i,nextList[i].enabled) end
	return true
end
function S.Undo(redo)
	local from, to = S.history,S.redo
	if redo then from,to = to,from end
	if locked() or #from == 0 then return false end
	push(to)
	store(table.remove(from))
	return true
end
function S.Export(a)
	if not validate(a) then return end
	local p,out = ns.Profiles.internals,{}
	if a.rules[1].kind=="normal" then return end
	local portable=copy(a); portable.native=nil; portable.visual=portable.visual or portable.classic; portable.view=S.View(a); portable.classic=nil
	p.serialize(portable,out)
	return "AL1:" .. p.encode64(table.concat(out))
end
function S.Import(str)
	if type(str) ~= "string" or #str > 32000 then return end
	local p = ns.Profiles.internals
	str = str:gsub("%s+","")
	if str:sub(1,4) ~= "AL1:" then return end
	local raw = p.decode64(str:sub(5))
	if not raw then return end
	local a,n = p.parseValue(raw,1,0)
	if n ~= #raw+1 or not validate(a) then return end
	if a.rules[1].kind=="normal" then return end
	a.enabled,a.chat,a.group,a.classic,a.native = false,"","",nil,nil
	return a
end

-- Cached for one evaluation pass, shared by every display.
local cache, events, catalog = {}, {}, {}
function S.Catalog()
	local api = C_CooldownViewer
	if not (api and api.GetCooldownViewerCategorySet and api.GetCooldownViewerCooldownInfo) or locked() then return catalog end
	catalog = {}
	local seen = {}
	for category=0,3 do
		local ok, ids = pcall(api.GetCooldownViewerCategorySet,category,true)
		if ok and type(ids) == "table" then
			for _, id in ipairs(ids) do
				local good,info = pcall(api.GetCooldownViewerCooldownInfo,id)
				if good and info and not seen[id] then
					local spell = safe(info.overrideSpellID) or safe(info.spellID)
					if spell then
						catalog[#catalog+1] = { id=id, spell=spell, kind=category >= 2 and "cdmBuff" or "cdm" }
						seen[id] = true
					end
				end
			end
		end
	end
	return catalog
end
local function cdm(id)
	if not (C_CooldownViewer and C_CooldownViewer.GetCooldownViewerCooldownInfo) then return end
	local key="cdm:"..id
	if cache[key]==nil then cache[key]=C_CooldownViewer.GetCooldownViewerCooldownInfo(id) or false end
	local info=cache[key]
	if info then return safe(info.overrideSpellID) or safe(info.spellID), info.linkedSpellIDs end
end
local function auras(unit,filter)
	local key = unit..filter
	if cache[key] ~= nil then return cache[key] or nil end
	cache[key] = false
	if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex) then return end
	if C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() then return end
	local list = {}
	for i=1,255 do
		local a = C_UnitAuras.GetAuraDataByIndex(unit,i,filter)
		if not a then cache[key] = list; return list end
		if secret(a.spellId) or not a.spellId then return end
		list[a.spellId] = a
	end
end
local function flag(v)
	if secret(v) or v == nil then return nil end
	if v == 0 then return 0 end
	return v and 1 or 0
end
local function remaining(start,duration)
	if secret(start) or secret(duration) or not start or not duration then return end
	return math.max(0,start+duration-now()), duration
end
local function known(id)
	local fn = IsPlayerSpell or IsSpellKnown
	if fn then return flag(fn(id)) end
end
-- Only inherit spell families for a matching template rule. Custom spell
-- IDs, units and ownership choices remain authoritative.
function S.RuleSource(a,r)
	if not a or not r then return end
	local base=S.Original(a)
	if not base and a.class=="SHAMAN" and r.kind=="ready" and r.id==1535 then base=ns.alerts.firenova end
	if not base then return end
	local def,s=base.def,base.s
	if def.kind=="ready" then
		if def.items then
			if r.kind=="item" then
				for _,id in ipairs(def.items) do if id==r.id then return base end end
			end
		elseif r.kind=="ready" or r.kind=="range" or r.kind=="usable" or r.kind=="cooldown" then
			if s.spellIDs and s.spellIDs[r.id] or ns.readySpellOf(base)==r.id then return base end
		end
		return
	end
	if def.unit~=r.unit or not def.filter then return end
	local kind=def.kind=="stacks" and "stacks" or def.filter:find("HARMFUL") and "debuff" or "buff"
	if kind~=r.kind then return end
	if s.spellIDs and s.spellIDs[r.id] then return base end
	if def.anyAura then
		for _,id in ipairs(def.castIDs or {}) do if id==r.id then return base end end
	end
end

function S.AuraFilter(r,base)
	if base and base.def.anyAura then return base.def.filter end
	local harmful=r.kind=="debuff" or r.kind=="debuffTime" or r.kind=="cdmBuff" and r.unit=="target"
		or base and base.def.filter:find("HARMFUL")
	return (harmful and "HARMFUL" or "HELPFUL")..(r.mine and "|PLAYER" or "")
end

local function itemCooldown(id)
	local get=C_Container and C_Container.GetItemCooldown or C_Item and C_Item.GetItemCooldown or GetItemCooldown
	if get then
		local ok,start,duration,on=pcall(get,id)
		if ok then
			if not secret(on) and (on==0 or on==false) then return end
			if not secret(on) and safe(start) and safe(duration) then return remaining(start,duration) end
		end
	end
	if GetInventoryItemID and GetInventoryItemCooldown then
		for slot=13,14 do
			if safe(GetInventoryItemID("player",slot))==id then
				local start,duration,on=GetInventoryItemCooldown("player",slot)
				if not secret(on) and (on==0 or on==false) then return end
				if not secret(on) and safe(start) and safe(duration) then return remaining(start,duration) end
			end
		end
	end
	if GetActionCooldown and ns.Hotkeys and ns.Hotkeys.DirectSlot then
		local slot=ns.Hotkeys.DirectSlot("item",id)
		if slot then
			local start,duration,on=GetActionCooldown(slot)
			if not secret(on) and on~=0 and on~=false then return remaining(start,duration) end
		end
	end
end

local function actionValue(k,id)
	if not ns.Hotkeys or not ns.Hotkeys.DirectSlot then return end
	local slot=ns.Hotkeys.DirectSlot("spell",id)
	if not slot then return end
	if k=="usable" and IsUsableAction then return flag(IsUsableAction(slot)) end
	if k=="range" and IsActionInRange then return flag(IsActionInRange(slot)) end
	if k=="ready" and GetActionCooldown then
		local start,duration,on=GetActionCooldown(slot)
		if secret(on) or on==0 or on==false then return end
		local left=remaining(start,duration)
		if left then return flag(left==0 or duration<=1.6),nil,nil,nil,id end
	end
end

local function read(r,template)
	local k,u,id = r.kind,r.unit,r.id
	local base=template and S.RuleSource(template,r)
	if base and base.def.kind=="ready" then
		if k=="item" then id=ns.readyItem(base) or id
		else id=ns.readySpellOf(base) or id end
	end
	if k=="normal" then return nil end
	if k == "exists" then return flag(UnitExists(u) and true or false) end
	if k == "buff" or k == "debuff" or k == "stacks" or k == "time" or k == "debuffTime" or k == "cdmBuff" then
		if not UnitExists(u) then return end
		local links
		if k == "cdmBuff" then id, links = cdm(id); if not id then return end end
		local list=auras(u,S.AuraFilter(r,base))
		if not list then return end
		if base and base.def.anyAura then return flag(next(list)~=nil),nil,nil,nil,id end
		local a = list[id]
		if not a and base then
			for alias,on in pairs(base.s.spellIDs or {}) do
				if on and list[alias] then a=list[alias];break end
			end
		end
		if not a and links then
			for _,link in ipairs(links) do if list[link] then a = list[link]; break end end
		end
		if not a and (id==408505 or id==53817 or id==344179) then
			a=list[408505] or list[53817] or list[344179]
		end
		-- Match lower ranks of a spell without treating arbitrary unknown IDs as absent.
		if not a and C_Spell and C_Spell.GetSpellName then
			local key = "name:"..id
			if cache[key] == nil then cache[key] = safe(C_Spell.GetSpellName(id)) or false end
			if cache[key] then
				for _,candidate in pairs(list) do
					if safe(candidate.name) == cache[key] then a=candidate; break end
				end
			end
		end
		if not a then return 0,nil,0,0,id end
		local expires = safe(a.expirationTime)
		local left = expires and expires > 0 and math.max(0,expires-now()) or nil
		local stacks = safe(a.applications)
		if stacks == 0 then stacks = 1 end
		local v = 1
		if k == "stacks" then v = stacks elseif k == "time" or k == "debuffTime" then v = left end
		return v,safe(a.duration),left,stacks,a.spellId
	elseif k == "health" or k == "mana" or k == "power" then
		if not UnitExists(u) then return end
		local value,max
		if k == "health" then value,max = safe(UnitHealth(u)),safe(UnitHealthMax(u))
		else
			local p = k == "mana" and 0 or safe(UnitPowerType(u))
			if not p then return end
			value,max = safe(UnitPower(u,p)),safe(UnitPowerMax(u,p))
		end
		if value and max and max > 0 then
			if k == "power" then return value,max end
			return 100*value/max,100
		end
	elseif k == "cooldown" or k == "ready" or k == "item" or k == "cdm" then
		local left,total
		if k == "cdm" then id = cdm(id); if not id then return end end
		if k == "item" then
			local equipped = C_Item and C_Item.IsEquippedItem or IsEquippedItem
			if not (equipped and safe(equipped(id))) then
				local count = (C_Item and C_Item.GetItemCount or GetItemCount)(id)
				if not safe(count) or count <= 0 then return end
			end
			left,total=itemCooldown(id)
			if not left and base and base.usedAt and base.def.itemCooldown then
				total=base.def.itemCooldown
				left=math.max(0,base.usedAt+total-now())
			end
		else
			if k ~= "cdm" and ns.learnedSpellID(id) == false then return end
			local ok,cd=pcall(C_Spell and C_Spell.GetSpellCooldown,id)
			if k=="ready" and ok and not secret(cd) and cd==nil and ns.learnedSpellID(id)==true then return 1,0,0,nil,id end
			if not ok or secret(cd) or not cd or secret(cd.isEnabled) then
				if k=="ready" then return actionValue(k,id) end
				return
			end
			if cd.isEnabled==false or cd.isEnabled==0 then return end
			local active,gcd = safe(cd.isActive),safe(cd.isOnGCD)
			if k == "cdm" and active and not secret(cd.isOnGCD) and not gcd and (secret(cd.duration) or secret(cd.startTime)) then
				-- The game may draw a protected timer, but we cannot compare its seconds.
				return nil,nil,nil,nil,id,true
			end
			if gcd or active == false then
				left,total = 0,0
			elseif k=="ready" and active and not secret(cd.isOnGCD) then
				return 0,nil,nil,nil,id
			else
				left,total = remaining(cd.startTime,cd.duration)
				if active==nil and total and (total<=1.6 or cd.startTime<=0) then left,total=0,0 end
			end
		end
		if not left and k=="ready" then return actionValue(k,id) end
		if not left then return end
		return k == "ready" and flag(left == 0) or left,total,left,nil,id
	elseif k == "charges" then
		local c = C_Spell.GetSpellCharges(id)
		if c then return safe(c.currentCharges),safe(c.maxCharges) end
	elseif k == "range" then
		local result
		if base and u=="target" and ns.readySpellOf(base) then result=flag(ns.internals.spellInRange(base))
		elseif C_Spell and C_Spell.IsSpellInRange then result=flag(C_Spell.IsSpellInRange(id,u)) end
		if result==nil and u=="target" then return actionValue(k,id) end
		return result
	elseif k == "usable" then
		local check = C_Spell and C_Spell.IsSpellUsable or IsUsableSpell
		local result=check and flag(check(id))
		if result==nil then result=actionValue(k,id) end
		if result==nil and base then return flag(ns.internals.spellUsable(base)) end
		return result
	elseif k == "count" then return safe((C_Item and C_Item.GetItemCount or GetItemCount)(id))
	elseif k == "equipped" then return flag((C_Item and C_Item.IsEquippedItem or IsEquippedItem)(id))
	elseif k == "set" then
		local pieces = 0
		for i=1,19 do
			local item = GetInventoryItemID("player",i)
			if item then
				local name,_,_,_,_,_,_,_,_,_,_,_,_,_,_,set = (C_Item and C_Item.GetItemInfo or GetItemInfo)(item)
				if not name or secret(set) then return end
				if set == id then pieces = pieces+1 end
			end
		end
		return pieces
	elseif k == "weapon" then
		local main,_,_,_,off = GetWeaponEnchantInfo()
		if id == 2 then return flag(off) end
		return flag(main)
	elseif k == "talent" then return known(id)
	elseif k == "combat" then return flag(UnitAffectingCombat("player") and true or false)
	elseif k == "boss" then return flag(UnitClassification(u) == "worldboss" or UnitLevel(u) == -1)
	elseif k == "enemies" then return (ns.studioEnemies(id))
	elseif k == "totem" then return flag(ns.Totems.IsActive(id))
	elseif k == "cast" or k == "interrupt" then
		if not UnitExists(u) then return end
		local name,_,_,start,finish,_,_,blocked,spell = UnitCastingInfo(u)
		if not secret(name) and not name and UnitChannelInfo then name,_,_,start,finish,_,blocked,spell = UnitChannelInfo(u) end
		if secret(name) then
			if not safe(spell) and (not safe(start) or not safe(finish) or finish<=now()*1000) then return end
		elseif not name then return 0 end
		if id > 0 and (secret(spell) or not spell) then return end
		if id > 0 and spell ~= id then return 0 end
		if k == "interrupt" and (secret(blocked) or blocked == nil) then return end
		local duration,left
		if safe(start) and safe(finish) then duration,left = (finish-start)/1000,math.max(0,finish/1000-now()) end
		return flag(k == "cast" or not blocked),duration,left,nil,safe(spell)
	elseif k == "event" then
		local at = events[r.event..":"..id]
		local left = at and math.max(0,at+r.seconds-now()) or 0
		return left,r.seconds,left
	end
end
local function compare(v,op,n)
	if type(v) ~= "number" then return nil end
	if op == ">=" then return v >= n elseif op == "<=" then return v <= n elseif op == "=" then return v == n
	elseif op == ">" then return v > n elseif op == "<" then return v < n else return v ~= n end
end
-- Keep the source artwork separate from the link that disables a classic alert.
function S.Original(a)
	local key=a.visual or a.classic
	local alert=key and ns.alerts[key]
	if alert and alert.s then return alert end
end
function S.View(a)
	-- First Studio builds converted the original art to a single blue square.
	local original=S.Original(a)
	if original and a.classic and not a.visual and a.color=="blue" and a.text=="{name} {value}"
		and a.view=="art" and a.art==original.s.texture then return "original" end
	return a.view
end
function S.Source(a)
	local original=S.Original(a)
	if original then return original end
	local r=a.rules[1]
	if a.class=="SHAMAN" and r.kind=="stacks" and (r.id==408505 or r.id==53817 or r.id==344179) then
		return ns.alerts.maelstrom
	end
end
local function geometry(a,g)
	g.x,g.y,g.size=a.x,a.y,a.size
	g.pulse,g.animation=a.animation=="pulse",a.animation
	return g
end
function S.GraphicsDraft(a)
	local base=S.Source(a)
	local s=base and base.s or {}
	local g={}
	for key,value in pairs(defaults) do
		local item=a.graphics and a.graphics[key]
		if item==nil then item=s[key] end
		if type(item)~=type(value) then item=value end
		g[key]=copy(item)
	end
	if not a.graphics and S.View(a)~="original" then
		g.display=a.view=="icon" and "icon" or "texture"
		if a.art~="" then g.texture=a.art end
		if a.icon>0 then g.iconSpell=tostring(a.icon) end
	end
	local r=a.rules[a.source] or a.rules[1]
	local id=a.icon>0 and a.icon or r.id
	if a.graphics then
		local preset=ns.TEXTURES[g.texture]
		g.recolor=a.graphics.recolor==true or (a.graphics.recolor==nil and not (preset and preset.colored))
	else
		g.recolor=S.View(a)=="original" and s.recolor==true
	end
	local source=a.graphics or s
	g.proc=copy(source.proc)
	g.stackOrder=ns.stackOrders[source.stackOrder] and source.stackOrder or "original"
	g.stackFinish=ns.stackFinishes[source.stackFinish] and source.stackFinish or "off"
	local offsets=source.copyOffsets
	if ns.validOffsets(offsets) then g.copyOffsets=copy(offsets) end
	local mode=(a.graphics or s).blendMode
	g.blendMode=ns.blendModes[mode] and mode or "AUTO"
	local effect=(a.graphics or s).artEffect
	g.artEffect=ns.artEffects[effect] and effect or "NONE"
	g.spellIDs=s.spellIDs or {[id]=true}
	g.invert=s.invert
	g.threshold=math.max(1,a.rules[1].value)
	g.reachDim=s.reachDim
	local kind=r.kind=="stacks" and "stacks" or r.kind=="ready" and "ready" or "active"
	local def=base and base.def or {kind=kind,maxStacks=a.maximum,title=a.name,defaults={}}
	return {key=base and base.key or "advanced",s=geometry(a,g),def=def}
end
function S.ApplyGraphics(a,g)
	local settings={}
	for key in pairs(defaults) do settings[key]=copy(g[key]) end
	settings.proc=copy(g.proc)
	settings.copyOffsets=copy(g.copyOffsets)
	settings.stackOrder=g.stackOrder or "original"
	settings.stackFinish=g.stackFinish or "off"
	settings.recolor=g.recolor==true
	settings.blendMode=g.blendMode or "AUTO"
	settings.artEffect=g.artEffect or "NONE"
	a.graphics=settings
	a.size,a.x,a.y=g.size,g.x,g.y
	a.animation=ns.motion(g)
	a.view=g.display=="icon" and "icon" or "art"
end
local function drawn(a)
	return a.graphics and (a.view=="art" or a.view=="icon")
end
local function progressive(a,r)
	if r.kind~="stacks" or r.op~=">=" or not drawn(a) and S.View(a)~="original" then return end
	local original=drawn(a) and S.GraphicsDraft(a) or S.Original(a)
	if not original then return end
	local s=original.s
	local preset=s.display~="icon" and ns.TEXTURES[s.texture]
	local parts=preset and preset.parts or 1
	if s.proc and s.proc.ghost==1 then return r.value end
	if parts>1 then return parts end
	if s.perStack then return #ns.computeSpots(s) end
	if s.proc and ((s.proc.mode or 1)>1 or s.proc.ghost==1) then return r.value end
end
function S.Evaluate(a,mock,shared)
	-- Standalone previews must not inherit aura data from the last live tick.
	if not mock and not shared then cache = {} end
	local values,pass,term,unknown,blocked = {},false,true,false,nil
	for i,r in ipairs(a.rules) do
		local ok,v,max,left,stacks,id,native
		if mock then
			ok,v,max,left,stacks,id = true,mock[i],a.maximum,mock[i],mock[i],r.id
		else ok,v,max,left,stacks,id,native = pcall(read,r,a) end
		if not ok or secret(v) or type(v) ~= "number" then v = nil end
		local steps=i==1 and progressive(a,r)
		local match = compare(v,r.op,steps and math.max(1,math.ceil(r.value/steps)) or r.value)
		if native and r.op==">" and r.value==0 then match=true end
		values[i] = { native=native, v=v, max=max, left=left, stacks=stacks, id=id, match=match }
		if i > 1 and r.join == "or" then
			pass = pass or term
			if term == nil then unknown = true end
			term = true
		end
		if r.join ~= "data" then
			if match == false then term = false elseif match == nil and term then term = nil end
			if not match and not blocked then blocked = i end
		end
	end
	pass = pass or term
	if not pass and (unknown or term == nil) then pass = nil end
	local effect
	for i,e in ipairs(a.effects) do
		if compare(values[e.trigger].v,e.op,e.value) then effect = i end
	end
	return pass,values,effect,blocked
end

local palette = { blue={.25,.72,1}, gold={1,.8,.2}, red={1,.23,.22}, green={.18,1,.48}, white={1,1,1}, purple={.78,.44,1}, orange={1,.47,.12} }
S.Palette = palette
function S.Meter(a,kind)
	kind=kind or a.view
	local ring=kind=="ring"
	local key=ring and "ringStyle" or "barStyle"
	if a[key] then return a[key] end
	local stacks=a.rules[a.source].kind=="stacks"
	return {fill=copy(palette[a.color] or palette.blue),track={.065,.105,.16},edge={.015,.025,.05},ink={1,1,1},
		iconEdge={.32,.68,.94},thickness=7,border=2,iconBorder=1,alpha=90,segments=stacks and math.min(20,math.max(1,a.maximum)) or 1,
		reverse=false,side=ring and "center" or "left",shape=ring and "round" or "square",
		number=stacks and "ratio" or "percent",start=0,height=ring and 88 or 30,font=14,zoom=8}
end
local function fmt(n)
	if type(n) ~= "number" then return "?" end
	return n == math.floor(n) and tostring(n) or string.format("%.1f",n)
end
S.Format = fmt
local binary={ready=true,range=true,usable=true,equipped=true,weapon=true,talent=true,
	combat=true,boss=true,totem=true,exists=true}
function S.DisplayMax(a)
	local kind=a.rules[a.source].kind
	if binary[kind] then return 1 end
	if kind=="health" or kind=="mana" then return 100 end
	return a.maximum
end
local function progress(a,r,d,preview)
	local timed=not preview and d.left and d.max and d.max>0 and r.kind~="stacks" and r.kind~="charges" and r.kind~="ready"
	local maximum
	if preview or binary[r.kind] or r.kind=="stacks" then maximum=S.DisplayMax(a)
	elseif d.max and d.max>0 then maximum=d.max
	elseif r.kind=="buff" or r.kind=="debuff" or r.kind=="cdmBuff" then maximum=1
	else maximum=a.maximum end
	return timed and d.left or d.v,math.max(1e-6,maximum),timed
end
local function label(a,d,rule,percent)
	if a.text=="" or not a.text:find("{",1,true) then return a.text end
	if not percent and a.text:find("{percent}",1,true) then
		local value,max=progress(a,rule,d)
		percent=value and 100*value/max
	end
	local v = { name=a.name, value=fmt(d.v), time=fmt(d.left), stacks=fmt(d.stacks), unit=rule.unit,
		id=fmt(d.id or rule.id), percent=fmt(percent) }
	return (a.text:gsub("{(%w+)}",v))
end
local function texture(a,r,d,e)
	if a.view == "art" and ns.TEXTURES[a.art] and not (e and e.icon > 0) then return ns.TEXTURES[a.art].path end
	local override = e and e.icon > 0 and e.icon or a.icon
	local id = override > 0 and override or d.id or r.id
	if override == 0 and (r.kind == "item" or r.kind == "count" or r.kind == "equipped") then
		local get = C_Item and C_Item.GetItemIconByID or GetItemIcon
		return get and get(id)
	end
	local get = C_Spell and C_Spell.GetSpellTexture or GetSpellTexture
	return get and id > 0 and get(id)
end
-- The shapes are pooled per visible alert. Rebuild geometry only after a size or style change.
local function tint(t,c,alpha)
	t:SetColorTexture(c[1],c[2],c[3],alpha or 1)
end
local function roundMask(t,parent,round)
	if round and not t.circle and parent.CreateMaskTexture and t.AddMaskTexture then
		local mask=parent:CreateMaskTexture()
		mask:SetAllPoints(t)
		mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
		t.circle=mask
	end
	if t.circle and t.masked~=round then
		if round then t:AddMaskTexture(t.circle) else t:RemoveMaskTexture(t.circle) end
		t.masked=round
	end
end
local function make(parent)
	local f = CreateFrame("Frame",nil,parent or UIParent)
	if not parent then f:SetClampedToScreen(true);f:SetFrameStrata("MEDIUM") end
	f.edge=f:CreateTexture(nil,"BACKGROUND",nil,-2)
	f.edge:SetAllPoints()
	f.iconEdge=f:CreateTexture(nil,"ARTWORK",nil,-2)
	f.parts={}
	f.bg = f:CreateTexture(nil,"BACKGROUND")
	f.bg:SetAllPoints()
	f.bg:SetColorTexture(.025,.035,.05,.92)
	f.fill = f:CreateTexture(nil,"BORDER")
	f.fill:SetPoint("LEFT")
	f.icon = f:CreateTexture(nil,"ARTWORK")
	f.icon:SetAllPoints()
	f.icon:SetTexCoord(.07,.93,.07,.93)
	f.text = f:CreateFontString(nil,"OVERLAY","GameFontNormal")
	f.ring = CreateFrame("Cooldown",nil,f,"CooldownFrameTemplate")
	f.ring:SetAllPoints()
	if f.ring.SetHideCountdownNumbers then f.ring:SetHideCountdownNumbers(true) end
	f:Hide()
	return f
end
-- Use the same spot geometry, texture crop, mirroring, blending and captions as the classic editor.
local function originalArt(f,original,a,values,e,scale,preview)
	local api=ns.studioGraphics
	if not f.artwork then
		f.artwork=CreateFrame("Frame",nil,f)
		f.artwork:SetAllPoints(f)
		f.graphics={}
	end
	local layer=f.artwork
	local s=original.s
	local preset=s.display~="icon" and ns.TEXTURES[s.texture]
	local stacked=original.def.kind=="stacks" or original.def.kind=="combo"
	local parts=stacked and preset and preset.parts or 1
	local r=a.rules[1]
	local steps=progressive(a,r)
	local stacks=values[1].v or 0
	local threshold=steps and r.value or 1
	layer:SetAlpha(not preview and s.reachDim and ns.reachAlpha(original) or 1)
	layer:Show()
	-- Live settings are replaced on save. Drafts are mutable, so always repaint previews.
	local phase=steps and stacks or 0
	local decorated=s.proc and r.kind=="stacks" and s.threshold and not e and not preview
	if decorated then
		local value=values[1]
		if ns.Proc.phase(layer,original,stacks,scale,a,0,0,value and value.left) then
			for _,g in ipairs(f.graphics) do ns.hidePiece(g) end
			layer.config=nil
			local _,_,_,width,height=api.bounds(s)
			return width*scale,height*scale
		end
	elseif layer.procStep then layer.procStep:Hide() end
	if not preview and layer.config==a and layer.effect==e and layer.settings==s and layer.phase==phase then
		return layer.width,layer.height
	end
	local spots,_,_,w,h=api.bounds(s)
	local size=a.size*scale
	local stackSettings={perStack=s.perStack,threshold=threshold}
	local count=0
	local alert=original
	if e then
		local settings=setmetatable({color=palette[e.color],recolor=true}, {__index=s})
		if e.icon>0 then settings.display,settings.iconSpell="icon",tostring(e.icon);parts=1 end
		alert={def=original.def,s=settings}
	end
	if preview then f.editSpots,f.editScale,f.editParts,f.editSize=spots,scale,parts,a.size end
	if stacked or steps or r.kind=="stacks" then ns.planStacks(s,spots,parts) end
	for i,spot in ipairs(spots) do
		for part=1,parts do
			count=count+1
			local g=f.graphics[count]
			if not g then g=api.create(layer); f.graphics[count]=g end
			local need=api.threshold(stackSettings,i,#spots,spot,part,parts)
			local visible=not steps or stacks>=math.max(1,need)
			if visible then
				g.back:ClearAllPoints()
				local side=spot.size and spot.size*scale or size
				g.back:SetSize(side,side)
				g.back:SetPoint("CENTER",layer,"CENTER",spot.x*scale,spot.y*scale)
				api.style(g,alert,spot,false,parts>1 and preset.partPath:format(part) or nil,part)
			end
			if not visible then ns.hideArtLayers(g.main) end
			g.main:SetShown(visible)
			g.back:SetShown(visible)
			if g.caption and not visible then g.caption:Hide() end
		end
	end
	for j=count+1,#f.graphics do
		local g=f.graphics[j]
		ns.hideArtLayers(g.main)
		g.main:Hide(); g.back:Hide()
		if g.caption then g.caption:Hide() end
	end
	layer.config,layer.effect,layer.settings,layer.phase=a,e,s,phase
	layer.width,layer.height=(w-s.size)*scale+size,(h-s.size)*scale+size
	return layer.width,layer.height
end
-- Only animate transforms per frame. Aura reads and sorting stay on the slower scheduler.
local function animate(f,dt)
	if f.dragging then return end
	f.elapsed=f.elapsed+dt
	local t=f.elapsed
	if f.motion=="bounce" then
		f:ClearAllPoints()
		f:SetPoint("CENTER",f.dock or UIParent,"CENTER",f.originX,f.originY+5*math.sin(5*t))
	elseif f.motion=="pulse" then f:SetAlpha(f.opacity*(.725+.275*math.cos(7*t)))
	elseif f.motion=="fade" then
		f:SetAlpha(f.opacity*math.min(1,t*4+.08))
		if t>=.25 then f:SetScript("OnUpdate",nil) end
	end
end
local function segment(f,i)
	local p=f.parts[i]
	if not p then
		p=f:CreateTexture(nil,"BORDER",nil,2)
		if p.SetSnapToPixelGrid then p:SetSnapToPixelGrid(false);p:SetTexelSnappingBias(0) end
		f.parts[i]=p
	end
	p:Show()
	return p
end
local function arc(f,m,diameter,scale,fraction,c)
	local radius=diameter*.5
	local border=math.min(m.border*scale,radius*.14)
	local thick=math.min(radius-border*2,m.thickness*scale)
	-- Each dash is a short arc. Small deliberate gaps split stacks into groups.
	local n=m.segments*math.ceil(math.min(180,math.max(72,diameter*1.35))/m.segments)
	local per=n/m.segments
	local step=math.pi*2/n
	local direction=m.reverse and 1 or -1
	local r=radius-border-thick/2
	local geometry=f.arcStyle~=m or f.arcDiameter~=diameter or f.arcScale~=scale
		or f.arcStart~=m.start or f.arcDirection~=direction or f.arcCount~=m.segments
		or f.arcBorder~=border or f.arcThickness~=thick
	local edgeChanged=geometry or f.edgeR~=m.edge[1] or f.edgeG~=m.edge[2] or f.edgeB~=m.edge[3]
	local trackChanged=geometry or f.trackR~=m.track[1] or f.trackG~=m.track[2] or f.trackB~=m.track[3] or f.arcAlpha~=m.alpha
	local fillChanged=geometry or f.fillR~=c[1] or f.fillG~=c[2] or f.fillB~=c[3]
	f.arcStart,f.arcDirection,f.arcCount=m.start,direction,m.segments
	f.arcBorder,f.arcThickness=border,thick
	f.edgeR,f.edgeG,f.edgeB=m.edge[1],m.edge[2],m.edge[3]
	f.trackR,f.trackG,f.trackB,f.arcAlpha=m.track[1],m.track[2],m.track[3],m.alpha
	f.fillR,f.fillG,f.fillB=c[1],c[2],c[3]
	f.arcStyle,f.arcDiameter,f.arcScale=m,diameter,scale
	if geometry then
		for i=1,n do
			local angle=math.pi*.5+direction*((i-.5)*step+math.rad(m.start))
			local gap=m.segments>1 and i%per==0
			for layer=1,2 do
				local id=(i-1)*2+layer
				local p=segment(f,id)
				local length=thick+(layer==1 and border*2 or 0)
				local width=step*(r+length/2)+.55
				p:ClearAllPoints()
				if not p.line and f.CreateLine and not p.noLine then
					p.line=f:CreateLine(nil,"BORDER",nil,layer)
					if p.line and not pcall(p.line.SetStartPoint,p.line,"CENTER",f,0,0) then
						p.line:Hide();p.line=nil
					end
					p.noLine=not p.line
				end
				if p.line then
					p:Hide()
					local l=p.line
					local x,y=math.cos(angle),math.sin(angle)
					l:SetThickness(width)
					l:SetStartPoint("CENTER",f,(r-length/2)*x,(r-length/2)*y)
					l:SetEndPoint("CENTER",f,(r+length/2)*x,(r+length/2)*y)
					l:SetShown(not gap and (layer==2 or border>0))
				else
					p:SetSize(width,length)
					p:SetPoint("CENTER",f,"CENTER",r*math.cos(angle),r*math.sin(angle))
					p:SetRotation(angle-math.pi*.5)
					p:SetShown(not gap and (layer==2 or border>0))
				end
			end
		end
	end
	-- Only repaint changed spans. The editor can mutate a color in place.
	if edgeChanged then
		for i=1,n do
			local p=f.parts[i*2-1]
			tint(p.line or p,m.edge)
		end
	end
	local full=math.floor(fraction*n+.5)
	local previous=f.full or 0
	for i=fillChanged and 1 or previous+1,full do
		local p=f.parts[i*2]
		tint(p.line or p,c)
	end
	for i=full+1,trackChanged and n or previous do
		local p=f.parts[i*2]
		tint(p.line or p,m.track,m.alpha/100)
	end
	f.arcColor,f.full=c,full
	return n*2,math.max(1,diameter-2*(thick+border*2+2))
end
local function trim(f,n)
	for j=n+1,f.used or 0 do local p=f.parts[j];p:Hide();if p.line then p.line:Hide() end end
	f.used=n
end
local function drawMeter(f,a,m,r,d,e,c,w,h,scale,fraction,maximum,value)
	local ring=a.view=="ring"
	local inset=math.min(m.border*scale,h*.25,w*.2)
	local icon=m.side~="off"
	local diameter=icon and math.min(h,w*.35) or 0
	local offset=0
	f.edge:SetShown(not ring and inset>0)
	tint(f.edge,m.edge)
	f.bg:SetShown(not ring)
	f.fill:SetShown(not ring and fraction>0)
	if ring then
		local used
		used,diameter=arc(f,m,h,scale,fraction,c)
		trim(f,used)
	else
		f.arcStyle=nil
		local reserve=icon and diameter+3*scale or 0
		offset=(m.side=="left" and 1 or -1)*reserve*.5
		local width=math.max(1,w-reserve-2*inset)
		f.bg:ClearAllPoints()
		f.bg:SetSize(width,h-2*inset)
		f.bg:SetPoint("CENTER",f,"CENTER",offset,0)
		tint(f.bg,m.track,m.alpha/100)
		f.fill:ClearAllPoints()
		local side=m.reverse and "RIGHT" or "LEFT"
		f.fill:SetPoint(side,f.bg,side)
		f.fill:SetSize(math.max(.01,width*fraction),h-2*inset)
		tint(f.fill,c)
		for j=1,m.segments-1 do
			local p=segment(f,j)
			if p.line then p.line:Hide() end
			p:SetRotation(0)
			p:ClearAllPoints()
			p:SetSize(math.min(width/m.segments*.3,math.max(1,scale*2)),h-2*inset)
			p:SetPoint("CENTER",f.bg,"LEFT",width*j/m.segments,0)
			tint(p,m.edge)
		end
		trim(f,m.segments-1)
	end
	f.icon:SetShown(icon);f.iconEdge:SetShown(icon and m.iconBorder>0)
	if icon then
		local edge=math.min(m.iconBorder*scale,diameter*.3)
		f.iconEdge:ClearAllPoints()
		f.iconEdge:SetSize(diameter,diameter)
		f.iconEdge:SetPoint("CENTER",f,"CENTER",ring and 0 or (m.side=="left" and -1 or 1)*(w-diameter)*.5,0)
		tint(f.iconEdge,m.iconEdge)
		f.icon:ClearAllPoints()
		f.icon:SetPoint("CENTER",f.iconEdge,"CENTER")
		f.icon:SetSize(diameter-2*edge,diameter-2*edge)
		local ok,tex=pcall(texture,a,r,d,e)
		f.icon:SetTexture(ok and tex or "Interface\\Icons\\INV_Misc_QuestionMark")
		f.icon:SetVertexColor(1,1,1,1)
		local z=m.zoom/100
		f.icon:SetTexCoord(z,1-z,z,1-z)
		roundMask(f.iconEdge,f,m.shape=="round");roundMask(f.icon,f,m.shape=="round")
	end
	local number=m.number
	local text=number=="off" and "" or number=="ratio" and (fmt(value).." / "..fmt(maximum))
		or number=="percent" and (math.floor(100*fraction+.5).."%") or number=="value" and fmt(value)
		or number=="time" and (fmt(d.left or d.v).." s") or label(a,d,r,value and 100*fraction)
	f.text:ClearAllPoints()
	f.text:SetPoint("CENTER",f,"CENTER",offset,0)
	f.text:SetText(text)
	f.text:SetScale(m.font*scale/12)
	f.text:SetTextColor(unpack(m.ink))
	f.text:SetShadowColor(0,0,0,1);f.text:SetShadowOffset(1,-1)
end
local function paintOne(f,a,values,idx,x,y,preview)
	local d,r,e = values[a.source],a.rules[a.source],a.effects[idx]
	local style = e or a
	local c = palette[style.color]
	local scale = a.scale/100*(e and e.scale/100 or 1)
	local meter=a.view=="bar" and a.barStyle or a.view=="ring" and a.ringStyle
	local h = (meter and meter.height or a.size)*scale
	local w = (a.view == "bar" or a.view == "text") and a.width*scale or h
	local anim=style.animation
	if not f:IsShown() or f.motion~=anim or f.alert~=a then
		f.motion,f.elapsed,f.alert=anim,0,a
		f:SetScript("OnUpdate",anim~="none" and animate or nil)
	end
	f.opacity=f.opacity or 1
	f.originX,f.originY=x,y
	f:SetAlpha(f.opacity)
	f:SetSize(w,h)
	f:ClearAllPoints()
	f:SetPoint("CENTER",f.dock or UIParent,"CENTER",x,y)
	if anim~="none" then animate(f,0) end
	local bar = a.view == "bar"
	if preview then f.editSpots=nil end
	local original=S.View(a)=="original" and S.Original(a)
	if drawn(a) then
		if preview or f.drawConfig~=a then f.drawConfig,f.drawAlert=a,S.GraphicsDraft(a) end
		original=f.drawAlert
	end
	if original then
		f.bg:Hide(); f.fill:Hide(); f.icon:Hide(); f.ring:Hide()
		w,h=originalArt(f,original,a,values,e,scale,preview)
		f:SetSize(w,h)
		f:Show()
	elseif f.artwork then f.artwork:Hide() end
	f.bg:SetShown(bar)
	f.fill:SetShown(bar)
	f.icon:SetShown(not original and not bar and a.view ~= "text")
	local value,maximum,timed=progress(a,r,d,preview)
	local fraction=math.max(0,math.min(1,(value or 0)/maximum))
	f.fraction=fraction
	if meter and not d.native then
		f.ring:Hide()
		drawMeter(f,a,meter,r,d,e,e and c or meter.fill,w,h,scale,fraction,maximum,value)
		f:Show()
		return w,h
	end
	if f.used then
		f.edge:Hide(); f.iconEdge:Hide()
		f.arcStyle=nil
		trim(f,0)
		roundMask(f.icon,f,false)
		f.icon:ClearAllPoints();f.icon:SetAllPoints(f);f.icon:SetTexCoord(.07,.93,.07,.93)
		f.bg:ClearAllPoints();f.bg:SetAllPoints(f)
		f.fill:ClearAllPoints();f.fill:SetPoint("LEFT")
		f.used=nil
	end
	if bar then
		f.fill:SetColorTexture(c[1],c[2],c[3],.65)
		f.fill:SetSize(math.max(.01,w*math.min(1,fraction)),h)
	elseif not original then
		local ok,tex = pcall(texture,a,r,d,e)
		f.icon:SetTexture(ok and tex or "Interface\\Icons\\INV_Misc_QuestionMark")
		if (a.view=="art" or a.view=="icon") and not e then f.icon:SetVertexColor(1,1,1,1)
		else f.icon:SetVertexColor(unpack(c)) end
	end
	f.ring:SetShown(a.view == "ring")
	if a.view == "ring" then
		if d.native then
			local ok,obj=pcall(C_Spell.GetSpellCooldownDuration,d.id)
			if ok and obj and f.ring.SetCooldownFromDurationObject then
				f.ring:SetCooldownFromDurationObject(obj)
			else f.ring:Hide() end
		else
			local total = timed and d.max or 1000
			if fraction<=0 then f.ring:Hide()
			else f.ring:SetCooldown(now()-total*(1-fraction),total) end
		end
	end
	f.text:ClearAllPoints()
	if bar or a.view == "text" then f.text:SetPoint("CENTER",f,"CENTER")
	else f.text:SetPoint("TOP",f,"BOTTOM",0,-3) end
	f.text:SetText(original and a.text=="{name} {value}" and "" or label(a,d,r,value and 100*fraction))
	if bar then f.text:SetTextColor(1,1,1) else f.text:SetTextColor(unpack(c)) end
	f.text:SetScale(math.max(.75,math.min(2.5,scale)))
	f:Show()
	return w,h
end
-- Prepare each possible state once, before combat. The client positions the
-- strip. No live stack value, timers, sounds or chat are inferred from it.
function S.StackIconPlan(a,maximum)
	local plan={side=0}
	for n=a.rules[1].value,maximum do
		local pass,values,idx=S.Evaluate(a,{n})
		if pass then
			values[1].left=nil
			local effect=a.effects[idx]
			local size=a.size*a.scale/100*(effect and effect.scale/100 or 1)
			plan.side=math.max(plan.side,math.ceil(size))
			local step={values=values,idx=idx}
			plan[n]=step
			-- Secondary data may remain readable even when the stacks are not.
			-- Later matching effects take precedence, as in Evaluate.
			for i,e in ipairs(a.effects) do
				if i>(idx or 0) and a.rules[e.trigger].join=="data" then
					step.options=step.options or {}
					step.options[i]=true
					plan.side=math.max(plan.side,math.ceil(a.size*a.scale*e.scale/10000))
				end
			end
		end
	end
	return plan
end
function S.PaintStackIcon(parent,a,step)
	local f=make(parent)
	f.dock=parent
	paintOne(f,a,step.values,step.idx,0,0,false)
	return f
end

local function paint(f,a,values,idx,x,y,preview)
	local w,h=paintOne(f,a,values,idx,x,y,preview)
	local count=a.layers and #a.layers or 0
	if count>0 then
		f.extras=f.extras or {}
		for i,layer in ipairs(a.layers) do
			local child=f.extras[i]
			if not child then
				child=make(f)
				child.dock=f
				child:SetFrameLevel(f:GetFrameLevel()+i)
				f.extras[i]=child
			end
			if child.raw~=layer or child.master~=a then
				child.raw,child.master,child.model=layer,a,S.Layer(a,i)
			end
			local cw,ch=paintOne(child,child.model,values,nil,layer.x,layer.y,preview)
			w=math.max(w,cw+math.abs(layer.x)*2)
			h=math.max(h,ch+math.abs(layer.y)*2)
		end
	end
	if f.extras then for i=count+1,#f.extras do f.extras[i]:Hide() end end
	return w,h
end
-- Render a sample inside the guide only. No driver, profile, sound or chat.
function S.Example(canvas,kind,stacks)
	local f=canvas.example
	if not f then f=make(canvas);f.dock=canvas;canvas.example=f end
	local a=S.New("Demo",408505)
	a.rules[1].kind="stacks"
	a.view=kind=="ring" and "ring" or "bar"
	a.maximum,a.width,a.color=5,216,"blue"
	local style=S.Meter(a)
	style.side=kind=="ring" and "center" or "off"
	style.height=kind=="ring" and 76 or 26
	a[a.view.."Style"]=style
	if kind=="combo" then
		S.AddLayer(a,"icon")
		local icon=a.layers[1]
		icon.x,icon.y,icon.size=-136,0,42
	end
	local effect=S.Effect()
	effect.value,effect.color,effect.scale,effect.animation=5,"red",100,"none"
	a.effects[1]=effect
	local _,values,idx=S.Evaluate(a,{stacks})
	paint(f,a,values,idx,kind=="combo" and 24 or 0,0,true)
	return f
end
-- Mouse editing belongs to the preview only. Never register live alert frames for input.
do
local function limit(v,lo,hi) return math.max(lo,math.min(hi,math.floor(v+.5))) end
local function coord(v) return limit(v,-4000,4000) end
local function zoom(delta) return 1.08^delta end
local function adjust(s,index,x,y,wheel)
	local offsets=ns.validOffsets(s.copyOffsets) and copy(s.copyOffsets) or {}
	local key=tostring(index)
	local p=offsets[key] or {}
	if wheel then
		p.size=limit((p.size or s.size)*zoom(wheel),16,1000)
	else
		p.x=limit((p.x or 0)+x,-8000,8000)
		p.y=limit((p.y or 0)+y,-8000,8000)
	end
	offsets[key]=p
	s.copyOffsets=offsets
end
local function resize(s,factor)
	local size=limit(s.size*factor,16,1000)
	local ratio=size/s.size
	s.size=size
	if #ns.computeSpots(s)<2 then return end
	s.distance=limit(s.distance*ratio,0,500)
	if not ns.validOffsets(s.copyOffsets) then return end
	local offsets=copy(s.copyOffsets)
	for _,p in pairs(offsets) do
		if p.x then p.x=limit(p.x*ratio,-8000,8000) end
		if p.y then p.y=limit(p.y*ratio,-8000,8000) end
		if p.size then p.size=limit(p.size*ratio,16,1000) end
	end
	s.copyOffsets=offsets
end
-- Scale from the initial dimensions, even after hitting a size limit.
local function resizePicture(s,index,drag)
	if not drag.base then
		drag.base={size=s.size,distance=s.distance,offsets=s.copyOffsets}
	end
	local base=drag.base
	s.copyOffsets=base.offsets
	if index then
		local offsets=ns.validOffsets(base.offsets) and copy(base.offsets) or {}
		local key=tostring(index)
		local part=offsets[key] or {}
		part.size=limit((part.size or base.size)*drag.factor,16,1000)
		offsets[key]=part
		s.copyOffsets=offsets
	else
		s.size,s.distance=base.size,base.distance
		resize(s,drag.factor)
	end
end
local function measurements(p)
	for i,b in ipairs(p.boxes) do
		local item=p.items and p.items[i]
		if item and p.measures then
			if not b.measure then
				local badge=CreateFrame("Frame",nil,b)
				badge:SetSize(108,31)
				badge:SetPoint("TOP",b,"BOTTOM",0,-2)
				badge:SetClampedToScreen(true)
				local bg=badge:CreateTexture(nil,"BACKGROUND")
				bg:SetAllPoints()
				bg:SetColorTexture(.015,.028,.05,.92)
				badge.label=badge:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
				badge.label:SetPoint("CENTER")
				b.measure=badge
			end
			local function round(v) return math.floor(v+.5) end
			b.measure.label:SetText(("%d × %d\n|cff85deffX %d   Y %d|r"):format(
				round(item.width),round(item.height),round(item.x),round(item.y)))
			b.measure:Show()
		elseif b.measure then b.measure:Hide() end
	end
end
function S.Grid(root,step,measures)
	local p=root.placement
	p.step,p.measures=step,measures
	measurements(p)
end
local function highlight(p,hover)
	p.hover=hover
	measurements(p)
	for i,b in ipairs(p.boxes) do
		local lit=hover and (p.group or hover==i)
		for _,edge in ipairs(b.edges) do edge:SetShown(not not lit) end
	end
end
local function selectMode(p,group)
	p.group=group
	p.next:SetEnabled(not group)
	p.single:SetText((not group and "|cff64deff" or "|ffaaaaaa")..L("Individual","Einzeln").."|r")
	p.all:SetText((group and "|cff64deff" or "|ffaaaaaa")..L("Group","Gruppe").."|r")
	p.single:Enable();p.all:Enable()
	if group then p.all:Disable() else p.single:Disable() end
	highlight(p,nil)
end
local function newBox(p,i)
	local b=CreateFrame("Button",nil,p)
	b:SetFrameLevel(p:GetFrameLevel()+i)
	b:EnableMouseWheel(true)
	b:RegisterForDrag("LeftButton")
	b.edges={}
	for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
		local edge=b:CreateTexture(nil,"OVERLAY")
		edge:SetColorTexture(.26,.86,1,.95)
		if side=="TOP" or side=="BOTTOM" then
			edge:SetPoint(side.."LEFT");edge:SetPoint(side.."RIGHT");edge:SetHeight(2)
		else
			edge:SetPoint("TOP"..side);edge:SetPoint("BOTTOM"..side);edge:SetWidth(2)
		end
		edge:Hide()
		b.edges[#b.edges+1]=edge
	end
	local grip=CreateFrame("Button",nil,b)
	b.grip=grip
	grip:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT")
	grip:SetSize(20,20)
	grip:RegisterForDrag("LeftButton")
	grip:EnableMouseWheel(true)
	local tile=grip:CreateTexture(nil,"BACKGROUND")
	tile:SetAllPoints()
	tile:SetColorTexture(.015,.09,.13,.96)
	b.edges[#b.edges+1]=tile
	tile:Hide()
	for j=1,3 do
		local line=grip:CreateTexture(nil,"OVERLAY")
		line:SetPoint("BOTTOMRIGHT",grip,"BOTTOMRIGHT",-3,3+(j-1)*4)
		line:SetSize(14-(j-1)*5,2)
		line:SetColorTexture(.3,.9,1,1)
		line:Hide()
		b.edges[#b.edges+1]=line
	end
	b:SetScript("OnEnter",function() if not p.drag then highlight(p,i) end end)
	b:SetScript("OnLeave",function() if not p.drag then highlight(p,nil) end end)
	b:SetScript("OnMouseWheel",function(_,delta)
		if not locked() and not p.drag and p.edit then p.edit(i,p.group,0,0,delta,true) end
	end)
	grip:SetScript("OnEnter",b:GetScript("OnEnter"))
	grip:SetScript("OnLeave",b:GetScript("OnLeave"))
	grip:SetScript("OnMouseWheel",b:GetScript("OnMouseWheel"))
	local function update()
		local drag=p.drag
		if not drag or locked() then return end
		local x,y=GetCursorPosition()
		local scale=UIParent:GetEffectiveScale()
		if drag.corner then
			-- Project cursor motion onto the diagonal, keeping the center fixed.
			local w,h=drag.width,drag.height
			local factor=math.max(.001,1+2*((x-drag.x)*w-(y-drag.y)*h)/(scale*(w*w+h*h)))
			if factor~=drag.factor then
				drag.factor=factor
				drag.edit(i,drag.group,0,0,nil,false,drag)
			end
			return
		end
		-- Always quantize the total motion from the initial grab. Slow movement
		-- and fractional layer scales must not accumulate rounding errors.
		local step=p.step
		if IsShiftKeyDown and IsShiftKeyDown() then step=nil end
		local function offset(cursor,origin,center)
			local d=(cursor-origin)/scale
			if step then d=math.floor((center+d)/step+.5)*step-center end
			return math.floor(d/drag.unit+.5)*drag.unit
		end
		local dx,dy=offset(x,drag.x,drag.cx),offset(y,drag.y,drag.cy)
		local mx,my=dx-drag.dx,dy-drag.dy
		drag.dx,drag.dy=dx,dy
		if mx~=0 or my~=0 then drag.edit(i,drag.group,mx,my,nil,false) end
	end
	local function start(handle)
		if locked() or not p.edit or p.drag then return end
		local x,y=GetCursorPosition()
		local item=p.items[i]
		p.drag={x=x,y=y,dx=0,dy=0,group=p.group,edit=p.edit,
			cx=p.group and p.cx or item.x,cy=p.group and p.cy or item.y,
			unit=not p.group and item.many and item.scale or 1}
		if handle==grip then
			p.drag.corner,p.drag.factor=true,1
			p.drag.width,p.drag.height=math.max(1,item.width),math.max(1,item.height)
		end
		highlight(p,i)
		handle:SetScript("OnUpdate",update)
	end
	local function stop(handle)
		local drag=p.drag
		if not drag then return end
		update()
		handle:SetScript("OnUpdate",nil)
		p.drag=nil
		highlight(p,nil)
		drag.edit(i,drag.group,0,0,nil,true)
	end
	for _,handle in ipairs({b,grip}) do
		handle:SetScript("OnDragStart",start)
		handle:SetScript("OnDragStop",stop)
		handle:SetScript("OnHide",function(self) self:SetScript("OnUpdate",nil) end)
	end
	p.boxes[i]=b
	return b
end
local function controls(root,items,cx,cy,edit)
	local p=root.placement
	if not p then
		p=CreateFrame("Frame",nil,root)
		root.placement=p
		p:SetAllPoints(root)
		p:SetFrameLevel(root:GetFrameLevel()+8)
		p.boxes={}
		p:SetScript("OnHide",function() p.drag=nil;p.edit=nil;highlight(p,nil) end)
		local bar=CreateFrame("Frame",nil,p)
		p.bar=bar
		bar:SetFrameLevel(p:GetFrameLevel()+80)
		bar:SetSize(284,48)
		bar:SetClampedToScreen(true)
		local bg=bar:CreateTexture(nil,"BACKGROUND")
		bg:SetAllPoints();bg:SetColorTexture(.025,.045,.08,.92)
		for j,key in ipairs({"single","all"}) do
			local button=CreateFrame("Button",nil,bar,"UIPanelButtonTemplate")
			p[key]=button
			button:SetPoint("TOPLEFT",bar,"TOPLEFT",5+(j-1)*94,-3)
			button:SetSize(92,22)
			button:SetScript("OnClick",function() selectMode(p,key=="all") end)
		end
		-- Cycle hit regions as well as the outline so even coincident pictures can be grabbed.
		p.next=CreateFrame("Button",nil,bar,"UIPanelButtonTemplate")
		p.next:SetSize(86,22)
		p.next:SetPoint("TOPRIGHT",bar,"TOPRIGHT",-5,-3)
		p.next:SetText(L("Next","Weiter"))
		p.next:SetScript("OnClick",function()
			p.front=(p.front or 0)%p.count+1
			for i,b in ipairs(p.boxes) do b:SetFrameLevel(p:GetFrameLevel()+(i==p.front and 72 or i)) end
			highlight(p,p.front)
		end)
		p.hint=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
		p.hint:SetPoint("BOTTOM",bar,"BOTTOM",0,6)
		p.hint:SetText(L("Resize · drag bottom right or scroll","Größe ändern · unten rechts ziehen oder scrollen"))
		selectMode(p,false)
	end
	p.items,p.cx,p.cy=items,cx,cy
	if p.drag then measurements(p);return end
	p.edit=edit
	p:Show()
	local many=#items>1
	p.count=#items
	p.single:SetShown(many);p.all:SetShown(many);p.next:SetShown(many)
	p.bar:SetHeight(many and 48 or 24)
	local highest
	for i,item in ipairs(items) do
		local b=p.boxes[i] or newBox(p,i)
		b:ClearAllPoints()
		b:SetAllPoints(item.region)
		local side=math.max(8,math.min(20,item.width/2,item.height/2))
		b.grip:SetScale(side/20)
		b:Show()
		if not highest or item.top>highest.top then highest=item end
	end
	for i=#items+1,#p.boxes do p.boxes[i]:Hide() end
	p.bar:ClearAllPoints()
	p.bar:SetPoint("BOTTOM",root,"CENTER",0,(highest and highest.top or 0)+10)
	measurements(p)
end
function S.PositionNormal(root,alert,spots)
	if ns.state.moving~=alert then
		if root.placement then root.placement:Hide() end
		return
	end
	local s=alert.s
	local items={}
	local startX,startY=s.x,s.y
	for i,spot in ipairs(spots) do
		local side=spot.size or s.size
		items[i]={region=root.graphics[i].back,top=root:GetHeight()/2,x=s.x+spot.x,y=s.y+spot.y,width=side,height=side}
	end
	controls(root,items,s.x,s.y,function(i,group,x,y,wheel,done,drag)
		if ns.state.moving~=alert or s~=alert.s then return end
		if drag then
			resizePicture(s,not group and #spots>1 and i,drag)
			ns.applyPreview(alert)
		elseif wheel or x~=0 or y~=0 then
			if wheel and IsShiftKeyDown and IsShiftKeyDown() and s.display~="icon" then
				s.angle=((s.angle or 0)+wheel*15)%360
			elseif group or #spots==1 then
				if wheel then resize(s,zoom(wheel))
				elseif ns.movePreview(alert,coord(s.x+x),coord(s.y+y)) then
					alert.lastMove.x,alert.lastMove.y=startX,startY
				end
			else adjust(s,i,x,y,wheel) end
			if not done then ns.applyPreview(alert) end
		end
		if done then
			ns.applyPreview(alert)
			if ns.RefreshOptions then ns.RefreshOptions() end
			ns.scheduleBuild(alert)
		end
	end)
end
-- Children use coordinates relative to the main element. Counter-move them when
-- dragging the main element alone so their screen positions remain unchanged.
local function translate(a,index,group,x,y)
	local l=S.Layer(a,index)
	if group then l=a end
	local nx,ny=coord(l.x+x),coord(l.y+y)
	if not group and index==0 then
		for _,c in ipairs(a.layers or {}) do
			c.x,c.y=coord(c.x+l.x-nx),coord(c.y+l.y-ny)
		end
	end
	l.x,l.y=nx,ny
end
local function scaleAll(a,factor)
	for i=0,#(a.layers or {}) do
		local item=S.Layer(a,i)
		factor=math.min(250/item.scale,math.max(25/item.scale,factor))
	end
	for i=0,#(a.layers or {}) do
		local item=S.Layer(a,i)
		item.scale=limit(item.scale*factor,25,250)
		if i>0 then item.x,item.y=coord(item.x*factor),coord(item.y*factor) end
	end
end
function S.PositionAdvanced(root,a,update)
	if not update then
		if root.placement then root.placement:Hide() end
		return
	end
	root:EnableMouse(false)
	local items={}
	for i=0,#(a.layers or {}) do
		local frame=i==0 and root or root.extras[i]
		local top=i==0 and 0 or a.layers[i].y
		local left=i==0 and 0 or a.layers[i].x
		if frame.editSpots then
			for j,spot in ipairs(frame.editSpots) do
				local back=frame.graphics[(j-1)*frame.editParts+1].back
				local side=(spot.size or frame.editSize)*frame.editScale
				items[#items+1]={index=i,region=back,spot=j,many=#frame.editSpots>1,
					x=a.x+left+spot.x*frame.editScale,y=a.y+top+spot.y*frame.editScale,width=side,height=side,
					scale=frame.editScale,top=top+(spot.y+(spot.size or frame.editSize)/2)*frame.editScale}
			end
		else
			items[#items+1]={index=i,region=frame,top=top+frame:GetHeight()/2,
				x=a.x+left,y=a.y+top,width=frame:GetWidth(),height=frame:GetHeight()}
		end
	end
	controls(root,items,a.x,a.y,function(n,group,x,y,wheel,done,drag)
		local item=items[n]
		local l=S.Layer(a,item.index)
		if drag then
			if group and #(a.layers or {})>0 then
				drag.layers=drag.layers or {}
				for j=0,#a.layers do
					local layer=S.Layer(a,j)
					local base=drag.layers[j] or {scale=layer.scale,x=layer.x,y=layer.y}
					drag.layers[j]=base
					layer.scale,layer.x,layer.y=base.scale,base.x,base.y
				end
				scaleAll(a,drag.factor)
			elseif item.spot then
				local g=S.GraphicsDraft(l).s
				resizePicture(g,not group and item.many and item.spot,drag)
				S.ApplyGraphics(l,g)
			else
				drag.startScale=drag.startScale or l.scale
				l.scale=limit(drag.startScale*drag.factor,25,250)
			end
		elseif wheel or x~=0 or y~=0 then
			if wheel and item.spot and IsShiftKeyDown and IsShiftKeyDown() then
				local g=S.GraphicsDraft(l).s
				if g.display~="icon" then g.angle=(g.angle+wheel*15)%360;S.ApplyGraphics(l,g) end
			elseif group and #(a.layers or {})>0 then
				if wheel then scaleAll(a,zoom(wheel)) else translate(a,0,true,x,y) end
			elseif (item.many and not group) or (item.spot and wheel) then
				local g=S.GraphicsDraft(l).s
				if group or not item.many then resize(g,zoom(wheel))
				else adjust(g,item.spot,x/item.scale,y/item.scale,wheel) end
				S.ApplyGraphics(l,g)
			elseif wheel then l.scale=limit(l.scale*zoom(wheel),25,250)
			else translate(a,item.index,group,x,y) end
		end
		update(done,item.index)
	end)
end
end

local preview,mini
function S.Preview(a,mock,move,test,dock)
	if not dock and mini then mini:Hide() end
	if not a then
		if preview then
			if preview.dragging then preview:StopMovingOrSizing() end
			preview.dragging,preview.move=nil,nil
			preview:Hide()
		end
		return
	end
	local pass,values,idx,reason = S.Evaluate(a,mock)
	if not preview then
		preview = make()
		S.preview=preview
		preview:SetMovable(true)
		preview:SetFrameStrata("HIGH")
		preview:RegisterForDrag("LeftButton")
		preview:SetScript("OnDragStart",function(self)
			if not self.move or locked() then return end
			self.dragging=true
			self:StartMoving()
		end)
		preview:SetScript("OnDragStop",function(self)
			if not self.dragging then return end
			self:StopMovingOrSizing()
			self.dragging=nil
			local x,y=self:GetCenter()
			local cx,cy=UIParent:GetCenter()
			if self.move and x and cx then self.move(math.floor(x-cx+.5),math.floor(y-cy+.5)) end
		end)
	end
	preview.opacity=test and pass~=true and .26 or 1
	preview.move=move
	preview:EnableMouse(move~=nil)
	if not preview.dragging then paint(preview,a,values,idx,a.x,a.y,true) end
	if dock then
		if not mini then
			mini=make(dock)
			S.miniPreview=mini
			mini.text:SetWordWrap(false)
		end
		if mini.dock~=dock then mini:SetParent(dock);mini.dock=dock end
		mini.opacity=1
		local width,height=paint(mini,a,values,idx,0,0,true)
		local factor=math.min(1.4,(dock.previewWidth or 184)/width,(dock.previewHeight or (a.text~="" and 43 or 61))/height)
		mini:SetScale(factor)
		mini.text:SetWidth((dock.previewWidth or 182)/factor/math.max(.75,math.min(2.5,a.scale/100)))
	end

	return pass,values,idx,reason
end

local function loaded(a)
	if not a.enabled then return "off" end
	local source=S.RuleSource(a,a.rules[1])
	if source and source.def.needBuffTotem and not (ns.Totems and ns.Totems.BuffTotemStanding and ns.Totems.BuffTotemStanding()) then return "totem" end
	if a.class ~= owner() or not a.native and a.spec ~= "" and a.spec ~= ns.currentSpec() then return "spec" end
	if a.zone ~= "" and a.zone ~= GetRealZoneText() and a.zone ~= GetZoneText() then return "zone" end
	if a.talent > 0 and known(a.talent) ~= 1 then return "talent" end
	if a.gear > 0 and read({kind="equipped",id=a.gear}) ~= 1 then return "gear" end
	local area = a.area
	if area == "solo" and IsInGroup() or area == "party" and (not IsInGroup() or IsInRaid())
		or area == "raid" and not IsInRaid() or area == "instance" and not IsInInstance() then return "area" end
	if area == "pvp" then local _,kind = IsInInstance(); if kind ~= "pvp" and kind ~= "arena" then return "area" end end
end
function S.Check(a)
	cache = {}
	local ok,reason = pcall(loaded,a)
	if not ok then reason = "?" end
	local pass,values,idx,block = S.Evaluate(a)
	return pass,values,idx,block,reason
end
local frames,driver,chatAt = {},nil,0
S.frames = frames
local function fire(a,st,i)
	local effect = a.effects[st.effect]
	local audio = effect and effect.sound > 0 and effect.sound or a.sound
	if now() < (st.after or 0) then return end
	st.after = now()+a.cooldown
	if audio > 0 and PlaySoundFile then pcall(PlaySoundFile,ns.SOUNDS[audio].file,"Master") end
	if a.notice then ns.msg(label(a,st.values[a.source],a.rules[a.source])) end
	if a.chat ~= "" and S.chatAllowed == a and not locked() and now() >= chatAt and IsInGroup and IsInGroup() then
		local send = C_ChatInfo and C_ChatInfo.SendChatMessage or SendChatMessage
		if send then
			chatAt = now()+60
			local instance=LE_PARTY_CATEGORY_INSTANCE and IsInGroup(LE_PARTY_CATEGORY_INSTANCE)
				pcall(send,a.chat,instance and "INSTANCE_CHAT" or (IsInRaid() and "RAID" or "PARTY"))
		end
	end
end
local function higherPriority(i,j)
	local a,b = data()[i],data()[j]
	return a.priority > b.priority or a.priority == b.priority and i < j
end
-- Hidden health, mana and cooldowns can drive a visual threshold through
-- client curves. Never interpret the returned alpha or fire notifications.
local function thresholdAlpha(a,r,st,j)
	if not (C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType) then return end
	local k=r.kind
	local ready=k=="ready" and r.op==">=" and r.value==1
	if not ready and k~="health" and k~="mana" then return end
	if not ready and (not UnitExists(r.unit) or r.value>100 or r.op=="=" or r.op=="!=") then return end
	st.curves=st.curves or {}
	local curve=st.curves[j]
	if not curve then
		curve=C_CurveUtil.CreateCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		local down=ready or r.op=="<" or r.op=="<="
		local edge=ready and .001 or r.value/100
		if not ready and (r.op==">" or r.op=="<=") then edge=edge+.000001 end
		if edge>0 then curve:AddPoint(0,down and 1 or 0) end
		curve:AddPoint(edge,down and 0 or 1)
		st.curves[j]=curve
	end
	if k=="health" and UnitHealthPercent then return UnitHealthPercent(r.unit,false,curve) end
	if k=="mana" and UnitPowerPercent then return UnitPowerPercent(r.unit,0,true,curve) end
	if ready and C_Spell and C_Spell.GetSpellCooldownDuration then
		local source=S.RuleSource(a,r)
		local id=source and ns.readySpellOf(source) or r.id
		if ns.learnedSpellID(id)~=true then return end
		local cd=C_Spell.GetSpellCooldown(id)
		if secret(cd) or not cd or secret(cd.isEnabled) or cd.isEnabled==false or cd.isEnabled==0 then return end
		local duration=C_Spell.GetSpellCooldownDuration(id)
		if duration then return duration:EvaluateRemainingDuration(curve,0) end
	end
end

local opposite={["<"]=">=",[">="]="<",[">"]="<=",["<="]=">"}
local function visualReaction(a,st)
	for index=#a.effects,(st.effect or 0)+1,-1 do
		local e=a.effects[index]
		local r=a.rules[e.trigger]
		if r.join=="data" and st.values[e.trigger].v==nil and opposite[e.op] and (r.kind=="health" or r.kind=="mana") then
			local test={unit=r.unit,kind=r.kind,op=e.op,value=e.value}
			local match=thresholdAlpha(a,test,st,"match"..index)
			test.op=opposite[e.op]
			local other=thresholdAlpha(a,test,st,"other"..index)
			if (secret(match) or match~=nil) and (secret(other) or other~=nil) then
				return {index=index,match=match,other=other}
			end
		end
	end
end

local guarded={}
local function visualFallback(i,a,st)
	if st.reason or st.pass~=nil or a.layout~="fixed" or a.group~="" then return false end
	local native=st.backup and st.values[1].match==nil
	if native then
		local unit=a.rules[1].unit
		if unit=="target" then
			if not UnitExists(unit) or UnitIsDeadOrGhost and safe(UnitIsDeadOrGhost(unit)) then return false end
			if S.RuleSource(a,a.rules[1]) and UnitCanAttack and safe(UnitCanAttack("player",unit))==false then return false end
		end
	end
	local alpha,second
	local count=0
	for j,r in ipairs(a.rules) do
		if r.join=="or" then return false end
		if r.join~="data" and not (native and j==1) and not st.values[j].match then
			if st.values[j].match==false or count>=2 then return false end
			local value=thresholdAlpha(a,r,st,j)
			if not secret(value) and value==nil then return false end
			count=count+1
			if count==1 then alpha=value else second=value end
		end
	end
	if native then
		if count>1 or st.backup.def.kind=="stacks" and count>0 then return false end
		return true,alpha
	end
	if count==0 then return false end
	local mask=guarded[i]
	if not mask then
		mask=CreateFrame("Frame",nil,UIParent)
		mask:SetAllPoints(UIParent)
		mask:SetFrameStrata("MEDIUM")
		mask.inner=CreateFrame("Frame",nil,mask)
		mask.inner:SetAllPoints(mask)
		mask.frame=make(mask.inner)
		guarded[i]=mask
	end
	mask:SetAlpha(alpha)
	if count==2 then mask.inner:SetAlpha(second) else mask.inner:SetAlpha(1) end
	paint(mask.frame,a,st.values,st.effect,a.x,a.y)
	mask:Show()
	return false,nil,true
end

local function drawAlert(i,a,st,dx,dy)
	local f = frames[i] or make()
	frames[i] = f
	return paint(f,a,st.values,st.effect,a.x+dx,a.y-dy)
end
local function render(group)
	if #group>1 then table.sort(group,higherPriority) end
	local dx,dy,visible = 0,0,false
	for _,i in ipairs(group) do
		local a,st = data()[i],S.state[i]
		st.suppressed = visible and a.layout == "first"
		if not st.suppressed then
			-- A failed texture or widget must not stop unrelated displays.
			local ok,w,h = pcall(drawAlert,i,a,st,dx,dy)
			if ok then
				visible = true
				st.drawError = nil
				if a.layout == "row" then dx = dx+w+a.gap elseif a.layout == "column" then dy = dy+h+a.gap+18 end
				if not st.previously or st.lastEffect ~= st.effect then
					local sent,err = pcall(fire,a,st,i)
					if not sent and not st.notifyError then
						st.notifyError=true
						ns.msg(a.name.." · "..tostring(err))
					end
				end
				st.shown,st.lastEffect = true,st.effect
			elseif not st.drawError then
				st.drawError = true
				ns.msg(a.name.." · "..tostring(w))
			end
		end
	end
end
local function gate(a)
	if not a.enabled then return false end
	if a.zone~="" or a.area~="all" or a.talent>0 or a.gear>0 then
		local ok,reason=pcall(loaded,a)
		if not ok or reason then return false end
	end
	for j=a.native+1,#a.rules do
		local r=a.rules[j]
		if r.join~="data" then
			local ok,v,_,_,_,_,timer=pcall(read,r)
			if not ok or secret(v) then return false end
			if not (timer and r.op==">" and r.value==0) and (type(v)~="number" or not compare(v,r.op,r.value)) then return false end
		end
	end
	return true
end
local function needsGate(a)
	return #a.rules>a.native or a.zone~="" or a.area~="all" or a.talent>0 or a.gear>0
end
function S.Tick()
	cache = {}
	local changed=false
	local groups = {}
	for i,a in ipairs(data()) do
		local st = S.state[i]
		if st and a.native then
			if needsGate(a) then
				local pass=gate(a)
				if st.pass~=pass then changed=true;st.pass=pass end
			end
		elseif st then
			local started = debugprofilestop and debugprofilestop()
			local ok,reason = pcall(loaded,a)
			st.reason = ok and reason or nil
			if not ok then st.reason = "?" end
			st.previously,st.shown,st.suppressed = st.shown,false,false
			local branch
			if st.reason then
				st.pass,st.values,st.effect,st.block=false,nil,nil,nil
			else
				st.pass,st.values,st.effect,st.block = S.Evaluate(a,nil,true)
				if st.pass~=false and st.backup and st.backup.current and st.backup.current.variants then
					local ok,result=pcall(visualReaction,a,st)
					if ok then branch=result end
				end
				if st.pass and not branch then
					local k = a.group ~= "" and a.group or i
					local group=groups[k]
					if not group then group={};groups[k]=group end
					group[#group+1]=i
				end
			end
			local ok,use,alpha,masked=pcall(visualFallback,i,a,st)
			if guarded[i] and not (ok and masked) then guarded[i]:Hide() end
			if st.backup then
				if ok and (use or st.pass and branch) then ns.Proc.backupVisible(st.backup,true,st.effect,alpha,branch)
				else ns.Proc.backupVisible(st.backup,false) end
			end
			if started then st.ms = (st.ms or 0)*.9+(debugprofilestop()-started)*.1 end
		end
	end
	if changed then ns.updateConditions() end
	for _,group in pairs(groups) do render(group) end
	for i,f in pairs(frames) do if f:IsShown() and (not S.state[i] or not S.state[i].shown) then f:Hide() end end
end
local eventMap = { UNIT_SPELLCAST_START="cast", UNIT_SPELLCAST_SUCCEEDED="success", UNIT_SPELLCAST_INTERRUPTED="interrupted",
	PLAYER_REGEN_DISABLED="combatStart", PLAYER_REGEN_ENABLED="combatEnd", PLAYER_DEAD="death" }
-- Index only enabled rules of the current class. Avoid scanning every alert
-- on every cast, and coalesce aura bursts before the next refresh.
local watch, auraUnits, pendingCast, pendingAura = {}, {}
local function watchRules(a,previousEvents)
	for i=(a.native or 0)+1,#a.rules do
		local r=a.rules[i]
		local k=r.kind
		if k=="event" then
			watch[r.event]=watch[r.event] or {}
			local key=r.event..":"..r.id
			watch[r.event][r.id]=key
			if previousEvents then events[key]=previousEvents[key] end
		elseif k=="buff" or k=="debuff" or k=="stacks" or k=="time" or k=="debuffTime" or k=="cdmBuff" then
			auraUnits[r.unit]=true
		end
	end
end
local function onEvent(frame,event,unit,castID,id)
	if event == "PLAYER_LOGIN" then S.Restart(); return end
	if event == "PLAYER_REGEN_DISABLED" then S.Preview(nil); if S.window then S.window:Hide() end end
	if event=="PLAYER_TARGET_CHANGED" then
		for _,st in pairs(S.state) do
			local b=st.backup
			if b and b.current and b.def.unit=="target" then
				ns.Proc.backupVisible(b,false)
				for _,container in ipairs(b.current.containers) do
					pcall(container.SetUnit,container,"target")
					pcall(container.UpdateAllAuras,container)
				end
			end
		end
		pendingAura=true
		return
	end
	if (event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED") and not locked() then
		for i,st in pairs(S.state) do
			if st.retry then
				st.retry=nil
				local ok,b=pcall(ns.Proc.backup,data()[i])
				if ok then st.backup=b end
			end
		end
	end
	if event=="UNIT_AURA" then
		if not secret(unit) and auraUnits[unit] then pendingAura=true end
		return
	end
	local ids=watch[eventMap[event]]
	if not ids or event:find("^UNIT") and (secret(unit) or unit~="player") then return end
	local exact=not secret(id) and ids[id]
	if not exact and not ids[0] then return end
	local at=now()
	if exact then events[exact]=at end
	if ids[0] then events[ids[0]]=at end
	pendingCast=true
end
function S.Restart(changed,deleted)
	for _,mask in pairs(guarded) do mask:Hide() end
	if not driver then return end
	-- A single edit must not release another alert's native combat frames.
	-- Only a full reload (profile, undo, login) discards all runtime state.
	local retained,previousEvents={},events
	for i,st in pairs(S.state) do
		if changed and i~=changed then
			local nextIndex=deleted and i>changed and i-1 or i
			retained[nextIndex]=st
		elseif st.backup then
			ns.procRelease(st.backup)
		end
	end
	S.state,events = {},{}
	watch,auraUnits,pendingCast,pendingAura={},{},false,false
	S.chatAllowed = nil
	for i,f in pairs(frames) do
		if not retained[i] or f.alert~=data()[i] then f:Hide() end
	end
	local active = false
	local oldNative,oldReplaced,oldOverrides=native,replaced,overrides
	overrides={}
	links,native,replaced,cache={},{},{},{}
	for i,a in ipairs(data()) do
		if validate(a) then
			if a.classic then
				links[a.class]=links[a.class] or {}
				links[a.class][a.classic]=i
			end
			if a.class == owner() then
				if a.enabled then watchRules(a,retained[i] and previousEvents) end
				if a.native then
					native[a.classic]=a
					if drawn(a) then
						overrides[a.classic]=changed and oldNative[a.classic]==a and oldOverrides[a.classic]
							or {settings=geometry(a,copy(a.graphics))}
					end
					if a.enabled then
						S.state[i]={pass=gate(a)}
						if needsGate(a) then active=true end
					end
				else
					if a.classic then replaced[a.classic]=true end
					if a.enabled then
						if retained[i] then
							S.state[i]=retained[i]
						else
							local ok,backup,retry=pcall(ns.Proc.backup,a)
							S.state[i]={backup=ok and backup or nil,retry=retry or locked()}
						end
						active=true
					end
				end
			end
		end
	end
	-- Do not reset timers, re-register sounds or rebuild the layout just for changing views.
	local rebuild,refresh=false,false
	for _,alert in ipairs(ns.alerts) do
		local key=alert.key
		if alert.s and (oldNative[key] or native[key] or oldReplaced[key] or replaced[key]) then
			local enabled=alert.s.enabled
			if oldNative[key] then enabled=oldNative[key].enabled end
			local visualChanged=oldOverrides[key]~=overrides[key]
			if oldReplaced[key]~=replaced[key] or enabled~=S.Enabled(alert) or visualChanged then
				ns.flushBuild(alert)
				rebuild=true
			elseif (native[key] and needsGate(native[key])) or (oldNative[key] and needsGate(oldNative[key])) then
				refresh=true
			end
		end
	end
	if rebuild then ns.updateEngineSounds() end
	if refresh then ns.updateConditions() end
	driver:SetShown(active)
	local elapsed = .2
	driver:SetScript("OnUpdate",active and function(_,dt)
		elapsed = elapsed+dt
		if pendingCast or elapsed >= .15 or (pendingAura and elapsed >= .05) then
			pendingCast,pendingAura=false,false
			elapsed = 0
			local ok,err = pcall(S.Tick)
			if not ok then
				driver:Hide()
				for _,mask in pairs(guarded) do mask:Hide() end
				for _,f in pairs(frames) do f:Hide() end
				ns.msg(L("Advanced","Erweitert").." · "..tostring(err))
			end
		end
	end or nil)
	if auraUnits.target then driver:RegisterEvent("PLAYER_TARGET_CHANGED") else driver:UnregisterEvent("PLAYER_TARGET_CHANGED") end
	if next(auraUnits) then driver:RegisterEvent("UNIT_AURA") else driver:UnregisterEvent("UNIT_AURA") end
	for name,kind in pairs(eventMap) do
		if watch[kind] or name == "PLAYER_REGEN_DISABLED" or name=="PLAYER_REGEN_ENABLED" then driver:RegisterEvent(name) else driver:UnregisterEvent(name) end
	end
end
driver = CreateFrame("Frame")
driver:RegisterEvent("PLAYER_LOGIN")
driver:RegisterEvent("PLAYER_ENTERING_WORLD")
driver:RegisterEvent("PLAYER_REGEN_DISABLED")
driver:SetScript("OnEvent",onEvent)
S.driver = driver

-- The original stays intact. Only an explicit save links the advanced version.
function S.FromAlert(alert)
	local def,s = alert.def,alert.s
	local id
	for k,on in pairs(s.spellIDs or {}) do if on and type(k) == "number" and (not id or k < id) then id=k end end
	if def.kind=="ready" and not def.items then
		id=ns.readySpellOf(alert) or id
	end
	if alert.key=="maelstrom" and s.spellIDs and s.spellIDs[408505] then id=408505 end
	if not id then id=(def.castIDs or {})[1] end
	local a = S.New(s.caption and s.caption ~= "" and s.caption or def.title,id)
	a.animation=ns.motion(s)
	if s.display=="texture" and ns.TEXTURES[s.texture] then a.view,a.art="art",s.texture end
	if alert.key and ns.alerts[alert.key]==alert then
		a.view,a.visual,a.text="original",alert.key,""
	end
	a.icon=tonumber(s.iconSpell) or 0
	if s.sound=="added" or s.sound=="threshold" then
		for i,sound in ipairs(ns.SOUNDS) do if sound.file==s.soundFile then a.sound=i end end
	end
	a.class = def.class or owner()
	a.x,a.y,a.size = math.floor((s.x or 0)+.5),math.floor((s.y or 110)+.5),math.max(12,math.min(1000,math.floor(s.size or 48)))
	a.spec = (s.specs or ""):match("^%a+$") or ""
	local r = a.rules[1]
	r.unit = def.unit or "player"
	r.kind = def.filter and def.filter:find("HARMFUL") and "debuff" or "buff"
	r.mine = def.filter and def.filter:find("PLAYER") ~= nil or false
	if def.kind == "ready" then
		r.kind = s.invert and "cooldown" or "ready"
		if s.invert then r.op,r.value=">",0 end
		if def.items and def.items[1] then r.kind,r.id,r.op,r.value="item",def.items[1],s.invert and ">" or "=",0 end
	elseif def.kind == "stacks" then r.kind,r.value,a.maximum = "stacks",s.threshold or 1,def.maxStacks or 5
	elseif def.kind == "totem" then r.kind,r.id,r.value,r.op = "totem",def.element or 1,0,"="
	elseif def.kind == "weapon" then r.kind,r.id,r.value,r.op = "weapon",1,0,"="
	elseif def.kind == "pet" then r.kind,r.unit,r.op,r.value = "exists","pet","=",0
	elseif (def.kind == "missing") ~= (s.invert == true) then r.op,r.value = "=",0 end
	local function add(kind,unit,id,op,value)
		if #a.rules>=12 then return end
		local check=S.Trigger(kind,id)
		check.unit,check.op,check.value=unit or "player",op or ">=",value or 1
		a.rules[#a.rules+1]=check
	end
	if s.combatOnly then add("combat") end
	if r.kind=="ready" then
		if s.needTarget then add("exists","target") end
		if s.needCasting then add("cast","target") end
		if s.needRange or s.outOfRange then add("range","target",id,"=",s.outOfRange and 0 or 1) end
		if s.needUsable then add("usable","player",id) end
	end
	if s.needBoss then add("boss","target") end
	if s.needEnemies then add("enemies","player",s.enemyRange or 10,">=",s.minEnemies or 1) end
	local function bounds(kind,unit,low,high)
		if low and low>0 and low<100 then add(kind,unit,0,">=",low) end
		if high and high>0 and high<100 then add(kind,unit,0,"<=",high) end
	end
	bounds("mana","player",s.minMana,s.maxMana)
	bounds("health","player",s.minOwnHealth,s.maxOwnHealth)
	if r.unit=="target" or r.kind=="ready" and s.needTarget then bounds("health","target",s.minHealth,s.maxHealth) end
	return a
end
-- Store a reference to the real normal settings, including class-specific fields,
-- learned spell ranks, placement dependencies, timers, sounds and rotation rules.
function S.Extend(alert,class)
	local a=S.FromAlert(alert)
	a.class,a.classic,a.enabled=class,alert.key,not not alert.s.enabled
	if not validate(a) or alert.def.kind=="combo" or alert.def.kind=="count" then
		local safe=S.New(plain(alert.def.title,80) and alert.def.title:find("%S") and alert.def.title or alert.key)
		safe.class,safe.classic,safe.enabled=class,alert.key,a.enabled
		safe.visual,safe.view,safe.text=alert.key,"original",""
		safe.x,safe.y,safe.size=math.max(-4000,math.min(4000,a.x)),math.max(-4000,math.min(4000,a.y)),a.size
		safe.rules[1]=S.Trigger("normal")
		a=safe
	end
	a.native=#a.rules
	return a
end
-- Only the additional filters belong to an inherited alert. Normal settings
-- may have changed while the advanced editor was closed.
function S.EditCopy(saved)
	local a=copy(saved)
	local original=a.native and a.classic and ns.alerts[a.classic]
	if not original then return a end
	local base=S.Extend(original,a.class)
	if #base.rules+#a.rules-a.native>12 then return a end
	for j=a.native+1,#a.rules do base.rules[#base.rules+1]=a.rules[j] end
	if a.source>a.native then a.source=a.source-a.native+base.native
	elseif a.source>base.native then a.source=1 end
	a.rules,a.native=base.rules,base.native
	a.spec,a.maximum,a.sound=base.spec,base.maximum,base.sound
	if not a.graphics then
		a.x,a.y,a.size,a.animation=base.x,base.y,base.size,base.animation
	end
	return a
end
function S.NativeCount(a)
	local original=a.classic and ns.alerts[a.classic]
	if not original then return end
	local base=S.Extend(original,a.class)
	for _,k in ipairs({"spec","view","size","x","y","scale","group","text","animation","sound","chat","notice","visual"}) do
		local look=drawn(a) and (k=="view" or k=="size" or k=="x" or k=="y" or k=="animation")
		if not look and a[k]~=base[k] then return end
	end
	if #a.effects>0 or a.layers and #a.layers>0 then return end
	for j,r in ipairs(base.rules) do
		if not a.rules[j] then return end
		for k,v in pairs(r) do if a.rules[j][k]~=v then return end end
	end
	for j=#base.rules+1,#a.rules do if a.rules[j].join=="or" then return end end
	return #base.rules
end
function S.Templates(class)
	class=class or owner()
	local out = {}
	local function add(a) a.class=class; out[#out+1] = a; return a end
	if class=="SHAMAN" then
		local source=ns.alerts.maelstrom
		local a = add(source and S.FromAlert(source) or S.New(L("Maelstrom","Mahlstrom"),408505))
		a.name,a.spec,a.rules[1].kind,a.maximum=L("Maelstrom","Mahlstrom"),"enhancement","stacks",5
		a.rules[1].id=408505
		if not source then a.rules[1].value=5 end
		local colorful=S.New(L("Maelstrom · colors","Mahlstrom · Farben"),408505)
		colorful.spec,colorful.rules[1].kind,colorful.rules[1].value,colorful.maximum,colorful.text="enhancement","stacks",3,5,"{stacks} / 5"
		for i,c in ipairs({"gold","orange","green"}) do
			local e=S.Effect()
			e.value,e.color,e.scale = i+2,c,100+i*15
			if i==3 then e.sound=1 end
			colorful.effects[i]=e
		end
		local choice = add(S.New(L("Maelstrom · choice","Mahlstrom · Zauberwahl"),408505))
		choice.rules = { S.Trigger("stacks",408505), S.Trigger("enemies",10), S.Trigger("health") }
		choice.spec,choice.rules[1].value,choice.maximum = "enhancement",5,5
		choice.rules[2].join,choice.rules[3].join = "data","data"
		choice.icon,choice.text,choice.animation = 403,"{stacks} / 5","pulse"
		local chain,heal = S.Effect(),S.Effect()
		chain.trigger,chain.value,chain.icon = 2,3,421
		heal.trigger,heal.op,heal.value,heal.icon,heal.color = 3,"<",35,331,"green"
		choice.effects = {chain,heal}
		add(colorful)
		local nova = add(S.New(L("Fire Nova","Feuernova"),1535))
		nova.rules = { S.Trigger("ready",1535), S.Trigger("totem",1), S.Trigger("combat") }
		nova.animation,nova.color,nova.text = "pulse","orange","{name}"
	end
	local hp = add(S.New(L("Low health","Wenig Leben")))
	hp.rules[1].kind,hp.rules[1].op,hp.rules[1].value = "health","<",35
	hp.view,hp.text,hp.color = "bar","{name}  {value}%","red"
	local cast = add(S.New(L("Interrupt target","Ziel unterbrechen")))
	cast.rules[1].kind,cast.rules[1].unit,cast.view,cast.text = "interrupt","target","bar","{name}  {time}s"
	local gear = add(S.New(L("Trinket ready","Schmuck bereit")))
	local id = GetInventoryItemID and GetInventoryItemID("player",13) or 0
	gear.rules = { S.Trigger("item",id), S.Trigger("equipped",id) }
	gear.rules[1].op,gear.rules[1].value,gear.text = "=",0,"{name}"
	for _,alert in ipairs(ns.alerts) do
		local def = alert.def
		if (not def.class or def.class == class) and (def.kind == "ready" or def.kind == "stacks" or def.kind=="active" or def.kind=="missing") then
			local a=S.FromAlert(alert)
			a.class=class
			if validate(a) then
				a.name = (a.spec == ns.currentSpec() and "* " or "")..a.name
				out[#out+1] = a
			end
		end
	end
	return out
end
local restricted = { buff=true, debuff=true, stacks=true, time=true, debuffTime=true, cdmBuff=true, cast=true, interrupt=true, health=true, power=true, mana=true, cooldown=true, ready=true, charges=true, cdm=true, range=true }
function S.Warning(a)
	local limits,limited,unavailable = {},false,false
	for i,r in ipairs(a.rules) do
		if S.needsID[r.kind] and r.id == 0 then return L("Missing ID","ID fehlt").." #"..i,true end
		if r.kind == "totem" and (r.id < 1 or r.id > 4) then return L("Totem slot 1–4","Totemplatz 1–4"),true end
		if r.kind == "enemies" and not contains({5,10,20},r.id) then return L("Choose 5, 10 or 20 yd","Wähle 5, 10 oder 20 m"),true end
		if r.kind=="cdm" or r.kind=="cdmBuff" then
			if not C_CooldownViewer then unavailable=true end
		end
		limited = limited or restricted[r.kind]
		if r.join=="or" then limits={} end
		local k=table.concat({r.kind,r.id,r.unit,tostring(r.mine),r.event,r.seconds},":")
		if r.join=="data" then k="data" end
		local l=limits[k] or {lo=0,hi=math.huge,exclude={}}
		limits[k]=l
		if r.op==">=" or r.op==">" or r.op=="=" then l.lo=math.max(l.lo,r.value); if r.op==">" then l.exclude[r.value]=true end end
		if r.op=="<=" or r.op=="<" or r.op=="=" then l.hi=math.min(l.hi,r.value); if r.op=="<" then l.exclude[r.value]=true end end
		if r.op=="!=" then l.exclude[r.value]=true end
		if r.join=="data" then limits[k]=nil
		elseif l.lo>l.hi or l.lo==l.hi and l.exclude[l.lo] then return L("Conflicting conditions","Widersprüchliche Bedingungen").." #"..i,false end
	end
	if not validate(a) then return L("Check fields and limits","Felder und Grenzen prüfen"),true end
	if a.view=="original" and not S.Original(a) then return L("Original unavailable. Choose a display.","Original nicht verfügbar. Wähle eine Anzeige."),false end
	if unavailable then return L("CDM unavailable","CDM nicht verfügbar"),false end
	if limited then return L("Some values may be hidden in combat.","Im Kampf können Werte verborgen sein."),false end
	return "",false
end
ns.commands.advanced = function() S.Open() end
ns.commands.erweitert = ns.commands.advanced
ns.commands.studio = ns.commands.advanced
