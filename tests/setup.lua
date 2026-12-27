-- Lua 5.1: run from the addon root (lua tests/shaman_import.lua).
-- The real addon reads/writes synthetic SavedVariables under a minimal WoW API.
local frames, popup = {}, nil
local combat = false
local function noOp() end
local function widget()
	local w = { scripts = {}, shown = true }
	frames[#frames + 1] = w
	return setmetatable(w, { __index = function(self, key)
		if key == "SetScript" then return function(_, name, fn) self.scripts[name] = fn end end
		if key == "GetScript" then return function(_, name) return self.scripts[name] end end
		if key == "SetText" then return function(_, v) self.text = v end end
		if key == "GetText" then return function() return self.text or "" end end
		if key == "IsShown" or key == "IsVisible" then return function() return self.shown end end
		if key == "Show" then return function() self.shown = true end end
		if key == "Hide" then return function() self.shown = false end end
		if key == "SetShown" then return function(_, on) self.shown = on end end
		if key == "GetWidth" or key == "GetHeight" then return function() return 800 end end
		if key == "CreateTexture" or key == "CreateFontString" or key == "CreateMaskTexture" then return widget end
		if key == "GetVerticalScrollRange" then return function() return 0 end end
		if key == "GetEffectiveScale" then return function() return 1 end end
		if key == "GetFrameLevel" then return function() return 1 end end
		if key == "GetCenter" then return function() return 400,400 end end
		if key:match("^[A-Z]") then return noOp end
	end })
end
function CreateFrame(_, name)
	local obj = widget()
	if name then _G[name] = obj end
	return obj
end
function UnitClass() return "Shaman", "SHAMAN" end
function UnitRace() return "Orc", "Orc" end
function InCombatLockdown() return combat end
function GetLocale() return "enUS" end
function GetTime() return 100 end
function GetSpellInfo() return nil end
function IsPlayerSpell() return false end
function UnitExists() return false end
function UnitCanAttack() return false end
DEFAULT_CHAT_FRAME = { AddMessage = noOp }
print = noOp
UIParent, GameTooltip, Minimap = widget(), widget(), widget()
UISpecialFrames, SlashCmdList, StaticPopupDialogs = {}, {}, {}
tinsert = table.insert
function StaticPopup_Show(id, text, _, callback)
	popup = { text = text, accept = function() StaticPopupDialogs[id].OnAccept(nil, callback) end }
end
local ns = {}
for _, name in ipairs({ "Locales/Locales", "ShamanAlerts", "Hotkeys", "Totems", "Supplies", "Profiles", "Studio", "ProcTools", "Options", "StudioUI" }) do
	assert(loadfile(name .. ".lua"))("ShamanAlerts", ns)
end
for _, frame in ipairs(frames) do
	if frame.scripts.OnEvent then
		frame.scripts.OnEvent(frame, "PLAYER_LOGIN")
	end
end
assert(ns.db)
return ns, frames
