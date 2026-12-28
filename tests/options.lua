-- Run from the addon root with lua5.1 tests/options.lua.
local ns, frames = dofile("tests/setup.lua")
local profiles = ns.Profiles
local function encoded(snapshot)
	local parts = {}
	profiles.internals.serialize(snapshot, parts)
	return profiles.internals.PREFIX .. profiles.internals.encode64(table.concat(parts))
end

-- Reject damaged files before removing a single alert or changing undo state.
local before, undo = profiles.Export(), select(2, profiles.UndoInfo())
assert(profiles.Read(before))
local key = ns.alerts[1].key
local spec = { key = "custom1", kind = "active", unit = "player" }
for _, broken in ipairs({
	{alerts = {unrecognized = {}}},
	{alerts = {[key] = false}},
	{alerts = {[key] = {}}, custom = {spec, spec}},
	{alerts = {[key] = {}}, custom = {false}},
	{alerts = {[key] = {}}, custom = {{ key = "custom1", kind = "totem", unit = "player" }}},
}) do
	assert(not profiles.Import(encoded(broken)))
	assert(before == profiles.Export() and undo == select(2, profiles.UndoInfo()))
end

-- Upgrading users get the quick tour once. Its examples are isolated from real profiles.
ns.db.tourSeen=true
ns.db.advancedTourSeen=nil
local snapshot=profiles.Export()
ns.ToggleOptions(true)
do
	local t=assert(ns.tour)
	local function click(button) button.scripts.OnClick(button) end
	assert(ns.db.advancedTourSeen and t.active and t.index==1 and t.count==6)
	assert(t.example.extras[1]:IsShown() and t.step.example=="intro")
	assert(t.step.text:find("noch einmal",1,true) or t.step.text:find("again",1,true))
	click(t.nextButton)
	assert(t.spot:IsShown() and not t.stage:IsShown())
	click(t.nextButton)
	assert(t.step.example=="stacks" and t.example.fraction==.6)
	click(t.buttons[3]);assert(t.example.fraction==1)
	click(t.buttons[1]);assert(t.example.fraction==.2)
	click(t.nextButton)
	assert(t.example.alert.view=="ring")
	click(t.buttons[2]);assert(t.example.alert.view=="bar")
	click(t.buttons[3]);assert(t.example.extras[1]:IsShown())
	click(t.nextButton)
	click(t.palette.presets.green)
	assert(t.palette.get().recolor)
	click(t.palette.none)
	assert(not t.palette.get().recolor)
	click(t.nextButton)
	assert(t.index==6 and not t.stage:IsShown())
	click(t.backButton);assert(t.index==5)
	click(t.nextButton);click(t.nextButton)
	assert(not t.active and not t.box:IsShown())
	ns.ToggleOptions(true)
	assert(not t.active and profiles.Export()==snapshot)
	ns.StartTour()
	assert(t.active and t.index==1)
	click(t.more);assert(t.full and t.count>6)
	click(t.more);assert(not t.full and t.count==6)
	click(t.endButton)
	assert(not t.active and snapshot==profiles.Export())
