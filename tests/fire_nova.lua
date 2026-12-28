-- Fire Nova and its alternate totem artwork share the same enemy filters.
local ns=dofile("tests/setup.lua")
if ns.setEditClass then ns.setEditClass("SHAMAN") end
local nova=assert(ns.alerts.firenova)
local fire=assert(ns.alerts.sha_totemfire)
local s=nova.s
local boss,active,combat,near,alive,afford=true,false,true,true,true,true
local tick=100
function GetTime() return tick end
function UnitExists(u) return u=="target" or u=="nameplate1" end
function UnitCanAttack() return true end
function UnitIsDeadOrGhost(u) return u=="target" and not alive end
function UnitClassification() return boss and "worldboss" or "normal" end
function UnitLevel() return 60 end
function InCombatLockdown() return combat end
function UnitAffectingCombat() return combat end
C_Item={IsItemInRange=function() return near end}
do
 local old,reads=GetTotemDuration,0
 function GetTotemDuration(slot)
  reads=reads+1
  if slot==3 then error("unavailable") end
  if slot==2 or active then return {} end
 end
 ns.state.readyCache={}
 for i=1,5 do
  assert(ns.Totems.IsActive(1)==false)
  assert(ns.Totems.IsActive(2)==true)
  assert(ns.Totems.IsActive(3)==nil)
 end
 assert(reads==3)
 active=true
 ns.state.readyCache={}
 assert(ns.Totems.IsActive(1)==true and reads==4)
 ns.state.readyCache=nil
 active=false
 assert(ns.Totems.IsActive(1)==false and reads==5)
 GetTotemDuration=old
end
ns.Totems.IsActive=function() return active end
ns.fireTotemAffordable=function() return afford end
ns.currentSpec=function() return "enhancement" end
ns.db.fireTotemUsed=nil
nova.known,nova.readySpell=true,1535
s.enabled,s.combatOnly,s.totemHint,s.needFireTotem=true,true,true,true
s.needTarget,s.needRange,s.minMana,s.behind=true,false,0,""
s.needEnemies,s.bossEnemies,s.eleEnemies=false,0,0
local old={novaOnBoss=true,needEnemies=true,bossEnemies=3,eleEnemies=2}
ns.internals.upgradeSettings(nova.def,old)
assert(not old.needEnemies and old.bossEnemies==0 and old.eleEnemies==0 and old.novaOnBoss==nil)
local standard={simRevision=2,bossEnemies=3,eleEnemies=2}
ns.internals.upgradeSettings(nova.def,standard)
assert(standard.bossEnemies==0 and standard.eleEnemies==0)
standard.bossEnemies,standard.eleEnemies=3,2
ns.internals.upgradeSettings(nova.def,standard)
assert(standard.bossEnemies==3 and standard.eleEnemies==2)
local ready=false
s.needUsable=true
C_Spell=C_Spell or {}
C_Spell.IsSpellUsable=function(id)
 if id==1535 then return active and afford,not active or not afford end
 return false,false
end
ns.readSpellReady=function() return ready end
local visual,hint,lead=CreateFrame("Frame"),CreateFrame("Frame"),CreateFrame("Frame")
function lead:SetAlpha(value) self.opacity=value end
function visual:SetShown(value) self.visible=value end
function hint:SetShown(value) self.visible=value end
nova.current={containers={},frames={},hints={hint},visuals={visual},leads={lead}}
local function expect(totem,spell,why)
 tick=tick+1
 ns.state.targetBoss=nil
 ns.updateConditions()
 assert(not nova.runError,nova.runError)
 assert((not not hint.visible)==totem,why.." (totem)")
 assert((not not visual.visible)==spell,why.." (nova)")
 if totem then assert(lead.opacity==1 and not nova.cooling,why.." (opacity)") end
end
for _,enemy in ipairs({true,false}) do
 boss=enemy
 s.lead=1
 active=false;ready=false
 expect(true,false,"missing during cooldown")
 ready=nil
 expect(true,false,"unknown cooldown")
 ready=true
 expect(true,false,"ready but no totem")
 active=true
 expect(false,true,"ready with totem")
 afford=false
 expect(false,false,"not enough mana for Nova")
 afford=true
 s.lead=0;ready=false
 expect(false,false,"cooldown with totem")
 active=false;afford=false
 expect(false,false,"insufficient mana")
 afford=true;combat=false
 expect(false,false,"out of combat")
 combat=true;alive=false
 expect(false,false,"dead target")
 alive=true
 s.needEnemies,s.minEnemies=true,4
 expect(false,false,"user-selected enemy limit")
 s.needEnemies=false
end
nova.current.hints=nil
ready=true
expect(false,false,"separate totem mode")
assert(ns.conditionMet(fire),"separate reminder")
active=true
expect(false,true,"separate mode ready")
-- Exercise the actual frame builder, not just the synthetic visibility checks.
combat=false
ns.state.class,ns.state.isShaman="SHAMAN",true
s.totemHint=true
assert(ns.flushBuild(nova,true),nova.initError)
assert(nova.current.hints and nova.current.hints[1])
assert(loadfile("Debug.lua"))("ShamanAlerts",ns)
active=false;combat=true;ready=false
ns.updateConditions()
assert(not nova.runError,nova.runError)
assert(nova.current.hints[1]:IsShown() and not nova.current.visuals[1]:IsShown())
assert(ns.novaSnapshot():find("hint=1/",1,true))
active=true;ready=true
ns.updateConditions()
assert(not nova.current.hints[1]:IsShown() and nova.current.visuals[1]:IsShown())
assert(ns.novaSnapshot():find("nova=1/",1,true))
io.write("Fire Nova display checks passed\n")
