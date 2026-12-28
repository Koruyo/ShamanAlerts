local ns=dofile("tests/setup.lua")
local H=ns.Hotkeys
local bindings={"1","2","SHIFT-BUTTON4","ALT-3","CTRL-Q","6","7"}
local macros={
 [3]="#showtooltip Other\n/benutzen [combat] 13\n/wirken !Sturmschlag(Rang 3)",
 [4]="/use 14",
 [5]="/use item:1234",
 [6]="/castsequence reset=target/5 Spell A, Spell B",
}
local reads=0
function GetBindingKey(command) return bindings[tonumber(command:match("^ACTIONBUTTON(%d+)$"))] end
function GetActionInfo(slot)
 reads=reads+1
 if slot<=2 then return "spell",slot*100 end
 if slot==7 then return "item",777 end
 if macros[slot] then return "macro",slot end
end
function GetMacroInfo(id) return "Test"..id end
function GetMacroBody(id) return macros[id] end
C_Spell={GetSpellName=function(id) if id==100 or id==200 then return "Same" end end}
H.Invalidate()
assert(H.ForSpells({Same=true},{[100]=true,[200]=true},200)=="2")
assert(H.ForSpell(200)=="2")
assert(H.ForSpell(nil,"Sturmschlag")=="S-M4")
assert(not H.ForSpell(nil,"Other"))
assert(H.ForItems({888},13)=="S-M4" and H.ForItems({888},14)=="A-3")
assert(H.ForItems({1234})=="C-Q" and H.ForItems({777})=="7")
assert(H.ForSpell(nil,"Spell A")=="6" and H.ForSpell(nil,"Spell B")=="6")
assert(reads==7,"one action bar scan")
bindings[4]="SHIFT-2"
H.Invalidate()
assert(H.ForItems({888},14)=="S-2")
-- A macro action can report a spell ID in place of its macro index.
function GetActionInfo(slot) if slot==1 then return "macro",3,"spell" end end
function GetActionText() return "Trinket" end
function GetMacroIndexByName() return 4 end
H.Invalidate()
assert(H.ForSpell(3)=="1" and H.ForItems({888},14)=="1")
assert(not H.ForItems({888},13),"spell ID used as a macro index")
function GetActionInfo(slot) if slot==3 then return "macro",3 end end
H.Invalidate()
local T=ns.Totems
ns.state.class,ns.state.isShaman="SHAMAN",true
T.Init(ns.db)
function GetInventoryItemID(_,slot) if slot==13 then return 888 end end
T.settings.enabled,T.settings.cooldowns,T.settings.hotkeys,T.settings.cdSpells=true,true,true,"#trinket1"
T.Apply()
assert(T.cdIcons[1].hotkey:GetText()=="S-M4","trinket macro missing")
T.settings.hotkeys=false
T.Apply()
assert(T.cdIcons[1].hotkey:GetText()=="")
io.write("Hotkey and macro checks passed\n")