end
-- A right click on another row must update that row and leave the preview alone.
ns.RefreshOptions(true)
local rows, pictureSearch, search, window = {}
for _, f in ipairs(frames) do
	if f.label and f.alert and f.scripts.OnClick and f.count then rows[#rows + 1] = f end
	if f.pictureSearch then pictureSearch = f end
	if f.view and f.view.search then window, search = f, f.view.search end
end
assert(#rows >= 2 and pictureSearch)
local row = rows[2]
ns.SelectAlert(rows[1].alert)
local target = row.alert
local old = target.s.enabled
local flush, preview = ns.flushBuild, ns.applyPreview
local built
ns.flushBuild = function(alert) built = alert end
ns.applyPreview = function() error("Unexpected preview change") end
row.scripts.OnClick(row, "RightButton")
assert(built == target and target.s.enabled == not old)
row.scripts.OnClick(row, "RightButton")
ns.flushBuild, ns.applyPreview = flush, preview

local function query(box,text)
	box:SetText(text)
	box.scripts.OnTextChanged(box)
end
assert(search, "Missing alert search")
query(search, "13444")
assert(rows[1].alert == ns.alerts.use_manapotion)
do
	local aBeforeSearch = ns.state.moving
	local potion = ns.alerts.use_manapotion
	query(search, "major item:13444")
	assert(rows[1].alert == potion)
	query(search, "|cffffffff|Hitem:13444:0:0:0|h[Major Mana Potion]|h|r")
	assert(rows[1].alert == potion)
	query(search, "|Hspell:17531:0|h[Test]|h")
	assert(rows[1].alert == potion)
	query(search, "spell:13444")
	assert(rows[1].alert ~= potion)
	local cursor, clear, shift = GetCursorInfo, ClearCursor, IsShiftKeyDown
	local cleared = 0
	ClearCursor = function() cleared = cleared + 1 end
	GetCursorInfo = function() return "item", 13444 end
	search.scripts.OnReceiveDrag(search)
	assert(search:GetText() == "item:13444" and cleared == 1)
	GetCursorInfo = function() return "spell", 27, "spell", 17531 end
	search.scripts.OnReceiveDrag(search)
	assert(search:GetText() == "spell:17531" and cleared == 2)
	GetCursorInfo = function() return "macro", 124 end
	search.scripts.OnReceiveDrag(search)
	assert(search:GetText() == "spell:17531" and cleared == 2)
	GetCursorInfo, ClearCursor = cursor, clear
	local title = potion.def.title
	potion.def.title = "Äther Öl Übermaß"
	query(search, "uebermass oel aether")
	assert(rows[1].alert == potion)
	potion.def.title = title
	query(search, "use_mana")
	local first, second = rows[1].alert, rows[2].alert
	assert(first and second)
	ns.SelectAlert(first)
	query(search, "use_mana")
	IsShiftKeyDown = function() return false end
	search.scripts.OnTabPressed(search)
	assert(ns.state.moving == second)
	search.scripts.OnEnterPressed(search)
	assert(ns.state.moving == second)
	IsShiftKeyDown = function() return true end
	search.scripts.OnTabPressed(search)
	assert(ns.state.moving == first)
	IsShiftKeyDown = shift
	ns.SelectAlert(aBeforeSearch)
end
query(search, "potion major")
assert(rows[1].alert == ns.alerts.use_manapotion)
search.scripts.OnEscapePressed(search)
assert(search:GetText() == "")
do
 local home=assert(window.view.tabFrames.home)
 local function press(b) b.scripts.OnClick(b) end
 local current=ns.state.moving
 local nova=ns.alerts.firenova
 ns.SelectAlert(nova,"home")
 query(home.search,"feuernova-totem")
 assert(home.cards[1].key=="rules")
 query(home.search,"color-picker")
 assert(home.cards[1].key=="look")
 query(home.search,"HÖHE")
 assert(home.cards[1].key=="layout")
 query(home.search,"")
 ns.SelectAlert(ns.alerts.maelstrom,"home")
 local saved=profiles.Export()
 assert(home:IsShown() and home.cards[1].key=="look")
 local demo=home.stackExample
 assert(demo:IsShown() and demo.total==5 and demo.caption:GetText():find("4 / 5",1,true))
 press(demo)
 assert(demo.caption:GetText():find("5 / 5",1,true) and profiles.Export()==saved)
 for _,tab in ipairs(window.view.tabs) do assert(type(tab.tipBody)=="string" and tab.tipBody~="") end
 for term,key in pairs({["Vorrang"]="order",["Stil kopieren"]="look",["Weiche Bögen"]="look",["Reaktionen"]="advanced",["Segen der Könige"]="classBuffs",["Cooldown-Kreis"]="advanced",["doppelte Totems"]="totems",["Drachenodemchili"]="buffs",["Geführte Tour"]="help"}) do
  query(home.search,term)
  assert(home.cards[1].key==key and not demo:IsShown(),term)
  assert(home.cards[1].tipTitle==home.cards[1].title:GetText())
 end
 press(home.global);assert(home.cards[1].key=="totems")
 query(home.search,"font")
 assert(home.cards[1].key=="general")
 query(home.search,"profile")
 assert(home.cards[1].key=="profiles")
 query(home.search,"xyz-1234567")
 assert(not home.cards[1].key)
 press(home.own)
 query(home.search,"5 icons")
 assert(home.cards[1].key=="look")
 query(home.search,"symbol pro stapel")
 assert(home.cards[1].key=="look")
 query(home.search,"timer")
 assert(home.cards[1].key=="effects")
 press(home.cards[1])
 local host=window.view.tabFrames.effects
 assert(host:IsShown() and host.editor:IsShown() and host.editor.target==ns.alerts.maelstrom)
 assert(host.editor.host==host and not host.editor.close:IsShown())
 local build=ns.scheduleBuild
 ns.scheduleBuild=function(a) assert(a==ns.alerts.maelstrom) end
 local panel=host.editor
 assert(not panel.icons and not panel.arcButton)
 press(panel.graphics)
 local v=window.view
 assert(v.tabFrames.look:IsShown() and v.stackIcons:IsShown())
 assert(#v.stackIcons.pictures==5 and #v.arcs.pictures==1)
 press(v.partCategory)
 assert(v.partGuide:GetText():find("5×",1,true))
 query(pictureSearch,"5 stapel")
 local cell=assert(v.pictureThumbs[1])
 assert(cell.key and ns.TEXTURES[cell.key].parts==5)
 assert(cell.badge:IsShown() and cell.badge.text:GetText()=="5×")
 cell.scripts.OnEnter(cell)
 local zoom=assert(v.zoom)
 assert(zoom.total==5 and zoom.step==1 and zoom.counter:GetText():find("1 / 5",1,true))
 for i=2,5 do zoom.scripts.OnUpdate(zoom,.51);assert(zoom.step==i) end
 zoom.scripts.OnUpdate(zoom,1.01)
 assert(zoom.step==1)
 cell.scripts.OnLeave(cell)
 assert(not zoom:IsShown() and not zoom.scripts.OnUpdate)
 pictureSearch.scripts.OnEscapePressed(pictureSearch)
 assert(not cell.badge:IsShown())
 cell.scripts.OnEnter(cell)
 assert(not zoom.counter:IsShown() and not zoom.scripts.OnUpdate and zoom.texture:IsShown())
 cell.scripts.OnLeave(cell)
 assert(profiles.Export()==saved)
 press(v.stackIcons)
 assert(ns.alerts.maelstrom.s.count==5)
 press(v.stackIcons)
 assert(profiles.Export()==saved)
 press(v.stackIcons)
 press(v.effects)
 assert(panel.stackRow:IsShown())
 press(panel.graphics)
 press(v.previousPicture)
 assert(profiles.Export()==saved)
 press(v.arcs)
 press(v.tabFrames.look.picker.cells[5])
 assert(ns.alerts.maelstrom.s.texture:match("^aura_5_"))
 press(v.defaultPicture)
 assert(ns.alerts.maelstrom.s.texture==ns.alerts.maelstrom.def.defaults.texture)
 press(v.previousPicture)
 press(v.copyGraphic)
 local styles=assert(v.tabFrames.look.styles)
 assert(styles:IsShown() and styles.editor.page=="style")
 press(styles.editor.rows[1])
 press(styles.editor.graphics)
 assert(not styles:IsShown())
 press(v.previousPicture)
 assert(profiles.Export()==saved)
 press(v.effects)
 assert(profiles.Export()==saved)
 press(panel.fields.last)
 assert(#ns.skin.menu.entries==6)
 press(ns.skin.menu.rows[4])
 assert(ns.alerts.maelstrom.s.proc.last==4)
 press(panel.undo)
 local lockdown=InCombatLockdown
 InCombatLockdown=function() return true end
 host.scripts.OnEvent(host,"PLAYER_REGEN_DISABLED")
 assert(not panel:IsShown())
 InCombatLockdown=lockdown
 host.scripts.OnEvent(host,"PLAYER_REGEN_ENABLED")
 assert(panel:IsShown())
 ns.SelectAlert(ns.alerts.clearcast)
 assert(panel.target==ns.alerts.clearcast and not panel.stackRow:IsShown())
 ns.SelectAlert(ns.alerts.maelstrom)
 assert(panel.target==ns.alerts.maelstrom)
 press(window.view.tabs[1]);assert(not host:IsShown() and not panel:IsShown())
 ns.scheduleBuild=build
 home.search.scripts.OnEscapePressed(home.search)
 assert(profiles.Export()==saved)
 local spell=ns.quickSpell
 local creator=window.view.createPage
 ns.quickSpell=function(v)
  if tonumber(v)==408505 then return {name="Test",id=408505,icon=1} end
 end
 press(window.view.newAlert)
 assert(creator:IsShown() and creator.index==1 and not creator.spell)
 query(creator.input,"|cff00ff00|Hspell:408505|h[Test]|h|r")
 assert(creator.spell and creator.match==ns.alerts.maelstrom)
 press(creator.triggers[10])
 assert(creator.index==10 and creator.stacks:IsShown())
 press(creator.more)
 assert(#ns.skin.menu.entries==5)
 press(ns.skin.menu.rows[2])
 assert(creator.index==6 and not creator.stacks:IsShown())
 press(creator.existing)
 assert(ns.state.moving==ns.alerts.maelstrom)
 window.view.openQuick(408505)
 assert(creator.index==2)
 query(creator.input,"no spell")
 assert(not creator.spell and not creator.existing:IsShown())
 press(creator.cancel)
 ns.quickSpell=spell
 assert(profiles.Export()==saved)
 ns.SelectAlert(current,"home")
 press(home.cards[1])
 assert(window.view.tabFrames.look:IsShown())
end
local thumb
for _, f in ipairs(frames) do
	if f.loadedPath and f.key then thumb = f break end
end
assert(thumb)
local filename = thumb.loadedPath:match("[^\\]+$")
query(pictureSearch,filename)
assert(thumb.loadedPath and thumb.loadedPath:find(filename,1,true))
local clicks = 0
thumb.Click = function() clicks = clicks + 1 end
pictureSearch.scripts.OnEnterPressed(pictureSearch)
assert(clicks == 1)
query(pictureSearch,"no-such-image-214735")
pictureSearch.scripts.OnEnterPressed(pictureSearch)
assert(clicks == 1)
assert(not thumb.loadedPath)
for _, button in ipairs(pictureSearch.alternatives) do assert(not button:IsShown()) end
local other
for index, style in ipairs(ns.TEXTURE_CATEGORIES) do
	local item = ns.TEXTURES[style.keys[1]]
	if item and not item.parts then
		local file = item.path:match("[^/\\]+$")
		query(pictureSearch, file)
		local button = pictureSearch.alternatives[index]
		if button:IsShown() then
			assert(not thumb.loadedPath)
			button.scripts.OnClick(button)
			assert(thumb.loadedPath == item.path and pictureSearch:GetText() == file)
			other = true
			break
		end
	end
end
assert(other, "No alternative style found")
pictureSearch.scripts.OnEscapePressed(pictureSearch)
assert(pictureSearch:GetText() == "")

-- Paging through images must not refresh the whole settings window.
local prev, following
for _, f in ipairs(frames) do
	if f.pager == 1 then following = f elseif f.pager == -1 then prev = f end
end
local refresh = ns.RefreshOptions
ns.RefreshOptions = function() error("Page switch refreshed unrelated controls") end
local initial = thumb.loadedPath
following.scripts.OnClick(following)
assert(thumb.loadedPath and thumb.loadedPath ~= initial)
prev.scripts.OnClick(prev)
assert(thumb.loadedPath == initial)
ns.RefreshOptions = refresh

-- A color gesture updates only its preview. A late Cancel cannot undo a new setting.
do
	local swatch, path
	for _, f in ipairs(frames) do
		if f.colorField == "color" then swatch = f end
		if f.field == "path" then path = f end
	end
	local a = assert(ns.state.moving)
	local blend=window.view.artBlend
	local beforeBlend=ns.scheduleBuild
	local rebuilds=0
	ns.scheduleBuild=function(owner) assert(owner==a);rebuilds=rebuilds+1 end
	for _,mode in ipairs({"BLEND","ADD","MOD","ALPHAKEY","DISABLE","AUTO"}) do
		local step=blend.mode.step or blend.mode.scripts.OnClick
		step(blend.mode)
		assert(a.s.blendMode==mode)
	end
	for _,effect in ipairs({"GLOW","SHADOW","NEON","NONE"}) do
		local step=blend.effect.step or blend.effect.scripts.OnClick
		step(blend.effect)
		assert(a.s.artEffect==effect)
	end
	ns.scheduleBuild=beforeBlend
	assert(rebuilds==10)
	local original = a.s.color
	assert(not a.s.recolor)
	local toggle=window.view.pathToggle
	assert(not path:IsShown())
	toggle.scripts.OnClick(toggle)
	assert(path:IsShown())
	local picker, oldPicker, schedule = nil, ColorPickerFrame, ns.scheduleBuild
	local builds = 0
	ColorPickerFrame = {
		SetupColorPickerAndShow = function(_, config) picker = config end,
		GetColorRGB = function() return 0.123, 0.456, 0.789 end,
	}
	ns.scheduleBuild = function(owner) assert(owner == a) builds = builds + 1 end
	ns.RefreshOptions = function() error("Color drag refreshed the entire window") end
	swatch.scripts.OnClick(swatch)
	picker.swatchFunc()
	picker.swatchFunc()
	assert(builds == 1 and a.s.color[1] == 0.123 and a.s.recolor)
	picker.cancelFunc()
	assert(builds == 2 and a.s.color[1] == original[1] and not a.s.recolor)
	picker.swatchFunc()
	a.s.color = original
	picker.cancelFunc()
	assert(a.s.color == original and builds == 3)
	a.s.recolor=false
	ns.RefreshOptions, ns.scheduleBuild, ColorPickerFrame = refresh, schedule, oldPicker

	local focus = true
	path.HasFocus = function() return focus end
	path.ClearFocus = function() focus = false end
	local saved = path:GetText()
	path:SetText("unfinished")
	ns.RefreshOptions()
	assert(path:GetText() == "unfinished")
	path.scripts.OnEscapePressed(path)
	assert(path:GetText() == saved and not focus)
	focus = true
	path:SetText("unfinished")
	local x, y = a.s.x, a.s.y
	local preview = a.preview
	preview.scripts.OnDragStart(preview)
	assert(preview.dragSettings == a.s)
	ns.SelectAlert(target)
	assert(target ~= a and not focus and path:GetText() ~= "unfinished")
	assert(not preview.dragSettings)
	preview.scripts.OnDragStop(preview)
	assert(a.s.x == x and a.s.y == y)
	ns.SelectAlert(a)
end

-- Mouse edits affect one copy or the entire group and survive a profile round trip.
do
	local a=ns.state.moving
	local original=ns.Studio.Copy(a.s)
	local oldCursor,oldSchedule=GetCursorPosition,ns.scheduleBuild
	ns.scheduleBuild=function(owner) assert(owner==a) end
	local function click(b) b.scripts.OnClick(b) end
	click(window.view.presets.sides)
	local p=a.preview.placement
	click(p.single)
	click(p.next)
	assert(p.front==1 and p.hover==1)
	click(window.view.positionMouse)
	local mask=assert(window.view.placementMask)
	assert(mask.root==a.preview)
	assert(mask.steps[16].chosen and not p.step and mask.measures.chosen)
	assert(p.boxes[1].measure.label:GetText():find(a.s.size.." × "..a.s.size,1,true))
	click(mask.measures)
	assert(not p.boxes[1].measure:IsShown())
	click(mask.measures)
	click(mask.steps[8])
	local total=#mask.lines
	click(mask.steps[32])
	assert(mask.steps[32].chosen and not mask.lines[total]:IsShown())
	click(mask.snap)
	assert(p.step==32)
	local function drag(x,y,grip)
		local b=grip or p.boxes[1]
		GetCursorPosition=function() return 0,0 end
		b.scripts.OnDragStart(b)
		GetCursorPosition=function() return x,y end
		b.scripts.OnUpdate(b)
		b.scripts.OnDragStop(b)
	end
	local sx,sy=a.s.x,a.s.y
	local grip=p.boxes[1].grip
	grip.scripts.OnEnter(grip)
	assert(p.hover==1)
	local size=a.s.size
	drag(12,-12,grip)
	assert(a.s.size==size and a.s.copyOffsets["1"].size==size+24 and not a.s.copyOffsets["2"])
	assert(a.s.x==sx and a.s.y==sy and not p.drag and not grip.scripts.OnUpdate)
	click(p.all)
	GetCursorPosition=function() return 0,0 end
	grip.scripts.OnDragStart(grip)
	GetCursorPosition=function() return 2000,-2000 end
	grip.scripts.OnUpdate(grip)
	assert(a.s.size==1000)
	GetCursorPosition=function() return 0,0 end
	grip.scripts.OnDragStop(grip)
	assert(a.s.size==size and a.s.copyOffsets["1"].size==size+24)
	click(p.single)
	click(window.view.resetCopies)
	drag(-43,21)
	assert(p.items[1].x%32==0 and p.items[1].y%32==0 and a.s.x==sx and a.s.y==sy)
	local px,py=p.items[1].x,p.items[1].y
	local oldShift=IsShiftKeyDown
	IsShiftKeyDown=function() return true end
	drag(3,-2)
	IsShiftKeyDown=oldShift
	assert(p.items[1].x==px+3 and p.items[1].y==py-2)
	click(p.all)
	local gap=p.items[2].x-p.items[1].x
	drag(15,-40)
	assert(a.s.x%32==0 and a.s.y%32==0 and p.items[2].x-p.items[1].x==gap)
	click(mask.toggleGrid)
	assert(not p.step and not mask.lines[1]:IsShown() and p.boxes[1].measure:IsShown())
	click(p.single)
	a.s.x,a.s.y=sx,sy
	click(window.view.resetCopies)
	click(mask.done)
	mask.scripts.OnHide(mask)
	assert(not mask.root and not p.step and not p.boxes[1].measure:IsShown())
	local b=p.boxes[1]
	local x,y,size=a.s.x,a.s.y,a.s.size
	GetCursorPosition=function() return 100,200 end
	b.scripts.OnDragStart(b)
	GetCursorPosition=function() return 116,193 end
	b.scripts.OnUpdate(b)
	b.scripts.OnDragStop(b)
	b.scripts.OnMouseWheel(b,1)
	local spots=ns.computeSpots(a.s)
	assert(spots[1].x==16-a.s.distance and spots[1].y==-7 and spots[1].size>size and not spots[2].size)
	assert(a.s.x==x and a.s.y==y and a.s.size==size)
	assert(profiles.Read(profiles.Export()).alerts[a.key].copyOffsets["1"].x==16)
	click(p.all)
	b.scripts.OnDragStart(b)
	GetCursorPosition=function() return 122,196 end
	b.scripts.OnDragStop(b)
	b.scripts.OnMouseWheel(b,1)
	assert(a.s.x==x+6 and a.s.y==y+3 and a.s.size>size and ns.computeSpots(a.s)[1].size>spots[1].size)
	click(window.view.resetCopies)
	assert(not next(a.s.copyOffsets))
	click(p.single)
	GetCursorPosition,ns.scheduleBuild=oldCursor,oldSchedule
	for k in pairs(a.s) do a.s[k]=nil end
	for k,v in pairs(original) do a.s[k]=v end
	ns.applyPreview(a)
end
-- Only the visible sound list is read, once per refresh.
do
	local scans, before = 0, LibStub
	local media = { List = function(_, kind)
		if kind == "sound" then scans = scans + 1 end
		return {}
	end }
	LibStub = function() return media end
	local a = ns.state.moving
	ns.RefreshOptions()
	assert(scans == 0)
	ns.SelectAlert(a, "sound")
	assert(scans == 1, scans)
	ns.ShowOptionsPage("supplies")
	assert(scans == 2, scans)
	ns.SelectAlert(a, "look")
	LibStub = before
end

-- Exact values, mouse wheel, interrupted drafts and per-alert position undo.
do
	local fields = {}
	for _, f in ipairs(frames) do
		if f.field and f.scripts.OnMouseWheel then fields[f.field] = f end
	end
	local a = ns.state.moving
	local s, savedShift, schedule = a.s, IsShiftKeyDown, ns.scheduleBuild
	local x, y, size, alpha = s.x, s.y, s.size, s.alpha
	local builds = 0
	ns.scheduleBuild = function(owner) assert(owner == a) builds = builds + 1 end
	local function enter(box, text)
		box:SetText(text)
		box.scripts.OnEnterPressed(box)
	end
	enter(fields.size, "137")
	assert(s.size == 137)
	enter(fields.size, "1001")
	assert(s.size == 137 and fields.size:GetText() == "137" and builds == 1)
	enter(fields.alpha, "5")
	assert(s.alpha == 0.05)
	IsShiftKeyDown = function() return false end
	fields.alpha.scripts.OnMouseWheel(fields.alpha, -1)
	assert(s.alpha == 0.05 and builds == 2)
	fields.size.scripts.OnMouseWheel(fields.size, 1)
	assert(s.size == 138)
	IsShiftKeyDown = function() return true end
	fields.size.scripts.OnMouseWheel(fields.size, -1)
	assert(s.size == 128)
	ns.SelectAlert(a, "layout")
	enter(fields.x, "-101")
	enter(fields.y, "203")
	local undo = window.view.undoMove
	fields.x.scripts.OnMouseWheel(fields.x, 1)
	assert(s.x == -91 and s.y == 203)
	undo.scripts.OnClick(undo)
	assert(s.x == -101 and s.y == 203 and fields.x:GetText() == "-101")
	local preview = a.preview
	local originalCenter = preview.GetCenter
	preview.GetCenter = function() return 500, 530 end
	preview.scripts.OnDragStart(preview)
	preview.scripts.OnDragStop(preview)
	assert(a.lastMove and a.lastMove.x == -101 and a.lastMove.y == 203)
	preview.GetCenter = originalCenter
	ns.SelectAlert(target, "layout")
	local otherX, otherY = target.s.x, target.s.y
	undo.scripts.OnClick(undo)
	assert(target.s.x == otherX and target.s.y == otherY)
	ns.SelectAlert(a, "layout")
	undo.scripts.OnClick(undo)
	assert(s.x == -101 and s.y == 203 and not a.lastMove)
	s.x, s.y, s.size, s.alpha = x, y, size, alpha
	IsShiftKeyDown, ns.scheduleBuild = savedShift, schedule
	ns.SelectAlert(a, "look")
end

-- Layer paging, out-of-bounds drops, first/last shortcuts and direct editing.
do
	local a = ns.state.moving
	local view = window.view
	local original, shift, cursor = ns.layerOrder, IsShiftKeyDown, GetCursorPosition
	local order = original()
	while #order < 64 do order[#order + 1] = order[1] end
	ns.layerOrder = function() return order end
	ns.ShowOptionsPage("layers")
	local layers = view.layers
	assert(#view.layerRows == 50)
	layers.scripts.OnMouseWheel(layers, -1)
	assert(view.layerRows[1].alert == order[51] and not view.layerRows[15]:IsShown())
	layers.GetLeft = function() return 0 end
	layers.GetTop = function() return 800 end
	GetCursorPosition = function() return 20, 699 end
	assert(view.layerGap() == 51)
	GetCursorPosition = function() return 20, 200 end
	assert(not view.layerGap())
	GetCursorPosition = function() return -30, 699 end
	assert(not view.layerGap())
	ns.layerOrder, GetCursorPosition = original, cursor
	view.refreshLayers()
	local first = view.layerRows[1]
	local top = first.alert
	IsShiftKeyDown = function() return true end
	first.down.scripts.OnClick(first.down)
	assert(ns.layerPosition(top) == #original())
	local last = view.layerRows[#original()]
	last.up.scripts.OnClick(last.up)
	assert(ns.layerPosition(top) == 1)
	IsShiftKeyDown = shift
	first.scripts.OnDoubleClick(first)
	assert(ns.state.moving == top and not layers:IsShown())
	ns.SelectAlert(a, "look")
end

-- Navigation should keep the selected alert, even when class changes rebuild it.
local view = window.view
local last = ns.sortedAlerts()[#ns.sortedAlerts()]
ns.SelectAlert(last)
local title = last.def.title
assert(view.info.tipTitle == title and view.infoHint.tipBody == view.info.tipBody)
query(search, "zzznomatch984235")
assert(view.clearEmpty:IsShown())
view.clearEmpty.scripts.OnClick(view.clearEmpty)
assert(not view.clearEmpty:IsShown() and view.revealSelection())
ns.ShowOptionsPage("profiles")
assert(view.backToAlert:IsShown() and not view.pagesHeading:IsShown())
local saveEnabled
view.saveButton.SetEnabled = function(_, on) saveEnabled = on end
query(view.profileName, " | ")
assert(not saveEnabled)
query(view.profileName, "Änderung")
assert(saveEnabled and profiles.CleanName(string.rep("Ä", 34)) == string.rep("Ä", 32))
local canImport, canClear
view.importButton.SetEnabled = function(_, v) canImport = v end
view.clearButton.SetEnabled = function(_, v) canClear = v end
query(view.exchange, "  ")
assert(not canImport and canClear)
query(view.exchange, "test")
assert(canImport and canClear)
local popup, accept = StaticPopup_Show
StaticPopup_Show = function(_, _, _, callback) accept = callback end
view.exportNow()
assert(accept and view.exchange:GetText() == "test")
query(view.exchange, "changed")
accept()
assert(view.exchange:GetText() == "changed")
accept = nil
view.exportNow()
assert(accept)()
assert(profiles.Read(view.exchange:GetText()))
StaticPopup_Show = popup
query(view.exchange, "")
assert(not canImport and not canClear)
ns.ToggleOptions()
assert(not window:IsShown())
ns.ToggleOptions()
window.scripts.OnShow(window)
assert(view.backToAlert:IsShown())
window:Hide()
window.mini:Show()
ns.ShowOptionsPage("profiles")
assert(not window.mini:IsShown())
query(search, "zzznomatch984235")
view.backToAlert.scripts.OnClick(view.backToAlert)
assert(search:GetText() == "" and view.title:GetText() == title and view.pagesHeading:IsShown())

-- Exercise the cached order after moving a layer and across class changes.
ns.db.overlapDim = 0.3
ns.updateOverlap()
local cached = assert(ns.state.overlapOrder)
ns.updateOverlap()
assert(ns.state.overlapOrder == cached)
local order = ns.layerOrder()
ns.moveLayer(order[#order], 1)
ns.updateOverlap()
assert(ns.state.overlapOrder ~= cached and ns.layerOrder()[1] == order[#order])
local driver = ns.state.leadDriver
for alert in pairs(ns.state.leadActive) do ns.state.leadActive[alert] = nil end
driver:Show()
driver.scripts.OnUpdate(driver, 0.04)
assert(not driver:IsShown())

local function check(path)
	local file = assert(io.open(path:gsub("\\","/"):gsub("^Interface/AddOns/ShamanAlerts/",""),"rb"))
	assert(file:read(8) == "\137PNG\r\n\26\n",path)
	file:close()
end
for _, t in pairs(ns.TEXTURES) do
	check(t.path)
	if t.partPath then for i=1,t.parts do check(t.partPath:format(i)) end end
end
check(ns.picturePath("Interface/AddOns/ShamanAlerts/Media/Art/totem_fire.tga"))
local external="Interface/AddOns/MyPictures/bolt.tga"
assert(ns.picturePath(external) == external)
io.write("Options, profile validation and media checks passed\n")

assert(loadfile("Buffs.lua"))("ShamanAlerts", ns)
ns.Buffs.Init()
local bar = assert(ns.ShowBuffOptions())
local window = assert(ns.ShowClassBuffOptions())
window.scripts.OnShow(window)
assert(window.spec and not ns.Buffs.Preferences(window.spec).auto)
window.auto.GetChecked = function() return true end
window.auto.scripts.OnClick(window.auto)
assert(ns.Buffs.Preferences(window.spec).auto)
local cycle = window.pick.step or window.pick.scripts.OnClick
cycle(window.pick)
assert(not ns.Buffs.Preferences(window.spec).auto)
io.write("Class buff options passed\n")
