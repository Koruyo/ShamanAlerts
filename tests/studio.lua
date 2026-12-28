-- Lua 5.1, from the addon root. All character data and game APIs are synthetic.
local ns, frames = dofile("tests/setup.lua")
local S,P = ns.Studio,ns.Profiles
if ns.setEditClass then ns.setEditClass(nil) end
assert(S and not next(S.Data()))
local tm,combat,restricted,reads,stacks,notifications=100,false,false,0,4,0
GetTime=function() return tm end
InCombatLockdown=function() return combat end
UnitExists=function() return true end
UnitHealth=function() return 20 end
UnitHealthMax=function() return 100 end
C_Secrets={ShouldAurasBeSecret=function() return restricted end}
C_Spell={GetSpellCooldown=function() return {startTime=99,duration=15} end,GetSpellTexture=function() return 123 end}
C_UnitAuras={GetAuraDataByIndex=function(unit,i,filter)
	reads=reads+1
	if i==1 then return {spellId=408505,applications=stacks,expirationTime=108,duration=10} end
end}
PlaySoundFile=function() notifications=notifications+1 end
local legacy=ns.takeSnapshot()
legacy.studio=nil
local old=P.Export()
local function encode(t)
	local p,out=P.internals,{}
	p.serialize(p.compact(t),out)
	return p.PREFIX..p.encode64(table.concat(out))
end
local before=encode(legacy)
local a=S.New("Stack",408505)
a.enabled,a.rules[1].kind,a.rules[1].value=true,"stacks",3
a.group,a.layout,a.priority="icons","first",10
a.effects[1]=S.Effect()
a.effects[1].value=5
a.sound=1
assert(S.Commit(1,a))
local b=S.Copy(a)
b.name,b.priority="Low",1
assert(S.Commit(2,b))
S.Tick()
assert(reads==2 and notifications==1)
assert(S.state[1].shown and not S.state[2].shown)
-- Live preview must not reuse stale stacks, even without a running ticker.
stacks=1
local visible,current=S.Preview(a)
assert(not visible and current[1].v==1)
S.Preview(nil)
stacks=4
local ticker=S.driver.scripts.OnUpdate
local notify=S.driver.scripts.OnEvent
ticker(S.driver,.001)
local scans=reads
notify(S.driver,"UNIT_AURA","target")
ticker(S.driver,.055)
assert(reads==scans)
for i=1,20 do notify(S.driver,"UNIT_AURA","player") end
ticker(S.driver,.001)
assert(reads==scans+2,"one shared aura scan for a burst")
ticker(S.driver,.06)
assert(reads==scans+2)

tm=104
S.Tick()
assert(notifications==1)
stacks=5
S.Tick()
assert(S.state[1].effect==1 and notifications==2)
restricted=true
S.Tick()
assert(not S.state[1].shown and not S.frames[1]:IsShown())
-- A broken priority winner must not take the whole driver down.
do
 local f=S.frames[1]
 local show,report,errors=f.Show,ns.msg,0
 ns.msg=function() errors=errors+1 end
 f.Show=function() error("temporary display failure") end
 restricted=false
 S.Tick()
 S.Tick()
 assert(S.state[1].drawError and S.state[2].shown and errors==1)
 f.Show=show
 S.Tick()
 assert(S.state[1].shown and not S.state[1].drawError and S.state[2].suppressed)
 ns.msg=report
 restricted=true
