local ns=dofile("tests/setup.lua")
local T=ns.Totems
local now,raid,sub=100,false,1
local spells={[8075]="Earth",[8160]="Earth",[8071]="Stone",[8177]="Grounding",[2484]="Earthbind",
 [8143]="Tremor",[8512]="Wind",[5675]="Mana",[3599]="Searing",[1535]="Nova"}
local own={}
function GetTime() return now end
function UnitClass() return "Shaman","SHAMAN" end
function IsInRaid() return raid end
function UnitInRaid() return 1 end
function GetRaidRosterInfo(i) return nil,nil,i==2 and sub or 1 end
function GetNumGroupMembers() return 2 end
function UnitGUID(unit) return unit end
function GetTotemInfo(i) return own[i]~=nil,own[i],100,120,123 end
GetTotemDuration=nil
C_Spell=C_Spell or {}
C_Spell.GetSpellName=function(id) return spells[id] end
ns.state.class,ns.state.isShaman="SHAMAN",true
T.Init(ns.db)
T.settings.enabled=true
T.settings.cooldowns=false
T.SetUnlocked(false)
local f=T.observer
local function cast(unit,id) f.scripts.OnEvent(f,"UNIT_SPELLCAST_SUCCEEDED",unit,"",id) end
local function marked(i,expected)
 assert(T.slots[i].warning:IsShown()==expected and T.slots[i].tint:IsShown()==expected,"slot "..i)
end
assert(T.settings.markDuplicates)
own[2]="Earth IV"
T.Update()
cast("player",8075)
marked(2,false)
cast("party1",8071)
marked(2,false)
cast("party1",8160)
marked(2,true)
cast("party1",8143)
marked(2,false)
for _,id in ipairs({8177,2484,8143}) do
 local i=id==8177 and 4 or 2
 own[i]=spells[id]
 T.Update()
 cast("party1",id)
 marked(i,false)
end
own[1],own[2],own[3],own[4]="Searing","Earth","Mana","Wind"
T.settings.style="bars"
T.Apply()
for i,id in ipairs({3599,8075,5675,8512}) do cast("party1",id);marked(i,true) end
cast("party1",1535)
marked(1,true)
own[4]=nil
T.Update()
marked(4,false)
raid,sub=true,2
f.scripts.OnEvent(f,"GROUP_ROSTER_UPDATE")
cast("raid2",8075)
marked(2,false)
sub=1
function UnitIsUnit(a,b) return a=="raid2" and b=="party1" end
f.scripts.OnEvent(f,"GROUP_ROSTER_UPDATE")
cast("raid1",8075)
marked(2,false)
cast("party1",8075)
marked(2,true)
cast("raid2",8071)
marked(2,false)
cast("raid2",8075)
marked(2,true)
now=221
T.Update()
marked(2,false)
now=222
GetTotemDuration=function(i) if i==2 then return {} end end
GetTotemInfo=function() return true,"Earth",nil,nil,123 end
C_UnitAuras={GetPlayerAuraBySpellID=function(id) if id==8076 then return {sourceUnit="raid2"} end end}
T.Update()
marked(2,true)
local reads=0
C_UnitAuras.GetPlayerAuraBySpellID=function() reads=reads+1;return {sourceUnit="player"} end
for i=1,10 do now=now+.2; f.scripts.OnUpdate(f,.2) end
assert(reads==0 and not f:IsShown(),"no idle aura polling")
for i=1,20 do f.scripts.OnEvent(f,"UNIT_AURA","player") end
assert(f:IsShown())
now=now+.2
f.scripts.OnUpdate(f,.2)
marked(2,false)
assert(reads==5 and not f:IsShown(),"one scan per burst")
cast("raid2",8075)
marked(2,true)
now=now+31
f.scripts.OnUpdate(f,.6)
marked(2,false)
cast("raid2",8075)
T.settings.markDuplicates=false
T.Apply()
marked(2,false)
T.SetUnlocked(true)
marked(2,false)
T.settings.markDuplicates=true
T.Apply()
marked(2,true)
T.SetUnlocked(false)
-- An incomplete name cache must recover, with no spellbook event.
local missing=true
C_Spell.GetSpellName=function(id)
 if id==8835 and not missing then return "Grace" end
 return spells[id]
end
GetTotemDuration=function(i) if i==4 then return {} end end
GetTotemInfo=function() return true,"Grace III",nil,nil,123 end
T.Update()
cast("raid2",8835)
marked(4,false)
missing=false
now=now+6
f.scripts.OnUpdate(f,.1)
marked(4,true)
io.write("Duplicate totem checks passed\n")
