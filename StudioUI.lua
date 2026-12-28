-- A draft is separate from the active alert until Save. Inputs are reused across pages.
local addon,ns = ...
local S,U = ns.Studio,ns.StudioUI
local L = S.L
local name = {
	buff="Buff",debuff="Debuff",stacks="Stapel",time="Buff-Restzeit",debuffTime="Debuff-Restzeit",ready="Zauber bereit",cooldown="Abklingzeit",charges="Aufladungen",
	item="Item-Abklingzeit",count="Anzahl im Beutel",equipped="Angelegt",health="Leben %",mana="Mana %",power="Ressource",combat="Im Kampf",
	cast="Wirkt Zauber",interrupt="Unterbrechbar",enemies="Gegner im Umkreis",totem="Totem aktiv",range="In Reichweite",usable="Benutzbar",boss="Boss",
	cdm="CDM · Abklingzeit",cdmBuff="CDM · Aura",event="Ereignis",weapon="Waffenbuff",set="Setteile",exists="Einheit vorhanden",talent="Zauber gelernt",
	icon="Symbol",bar="Balken",ring="Kreis",text="Text",art="Grafik",blue="Blau",gold="Gold",green="Grün",purple="Violett",red="Rot",orange="Orange",white="Weiß",
	none="Keine",pulse="Pulsieren",fade="Einblenden",bounce="Wippen",row="Zeile",column="Spalte",fixed="Fest",first="Höchste Priorität",
	all="Überall",solo="Allein",party="Gruppe",raid="Schlachtzug",instance="Instanz",pvp="PvP",success="Erfolgreich",interrupted="Unterbrochen",
	combatStart="Kampfbeginn",combatEnd="Kampfende",death="Tod",player="Spieler",target="Ziel",focus="Fokus",pet="Begleiter",targettarget="Ziel des Ziels",
	["and"]="UND",["or"]="ODER",data="Nur Daten",off="Deaktiviert",spec="Klasse / Skillung",zone="Zone",gear="Ausrüstung",area="Umgebung"
}
local function title(k)
	if k=="ring" then return L("Icon + cooldown ring","Symbol + Cooldown-Kreis") end
	if k=="normal" then return L("Normal alert","Normaler Alarm") end
	if k=="original" then return L("Match normal","Wie normal") end
	if ns.locale=="deDE" and name[k] then return name[k] end
	if k=="data" then return "Value only" end
	if k=="cdm" then return "CDM · Cooldown" end
	if k=="cdmBuff" then return "CDM · Aura" end
	return tostring(k)
end
S.Title = title
local function list(n)
	local l={}
	for i=1,n do l[i]=i end
	return l
end
-- These controls are shared by every page. Resolve help by property, never by slot.
local hints={
 name=L("This is the name shown in the alert list.","Unter diesem Namen findest du den Alarm links in der Liste."),
 spec=L("Choose All specializations to use the alert with every build.","Mit „Alle Skillungen“ gilt der Alarm für jede Talentverteilung."),
 enabled=L("Save to activate or pause this alert without deleting it.","Mit Speichern aktivierst oder pausierst du den Alarm. Die Einstellungen bleiben erhalten."),
 kind=L("Choose what to check. For example, Stacks counts applications of a buff.","Was soll geprüft werden? „Stapel“ zählt zum Beispiel die Aufladungen eines Buffs."),
 unit=L("Player checks your character. Target checks your current target.","„Spieler“ prüft deinen Charakter, „Ziel“ dein aktuelles Ziel."),
 mine=L("Only count auras applied by your character.","Nur Buffs und Debuffs zählen, die du selbst gewirkt hast."),
 op=L("At least includes the threshold. More than starts above it.","„Mindestens 5“ zählt ab 5. „Mehr als 5“ zählt erst ab 6."),
 join=L("AND requires both. OR accepts either. Value only feeds the display without changing visibility.","UND verlangt beide Regeln. Bei ODER reicht eine. „Nur Daten“ liefert einen Wert für die Anzeige."),
 source=L("Choose which trigger supplies the number or timer.","Wähle den Auslöser, dessen Wert oder Restzeit angezeigt wird."),
 seconds=L("How long the event counts after it happens, in seconds.","So lange bleibt das Ereignis nach dem Auslösen gültig, in Sekunden."),
 group=L("Use the same name to arrange several alerts together. Leave blank for independent placement.","Gleiche Gruppennamen verbinden Alarme. Lass das Feld für eine unabhängige Position leer."),
 priority=L("Higher numbers come first in the group. For example, 20 comes before 10.","Höhere Zahlen haben in der Gruppe Vorrang. 20 kommt vor 10."),
 zone=L("Enter the zone name exactly as it appears in the game. Leave blank for all zones.","Gib den Gebietsnamen genau wie im Spiel ein. Leer gilt für alle Gebiete."),
 talent=L("Enter a known spell ID or 0 to ignore this filter.","Gib die ID eines erlernten Zaubers ein. 0 schaltet den Filter aus."),
 gear=L("Enter an equipped item ID. Set to 0 to ignore equipment.","Gib die ID eines angelegten Gegenstands ein. 0 ignoriert die Ausrüstung."),
 chat=L("A message needs separate permission for this session. It cannot be sent in combat.","Du musst den Chat für diese Sitzung extra freigeben. Im Kampf wird nichts gesendet."),
 text=L("Example: insert {stacks} to show the current stack count.","Beispiel für einen Zähler. Mit {stacks} zeigst du die aktuelle Stapelzahl an."),
 maximum=L("Set this to 5 to fill a bar at five stacks.","Mit dem Wert 5 ist der Balken bei fünf Stapeln voll."),
}
local function fieldHelp(f,label,key,obj)
	local help=hints[key]
	if key=="id" and obj and S.needsID[obj.kind] then
		help=L("Enter the ID or drag the spell or item here.","Gib die ID ein oder ziehe den Zauber oder Gegenstand hierher.")
	elseif key=="value" and obj and obj.kind=="stacks" then
		help=L("Try At least 1 for every stack, or At least 5 for full Maelstrom.","„Mindestens 1“ zeigt jeden Stapel. „Mindestens 5“ zeigt nur den vollen Mahlstrom.")
	end
	for _,control in ipairs({f.edit,f.choice,f.button}) do
		control.tipBody,control.tipTitle=help,label
	end
