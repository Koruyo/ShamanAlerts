-- Run from the addon root, using synthetic profiles only.
local ns,frames=dofile("tests/setup.lua")
local P,S=ns.Proc,ns.Studio
C_Timer={After=function(_,fn) fn() end}
local function click(b,key) b.scripts.OnClick(b,key or "LeftButton") end
local m=assert(ns.alerts.maelstrom)
local initial=ns.Profiles.Export()
-- A preset saved by an older release has no in-memory return point.
do
 local a={def=m.def,key=m.key,s=S.Copy(m.s),stackRule={value=3}}
 a.s.threshold,a.s.size,a.s.x=3,93,37
 a.s.proc={mode=3,edge=2,start=2}
 assert(P.stackIcons(a) and P.stackMode(a))
 local reloaded={def=m.def,key=m.key,s=S.Copy(a.s),stackRule={value=5}}
 assert(not P.previousPicture(reloaded) and P.stackMode(reloaded))
 assert(P.picture(reloaded,m.def.defaults.texture))
 assert(reloaded.s.layout==m.def.defaults.layout and reloaded.s.count==1)
 assert(reloaded.stackRule.value==5 and reloaded.s.proc.edge==2)
 assert(P.restorePicture(reloaded) and P.stackMode(reloaded))
 assert(P.restorePicture(a) and a.s.x==37 and a.s.size==93 and a.stackRule.value==3)
 assert(a.s.proc.mode==3 and a.s.proc.start==2 and a.s.proc.edge==2)
 assert(ns.Profiles.Export()==initial)
