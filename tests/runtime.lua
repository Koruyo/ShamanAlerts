-- Lua 5.1, from the addon root. No live character data required.
local ns, frames = dofile("tests/setup.lua")
-- A full import re-evaluates the complete alert set once.
local overlap, calls = ns.updateOverlap, 0
ns.updateOverlap = function() calls = calls + 1; overlap() end
assert(ns.Profiles.Import(ns.Profiles.Export()))
assert(calls == 1, "unexpected full refresh count: " .. calls)
ns.updateOverlap = overlap

-- Samples may replace one another, but must never stop real warnings.
do
	local play, stop, timer = PlaySoundFile, StopSound, C_Timer
	local stopped, callbacks, handle = {}, {}, 0
	PlaySoundFile = function() handle = handle + 1; return true, handle end
	StopSound = function(id) stopped[#stopped + 1] = id end
	C_Timer = { After = function(_, fn) callbacks[#callbacks + 1] = fn end }
	local alert = ns.alerts[1]
	ns.setMoving(nil)
	ns.playSample("sample")
	ns.playAlertSound(alert)
	ns.Supplies.PlayKind(ns.Supplies.KINDS[1])
	ns.stopSample()
	ns.stopSample()
	assert(#stopped == 2 and stopped[1] == 1 and stopped[2] == 3)
	ns.commands.test(alert.key)
	ns.commands.test(alert.key)
	callbacks[1]()
	assert(alert.testing and alert.preview:IsShown())
	callbacks[2]()
	assert(not alert.testing and not alert.preview:IsShown())
	ns.stopSample()
	PlaySoundFile, StopSound, C_Timer = play, stop, timer
end

local S = ns.Supplies
S.MarkReady()
S.settings.sound = false
local checks, expired = 0, false
for _, kind in ipairs(S.KINDS) do
	S.kindSettings(kind).enabled = false
	kind.measure = function() error("disabled supply measured: " .. kind.key) end
end
S.Update()
assert(not S.frame:IsShown())
local stones = S.KINDS.stones
stones.classes = nil
stones.words = nil
stones.measure = function()
	checks = checks + 1
	return expired and 1 or 0
end
local settings = S.kindSettings(stones)
settings.enabled, settings.specs = true, ""
function IsInInstance() return true, "raid" end
function IsInRaid() return true end
S.Update()
assert(checks == 1 and not S.frame:IsShown())
local driver
for _, f in ipairs(frames) do
	if f.interval == 5 and f.scripts.OnUpdate then driver = f end
end
assert(driver and driver:IsShown() and driver ~= S.frame)
local function advance(seconds)
	if driver:IsShown() then driver.scripts.OnUpdate(driver, seconds) end
end
expired = true
advance(4)
assert(checks == 1)
advance(1)
assert(S.frame:IsShown() and S.Warnings()[1].kind == stones and checks == 2)
expired = false
advance(1)
assert(not S.frame:IsShown() and checks == 3)
settings.enabled = false
S.Update()
advance(6)
assert(not driver:IsShown() and checks == 3)

-- Repeated alerts for a given unit and filter share one scan, never across events.
local reads, id = {}, 900001
C_UnitAuras = { GetAuraDataByIndex = function(unit, index, filter)
	local key = unit .. ":" .. (filter or "")
	reads[key] = (reads[key] or 0) + 1
	if index == 1 then return {name = "Runtime test", spellId = id, duration = 8} end
end }
local first, second = ns.alerts[1], ns.alerts[2]
for _, alert in ipairs({first, second}) do
	alert.def.kind, alert.def.class, alert.def.unit, alert.def.filter = "active", nil, "player", "HELPFUL"
	alert.s.auraName, alert.s.enabled = "Runtime test", false
end
local function scan()
	ns.state.lastScan = 0
	for _, f in ipairs(frames) do
		if f.scripts.OnEvent then f.scripts.OnEvent(f,"UNIT_AURA","player") end
	end
end
scan()
assert(first.s.spellIDs[id] and second.s.spellIDs[id])
assert(reads["player:HELPFUL"] == 2)
id = id + 1
scan()
assert(first.s.spellIDs[id] and second.s.spellIDs[id])
assert(reads["player:HELPFUL"] == 4)
C_Secrets = {ShouldAurasBeSecret = function() return true end}
scan()
assert(reads["player:HELPFUL"] == 4)
io.write("Supply polling and aura checks passed\n")