end
local function build()
	local w=U.window(addon.."Studio")
	S.window=w
	local A,index,rule,effect,page,mock,dirty,confirm,permit
	local refresh,diagnose,selectDraft
	local tabs,fields={},{}
	local function text(str,x,y,width)
		return U.text(w,str,nil,x,-y,width)
	end
	local function btn(str,x,y,width,fn)
		return U.button(w,str,width,x,-y,fn)
	end
	local function panel(y,h,r,g,b,alpha)
		local t=w:CreateTexture(nil,"BACKGROUND")
		t:SetPoint("TOPLEFT",w,"TOPLEFT",0,-y)
		t:SetSize(744,h)
		t:SetColorTexture(r,g,b,alpha)
	end
	panel(0,39,.2,.55,.88,.12)
	panel(134,1,.4,.7,1,.36)
	panel(475,92,0,0,0,.24)
	panel(617,1,1,1,1,.16)
	local heading=text("",0,0,1);heading:Hide()
	heading:SetTextColor(.43,.81,1)
	local status=text("",12,489,508)
	local note=text("",12,428,716)
	local prompt=text("",12,580,714)
	w.status,w.prompt=status,prompt
	local function tell(str) prompt:SetText(str or "") end
	local function changed()
		w.revert:SetEnabled(true)
		dirty,confirm=true,nil
		w.dirty=true
		tell("|cffffcc66"..L("Unsaved changes","Ungespeicherte Änderungen").."|r")
	end
	local function ask(key)
		if confirm == key then confirm=nil; return true end
		confirm=key
		tell(key=="delete" and L("Click Delete again to remove this alert.","Erneut auf Löschen klicken, um diesen Alarm zu entfernen.")
			or L("Unsaved changes. Repeat to discard or save first.","Ungespeicherte Änderungen. Erneut klicken zum Verwerfen oder zuerst speichern."))
		return false
	end
	local function discard(key) return not dirty or ask(key) end
	local function menu(b)
		U.dropdown(b,function()
			local options={}
			for _,k in ipairs(b.items or {}) do options[#options+1]={k,b.labelFor(k)} end
			return options
		end,function() return b.current end,function(k) b.select(k) end)
	end
	local function chooser(x,y,width)
		local b
		b=btn("",x,y,width,function()
			local n = #b.items
			if n==0 then return end
			for i,k in ipairs(b.items) do if b.current==k then b.select(b.items[i%n+1]); return end end
			b.select(b.items[1])
		end)
		menu(b)
		return b
	end
	local function choices(b,items,current,fn,label)
		b.items,b.current,b.select,b.labelFor=items,current,fn,label or title
		b:SetText(b.labelFor(current))
	end
	local templates=chooser(133,8,196)
	local simple=false
	local inherited
	w.mode=btn("Normal",510,8,108,function()
		local original=A.classic and ns.alerts[A.classic]
		local saved=index and S.Data()[index]
		if original and A.class==U.class() and (not index or saved and saved.native and not saved.graphics) then
			confirm=nil
			U.normal(original)
			return
		end
		if simple then return end
		simple=true
		confirm=nil
		S.Preview(nil)
		refresh()
	end)
	local function fresh(a)
		if discard("new") then selectDraft(a,nil); changed(); U.refresh(false) end
	end
	w.copy=btn(L("Duplicate","Duplizieren"),337,8,155,function()
		if A.rules[1].kind=="normal" then tell(L("Use a profile for this class-specific alert.","Verwende für diesen Klassenalarm ein Profil.")); return end
		local a=S.Copy(A)
		a.enabled=false; a.chat=""; a.visual=a.visual or a.classic; a.classic=nil
		if #a.name < 76 then a.name=a.name.." +" end
		selectDraft(a,nil);changed();U.refresh(false)
	end)
	local function remove()
		if index and A.classic and confirm~="delete" then
			confirm="delete"
			tell(L("Click again to remove advanced settings and restore the original alert.","Erneut klicken, um die erweiterten Einstellungen zu entfernen und den ursprünglichen Alarm wiederherzustellen."))
			return
		end
		if index and ask("delete") and S.Commit(index,nil) then
			if A.classic and ns.alerts[A.classic] then
				local original=ns.alerts[A.classic]
				selectDraft(S.New(),nil)
				ns.SelectAlert(original)
				return
			end
			local nextIndex
			for i,a in ipairs(S.Data()) do
				if a.class==U.class() then nextIndex=i; if i>=index then break end end
			end
			local empty=S.New()
			empty.class=U.class()
			selectDraft(S.Data()[nextIndex] or empty,nextIndex)
			U.refresh(true)
			tell(L("Removed. Undo restores the alert.","Gelöscht. Rückgängig stellt den Alarm wieder her."))
		end
	end
	local pages={ L("Triggers","Auslöser"),L("Reactions","Reaktionen"),L("Display","Anzeige"),L("Position","Platzieren"),
		L("Filters","Filter"),L("Sound & chat","Ton & Chat"),"Test",L("Share","Teilen") }
	local function switch(i)
		if confirm then tell(dirty and L("Unsaved changes","Ungespeicherte Änderungen") or "") end
		page=i; confirm=nil; simple=false
		S.Preview(nil)
		refresh()
	end
	for i,label in ipairs(pages) do
		tabs[i]=btn(label,2+(i-1)*93,103,90,function() switch(i) end)
		tabs[i]:SetHeight(26)
	end
	w.advanced=btn(L("Advanced","Erweitert"),624,8,116,function() if simple then switch(page) end end)
	for i,help in ipairs({
		L("When should this alert appear?","Wann soll der Alarm erscheinen?"),
		L("Change color or sound when a rule matches.","Ändere Farbe oder Ton, wenn eine Regel zutrifft."),
		L("Choose a picture, icon, bar or text. Combine them with + Layer.","Wähle Grafik, Symbol, Balken oder Text. Mit + Ebene kannst du sie kombinieren."),
		L("Move the whole alert or group alerts. Adjust individual layers in Display.","Verschiebe den ganzen Alarm oder verknüpfe Alarme. Einzelne Ebenen platzierst du unter Anzeige."),
		L("Choose environment, zone, known spells or equipment.","Begrenze den Alarm auf Umgebung, Gebiet, erlernte Zauber oder Ausrüstung."),
		L("Choose the default sound and optional chat message for this alert.","Wähle den normalen Ton und bei Bedarf eine Chatnachricht."),
		L("Try different values without changing your rules.","Probiere Werte aus, ohne die Regeln zu ändern."),
		L("Import or export one alert.","Importiere oder exportiere einen Alarm."),
	}) do U.tip(tabs[i],help) end
	local function history(redo)
		if discard("history") and S.Undo(redo) then
			local i=index or 1
			if not S.Data()[i] or S.Data()[i].class~=U.class() then
				i=nil
				for j,a in ipairs(S.Data()) do if a.class==U.class() then i=j;break end end
			end
			local blank=S.New(); blank.class=U.class()
			selectDraft(S.Data()[i] or blank,S.Data()[i] and i)
			U.refresh(true)
		end
	end
	w.undo=btn(L("Undo","Rückgängig"),4,635,108,function() history(false) end)
	w.redo=btn(L("Redo","Wiederholen"),118,635,108,function() history(true) end)
	w.delete=btn(L("Delete","Löschen"),241,635,94,remove)
	w.revert=btn(L("Discard","Verwerfen"),470,635,116,function()
		if not dirty and not (A.classic and not index) then return end
		if dirty and not ask("discard") then tell(L("Click Discard again to lose all edits.","Erneut auf Verwerfen klicken, um alle Änderungen zu verwerfen."));return end
		if not index and A.classic and ns.alerts[A.classic] then
			local original=ns.alerts[A.classic]
			selectDraft(S.New(),nil)
			ns.SelectAlert(original)
			return
		end
		local a=S.New()
		a.class=U.class()
		selectDraft(S.Data()[index] or a,index)
	end)
	w.save=btn(L("Save","Speichern"),594,635,146,function()
		local count=inherited and S.NativeCount(A) or nil
		if not count and A.rules[1].kind=="normal" then
			tell(L("Keep the normal trigger with AND filters or choose a new trigger type.","Ergänze den normalen Alarm mit UND-Filtern oder wähle einen neuen Auslösertyp."))
			return
		end
		local warning,bad=S.Warning(A)
		if bad then tell(warning); return end
		if A.group~="" then
			for j,other in ipairs(S.Data()) do
				if j~=index and other.class==A.class and other.group==A.group and
					(other.x~=A.x or other.y~=A.y or other.layout~=A.layout or other.scale~=A.scale or other.gap~=A.gap) then
					if confirm~="convert" and not ask("group") then
						tell(L("Save again to change the whole group's layout.","Erneut speichern, um das Layout der ganzen Gruppe zu ändern."))
						return
					end
					break
				end
			end
		end
		if A.classic and not count and (inherited or not index) and not ask("convert") then
			tell(L("These edits replace the normal engine. Class filters, timers and sounds may differ. Save again to confirm.","Diese Änderung ersetzt die normale Auswertung. Klassenfilter, Timer und Töne können abweichen. Zum Bestätigen erneut speichern."))
			return
		end
		local i=index or #S.Data()+1
		local candidate=S.Copy(A)
		candidate.native=count
		if S.Commit(i,candidate) then
			inherited=count
			if permit and A.chat~="" then S.chatAllowed=S.Data()[i] end
			index=i
			dirty,confirm,w.dirty=false,nil,false
			refresh()
			U.refresh(true)
			tell(L("Saved","Gespeichert").." · "..A.name)
		else tell(L("Check fields or limit (80).","Felder oder Limit (80) prüfen.")) end
	end)
	U.tip(w.save,L("Apply this draft to the active profile.","Übernimmt diesen Entwurf ins aktive Profil."))
	U.tip(w.copy,L("Creates a disabled copy without a chat message.","Erstellt eine ausgeschaltete Kopie ohne Chatnachricht."))
	U.tip(w.revert,L("Return to the saved settings. Unsaved changes will be lost.","Lädt die gespeicherten Einstellungen und verwirft den Entwurf."))
	U.tip(w.undo,L("Undo the last saved change to advanced alerts.","Macht die letzte gespeicherte Änderung an erweiterten Alarmen rückgängig."))
	U.tip(w.redo,L("Restore the change you just undid.","Stellt die rückgängig gemachte Änderung wieder her."))
	-- Fields are created lazily, after the page refresh has cleared existing ones.
	-- Start new fields in the same state so only the requested control appears.
	local function clearField(f)
		if f.tint then f.tint:Hide();f.tint.get=nil end
		if f.blend then f.blend:Hide() end
		f.update,f.slide,f.acceptID=nil,nil,nil
		f.edit:ClearFocus()
		f.edit:Hide();f.label:Hide();f.button:Hide();f.slider:Hide();f.choice:Hide()
	end
	local function field(n,label,key,obj)
		local f=fields[n]
		if not f then
			local x,y=12+((n-1)%3)*244, n<=3 and 51 or 151+math.floor((n-4)/3)*64
			f={ label=text("",x,y,228) }
			f.label:SetWordWrap(false)
			fields[n]=f
			f.choice=chooser(x,y+18,226)
			f.button=btn("",x,y+18,226,function() f.action() end)
			f.edit=U.edit(w,216,x,-y-18,function(box)
				box:ClearFocus()
				refresh()
			end)
			f.edit:SetScript("OnTabPressed",function(box)
				local step=IsShiftKeyDown and IsShiftKeyDown() and -1 or 1
				for offset=1,15 do
					local nextField=fields[(n-1+step*offset)%15+1]
					if nextField and nextField.update then
						box:ClearFocus()
						nextField.edit:SetFocus(); nextField.edit:HighlightText()
						return
					end
				end
			end)
			f.edit:SetScript("OnTextChanged",function(box,user)
				if user and f.update then f.update(box:GetText()) end
			end)
			local function drop()
				if not f.acceptID or not GetCursorInfo then return end
				local kind,item,_,spell=GetCursorInfo()
				local id=kind=="spell" and spell or kind=="item" and item
				if type(id)~="number" or issecretvalue and issecretvalue(id) then return end
				f.update(tostring(id))
				if ClearCursor then ClearCursor() end
				refresh()
			end
			f.edit:SetScript("OnReceiveDrag",drop)
			f.edit:SetScript("OnMouseDown",drop)
			f.slider=CreateFrame("Slider",addon.."StudioTest"..n,w,"OptionsSliderTemplate")
			f.slider:SetPoint("TOPLEFT",w,"TOPLEFT",x,y*-1-21)
			f.slider:SetSize(212,16)
			f.slider:SetValueStep(1)
			f.slider:SetScript("OnValueChanged",function(_,v)
				if not w.refreshing and f.slide then f.slide(math.floor(v+.5)) end
			end)
			for _,suffix in ipairs({"Low","High","Text"}) do
				local t=f.slider[suffix] or _G[addon.."StudioTest"..n..suffix]
				if t and type(t)=="table" then t:SetText("") end
			end
			for _,control in ipairs({f.edit,f.choice,f.button}) do U.tip(control,"","") end
			f.edit:SetHeight(25)
			f.button:SetHeight(26)
			f.choice:SetHeight(26)
			clearField(f)
		end
		fieldHelp(f,label,key,obj)
		f.label:SetText(label)
		f.label:SetTextColor(.82,.9,1)
		f.label:Show()
		return f
	end
	local function entry(n,label,obj,key,maxLen)
		local f=field(n,label,key,obj)
		local num=type(obj[key])=="number"
		f.acceptID = key=="id" or key=="icon" or key=="talent" or key=="gear"
		local limit=f.acceptID and 512 or maxLen or (num and 10 or 80)
		if f.edit.SetMaxBytes then f.edit:SetMaxBytes(limit) else f.edit:SetMaxLetters(limit) end
		f.edit:SetText(tostring(obj[key]))
		f.update=function(v)
			if num then
				local id=v:match("Hspell:(%d+)") or v:match("Hitem:(%d+)")
				obj[key]=tonumber(id or v) or (v=="" and 0 or -10001)
			else obj[key]=v end
			changed()
		end
		f.edit:Show()
	end
	local function pick(n,label,obj,key,items,display,after)
		local b=field(n,label,key,obj).choice
		choices(b,items,obj[key],function(k)
			local old=obj[key]
			obj[key]=k
			if after then after(k,old) end
			changed(); refresh()
		end,display)
		b:Show(); b.dropdown:Show()
	end
	local function button(n,label,value,fn)
		local f=field(n,label)
		f.action=fn; f.button:SetText(value); f.button:SetEnabled(true); U.mark(f.button,false); f.button:Show()
	end
	local function toggle(n,label,obj,key)
		button(n,label,obj[key] and L("On","An") or L("Off","Aus"),function()
			obj[key]=not obj[key]
			changed(); refresh()
		end)
		fieldHelp(fields[n],label,key,obj)
		U.mark(fields[n].button,obj[key])
	end
	local function sound(n,obj)
		local sounds=list(#ns.SOUNDS); table.insert(sounds,1,0)
		pick(n,L("Sound","Ton"),obj,"sound",sounds,function(i) return i==0 and L("Off","Aus") or ns.SOUNDS[i].name end,
			function(i) if i>0 and PlaySoundFile then PlaySoundFile(ns.SOUNDS[i].file,"Master") end end)
	end
	local function style(obj,start)
		pick(start,L("Color","Farbe"),obj,"color",S.colors)
		pick(start+1,L("Animation","Animation"),obj,"animation",S.animations)
		entry(start+2,L("Spell icon ID · 0 = auto","Zaubersymbol-ID · 0 = auto"),obj,"icon")
	end
	local function describe(i)
		local r=A.rules[i]
		return "#"..i.." "..title(r.kind)..(r.join=="data" and " · "..title("data") or " "..r.op.." "..r.value)
	end
	local function navigate(n,label,current,total,fn,describeRow)
		local b=field(n,label).choice
		choices(b,list(total),current,function(i) fn(i);refresh() end,describeRow)
		b:Show(); b.dropdown:Show()
	end
	local comparisons={
		[">="]=L("At least","Mindestens"),["<="]=L("At most","Höchstens"),["="]=L("Equal to","Genau"),
		[">"]=L("More than","Mehr als"),["<"]=L("Less than","Weniger als"),["!="]=L("Not equal to","Ungleich"),
	}
	local function comparison(op) return comparisons[op].."  ("..op..")" end
	local function triggerPage()
		local r=A.rules[rule]
		navigate(4,L("Trigger","Auslöser").."  "..rule.." / "..#A.rules,rule,#A.rules,function(i) rule=i end,describe)
		button(5,L("Up to 12","Bis zu 12"),"+ "..L("Trigger","Auslöser"),function()
			if #A.rules>=12 then return end
			rule=#A.rules+1; A.rules[rule]=S.Trigger("combat"); mock[rule]=1
			changed();refresh()
		end)
		button(6,"",L("Remove","Entfernen"),function()
			if #A.rules==1 then return end
			for _,e in ipairs(A.effects) do
				if e.trigger==rule then tell(L("Remove linked reactions first.","Entferne zuerst verknüpfte Reaktionen."));return end
			end
			for _,e in ipairs(A.effects) do if e.trigger>rule then e.trigger=e.trigger-1 end end
			for _,item in ipairs(A.layers or {}) do
				if item.source==rule then item.source=1 elseif item.source>rule then item.source=item.source-1 end
			end
			if A.source==rule then A.source=1 elseif A.source>rule then A.source=A.source-1 end
			table.remove(A.rules,rule);table.remove(mock,rule)
			A.rules[1].join="and"
			rule=math.min(rule,#A.rules);changed();refresh()
		end)
		fields[5].button:SetEnabled(#A.rules<12)
		fields[6].button:SetShown(#A.rules>1)
		pick(7,L("Type","Typ"),r,"kind",S.types,nil,function(k,old)
			if old==k then return end
			r.mine=false
			r.unit="player"
			local item={item=true,count=true,equipped=true}
			if not S.needsID[old] or not S.needsID[k] or item[old]~=item[k] or old:find("cdm") or k:find("cdm") or old=="set" or k=="set" then r.id=0 end
			if k=="cdm" or k=="cooldown" or k=="item" or k=="event" then r.op,r.value=">",0
			elseif k=="time" or k=="debuffTime" then r.op,r.value="<=",5
			else r.op,r.value=">=",1 end
			if k=="enemies" then r.id=10 elseif k=="totem" or k=="weapon" then r.id=1
			elseif k=="cast" or k=="interrupt" or k=="event" then r.id=0 end
			if k=="interrupt" or k=="cast" or k=="range" or k=="debuff" or k=="debuffTime" or k=="boss" then r.unit="target" end
			mock[rule]=r.value
		end)
		local k=r.kind
		local labels={ enemies=L("Radius · 5 / 10 / 20","Radius · 5 / 10 / 20"),weapon=L("Hand · 1 / 2","Hand · 1 / 2"),
			totem=L("Totem slot · 1–4","Totemplatz · 1–4"),set="Set-ID",event=L("Spell ID · 0 = any","Zauber-ID · 0 = alle") }
		if k=="enemies" then
			pick(8,L("Radius","Umkreis"),r,"id",{5,10,20},function(v) return v..L(" yd"," m") end)
		elseif k=="totem" then
			pick(8,L("Element","Element"),r,"id",{1,2,3,4},function(v) return ns.Totems.ELEMENTS[v].name end)
		elseif k=="weapon" then
			pick(8,L("Weapon","Waffe"),r,"id",{1,2},function(v) return v==1 and L("Main hand","Waffenhand") or L("Off hand","Schildhand") end)
		elseif k=="cdm" or k=="cdmBuff" then
			local ids,labels={},{}
			for _,row in ipairs(S.Catalog()) do
				if row.kind==k then
					ids[#ids+1]=row.id
					labels[row.id]=C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(row.spell) or row.spell
				end
			end
			if #ids>0 then pick(8,"Blizzard CDM",r,"id",ids,function(id) return tostring(labels[id] or id) end)
			else entry(8,"CDM-ID",r,"id") end
		elseif S.needsID[k] or labels[k] or k=="cast" or k=="interrupt" then
			local item=k=="item" or k=="count" or k=="equipped"
			entry(8,labels[k] or (item and L("Item ID","Gegenstands-ID") or L("Spell ID","Zauber-ID")),r,"id")
		end
		local units={buff=true,debuff=true,stacks=true,time=true,debuffTime=true,health=true,mana=true,power=true,
			range=true,cast=true,interrupt=true,boss=true,exists=true,cdmBuff=true}
		if units[k] then pick(9,L("Unit","Einheit"),r,"unit",S.units) end
		if r.join~="data" then
			pick(10,L("Compare","Vergleich"),r,"op",S.ops,comparison)
			local unitLabel=k=="stacks" and L("Stacks","Stapel") or (k=="health" or k=="mana") and L("Percent","Prozent")
				or (k=="item" or k=="time" or k=="debuffTime" or k=="cooldown" or k=="cdm") and L("Seconds","Sekunden")
			entry(11,unitLabel or L("Value","Wert"),r,"value")
		end
		if rule>1 then pick(12,L("Join","Verknüpfung"),r,"join",{"and","or","data"}) end
		if k=="event" then
			pick(13,L("Event","Ereignis"),r,"event",S.events)
			entry(14,L("Window (s)","Zeitfenster (s)"),r,"seconds")
		elseif k=="buff" or k=="debuff" or k=="time" or k=="debuffTime" or k=="stacks" or k=="cdmBuff" then
			toggle(13,L("Only mine","Nur eigene"),r,"mine")
		end
		if #A.rules>1 then pick(15,L("Display source","Datenquelle"),A,"source",list(#A.rules),describe) end
		if r.join=="data" then
			note:SetText(L("Value only supplies a reaction or display without affecting visibility.","Nur Daten liefert Werte für Reaktionen und Anzeige. Die Sichtbarkeit bleibt unabhängig davon."))
		elseif k=="item" or k=="cooldown" or k=="cdm" then
			note:SetText(L("Remaining seconds. Use = 0 for ready or > 0 for cooling down.","Restzeit in Sekunden. Wähle = 0 für bereit oder > 0 für laufende Abklingzeit."))
		elseif S.needsID[k] and r.id==0 then
			note:SetText(L("Enter an ID or drop a spell or item onto the ID field.","ID eingeben oder Zauber bzw. Gegenstand auf das ID-Feld ziehen."))
		else
			if #A.rules>1 then
				note:SetText(L("AND requires both triggers. OR requires just one.","Bei UND müssen beide Auslöser zutreffen. Bei ODER genügt einer."))
			elseif k=="stacks" then
				note:SetText(L("Choose At least and enter 5 to show the alert from five stacks.","Wähle „Mindestens“ und gib 5 ein, damit der Alarm ab fünf Stapeln erscheint."))
			elseif k=="buff" or k=="debuff" then
				note:SetText(L("Use Equal to 0 for a missing effect, At least 1 for an active effect.","„Genau 0“ meldet einen fehlenden Effekt. „Mindestens 1“ meldet einen aktiven Effekt."))
			else note:SetText(L("Try this rule in Test before saving.","Probiere die Regel vor dem Speichern unter Test aus.")) end
		end
	end

	local function effectsPage()
		local e=A.effects[effect]
		button(5,L("Up to 12","Bis zu 12"),"+ "..L("Reaction","Reaktion"),function()
			if #A.effects>=12 then return end
			effect=#A.effects+1;A.effects[effect]=S.Effect();changed();refresh()
		end)
		note:SetText(L("The last matching reaction controls style and sound.","Die letzte passende Reaktion bestimmt Darstellung und Ton."))
		fields[5].button:SetEnabled(#A.effects<12)
		if not e then
			note:SetText(L("Optional. For example, turn the icon red at five stacks. Choose when it appears under Triggers.","Beispiel für eine Reaktion. Bei fünf Stapeln wird das Symbol rot. Wann es erscheint, legst du unter Auslöser fest."))
			return
		end
		navigate(4,L("Reaction","Reaktion").."  "..effect.." / "..#A.effects,effect,#A.effects,function(i) effect=i end,
			function(i) local item=A.effects[i];return "#"..item.trigger.." "..title(A.rules[item.trigger].kind).." "..item.op.." "..item.value end)
		button(6,"",L("Remove","Entfernen"),function()
			table.remove(A.effects,effect);effect=math.max(1,effect-1);changed();refresh()
		end)
		pick(7,L("If trigger","Wenn Auslöser"),e,"trigger",list(#A.rules),describe)
		pick(8,L("Compare","Vergleich"),e,"op",S.ops,comparison)
		entry(9,L("Value","Wert"),e,"value")
		style(e,10)
		entry(13,L("Size %","Größe %"),e,"scale")
		sound(14,e)
	end
	local layerNo=0
	local function layer(a) return S.Layer(a or A,layerNo) end
	local function displayChoice(n)
		local original=S.Source(A)
		local views=S.views
		if original then views={"original",unpack(S.views)} end
		pick(n,L("Display","Anzeige"),A,"view",views,nil,function(k)
			if k=="original" and original then
				A.visual=original.key
				if A.text=="{name} {value}" then A.text="" end
			end
		end)
	end
	local function resetLook()
		local A=layer()
		local source=S.Source(A)
		if not source then return end
		local original=S.FromAlert(source)
		A.visual,A.view,A.art=source.key,"original",original.art
		A.graphics=nil
		A.size,A.scale,A.x,A.y=original.size,100,original.x,original.y
		A.animation,A.text=original.animation,""
		changed();refresh()
	end
	-- Both modes use the same picture grid, icon editor and positioning controls.
	local function previewDock(parent,x,y)
		local f=CreateFrame("Frame",nil,parent)
		f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
		f:SetSize(204,88)
		f:SetClipsChildren(true)
		local t=f:CreateTexture(nil,"BACKGROUND")
		t:SetAllPoints();t:SetColorTexture(.025,.045,.07,.95)
		return f
	end
	local dock=previewDock(w,532,478)
	local art=CreateFrame("Frame",nil,w)
	art:SetAllPoints(w)
	art:SetFrameLevel(w:GetFrameLevel()+15)
	art:EnableMouse(true)
	local bg=art:CreateTexture(nil,"BACKGROUND")
	bg:SetAllPoints();bg:SetColorTexture(.045,.065,.09,1)
	art:Hide()
	w.art=art
	local artDock=previewDock(art,530,561)
	local artNote=U.text(art,"",nil,12,-579,490)
	local target,demo,tab
	local artChanged
	local function move(x,y)
		if target then
			if ns.movePreview(target,x,y) then U.refreshArt();artChanged() end
		else
			A.x,A.y=x,y
			changed();refresh()
		end
	end
	local meterPage=1
	local pad=CreateFrame("Frame",nil,w)
	pad:SetPoint("TOPLEFT",w,"TOPLEFT",0,-208)
	pad:SetSize(744,367)
	local paper=pad:CreateTexture(nil,"BACKGROUND")
	paper:SetAllPoints();paper:SetColorTexture(.045,.065,.09,1)
	pad:Hide()
	local canvas=previewDock(pad,8,7)
	canvas:SetSize(728,119)
	canvas.previewWidth,canvas.previewHeight=660,88
	local hint=U.text(pad,"",nil,12,-335,715)
	local grip=CreateFrame("Button",nil,pad)
	grip:SetSize(24,24)
	grip:SetFrameLevel(pad:GetFrameLevel()+12)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	grip:RegisterForDrag("LeftButton")
	local controls,tools={},{}
	local function meter() local a=layer();return a[a.view.."Style"] end
	local function resize(width,height)
		local a=layer()
		if a.view=="bar" then a.width=math.max(40,math.min(800,math.floor(width+.5))) end
		meter().height=math.max(12,math.min(512,math.floor(height+.5)))
		changed();diagnose()
		for _,c in pairs(controls) do if c.update then c.update() end end
	end
	grip:SetScript("OnDragStart",function(self)
		local x,y=GetCursorPosition()
		local a=layer()
		local width,height=a.width,meter().height
		local scale=S.miniPreview:GetEffectiveScale()*a.scale/100
		self:SetScript("OnUpdate",function()
			local px,py=GetCursorPosition()
			resize(width+2*(px-x)/scale,height+2*(y-py)/scale)
		end)
	end)
	local function stopResize() grip:SetScript("OnUpdate",nil) end
	grip:SetScript("OnDragStop",stopResize)
	grip:SetScript("OnHide",stopResize)
	local function tool(i,label)
		tools[i]=U.button(pad,label,176,10+(i-1)*182,-134,function() meterPage=i;refresh() end)
	end
	tool(1,L("Shape","Form"));tool(2,L("Colors","Farben"));tool(3,L("Spell icon","Zaubersymbol"));tool(4,L("Values & text","Werte und Text"))
	w.meter={tools=tools,controls=controls,resize=resize,grip=grip}
	local function cell(i,name)
		local c=controls[i]
		if not c then
			local x,y=12+(i-1)%4*182,173+math.floor((i-1)/4)*54
			c={label=U.text(pad,"",nil,x,-y,171)}
			controls[i]=c
			c.label:SetWordWrap(false)
			c.button=U.button(pad,"",170,x,-y-18,function() c.click() end)
			c.swatch=c.button:CreateTexture(nil,"OVERLAY")
			c.swatch:SetSize(20,14);c.swatch:SetPoint("LEFT",c.button,"LEFT",7,0)
			c.edit=U.edit(pad,160,x,-y-18,function(box) box:ClearFocus();c.update() end)
			c.edit:SetScript("OnTextChanged",function(box,user) if user and c.write then c.write(box:GetText()) end end)
			c.edit:SetScript("OnEditFocusLost",function() if c.update then c.update() end end)
			c.edit:SetScript("OnEscapePressed",function(box) box:ClearFocus();c.update() end)
		end
		c.label:SetText(name);c.label:Show()
		c.swatch:Hide();c.edit:Hide();c.button:Hide()
		return c
	end
	local function numeric(i,name,obj,key,lo,hi)
		local c=cell(i,name)
		c.update=function() c.edit:SetText(tostring(obj[key]));c.edit:SetTextColor(1,1,1) end
		c.write=function(s)
			local n=tonumber(s)
			if not n or n~=math.floor(n) or n<lo or n>hi then c.edit:SetTextColor(1,.4,.3);return end
			c.edit:SetTextColor(1,1,1);obj[key]=n;changed();diagnose()
		end
		U.tip(c.edit,L("Use the mouse wheel or enter a whole number.","Mausrad benutzen oder eine ganze Zahl eingeben.").."  ("..lo.." – "..hi..")",name)
		c.edit:EnableMouseWheel(true)
		c.edit:SetScript("OnMouseWheel",function(_,d)
			c.write(tostring(math.max(lo,math.min(hi,obj[key]+(d>0 and 1 or -1)))))
			c.update()
		end)
		c.update();c.edit:Show()
	end
	local function action(i,label,value,fn)
		local c=cell(i,label)
		c.click=fn;c.button:SetText(value);c.button:Show()
		return c
	end
	local function cycle(i,label,obj,k,values,labels)
		local at=1
		for j,v in ipairs(values) do if v==obj[k] then at=j end end
		action(i,label,labels and labels[at] or title(values[at]),function()
			obj[k]=values[at%#values+1];changed();refresh()
		end)
	end
	local function color(i,label,m,k)
		local c
		local function show()
			local v=m[k]
			c.swatch:SetColorTexture(v[1],v[2],v[3],1)
			c.button:SetText(("#%02X%02X%02X"):format(math.floor(v[1]*255+.5),math.floor(v[2]*255+.5),math.floor(v[3]*255+.5)))
		end
		c=action(i,label,"",function()
			if not ColorPickerFrame or not ColorPickerFrame.SetupColorPickerAndShow then tell(L("Color picker unavailable","Farbauswahl nicht verfügbar"));return end
			local v=m[k]
			local function apply(r,g,b)
				if not pad:IsShown() or meter()~=m or meterPage~=2 then return end
				m[k]={r,g,b};show();changed();diagnose()
			end
			ColorPickerFrame:SetupColorPickerAndShow({r=v[1],g=v[2],b=v[3],hasOpacity=false,
				swatchFunc=function() apply(ColorPickerFrame:GetColorRGB()) end,
				cancelFunc=function() apply(unpack(v)) end})
		end)
		c.swatch:Show();show()
	end
	local function meterPanel()
		local a=layer()
		local ring=a.view=="ring"
		local m=meter()
		pad:Show()
		for i,b in ipairs(tools) do U.mark(b,i==meterPage) end
		for _,c in pairs(controls) do
			c.edit:ClearFocus();c.edit:Hide();c.label:Hide();c.button:Hide()
			c.update,c.write=nil,nil
		end
		local src=a.rules[a.source]
		local unit=src.kind=="stacks" and L(" stacks"," Stapel") or ""
		local maximum=S.DisplayMax(a)
		local ratio=math.max(1,math.floor(maximum*.6+.5)).." / "..maximum..unit
		hint:SetText(L("Example ","Beispiel ")..ratio.."    ·    "..L("Drag the bottom right corner to resize.","Zum Vergrößern oder Verkleinern die Ecke rechts unten ziehen."))
		local customMax=src.kind=="stacks" or src.kind=="set" or src.kind=="count" or src.kind=="enemies" or src.kind=="normal"
		if meterPage==1 then
			if ring then
				numeric(1,L("Diameter · px","Durchmesser · px"),m,"height",12,512)
				numeric(2,L("Ring width · px","Ringstärke · px"),m,"thickness",1,48)
				cycle(5,L("Start","Startpunkt"),m,"start",{0,90,180,270},{"12 h","3 h","6 h","9 h"})
			else
				numeric(1,L("Width · px","Breite · px"),a,"width",40,800)
				numeric(2,L("Height · px","Höhe · px"),m,"height",12,512)
				cycle(5,L("Spell icon","Zaubersymbol"),m,"side",{"off","left","right"},{L("Off","Aus"),L("Left","Links"),L("Right","Rechts")})
			end
			numeric(3,L("Border · px","Rahmen · px"),m,"border",0,10)
			numeric(4,L("Segments · 1–20","Segmente · 1–20"),m,"segments",1,20)
			cycle(6,L("Direction","Richtung"),m,"reverse",{false,true},ring and {L("Clockwise","Im Uhrzeigersinn"),L("Counterclockwise","Gegen Uhrzeigersinn")} or {L("To right","Nach rechts"),L("To left","Nach links")})
			if customMax then numeric(7,L("Full at","Voll bei"),a,"maximum",1,10000000) end
			cycle(8,"Animation",a,"animation",S.animations)
			for i,preset in ipairs({L("Minimal","Minimal"),L("Frost","Frost"),L("Ember","Glut"),L("Jade","Jade")}) do
				action(8+i,i==1 and L("Presets","Vorlagen") or "",preset,function()
					m.fill=S.Copy(({ { .88,.92,1 },{ .22,.74,1 },{ 1,.42,.12 },{ .22,.9,.57 } })[i])
					m.track={.06,.08,.12};m.edge={.01,.02,.04};m.iconEdge=S.Copy(m.fill)
					m.border=i==1 and 0 or 2;m.thickness=({3,6,9,7})[i]
					m.segments=i==1 and 1 or math.min(a.maximum,10)
					changed();refresh()
				end)
			end
		elseif meterPage==2 then
			color(1,ring and L("Ring","Kreis") or L("Fill","Füllung"),m,"fill")
			color(2,L("Background","Hintergrund"),m,"track")
			numeric(3,L("Background opacity %","Deckkraft hinten %"),m,"alpha",0,100)
			if m.number~="off" then color(4,"Text",m,"ink") end
			if m.border>0 then color(5,L("Border","Rahmen"),m,"edge") end
			if m.side~="off" and m.iconBorder>0 then color(6,L("Icon border","Symbolrahmen"),m,"iconEdge") end
			hint:SetText(L("Click a swatch to change its color. Set border width in Shape or Spell icon.","Klicke auf eine Farbe. Die Rahmenbreite findest du unter Form oder Zaubersymbol."))
		elseif meterPage==3 then
			cycle(1,L("Icon position","Symbolposition"),m,"side",ring and {"center","off"} or {"left","right","off"},ring and {L("Center","Mitte"),L("Off","Aus")} or {L("Left","Links"),L("Right","Rechts"),L("Off","Aus")})
			if m.side=="off" then
				hint:SetText(L("Choose an icon position to adjust its shape, border and zoom.","Wähle eine Symbolposition, um Form, Rahmen und Zoom einzustellen."))
				return
			end
			cycle(2,L("Icon shape","Symbolform"),m,"shape",{"round","square"},{L("Round","Rund"),L("Square","Eckig")})
			numeric(3,L("Icon border · px","Symbolrahmen · px"),m,"iconBorder",0,8)
			numeric(4,"Zoom %",m,"zoom",0,35)
			numeric(5,L("Spell ID · 0 = auto","Zauber-ID · 0 = auto"),a,"icon",0,9999999)
		else
			cycle(1,L("Label","Beschriftung"),m,"number",{"ratio","percent","value","time","text","off"},{L("Value / max","Wert / Maximum"),L("Percent","Prozent"),L("Value","Wert"),L("Seconds","Sekunden"),L("Custom","Eigener Text"),L("Off","Aus")})
			if m.number~="off" then numeric(2,L("Font size","Schriftgröße"),m,"font",8,36) end
			if #a.rules>1 then
				local labels={}
				for j,r in ipairs(a.rules) do labels[j]="#"..j.." "..title(r.kind) end
				cycle(3,L("Source","Datenquelle"),a,"source",list(#a.rules),labels)
			end
			if m.number~="text" then
				hint:SetText(L("Choose Custom under Label to combine text and live values.","Wähle unter Beschriftung „Eigener Text“, um Text mit Werten zu kombinieren."))
				return
			end
			hint:SetText(L("Click a value to insert it into your text.","Klicke auf einen Wert, um ihn in den Text einzufügen."))
			local c=cell(5,L("Custom text","Eigener Text"))
			c.update=function() c.edit:SetText(a.text) end
			c.write=function(s)
				if #s>180 then return end
				a.text=s;m.number="text"
				controls[1].button:SetText(L("Custom","Eigener Text"))
				changed();diagnose()
			end
			c.edit:EnableMouseWheel(false);c.edit:SetScript("OnMouseWheel",nil)
			c.update();c.edit:Show()
			for i,key in ipairs({"{name}","{value}","{percent}","{time}","{stacks}"}) do
				action(5+i,"",({L("Name","Name"),L("Value","Wert"),L("Percent","Prozent"),L("Time left","Restzeit"),L("Stacks","Stapel")})[i],function() c.write(a.text..key);refresh() end)
			end
		end
	end
	local function preview()
		local a=demo or A
		local test=not simple and page==7 and not demo
		local drag=not test
		local sample=mock
		local display=layer(a)
		if not test then
			sample=S.Copy(mock)
			for i,r in ipairs(a.rules) do sample[i]=math.max(0,r.value) end
			if display.view=="bar" or display.view=="ring" then
				sample[display.source]=math.max(1,math.floor(S.DisplayMax(display)*.6+.5))
			end
		end
		local big=not demo and pad:IsShown()
		local pass=S.Preview(a,sample,drag and move or nil,test,demo and artDock or big and canvas or dock)
		S.PositionAdvanced(S.preview,a,drag and function(done,index)
			if a~=(demo or A) then return end
			if target then
				local g=S.GraphicsDraft(layer(demo)).s
				for _,key in ipairs({"size","x","y","distance","copyOffsets","angle"}) do target.s[key]=g[key] end
				if done then U.refreshArt() end
				preview()
			else
				changed()
				if done then
					if page==3 and not simple then layerNo=index end
					refresh()
				else preview() end
			end
		end or nil)
		if big then
			local visual=layerNo==0 and S.miniPreview or S.miniPreview.extras[layerNo]
			grip:ClearAllPoints()
			grip:SetPoint("CENTER",visual,"BOTTOMRIGHT",4,-4)
			grip:Show()
		end
		return pass
	end
	artChanged=function()
		S.ApplyGraphics(layer(demo),target.s)
		preview()
	end
	local function finishArt(apply)
		if not target then return end
		U.closeArt()
		if apply then
			S.ApplyGraphics(layer(demo),target.s)
			for k,v in pairs(demo) do A[k]=v end
			changed()
		end
		target,demo,tab=nil,nil,nil
		art:Hide()
		if apply~=nil then refresh() end
	end
	local function openArt(key)
		if not target then
			target=S.GraphicsDraft(layer())
			demo=S.Copy(A)
			-- Only the primary stack rule drives progressive artwork. Cancel discards the demo.
			local rule=demo.rules[1]
			if layerNo==0 and rule.kind=="stacks" and rule.op==">=" then target.stackRule=rule end
			art:Show()
		end
		tab=key
		U.openArt(art,key,target,artChanged)
		U.mark(art.look,key=="look");U.mark(art.layout,key=="layout");U.mark(art.effects,key=="effects")
		artNote:SetText(key=="effects" and L("Apply to keep the effects in your draft. Cancel discards the changes.","Mit Übernehmen bleiben die Effekte im Entwurf. Abbrechen verwirft die Änderungen.") or key=="look" and L("Choose a picture. Hover to enlarge it. Apply returns to your draft.","Bild anklicken. Zum Vergrößern mit der Maus darüberfahren. Übernehmen führt zum Entwurf zurück.") or
			L("Drag a picture to move it. Resize with the corner or wheel. Group edits all pictures together.","Größe ändern durch Ziehen unten rechts oder per Mausrad. Gruppe ändert alle Bilder gemeinsam."))
		artChanged()
	end
	art.look=U.button(art,L("Graphics","Grafik"),124,8,-12,function() openArt("look") end)
	art.layout=U.button(art,L("Position","Platzieren"),124,140,-12,function() openArt("layout") end)
	w.openEffects=function() openArt("effects") end
	w.openGraphics=function() openArt("look") end
	art.effects=U.button(art,L("Effects","Effekte"),130,272,-12,w.openEffects)
	art.cancel=U.button(art,L("Cancel","Abbrechen"),131,447,-12,function() finishArt(false) end)
	art.apply=U.button(art,L("Apply","Übernehmen"),150,586,-12,function() finishArt(true) end)
	w.graphics=btn(L("Graphics","Grafik"),8,8,116,function() openArt("look") end)
	local toolbar=CreateFrame("Frame",nil,w)
	toolbar:SetPoint("TOPLEFT",w,"TOPLEFT",0,-46)
	toolbar:SetSize(744,51)
	w.toolbar=toolbar
	local function layerName(i)
		local model=S.Layer(A,i)
		return (i+1).."  ·  "..(model.view=="ring" and L("Icon + ring","Symbol + Kreis") or title(model.view))
	end
	toolbar.current=U.button(toolbar,"",172,8,-10,function()
		layerNo=(layerNo+1)%(#(A.layers or {})+1)
		meterPage=1;refresh()
	end)
	U.dropdown(toolbar.current,function()
		local list={}
		for i=0,#(A.layers or {}) do list[#list+1]={i,layerName(i)} end
		return list
	end,function() return layerNo end,function(i) layerNo=i;meterPage=1;refresh() end)
	local function addLayer(kind)
		local n=S.AddLayer(A,kind)
		if not n then return end
		layerNo,meterPage=n,1
		changed();refresh()
	end
	toolbar.add=U.button(toolbar,L("+ Layer","+ Ebene"),129,186,-10,function() addLayer("text") end)
	U.dropdown(toolbar.add,function() return {{"text","Text"},{"art",title("art")},{"bar",title("bar")},{"icon",title("icon")}} end,function() end,addLayer)
	toolbar.remove=U.button(toolbar,L("Remove","Entfernen"),104,322,-10,function()
		if layerNo==0 then return end
		if confirm~="layer" then confirm="layer";tell(L("Click again to remove this layer.","Zum Entfernen der Ebene erneut klicken."));return end
		table.remove(A.layers,layerNo)
		layerNo=layerNo-1
		changed();refresh()
	end)
	for i,key in ipairs({"x","y"}) do
		local x=435+(i-1)*150
		U.text(toolbar,key:upper(),nil,x,-14,19)
		local box=U.edit(toolbar,106,x+19,-11,function(b)
			b:ClearFocus();refresh()
		end)
		box:SetScript("OnTextChanged",function(self,user)
			if not user or w.refreshing then return end
			local n=tonumber(self:GetText())
			if not n or n< -4000 or n>4000 then self:SetTextColor(1,.4,.3);return end
			self:SetTextColor(1,1,1)
			layer()[key]=math.floor(n+.5);changed();diagnose()
		end)
		box:SetScript("OnEditFocusLost",function(self)
			self:SetTextColor(1,1,1);self:SetText(tostring(layer()[key]))
		end)
		U.tip(box,L("Scroll for 1 pixel. Hold Shift to move by 10.","Mausrad für 1 Pixel. Mit Umschalt verschiebst du um 10 Pixel."),key:upper())
		toolbar[key]=box
		box:EnableMouseWheel(true)
		box:SetScript("OnMouseWheel",function(_,d)
			local obj=layer()
			obj[key]=math.max(-4000,math.min(4000,obj[key]+(d>0 and 1 or -1)*(IsShiftKeyDown and IsShiftKeyDown() and 10 or 1)))
			box:SetText(tostring(obj[key]));changed();diagnose()
		end)
	end
	local function chooseView(kind)
		local a=layer()
		if kind=="original" then
			local source=S.Source(a)
			if not source then return end
			a.visual=source.key
		end
		a.view=kind
		if kind=="ring" or kind=="bar" then a[kind.."Style"]=S.Meter(a) end
		if a.graphics and (kind=="icon" or kind=="art") then a.graphics.display=kind=="icon" and "icon" or "texture" end
		meterPage=1
		changed();refresh()
	end
	local cards={}
	w.cards=cards
	local ringToggle=btn("",588,145,148,function() chooseView(layer().view=="ring" and "icon" or "ring") end)
	ringToggle:SetHeight(54)
	w.ringToggle=ringToggle
	for i,kind in ipairs({"original","art","icon","bar","text"}) do
		local b=btn(title(kind),8+(i-1)*116,145,110,function()
			if kind=="icon" and layer().view=="ring" then return end
			chooseView(kind)
		end)
		b:SetHeight(54)
		local label=b.GetFontString and b:GetFontString()
		if label then label:ClearAllPoints();label:SetPoint("BOTTOM",b,"BOTTOM",0,6) end
		local pic=b:CreateTexture(nil,"ARTWORK")
		pic:SetPoint("TOP",b,"TOP",0,-4);pic:SetSize(25,25)
		if kind=="bar" then
			pic:SetSize(81,11);pic:SetPoint("TOP",b,"TOP",0,-12);pic:SetColorTexture(.15,.23,.3,1)
			local fill=b:CreateTexture(nil,"OVERLAY")
			fill:SetSize(49,11);fill:SetPoint("LEFT",pic,"LEFT");fill:SetColorTexture(.23,.82,1,1)
		elseif kind=="text" then
			local t=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
			t:SetPoint("TOP",b,"TOP",0,-9);t:SetText("Aa")
		else b.pic=pic end
		cards[kind]=b
	end
	U.tip(toolbar.add,L("Combine displays in one alert. Try adding text to a bar.","Kombiniere Anzeigen im selben Alarm. Ergänze zum Beispiel einen Balken um Text."))
	U.tip(toolbar.current,L("Choose which layer to move or edit.","Wähle die Ebene, die du bewegen oder bearbeiten willst."),L("Layer","Ebene"))
	U.tip(ringToggle,L("Show a circular meter around the spell icon. Adjust its appearance under Shape and Colors.","Zeigt einen Kreis am Zaubersymbol. Unter Form und Farben passt du ihn an."),L("Cooldown ring","Cooldown-Kreis"))
	U.tip(cards.bar,L("Show progress as a bar. Drag the corner of the preview to resize it.","Zeigt den Fortschritt als Balken. Ziehe die Ecke der Vorschau, um die Größe zu ändern."))
	U.tip(cards.icon,L("Use a spell icon on its own or enable the cooldown ring.","Zeige das Zaubersymbol einzeln oder aktiviere zusätzlich den Cooldown-Kreis."))
	U.tip(cards.text,L("Use {value} for a number or {time} for remaining time.","Mit {value} zeigst du einen Wert, mit {time} die Restzeit."))
	local function artworkColors(n,a)
		local settings=S.GraphicsDraft(a).s
		if settings.display=="icon" and a.view~="art" then return end
		settings.display="texture"
		local f=field(n,L("Picture color","Grafikfarbe"))
		if not f.tint then
			f.tint=U.artColors(w,12+((n-1)%3)*244,-169-math.floor((n-4)/3)*64)
		end
		local prior,priorView,priorAnim
		f.tint.begin=function() prior,priorView,priorAnim=a.graphics,a.view,a.animation end
		f.tint.get=function() return settings end
		f.tint.update=function(g,cancel)
			if cancel then
				a.graphics,a.view,a.animation=prior,priorView,priorAnim
			else
				S.ApplyGraphics(a,g)
			end
			U.mark(cards.original,a.view=="original")
			U.mark(cards.art,a.view=="art")
			local preset=ns.TEXTURES[g.texture]
			local path=preset and preset.path or ns.picturePath(g.texture)
			cards.art.pic:SetTexture(path)
			ns.paintArt(cards.art.pic,cards.art,path,g,1,ns.artworkBlend(g,preset))
			changed();diagnose()
		end
		f.tint:Refresh();f.tint:Show()
		if n==15 then
			local slot=field(12,L("Blend mode / Effect","Blendmodus / Effekt"))
			if not slot.blend then slot.blend=U.blendRow(w,500,-297) end
			slot.blend.get=f.tint.get
			slot.blend.update=f.tint.update
			slot.blend:Refresh();slot.blend:Show()
		end
	end
	local function displayPage()
		local A=layer()
		toolbar:Show()
		toolbar.current:SetText(layerName(layerNo))
		toolbar.add:SetEnabled(#(w.draft.layers or {})<3)
		toolbar.remove:SetShown(layerNo>0)
		toolbar.current:SetEnabled(#(w.draft.layers or {})>0)
		toolbar.x:SetText(tostring(A.x));toolbar.y:SetText(tostring(A.y))
		local base=S.Source(A)
		local g=S.GraphicsDraft(A)
		for kind,b in pairs(cards) do
			b:SetShown(kind~="original" or base~=nil);U.mark(b,A.view==kind or kind=="icon" and A.view=="ring")
			if b.pic then
				local icon=kind=="icon" and ns.resolveIcon(g)
				local picture=kind=="original" and base and base.s or g.s
				if kind=="original" and base and picture.display=="icon" then icon=ns.resolveIcon(base) end
				local preset=ns.TEXTURES[picture.texture]
				if kind=="art" then
					local path=preset and preset.path or ns.picturePath(picture.texture)
					ns.paintArt(b.pic,b,path,picture,1,ns.artworkBlend(picture,preset))
					icon=path
				end
				b.pic:SetTexture(icon or (preset and preset.path) or "Interface\\Icons\\INV_Misc_QuestionMark")
			end
		end
		ringToggle:SetShown(A.view=="icon" or A.view=="ring")
		ringToggle:SetText(L("Cooldown ring","Cooldown-Kreis").."\n"..(A.view=="ring" and L("On","An") or L("Off","Aus")))
		U.mark(ringToggle,A.view=="ring")
		if A.view=="ring" or A.view=="bar" then
			if not A[A.view.."Style"] then
				local m=S.Meter(A)
				m.height=math.min(512,A.size);m.number="text"
				A[A.view.."Style"]=m
			end
			status:Hide();note:Hide();dock:Hide();meterPanel()
			return
		end
		if A.view=="text" then
			entry(7,L("Text template","Textvorlage"),A,"text",180)
			pick(8,L("Color","Farbe"),A,"color",S.colors)
			entry(10,L("Width in px","Breite in px"),A,"width")
			entry(12,L("Scale %","Skalierung %"),A,"scale")
			for i,key in ipairs({"{value}","{stacks}","{time}"}) do
				button(i+12,L("Insert","Einfügen"),key,function()
					if #A.text+#key<=180 then A.text=A.text..key;changed();refresh() end
				end)
			end
			note:SetText(L("Use + Layer to combine text and artwork. X and Y offset this layer from the main alert.","Mit + Ebene kombinierst du Text und Grafik. X und Y verschieben zusätzliche Ebenen relativ zum Hauptalarm."))
		else
			button(7,L("Appearance","Aussehen"),A.view=="icon" and L("Choose icon…","Symbol auswählen …") or L("Choose picture…","Bild auswählen …"),function() openArt("look") end)
			button(8,L("Position and copies","Position und Kopien"),L("Move and resize…","Verschieben und skalieren …"),function() openArt("layout") end)
			entry(10,L("Size in px","Größe in px"),A,"size")
			if base then button(11,L("Reset","Zurücksetzen"),L("Use original layout","Originallayout laden"),resetLook) end
			if A.view=="icon" then entry(12,L("Spell ID · 0 = auto","Zauber-ID · 0 = auto"),A,"icon") end
			entry(14,"Text",A,"text",180)
			if A.view~="icon" then artworkColors(15,A) end
			note:SetText(L("Choose an image or spell icon in Graphics. Add text or a bar with + Layer.","Unter Grafik findest du Bilder und Zaubersymbole. Mit + Ebene ergänzt du z. B. Text oder einen Balken."))
		end
		pick(9,"Animation",A,"animation",S.animations)
		if #A.rules>1 then pick(A.view=="text" and 11 or 13,L("Display source","Datenquelle"),A,"source",list(#A.rules),describe) end
	end
	local showLinks=false
	local function positionPage()
		if A.view=="art" or A.view=="original" or A.view=="icon" then
			button(5,L("Copies and mirror","Kopien und Spiegelung"),L("Position pictures…","Bilder platzieren …"),function() openArt("layout") end)
		end
		button(4,L("On screen","Im Spiel"),L("Place with mouse","Mit Maus platzieren"),U.focusPosition)
		local links=showLinks
		button(6,L("Other alerts","Weitere Alarme"),links and L("Hide settings","Details ausblenden") or L("Link alerts…","Alarme verbinden …"),function() showLinks=not showLinks;refresh() end)
		entry(7,L("Horizontal (X)","Horizontal (X)"),A,"x");entry(8,L("Vertical (Y)","Vertikal (Y)"),A,"y");entry(9,L("Scale %","Skalierung %"),A,"scale")
		note:SetText(L("Drag a picture to move it. Resize with the corner or wheel. Use Next to reach overlapping pictures.","Größe ändern durch Ziehen unten rechts oder per Mausrad. Mit Weiter erreichst du auch verdeckte Bilder."))
		if not links then return end
		entry(10,L("Group name","Gruppenname"),A,"group",40)
		pick(13,L("Arrangement","Anordnung"),A,"layout",S.layouts)
		entry(14,L("Priority 0–999","Priorität 0–999"),A,"priority")
		entry(15,L("Gap","Abstand"),A,"gap")
		local groups,keys={},{}
		for _,other in ipairs(S.Data()) do
			if other.class==A.class and other.group~="" and not groups[other.group] then
				groups[other.group]=other; keys[#keys+1]=other.group
			end
		end
		if #keys>0 then
			pick(11,L("Join group","Gruppe übernehmen"),A,"group",keys,nil,function(k)
				local b=groups[k]
				A.x,A.y,A.scale,A.layout,A.gap=b.x,b.y,b.scale,b.layout,b.gap
			end)
		end
		note:SetText(L("Drag to move. Resize with the corner or wheel. Group edits this alert. A shared name links separate alerts.","Unten rechts ziehen für Größe. Gruppe gilt für diesen Alarm. Gleiche Namen verbinden Alarme."))
	end
	local function loadPage()
		pick(4,L("Environment","Umgebung"),A,"area",S.areas)
		entry(5,"Zone",A,"zone",90)
		entry(6,L("Known spell ID","Gelernte Zauber-ID"),A,"talent")
		entry(7,L("Equipped item ID","Angelegte Item-ID"),A,"gear")
		note:SetText(L("0 or an empty field disables a filter. Use the exact zone name.","0 oder ein leeres Feld deaktiviert den Filter. Exakten Zonennamen eingeben."))
	end
	local function actionsPage()
		sound(4,A)
		toggle(5,L("Local message","Lokaler Hinweis"),A,"notice")
		entry(6,L("Pause (s)","Pause (s)"),A,"cooldown")
		entry(7,L("Group message","Gruppennachricht"),A,"chat",180)
		button(8,L("Chat until next edit","Chat bis zur Änderung"),permit and L("On","An") or L("Off","Aus"),function()
			permit=not permit;changed();refresh()
		end)
		note:SetText(L("Chat is opt-in per session and alert. Outside combat only, once per minute.","Chat nur nach Freigabe je Sitzung und Alarm. Außerhalb des Kampfes, einmal pro Minute."))
	end
	local testPage=1
	local function tests()
		if #A.rules<=9 then testPage=1 end
		local first=(testPage-1)*9
		if first>=#A.rules then first,testPage=0,1 end
		for i=first+1,math.min(first+9,#A.rules) do
			local f=field(i-first+3,describe(i).." · "..mock[i])
			local slider=f.slider
			local k=A.rules[i].kind
			local binary={buff=true,debuff=true,ready=true,combat=true,totem=true,exists=true,cast=true,interrupt=true,usable=true,range=true,boss=true,equipped=true,talent=true,weapon=true}
			local upper=binary[k] and 1 or (k=="stacks" or k=="enemies" or k=="charges") and 10 or math.max(100,A.maximum)
			slider:SetMinMaxValues(0,math.max(upper,A.rules[i].value,mock[i]))
			slider:SetValue(mock[i])
			f.slide=function(v)
				mock[i]=v
				f.label:SetText(describe(i).." · "..v)
				diagnose()
			end
			slider:Show()
		end
		button(13,L("Preview","Vorschau"),L("Use live values","Live-Werte übernehmen"),function()
			local _,v=S.Check(A)
			for i,d in ipairs(v) do if d.v then mock[i]=math.floor(d.v) end end
			refresh()
		end)
		button(15,"",L("Reset test","Test zurücksetzen"),function() for i,r in ipairs(A.rules) do mock[i]=r.value end; refresh() end)
		if #A.rules>9 then button(14,"",L("Next","Weiter"),function() testPage=3-testPage; refresh() end) end
		note:SetText(L("Dim means hidden. Test values never send chat or trigger actions.","Blass bedeutet ausgeblendet. Testwerte lösen keine Aktionen oder Nachrichten aus."))
	end
	local share=U.edit(w,706,12,-252,function(box) box:HighlightText() end)
	share:SetMaxLetters(32000)
	w.share=share
	local function sharePage()
		share:Show()
		button(4,L("Single alert","Einzelner Alarm"),"Export",function()
			local code=S.Export(A)
			if not code then tell(A.rules[1].kind=="normal" and L("Share this class-specific alert through a profile.","Teile diesen Klassenalarm über ein Profil.") or L("Check fields","Felder prüfen"));return end
			share:SetText(code);share:SetFocus();share:HighlightText()
		end)
		button(5,L("Paste AL1","AL1 einfügen"),"Import",function()
			local a=S.Import(share:GetText())
			if not a then tell(L("Invalid alert","Ungültiger Alarm"));return end
			a.class=U.class()
			fresh(a)
		end)
		note:SetText(L("Imports open as a disabled draft without group or chat.","Import öffnet einen deaktivierten Entwurf ohne Gruppe und Chat."))
	end
	local function basicPage()
		local r=A.rules[1]
		local id=S.needsID[r.kind] or r.kind=="event" or r.kind=="cast" or r.kind=="interrupt"
		button(4,L("Trigger","Auslöser"),title(r.kind),function() rule=1;switch(1) end)
		if id then entry(5,"ID",r,"id") end
		entry(6,L("Threshold","Schwelle").."  "..r.op,r,"value")
		displayChoice(7)
		local meterStyle=A.view=="bar" and A.barStyle or A.view=="ring" and A.ringStyle
		if meterStyle then
			entry(8,A.view=="bar" and L("Height in px","Höhe in px") or L("Diameter in px","Durchmesser in px"),meterStyle,"height")
			fields[8].update=function(v)
				local n=tonumber(v)
				if n and n>=12 and n<=512 and math.floor(n)==n then
					meterStyle.height=n;changed()
				end
			end
			button(9,L("Appearance","Aussehen"),L("Shape and colors","Form und Farben"),function() switch(3) end)
		else entry(8,L("Size in px","Größe in px"),A,"size") end
		if meterStyle then
			if meterStyle.number=="text" then entry(13,"Text",A,"text",180) end
		elseif A.view=="original" or A.view=="art" then artworkColors(9,A)
		elseif A.view=="icon" then button(9,L("Appearance","Aussehen"),L("Graphics","Grafik"),function() openArt("look") end)
		else pick(9,L("Color","Farbe"),A,"color",S.colors) end
		entry(10,"X",A,"x")
		entry(11,"Y",A,"y")
		sound(12,A)
		if not meterStyle then entry(13,"Text",A,"text",180) end
		if not meterStyle then button(14,L("Appearance","Aussehen"),L("Edit display","Anzeige anpassen"),function() switch(3) end) end
		if #A.effects>0 then button(15,L("Reactions","Reaktionen"),L("Edit reactions","Reaktionen bearbeiten"),function() switch(2) end) end
		note:SetText(L("Advanced rules stay active in Normal.","Erweiterte Regeln bleiben in Normal aktiv."))
	end
	local summary=text("",12,109,714)
	local indicators={}
	for i=1,12 do
		indicators[i]=btn(tostring(i),12+(i-1)*43,537,40,function()
			rule=i
			switch(1)
		end)
	end
	w.indicators=indicators
	local forms={triggerPage,effectsPage,displayPage,positionPage,loadPage,actionsPage,tests,sharePage}
	diagnose=function()
		if not A then return end
		local warning,bad=S.Warning(A)
		if bad then for _,b in ipairs(indicators) do b:Hide() end end
		if bad then status:SetText("|cffff9070"..warning.."|r");if A.size>=12 and A.width>0 and A.maximum>0 and A.scale>0 then preview() end;return end
		local pass,values,_,why,reason=S.Check(A)
		for j,b in ipairs(indicators) do
			local v=values[j]
			b:SetShown(v~=nil and not simple and (page==1 or page==7) and #A.rules>1)
			if v then
				local data=A.rules[j].join=="data"
				local sign=data and "|cff6ac7ff=" or v.match==nil and "|cffbbbbbb?" or v.match and "|cff62ef97+" or "|cffff9070−"
				b:SetText(sign.." "..j.."|r")
				U.mark(b,not simple and page==1 and rule==j)
			end
		end
		local line = pass and L("Matched","Erfüllt") or why and describe(why).." · "..S.Format(values[why].v) or "?"
		if inherited and A.rules[1].kind=="normal" then line=L("Normal alert · class-specific logic","Normaler Alarm · Klassenregeln") end
		if reason then line = title(reason).." / "..line end
		local visible=preview()
		if not simple and page==7 then
			line=line.."   /   Test "..(visible and L("visible","sichtbar") or L("hidden","ausgeblendet"))
		end
		local st=index and S.state[index]
		if st and not dirty then
			if st.suppressed then line=line..L(" · group priority"," · Gruppenpriorität")
			elseif st.pass and st.drawError then line=line..L(" · display error"," · Anzeigefehler") end
		end
		if not simple and page==7 and st and st.ms then line=line..string.format("   ·   %.3f ms",st.ms) end
		status:SetText("Live   "..line.."\n|cffffcc66"..warning.."|r")
	end
	refresh=function()
		w.refreshing=true
		pad:Hide();dock:Show();toolbar:Hide();ringToggle:Hide()
		status:Show();note:Show()
		if page~=3 or simple or layerNo>#(A.layers or {}) then layerNo=0 end
		w.draft,w.page,w.fields,w.index,w.dirty=A,page,fields,index,dirty
		w.delete:SetShown(index~=nil and not simple)
		w.revert:SetShown(dirty or A.classic~=nil and not index)
		w.redo:SetShown(#S.redo>0)
		w.undo:SetShown(#S.history>0 or #S.redo>0)
		w.copy:SetShown(not simple and A.rules[1].kind~="normal")
		templates:SetShown(not simple)
		local selectedView=layer().view
		w.graphics:SetShown(selectedView=="icon" or selectedView=="art" or selectedView=="original")
		w.delete:SetEnabled(index~=nil)
		w.revert:SetEnabled(dirty or A.classic~=nil and not index)
		w.delete:SetText(A.classic and L("Restore","Original") or L("Delete","Löschen"))
		w.simple=simple
		U.mark(w.mode,simple);U.mark(w.advanced,not simple)
		summary:SetShown(simple)
		summary:SetText((A.enabled and "|cff6ac7ff" or "|cff999999")..L("Advanced rules","Erweiterte Regeln").."   ·   "..#A.rules..L(" triggers"," Auslöser").."   ·   "..#A.effects..L(" reactions"," Reaktionen").."|r")
		w.undo:SetEnabled(#S.history>0)
		w.redo:SetEnabled(#S.redo>0)
		heading:SetWordWrap(false)
		heading:SetText(simple and "Normal" or L("Advanced","Erweitert"))
		for _,f in pairs(fields) do clearField(f) end
		share:Hide();note:SetText("")
		for _,card in pairs(cards) do card:Hide() end
		for i,b in ipairs(tabs) do b:SetShown(not simple); U.mark(b,i==page) end
		entry(1,L("Name","Name"),A,"name")
		toggle(2,L("Enabled","Aktiv"),A,"enabled")
		local keys={""}
		local specs=ns.CLASS_SPECS and ns.CLASS_SPECS[A.class] or ns.SPECS
		for _,v in ipairs(specs or {}) do keys[#keys+1]=v end
		local names=ns.ALL_SPEC_NAMES or ns.SPEC_NAMES
		pick(3,ns.className and ns.className(A.class) or L("Specialization","Skillung"),A,"spec",keys,function(k)
			return names[k] or L("All specializations","Alle Skillungen")
		end)
		if not simple and page==3 then
			for i=1,3 do local f=fields[i];f.label:Hide();f.edit:Hide();f.button:Hide();f.choice:Hide() end
		end
		if simple then basicPage() else forms[page]() end
		if inherited and not simple and page==1 then
			note:SetText(L("Your normal rules still apply. Add a trigger to narrow when the alert appears.","Deine bisherigen Regeln gelten weiter. Mit einem weiteren Auslöser grenzt du ein, wann der Alarm erscheint."))
		end
		w.refreshing=false
		diagnose()
	end
	selectDraft=function(a,i)
		A,index,rule,effect,page,mock,dirty,confirm,permit=S.EditCopy(a),i,1,1,1,{},false,nil,false
		simple=false
		layerNo,meterPage,showLinks=0,1,a.group~=""
		inherited,A.native=A.native,nil
		if S.View(A)=="original" and A.view~="original" then A.visual,A.view,A.text=A.classic,"original","" end
		permit=i~=nil and S.chatAllowed==S.Data()[i]
		for j,r in ipairs(A.rules) do mock[j]=r.value end
		S.Preview(nil)
		tell()
		refresh()
	end
	w.selectDraft=selectDraft
	w.tabs,w.switch=tabs,switch
	w.toggled=function(i,on)
		if index==i then A.enabled=on end
		permit=false
		if index==i and not target and w:IsShown() and not w.profileChanged then refresh() end
	end
	w.templates=templates
	w:SetScript("OnHide",function()
		finishArt(nil)
		S.Preview(nil); share:ClearFocus(); confirm=nil
		for _,f in pairs(fields) do f.edit:ClearFocus() end
		U.menuClose()
	end)
	local elapsed=0
	w:SetScript("OnUpdate",function(_,dt)
		elapsed=elapsed+dt
		if elapsed>=.4 then elapsed=0;diagnose() end
	end)
	w.open=function(a,i)
		finishArt(nil)
		if w.profileChanged then
			A,index,dirty,w.profileChanged=nil,nil,false,false
		end
		local class=U.class()
		if not i and not a and A and A.class==class then simple=false end
		local presets=S.Templates(class)
		choices(templates,list(#presets),0,function(k) fresh(presets[k]) end,
			function(k) return k==0 and L("Choose a template","Vorlage auswählen") or presets[k].name end)
		if i and i==index and not dirty and S.Data()[i] then
			selectDraft(S.Data()[i],i)
		elseif a and a.native and not dirty then
			selectDraft(a,nil)
		elseif A and ((i and index==i) or (not i and not index and a and a.classic and A.classic==a.classic and A.class==class)) then
			simple=false
			refresh()
		elseif i or a or A and A.class~=class then
			if discard(i and ("load"..i) or "replace") then
				local blank=S.New(); blank.class=class
				selectDraft(i and S.Data()[i] or a or blank,i)
				if a and S.Valid(a) and not a.classic then changed() end
			else refresh() end
		elseif not A then
			local blank=S.New(); blank.class=class
			local first
			for j,alert in ipairs(S.Data()) do if alert.class==class then first=j; break end end
			selectDraft(S.Data()[first] or blank,first)
		else refresh() end
		U.open()
		U.refresh(false)
	end
	return w
end

function S.Open(a,i)
	if S.Locked() or not ns.db then return end
	local w=S.window or build()
	w.open(a,i)
	return w
end