end
local missing=S.Copy(a)
missing.rules[1].op,missing.rules[1].value="=",0
assert(S.Check(missing)==nil)
restricted=false
b.rules[2]=S.Trigger("health")
b.rules[2].op,b.rules[2].value="<",35
b.rules[3]=S.Trigger("combat")
b.rules[3].join="or"
assert(S.Evaluate(b,{4,15,0}))
assert(not S.Evaluate(b,{1,15,0}))
assert(S.Evaluate(b,{1,15,1}))
assert(S.Evaluate(b,{nil,15,0})==nil)
local clash=S.Copy(b)
clash.rules[2]=S.Copy(b.rules[1])
clash.rules[2].op="<"
assert(S.Warning(clash):find("#2"))
local code=S.Export(b)
local single=assert(S.Import(code))
assert(not single.enabled and single.group=="" and single.name==b.name)
assert(not S.Import(code.."!!!"))
assert(not S.Import("AL1:bad"))
assert(S.Undo() and #S.Data()==1)
assert(S.Undo(true) and #S.Data()==2)
local exported=P.Export()
local parsed=assert(P.Read(exported))
assert(parsed.studio[2].name=="Low")
assert(P.Import(before))
assert(#S.Data()==2)
assert(P.Save("With Studio"))
assert(S.Commit(2,nil))
assert(P.Load("With Studio") and #S.Data()==2)
assert(P.Import(exported) and #S.Data()==2)
local snapshot=ns.takeSnapshot()
snapshot.studio[1].rules[1].kind="customCode"
assert(not P.Import(encode(snapshot)))
assert(#S.Data()==2 and S.Data()[1].rules[1].kind=="stacks")
assert(P.Import(old) and #S.Data()==0)
local current=ns.takeSnapshot()
current.studio=nil
assert(encode(current)==before, "classic settings changed after round-trip")
combat=true
assert(not S.Commit(1,b) and not S.Open())
combat=false
local w=assert(S.Open(b))
-- Check the initial render before any tab click can hide overlapping widgets.
local function checkFields()
	for n,f in pairs(w.fields) do
		local visible=0
		for _,key in ipairs({"edit","button","choice","slider","tint","blend"}) do
			if f[key] and f[key]:IsShown() then visible=visible+1 end
		end
		assert(visible==(f.label:IsShown() and 1 or 0),
			("page %d, field %d has %d visible controls"):format(w.page,n,visible))
	end
end
checkFields()
assert(w.fields[1].edit:IsShown() and w.fields[2].button:IsShown() and w.fields[3].choice:IsShown())
for i,tab in ipairs(w.tabs) do
	tab.scripts.OnClick(tab)
	assert(w.page==i)
	if i==1 then assert(w.fields[7].choice.tipBody and w.fields[7].choice.tipTitle==w.fields[7].label:GetText()) end
	if i==6 then assert(w.fields[7].edit.tipBody and w.fields[7].edit.tipTitle==w.fields[7].label:GetText()) end
	checkFields()
	if i==7 then assert(w.fields[4].slider:IsShown()) end
end
w.save.scripts.OnClick(w.save)
w.save.scripts.OnClick(w.save)
assert(#S.Data()==1)
for _,v in ipairs(S.Templates()) do
	if S.Valid(v) then S.Preview(v,{1,1,1,1,1}) end
end
S.Preview(nil)
for _,view in ipairs(S.views) do
	b.view=view
	S.Preview(b,{4,20,1})
end
for _,kind in ipairs(S.types) do
	b.rules[1].kind=kind
	S.Check(b)
end
S.Preview(nil)
C_CooldownViewer={GetCooldownViewerCategorySet=function() return {12} end,
	GetCooldownViewerCooldownInfo=function() return {spellID=408505} end}
assert(#S.Catalog()==1)
local cd=S.New("CDM",12)
cd.rules[1].kind="cdm"
tm=100
local pass,details=S.Check(cd)
assert(pass and details[1].v==14)
cd.rules[1].kind="cdmBuff"
assert(S.Check(cd))
-- Supplemental data affects appearance but never forces a trigger to pass.
local extra=S.New("Data",408505)
extra.rules[2]=S.Trigger("health")
extra.rules[2].join="data"
extra.effects[1]=S.Effect()
extra.effects[1].trigger=2
extra.effects[1].op="<"
extra.effects[1].value=35
local visible,_,look=S.Evaluate(extra,{1,21})
assert(visible and look==1)
visible,_,look=S.Evaluate(extra,{1,nil})
assert(visible and not look)
assert(not S.Evaluate(extra,{0,12}))
if S.Owner()=="SHAMAN" then
	local choice=S.Templates()[2]
	assert(S.Valid(choice) and choice.icon==403)
	local show,_,e=S.Evaluate(choice,{5,3,100})
	assert(show and choice.effects[e].icon==421)
	show,_,e=S.Evaluate(choice,{5,4,22})
	assert(show and choice.effects[e].icon==331)
end
local id=S.New("Event")
id.enabled=true
id.rules[1]=S.Trigger("event",123)
id.rules[1].seconds=4
assert(P.Import(old))
assert(S.Commit(1,id))
local driver=S.driver
local tickEvent=driver.scripts.OnUpdate
tickEvent(driver,.001)
local tickCount,realTick=0,S.Tick
S.Tick=function() tickCount=tickCount+1;realTick() end
driver.scripts.OnEvent(driver,"UNIT_SPELLCAST_SUCCEEDED","player","",124)
tickEvent(driver,.001)
assert(tickCount==0)
driver.scripts.OnEvent(driver,"UNIT_SPELLCAST_SUCCEEDED","target","",123)
assert(not S.Check(id))
driver.scripts.OnEvent(driver,"UNIT_SPELLCAST_SUCCEEDED","player","",123)
tickEvent(driver,.001)
assert(tickCount==1 and S.state[1].shown)
S.Tick=realTick
assert(S.Check(id))
tm=tm+5
assert(not S.Check(id))
local any=S.Copy(id)
any.rules[1].id=0
assert(S.Commit(1,any))
assert(not S.Check(any))
driver.scripts.OnEvent(driver,"UNIT_SPELLCAST_SUCCEEDED","player","",124)
assert(S.Check(any))
assert(S.Commit(1,id))
assert(not S.Check(id))
local ready=S.New("Ready",123)
ready.rules[1].kind="ready"
ready.view="bar"
ready.barStyle=S.Meter(ready)
ready.barStyle.number="text"
ready.text="{percent}%"
S.Preview(ready,{1})
assert(S.preview.fraction==1 and S.preview.text:GetText()=="100%")
S.Preview(ready,{0})
assert(S.preview.fraction==0 and S.preview.text:GetText()=="0%")
S.Preview(nil)
-- Ring updates repaint only the changed span, including in-place colors.
do
 local ring=S.New("Ring",408505)
 ring.rules[1].kind="stacks"
 ring.maximum,ring.view=100,"ring"
 ring.ringStyle=S.Meter(ring)
 S.Preview(ring,{50})
 local f=S.preview
 local count,initial=0,f.full
 local old={}
 for i=1,f.used do
  local t=f.parts[i].line or f.parts[i]
  old[t]=t.SetColorTexture
  t.SetColorTexture=function() count=count+1 end
 end
 S.Preview(ring,{51})
 assert(count==f.full-initial and count>0)
 count=0
 S.Preview(ring,{50})
 assert(count>0 and count<=2)
 count=0
 S.Preview(ring,{50})
 assert(count==0)
 ring.ringStyle.fill[1]=.9
 S.Preview(ring,{50})
 assert(count==initial)
 for t,fn in pairs(old) do t.SetColorTexture=fn end
 S.Preview(nil)
end
-- A protected duration is handed to the native Cooldown widget only.
local hidden={}
issecretvalue=function(v) return v==hidden end
C_Spell.GetSpellCooldown=function() return {isActive=true,isOnGCD=false,duration=hidden,startTime=hidden} end
C_Spell.GetSpellCooldownDuration=function() return hidden end
cd.rules[1].kind,cd.rules[1].op,cd.rules[1].value="cdm",">",0
local active,rows=S.Check(cd)
assert(active and rows[1].v==nil and rows[1].native)
cd.rules[1].value=5
assert(S.Check(cd)==nil)
issecretvalue=nil
-- Rich exports and drafts must never enable chat automatically.
extra.enabled,extra.chat=true,"Example"
local one=S.Import(S.Export(extra))
assert(one and not one.enabled and one.chat=="")
local sends=0
IsInGroup=function() return true end
IsInRaid=function() return false end
C_ChatInfo={SendChatMessage=function() sends=sends+1 end}
assert(S.Commit(1,extra))
S.Tick()
assert(sends==0)
assert(P.Save("Rich"))
assert(P.Load("Rich"))
assert(not S.chatAllowed)
S.Tick()
assert(sends==0)
local saved=P.Export()
local damaged=ns.takeSnapshot()
damaged.studio[1].effects[1].trigger=99
assert(not P.Import(encode(damaged)))
assert(P.Export()==saved)
local loaded=S.Open()
assert(loaded.draft.name=="Data")
loaded.tabs[1].scripts.OnClick()
local input=loaded.fields[8].edit
GetCursorInfo=function() return "spell",0,0,1234 end
input.scripts.OnReceiveDrag()
assert(loaded.draft.rules[1].id==1234 and S.Data()[1].rules[1].id==408505)
assert(P.Load("Rich"))
assert(S.Open().draft.rules[1].id==408505)
local large=ns.takeSnapshot()
for i=1,80 do
	local row=S.New("Load test "..i,1234)
	for n=1,12 do row.rules[n]=S.Trigger("stacks",1234);row.effects[n]=S.Effect() end
	large.studio[i]=row
end
assert(P.Import(encode(large)))
assert(#S.Data()==80 and #S.Data()[80].effects==12)
assert(P.Import(saved) and #S.Data()==1)
-- Both editors share the sidebar, without adding synthetic rows to the classic engine.
local editor=S.Open()
local view
for _,f in ipairs(frames) do if f.view and f.view.search then view=f.view end end
assert(view and view.createPage.simple and view.createPage.advanced)
local function click(f,button) f.scripts.OnClick(f,button or "LeftButton") end
local function dragPicture(b,x,y)
	local old=GetCursorPosition
	GetCursorPosition=function() return 100,200 end
	b.scripts.OnDragStart(b)
	GetCursorPosition=function() return 100+x,200+y end
	b.scripts.OnUpdate(b)
	b.scripts.OnDragStop(b)
	GetCursorPosition=old
end
local function search(q)
	view.search:SetText(q)
	view.search.scripts.OnTextChanged(view.search)
	local found={}
	for _,row in ipairs(view.rows) do if row.alert then found[#found+1]=row end end
	return found
end
local n=#ns.alerts
local found=search("advanced data spell:408505")
assert(#search("erweitert data spell:408505")==1)
assert(#found==1 and found[1].alert.studio==1)
local on=S.Data()[1].enabled
click(found[1],"RightButton")
assert(S.Data()[1].enabled~=on and editor.draft.enabled~=on)
click(found[1])
click(editor.mode)
assert(editor.simple and #editor.draft.effects>0)
assert(not editor.indicators[1]:IsShown() and not editor.templates:IsShown())
click(editor.advanced)
assert(not editor.simple and editor.page==1)
click(editor.mode)
local box=editor.fields[1].edit
box:SetText("Integrated test")
box.scripts.OnTextChanged(box,true)
click(editor.advanced)
assert(not editor.simple and editor.dirty and editor.draft.name=="Integrated test")
click(editor.save)
assert(S.Data()[1].name=="Integrated test" and #S.Data()[1].effects>0)
assert(#search("integrated test")==1)
click(view.newAlert)
click(view.createPage.advanced)
assert(editor.index==nil and not editor.simple)
local original=search("")[1].alert
ns.SelectAlert(original)
click(view.studio)
assert(editor.draft.classic==original.key and not editor.index)
assert(editor:IsShown() and not view.backToAlert:IsShown())
click(editor.mode)
assert(not editor:IsShown() and view.chosen(original) and not S.preview:IsShown())
click(view.studio)
editor.switch(3)
click(editor.cards.bar)
local pending=editor.draft
assert(editor.dirty and pending.view=="bar")
click(editor.mode)
assert(not editor:IsShown() and view.chosen(original) and not S.preview:IsShown())
assert(not S.Linked(original,S.Owner()))
assert(view.studio:GetText():find("*",1,true))
click(view.studio)
assert(editor:IsShown() and editor.draft==pending and editor.dirty and not editor.simple)
click(editor.revert);click(editor.revert)
click(view.studio)
local rule=editor.draft.rules[1]
rule.kind,rule.id="buff",408505
editor.draft.name="Linked test"
editor.draft.enabled=true
assert(S.Valid(editor.draft))
click(editor.save)
assert(not S.Linked(original,S.Owner()))
click(editor.save)
assert(S.Linked(original,S.Owner())==2 and #ns.alerts==n)
assert(S.Import(S.Export(S.Data()[2])).classic==nil)
assert(not S.Commit(3,S.Data()[2]))
local same=search(original.key)
local hits=0
for _,row in ipairs(same) do
	assert(row.alert~=original)
	if row.alert.studio==2 then hits=hits+1 end
end
assert(hits==1)
assert(P.Import(P.Export()))
assert(S.Linked(ns.alerts[original.key],S.Owner())==2)
click(search("Linked test")[1])
click(editor.delete)
click(editor.delete)
assert(not S.Linked(original,S.Owner()) and #S.Data()==1 and #ns.alerts==n)
-- A linked Maelstrom must use the exact same texture, side offsets, tint and mirroring.
if ns.setEditClass then ns.setEditClass("SHAMAN") end
local mael=assert(ns.alerts.maelstrom)
local a=S.FromAlert(mael)
a.classic=mael.key
assert(a.view=="original" and a.visual==mael.key and a.rules[1].id==408505 and S.Valid(a))
assert(a.text=="" and a.size==mael.s.size)
local artwork=ns.studioGraphics
local style,drawn=artwork.style,{}
artwork.style=function(g,source,spot,...)
	assert(source.s==mael.s)
	drawn[#drawn+1]=spot
	return style(g,source,spot,...)
end
local expected=ns.computeSpots(mael.s)
local threshold=a.rules[1].value
assert(S.Preview(a,{threshold}))
assert(#drawn==#expected and #drawn==2)
for i,spot in ipairs(expected) do
	assert(drawn[i].mirror==spot.mirror and drawn[i].x==spot.x and drawn[i].y==spot.y)
end
assert(drawn[1].mirror~=drawn[2].mirror)
artwork.style=style
local oldArt=S.Copy(a)
oldArt.visual,oldArt.view,oldArt.text=nil,"art","{name} {value}"
assert(S.View(oldArt)=="original")
oldArt.rules[1].id=53817
restricted=false
stacks=threshold
local _,readings=S.Check(oldArt)
assert(readings[1].v==threshold)
assert(S.Import(S.Export(oldArt)).visual=="maelstrom")
local template=S.Templates("SHAMAN")[1]
assert(template.view=="original" and not template.classic and template.visual==mael.key)
local editor=S.Open(oldArt)
assert(editor.draft.view=="original")
editor.switch(3)
click(editor.cards.icon)
assert(editor.draft.view=="icon" and editor.ringToggle:IsShown())
click(editor.cards.original)
assert(not editor.ringToggle:IsShown() and not editor.toolbar.remove:IsShown())
editor.fields[11].action()
click(editor.cards.bar)
assert(S.preview:IsShown() and S.miniPreview:IsShown() and S.preview.fraction==.6)
assert(not editor.ringToggle:IsShown() and not editor.graphics:IsShown())
click(editor.cards.icon)
click(editor.ringToggle)
assert(editor.draft.view=="ring" and S.preview.used>0 and S.preview.fraction==.6)
editor.meter.resize(222,94)
assert(editor.draft.ringStyle.height==94)
click(editor.meter.tools[2])
local picker
ColorPickerFrame={SetupColorPickerAndShow=function(_,options) picker=options end,GetColorRGB=function() return .1,.2,.3 end}
click(editor.meter.controls[1].button)
picker.swatchFunc()
assert(editor.draft.ringStyle.fill[2]==.2)
assert(S.preview.arcColor==editor.draft.ringStyle.fill)
assert(S.preview.arcThickness==editor.draft.ringStyle.thickness*editor.draft.scale/100)
picker.cancelFunc()
click(editor.meter.tools[3])
click(editor.meter.controls[2].button)
assert(editor.draft.ringStyle.shape=="square")
click(editor.meter.controls[1].button)
assert(not editor.meter.controls[2].button:IsShown())
click(editor.meter.controls[1].button)
assert(editor.meter.controls[2].button:IsShown())
click(editor.meter.tools[4])
assert(not editor.meter.controls[5].edit:IsShown())
for i=1,4 do click(editor.meter.controls[1].button) end
assert(editor.meter.controls[5].edit:IsShown())
click(editor.meter.controls[1].button)
assert(not editor.meter.controls[5].edit:IsShown())
click(editor.cards.bar)
editor.meter.resize(370,28)
assert(editor.draft.width==370 and editor.draft.barStyle.height==28)
click(editor.meter.controls[8].button)
assert(S.preview.scripts.OnUpdate)
local elapsed=S.preview.elapsed
S.preview.scripts.OnUpdate(S.preview,.016)
assert(S.preview.elapsed>elapsed)
if editor.toolbar.add.step then editor.toolbar.add.step() else click(editor.toolbar.add) end
assert(#editor.draft.layers==1 and S.preview.extras[1]:IsShown())
do
	local p=S.preview.placement
	local a=editor.draft
	local x,y=a.x,a.y
	click(p.single)
	dragPicture(p.boxes[2],17,-4)
	assert(a.x==x and a.y==y and a.layers[1].x==17 and a.layers[1].y==-56)
	dragPicture(p.boxes[1],5,7)
	assert(a.x==x+5 and a.y==y+7 and a.layers[1].x==12 and a.layers[1].y==-63)
	click(p.all)
	dragPicture(p.boxes[2],-5,-7)
	assert(a.x==x and a.y==y and a.layers[1].x==12 and a.layers[1].y==-63)
	p.boxes[2].scripts.OnMouseWheel(p.boxes[2],1)
	assert(a.scale==108 and a.layers[1].scale==108 and a.layers[1].x==13)
	click(p.single)
	p.boxes[2].scripts.OnMouseWheel(p.boxes[2],-1)
	assert(a.scale==108 and a.layers[1].scale==100)
	dragPicture(p.boxes[2].grip,10,-10)
	assert(a.scale==108 and a.layers[1].scale>100 and a.layers[1].x==13)
	local scale=a.layers[1].scale
	click(p.all)
	dragPicture(p.boxes[1].grip,20,-20)
	assert(a.scale>108 and a.layers[1].scale>scale and a.x==x and a.y==y)
	click(p.single)
	S.Grid(S.preview,16,true)
	dragPicture(p.boxes[2],9,-4)
	assert((a.x+a.layers[1].x)%16==0 and (a.y+a.layers[1].y)%16==0)
	assert(p.boxes[2].measure.label:GetText():find("X "..(a.x+a.layers[1].x),1,true))
	S.Grid(S.preview,nil,false)
end
click(editor.cards.icon)
click(editor.ringToggle)
assert(editor.draft.layers[1].view=="ring")
local offset=editor.toolbar.x
offset:SetText("-83")
offset.scripts.OnTextChanged(offset,true)
assert(editor.draft.layers[1].x==-83 and S.preview.extras[1].originX==-83)
if editor.toolbar.add.step then editor.toolbar.add.step() else click(editor.toolbar.add) end
click(editor.cards.art)
click(editor.graphics)
click(editor.art.apply)
assert(editor.draft.layers[2].graphics)
local combined=assert(S.Import(assert(S.Export(editor.draft))))
assert(combined.barStyle.height==28 and combined.layers[1].ringStyle and combined.layers[2].graphics)
combined.layers[1].ringStyle.thickness=999
assert(not S.Valid(combined))
click(editor.toolbar.remove);click(editor.toolbar.remove)
click(editor.toolbar.remove);click(editor.toolbar.remove)
assert(#editor.draft.layers==0)
click(editor.cards.icon)
click(editor.ringToggle)
click(editor.ringToggle)
assert(editor.draft.view=="icon")
click(editor.cards.original)
local prior=mael.s.texture
local tint=assert(editor.fields[15].tint)
do
	local blend=assert(editor.fields[12].blend)
	local rendered
	local main=S.preview.graphics[1].main
	local originalBlend=main.SetBlendMode
	main.SetBlendMode=function(_,mode) rendered=mode end
	assert(ns.artworkBlend({additive=true},{blend="BLEND"})=="BLEND")
	assert(ns.artworkBlend({additive=true},nil)=="ADD")
	assert(ns.artworkBlend({additive=false},nil)=="BLEND")
	local step=blend.mode.step or blend.mode.scripts.OnClick
	step(blend.mode);step(blend.mode)
	assert(rendered=="ADD" and mael.s.blendMode=="AUTO")
	assert(editor.draft.graphics.blendMode=="ADD")
	local saved=assert(S.Import(assert(S.Export(editor.draft))))
	assert(saved.graphics.blendMode=="ADD")
	saved.graphics.blendMode="INVALID"
	assert(not S.Valid(saved))
	saved.graphics.blendMode=nil
	assert(S.Valid(saved) and S.GraphicsDraft(saved).s.blendMode=="AUTO")
	for _,mode in ipairs({"MOD","ALPHAKEY","DISABLE","AUTO"}) do
		step(blend.mode)
		assert(editor.draft.graphics.blendMode==mode)
		if mode~="AUTO" then assert(rendered==mode) end
		assert(S.Import(assert(S.Export(editor.draft))).graphics.blendMode==mode)
	end
	main.SetBlendMode=function(_,mode) if mode=="MOD" then error("unsupported") end rendered=mode end
	ns.setArtBlend(main,"MOD")
	assert(rendered=="BLEND")
	local fx=blend.effect.step or blend.effect.scripts.OnClick
	for _,value in ipairs({"GLOW","SHADOW","NEON","NONE"}) do
		fx(blend.effect)
		local art=assert(S.Import(assert(S.Export(editor.draft)))).graphics
		assert(art.artEffect==value and mael.s.artEffect=="NONE")
		local layers=assert(main.artLayers)
		assert(#layers==3 and layers[1]:IsShown()==(value~="NONE"))
		assert(layers[3]:IsShown()==(value=="GLOW" or value=="NEON"))
	end
	saved.graphics.artEffect="invalid"
	assert(not S.Valid(saved))
	assert(rendered==ns.artworkBlend(mael.s,ns.TEXTURES[prior]))
	main.SetBlendMode=originalBlend
end
assert(not mael.s.recolor and not tint.get().recolor)
local tex={
	SetDesaturated=function(self,v) self.gray=v end,
	SetVertexColor=function(self,...) self.rgba={...} end,
}
ns.artworkColor(tex,mael.s,.5)
assert(not tex.gray and tex.rgba[1]==1 and tex.rgba[4]==.5)
click(tint.presets.red)
assert(editor.draft.graphics.recolor and not mael.s.recolor)
assert(S.preview.drawAlert.s.recolor)
ns.artworkColor(tex,S.preview.drawAlert.s,.8)
assert(tex.gray and tex.rgba[2]==S.Palette.red[2] and tex.rgba[4]==.8)
click(tint.custom)
picker.swatchFunc()
assert(editor.draft.graphics.color[2]==.2)
local exportedColor=assert(S.Import(assert(S.Export(editor.draft))))
assert(exportedColor.graphics.recolor and exportedColor.graphics.color[2]==.2)
assert(S.GraphicsDraft(exportedColor).s.recolor)
assert(S.GraphicsDraft(exportedColor).s.color[2]==.2)
exportedColor.graphics.recolor="bad"
assert(not S.Valid(exportedColor))
exportedColor.graphics.recolor=nil
assert(S.Valid(exportedColor))
picker.cancelFunc()
assert(editor.draft.graphics.color[2]==S.Palette.red[2])
click(tint.none)
assert(not editor.draft.graphics.recolor and not S.preview.drawAlert.s.recolor)
editor.fields[11].action()
click(editor.graphics)
local advance=view.artBlend.mode.step or view.artBlend.mode.scripts.OnClick
advance(view.artBlend.mode);advance(view.artBlend.mode)
assert(view.graphicTarget.s.blendMode=="ADD" and mael.s.blendMode=="AUTO")
click(view.artTint.presets.purple)
assert(view.graphicTarget.s.recolor and not mael.s.recolor)
click(view.artTint.none)
assert(not view.graphicTarget.s.recolor)
assert(view.graphicTarget and view.graphicTarget.s~=mael.s)
local thumb
for _,t in ipairs(view.pictureThumbs) do if t.key and t.key~=prior then thumb=t;break end end
assert(thumb)
local key=thumb.key
click(thumb)
assert(view.graphicTarget.s.texture==key and mael.s.texture==prior)
click(editor.art.layout)
do
	click(view.presets.sides)
	local p=S.preview.placement
	click(p.single)
	dragPicture(p.boxes[1],27,-16)
	p.boxes[1].scripts.OnMouseWheel(p.boxes[1],1)
	local s=view.graphicTarget.s
	local before=s.copyOffsets["1"].size
	dragPicture(p.boxes[1].grip,8,-8)
	assert(s.copyOffsets["1"].size>before)
	local offsets=assert(s.copyOffsets)
	assert(offsets["1"].x==27 and offsets["1"].y==-16 and offsets["1"].size>s.size and not offsets["2"])
	assert(not mael.s.copyOffsets and not (editor.draft.graphics and editor.draft.graphics.copyOffsets))
	click(editor.art.apply)
	local saved=assert(S.Import(assert(S.Export(editor.draft))))
	assert(saved.graphics.copyOffsets["1"].x==27)
	saved.graphics.copyOffsets["1"].size=-1
	assert(not S.Valid(saved))
	click(editor.graphics)
	click(editor.art.layout)
	click(view.resetCopies)
	assert(not next(view.graphicTarget.s.copyOffsets))
	click(editor.art.cancel)
	assert(editor.draft.graphics.copyOffsets["1"].x==27)
	click(editor.graphics)
	click(editor.art.layout)
end
click(view.layoutButton)
local layout=view.graphicTarget.s.layout
click(editor.art.apply)
assert(editor.draft.graphics.blendMode=="ADD")
assert(not view.graphicTarget and editor.draft.graphics.texture==key and editor.draft.graphics.layout==layout)
assert(S.Valid(editor.draft))
assert(S.Import(assert(S.Export(editor.draft))).graphics.texture==key)
click(editor.graphics)
click(editor.art.cancel)
assert(editor.draft.graphics.texture==key)
editor.fields[11].action()
assert(editor.draft.size==mael.s.size and editor.draft.view=="original")
local settings=mael.s
local oldParts=settings.perStack
settings.perStack=true
assert(S.Evaluate(a,{math.ceil(threshold/2)}))
settings.perStack=oldParts
S.Preview(nil)
-- Normal settings remain authoritative, including settings without editor fields.
click(editor.revert)
if editor.dirty then click(editor.revert) end
if ns.setEditClass then ns.setEditClass(nil) end
local seen,total={},0
local function checkNormal()
	for _,alert in ipairs(ns.alerts) do
		if not seen[alert.key] then
			seen[alert.key]=true
			total=total+1
			local a=S.Extend(alert,alert.def.class or S.Owner())
			assert(S.Valid(a) and S.NativeCount(a)==#a.rules,alert.key)
			local warning,bad=S.Warning(a)
			assert(not bad,alert.key.." "..warning)
			assert(S.Original(a)==alert and a.enabled==not not alert.s.enabled)
		end
	end
end
checkNormal()
if ns.setEditClass then
	for class in pairs(ns.CLASS_SPECS) do ns.setEditClass(class);checkNormal() end
	ns.setEditClass(nil)
end
local original=assert(ns.alerts.maelstrom or ns.alerts[1])
local before=S.Copy(original.s)
local draft=S.Extend(original,S.Owner())
draft.enabled=true
local editor=S.Open(draft)
assert(editor.draft.classic==original.key)
click(editor.save)
local idx=assert(S.Linked(original,S.Owner()))
click(editor.mode)
assert(not editor:IsShown() and not view.backToAlert:IsShown())
assert(view.chosen({studio=idx}) and not S.preview:IsShown())
local oldSize=original.s.size
original.s.size=oldSize+1
click(view.studio)
assert(editor.draft.size==oldSize+1 and S.NativeCount(editor.draft))
click(editor.mode)
original.s.size=oldSize
click(view.studio)
assert(editor.draft.size==oldSize)
assert(editor:IsShown() and editor.index==idx and not editor.simple)
assert(S.Data()[idx].native and not S.Replaced(original) and S.Allowed(original))
assert(ns.alertEnabled(original))
local function equal(a,b)
	if type(a)~="table" then return a==b end
	for k,v in pairs(a) do if not equal(v,b[k]) then return false end end
	for k in pairs(b) do if a[k]==nil then return false end end
	return true
end
assert(equal(before,original.s))
assert(S.Toggle(idx) and not ns.alertEnabled(original))
assert(S.Toggle(idx) and ns.alertEnabled(original))
local filter=S.Copy(S.Data()[idx])
filter.rules[#filter.rules+1]=S.Trigger("health")
filter.rules[#filter.rules].value=95
assert(S.NativeCount(filter)==#filter.rules-1)
assert(S.Commit(idx,filter))
assert(not S.Allowed(original))
filter.rules[#filter.rules].value=5
assert(S.Commit(idx,filter))
assert(S.Allowed(original))
assert(P.Import(P.Export()))
assert(S.Data()[idx].native and not S.Replaced(ns.alerts[original.key]))
local linked=ns.alerts[original.key]
local editor=S.Open(nil,idx)
assert(editor.index==idx and editor.draft.classic==linked.key)
click(editor.save)
assert(S.Data()[idx].native and ns.alertEnabled(linked))
assert(S.Commit(idx,nil) and not S.Linked(linked,S.Owner()))
assert(ns.alertEnabled(linked)==linked.s.enabled)
assert(ns.commands.advanced==ns.commands.erweitert)
-- The Maelstrom shortcut must build the same five-step arc in either editor.
do
	if ns.setEditClass then ns.setEditClass("SHAMAN") end
	local m=assert(ns.alerts.maelstrom)
	ns.SelectAlert(m,"look")
	local preset=assert(view.stackIcons)
	assert(preset:IsShown())
	local s=m.s
	s.x,s.y,s.threshold,s.perStack=11,-12,3,false
	local saved=S.Copy(s)
	local linked=S.Extend(m,"SHAMAN")
	local g=S.GraphicsDraft(linked).s
	g.x=77
	S.ApplyGraphics(linked,g)
	linked.rules[#linked.rules+1]=S.Trigger("combat")
	s.threshold=4
	local updated=S.EditCopy(linked)
	assert(updated.rules[1].value==4 and linked.rules[1].value==3)
	assert(updated.x==77 and updated.graphics and updated.rules[#updated.rules].kind=="combat")
	assert(S.NativeCount(updated)==updated.native)
	s.threshold=3
	local schedule=ns.scheduleBuild
	ns.scheduleBuild=function(owner) assert(owner==m) end
	click(preset)
	click(view.effects)
	local row=assert(view.tabFrames.effects.editor.stackRow)
	local function advance(b) (b.step or b.scripts.OnClick)(b) end
	assert(row:IsShown())
	local function checkArc(order,expected)
		assert(s.stackOrder==order)
		local places=ns.computeSpots(s)
		ns.planStacks(s,places,1)
		for count=1,5 do
			ns.applyPreview(m,count)
			for i,spot in ipairs(places) do
				local rank=tonumber(expected:sub(6-i,6-i))
				assert(rank==spot.rank)
				assert(m.preview.graphics[i].main:IsShown()==(rank<=count))
			end
		end
	end
	advance(row.order);checkArc("forward","12345")
	advance(row.order);checkArc("reverse","54321")
	advance(row.order);checkArc("inward","13542")
	advance(row.finish)
	assert(s.stackFinish=="glow")
	for _,count in ipairs({4,5,4}) do
		ns.applyPreview(m,count)
		local glow=m.preview.graphics[3].main.stackGlow
		assert((glow and glow:IsShown() or false)==(count==5))
	end
	advance(row.finish)
	assert(s.stackFinish=="pulse" and m.preview.graphics[3].main.stackPulse)
	advance(row.order);checkArc("outward","42135")
	assert(not m.preview.graphics[3].main.stackPulse and m.preview.graphics[1].main.stackPulse)
	advance(row.finish);advance(row.order)
	assert(s.stackFinish=="off" and not m.preview.graphics[1].main.stackPulse)
	checkArc("original","54321")
	local keep=S.Copy(s)
	s.display,s.texture,s.layout,s.stackOrder,s.stackFinish="texture","parts_stormwing","center","inward","glow"
	s.perStack=false
	for _,count in ipairs({1,4,5,4}) do
		ns.applyPreview(m,count)
		local graphic=m.preview.graphics[1]
		assert(graphic.main:IsShown()==(count==5))
		assert((graphic.main.stackGlow and graphic.main.stackGlow:IsShown() or false)==(count==5))
		local visible=graphic.main:IsShown() and 1 or 0
		for _,p in ipairs(graphic.pieces) do if p.main:IsShown() then visible=visible+1 end end
		assert(visible==count)
	end
	for k,v in pairs(keep) do s[k]=v end
	ns.applyPreview(m)
	for _,p in ipairs(m.preview.graphics[1].pieces) do assert(not p.main:IsShown()) end
	ns.scheduleBuild=schedule
	assert(s.x==11 and s.y==-12 and equal(s.color,saved.color) and s.sound==saved.sound)
	assert(s.display=="icon" and s.perStack and s.threshold==5 and s.count==5)
	assert(s.layout=="top" and s.size==36 and s.distance==140 and s.spread==20)
	local spots=ns.computeSpots(s)
	assert(#spots==5)
	for i=1,5 do assert(ns.studioGraphics.threshold(s,i,5)==i) end
	for _,count in ipairs({0,1,2,3,4,5,4,0}) do
		ns.applyPreview(m,count)
		for i=1,5 do assert(m.preview.graphics[i].main:IsShown()==(i<=count)) end
	end
	for k in pairs(s) do s[k]=nil end
	for k,v in pairs(saved) do s[k]=v end
	click(view.tabs[1])
	local studio=S.Open(S.Extend(m,"SHAMAN"))
	studio.switch(3)
	click(studio.graphics)
	assert(preset:IsShown())
	click(preset);click(studio.art.effects)
	local inline=view.tabFrames.effects.editor
	click(inline.graphics)
	click(view.previousPicture)
	assert(view.graphicTarget.stackRule.value==3 and view.graphicTarget.s.x==11)
	click(view.arcs);click(view.tabFrames.look.picker.cells[2])
	assert(view.graphicTarget.s.texture:match("^aura_2_"))
	click(studio.art.cancel)
	assert(not inline:IsShown() and equal(s,saved))
	assert(studio.draft.rules[1].value==3 and not studio.draft.graphics)
	click(studio.graphics)
	click(preset);click(studio.art.effects)
	assert(view.tabFrames.effects.editor.target==view.graphicTarget)
	advance(row.order);advance(row.order);advance(row.order);advance(row.finish)
	click(studio.art.apply)
	local a=assert(S.Import(assert(S.Export(studio.draft))))
	assert(a.graphics.stackOrder=="inward" and a.graphics.stackFinish=="glow")
	a.graphics.stackOrder="invalid";assert(not S.Valid(a));a.graphics.stackOrder="inward"
	assert(a.rules[1].value==5 and a.graphics.perStack and a.view=="icon")
	assert(equal(s,saved))
	for count=1,5 do
		assert(S.Preview(a,{count}))
		for i,rank in ipairs({2,4,5,3,1}) do
			local t=S.preview.graphics[i].main
			assert(t:IsShown()==(rank<=count))
			assert((t.stackGlow and t.stackGlow:IsShown() or false)==(rank==5 and count==5))
		end
	end
	local g=S.GraphicsDraft(a).s
	g.display,g.layout,g.texture,g.stackFinish,g.flip="texture","center","parts_stormwing","pulse",false
	g.perStack=false
	S.ApplyGraphics(a,g)
	for _,count in ipairs({1,4,5,4}) do
		assert(S.Preview(a,{count}))
		local middle=S.preview.graphics[1].main
		assert(middle:IsShown()==(count==5) and (not not middle.stackPulse)==(count==5))
	end
	local totalParts=0
	for key,t in pairs(ns.TEXTURES) do
		if t.parts then
			totalParts=totalParts+1
			assert(#ns.partCenters[key]==2*t.parts,key)
			g.texture,g.threshold=key,t.parts
			for order in pairs(ns.stackOrders) do
				g.stackOrder=order
				for _,angle in ipairs({0,90,180,270}) do
					g.angle=angle
					for _,flip in ipairs({true,false}) do
						g.flip=flip
						local spots=ns.computeSpots(g)
						ns.planStacks(g,spots,t.parts)
						local seen={}
						for j=1,t.parts do
							local need=ns.studioGraphics.threshold(g,1,1,spots[1],j,t.parts)
							assert(need>=1 and need<=t.parts and not seen[need])
							seen[need]=true
							assert((spots[1].finalPart==j)==(need==t.parts))
							if order=="original" then assert(need==j) end
						end
					end
				end
			end
		end
	end
	assert(totalParts>=34)
	g.texture,g.angle,g.flip,g.stackOrder="parts_column",0,false,"forward"
	local column=ns.computeSpots(g)
	ns.planStacks(g,column,5)
	assert(ns.stackVertical(ns.stackPoints(g,column[1])) and column[1].partRanks[5]==1)
	g.angle=90
	assert(not ns.stackVertical(ns.stackPoints(g,column[1])))
	g.texture,g.angle,g.flip="parts_row",0,true
	ns.planStacks(g,column,5)
	assert(column[1].partRanks[2]==1 and column[1].partRanks[1]==5)
	local vertical={{x=0,y=-60},{x=0,y=-20},{x=0,y=20},{x=0,y=60}}
	g.perStack,g.stackOrder=true,"forward"
	ns.planStacks(g,vertical,1)
	assert(ns.stackVertical(vertical) and vertical[4].rank==1 and vertical[1].rank==4)
	g.stackOrder="outward";ns.planStacks(g,vertical,1)
	assert(vertical[3].rank==1 and vertical[2].rank==2 and vertical[4].rank==3 and vertical[1].rank==4)
	io.write("Stack order checks passed for ",totalParts," multipart pictures\n")
end
io.write("Normal / Advanced checks passed for ",total," alerts\n")
