-- Run from the addon root. Synthetic profiles and client-owned combat values.
local ns=dofile("tests/setup.lua")
local S,P=ns.Studio,ns.Proc
local hidden,combat,restricted,exists={},false,false,true
local health,mana,enemy,totem=90,80,1,true
local aura,usedFilter,buttonID,castBlock
local masks,notifications={},0
function issecretvalue(v) return v==hidden end
function InCombatLockdown() return combat end
function UnitAffectingCombat() return combat end
function UnitExists(u) return u=="player" or exists end
function UnitCanAttack() return true end
function IsPlayerSpell() return true end
function UnitHealth() return health end
function UnitPower() return mana end
function UnitHealthMax() return 100 end
function UnitPowerMax() return 100 end
function UnitCastingInfo() return hidden,nil,nil,99000,101000,nil,nil,castBlock,123 end
function GetInventoryItemID(_,slot) if slot==13 then return 12345 end end
function GetInventoryItemCooldown() return 0,0,1 end
function GetActionInfo(slot) if slot==60+1 then return "spell",buttonID end end
function GetActionCooldown() return 0,0,1 end
function IsActionInRange() return 1 end
function IsUsableAction() return true end
function PlaySoundFile() notifications=notifications+1 end
C_Secrets={ShouldAurasBeSecret=function() return restricted end}
C_Spell={GetSpellCooldown=function() return {isActive=hidden,isOnGCD=hidden,startTime=hidden,duration=hidden} end,
 IsSpellUsable=function() return hidden end, IsSpellInRange=function() return hidden end,
 GetSpellTexture=function() return 123 end}
