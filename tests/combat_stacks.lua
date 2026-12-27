-- Run from the addon root with Lua 5.1. Emulate the client owning the stack bars.
local ns,frames=dofile("tests/setup.lua")
local m=ns.alerts.maelstrom
ns.state.class="SHAMAN"
m.s=ns.Studio.Copy(m.def.defaults)
local create, combat, slots, bars, reads = CreateFrame,false,false,{},0
function InCombatLockdown() return combat end
C_Secrets={ShouldAurasBeSecret=function() return combat end}
C_UnitAuras={GetPlayerAuraBySpellID=function(id)
    reads=reads+1
    if id==408505 then return {applications=5} end
end}
function CreateFrame(kind,...)
    local f=create(kind,...)
    if kind=="AuraContainer" then
        f.AddAuraGroup=false
        f.AddAuraSlot=slots and function(_,key,filter,opt)
            assert(filter=="HELPFUL" and opt.candidateFilters.includeSpellIDs[408505])
            local button=create("Button")
            function button:SetApplicationBar(bar,opts)
                bars[#bars+1]=opts.maxApplications
            end
            opt.initializeFrame(button)
            return button
        end or false
    end
    return f
end
ns.state.containerOK=nil
assert(not ns.flushBuild(m,true))
ns.onAuraChanged()
assert(m.preview:IsShown())
slots=true
-- A world-entry retry should upgrade the readable fallback to native slots.
for i=1,#frames do
    local f=frames[i]
    if f.scripts.OnEvent then f.scripts.OnEvent(f,"PLAYER_ENTERING_WORLD") end
end
assert(m.current and m.current.container, m.initError or "no native stack container")
assert(not m.preview:IsShown() and #bars==2 and bars[1]==5 and bars[2]==5)
local function fight()
    combat=true
    local before=reads
    ns.onAuraChanged()
    assert(reads==before and m.lastStacks==nil and not m.preview:IsShown())
    assert(m.current.container:IsShown())
    ns.reachBand=function() return 4 end
    assert(ns.reachAlpha(m)>0)
    ns.reachBand=function() return nil end
    ns.inReach=function() return false end
    assert(ns.reachAlpha(m)==0.5)
    local attempts,opacity=0
    m.current.wrapAlpha=nil
    m.current.container.SetAlpha=function(_,value)
        attempts=attempts+1
        if attempts==1 then error("temporarily unavailable") end
        opacity=value
    end
    ns.applyReach(m)
    ns.applyReach(m)
    assert(attempts==2 and opacity==0.5)
    ns.reachBand=function() return 1 end
    assert(ns.reachAlpha(m)==1)
    ns.applyReach(m)
    assert(opacity==1)
    combat=false
    ns.reachBand=function() return 4 end
    assert(ns.reachAlpha(m)==0)
end
fight()
bars={}
m.s.display,m.s.layout,m.s.count,m.s.perStack="icon","top",5,true
assert(ns.flushBuild(m,true))
assert(#bars==5)
for i,n in ipairs(bars) do assert(n==i) end
fight()
io.write("Combat stacks OK\n")
