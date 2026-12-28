-- Run from the addon root. Simulate conflicting name and spell-ID answers.
local ns=dofile("tests/setup.lua")
local I=ns.internals
local known,byName,usable={},nil,false
local rangeID,cooldownID
function IsPlayerSpell(id) return known[id]==true end
C_Spell={
 GetSpellInfo=function(name) if byName then return {spellID=byName} end end,
 IsSpellUsable=function(id)
  if type(id)=="number" then return usable,false end
  return not usable,false
 end,
 IsSpellInRange=function(id) rangeID=id;return true end,
 GetSpellCooldown=function(id) cooldownID=id;return {isActive=false,isOnGCD=false} end,
}
local profile=ns.Profiles.Export()
local total,multi,strict=0,0,0
for _,def in ipairs(ns.ALERT_DEFS) do
 if def.kind=="ready" and not def.items then
  local s=ns.Studio.Copy(def.defaults)
  local a={def=def,s=s,key=def.key}
  local ids={}
  for id in pairs(s.spellIDs) do ids[#ids+1]=id end
  table.sort(ids)
  total=total+1
  if #ids>1 then multi=multi+1 end
  if def.strictUsable then strict=strict+1 end
  for _,id in ipairs(ids) do
   known,byName={[id]=true},ids[1]
   a.readySpell=nil
   assert(I.readySpell(a)==id,def.key.." wrong learned ID "..id)
   assert(I.spellInRange(a) and rangeID==id,def.key)
   assert(I.spellReady(a) and cooldownID==id,def.key)
   usable=true
   assert(I.spellUsable(a)==true,def.key.." missed usable ID")
   usable=false
   if def.strictUsable then
    assert(I.spellUsable(a)==false,def.key.." false positive")
    local read=C_Spell.IsSpellUsable
    C_Spell.IsSpellUsable=function() return nil,nil end
    assert(I.spellUsable(a)==nil,def.key.." unknown usability must stay unknown")
    C_Spell.IsSpellUsable=read
   end
   local _,_,preferred=ns.hotkeySpells(a)
   if not ns.inverted(a) then assert(preferred==id,def.key.." hotkey chose another rank") end
   assert(ns.Studio.FromAlert(a).rules[1].id==id,def.key.." editor chose another rank")
  end
 end
end
assert(ns.Profiles.Export()==profile,"reading spells changed a profile")
io.write(("Checked %d spells, %d multi-ID, %d strict\n"):format(total,multi,strict))
-- Fallback APIs, non-numeric order, user exclusions and stale cache.
local a={def={kind="ready",strictUsable=true,learnNames={"Test"},defaults={},rankOrder={300,200,100}},
 s={spellIDs={[300]=true,[200]=true,[100]=true},blockedIDs={}},key="test"}
local learned=IsPlayerSpell
IsPlayerSpell=nil
IsSpellKnown=nil
C_SpellBook={IsSpellKnown=learned}
known,byName={[300]=true,[200]=true,[100]=true},300
assert(I.readySpell(a)==100)
assert(ns.removeSpellID(a,100))
assert(I.readySpell(a)==200)
C_Spell.GetSpellSubtext=function(id) return id==300 and "Rang 10" or "Rang 9" end
a.readySpell=nil
assert(I.readySpell(a)==300)
C_Spell.GetSpellSubtext=nil
C_Spell.IsSpellUsable=function(id) return type(id)=="string",true end
assert(I.spellUsable(a)==false)
C_Spell.IsSpellUsable=function(id) if type(id)=="string" then return true,false end end
assert(I.spellUsable(a)==true)
C_Spell.IsSpellUsable=function() return nil end
assert(I.spellUsable(a)==nil)
known,byName={},100
a.readySpell=nil
assert(I.readySpell(a)==nil,"blocked ID reappeared via name")
assert(ns.Profiles.Export()==profile)

known={[3599]=true}
C_Spell.IsSpellUsable=function(id) return false,id==3599 end
assert(ns.fireTotemAffordable()==false,"spellbook-only totem lookup")

-- A single pass may ask about the same spell for the alert and rotation.
local checks,ranges=0,0
local inRange,canUse=false,false
a.readySpell=300
C_Spell.IsSpellInRange=function() ranges=ranges+1;return inRange end
C_Spell.IsSpellUsable=function() checks=checks+1;return canUse,false end
ns.state.readyCache={}
for i=1,5 do
 assert(I.spellInRange(a)==false)
 assert(I.spellUsable(a)==false)
 assert(I.spellUsable(a,true)==nil)
end
assert(checks==1 and ranges==1)
inRange,canUse=true,true
ns.state.readyCache={}
assert(I.spellInRange(a) and I.spellUsable(a))
assert(checks==2 and ranges==2)
ns.state.readyCache=nil
local S=ns.Studio
local rule=S.New("Cooldown",300)
rule.rules={S.Trigger("ready",300)}
IsPlayerSpell=function() return false end
C_SpellBook.IsSpellKnown=function(id) return id==300 end
local cd={startTime=GetTime()-12,duration=12}
C_Spell.GetSpellCooldown=function() return cd end
assert(ns.readSpellReady(300)==true and S.Evaluate(rule)==true)
cd.startTime=GetTime()-1
assert(ns.readSpellReady(300)==false and S.Evaluate(rule)==false)
cd.isEnabled=0
assert(ns.readSpellReady(300)==nil and S.Evaluate(rule)==nil)
cd={isActive=true,isOnGCD=true}
assert(ns.readSpellReady(300)==true and S.Evaluate(rule)==true)
C_Spell.IsSpellUsable=nil
IsUsableSpell=function(id) return id==300 end
rule.rules={S.Trigger("usable",300)}
assert(S.Evaluate(rule)==true)
io.write("Cooldown, spellbook and per-pass cache checks passed\n")

-- Editing a custom name should affect the very next cast.
if ns.setEditClass then ns.setEditClass("SHAMAN") end
local storm=assert(ns.alerts.stormstrike)
local class,spells,original=ns.state.class,C_Spell,storm.s.auraName
ns.state.class="SHAMAN"
C_Spell={GetSpellName=function() return "Custom spell" end}
storm.def.gameNames={}
storm.s.auraName="Custom spell"
storm.usedAt=nil
I.noteCast(999998)
assert(storm.usedAt)
storm.s.auraName="Another spell"
storm.usedAt=nil
I.noteCast(999998)
assert(not storm.usedAt)
ns.state.class,C_Spell,storm.s.auraName=class,spells,original