C_Item={IsEquippedItem=function() return true end,GetItemCooldown=function() return hidden,hidden,1 end}
local reads=0
C_UnitAuras={GetAuraDataByIndex=function(_,i,filter)
 reads=reads+1
 usedFilter=filter
 if i==1 and aura then return {spellId=aura,applications=5} end
end}
AnchorUtil={FlowLayoutAxis={Horizontal=1}}
local create=CreateFrame
function CreateFrame(kind,...)
 local f=create(kind,...)
 if kind=="AuraContainer" then
  function f:AddAuraSlot(_,_,opt)
   local b=create("Button")
   opt.initializeFrame(b)
   return b
  end
 elseif kind=="Frame" then
  function f:SetAlpha(v) if v==hidden then masks[#masks+1]=self end end
 end
 return f
end
ns.currentSpec=function() return "enhancement" end
ns.studioEnemies=function() return enemy end
GetTotemDuration=function() error("unavailable") end
GetTotemInfo=function() return totem,"Fire",hidden,hidden end
assert(ns.Totems.IsActive(1))
totem=false
assert(ns.Totems.IsActive(1)==false)
totem=true
ns.reachBand=function() return 1 end
ns.state.containerOK=nil
local total=0
local function templates(class)
 if ns.setEditClass then ns.setEditClass(class) end
 local byKey={}
 for _,a in ipairs(S.Templates(class)) do
  local r=a.rules[1]
  if a.visual then byKey[a.visual]=a end
  if r.kind=="buff" or r.kind=="debuff" or r.kind=="stacks" then
   local proxy=assert(P.backup(a),a.name)
   assert(proxy.def.unit==r.unit and not proxy.current.countOnly)
   if r.op=="=" then assert(proxy.def.kind=="missing") end
   local source=S.Original(a)
   if source then
    assert(proxy.def.filter==source.def.filter,a.name)
    if source.def.anyAura then assert(proxy.def.anyAura) end
    for id in pairs(source.s.spellIDs) do assert(proxy.s.spellIDs[id]) end
   end
   ns.procRelease(proxy)
   total=total+1
  end
 end
 return byKey
end
if ns.CLASS_SPECS then for class in pairs(ns.CLASS_SPECS) do if class~="SHAMAN" then templates(class) end end end
local shaman=templates("SHAMAN")
ns.state.class="SHAMAN"
local all=S.Templates("SHAMAN")
local original=ns.Profiles.Export()
local function save(a)
 combat=false
 a.enabled=true
 assert(S.Commit(1,a))
 combat=true
 S.Tick()
 return assert(S.state[1])
end
local flurry=shaman.flurry
aura=16280
local build=ns.procBuild
ns.procBuild=function() return false end
local st=save(flurry)
assert(st.retry and not st.backup)
ns.procBuild=build
combat=false
S.driver.scripts.OnEvent(S.driver,"PLAYER_ENTERING_WORLD")
assert(st.backup and not st.retry)
combat=true
S.Tick()
assert(st.pass and st.shown)
local before=reads
restricted=true
S.Tick()
assert(reads==before and not st.shown and st.backup.current.backupAlpha==1)
combat=false
S.Tick()
assert(st.backup.current.backupAlpha==0)
st=save(shaman.flameshock)
assert(st.backup.current.backupAlpha==1)
exists=false
local refresh=0
for _,container in ipairs(st.backup.current.containers) do container.UpdateAllAuras=function() refresh=refresh+1 end end
S.driver.scripts.OnEvent(S.driver,"PLAYER_TARGET_CHANGED")
assert(refresh>0 and st.backup.current.backupAlpha==0)
S.Tick()
assert(st.backup.current.backupAlpha==0)
exists=true
restricted=false
aura=188389
S.Tick()
assert(not st.pass and not st.shown)
aura=nil
S.Tick()
assert(st.pass and st.shown)
for _,a in ipairs({shaman.purge,shaman.sha_cleanse}) do
 aura=999999
 st=save(a)
 assert(st.pass and usedFilter:find("RAID_PLAYER_DISPELLABLE"))
 aura=nil
 S.Tick()
 assert(not st.pass)
end
restricted=true
st=save(all[2])
local v=assert(st.backup.current.variants[1])
assert(v.selected==0)
enemy=3
S.Tick()
assert(v.selected==1)
health=25
S.Tick()
assert(v.selected==2)
health=90
enemy=1
S.Tick()
assert(v.selected==0)
local spell=ns.readySpellOf(ns.alerts.firenova) or 1535
buttonID=spell
ns.Hotkeys.Invalidate()
st=save(all[4])
assert(st.pass,"single-target Fire Nova")
totem=false
S.Tick()
assert(not st.pass)
totem=true
local old=S.Copy(all[4])
old.rules={S.Trigger("ready",1535),S.Trigger("totem",1),S.Trigger("enemies",10),S.Trigger("mana"),S.Trigger("combat")}
old.rules[3].value,old.rules[4].op,old.rules[4].value=3,">",25
st=save(old)
assert(not st.pass and S.Data()[1].rules[3].value==3)
enemy=3
S.Tick()
assert(st.pass)
local ready=shaman.stormstrike
buttonID=ns.readySpellOf(ns.alerts.stormstrike) or ready.rules[1].id
ns.Hotkeys.Invalidate()
st=save(ready)
assert(st.pass)
buttonID=nil
S.Tick()
assert(st.pass==nil,"stale button")
castBlock=false
st=save(all[6])
assert(st.pass)
castBlock=true
S.Tick()
assert(not st.pass)
castBlock=hidden
S.Tick()
assert(st.pass==nil)
assert(save(all[7]).pass)
GetInventoryItemCooldown=nil
function GetActionInfo(slot) if slot==61 then return "item",12345 end end
ns.Hotkeys.Invalidate()
S.Tick()
assert(S.state[1].pass)
function GetActionCooldown() return 99,120,1 end
S.Tick()
assert(not S.state[1].pass)
Enum={LuaCurveType={Step=1}}
C_CurveUtil={CreateCurve=function() return {SetType=function() end,AddPoint=function() end} end}
function UnitHealthPercent() return hidden end
function UnitPowerPercent() return hidden end
function C_Spell.GetSpellCooldownDuration() return {EvaluateRemainingDuration=function() return hidden end} end
health=hidden
restricted=true
enemy=4
st=save(all[2])
local split=st.backup.current.variants[1]
assert(split.split and split.choices[1]:IsShown() and split.choices[2]:IsShown())
restricted=false
aura=408505
S.Tick()
assert(st.pass and not st.shown and st.backup.current.backupAlpha==1)
health=25
S.Tick()
assert(st.shown and st.effect==2 and st.backup.current.backupAlpha==0)
restricted=true
S.Tick()
assert(not split.split and split.selected==2)
local sent=notifications
health=hidden
local low=all[5]
low.sound=1
st=save(low)
assert(st.pass==nil and #masks>0 and masks[#masks]:IsShown())
local mask=masks[#masks]
health=90
S.Tick()
assert(not mask:IsShown() and notifications==sent)
local function hiddenCheck(kind,id)
 local a=S.New(kind,id)
 a.rules[1].kind=kind
 local count=#masks
 st=save(a)
 assert(st.pass==nil and #masks>count and masks[#masks]:IsShown())
end
mana=hidden
hiddenCheck("mana")
hiddenCheck("ready",123)
local pair=S.New("Ready with mana",123)
pair.rules={S.Trigger("ready",123),S.Trigger("mana")}
local count=#masks
st=save(pair)
assert(st.pass==nil and #masks==count+2 and notifications==sent)
combat=false
assert(S.Commit(1,nil))
assert(ns.Profiles.Export()==original)
io.write("Native fallback, rank, filter and restricted-value tests OK · ",total," aura templates\n")