end
local gallery=assert(P.welcome(true))
assert(#gallery.all>=39)
for i=1,gallery.pages do
 gallery.page=i
 gallery.paint()
 for _,r in ipairs(gallery.rows) do
  if r.a then
   for col,b in ipairs(r) do
    assert(#b.list>0 or col==6)
    local preset=ns.TEXTURES[b.list[b.index]]
    if preset and preset.parts then
     assert(b.partsLabel:IsShown() and b.partsLabel:GetText()==preset.parts.."×")
    else assert(not b.partsLabel:IsShown()) end
    for _,key in ipairs(b.list) do assert(key=="icon" or ns.TEXTURES[key]) end
   end
  end
 end
end
gallery.page=1;gallery.paint()
click(gallery.rows[1][1])
click(P.arcPicker.hues[2]);click(P.arcPicker.cells[10])
assert(gallery.pending[gallery.rows[1].a.key]=="aura_10_2")
local first=gallery.rows[1].a.key
local last=gallery.all[#gallery.all].key
gallery.pending[last]="icon"
gallery.paint()
click(gallery.reviewButton)
assert(gallery.review and gallery.pages==1 and not gallery.rows[3].a)
click(gallery.rows[1].remove)
assert(not gallery.pending[first] and gallery.pending[last] and gallery.rows[1].a.key==last)
click(gallery.rows[1].remove)
assert(not next(gallery.pending) and not gallery.review and gallery.pages>1)
click(gallery.cancel)
assert(initial==ns.Profiles.Export())
assert(not P.welcome())
P.welcome(true)
local save=S.Copy(m.s)
gallery.pending.maelstrom="aura_1_1"
click(gallery.apply)
assert(m.s.layout=="center" and m.s.size==340 and m.s.texture=="aura_1_1")
assert(m.s.sound==save.sound and m.s.enabled==save.enabled)
P.select(m.s,"icon")
assert(m.s.display=="icon" and m.s.size==save.size)
P.select(m.s,"aura_2_1")
assert(m.s.display=="texture" and m.s.size==340 and m.s.layout=="center")
P.select(m.s,save.texture)
assert(m.s.layout==save.layout and m.s.size==save.size and m.s.distance==save.distance)
local count=0
for k,t in pairs(ns.TEXTURES) do
 if k:match("^line_") or k:match("^aura_") then
  local path=t.path:match("(Media.*)"):gsub("\\","/")
  local h=assert(io.open(path,"rb"))
  assert(h:read(8)=="\137PNG\r\n\26\n")
  h:close()
  count=count+1
 end
end
assert(count==304)
local cfg={number=1,mode=4,ghost=1,last=4,edge=3,side=190,timer=1,nx=40,ny=-34}
m.s.proc=cfg
m.s.stackOrder="outward"
m.s.stackFinish="glow"
assert(not P.valid({edge=-1}) and not P.valid({start=99}) and not P.valid({a={}}))
local exp=ns.Profiles.Export()
assert(ns.Profiles.Import(exp))
m=ns.alerts.maelstrom
assert(m.s.proc and m.s.proc.side==190 and m.s.stackOrder=="outward" and m.s.stackFinish=="glow")
local adv=S.FromAlert(m)
local g=S.GraphicsDraft(adv)
S.ApplyGraphics(adv,g.s)
assert(adv.graphics.proc and adv.graphics.proc.nx==40)
local checked=assert(S.Import(S.Export(adv)))
assert(checked.graphics.proc.edge==3)
local host=CreateFrame("Frame",nil,UIParent)
local f=P.open(m,"display",function() end,host)
assert(#f.samples>0)
for i=1,6 do m.s.proc.mode=i;f.refresh() end
assert(not f.arcButton and not f.icons)
local picker=P.pickArc(host,m,m.s.texture,function(key) P.picture(m,key) end,host)
click(picker.cells[5])
assert(m.s.texture:match("^aura_5_"))
assert(not f.copyLook and f.page=="display")
assert(f==host.editor and not f.close:IsShown() and not picker:IsShown())
f:Hide()
for _,id in ipairs({"help","gear"}) do
 local separate=P.open(m,id)
 assert(separate~=f and not separate.graphics:IsShown())
 click(separate.close)
end
ns.state.class="SHAMAN"
local create, combat, registered, alpha = CreateFrame,false,{},nil
function InCombatLockdown() return combat end
function UnitExists() return true end
C_Secrets={ShouldAurasBeSecret=function() return combat end}
function CreateFrame(kind,...)
 local w=create(kind,...)
 if kind=="Frame" then w.SetAlpha=function(self,v) self.testAlpha=v end end
 if kind=="AuraContainer" then
  w.AddAuraSlot=function(_,key,filter,opt)
   local b=create("Button")
   function b:SetApplicationBar(bar,opts)
    registered[key]=opts.maxApplications
   end
   function b:SetDurationText(t) registered.timer=true end
   function b:SetApplicationCount(t) registered.number=true end
   opt.initializeFrame(b)
   return b
  end
  w.SetAlpha=function(self,v) self.testAlpha=v;alpha=v end
 end
 return w
end
ns.state.containerOK=nil
assert(ns.flushBuild(m,true))
assert(not m.initError,m.initError)
assert(registered.phase1==5 and registered.finish==5 and registered.number and registered.timer and registered.edge4==5)
local a=S.New("Test",408505)
a.rules[1].kind,a.rules[1].value="stacks",5
local proxy=assert(P.backup(a))
assert(proxy.current.stackWrap.testAlpha==0)
combat=true
P.backupVisible(proxy,true)
assert(proxy.current.stackWrap.testAlpha==0.5)
ns.reachBand=function() return 1 end
P.backupVisible(proxy,true)
assert(proxy.current.stackWrap.testAlpha==1)
P.backupVisible(proxy,false)
assert(proxy.current.stackWrap.testAlpha==0)
assert(not P.backup(a))
combat=false
ns.procRelease(proxy)
do
 local colors
 for _,item in ipairs(S.Templates("SHAMAN")) do
  if #item.effects==3 and item.rules[1].id==408505 then colors=item end
 end
 assert(colors and colors.rules[1].value==3)
 colors.enabled=true
 local originalSpec,originalPaint,originalAuras=ns.currentSpec,S.PaintStackIcon,C_UnitAuras
 local painted,reads={},0
 ns.currentSpec=function() return "enhancement" end
 C_UnitAuras={GetAuraDataByIndex=function(_,i)
  reads=reads+1
  if i==1 then return {spellId=408505,applications=4} end
 end}
 S.PaintStackIcon=function(parent,alert,step)
  local n=step.values[1].stacks
  local icon=originalPaint(parent,alert,step)
  assert(icon.text:GetText()==n.." / 5")
  painted[n]=alert.effects[step.idx] and alert.effects[step.idx].color or "base"
  return icon
 end
 local index=#S.Data()+1
 assert(S.Commit(index,colors))
 local state=assert(S.state[index])
 assert(state.backup and state.backup.stackIcon and not state.backup.current.countOnly)
 assert(registered.stackColors==5 and not painted[1] and not painted[2])
 assert(painted[3]=="gold" and painted[4]=="orange" and painted[5]=="green")
 S.Tick()
 assert(state.pass and state.effect==2 and state.backup.current.backupAlpha==0)
 combat=true
 local before=reads
 S.Tick()
 assert(reads==before and state.pass==nil and state.backup.current.backupAlpha==1)
 combat=false
 S.Tick()
 assert(state.pass and state.effect==2 and state.backup.current.backupAlpha==0)
 colors.rules[1].value=1
 colors.effects[2].color="purple"
 assert(S.Commit(index,colors))
 assert(painted[1]=="base" and painted[2]=="base" and painted[4]=="purple")
 assert(S.Commit(index,nil))
 ns.currentSpec,S.PaintStackIcon,C_UnitAuras=originalSpec,originalPaint,originalAuras
end
a.rules[2]=S.Trigger("mana",0)
assert(not P.backup(a))
AnchorUtil={FlowLayoutAxis={Horizontal=1}}
local buff=S.New("Crusader",20007)
local backup=assert(P.backup(buff))
assert(backup.current.visual and not backup.current.visual:IsShown())
P.backupVisible(backup,true)
assert(backup.current.visual:IsShown())
do
 local v=backup.current.visual
 local set=v.SetShown
 v.SetShown=function() error("temporarily unavailable") end
 P.backupVisible(backup,false)
 assert(backup.current.backupAlpha==nil)
 v.SetShown=set
 P.backupVisible(backup,false)
 assert(not v:IsShown() and backup.current.backupAlpha==0)
end
ns.procRelease(backup)
local active=ns.alerts.clearcast
active.s.enabled=true
active.s.proc={edge=3,tx=17,ty=-5,timeSize=20,timer=1}
active.s.timer=true
assert(ns.flushBuild(active,true))
assert(not active.initError,active.initError)
assert(active.current.screenEdge)
local parent=create("Frame")
for i=1,5 do
 assert(P.phase(parent,m,i,1,cfg,0,0,6))
end
local full=parent.procStep
assert(P.phase(parent,m,5,1,cfg,0,0,5) and parent.procStep==full)
assert(not P.phase(parent,m,nil,1,cfg) and not full:IsShown())
local storm=ns.alerts.stormstrike
local fx=create("Frame")
storm.current={resetFX=fx,frames={fx}}
ns.internals.readySpell=function() return 17364 end
C_Spell={GetSpellCooldown=function() return {startTime=100,duration=8} end}
P.storm(storm,false,101)
local cooldown=C_Spell.GetSpellCooldown
C_Spell.GetSpellCooldown=function() error("unavailable") end
P.storm(storm,false,102)
P.storm(storm,true,103)
assert(not fx:IsShown(),"unreadable cooldown must cancel reset prediction")
C_Spell.GetSpellCooldown=cooldown
P.storm(storm,false,101)
P.storm(storm,true,103)
assert(fx:IsShown())
P.storm(storm,true,105)
assert(not fx:IsShown())
P.storm(storm,false,106)
P.storm(storm,true,108)
assert(not fx:IsShown())
GetInventoryItemID=function(_,slot) if slot==13 then return 99 end end
C_Item={GetItemSpell=function() return "Test",100 end,GetItemNameByID=function() return "Test" end}
assert(P.items()[1].id==100)
assert(P.enchants()[1].id==20007)
local before=ns.Profiles.Export()
local all=P.welcome(true)
for _,entry in ipairs(all.all) do all.pending[entry.key]=P.choices(entry,1)[1] end
click(all.apply)
for _,entry in ipairs(all.all) do assert(ns.db.alerts[entry.key].texture:match("^aura_")) end
assert(ns.Profiles.Import(ns.Profiles.Export()))
assert(ns.Profiles.Import(before))
io.write("Proc tools OK · ",count," textures · ",#gallery.all," alerts\n")
