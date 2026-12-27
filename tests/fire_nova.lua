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
ns.Totems.IsActive=function() return active end
ns.fireTotemAffordable=function() return afford end
ns.currentSpec=function() return "enhancement" end
ns.db.fireTotemUsed=true
nova.known=true
s.enabled,s.combatOnly,s.totemHint,s.needFireTotem=true,true,true,true
s.needEnemies,s.minEnemies,s.bossEnemies=false,2,3
s.needRange,s.minMana=false,0
nova.current={hints={}}
local function check(a)
 tick=tick+1;ns.state.targetBoss=nil
 return ns.conditionMet(a)
end
s.novaOnBoss=false
assert(not check(nova),"three enemies required")
s.novaOnBoss=true
assert(check(nova),"single boss without fire totem")
active=true
assert(check(nova),"single boss with fire totem")
s.bossEnemies,s.needEnemies,s.minEnemies=0,true,4
assert(check(nova),"general four-enemy filter on boss")
boss=false
assert(not check(nova),"normal targets still require four enemies")
boss=true;active=false;ns.db.fireTotemUsed=nil
assert(check(nova),"explicit boss hint before first totem")
assert(check(fire),"separate fire totem reminder")
afford=false
assert(not check(fire) and not check(nova),"insufficient mana")
afford=true;combat=false
assert(not check(nova),"out of combat")
combat=true;alive=false
assert(not check(nova),"dead boss")
alive=true;nova.current.hints=nil
assert(not check(nova),"Fire Nova requires a totem")
active=true
assert(check(nova),"totem active")
s.novaOnBoss=false
assert(not check(nova),"disabled override")
io.write("Fire Nova boss checks passed\n")
