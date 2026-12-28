-- ShamanAlerts: Optionsfenster (/sha)
--
-- Links stehen Alarme und gemeinsame Einstellungen. Rechts folgen auf den
-- Alarmkopf die Reiter Übersicht, Grafik, Effekte, Platzieren, Bedingungen,
-- Vorrang, Ton und Zauber. Solange die Alarm-Seite offen
-- ist, zeigt eine Vorschau die Grafik des gewählten Alarms an ihrer Position.
-- Sie lässt sich mit der Maus verschieben. Änderungen wirken sofort auf die
-- Vorschau, die echte Anzeige wird kurz danach neu aufgebaut.

local ADDON_NAME, ns = ...
local L = ns.L

local FRAME_NAME = "ShamanAlertsOptionsFrame"
local WIDTH, HEIGHT = 1040, 720
local SIDE_X, SIDE_W = 14, 240 -- Liste links
local ROW_H, MAX_ROWS = 20, 22 -- Platz für sieben Seiten und die Suche lassen
local LIST_TOP = -58
local CONTENT_X = SIDE_X + SIDE_W + 20 -- Seite rechts
local CONTENT_W = WIDTH - CONTENT_X - 20
local PAGE_H = HEIGHT - 38
local BROWSER_W = 414
local THUMB, THUMB_GAP = 42, 4
local COLUMNS, ROWS = 9, 8
local PER_PAGE = COLUMNS * ROWS

local SOUND_MODE_TEXT = {
	off = L["Off"],
	stack = L["On every stack"],
	removed = L["When it ends"],
	added = L["When it appears"],
}
local SOUND_MODE_TEXT_READY = { off = L["Off"], added = L["When ready"] }
local SOUND_HINT = {
	missing = L["\"When it ends\" is played by the game itself as soon as the spell ends. This also works in combat."],
	weapon = L["\"When it ends\" plays a sound as soon as a checked weapon loses its enchant."],
	active = L["Both sounds are played by the game itself: as soon as the aura appears or as soon as it ends. This also works in combat."],
	ready = L["\"When ready\" plays the sound at the moment the spell is really ready and all conditions are met. The lead time does not bring the sound forward."],
}

local frame
local widgets = {}
local browser = { category = 1, page = 1 }
local selected -- der Alarm, dessen Einstellungen das Fenster zeigt
local activePage, activeTab = "alerts", "home"
local pages = {} -- Name der Seite -> Frame
local view = {} -- Teile des Fensters, die beim Auffrischen gebraucht werden
local totemFrame, createTotemFrame -- weiter unten

local function cur() return (view.graphicTarget or selected).s end

local function changed()
	if view.graphicTarget then view.graphicChanged();return end
	ns.applyPreview(selected)
	ns.scheduleBuild(selected)
end

-- Die Bausteine tragen ihre Widgets in die Liste des Fensters ein, das gerade
-- gebaut wird, und melden Änderungen an dessen Funktion.
local sink = { list = widgets, changed = changed }

-------------------------------------------------------------------------------
-- Aussehen und Größe des Fensters
-- "classic" baut das Fenster aus den Vorlagen des Spiels, "modern" flach und
-- dunkel aus eigenen Flächen. Das Aussehen steht fest, sobald das Fenster
-- gebaut ist: Ein Wechsel braucht ein Neuladen der Oberfläche. Die Größe ist
-- ein Maßstab für das ganze Fenster und gilt sofort.
-------------------------------------------------------------------------------

local skin = { modern = false, fonts = {}, fontObjects = {} }
ns.skin = skin
skin.SCALE_MIN, skin.SCALE_MAX = 0.5, 1.5
skin.STYLES = { "modern", "classic" }
skin.STYLE_NAMES = { classic = L["Classic"], modern = L["Modern"] }

-- Farben des modernen Aussehens: ein warmes Fast-Schwarz, Schrift und Ränder in
-- Weiß mit abgestufter Deckkraft, dazu eine Akzentfarbe. Es lehnt sich an das
-- Einstellungsfenster von EllesmereUI an. Ist EllesmereUI geladen, kommen
-- Akzentfarbe und Schrift von dort, damit beide Fenster zusammenpassen.
skin.GOLD = { 1, 0.82, 0 } -- klassisch: das Gold des Spiels
skin.ACCENT = { 0.863, 0.655, 0.498 } -- weiches Bronze
skin.BG = { 0.069, 0.058, 0.047 }
skin.PLATE = { 0.089, 0.080, 0.072 } -- Knöpfe
skin.BOX = { 0.112, 0.105, 0.098 } -- Kästchen der Haken
skin.INPUT = { 0.030, 0.023, 0.018 } -- Eingabefelder
-- modern: Schriftfarben statt Gold und Grau des Spiels ("accent" = Akzentfarbe)
skin.FONT_COLORS = {
	GameFontNormal = { 1, 1, 1, 0.88 }, GameFontNormalLarge = { 1, 1, 1, 1 }, GameFontNormalSmall = "accent",
	GameFontHighlight = { 1, 1, 1, 0.94 }, GameFontHighlightSmall = { 1, 1, 1, 0.94 },
	GameFontDisable = { 1, 1, 1, 0.56 }, GameFontDisableSmall = { 1, 1, 1, 0.65 },
}

-- Die Farbe für alles Hervorgehobene: klassisch Gold, modern die Akzentfarbe.
function skin.accent(alpha)
	local color = skin.modern and skin.ACCENT or skin.GOLD
	if alpha then return color[1], color[2], color[3], alpha end
	return color[1], color[2], color[3]
end

-- Liest die Akzentfarbe von EllesmereUI, falls es geladen ist.
function skin.readTheme()
	local eui = _G.EllesmereUI
	if type(eui) == "table" and type(eui.GetAccentColor) == "function" then
		local ok, r, g, b = pcall(eui.GetAccentColor)
		if ok and type(r) == "number" and type(g) == "number" and type(b) == "number" then skin.ACCENT = { r, g, b } end
	end
end

-- Schrift des Fensters: "auto" (die von EllesmereUI, sonst die des Spiels),
-- "game" oder der Name einer bei LibSharedMedia angemeldeten Schrift.
-- Liefert die Schriftdatei, nil heißt: die Schrift des Spiels.
function skin.resolveFace()
	local choice = ns.db and ns.db.optionsFont or "auto"
	if choice == "game" then return nil end
	if choice == "auto" then
		local eui = _G.EllesmereUI
		if type(eui) == "table" and type(eui.GetFontPath) == "function" then
			local ok, path = pcall(eui.GetFontPath)
			if ok and type(path) == "string" and path ~= "" then return path end
		end
		return nil
	end
	local media = LibStub and LibStub("LibSharedMedia-3.0", true)
	if media then
		local ok, path = pcall(media.Fetch, media, "font", choice, true)
		if ok and type(path) == "string" and path ~= "" then return path end
	end
	return choice:find("[\\/]") and choice or nil
end

-- Schriftart und Farbe eines eigenen Schriftobjekts
function skin.styleFont(name)
	local entry = skin.fontObjects[name]
	if not entry then return end
	local path, size, flags = entry.base:GetFont()
	if type(path) == "string" and type(size) == "number" then
		-- Only change the addon's copies. Respect larger accessibility fonts.
		local minimum = name:find("Small") and 12 or name:find("Large") and 16 or 13
		size = math.max(size, minimum)
		local face = skin.face
		local ok = face and pcall(entry.font.SetFont, entry.font, face, size, flags or "")
		if not (ok and entry.font:GetFont()) then pcall(entry.font.SetFont, entry.font, path, size, flags or "") end
	end
	local color = skin.modern and skin.FONT_COLORS[name]
	if color == "accent" then
		entry.font:SetTextColor(skin.accent())
	elseif color then
		entry.font:SetTextColor(color[1], color[2], color[3], color[4])
	end
end

-- Die Texte des Fensters hängen an eigenen Schriftobjekten (Kopien derer des
-- Spiels). So lässt sich ihre Schriftart wechseln, ohne das Spiel zu verändern.
-- Liefert den Namen des eigenen Objekts; wo das nicht geht, den des Spiels.
function skin.font(name)
	local own = skin.fonts[name]
	if own ~= nil then return own or name end
	skin.fonts[name] = false
	local base = _G[name]
	if not (CreateFont and type(base) == "table" and base.GetFont) then return name end
	local ownName = ADDON_NAME .. "Options" .. name
	local ok, font = pcall(CreateFont, ownName)
	if not ok or type(font) ~= "table" or not font.CopyFontObject then return name end
	font:CopyFontObject(base)
	skin.fontObjects[name] = { font = font, base = base }
	skin.fonts[name] = ownName
	skin.styleFont(name)
	return ownName
end

-- Übernimmt die gewählte Schrift für alle Texte des Fensters, sofort.
function skin.applyFace()
	skin.face = skin.resolveFace()
	for name in pairs(skin.fontObjects) do skin.styleFont(name) end
end

function skin.fill(frame, layer, r, g, b, a)
	local texture = frame:CreateTexture(nil, layer)
	texture:SetAllPoints(frame)
	texture:SetColorTexture(r, g, b, a)
	return texture
end

-- Ein Rand um "target" (sonst um den Rahmen selbst)
function skin.edge(frame, r, g, b, a, target, thickness)
	target = target or frame
	thickness = thickness or 1
	local edges = {}
	for index, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
		local line = frame:CreateTexture(nil, "BORDER")
		line:SetColorTexture(r, g, b, a)
		if side == "TOP" or side == "BOTTOM" then
			line:SetHeight(thickness)
			line:SetPoint(side .. "LEFT", target, side .. "LEFT", 0, 0)
			line:SetPoint(side .. "RIGHT", target, side .. "RIGHT", 0, 0)
		else
			line:SetWidth(thickness)
			line:SetPoint("TOP" .. side, target, "TOP" .. side, 0, 0)
			line:SetPoint("BOTTOM" .. side, target, "BOTTOM" .. side, 0, 0)
		end
		edges[index] = line
	end
	return edges
end

-- "follower" erscheint und verschwindet zusammen mit "region".
function skin.follow(region, follower)
	local show, hide, setShown = region.Show, region.Hide, region.SetShown
	region.Show = function(self) show(self); follower:Show() end
	region.Hide = function(self) hide(self); follower:Hide() end
	region.SetShown = function(self, shown) setShown(self, shown); follower:SetShown(shown and true or false) end
end

-- Listen zum Auswählen. Klassisch öffnet sie das Spiel; modern ist es eine
-- eigene flache Liste unter dem Knopf, mit Mausrad bei vielen Einträgen. Der
-- Aufruf ist derselbe wie MenuUtil.CreateContextMenu.
skin.MENU_ROWS, skin.MENU_ROW_H = 16, 24

function skin.contextMenu(owner, generator)
	if not skin.modern then return MenuUtil.CreateContextMenu(owner, generator) end
	local entries, root = {}, {}
	function root:SetScrollMode() end
	function root:CreateRadio(text, isSelected, setSelected)
		entries[#entries + 1] = { text = text, checked = isSelected, pick = setSelected }
	end
	generator(owner, root)
	skin.showMenu(owner, entries)
end

function skin.showMenu(owner, entries)
	local menu = skin.menu
	if not menu then
		menu = CreateFrame("Frame", FRAME_NAME .. "Menu", UIParent)
		menu:SetFrameStrata("FULLSCREEN_DIALOG")
		menu:SetClampedToScreen(true)
		menu:EnableMouse(true)
		menu:Hide()
		skin.fill(menu, "BACKGROUND", skin.BG[1], skin.BG[2], skin.BG[3], 0.98)
		skin.edge(menu, 1, 1, 1, 0.22)
		-- ein Klick neben die Liste schließt sie
		local catcher = CreateFrame("Button", nil, menu)
		catcher:SetFrameStrata("FULLSCREEN")
		catcher:SetAllPoints(UIParent)
		catcher:SetScript("OnClick", function() menu:Hide() end)
		menu.catcher = catcher
		menu.scrollBar = menu:CreateTexture(nil, "ARTWORK")
		menu.scrollBar:SetWidth(2)
		menu.scrollBar:SetColorTexture(skin.accent(0.8))
		menu.measure = menu:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlightSmall"))
		menu.measure:Hide()
		menu.rows = {}
		for index = 1, skin.MENU_ROWS do
			local row = CreateFrame("Button", nil, menu)
			row:SetHeight(skin.MENU_ROW_H)
			row:SetPoint("TOPLEFT", menu, "TOPLEFT", 1, -4 - (index - 1) * skin.MENU_ROW_H)
			row:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -5, -4 - (index - 1) * skin.MENU_ROW_H)
			skin.fill(row, "HIGHLIGHT", 1, 1, 1, 0.08)
			row.bar = row:CreateTexture(nil, "ARTWORK")
			row.bar:SetColorTexture(skin.accent(1))
			row.bar:SetWidth(2)
			row.bar:SetPoint("TOPLEFT", row, "TOPLEFT", 0, 0)
			row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 0, 0)
			row.label = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlightSmall"))
			row.label:SetPoint("LEFT", row, "LEFT", 10, 0)
			row.label:SetPoint("RIGHT", row, "RIGHT", -4, 0)
			row.label:SetJustifyH("LEFT")
			if row.label.SetWordWrap then row.label:SetWordWrap(false) end
			row:SetScript("OnClick", function(self)
				local entry = self.entry
				menu:Hide()
				if entry and entry.pick then entry.pick() end
			end)
			menu.rows[index] = row
		end
		function menu:Fill()
			local count = #self.entries
			self.offset = math.max(0, math.min(self.offset or 0, count - skin.MENU_ROWS))
			for index, row in ipairs(self.rows) do
				local entry = self.entries[index + self.offset]
				row.entry = entry
				row:SetShown(entry ~= nil)
				if entry then
					local chosen = entry.checked ~= nil and entry.checked() and true or false
					row.chosen = chosen
					row.label:SetText(entry.text)
					row.bar:SetShown(chosen)
					if chosen then row.label:SetTextColor(skin.accent()) else row.label:SetTextColor(1, 1, 1, 0.84) end
				end
			end
			-- bei mehr Einträgen, als hineinpassen: ein Strich rechts zeigt, wo man steht
			local visible = math.min(count, skin.MENU_ROWS)
			self.scrollBar:SetShown(count > visible)
			if count > visible then
				local room = visible * skin.MENU_ROW_H
				local thumb = math.max(12, room * visible / count)
				self.scrollBar:SetHeight(thumb)
				self.scrollBar:ClearAllPoints()
				self.scrollBar:SetPoint("TOPRIGHT", self, "TOPRIGHT", -2, -4 - (room - thumb) * self.offset / (count - visible))
			end
		end
		if menu.EnableMouseWheel then menu:EnableMouseWheel(true) end
		menu:SetScript("OnMouseWheel", function(self, delta)
			self.offset = (self.offset or 0) - (delta or 0) * 3
			self:Fill()
		end)
		if UISpecialFrames then tinsert(UISpecialFrames, FRAME_NAME .. "Menu") end -- schließt mit Escape
		skin.menu = menu
	end
	-- ein zweiter Klick auf denselben Pfeil schließt die Liste wieder
	if menu:IsShown() and menu.owner == owner then
		menu:Hide()
		return
	end
	menu.owner, menu.entries, menu.offset = owner, entries, 0
	menu:SetFrameLevel(owner:GetFrameLevel()+16)
	for index, entry in ipairs(entries) do
		if entry.checked ~= nil and entry.checked() then menu.offset = index - math.floor(skin.MENU_ROWS / 2) end
	end
	-- so groß wie das Fenster gerade ist
	local ownScale = owner.GetEffectiveScale and owner:GetEffectiveScale()
	local baseScale = UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()
	if type(ownScale) == "number" and type(baseScale) == "number" and baseScale > 0 and ownScale > 0 then menu:SetScale(ownScale / baseScale) end
	local width = 0
	for _, entry in ipairs(entries) do
		local text = tostring(entry.text or "")
		menu.measure:SetText(text)
		local measured = menu.measure.GetStringWidth and menu.measure:GetStringWidth()
		width = math.max(width, type(measured) == "number" and measured > 0 and measured or #text * 7)
	end
	local ownerWidth = owner.GetWidth and owner:GetWidth()
	if type(ownerWidth) ~= "number" then ownerWidth = 0 end
	local height = math.min(#entries, skin.MENU_ROWS) * skin.MENU_ROW_H + 8
	menu:SetSize(math.max(180, ownerWidth, math.min(420, math.ceil(width) + 30)), height)
	menu:ClearAllPoints()
	local bottom = owner.GetBottom and owner:GetBottom()
	local top = owner.GetTop and owner:GetTop()
	local screen = UIParent:GetHeight()
	if type(bottom) == "number" and type(top) == "number" and bottom < height + 2
		and type(screen) == "number" and type(baseScale) == "number" and type(ownScale) == "number"
		and ownScale > 0 and screen * baseScale / ownScale - top > bottom then
		menu:SetPoint("BOTTOMLEFT", owner, "TOPLEFT", 0, 2)
	else
		menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, -2)
	end
	menu:Fill()
	menu:Show()
end

-- Knopf: dunkle Fläche mit feinem Rand, die Schrift wird beim Überfahren heller
function skin.button(parent)
	local button = CreateFrame("Button", nil, parent)
	button.plate = skin.fill(button, "BACKGROUND", skin.PLATE[1], skin.PLATE[2], skin.PLATE[3], 0.75)
	button.edges = skin.edge(button, 1, 1, 1, 0.24)
	local hover = skin.fill(button, "HIGHLIGHT", 1, 1, 1, 0.07)
	pcall(button.SetHighlightTexture, button, hover)
	button:SetNormalFontObject(skin.font("GameFontNormal"))
	button:SetHighlightFontObject(skin.font("GameFontHighlight"))
	button:SetDisabledFontObject(skin.font("GameFontDisable"))
	if button.SetPushedTextOffset then button:SetPushedTextOffset(1, -1) end
	return button
end

-- Auswahl-Knopf als Dropdown: der Wert steht linksbündig im Kasten, rechts ein
-- Pfeil. "arrow" ist die Fläche, die die Liste öffnet; ohne sie öffnet der
-- ganze Knopf die Liste und der Pfeil ist nur Zeichen.
function skin.asDropdown(button, arrow)
	if not (skin.modern and button.plate) then return button end
	button.isDropdown = true
	local text = button.GetFontString and button:GetFontString()
	if not text then
		text = button:CreateFontString(nil, "ARTWORK", skin.font("GameFontNormal"))
		if button.SetFontString then button:SetFontString(text) end
	end
	text:ClearAllPoints()
	text:SetPoint("LEFT", button, "LEFT", 8, 0)
	text:SetPoint("RIGHT", button, "RIGHT", -26, 0)
	text:SetJustifyH("LEFT")
	if text.SetWordWrap then text:SetWordWrap(false) end
	local holder = arrow or button
	local chevron = holder:CreateTexture(nil, "ARTWORK")
	chevron:SetSize(12, 12)
	if arrow then
		chevron:SetPoint("CENTER", arrow, "CENTER", 0, -1)
	else
		chevron:SetPoint("RIGHT", button, "RIGHT", -5, -1)
	end
	chevron:SetTexture("Interface\\Buttons\\Arrow-Down-Up")
	if chevron.SetDesaturated then chevron:SetDesaturated(true) end
	chevron:SetVertexColor(1, 1, 1, 0.7)
	holder.chevron = chevron
	button.chevron = chevron
	return button
end

-- Reiter: nur Schrift, der gewählte bekommt seinen Strich darunter
function skin.asTab(button)
	if not button.plate then return button end
	button.isTab = true
	button.plate:SetAlpha(0)
	for _, line in ipairs(button.edges) do line:SetAlpha(0) end
	return button
end

function skin.check(parent)
	local check = CreateFrame("CheckButton", nil, parent)
	local box = check:CreateTexture(nil, "BACKGROUND")
	box:SetPoint("TOPLEFT", check, "TOPLEFT", 4, -4)
	box:SetPoint("BOTTOMRIGHT", check, "BOTTOMRIGHT", -4, 4)
	box:SetColorTexture(skin.BOX[1], skin.BOX[2], skin.BOX[3], 1)
	check.box = box
	check.edges = skin.edge(check, 1, 1, 1, 0.22, box)
	local hover = check:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints(box)
	hover:SetColorTexture(1, 1, 1, 0.1)
	local mark = check:CreateTexture(nil, "ARTWORK")
	mark:SetPoint("TOPLEFT", box, "TOPLEFT", 3, -3)
	mark:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", -3, 3)
	mark:SetColorTexture(skin.accent(1))
	mark:Hide()
	check.mark = mark
	-- Der Haken folgt dem Zustand von Hand: So hängt er an keiner Vorlage.
	local setChecked = check.SetChecked
	check.SetChecked = function(self, value)
		setChecked(self, value)
		mark:SetShown(value and true or false)
	end
	check:SetScript("PostClick", function(self) mark:SetShown(self:GetChecked() and true or false) end)
	return check
end

-- Regler: schmale Spur, links vom Griff in der Akzentfarbe gefüllt
function skin.slider(name, parent)
	local slider = CreateFrame("Slider", name, parent)
	if slider.SetOrientation then slider:SetOrientation("HORIZONTAL") end
	slider:EnableMouse(true)
	local track = slider:CreateTexture(nil, "BACKGROUND")
	track:SetHeight(4)
	track:SetPoint("LEFT", slider, "LEFT", 0, 0)
	track:SetPoint("RIGHT", slider, "RIGHT", 0, 0)
	track:SetColorTexture(1, 1, 1, 0.16)
	slider.track = track
	local thumb = slider:CreateTexture(nil, "OVERLAY")
	thumb:SetSize(10, 14)
	thumb:SetColorTexture(skin.accent(1))
	if pcall(slider.SetThumbTexture, slider, thumb) then
		local fill = slider:CreateTexture(nil, "ARTWORK")
		fill:SetHeight(4)
		fill:SetPoint("LEFT", track, "LEFT", 0, 0)
		fill:SetPoint("RIGHT", thumb, "CENTER", 0, 0)
		fill:SetColorTexture(skin.accent(0.75))
		slider.fillBar = fill
	else
		thumb:Hide()
		pcall(slider.SetThumbTexture, slider, "Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
	end
	return slider
end

function skin.editBox(parent)
	local box = CreateFrame("EditBox", nil, parent)
	if box.SetFontObject then box:SetFontObject(skin.font("GameFontHighlight")) end
	skin.fill(box, "BACKGROUND", skin.INPUT[1], skin.INPUT[2], skin.INPUT[3], 0.85)
	skin.edge(box, 1, 1, 1, 0.14)
	if box.SetTextInsets then box:SetTextInsets(5, 5, 0, 0) end
	return box
end

-- Ein eigenes Fenster (Raid-Einkauf, Buff-Leiste) dockt als Seite im Optionsfenster an (host) oder
-- steht wieder frei in der Bildschirmmitte (host = nil).
function skin.dock(window, host)
	window.host = host
	window:ClearAllPoints()
	if host then
		window:SetParent(host)
		window:SetPoint("TOPLEFT", host, "TOPLEFT", 0, -4)
		window:SetFrameStrata(host:GetFrameStrata() or "MEDIUM")
		if window.SetToplevel then window:SetToplevel(false) end
	else
		window:SetParent(UIParent)
		window:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
		window:SetFrameStrata("DIALOG")
		if window.SetToplevel then window:SetToplevel(true) end
	end
	if window.modernClose then window.modernClose:SetShown(host == nil) end
end

-- Das Fenster selbst: dunkle Fläche, schmale Titelzeile, eigener Knopf zum Schließen
function skin.window(window)
	skin.fill(window, "BACKGROUND", skin.BG[1], skin.BG[2], skin.BG[3], 0.97)
	skin.edge(window, 0, 0, 0, 1)
	local bar = window:CreateTexture(nil, "BORDER")
	bar:SetColorTexture(0, 0, 0, 0.35)
	bar:SetPoint("TOPLEFT", window, "TOPLEFT", 1, -1)
	bar:SetPoint("TOPRIGHT", window, "TOPRIGHT", -1, -1)
	bar:SetHeight(23)
	local rule = window:CreateTexture(nil, "ARTWORK")
	rule:SetColorTexture(skin.accent(0.5))
	rule:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
	rule:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 0)
	rule:SetHeight(1)
	local close = skin.button(window)
	close:SetSize(22, 18)
	close:SetPoint("TOPRIGHT", window, "TOPRIGHT", -4, -3)
	close:SetText("X")
	close:SetScript("OnClick", function() window:Hide() end)
	window.modernClose = close
end

-- Hintergrundgrafik des modernen Fensters: eine gemalte Fläche, darüber ein
-- weicher Schein in der Akzentfarbe (oben in den Ecken und unter der Titelzeile).
-- Sie liegt unter allem anderen und lässt sich abschalten.
function skin.addArt(window, contentLeft)
	local folder = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Window\\"
	local art = {}
	local panel = window:CreateTexture(nil, "BACKGROUND", nil, 1)
	panel:SetPoint("TOPLEFT", window, "TOPLEFT", 1, -1)
	panel:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -1, 1)
	panel:SetTexture(folder .. "panel.png")
	art[#art + 1] = panel
	window.artPanel = panel
	local r, g, b = skin.accent()
	local function glow(file, alpha, width, height)
		local texture = window:CreateTexture(nil, "BACKGROUND", nil, 2)
		texture:SetTexture(folder .. file)
		texture:SetBlendMode("ADD")
		texture:SetVertexColor(r, g, b, alpha)
		texture:SetSize(width, height)
		art[#art + 1] = texture
		return texture
	end
	glow("glow_corner.png", 0.22, 420, 300):SetPoint("TOPLEFT", window, "TOPLEFT", 1, -1)
	local right = glow("glow_corner.png", 0.3, 560, 380)
	right:SetPoint("TOPRIGHT", window, "TOPRIGHT", -1, -1)
	right:SetTexCoord(1, 0, 0, 1) -- gespiegelt: hell in der rechten oberen Ecke
	local band = glow("glow_band.png", 0.16, 10, 90)
	band:SetPoint("TOPLEFT", window, "TOPLEFT", contentLeft, -25)
	band:SetPoint("TOPRIGHT", window, "TOPRIGHT", -1, -25)
	window.art = art
	skin.showArt(window)
end

function skin.showArt(window)
	local on = ns.db and ns.db.optionsArt == true
	for _, texture in ipairs(window.art or {}) do texture:SetShown(on) end
end

-- Einklappen: Das Fenster verschwindet hinter einer kleinen Leiste mit dem
-- Symbol des Addons, einem Knopf zum Aufklappen und einem zum Schließen. So
-- sieht man das Spiel und hat die Einstellungen mit einem Klick wieder.
-- Liefert den Knopf oben rechts im Fenster. makeButton(parent, text, width, onClick)
-- baut einen Knopf im Aussehen des Fensters.
-- Für das Einklappen: die Vorschau des gewählten Alarms wieder zeigen oder wegnehmen.
-- (Eigene Funktionen, weil der Aufbau des Fensters an der Grenze von 60 Upvalues liegt.)
function skin.keepPreview()
	if activePage == "alerts" and selected then ns.setMoving(selected) end
end
function skin.dropPreview()
	ns.setMoving(nil)
end

-- onCollapsed() läuft, wenn die Leiste steht, onClosed(), wenn auch sie geschlossen wird.
function skin.addCollapse(window, makeButton, onCollapsed, onClosed)
	local mini = CreateFrame("Frame", FRAME_NAME .. "Mini", UIParent)
	mini:SetSize(128, 44)
	mini:SetFrameStrata("DIALOG")
	mini:SetClampedToScreen(true)
	mini:EnableMouse(true)
	mini:SetMovable(true)
	mini:RegisterForDrag("LeftButton")
	mini:SetScript("OnDragStart", mini.StartMoving)
	mini:SetScript("OnDragStop", mini.StopMovingOrSizing)
	mini:Hide()
	skin.fill(mini, "BACKGROUND", skin.BG[1], skin.BG[2], skin.BG[3], 0.95)
	skin.edge(mini, 1, 1, 1, 0.2)
	local function expand()
		mini:Hide()
		window:Show()
	end
	local icon = CreateFrame("Button", nil, mini)
	icon:SetSize(34, 34)
	icon:SetPoint("LEFT", mini, "LEFT", 6, 0)
	icon.picture = icon:CreateTexture(nil, "ARTWORK")
	icon.picture:SetAllPoints(icon)
	icon.picture:SetTexture("Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\icon.png")
	icon:SetScript("OnClick", expand)
	mini.icon = icon
	mini.expandButton = makeButton(mini, "+", 34, expand)
	mini.expandButton:ClearAllPoints()
	mini.expandButton:SetPoint("LEFT", icon, "RIGHT", 8, 0)
	mini.closeButton = makeButton(mini, "X", 34, function()
		mini:Hide()
		if onClosed then onClosed() end
	end)
	mini.closeButton:ClearAllPoints()
	mini.closeButton:SetPoint("LEFT", mini.expandButton, "RIGHT", 4, 0)
	window.mini = mini

	local function collapse()
		-- Die Leiste steht dort, wo die rechte obere Ecke des Fensters war.
		local right, top = window.GetRight and window:GetRight(), window.GetTop and window:GetTop()
		mini:SetScale(window.scale or 1)
		window:Hide()
		if not mini.placed then
			mini:ClearAllPoints()
			if type(right) == "number" and type(top) == "number" then
				mini:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", right, top)
			else
				mini:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -260, -120)
			end
		end
		mini.placed = true
		mini:Show()
		if onCollapsed then onCollapsed() end
	end
	local button
	if skin.modern then
		button = makeButton(window, "-", 22, collapse)
		button:SetHeight(18)
		button:ClearAllPoints()
		button:SetPoint("RIGHT", window.modernClose, "LEFT", -4, 0)
	else
		-- klassisch: der kleine Knopf des Spiels zum Verkleinern, links neben dem Schließen
		button = CreateFrame("Button", nil, window)
		local close = type(window.CloseButton) == "table" and window.CloseButton or nil
		local size = close and close.GetWidth and close:GetWidth()
		size = (type(size) == "number" and size > 0) and size or 24
		button:SetSize(size, size)
		if close then
			button:SetPoint("RIGHT", close, "LEFT", 4, 0)
		else
			button:SetPoint("TOPRIGHT", window, "TOPRIGHT", -26, 0)
		end
		button:SetNormalTexture("Interface\\Buttons\\UI-Panel-SmallerButton-Up")
		button:SetPushedTexture("Interface\\Buttons\\UI-Panel-SmallerButton-Down")
		button:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
		button:SetScript("OnClick", collapse)
	end
	window.collapseButton = button
	return button
end

-- Setzt den Maßstab des Fensters; die linke obere Ecke bleibt, wo sie ist.
function skin.applyScale(window, scale)
	scale = tonumber(scale) or 1
	scale = math.max(skin.SCALE_MIN, math.min(skin.SCALE_MAX, scale))
	local old = window.GetScale and window:GetScale()
	local left, top = window.GetLeft and window:GetLeft(), window.GetTop and window:GetTop()
	window:SetScale(scale)
	if type(old) == "number" and old > 0 and old ~= scale and type(left) == "number" and type(top) == "number" then
		window:ClearAllPoints()
		window:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * old / scale, top * old / scale)
	end
	window.scale = scale
	return scale
end

-- Griff unten rechts: Ziehen macht das Fenster größer oder kleiner.
function skin.addGrip(window, width, height, onDone)
	local grip = CreateFrame("Button", nil, window)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -3, 3)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	grip:SetFrameLevel((window:GetFrameLevel() or 0) + 20)
	if grip.RegisterForClicks then grip:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
	-- Wohin die Ecke gezogen wurde, als Maßstab: die größere der beiden Richtungen
	function grip.scaleAt(x, y, cornerX, cornerY, parentScale)
		local wanted = math.max((x - cornerX) / width, (cornerY - y) / height) / parentScale
		return math.floor(wanted * 100 + 0.5) / 100
	end
	grip:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" or not GetCursorPosition then return end
		local parentScale = UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()
		local left, top, own = window:GetLeft(), window:GetTop(), window:GetScale()
		if not (type(parentScale) == "number" and parentScale > 0 and type(left) == "number" and type(top) == "number" and type(own) == "number") then return end
		local cornerX, cornerY = left * own * parentScale, top * own * parentScale
		self.dragging = true
		self:SetScript("OnUpdate", function()
			local x, y = GetCursorPosition()
			local wanted = self.scaleAt(x, y, cornerX, cornerY, parentScale)
			if wanted ~= window.scale then skin.applyScale(window, wanted) end
		end)
	end)
	grip:SetScript("OnMouseUp", function(self, button)
		self:SetScript("OnUpdate", nil)
		if button == "RightButton" then skin.applyScale(window, 1) end
		if self.dragging or button == "RightButton" then onDone(window.scale) end
		self.dragging = false
	end)
	grip:SetScript("OnHide", function(self)
		if self.dragging then
			self:SetScript("OnUpdate", nil)
			self.dragging = false
			onDone(window.scale)
		end
	end)
	window.grip = grip
	return grip
end

-------------------------------------------------------------------------------
-- Bausteine
-------------------------------------------------------------------------------

local function addText(parent, text, font, x, y, width)
	local fontString = parent:CreateFontString(nil, "ARTWORK", font or skin.font("GameFontHighlightSmall"))
	fontString:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	fontString:SetJustifyH("LEFT")
	if width then
		fontString:SetWidth(width)
		if fontString.SetWordWrap then fontString:SetWordWrap(true) end
	end
	fontString:SetText(text)
	return fontString
end

local function addHeader(parent, text, x, y, width)
	local header = addText(parent, text, skin.font("GameFontNormal"), x, y)
	local line = parent:CreateTexture(nil, "ARTWORK")
	if skin.modern then -- modern: gedämpfte Überschrift über einer feinen Linie
		header:SetTextColor(1, 1, 1, 0.85)
		line:SetColorTexture(1, 1, 1, 0.1)
	else
		line:SetColorTexture(skin.accent(0.35))
	end
	line:SetSize(width, 1)
	line:SetPoint("TOPLEFT", header, "TOPLEFT", 0, -16) -- wandert mit der Überschrift
	header.line = line
	return header
end

local function addButton(parent, text, width, x, y, onClick)
	local button = skin.modern and skin.button(parent) or CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	button:SetSize(width, 22)
	button.width = width
	button:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	button:SetText(text)
	button:SetScript("OnClick", onClick)
	return button
end

-- Der gewählte Reiter und die gewählte Bildgruppe leuchten mit heller Schrift.
-- Ausgegraut heißt im Fenster sonst "geht gerade nicht", das passt nicht dazu.
local function markChosen(button, chosen)
	button.chosen = chosen and true or false
	if button.plate and not button.isTab then -- modern: der gewählte Knopf bekommt einen Rand in der Akzentfarbe
		local r, g, b = skin.accent()
		for _, line in ipairs(button.edges) do
			if chosen then line:SetColorTexture(r, g, b, 0.9) else line:SetColorTexture(1, 1, 1, 0.24) end
		end
		button.plate:SetColorTexture(skin.PLATE[1], skin.PLATE[2], skin.PLATE[3], chosen and 1 or 0.75)
	end
	if chosen then
		if button.LockHighlight and not button.isTab then button:LockHighlight() end
		if button.SetNormalFontObject then button:SetNormalFontObject(skin.font("GameFontHighlight")) end
	else
		if button.UnlockHighlight then button:UnlockHighlight() end
		if button.SetNormalFontObject then button:SetNormalFontObject(skin.font("GameFontNormal")) end
	end
end

-- Kleiner Pfeil rechts an einem Umschalt-Knopf: Der Knopf schaltet weiter wie
-- bisher, der Pfeil öffnet alle Möglichkeiten als Liste. Er hängt am Knopf und
-- verschwindet mit ihm. choices() liefert { { key, name }, ... }.
local function addDropdown(button, choices, current, choose)
	local arrow
	local function openList(owner)
		if not skin.modern and not (MenuUtil and MenuUtil.CreateContextMenu) then return end
		pcall(skin.contextMenu, owner, function(_, root)
			for _, choice in ipairs(choices()) do
				root:CreateRadio(choice[2], function() return current() == choice[1] end, function() choose(choice[1]) end)
			end
		end)
	end
	if skin.modern then
		-- modern: ein Kasten wie ein Dropdown. Der Wert steht links, rechts der Pfeil;
		-- ein Klick irgendwo darauf öffnet die Liste.
		button:SetWidth(button.width or 160)
		arrow = CreateFrame("Button", nil, button)
		arrow:SetWidth(22)
		arrow:SetPoint("TOPRIGHT", button, "TOPRIGHT", 0, 0)
		arrow:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
		skin.fill(arrow, "HIGHLIGHT", 1, 1, 1, 0.1)
		skin.asDropdown(button, arrow)
		-- Bisher schaltete ein Klick auf den Knopf zum nächsten Wert weiter. Das bleibt
		-- als "button.step" erhalten; skin.valueClickCycles holt es zurück.
		local step = button.GetScript and button:GetScript("OnClick")
		button.step = step
		button:SetScript("OnClick", function(self, ...)
			if skin.valueClickCycles and step then return step(self, ...) end
			openList(button)
		end)
	else
		button:SetWidth((button.width or 160) - 24)
		arrow = CreateFrame("Button", nil, button)
		arrow:SetSize(22, 22)
		arrow:SetPoint("LEFT", button, "RIGHT", 2, 0)
		arrow:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
		arrow:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Down")
		arrow:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
	end
	arrow:SetScript("OnClick", function(self) openList(skin.modern and button or self) end)
	arrow:SetScript("OnEnter", function(self)
		if not GameTooltip then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(L["Choose from a list"], 1, 0.82, 0)
		GameTooltip:Show()
	end)
	arrow:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	if not skin.modern and not (MenuUtil and MenuUtil.CreateContextMenu) then arrow:Hide() end
	button.dropdown = arrow
	return arrow
end

-- Liste für addDropdown aus einer Reihenfolge und den Namen dazu
local function choicesOf(order, names)
	return function()
		local list = {}
		for _, key in ipairs(order) do list[#list + 1] = { key, names[key] } end
		return list
	end
end

-- kind: nur für diese Alarm-Art sichtbar (nil = immer). Ein Widget mit "hideFor"
-- ist bei genau dieser Alarm-Art ausgeblendet.
local function addSlider(parent, key, labelText, x, y, minimum, maximum, step, formatValue, get, set, kind)
	local name = FRAME_NAME .. key
	local slider = skin.modern and skin.slider(name, parent) or CreateFrame("Slider", name, parent, "OptionsSliderTemplate")
	slider:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	slider:SetSize(170, 17)
	slider:SetMinMaxValues(minimum, maximum)
	slider:SetValueStep(step)
	if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
	-- Die Beschriftungen der Vorlage leeren, wir nutzen eine eigene Zeile.
	for _, part in ipairs({ "Low", "High", "Text" }) do
		local region = slider[part] or _G[name .. part]
		if type(region) == "table" and region.SetText then region:SetText("") end
	end
	local label = parent:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlightSmall"))
	label:SetPoint("BOTTOMLEFT", slider, "TOPLEFT", 0, 3)
	slider.label = label
	slider.tipTitle = labelText
	slider.kind = kind
	local list, onChanged = sink.list, sink.changed

	local function show(value)
		label:SetText(labelText .. ": " .. formatValue(value))
		if slider.input then slider.input:Refresh() end
	end
	slider:SetScript("OnValueChanged", function(self, value)
		if self.refreshing then return end
		value = math.floor(value / step + 0.5) * step
		if value == get() then return end
		set(value)
		show(value)
		onChanged()
	end)
	slider.Refresh = function(self)
		self.refreshing = true
		self:SetValue(get())
		self.refreshing = false
		show(get())
	end
	list[#list + 1] = slider
	return slider
end

local function addCheck(parent, text, x, y, get, set, kind)
	local check = skin.modern and skin.check(parent) or CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	check:SetSize(24, 24)
	check:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	local label = parent:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlightSmall"))
	label:SetPoint("LEFT", check, "RIGHT", 2, 0)
	label:SetText(text)
	check.label = label
	check.kind = kind
	check:SetScript("OnClick", function(self)
		set(self:GetChecked() and true or false)
	end)
	check.Refresh = function(self) self:SetChecked(get() and true or false) end
	sink.list[#sink.list + 1] = check
	return check
end

local function addEditBox(parent, width, x, y, onEnter)
	local box = skin.modern and skin.editBox(parent) or CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	box:SetSize(width, 20)
	box:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 4, y)
	box:SetAutoFocus(false)
	box:SetScript("OnEnterPressed", function(self)
		onEnter(self, (self:GetText() or ""):match("^%s*(.-)%s*$"))
		self:ClearFocus()
	end)
	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	return box
end

-- Entwürfe nur beim selben Alarm/Vorrat behalten. Escape liest den gespeicherten Wert.
function view.bindEdit(box, read, owner)
	box.Refresh = function(self, force)
		local current = owner and owner() or cur()
		if self.editOwner ~= current then
			self.editOwner = current
			self:ClearFocus()
		elseif not force and self.HasFocus and self:HasFocus() then return end
		local value = tostring(read(current) or "")
		if self:GetText() ~= value then self:SetText(value) end
	end
	box:SetScript("OnEscapePressed", function(self)
		self:ClearFocus()
		self:Refresh(true)
	end)
end

local function hideTooltip()
	if GameTooltip then GameTooltip:Hide() end
end

-- Erklärung, die erscheint, wenn die Maus über einem Bedienelement steht. Als
-- Überschrift dient "title", sonst die Beschriftung des Elements.
local function tip(region, body, title)
	region.tipBody = body
	region.tipTitle = title or region.tipTitle
	region:SetScript("OnEnter", function(self)
		if not GameTooltip or not self.tipBody then return end
		local heading = self.tipTitle or (self.label and self.label:GetText()) or (self.GetText and self:GetText()) or ""
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(heading, 1, 0.82, 0)
		GameTooltip:AddLine(self.tipBody, 1, 1, 1, true)
		GameTooltip:Show()
	end)
	region:SetScript("OnLeave", hideTooltip)
	return region
end

-- Feine Schritte per Mausrad, größere mit Umschalt. Nur für die vier Zahlenfelder.
function view.numberInput(parent, field, x, y, label, low, high, slider)
	local function value(s)
		if field == "alpha" then return math.floor(s.alpha * 100 + 0.5) end
		return s[field]
	end
	local function apply(self, number)
		local s = cur()
		if not number or number ~= number or number < low or number > high then
			ns.msg(L["Please enter a number from %d to %d."], low, high)
			self:Refresh(true)
			return
		end
		number = math.floor(number + 0.5)
		if number ~= value(s) then
			if field == "x" or field == "y" then
				ns.movePreview(view.graphicTarget or selected, field == "x" and number or s.x, field == "y" and number or s.y)
			else
				s[field] = field == "alpha" and number / 100 or number
			end
			if slider then slider:Refresh() else view.refreshPosition() end
			changed()
		end
		self:Refresh(true)
	end
	local box = addEditBox(parent, 60, x, y, function(self, text)
		apply(self, tonumber((text:gsub(",", "."))))
	end)
	box.field = field
	view.bindEdit(box, value)
	if slider then slider.input = box else widgets[#widgets + 1] = box end
	local function wheel(_, delta)
		if not delta or delta == 0 then return end
		local step = IsShiftKeyDown and IsShiftKeyDown() and 10 or 1
		apply(box, math.max(low, math.min(high, value(cur()) + (delta > 0 and step or -step))))
	end
	box:EnableMouseWheel(true)
	box:SetScript("OnMouseWheel", wheel)
	local hint = L["Mouse wheel: 1 step. Shift + mouse wheel: 10 steps."]
	tip(box, ("%d – %d\n%s"):format(low, high, hint), label)
	if slider then
		slider:EnableMouseWheel(true)
		slider:SetScript("OnMouseWheel", wheel)
		slider.tipBody = slider.tipBody .. "\n" .. hint
	end
	return box
end

function view.appearanceInputs(parent)
	local size = tip(addSlider(parent, "Size", L["Size"], 4, -44, 16, 1000, 1,
		function(value) return ("%d"):format(value) end,
		function() return cur().size end,
		function(value) cur().size = value end), L["Edge length of the graphic in pixels."])
	view.numberInput(parent, "size", 192, -42, L["Size"], 16, 1000, size)
	addText(parent, "px", nil, 264, -46)
	local alpha = tip(addSlider(parent, "Alpha", L["Opacity"], 4, -90, 5, 100, 1,
		function(value) return ("%d %%"):format(value) end,
		function() return math.floor(cur().alpha * 100 + 0.5) end,
		function(value) cur().alpha = value / 100 end), L["100 % is fully visible, lower values let the game shine through."])
	view.numberInput(parent, "alpha", 192, -88, L["Opacity"], 5, 100, alpha)
	addText(parent, "%", nil, 264, -92)
end

-- Keep the draft and its preview alive while the editor is out of the way.
-- Positions and grid spacing both use UIParent units with the origin at screen center.
function view.positionGrid(mask,finish)
	local tr=ns.Studio.L
	local bar=CreateFrame("Frame",nil,mask)
	bar:SetFrameStrata("TOOLTIP")
	bar:SetPoint("TOP",UIParent,"TOP",0,-22)
	bar:SetSize(608,56)
	skin.fill(bar,"BACKGROUND",.018,.034,.058,.97)
	bar:EnableMouse(true)
	mask.lines,mask.steps={},{}
	local function refresh()
		local db=ns.db
		local step=db.placementStep
		if not mask.steps[step] then step=16 end
		local grid=db.placementGrid~=false
		local snap=grid and db.placementSnap==true
		local dimensions=db.placementMeasures~=false
		markChosen(mask.toggleGrid,grid)
		markChosen(mask.snap,snap)
		markChosen(mask.measures,dimensions)
		for value,button in pairs(mask.steps) do markChosen(button,grid and step==value) end
		local count=0
		if grid then
			local width,height=UIParent:GetWidth(),UIParent:GetHeight()
			local pixel=1/UIParent:GetEffectiveScale()
			local function axis(vertical,length)
				local half=math.floor(length/2/step)
				for i=-half,half do
					count=count+1
					local line=mask.lines[count] or mask:CreateTexture(nil,"BACKGROUND")
					mask.lines[count]=line
					line:ClearAllPoints()
					line:SetSize(vertical and pixel or width,vertical and height or pixel)
					line:SetPoint("CENTER",UIParent,"CENTER",vertical and i*step or 0,vertical and 0 or i*step)
					if i==0 then line:SetColorTexture(.15,.83,1,.95)
					else line:SetColorTexture(.76,.89,1,i%4==0 and .3 or .13) end
					line:Show()
				end
			end
			axis(true,width)
			axis(false,height)
		end
		for i=count+1,#mask.lines do mask.lines[i]:Hide() end
		if mask.root then ns.Studio.Grid(mask.root,snap and step or nil,dimensions) end
	end
	mask.toggleGrid=addButton(bar,tr("Grid","Raster"),77,6,-6,function()
		ns.db.placementGrid=ns.db.placementGrid==false
		refresh()
	end)
	for i,value in ipairs({8,16,32,64}) do
		mask.steps[value]=addButton(bar,tostring(value),41,44+i*43,-6,function()
			ns.db.placementStep,ns.db.placementGrid=value,true
			refresh()
		end)
	end
	mask.snap=addButton(bar,tr("Snap","Einrasten"),110,262,-6,function()
		ns.db.placementSnap=ns.db.placementGrid==false or not ns.db.placementSnap
		ns.db.placementGrid=true
		refresh()
	end)
	mask.measures=addButton(bar,tr("Dimensions","Maße"),112,376,-6,function()
		ns.db.placementMeasures=ns.db.placementMeasures==false
		refresh()
	end)
	mask.done=addButton(bar,tr("Done","Fertig"),110,492,-6,finish)
	local help=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
	help:SetPoint("BOTTOM",bar,"BOTTOM",0,7)
	help:SetText(tr("Width × height in UI units   ·   X/Y from center   ·   Hold Shift for free movement",
		"Breite × Höhe in UI-Einheiten   ·   X/Y ab Mitte   ·   Umschalt für freies Ziehen"))
	mask.refreshGrid=refresh
	mask:SetScript("OnSizeChanged",function() if mask.root then refresh() end end)
end

function view.focusPosition()
	local root=(view.graphicTarget or activePage=="studio") and ns.Studio.preview or ns.state.moving and ns.state.moving.preview
	if not frame or not root or not root:IsShown() or not root.placement or ns.Studio.Locked() then return end
	local mask=view.placementMask
	if not mask then
		mask=CreateFrame("Frame",nil,UIParent)
		view.placementMask=mask
		mask:Hide()
		mask:SetAllPoints(UIParent)
		mask:SetFrameStrata("FULLSCREEN")
		mask:EnableMouse(true)
		mask:EnableMouseWheel(true)
		mask:SetScript("OnMouseWheel",function() end)
		local function finish() mask:Hide() end
		mask:SetScript("OnMouseDown",finish)
		view.positionGrid(mask,finish)
		mask:SetScript("OnHide",function()
			if mask.root then
				ns.Studio.Grid(mask.root,nil,false)
				mask.root:SetFrameStrata("HIGH")
				mask.root=nil
				frame:SetAlpha(mask.alpha or 1)
			end
		end)
		frame:HookScript("OnHide",finish)
		mask:RegisterEvent("PLAYER_REGEN_DISABLED")
		mask:SetScript("OnEvent",finish)
	end
	if mask:IsShown() then return end
	if not root.placement.exitHook then
		root.placement.exitHook=true
		root.placement:HookScript("OnHide",function() if mask.root==root then mask:Hide() end end)
	end
	mask.root,mask.alpha=root,frame:GetAlpha()
	frame:SetAlpha(0)
	mask:Show()
	root:SetFrameStrata("FULLSCREEN_DIALOG")
	mask.refreshGrid()
end

function ns.Proc.makeStackRow(place)
	local tr=ns.Studio.L
	local row=CreateFrame("Frame",nil,place)
	row:SetPoint("TOPLEFT",place,"TOPLEFT",24,-218)
	row:SetSize(642,43)
	local function cur() return place.target.s end
	local function stackAlert()
		local target=place.target
		return target and (target.def.kind=="stacks" or target.def.kind=="combo")
	end
	local function field(key,x,width,label,choices,help)
		addText(row,label,nil,x,0,width)
		local function index()
			for i,pair in ipairs(choices) do if cur()[key]==pair[1] then return i end end
			return 1
		end
		local function selectValue(value)
			cur()[key]=value
			place.save();place.refresh()
		end
		local b=addButton(row,"",width,x,-17,function() selectValue(choices[index()%#choices+1][1]) end)
		addDropdown(b,function() return choices end,function() return choices[index()][1] end,selectValue)
		tip(b,help,label)
		function b:Refresh() self:SetText(choices[index()][2]) end
		return b
	end
	local order={{"original",tr("Original","Original")},{"forward",""},{"reverse",""},
		{"inward",tr("Outside in","Außen nach innen")},{"outward",tr("Center out","Mitte nach außen")}}
	row.order=field("stackOrder",0,212,tr("Fill order","Füllreihenfolge"),order,
		tr("Direction follows the layout. Original keeps the picture's built-in sequence.",
			"Die Richtung folgt der Anordnung. Original behält die vorgegebene Reihenfolge bei."))
	row.finish=field("stackFinish",228,165,tr("Final stack","Letzter Stapel"),
		{{"off",tr("Off","Aus")},{"glow",tr("Glow","Leuchten")},{"pulse",tr("Pulse","Pulsieren")}},
		tr("Highlights only the last piece when the stack threshold is reached.",
			"Hebt beim Erreichen der Stapelschwelle nur das letzte Teil hervor."))
	row.axis=addText(row,"",nil,404,0,238)
	row.sequence=addText(row,"",skin.font("GameFontHighlightSmall"),404,-21,238)
	function row:Refresh()
		if not stackAlert() then self:Hide();return end
		local s=cur()
		local spots=ns.computeSpots(s)
		local points=ns.stackPoints(s,spots[1])
		local parts=points and #points or 1
		local multi=parts>1 or s.perStack and #spots>1
		points=points or spots
		local vertical=ns.stackVertical(points)
		order[2][2]=vertical and tr("Top to bottom","Oben nach unten") or tr("Left to right","Links nach rechts")
		order[3][2]=vertical and tr("Bottom to top","Unten nach oben") or tr("Right to left","Rechts nach links")
		self:SetShown(multi)
		self.order:SetEnabled(multi)
		self.order.dropdown:SetEnabled(multi)
		self.order:Refresh();self.finish:Refresh()
		if not multi then return end
		ns.planStacks(s,spots,parts)
		local indices,labels={},{}
		for i=1,#points do indices[i]=i end
		table.sort(indices,function(i,j) return ns.stackBefore(points,i,j,vertical) end)
		for _,i in ipairs(indices) do
			local rank=parts>1 and (spots[1].partRanks and spots[1].partRanks[i] or i) or spots[i].rank
			labels[#labels+1]=rank==#points and "|cffffc068"..rank.."|r" or tostring(rank)
		end
		self.axis:SetText(vertical and tr("Top to bottom","Von oben nach unten") or tr("Left to right","Von links nach rechts"))
		self.sequence:SetText(table.concat(labels,#points>8 and "  " or "     "))
	end
	return row
end

function view.positionInputs(place, position)
	view.positionMouse=addButton(place,ns.Studio.L("Place with mouse","Mit Maus platzieren"),194,CONTENT_W-354,-224,view.focusPosition)
	addText(place, "X:", nil, 0, -260)
	addText(place, "Y:", nil, 100, -260)
	local x = view.numberInput(place, "x", 16, -256, "X", -4000, 4000)
	local y = view.numberInput(place, "y", 116, -256, "Y", -4000, 4000)
	local function previous()
		local move = (view.graphicTarget or selected).lastMove
		if move and move.settings == cur() and move.toX == cur().x and move.toY == cur().y then return move end
	end
	local undo = addButton(place, L["Undo"], 150, CONTENT_W - 150, -224, function()
		local move = previous()
		if not move then return end
		cur().x, cur().y = move.x, move.y
		local target=view.graphicTarget or selected
		target.lastMove = nil
		view.refreshPosition()
		changed()
	end)
	view.undoMove = undo
	tip(undo, "", L["Position"])
	undo.Refresh = function(self)
		local move = previous()
		self:SetEnabled(move ~= nil)
		self.tipBody = move and ("X %d, Y %d"):format(move.x, move.y) or L["Nothing to undo."]
	end
	widgets[#widgets + 1] = undo
	local center = addButton(place, L["Reset to center"], 170, 200, -255, function()
		if not ns.movePreview(view.graphicTarget or selected, 0, 0) then return end
		view.refreshPosition()
		changed()
	end)
	center.Refresh = function(self) self:SetEnabled(cur().x ~= 0 or cur().y ~= 0) end
	widgets[#widgets + 1] = center
	view.refreshPosition = function()
		x:Refresh(true)
		y:Refresh(true)
		position:Refresh()
		center:Refresh()
		undo:Refresh()
	end
end

-- Spalte, in der die sichtbaren Elemente lückenlos untereinander rücken. Was
-- zu sehen ist, hängt von der Art des Alarms ab; feste Plätze ließen Löcher.
-- Ein Abschnitt ohne sichtbares Element verliert auch seine Überschrift.
local function newFlow(parent, left, width)
	local flow = { sections = {} }
	function flow:section(text)
		local header = addHeader(parent, text, left, 0, width)
		self.sections[#self.sections + 1] = { header = header, items = {} }
		return header
	end
	-- height: Platz, den das Element nach unten braucht. 0 heißt: das nächste
	-- steht in derselben Zeile. indent: Einzug. rise: Luft über dem Element.
	function flow:add(widget, height, indent, rise)
		local items = self.sections[#self.sections].items
		items[#items + 1] = { widget = widget, height = height, indent = indent or 0, rise = rise or 0 }
		return widget
	end
	-- Mehrere Elemente nebeneinander in einer Zeile ("indents": Einzug je Platz).
	-- Fehlt eines, rücken die übrigen nach links auf.
	function flow:row(widgets, height, indents, rise)
		local items = self.sections[#self.sections].items
		items[#items + 1] = { row = widgets, height = height, indents = indents, rise = rise or 0 }
	end
	function flow:arrange()
		local y = 0
		for _, section in ipairs(self.sections) do
			local any = false
			for _, item in ipairs(section.items) do
				if item.row then
					for _, widget in ipairs(item.row) do
						if widget:IsShown() then any = true end
					end
				elseif item.widget:IsShown() then
					any = true
				end
			end
			section.header:SetShown(any)
			section.header.line:SetShown(any)
			if any then
				section.header:ClearAllPoints()
				section.header:SetPoint("TOPLEFT", parent, "TOPLEFT", left, y)
				y = y - 24
				for _, item in ipairs(section.items) do
					if item.row then
						local slot = 0
						for _, widget in ipairs(item.row) do
							if widget:IsShown() then
								slot = slot + 1
								widget:ClearAllPoints()
								widget:SetPoint("TOPLEFT", parent, "TOPLEFT", left + item.indents[slot], y - item.rise)
							end
						end
						if slot > 0 then y = y - item.height end
					elseif item.widget:IsShown() then
						item.widget:ClearAllPoints()
						item.widget:SetPoint("TOPLEFT", parent, "TOPLEFT", left + item.indent, y - item.rise)
						y = y - item.height
					end
				end
				y = y - 14
			end
		end
	end
	return flow
end

-------------------------------------------------------------------------------
-- Textur-Auswahl: Kategorien, Seiten und ein Raster aus Vorschaubildern
-------------------------------------------------------------------------------

-- Bilder, die andere Addons bei LibSharedMedia anmelden (Hintergründe und
-- Leisten). Gewählt wird ihr Pfad, wie bei einem eigenen Pfad: So bleibt er im
-- Profil und im Export lesbar. Wer importiert, braucht das andere Addon auch.
local SHARED_TYPES = { "background", "statusbar" }
local sharedCategory = { name = L["Other addons"], keys = {}, shared = true }
local sharedEntries = {} -- Pfad -> { name, path }

local function refreshShared()
	for index = #sharedCategory.keys, 1, -1 do sharedCategory.keys[index] = nil end
	for path in pairs(sharedEntries) do sharedEntries[path] = nil end
	local media = LibStub and LibStub("LibSharedMedia-3.0", true)
	if not media then return end
	for _, kind in ipairs(SHARED_TYPES) do
		local ok, names = pcall(media.List, media, kind)
		if ok and type(names) == "table" then
			for _, name in ipairs(names) do
				local fetched, path = pcall(media.Fetch, media, kind, name, true)
				if fetched and type(path) == "string" and path ~= "" and name ~= "None" and not sharedEntries[path] then
					sharedEntries[path] = { name = name, path = path }
					sharedCategory.keys[#sharedCategory.keys + 1] = path
				end
			end
		end
	end
end

-- Alle Kategorien des Bild-Browsers: die eigenen und zuletzt die anderer Addons.
local function textureCategories()
	local list = {}
	for index, category in ipairs(ns.TEXTURE_CATEGORIES) do list[index] = category end
	list[#list + 1] = sharedCategory
	return list
end

-- Was ein Eintrag zeigt: eine eigene Grafik oder ein Bild eines anderen Addons.
local function textureEntry(key)
	return key and (ns.TEXTURES[key] or sharedEntries[key]) or nil
end

-- Suchbegriffe dürfen in beliebiger Reihenfolge stehen, auch bei Dateinamen.
local function searchText(text)
	text = (strlower or string.lower)(text)
	if text:find("\195", 1, true) then
		text = text:gsub("Ä", "ae"):gsub("Ö", "oe"):gsub("Ü", "ue")
			:gsub("ä", "ae"):gsub("ö", "oe"):gsub("ü", "ue"):gsub("ß", "ss")
	end
	return text
end

function view.matchesWords(text, query)
	if text:find(query, 1, true) then return true end
	for word in query:gmatch("%S+") do
		if not text:find(word, 1, true) then return false end
	end
	return true
end

-- Jede Kategorie behält ihren letzten Trefferstand. Caches für zusätzliche Medien sind
-- kurzlebig, weil andere Addons auch nach dem Login Bilder anmelden können.
local function pictureKeys(category)
	local query = browser.query
	if not query or query == "" then return category.keys end
	if not category.shared and category.lastQuery == query then
		return category.results
	end
	local keys = {}
	for _, key in ipairs(category.keys) do
		local item = textureEntry(key)
		if item then
			if not item.searchText then
				local name = (item.name or "") .. " " .. key:gsub("_", " ")
				local file = type(item.path) == "string" and item.path:match("[^/\\]+$") or ""
				if item.parts then name=name.." "..item.parts.." stapel stacks teile parts "..item.parts.."x" end
				item.searchText = searchText(name .. " " .. key .. " " .. (file or ""))
			end
			if view.matchesWords(item.searchText, query) then
				keys[#keys + 1] = key
			end
		end
	end
	if not category.shared then
		category.lastQuery, category.results = query, keys
	end
	return keys
end

local function pageCount(categoryIndex)
	return math.max(1, math.ceil(#pictureKeys(textureCategories()[categoryIndex]) / PER_PAGE))
end

-- Kategorie und Seite aufschlagen, auf der die gewählte Textur liegt.
local function locateSelection()
	if browser.owner ~= (view.graphicTarget or selected) or cur().display == "icon" then
		browser.owner, browser.query = view.graphicTarget or selected, ""
		if browser.search then
			browser.search:ClearFocus()
			browser.search:SetText("")
		end
	end
	if browser.query ~= "" then return end
	refreshShared()
	for categoryIndex, category in ipairs(textureCategories()) do
		for position, key in ipairs(category.keys) do
			if key == cur().texture then
				browser.category = categoryIndex
				browser.page = math.ceil(position / PER_PAGE)
				return
			end
		end
	end
end

-- Große Vorschau: Unter der Maus zeigt der Bild-Browser das Bild noch einmal
-- groß neben der Miniatur, in denselben Farben und derselben Überblendung.
local ZOOM = 224
local zoomFrame
-- One reusable, read-only preview. Animate only the hovered multipart picture.
function view.previewParts(frame,key,preset,settings)
	frame:SetScript("OnUpdate",nil)
	frame.parts=frame.parts or {}
	for _,piece in ipairs(frame.parts) do piece:Hide() end
	frame.texture:SetShown(not preset.parts)
	frame:SetHeight(ZOOM+12+(preset.parts and 24 or 0))
	if frame.counter then frame.counter:Hide() end
	frame.total=preset.parts
	local kind=(view.graphicTarget or selected).def.kind
	frame.unit=kind=="combo" and ns.Studio.L("Combo points","Combopunkte") or kind=="stacks" and ns.Studio.L("Stacks","Stapel") or ns.Studio.L("Parts","Teile")
	if not preset.parts then return end
	ns.hideArtLayers(frame.texture)
	if not frame.counter then
		frame.counter=frame:CreateFontString(nil,"OVERLAY",skin.font("GameFontHighlight"))
		frame.counter:SetPoint("BOTTOM",frame,"BOTTOM",0,8)
		frame.counter:SetTextColor(.48,.88,1)
	end
	local spot={mirror=false,rotation=0}
	ns.planStacks({texture=key,display="texture",stackOrder=settings.stackOrder},{spot},preset.parts)
	for i=1,preset.parts do
		local t=frame.parts[i]
		if not t then
			t=frame:CreateTexture(nil,"ARTWORK")
			t:SetSize(ZOOM,ZOOM)
			t:SetPoint("TOP",frame,"TOP",0,-6)
			frame.parts[i]=t
		end
		t.rank=spot.partRanks and spot.partRanks[i] or i
		t:SetTexture(preset.partPath:format(i))
		ns.setArtBlend(t,ns.artworkBlend(settings,preset))
		ns.artworkColor(t,settings,1)
		t:Show()
	end
	local function step(n)
		frame.step=n
		frame.counter:SetText(frame.unit.."   "..n.." / "..frame.total)
		for i=1,frame.total do
			local piece=frame.parts[i]
			piece:SetAlpha(piece.rank<=n and 1 or .12)
		end
	end
	frame.counter:Show()
	step(1)
	local elapsed=0
	frame:SetScript("OnUpdate",function(self,dt)
		elapsed=elapsed+dt
		if elapsed<(self.step==self.total and 1 or .5) then return end
		elapsed=0
		step(self.step%self.total+1)
	end)
end
local function showZoom(thumb)
	local preset = textureEntry(thumb.key)
	if not preset then return end
	if not zoomFrame then
		zoomFrame = CreateFrame("Frame", nil, UIParent)
		zoomFrame:SetSize(ZOOM + 12, ZOOM + 12)
		zoomFrame:SetFrameStrata("TOOLTIP")
		zoomFrame:SetClampedToScreen(true)
		zoomFrame:EnableMouse(false)
		local edge = zoomFrame:CreateTexture(nil, "BACKGROUND")
		edge:SetAllPoints(zoomFrame)
		edge:SetColorTexture(skin.accent(0.9))
		local back = zoomFrame:CreateTexture(nil, "BORDER")
		back:SetPoint("TOPLEFT", zoomFrame, "TOPLEFT", 2, -2)
		back:SetPoint("BOTTOMRIGHT", zoomFrame, "BOTTOMRIGHT", -2, 2)
		back:SetColorTexture(0.04, 0.05, 0.08, 1)
		zoomFrame.texture = zoomFrame:CreateTexture(nil, "ARTWORK")
		zoomFrame.texture:SetPoint("TOPLEFT", zoomFrame, "TOPLEFT", 6, -6)
		zoomFrame.texture:SetPoint("BOTTOMRIGHT", zoomFrame, "BOTTOMRIGHT", -6, 6)
		view.zoom = zoomFrame
	end
	local settings = cur()
	view.previewParts(zoomFrame,thumb.key,preset,settings)
	if not preset.parts then
		zoomFrame.texture:SetTexture(preset.path)
		ns.paintArt(zoomFrame.texture,zoomFrame,preset.path,settings,1,ns.artworkBlend(settings,preset))
	end
	-- rechts neben der Miniatur, in den rechten Spalten links davon: So verdeckt sie das Raster am wenigsten
	zoomFrame:ClearAllPoints()
	if (thumb.column or 0) >= math.ceil(COLUMNS / 2) then
		zoomFrame:SetPoint("RIGHT", thumb, "LEFT", -10, 0)
	else
		zoomFrame:SetPoint("LEFT", thumb, "RIGHT", 10, 0)
	end
	zoomFrame.key, zoomFrame.owner = thumb.key, thumb
	zoomFrame:Show()
end
local function hideZoom()
	if zoomFrame then zoomFrame:SetScript("OnUpdate",nil);zoomFrame:Hide() end
end

local function addTextureBrowser(parent, x, y)
	local editor=view
	local view
	local searchY = y
	y = y - 28
	local categoryButtons, alternatives = {}, {}
	local categories = textureCategories()
	local count = #categories
	local buttonWidth = math.floor((BROWSER_W - (count - 1) * 4) / count)
	for index, category in ipairs(categories) do
		categoryButtons[index] = addButton(parent, category.name, buttonWidth, x + (index - 1) * (buttonWidth + 4), y, function()
			browser.category, browser.page = index, 1
			view.Refresh()
		end)
	end
	-- Jeder Knopf so breit, wie sein Text braucht; zusammen füllen sie die Zeile.
	do
		local wanted, total = {}, 0
		for index, button in ipairs(categoryButtons) do
			local text = button.GetFontString and button:GetFontString()
			local width = text and text.GetStringWidth and text:GetStringWidth()
			wanted[index] = (type(width) == "number" and width > 0) and (width + 18) or nil
			total = total + (wanted[index] or 0)
		end
		local space = BROWSER_W - (count - 1) * 4
		if count > 0 and #wanted == count and total > 0 then
			local left = x
			for index, button in ipairs(categoryButtons) do
				local width = math.floor(wanted[index] * space / total)
				button:SetWidth(width)
				button.width = width
				button:ClearAllPoints()
				button:SetPoint("TOPLEFT", parent, "TOPLEFT", left, y)
				left = left + width + 4
			end
		end
	end


	local gridY = y - 30
	-- Ohne Treffer direkt in einen anderen Stil springen, ohne die Suche zu verlieren.
	for index = 1, count do
		local button = addButton(parent, "", BROWSER_W - 32, x + 16, gridY - 74 - 28 * (index - 1), function()
			browser.category, browser.page = index, 1
			view.Refresh()
		end)
		button:Hide()
		alternatives[index] = button
	end
	local thumbs = {}
	for slot = 1, PER_PAGE do
		local column, row = (slot - 1) % COLUMNS, math.floor((slot - 1) / COLUMNS)
		local thumb = CreateFrame("Button", nil, parent)
		thumb:SetSize(THUMB, THUMB)
		thumb.column = column
		thumb:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 2 + column * (THUMB + THUMB_GAP), gridY - row * (THUMB + THUMB_GAP))

		thumb.selected = thumb:CreateTexture(nil, "BACKGROUND")
		thumb.selected:SetPoint("TOPLEFT", thumb, "TOPLEFT", -2, 2)
		thumb.selected:SetPoint("BOTTOMRIGHT", thumb, "BOTTOMRIGHT", 2, -2)
		thumb.selected:SetColorTexture(skin.accent(1))

		local background = thumb:CreateTexture(nil, "BORDER")
		background:SetAllPoints(thumb)
		background:SetColorTexture(0.04, 0.05, 0.08, 1)

		thumb.texture = thumb:CreateTexture(nil, "ARTWORK")
		thumb.texture:SetPoint("TOPLEFT", thumb, "TOPLEFT", 2, -2)
		thumb.texture:SetPoint("BOTTOMRIGHT", thumb, "BOTTOMRIGHT", -2, 2)

		thumb:SetScript("OnClick", function(self)
			if not self.key then return end
			ns.Proc.picture(editor.graphicTarget or selected,self.key)
			ns.RefreshOptions()
			changed()
		end)
		local function showThumb(self)
			local preset = textureEntry(self.key)
			showZoom(self)
			if not (GameTooltip and preset) then return end
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(preset.name)
			if preset.parts then
				local kind=(editor.graphicTarget or selected).def.kind
				local tr=ns.Studio.L
				local description=kind=="combo" and tr("One picture for %d combo points.","Ein Bild für %d Combopunkte.")
					or kind=="stacks" and tr("One picture for %d stacks. Each stack reveals one more part.","Ein Bild für %d Stapel. Mit jedem Stapel kommt ein Teil dazu.")
					or tr("Picture with %d parts. This alert shows them all at once.","Bild mit %d Teilen. Dieser Alarm zeigt alle Teile gleichzeitig.")
				GameTooltip:AddLine(description:format(preset.parts),.46,.89,1,true)
			else
				GameTooltip:AddLine(ns.Studio.L("Single picture without built-in stack segments.","Einzelbild ohne eingebaute Stapelteile."),.8,.85,.9,true)
			end
			if sharedEntries[self.key] then GameTooltip:AddLine(self.key, 0.7, 0.7, 0.7, true) end
			GameTooltip:Show()
		end
		thumb:SetScript("OnEnter", showThumb)
		thumb:EnableMouseWheel(true)
		thumb:SetScript("OnMouseWheel", function(self, delta)
			local page = math.max(1, math.min(pageCount(browser.category), browser.page - delta))
			if page == browser.page then return end
			hideZoom()
			hideTooltip()
			browser.page = page
			view.Refresh()
			if self.key then showThumb(self) end
		end)
		thumb:SetScript("OnLeave", function()
			hideZoom()
			if GameTooltip then GameTooltip:Hide() end
		end)
		-- verschwindet die Miniatur unter der Maus (Blättern, Fenster zu), geht die Vorschau mit
		thumb:SetScript("OnHide", function(self)
			if zoomFrame and zoomFrame.owner == self then hideZoom() end
		end)
		thumbs[slot] = thumb
	end

	local navY = gridY - ROWS * (THUMB + THUMB_GAP) - 4
	local previous = addButton(parent, "<", 24, x, navY, function()
		browser.page = math.max(1, browser.page - 1)
		view.Refresh()
	end)
	local pageText = addText(parent, "", nil, x + 30, navY - 5)
	local following = addButton(parent, ">", 24, x + 104, navY, function()
		browser.page = math.min(pageCount(browser.category), browser.page + 1)
		view.Refresh()
	end)
	local selection = addText(parent, "", nil, x + 140, navY - 5, BROWSER_W - 140)
	previous.pager, following.pager = -1, 1
	-- Ohne Bilder anderer Addons steht an Stelle des Rasters ein Hinweis.
	local empty = addText(parent, "", nil, x + 2, gridY - 4, BROWSER_W - 4)

	local countText = addText(parent, "", skin.font("GameFontHighlightSmall"), x + 183, searchY - 5, 59)
	countText:SetJustifyH("RIGHT")
	countText:SetWordWrap(false)
	selection:SetWordWrap(false)
	local guide=addText(parent,"",nil,x+2,navY-31,BROWSER_W-4)
	guide:SetTextColor(.62,.85,1)
	editor.partCategory=categoryButtons[4]
	editor.partGuide=guide
	view = { thumbs = thumbs, empty = empty, alternatives = alternatives, regions = { previous, pageText, following, selection, countText, guide } }
	local search = addEditBox(parent, 170, x, searchY, function()
		-- Nur einen eindeutigen Treffer mit Enter übernehmen.
		if browser.query and browser.query ~= "" and thumbs[1].key and not thumbs[2].key and browser.page == 1 then
			thumbs[1]:Click()
		end
	end)
	browser.search = search
	search.pictureSearch = true
	search.alternatives = alternatives
	search:SetMaxLetters(80)
	local hint = addText(search, L["Find picture"], skin.font("GameFontDisableSmall"), 6, -4)
	tip(search, L["Search this style by picture name or file name. Escape returns to the selected picture."] .. "\n" .. L["Enter selects a single match."], L["Find picture"])
	local function backToSelection()
		browser.query = ""
		search:SetText("")
		search:ClearFocus()
		hint:Show()
		locateSelection()
		view.Refresh()
	end
	local reset = addButton(parent, L["Show selection"], BROWSER_W - 250, x + 250, searchY + 1, backToSelection)
	view.regions[#view.regions + 1] = search
	view.regions[#view.regions + 1] = reset
	search:SetScript("OnEscapePressed", backToSelection)
	search:SetScript("OnTextChanged", function(self)
		local text = self:GetText() or ""
		hint:SetShown(text == "")
		local query = searchText(text:match("^%s*(.-)%s*$"))
		if browser.query == query then return end
		browser.query, browser.page = query, 1
		hideZoom()
		view.Refresh()
	end)
	for _, button in ipairs(categoryButtons) do view.regions[#view.regions + 1] = button end
	view.Refresh = function()
		local settings = cur()
		if not browser.advanced and (activePage ~= "alerts" or activeTab ~= "look") or settings.display == "icon" then return end
		local styles = textureCategories()
		local category = styles[browser.category]
		if category.shared or (not ns.TEXTURES[settings.texture] and settings.display ~= "icon") then refreshShared() end
		local keys = pictureKeys(category)
		countText:SetText(#keys .. " / " .. #category.keys)
		local pages = math.max(1, math.ceil(#keys / PER_PAGE))
		browser.page = math.min(math.max(1, browser.page), pages)
		hint:SetShown((search:GetText() or "") == "")
		if #keys == 0 then
			if category.shared and #category.keys == 0 then
				empty:SetText(L["No other addon offers pictures through LibSharedMedia. A picture of another addon can still be used: type its path into the custom path field."])
			else
				empty:SetText(L["No matching pictures in this style."])
			end
		end
		empty:SetShown(#keys == 0)
		local suggest = #keys == 0 and browser.query and browser.query ~= ""
		if suggest and not category.shared and ns.TEXTURES[settings.texture] then refreshShared() end
		local shown = 0
		for index, button in ipairs(alternatives) do
			local style = styles[index]
			local matches = suggest and category ~= style and #pictureKeys(style) or 0
			if matches > 0 then
				button:SetText(style.name .. "  (" .. matches .. ")")
				button:ClearAllPoints()
				button:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 16, gridY - 74 - shown * 28)
				shown = shown + 1
			end
			button:SetShown(matches > 0)
		end
		for slot, thumb in ipairs(thumbs) do
			local key = keys[(browser.page - 1) * PER_PAGE + slot]
			local preset = textureEntry(key)
			if thumb.key ~= key and zoomFrame and zoomFrame.owner == thumb then
				hideZoom()
				hideTooltip()
			end
			thumb.key = key
			if preset and preset.parts and not thumb.badge then
				local badge=CreateFrame("Frame",nil,thumb)
				badge:EnableMouse(false)
				badge:SetSize(22,15)
				badge:SetPoint("BOTTOMRIGHT",thumb,"BOTTOMRIGHT",-1,1)
				skin.fill(badge,"BACKGROUND",.02,.08,.14,.95)
				badge.text=badge:CreateFontString(nil,"OVERLAY",skin.font("GameFontHighlightSmall"))
				badge.text:SetPoint("CENTER")
				badge.text:SetTextColor(.48,.92,1)
				thumb.badge=badge
			end
			if thumb.badge then
				thumb.badge:SetShown(not not (preset and preset.parts))
				if preset and preset.parts then thumb.badge.text:SetText(preset.parts.."×") end
			end
			if preset then
				if thumb.loadedPath ~= preset.path then
					thumb.texture:SetTexture(preset.path)
					thumb.loadedPath = preset.path
				end
				ns.paintArt(thumb.texture,thumb,preset.path,settings,1,ns.artworkBlend(settings,preset))
				thumb.selected:SetShown(settings.texture == key)
				thumb:Show()
			else
				if thumb.loadedPath then
					ns.hideArtLayers(thumb.texture)
					thumb.texture:SetTexture(nil)
					thumb.loadedPath = nil
				end
				thumb:Hide()
			end
		end
		for index, button in ipairs(categoryButtons) do
			markChosen(button, index == browser.category)
		end
		pageText:SetText(#keys > 0 and (L["Page %d/%d"]):format(browser.page, pages) or "")
		previous:SetEnabled(browser.page > 1)
		following:SetEnabled(browser.page < pages)
		local preset = textureEntry(settings.texture)
		reset:SetEnabled(preset ~= nil or browser.query ~= "")
		local tr=ns.Studio.L
		local pieces=preset and preset.parts
		selection:SetText(L["Selected: "] .. (pieces and pieces.."×  " or "") .. (preset and preset.name or L["custom path"]))
		local a=editor.graphicTarget or selected
		local stack=a.def.kind=="stacks" or a.def.kind=="combo"
		if browser.category==4 then
			if not stack then
				guide:SetText(tr("This alert has no stacks. It shows the full picture.","Dieser Alarm zählt keine Stapel und zeigt das ganze Bild."))
			elseif a.def.maxStacks then
				local n=a.def.maxStacks
				local unit=a.def.kind=="combo" and tr("combo points","Combopunkte") or tr("stacks","Stapel")
				guide:SetText((tr("%d× = one picture for %d %s. Hover to watch it fill.","%d× = ein Bild für %d %s. Maus darüber halten, um den Aufbau zu sehen.")):format(n,n,unit))
			else
				guide:SetText(tr("The number shows how many parts fill the picture. Hover to preview.","Die Zahl zeigt, aus wie vielen Teilen das Bild besteht. Maus darüber halten für die Vorschau."))
			end
		elseif stack then
			guide:SetText(tr("Open Stacks for pictures that fill one part at a time.","Unter „Stapel“ findest du Bilder, die sich Teil für Teil aufbauen."))
		else guide:SetText("") end
	end
	widgets[#widgets + 1] = view
	return view
end

-- A single control for the normal gallery, the advanced gallery and the display page.
function view.artColors(parent,x,y)
	local tr=ns.Studio.L
	local bar=CreateFrame("Frame",nil,parent)
	bar:SetSize(226,24)
	bar:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
	bar.presets={}
	local function paint(settings)
		local on=settings.recolor==true
		local c=settings.color
		markChosen(bar.none,not on)
		for key,b in pairs(bar.presets) do
			local v=ns.Studio.Palette[key]
			b.edge:SetShown(on and c[1]==v[1] and c[2]==v[2] and c[3]==v[3])
		end
		if on then bar.custom.fill:SetColorTexture(c[1],c[2],c[3],1)
		else bar.custom.fill:SetColorTexture(.15,.16,.18,1) end
	end
	function bar:Refresh() paint(self.get()) end
	local function set(c,on)
		local s=bar.get()
		s.color,s.recolor={c[1],c[2],c[3]},on
		paint(s);bar.update(s)
	end
	bar.none=tip(addButton(bar,tr("None","Keine"),59,0,0,function()
		local s=bar.get()
		if s.recolor then set(s.color,false) end
	end),tr("Restore the original picture colors.","Originalfarben der Grafik wiederherstellen."))
	for i,key in ipairs(ns.Studio.colors) do
		local c=ns.Studio.Palette[key]
		local b=CreateFrame("Button",nil,bar)
		b:SetSize(18,21);b:SetPoint("TOPLEFT",bar,"TOPLEFT",61+19*(i-1),-1)
		b.edge=b:CreateTexture(nil,"BACKGROUND");b.edge:SetAllPoints();b.edge:SetColorTexture(1,.8,.2,1)
		local fill=b:CreateTexture(nil,"ARTWORK")
		fill:SetPoint("TOPLEFT",2,-2);fill:SetPoint("BOTTOMRIGHT",-2,2)
		fill:SetColorTexture(c[1],c[2],c[3],1)
		b:SetScript("OnClick",function() set(c,true) end)
		bar.presets[key]=tip(b,ns.Studio.Title(key))
	end
	local custom=addButton(bar,"",30,196,0,function()
		if not ColorPickerFrame or not ColorPickerFrame.SetupColorPickerAndShow then
			ns.msg(tr("Color picker unavailable","Farbauswahl nicht verfügbar"));return
		end
		local get=bar.get
		local settings=get()
		if bar.begin then bar.begin() end
		local old,on=settings.color,settings.recolor
		local current=old
		local function apply(r,g,b,enabled,cancel)
			if get~=bar.get or not bar:IsVisible() or get()~=settings or current~=settings.color then return end
			if enabled==settings.recolor and current[1]==r and current[2]==g and current[3]==b then return end
			current={r,g,b}
			settings.color,settings.recolor=current,enabled
			paint(settings);bar.update(settings,cancel)
		end
		ColorPickerFrame:SetupColorPickerAndShow({r=old[1],g=old[2],b=old[3],hasOpacity=false,
			swatchFunc=function() local r,g,b=ColorPickerFrame:GetColorRGB();apply(r,g,b,true) end,
			cancelFunc=function() apply(old[1],old[2],old[3],on,true) end})
	end)
	bar.custom=tip(custom,tr("Choose a custom color","Eigene Farbe wählen"))
	custom.fill=custom:CreateTexture(nil,"OVERLAY")
	custom.fill:SetPoint("TOPLEFT",4,-4);custom.fill:SetPoint("BOTTOMRIGHT",-4,4)
	local plus=custom:CreateFontString(nil,"OVERLAY","GameFontHighlight")
	plus:SetPoint("CENTER");plus:SetText("+");plus:SetShadowOffset(1,-1)
	return bar
end

function view.blendRow(parent,x,y)
	local tr=ns.Studio.L
	local row=CreateFrame("Frame",nil,parent)
	row:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
	row:SetSize(226,22)
	local function selector(key,items,x,width,title,help)
		local function index()
			local value=row.get()[key]
			for i,item in ipairs(items) do if item[1]==value then return i end end
			return 1
		end
		local function choose(value)
			if items[index()][1]==value then return end
			local settings=row.get()
			settings[key]=value
			row:Refresh()
			row.update(settings)
		end
		local b=addButton(row,"",width,x,0,function() choose(items[index()%#items+1][1]) end)
		addDropdown(b,function() return items end,function() return items[index()][1] end,choose)
		tip(b,help,title)
		function b:Refresh() self:SetText(items[index()][2]) end
		return b
	end
	row.mode=selector("blendMode",{
		{"AUTO","Auto"},{"BLEND","Normal"},{"ADD",tr("Additive","Additiv")},
		{"MOD",tr("Multiply","Multiplizieren")},{"ALPHAKEY",tr("Cutout","Ausschnitt")},{"DISABLE",tr("Opaque","Deckend")},
	},0,123,tr("Blend mode","Blendmodus"),tr(
		"Auto uses the picture default. Normal keeps transparency. Additive brightens. Multiply darkens. Cutout makes sharp edges. Opaque and Multiply ignore transparency and can show a rectangle.",
		"Auto nutzt die Bildvorgabe. Normal behält Transparenz. Additiv hellt auf. Multiplizieren dunkelt ab. Ausschnitt erzeugt harte Kanten. Deckend und Multiplizieren ignorieren Transparenz und können ein Rechteck zeigen."))
	row.effect=selector("artEffect",{
		{"NONE",tr("No effect","Effekt aus")},{"GLOW",tr("Glow","Leuchten")},
		{"SHADOW",tr("Shadow","Schatten")},{"NEON","Neon"},
	},127,99,tr("Effect","Effekt"),tr(
		"Glow follows the picture color. Shadow adds depth. Neon adds cyan and pink edges. Works best on transparent artwork.",
		"Leuchten folgt der Bildfarbe. Schatten hebt die Grafik ab. Neon erzeugt türkise und pinke Ränder. Am besten mit transparenten Grafiken."))
	function row:Refresh() self.mode:Refresh();self.effect:Refresh() end
	return row
end

function view.galleryBlend(look)
	local row=view.blendRow(look,62,-233)
	row.get=cur
	row.update=function()
		changed()
		ns.RefreshOptions()
		if zoomFrame and zoomFrame:IsShown() and zoomFrame.owner then showZoom(zoomFrame.owner) end
	end
	view.artBlend=row
	widgets[#widgets+1]=row
	return row
end

function view.galleryColors(look)
	view.artTint=view.artColors(look,62,-206)
	view.artTint.get=cur
	view.artTint.custom.colorField="color"
	view.artTint.update=function(settings)
		for _,thumb in ipairs(view.pictureThumbs) do
			local preset=thumb.key and ns.TEXTURES[thumb.key]
			if preset then ns.paintArt(thumb.texture,thumb,preset.path,settings,1,ns.artworkBlend(settings,preset)) end
		end
		if zoomFrame and zoomFrame:IsShown() and zoomFrame.owner then showZoom(zoomFrame.owner) end
		if view.graphicTarget then changed();return end
		if ns.state.moving==selected then ns.applyPreview(selected) end
		ns.scheduleBuild(selected)
	end
	widgets[#widgets+1]=view.artTint
	return view.artTint
end

local function openColorPicker(field, swatch)
	if not (ColorPickerFrame and ColorPickerFrame.SetupColorPickerAndShow) then
		return ns.msg(L["This client has no color picker. Use /sha set %s color 115 204 255."], selected.key)
	end
	local draft=view.graphicTarget
	local alert = draft or selected
	local settings = alert.s
	local color = settings[field]
	local previous = { color[1], color[2], color[3] }
	local function apply(r, g, b)
		-- Alte Dialoge dürfen nach Profilwechseln keine neuen Einstellungen überschreiben.
		if draft~=view.graphicTarget or not draft and ns.alerts[alert.key] ~= alert or alert.s ~= settings or settings[field] ~= color then return end
		if color[1] == r and color[2] == g and color[3] == b then return end
		color = { r, g, b }
		settings[field] = color
		if draft or selected == alert and activePage == "alerts" and activeTab == "look" and frame:IsShown() then
			swatch:Refresh()
			view.iconSample:Refresh()
		end
		if draft then changed();return end
		if ns.state.moving == alert then ns.applyPreview(alert) end
		ns.scheduleBuild(alert)
	end
	ColorPickerFrame:SetupColorPickerAndShow({
		r = color[1], g = color[2], b = color[3],
		hasOpacity = false,
		swatchFunc = function()
			apply(ColorPickerFrame:GetColorRGB())
		end,
		cancelFunc = function()
			apply(previous[1], previous[2], previous[3])
		end,
	})
end

-- Farbfeld zum Anklicken. "fill" ist die farbige Fläche.
local function addSwatch(parent, x, y, field, fillKey)
	local swatch = CreateFrame("Button", nil, parent)
	swatch:SetSize(22, 22)
	swatch:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	local edge = swatch:CreateTexture(nil, "BACKGROUND")
	edge:SetPoint("TOPLEFT", swatch, "TOPLEFT", -1, 1)
	edge:SetPoint("BOTTOMRIGHT", swatch, "BOTTOMRIGHT", 1, -1)
	edge:SetColorTexture(1, 1, 1, 0.8)
	local fill = swatch:CreateTexture(nil, "ARTWORK")
	fill:SetAllPoints(swatch)
	swatch[fillKey] = fill
	swatch.colorField = field
	swatch:SetScript("OnClick", function() openColorPicker(field, swatch) end)
	swatch.Refresh = function()
		local color = cur()[field]
		fill:SetColorTexture(color[1], color[2], color[3], 1)
	end
	widgets[#widgets + 1] = swatch
	return swatch
end

-------------------------------------------------------------------------------
-- Sound-Auswahl
-------------------------------------------------------------------------------

-- Eigene Sounds plus alles, was andere Addons bei LibSharedMedia angemeldet haben.
local function soundChoices()
	local list, seen = {}, {}
	for _, sound in ipairs(ns.SOUNDS) do
		list[#list + 1] = sound
		seen[sound.file] = true
	end
	local media = LibStub and LibStub("LibSharedMedia-3.0", true)
	if media then
		local ok, names = pcall(media.List, media, "sound")
		if ok and type(names) == "table" then
			for _, name in ipairs(names) do
				local fetched, file = pcall(media.Fetch, media, "sound", name, true)
				local usable = fetched and (type(file) == "string" and file ~= "" or type(file) == "number" and file > 1)
				if usable and name ~= "None" and not seen[file] then
					list[#list + 1] = { name = name, file = file }
					seen[file] = true
				end
			end
		end
	end
	return list
end

local function currentSoundIndex(list)
	for index, sound in ipairs(list) do
		if sound.file == cur().soundFile then return index end
	end
	return nil
end

local function selectSound(file)
	ns.setSoundFile(selected, file) -- spielt den Sound auch gleich ab
	ns.RefreshOptions()
end

local function stepSound(direction)
	local list = soundChoices()
	local index = currentSoundIndex(list) or (direction > 0 and 0 or 1)
	index = (index - 1 + direction) % #list + 1
	selectSound(list[index].file)
end

local function openSoundMenu(owner)
	if not skin.modern and not (MenuUtil and MenuUtil.CreateContextMenu) then return stepSound(1) end
	local list = soundChoices()
	local ok = pcall(skin.contextMenu, owner, function(_, root)
		if root.SetScrollMode then root:SetScrollMode(360) end
		for _, sound in ipairs(list) do
			root:CreateRadio(sound.name,
				function() return cur().soundFile == sound.file end,
				function() selectSound(sound.file) end)
		end
	end)
	if not ok then stepSound(1) end
end

-------------------------------------------------------------------------------
-- Fenster
-------------------------------------------------------------------------------

local TABS = {
	{ key = "home", name = ns.Studio.L("Overview","Übersicht") },
	{ key = "look", name = L["Graphics"] },
	{ key = "effects", name = ns.Studio.L("Effects","Effekte") },
	{ key = "layout", name = ns.Studio.L("Position","Platzieren") },
	{ key = "rules", name = L["Conditions"] },
	{ key = "order", name = L["Priority"] },
	{ key = "sound", name = L["Sound"] },
	{ key = "aura", name = ns.Studio.L("Spell","Zauber") },
}
local PAGES = {
	{ key = "totems", name = L["Totem bar"] },
	{ key = "buffs", name = L["Buff bar"] },
	{ key = "shopping", name = L["Raid shopping"] },
	{ key = "supplies", name = L["Supplies"] },
	{ key = "general", name = L["General"] },
	{ key = "profiles", name = L["Profiles & sharing"] },
	{ key = "help", name = L["Help & diagnostics"] },
}

-- Ein Satz je eingebautem Alarm, er steht im Kopf der Seite.
local DESCRIPTIONS = {
	use_manapotion = L["Shows on a boss as soon as your mana is low enough for a mana potion, while one is in your bags and it is not cooling down. As in the sim: below 75 % mana, for Elemental and Balance below 80 %. A value you set under Conditions holds for every specialization."],
	use_manarune = L["Shows on a boss as soon as your mana is low enough for a Demonic Rune or Dark Rune, while one is in your bags and it is not cooling down. As in the sim: below 70 % mana. Change the value under Conditions."],
	maelstrom = L["Shows lightning around your character as soon as Maelstrom Weapon reaches the set number of stacks."],
	flameshock = L["Reminds you to put Flame Shock on your target while it is missing there. Against players it stays off."],
	shield = L["Warns while Lightning Shield is missing. By default only for Elemental and Enhancement."],
	weapon = L["Warns while a weapon is missing its enchant."],
	stormstrike = L["Appears as soon as Stormstrike is ready."],
	earthshock = L["The general shock: appears as soon as the shocks are ready and no particular shock has priority (Interrupt, Frost Shock against players, Flame Shock)."],
	interrupt = L["Appears as soon as your target casts something that can be interrupted and Earth Shock is ready."],
	firenova = L["Appears as soon as Fire Nova is ready, optionally only with a fire totem and with several enemies nearby."],
	clearcast = L["Appears while Clearcasting is active: your next spell costs no mana."],
	flurry = L["Appears while Flurry is active."],
	frostshock = L["In combat against players, reminds you to put Frost Shock on your target while the slow is missing there."],
	farseer = L["Appears as soon as Rage of the Farseer is ready."],
	swiftness = L["Appears as soon as Nature's Swiftness is ready."],
	manatide = L["Appears as soon as Mana Tide Totem is ready and your mana is low. The threshold is set on the conditions tab."],
	watershield = L["Warns in combat while Water Shield is missing, even if another shield is active. By default only for Restoration."],
	riptide = L["Appears as soon as Riptide is ready. Switched off by default."],
	flametongue = L["Warns while your main hand does not carry Flametongue Weapon. By default only for Restoration."],
	purge = L["Shows while your target carries a buff that you can remove with Purge, for example a magic shield or a heal over time. The game decides which buffs count, in combat too."],
	totemrange = L["Shows in combat when you have walked out of range of your own totems: a totem that gives a buff is standing, but its buff is gone. Totems without a buff (Searing, Tremor, Windfury ...) do not count."],
	innervate = L["Shows while a druid's Innervate is on you, with a sound when it arrives: your mana comes back much faster for 20 seconds."],
	powerinfusion = L["Shows while a priest's Power Infusion is on you, with a sound when it arrives: more spell damage and healing for 15 seconds."],
	protection = L["Shows while a paladin's Blessing of Protection is on you, with a sound when it arrives: immune to physical attacks, but you cannot attack physically either."],
	freedom = L["Shows while a paladin's Blessing of Freedom is on you, with a sound when it arrives: immune to slows and roots."],
	bloodfury = L["Appears as soon as Blood Fury (orc) is ready."],
	berserking = L["Appears as soon as Berserking (troll) is ready."],
}
DESCRIPTIONS.sha_flamespread = L["Shows while your target already carries your Flame Shock and another enemy in range does not: switch to that enemy and put Flame Shock there too. It stops at the number of targets set for \"Flame Shock missing\", three from the factory. The addon goes by its own clock of your casts, and enemy nameplates must be switched on."]
DESCRIPTIONS.sha_cleanse = L["Shows while you carry a poison or a disease that you can cure yourself. The game decides which ones count, in combat too."]
local KIND_DESCRIPTIONS = {
	active = L["Custom alert: appears while the aura is active."],
	missing = L["Custom alert: appears while the aura is missing."],
	stacks = L["Custom alert: appears from the set number of stacks."],
	ready = L["Custom alert: appears as soon as the spell is ready."],
}

-- Zustand eines Alarms für den Punkt in der Liste
local STATE_COLORS = {
	on = { 0.25, 0.9, 0.35 },
	unknown = { 0.95, 0.75, 0.2 },
	spec = { 0.95, 0.75, 0.2 },
	off = { 0.4, 0.4, 0.4 },
	class = { 0.4, 0.4, 0.4 },
}
local STATE_TEXT = {
	on = L["Switched on."],
	unknown = L["Switched on, but the spell is not in your spellbook. The alert therefore stays invisible."],
	spec = L["Switched on, but not for your current specialization. The alert therefore stays invisible."],
	off = L["Switched off."],
	class = L["For shamans only. On this character the alert stays invisible."],
}

local function alertState(alert)
	if alert.studio then
		local a = alert.s
		if not a.enabled then return "off" end
		if a.class ~= ns.Studio.Owner() then return "other" end
		if a.spec ~= "" and a.spec ~= ns.currentSpec() then return "spec" end
		return "on"
	end
	if alert.def.class ~= nil and alert.def.class ~= ns.state.class then return "class" end
	if not alert.s.enabled then return "off" end
	if ns.internals.spellKnown(alert) == false then return "unknown" end
	if ns.specAllows(alert) == false then return "spec" end
	return "on"
end

-- Fragt nach, bevor etwas verloren geht. Ohne Dialog des Spiels geht es sofort.
local function confirm(text, action)
	if not (StaticPopupDialogs and StaticPopup_Show) then return action() end
	StaticPopupDialogs.SHAMANALERTS_CONFIRM = StaticPopupDialogs.SHAMANALERTS_CONFIRM or {
		text = "%s",
		button1 = YES or L["Yes"],
		button2 = NO or L["No"],
		timeout = 0,
		whileDead = true,
		hideOnEscape = true,
		OnAccept = function(_, run)
			if type(run) == "function" then run() end
		end,
	}
	StaticPopup_Show("SHAMANALERTS_CONFIRM", text, nil, action)
end

-- Zeigt die gewählte Seite: die Alarme oder eine der übrigen Seiten.
local function showPage(key)
	if ns.Proc.panel then ns.Proc.panel:Hide() end
	if view.graphicTarget and key~="studio" then view.closeArt() end
	ns.stopSample()
	if key then
		activePage = key
		if view.search then view.search:ClearFocus() end
	end
	if not (frame and frame:IsShown()) then return end
	if activePage == "totems" and not pages.totems then
		if ns.Totems and ns.Totems.settings then
			totemFrame = createTotemFrame(frame)
			pages.totems = totemFrame
		else
			activePage = "alerts"
		end
	end
	for name, page in pairs(pages) do
		if name ~= activePage then page:Hide() end
	end
	if activePage=="alerts" and selected and frame:IsShown() then
		local linked=ns.Studio.Linked(selected,"SHAMAN")
		local saved=linked and ns.Studio.Data()[linked]
		local normal=view.normalAlert==selected and saved and saved.native and not saved.graphics
		if linked and not normal and not ns.Studio.Locked() then ns.Studio.Open(nil,linked);return end
	end
	local page = pages[activePage]
	-- Beim Klassenwechsel bleibt die Seite sichtbar, OnShow läuft dann nicht erneut.
	if page.dockKey and page:IsShown() and (not page.docked or page.docked.host ~= page
		or not page.docked:IsShown()) then
		page:Hide()
	end
	page:Show()
	-- Die verschiebbare Vorschau gehört zur Alarm-Seite.
	ns.setMoving(activePage == "alerts" and selected or nil)
	ns.RefreshOptions(true)
	if activePage == "totems" then ns.RefreshTotemOptions() end
end

-- Zeilen der Liste links: je Gruppe eine Überschrift, darunter ihre Alarme
-- Bei Links unterscheiden sich die Nummernkreise für Zauber und Gegenstände.
function view.linkQuery(link)
	if type(link) ~= "string" or (issecretvalue and issecretvalue(link)) then return end
	local item = link:match("|Hitem:(%d+)")
	if item then return "item:" .. item end
	local spell = link:match("|Hspell:(%d+)")
	if spell then return "spell:" .. spell end
end

function view.matchesID(alert, id, kind)
	if kind ~= "item" then
		if alert.s.spellIDs and alert.s.spellIDs[id] or alert.def.titleID == id then return true end
		for _, cast in ipairs(alert.def.castIDs or {}) do if cast == id then return true end end
	end
	if kind ~= "spell" then
		for _, item in ipairs(alert.def.items or {}) do if item == id then return true end end
	end
	return false
end

local function matchesAlert(alert, query)
	if view.enabledOnly ~= nil and (not not alert.s.enabled) ~= view.enabledOnly then return false end
	if query == "" then return true end
	local text
	for word in query:gmatch("%S+") do
		local kind, number = word:match("^(%a+):(%d+)$")
		if kind == "item" or kind == "spell" then
			if not view.matchesID(alert, tonumber(number), kind) then return false end
		elseif not (tonumber(word) and view.matchesID(alert, tonumber(word))) then
			if not text then
				local words = { alert.def.title or "", alert.s.auraName or "", alert.key, (alert.key:gsub("_", " ")) }
				for _, name in ipairs(alert.def.learnNames or {}) do words[#words + 1] = name end
				text = searchText(table.concat(words, " "))
			end
			if not text:find(word, 1, true) then return false end
		end
	end
	return true
end

-- Keep editor rows out of the classic runtime and its spell/rotation registries.
function view.studioEntries(groups)
	if not ns.Studio then return end
	local data = ns.Studio.Data()
	if view.studioSource ~= data then
		view.studioSource, view.studioRows = data, {}
		view.tabMatch = nil
	end
	local class = "SHAMAN"
	local custom = groups[#groups]
	local slots={}
	for _,group in ipairs(groups) do
		for j,alert in ipairs(group.alerts) do slots[alert.key]={group.alerts,j} end
	end
	for i,a in ipairs(data) do
		if a.class == class then
			local slot=slots[a.classic]
			if not slot and (not custom or custom.name ~= L["Custom alerts"]) then
				custom = { name=L["Custom alerts"], alerts={} }
				groups[#groups+1] = custom
			end
			local row = view.studioRows[i]
			if not row then
				local def = { title=a.name, class=a.class, items={}, castIDs={}, learnNames={"studio", a.group, a.spec, a.text, "advanced","erweitert",a.classic or "",slot and slot[1][slot[2]].def.title or ""} }
				local function add(id,item)
					if not id or id==0 then return end
					local list = item and def.items or def.castIDs
					list[#list+1] = id
					local lookup = item and (C_Item and C_Item.GetItemNameByID or GetItemInfo) or (not item and C_Spell and C_Spell.GetSpellName)
					if lookup then
						local ok,label = pcall(lookup,id)
						if ok and type(label)=="string" and not (issecretvalue and issecretvalue(label)) then def.learnNames[#def.learnNames+1]=label end
					end
				end
				for _,r in ipairs(a.rules) do
					local item = r.kind=="item" or r.kind=="count" or r.kind=="equipped"
					if item or ns.Studio.needsID[r.kind] and r.kind~="set" and r.kind~="cdm" and r.kind~="cdmBuff"
						or r.kind=="event" or r.kind=="cast" or r.kind=="interrupt" then add(r.id,item) end
					def.learnNames[#def.learnNames+1] = ns.Studio.Title(r.kind)
				end
				add(a.icon); add(a.talent); add(a.gear,true)
				row = { studio=i, key="studio_"..i, s=a, def=def }
				view.studioRows[i]=row
			end
			if slot then slot[1][slot[2]]=row else custom.alerts[#custom.alerts+1]=row end
		end
	end
end

function view.chosen(alert)
	if activePage=="studio" then
		local w=pages.studio
		if w.index then return alert.studio==w.index end
		return w.draft and w.draft.classic==alert.key
	end
	if activePage~="alerts" then return false end
	if alert.studio then return selected~=nil and view.normalAlert==selected and alert.studio==ns.Studio.Linked(selected,"SHAMAN") end
	return alert==selected
end

local function sidebarEntries()
	local list = {}
	local query = view.query or ""
	local groups = ns.groupedAlerts()
	view.studioEntries(groups)
	for _, group in ipairs(groups) do
		local header = { header = group.name, count = 0 }
		for _, alert in ipairs(group.alerts) do
			if matchesAlert(alert, query) then
				if header.count == 0 then list[#list + 1] = header end
				header.count = header.count + 1
				list[#list + 1] = { alert = alert }
			end
		end
	end
	return list
end

function view.revealSelection()
	if not selected and activePage~="studio" then return false end
	-- Liste so weit rollen, dass der Alarm zu sehen ist, beim ersten einer
	-- Gruppe samt ihrer Überschrift
	local entries = sidebarEntries()
	for index, entry in ipairs(entries) do
		if entry.alert and view.chosen(entry.alert) then
			local offset = view.offset or 0
			local first = (entries[index - 1] and entries[index - 1].header) and index - 1 or index
			if first <= offset then
				view.offset = first - 1
			elseif index > offset + MAX_ROWS then
				view.offset = index - MAX_ROWS
			end
			return true
		end
	end
	return false
end

local function selectAlert(alert,normal)
	view.normalAlert=normal==true and alert or nil
	if alert and not alert.studio and not view.normalAlert then
		local linked=ns.Studio.Linked(alert,"SHAMAN")
		if linked then ns.Studio.Open(nil,linked);return end
	end
	if alert and alert.studio then
		if view.search then view.search:ClearFocus() end
		ns.Studio.Open(nil,alert.studio)
		return
	end
	if ns.Proc.panel then ns.Proc.panel:Hide() end
	if view.search then view.search:ClearFocus() end
	selected = alert or ns.alerts[1]
	activePage = "alerts"
	if not view.revealSelection() and view.normalAlert then view.resetSearch();view.revealSelection() end
	if frame and frame:IsShown() then
		showPage()
	else
		ns.RefreshOptions(true)
	end
end

-- Zeile der Liste links: Punkt für den Zustand, Name, Markierung der Auswahl.
-- Dieselbe Zeile kann auch die Überschrift einer Gruppe tragen.
local function addRow(parent, y, onClick)
	local row = CreateFrame("Button", nil, parent)
	row:SetSize(SIDE_W, ROW_H)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", SIDE_X, y)
	row.mark = row:CreateTexture(nil, "BACKGROUND")
	row.mark:SetAllPoints(row)
	row.mark:SetColorTexture(skin.accent(0.24))
	if skin.modern then
		row.bar = row:CreateTexture(nil, "ARTWORK")
		row.bar:SetColorTexture(skin.accent(1))
		row.bar:SetWidth(3)
		row.bar:SetPoint("TOPLEFT", row, "TOPLEFT", -6, 0)
		row.bar:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", -6, 0)
		skin.follow(row.mark, row.bar)
	end
	local hover = row:CreateTexture(nil, "HIGHLIGHT")
	hover:SetAllPoints(row)
	hover:SetColorTexture(1, 1, 1, 0.07)
	row.hover = hover
	row.heading = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontNormalSmall"))
	row.heading:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 4, 4)
	row.heading:SetWidth(SIDE_W - 38)
	row.heading:SetWordWrap(false)
	row.heading:SetJustifyH("LEFT")
	row.count = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlightSmall"))
	row.count:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -4, 4)
	row.count:SetTextColor(skin.accent())
	row.count:Hide()
	row.heading:Hide()
	row.rule = row:CreateTexture(nil, "ARTWORK")
	row.rule:SetColorTexture(skin.accent(0.3))
	row.rule:SetHeight(1)
	row.rule:SetPoint("BOTTOMLEFT", row, "BOTTOMLEFT", 4, 1)
	row.rule:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -4, 1)
	row.rule:Hide()
	row.dot = row:CreateTexture(nil, "ARTWORK")
	row.dot:SetSize(8, 8)
	row.dot:SetPoint("LEFT", row, "LEFT", 6, 0)
	row.label = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlight"))
	row.label:SetPoint("LEFT", row, "LEFT", 20, 0)
	row.label:SetPoint("RIGHT", row, "RIGHT", -4, 0)
	row.label:SetJustifyH("LEFT")
	if row.label.SetWordWrap then row.label:SetWordWrap(false) end
	row:SetScript("OnClick", onClick)
	return row
end

local function refreshSidebar()
	local list = sidebarEntries()
	local maxOffset = math.max(0, #list - MAX_ROWS)
	view.offset = math.min(math.max(0, view.offset or 0), maxOffset)
	for index, row in ipairs(view.rows) do
		local entry = list[index + view.offset]
		local alert = entry and entry.alert
		local heading = entry and entry.header
		row.alert = alert
		row.state = nil
		row.heading:SetShown(heading ~= nil)
		row.count:SetShown(heading ~= nil)
		row.rule:SetShown(heading ~= nil)
		row.dot:SetShown(alert ~= nil)
		row.label:SetShown(alert ~= nil)
		row.hover:SetAlpha(alert and 1 or 0) -- Überschriften leuchten unter der Maus nicht auf
		if heading then
			row.heading:SetText(heading)
			row.count:SetText(tostring(entry.count))
			row.mark:Hide()
			row:Show()
		elseif alert then
			local state = alertState(alert)
			local color = STATE_COLORS[state]
			local chosen = view.chosen(alert)
			row.state = state
			row.dot:SetColorTexture(color[1], color[2], color[3], 1)
			row.label:SetText((alert.studio and ((alert.s.enabled and "|cff6ac7ff" or "|cff888888")..ns.Studio.L("A","E").."|r  ") or "") .. alert.def.title)
			row.mark:SetShown(chosen)
			if chosen then
				row.label:SetTextColor(skin.accent())
			elseif state == "on" then
				row.label:SetTextColor(1, 1, 1)
			else
				row.label:SetTextColor(0.72, 0.72, 0.72)
			end
			row:Show()
		else
			row:Hide()
		end
	end
	view.emptyList:SetShown(#list == 0)
	view.clearEmpty:SetShown(#list == 0 and (view.query ~= "" or view.enabledOnly ~= nil))
	local back = activePage ~= "alerts" and activePage ~= "studio" and selected ~= nil
	view.pagesHeading:SetShown(not back)
	view.backToAlert:SetShown(back)
	if back then view.backToAlert.tipBody = selected.def.title end
	view.scrollHint:SetShown(maxOffset > 0)
	if maxOffset > 0 then
		local height = ROW_H * MAX_ROWS
		local thumb = math.max(12, height * MAX_ROWS / #list)
		view.scrollHint:SetHeight(thumb)
		view.scrollHint:ClearAllPoints()
		view.scrollHint:SetPoint("TOPLEFT", frame, "TOPLEFT", SIDE_X + SIDE_W + 2,
			LIST_TOP - (height - thumb) * view.offset / maxOffset)
	end
	for _, row in ipairs(view.pageRows) do
		local chosen = activePage == row.page
		row.mark:SetShown(chosen)
		if chosen then row.label:SetTextColor(skin.accent()) else row.label:SetTextColor(1, 1, 1) end
	end
end

-------------------------------------------------------------------------------
-- Geführte Tour: geht Schritt für Schritt durch das Fenster. Jeder Schritt
-- öffnet seine Seite, rahmt ein, worum es geht, und erklärt es in einem Kasten.
-- Die Tour ändert keine Einstellung.
-------------------------------------------------------------------------------

local tour = { index = 0, count = 0, active = false, WIDTH = 380 }

-- Die Schritte: { title, text, rect = { x, y, Breite, Höhe } ab der linken oberen
-- Ecke des Fensters, go = öffnet die Seite, when = gilt der Schritt hier? }
function tour.steps()
	if tour.list then return tour.list end
	local listEnd = LIST_TOP - MAX_ROWS * ROW_H
	local pageRect = { CONTENT_X - 8, -27, CONTENT_W + 16, PAGE_H - 2 }
	local tabRect = { CONTENT_X - 8, -90, CONTENT_W + 16, PAGE_H - 102 }
	local barText = ns.barText or function(text) return text end
	local function hasAlerts() return true end
	local function alerts()
		selectAlert(selected or ns.alerts[1])
	end
	local function tab(key)
		return function()
			alerts()
			activeTab = key
			ns.RefreshOptions()
		end
	end
	local list = {
		{ title = L["Guided tour"],
			text = L["This tour shows you the options window step by step. Next and Back take you through it, End tour closes it. It changes none of your settings. You can start it again at any time on the page Help & diagnostics."] },
		{ title = L["The alerts"], rect = { SIDE_X - 3, LIST_TOP + 29, SIDE_W + 6, MAX_ROWS * ROW_H + 32 }, go = alerts, when = hasAlerts,
			text = L["On the left are the alerts of the class. A click opens an alert, a right click switches it on or off. The dot in front shows its state. The mouse wheel scrolls the list."] .. "\n\n" .. L["Search by name or spell ID. Enter opens the first match. Escape clears the filters."] .. "\n" .. L["Item IDs also work. Shift + mouse wheel scrolls a page."] },
		{ title = L["+ New alert"], rect = { SIDE_X - 3, listEnd + 3, SIDE_W - 76, 28 }, go = alerts,
			text = L["Creates an alert of your own for any buff, debuff or spell. You choose its kind, its name and its looks."] },
		{ title = L["The chosen alert"], rect = { CONTENT_X - 8, -27, CONTENT_W + 16, 62 }, go = alerts, when = hasAlerts,
			text = L["At the top you see what the chosen alert does. The checkbox on the right switches it on or off; its settings are kept."] },
	}
	local tabTexts = {
		home=ns.Studio.L("Search all settings here or choose what to change for this alert.","Suche hier in allen Einstellungen oder wähle aus, was du an diesem Alarm ändern möchtest."),
		look = L["Graphics: the picture of the alert, its size, colour and opacity. Instead of a picture it can show the icon of the spell."],
		effects=ns.Studio.L("Choose how stacks fill, when to glow and whether to show the remaining time.","Wähle die Füllrichtung, das Leuchten und die Anzeige der Restzeit."),
		order=ns.Studio.L("Set spell priority and configure the rotation preview for all alerts.","Lege den Vorrang fest und richte die Rotationsvorschau für alle Alarme ein."),
		layout = L["Layout: where the graphic stands around your character. While this window is open you can also drag the graphic with the mouse."],
		rules = L["Conditions: when the alert may appear, for example only in combat, only with a target, below a health value or only in one specialization."],
		sound = L["Sound: which sound the alert plays and when. You can also enter a sound file of your own."],
		aura = L["Spell & aura: which spell or which buff the alert watches. You need this mostly for alerts of your own."],
	}
	for _, entry in ipairs(TABS) do
		if tabTexts[entry.key] then
			list[#list + 1] = { title = entry.name, rect = tabRect, go = tab(entry.key), when = hasAlerts, tab = entry.key, text = tabTexts[entry.key] }
		end
	end
	list[#list + 1] = { title = L["Test and reset"], rect = { CONTENT_X - 8, -(PAGE_H - 6), CONTENT_W + 16, 32 }, go = alerts, when = hasAlerts,
		text = L["Test shows the alert for three seconds with its sound. Reset puts this one alert back to its defaults."] }
	local pageTexts = {
		buffs = L["A row of icons shows which raid consumables are missing on you and how long the others still last. A click takes what is missing. It is off from the start: /sha buffs."],
		shopping = L["What the sim takes for your specialization, for the least gold: how many of each you need for a raid night, the prices from Auctionator, and where to get what is not sold. Under Supplies, or /sha shopping."],
		totems = barText(L["On this page you set up the totem bar: which cooldowns it shows as icons, its size, its rows and where it stands. Click an icon to add or remove it; Preset fills in a suggestion."]),
		supplies = L["Supplies: a big warning when water, potions, reagents or other things run low. Every warning starts switched off: tick the ones you want and click a name to set it up on the right."],
		general = L["General: settings for all alerts together, such as fading out after combat, the hotkeys on the graphics and the font. The size and the look of this window are set here too."],
		profiles = L["Profiles & sharing: save your setup under a name, load it again or pass it on to others as text."],
		help = L["Help & diagnostics: the commands, a recording for troubleshooting and the reset of everything. The guided tour starts here again."],
	}
	for index, entry in ipairs(PAGES) do
		if pageTexts[entry.key] then
			list[#list + 1] = { rect = pageRect, page = entry.key, text = pageTexts[entry.key],
				-- der Name, unter dem die Seite links in der Liste steht
				title = function()
					local row = view.pageRows and view.pageRows[index]
					return (row and row.label and row.label:GetText()) or entry.name
				end,
				go = function() showPage(entry.key) end,
				when = function() return entry.key ~= "totems" or (ns.Totems ~= nil and ns.Totems.settings ~= nil) end }
		end
	end
	tour.list = list
	return list
end

-- The quick tour uses disposable examples. It never opens a saved alert for editing.
function tour.quickSteps()
	local tr=ns.Studio.L
	local y=LIST_TOP-MAX_ROWS*ROW_H
	return {
		{title=tr("New: Advanced mode","Neu: Erweitert"),example="intro",
			text=(tour.returning and tr("You’re seeing the tour again because Advanced mode is new. ","Du siehst die Tour noch einmal, weil der Modus „Erweitert“ neu ist. ") or "")
				..tr("Try combining icons, bars and text in one alert. Your alerts stay unchanged.",
					"Probiere aus, wie du Symbol, Balken und Text kombinierst. Deine Alarme bleiben unverändert.")},
		{title=tr("Create an alert","Alarm anlegen"),rect={SIDE_X-3,y+3,SIDE_W-76,28},
			text=tr("Click an alert on the left. Overview lets you search settings for this alert and the entire addon. Use + New alert to start a new one.",
				"Wähle links einen Alarm. In der Übersicht findest du seine Einstellungen und die Suche für das ganze Addon. Mit „+ Neuer Alarm“ legst du einen Alarm an.")},
		{title=tr("When to alert","Wann erscheint er?"),example="stacks",
			text=tr("Choose When to show for the stack threshold. Choose icons in Graphics and the fill order in Effects. Try 1, 3 or 5 below.",
				"Unter „Wann anzeigen?“ legst du die Stapelzahl fest. Unter „Grafik“ wählst du Symbole, unter „Effekte“ die Füllrichtung. Teste unten 1, 3 oder 5.")},
		{title=tr("Choose a display","Anzeige auswählen"),example="style",
			text=tr("Try the buttons below. Under Display, choose Icon for a cooldown ring. Use + Layer to combine an icon and a bar.",
				"Probiere unten die Anzeigen aus. Den Cooldown-Kreis findest du unter Anzeige bei Symbol. Mit „+ Ebene“ kombinierst du Symbol und Balken.")},
		{title=tr("Try a color","Farbe ausprobieren"),example="tint",
			text=tr("In Graphics, click a swatch or + for a custom color. None restores the original colors. Try it on this picture.",
				"Klicke unter Grafik auf eine Farbe oder auf „+“ für die freie Auswahl. „Keine“ zeigt die Originalfarben. Probiere es am Bild aus.")},
		{title=tr("Test and save","Testen und speichern"),
			text=tr("Use Test to preview different values. In Advanced, click Save to keep your changes. Switch back with Normal at the top right. A star beside Advanced means you have an unsaved draft.",
				"Probiere unter Test verschiedene Werte aus. Klicke in Erweitert auf Speichern. Oben rechts kommst du mit Normal zurück. Ein Stern bei Erweitert zeigt einen ungespeicherten Entwurf an.")}
	}
end

function tour.buildExamples()
	local tr=ns.Studio.L
	local stage=CreateFrame("Frame",nil,tour.box)
	tour.stage=stage
	stage:SetPoint("BOTTOM",tour.box,"BOTTOM",0,46)
	stage:SetSize(356,126)
	local canvas=CreateFrame("Frame",nil,stage)
	canvas:SetSize(356,90)
	canvas:SetPoint("TOP",stage,"TOP")
	skin.fill(canvas,"BACKGROUND",.02,.04,.06,.96)
	local picture=canvas:CreateTexture(nil,"ARTWORK")
	picture:SetSize(82,82);picture:SetPoint("CENTER")
	local art=ns.TEXTURES.wow_maelstrom_bolt or ns.TEXTURES.art_spark
	picture:SetTexture(art and art.path or "Interface\\Icons\\Spell_Nature_Lightning")
	local palette=view.artColors(stage,65,-99)
	tour.palette=palette
	palette.update=function(s) ns.artworkColor(picture,s,1) end
	local buttons={}
	tour.buttons=buttons
	local function choose(i)
		local stacks=tour.step.example=="stacks"
		for j,b in ipairs(buttons) do markChosen(b,i==j) end
		local kind=stacks and "bar" or ({"ring","bar","combo"})[i]
		tour.example=ns.Studio.Example(canvas,kind,stacks and ({1,3,5})[i] or 3)
	end
	for i=1,3 do
		buttons[i]=addButton(stage,"",112,(i-1)*122,-100,function() choose(i) end)
	end
	tour.showExample=function(kind)
		local tint=kind=="tint"
		picture:SetShown(tint);palette:SetShown(tint)
		if tour.example then tour.example:Hide() end
		for i,b in ipairs(buttons) do
			b:SetShown(kind=="stacks" or kind=="style")
			b:SetText(kind=="stacks" and tostring(({1,3,5})[i]) or ({tr("Icon + ring","Symbol + Kreis"),tr("Bar","Balken"),tr("Both","Beides")})[i])
		end
		if tint then
			local settings={color={1,1,1},recolor=false}
			palette.get=function() return settings end
			palette:Refresh();palette.update(settings)
		elseif kind then choose(kind=="intro" and 3 or kind=="stacks" and 2 or 1) end
	end
end

function tour.welcome()
	if not ns.db or ns.db.advancedTourSeen==true then return end
	tour.full=false
	tour.returning=ns.db.tourSeen==true
	tour.show(1)
	ns.db.advancedTourSeen=true
	ns.db.tourSeen=true
	if ns.MarkNewsSeen then ns.MarkNewsSeen() end
end

function tour.stop()
	tour.full=false
	tour.returning=false
	tour.active = false
	if tour.box then
		tour.box:Hide()
		tour.spot:Hide()
	end
end

-- Rahmen um das Erklärte und der Kasten mit dem Text, beide über allem im Fenster
function tour.build()
	if tour.box then return end
	local level = frame:GetFrameLevel() or 0
	local spot = CreateFrame("Frame", nil, frame)
	spot:SetFrameLevel(level + 40)
	local accentR, accentG, accentB = skin.accent()
	skin.fill(spot, "BACKGROUND", accentR, accentG, accentB, 0.05)
	skin.edge(spot, accentR, accentG, accentB, 0.95, nil, 2)
	spot:Hide()
	tour.spot = spot
	local box = CreateFrame("Frame", nil, frame)
	box:SetFrameLevel(level + 60)
	box:SetSize(tour.WIDTH, 170)
	box:EnableMouse(true) -- Klicks auf den Kasten gehen nicht auf das, was darunter liegt
	skin.fill(box, "BACKGROUND", skin.BG[1], skin.BG[2], skin.BG[3], 0.98)
	skin.edge(box, accentR, accentG, accentB, 0.9)
	box:Hide()
	tour.box = box
	tour.title = addText(box, "", skin.font("GameFontNormalLarge"), 12, -10, 224)
	tour.title:SetWordWrap(false)
	tour.more=addButton(box,ns.Studio.L("All pages","Alle Seiten"),200,0,0,function()
		tour.full=not tour.full
		tour.show(1)
	end)
	tour.more:ClearAllPoints()
	tour.more:SetPoint("BOTTOM",box,"BOTTOM",0,46)
	tour.counter = box:CreateFontString(nil, "ARTWORK", skin.font("GameFontDisableSmall"))
	tour.counter:SetPoint("TOPRIGHT", box, "TOPRIGHT", -12, -14)
	tour.body = addText(box, "", skin.font("GameFontHighlight"), 12, -38, tour.WIDTH - 24)
	if tour.body.SetJustifyV then tour.body:SetJustifyV("TOP") end
	if tour.body.SetSpacing then tour.body:SetSpacing(2) end
	local function place(button, point, x)
		button:ClearAllPoints()
		button:SetPoint(point, box, point, x, 10)
		return button
	end
	tour.endButton = place(addButton(box, L["End tour"], 120, 0, 0, tour.stop), "BOTTOMLEFT", 10)
	tour.nextButton = place(addButton(box, L["Next"], 100, 0, 0, function()
		if tour.index >= tour.count then tour.stop() else tour.show(tour.index + 1) end
	end), "BOTTOMRIGHT", -10)
	tour.backButton = place(addButton(box, L["Back"], 100, 0, 0, function() tour.show(tour.index - 1) end), "BOTTOMRIGHT", -116)
end

function tour.show(index)
	if not frame then return end
	local steps = {}
	for _, step in ipairs(tour.full and tour.steps() or tour.quickSteps()) do
		if not step.when or step.when() then steps[#steps + 1] = step end
	end
	tour.build()
	index = math.max(1, math.min(#steps, tonumber(index) or 1))
	local step = steps[index]
	tour.index, tour.count, tour.active, tour.step = index, #steps, true, step
	if step.go then step.go() end
	tour.title:SetText(type(step.title) == "function" and step.title() or step.title)
	tour.counter:SetText(L["Step %d of %d"]:format(index, #steps))
	tour.body:SetText(step.text)
	if tour.backButton.SetEnabled then tour.backButton:SetEnabled(index > 1) end
	tour.nextButton:SetText(index == #steps and L["Done"] or L["Next"])
	local height = tour.body.GetStringHeight and tour.body:GetStringHeight()
	local more=index==1 or index==#steps
	tour.more:SetShown(more)
	tour.more:SetText(tour.full and ns.Studio.L("Quick tour","Kurztour") or ns.Studio.L("All pages","Alle Seiten"))
	if step.example and not tour.stage then tour.buildExamples() end
	if tour.stage then
		tour.stage:SetShown(step.example~=nil)
		tour.stage:ClearAllPoints()
		tour.stage:SetPoint("BOTTOM",tour.box,"BOTTOM",0,step.example=="intro" and 42 or 46)
		tour.showExample(step.example)
	end
	tour.box:SetHeight(((type(height) == "number" and height > 0) and height or 90) + 88 + (more and 29 or 0) + (step.example=="intro" and 93 or step.example and 126 or 0))
	tour.box:ClearAllPoints()
	if step.rect then
		local x, y, width, tall = step.rect[1], step.rect[2], step.rect[3], step.rect[4]
		tour.spot:ClearAllPoints()
		tour.spot:SetPoint("TOPLEFT", frame, "TOPLEFT", x, y)
		tour.spot:SetSize(width, tall)
		tour.spot:Show()
		-- Der Kasten steht neben dem, was er erklärt: rechts neben der Liste, sonst unten rechts auf der Seite.
		if x < CONTENT_X - 20 then
			tour.box:SetPoint("TOPLEFT", frame, "TOPLEFT", CONTENT_X + 30, math.max(math.min(-110, y), -(HEIGHT - 280)))
		else
			tour.box:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -26, 56)
		end
	else
		tour.spot:Hide()
		tour.box:SetPoint("CENTER", frame, "CENTER", 0, 40)
	end
	tour.box:Show()
end

function tour.start()
	if not ns.db then return end
	if not (frame and frame:IsShown()) then ns.ToggleOptions(true) end
	if frame then tour.full=false;tour.returning=false;tour.show(1) end
end
ns.tour = tour
ns.StartTour = tour.start
if ns.commands then ns.commands.tour = function() tour.start() end end

function view.createSearch(window, listEnd)
	view.scrollHint = window:CreateTexture(nil, "ARTWORK")
	view.scrollHint:SetWidth(3)
	view.scrollHint:SetColorTexture(skin.accent(0.75))
	view.emptyList = addText(window, L["No matching alerts"], nil, SIDE_X + 4, LIST_TOP - 6, SIDE_W - 8)
	local box = tip(addEditBox(window, SIDE_W - 36, SIDE_X, -28, function()
		local first
		for _, entry in ipairs(sidebarEntries()) do
			if entry.alert then
				first = first or entry.alert
				if entry.alert == view.tabMatch then return selectAlert(entry.alert) end
			end
		end
		if first then selectAlert(first) end
	end), L["Search by name or spell ID. Enter opens the first match. Escape clears the filters."] .. "\n" .. L["Item IDs also work. Shift + mouse wheel scrolls a page."] .. "\n" .. L["Drop an item or spell here. Tab cycles through matches, Shift + Tab goes back."], L["Find alert"])
	view.search = box
	box:SetMaxLetters(80)
	box:SetScript("OnTabPressed", function(self)
		local matches, current = {}, nil
		for _, entry in ipairs(sidebarEntries()) do
			if entry.alert then
				matches[#matches + 1] = entry.alert
				if view.chosen(entry.alert) then current = #matches end
			end
		end
		if #matches == 0 then return end
		local reverse = IsShiftKeyDown and IsShiftKeyDown()
		local index = current and ((current - 1 + (reverse and -1 or 1)) % #matches + 1)
			or (reverse and #matches or 1)
		view.tabMatch = matches[index]
		selectAlert(view.tabMatch)
		self:SetFocus()
	end)
	box:SetScript("OnReceiveDrag", function(self)
		if not GetCursorInfo then return end
		local ok, kind, item, _, spell = pcall(GetCursorInfo)
		if not ok or (kind ~= "spell" and kind ~= "item") then return end
		local id = spell
		if kind == "item" then id = item end
		if type(id) ~= "number" or (issecretvalue and issecretvalue(id)) or id <= 0 then return end
		self:SetText(kind .. ":" .. id)
		self:SetFocus()
		if ClearCursor then ClearCursor() end
	end)
	local hint = addText(box, L["Find alert"], skin.font("GameFontDisableSmall"), 6, -4)
	local choices = { { 1, L["All"] }, { 2, L["On"] }, { 3, L["Off"] } }
	local mode = 1
	view.query = ""
	local function filter(index)
		view.tabMatch = nil
		mode = index
		view.enabledOnly = nil
		if index ~= 1 then view.enabledOnly = index == 2 end
		view.filter:SetText(choices[index][2])
		local label = view.filter.GetFontString and view.filter:GetFontString()
		if index ~= 1 and label and label.IsTruncated and label:IsTruncated() then
			view.filter:SetText(view.enabledOnly and L["Yes"] or L["No"])
		end
		view.offset = 0
		if index == 1 and view.query == "" then view.revealSelection() end
		refreshSidebar()
	end
	view.filter = tip(addButton(window, choices[1][2], 78, SIDE_X + SIDE_W - 78, listEnd,
		function() filter(mode % 3 + 1) end), L["Show all alerts, only enabled alerts or only disabled alerts."], L["The alerts"])
	addDropdown(view.filter, function() return choices end, function() return mode end, filter)
	view.resetSearch = function()
		view.query = ""
		box:SetText("")
		box:ClearFocus()
		hint:Show()
		filter(1)
	end
	box:SetScript("OnTextChanged", function(self)
		local text = self:GetText() or ""
		hint:SetShown(text == "")
		local query = searchText(text:match("^%s*(.-)%s*$"))
		query = view.linkQuery(text) or query
		if view.query == query then return end
		view.tabMatch = nil
		view.query = query
		view.offset = 0
		if query == "" and mode == 1 then view.revealSelection() end
		refreshSidebar()
	end)
	view.clearEmpty = addButton(window, L["Clear filters"], SIDE_W - 12, SIDE_X + 6, LIST_TOP - 46, view.resetSearch)
	view.clearEmpty:Hide()
	box:SetScript("OnEscapePressed", view.resetSearch)
	tip(addButton(window, "×", 24, SIDE_X + SIDE_W - 24, -27, view.resetSearch), L["Clear filters"])
end

-- Neue Alarme aus dem Zauberbuch oder einer gerade lesbaren Aura.
-- Nur das Anlegen benutzt diese Auswahl. Danach ist es ein normaler eigener Alarm.
function view.cursorSpell()
	if not GetCursorInfo then return end
	local ok, what, _, _, id = pcall(GetCursorInfo)
	if not ok then return end
	if what == "spell" and type(id) == "number" and not (issecretvalue and issecretvalue(id)) and id > 0 then return id end
end

function view.receiveSpell()
	local id = view.cursorSpell()
	if id then view.openQuick(id) end
end

function view.openQuick(id)
 local box=view.createPage
 box.class=ns.viewClass and ns.viewClass() or "SHAMAN"
 box.live=nil
 box.sound:SetChecked(false)
 box.combat:SetChecked(false)
 box.threshold=3
 box.choose(id and 2 or 1)
 box.input:SetText(id and tostring(id) or "")
 box.resolve()
 showPage("create")
 if not id then box.input:SetFocus() end
 if id and box.spell and ClearCursor then ClearCursor() end
end

-- One form for the sidebar, spellbook drops and the normal editor.
function view.buildCreator(box)
 local tr=ns.Studio.L
 view.createPage=box
 addText(box,L["+ New alert"],skin.font("GameFontNormalLarge"),8,-10)
 addHeader(box,tr("1. Choose a spell","1. Zauber auswählen"),8,-60,728)
 addText(box,tr("Drag a spell here, paste its link or enter its name or ID.","Zauber hierher ziehen, Link einfügen oder Name bzw. ID eingeben."),nil,8,-88,712)
 local icon=box:CreateTexture(nil,"ARTWORK")
 icon:SetSize(48,48);icon:SetPoint("TOPLEFT",box,"TOPLEFT",8,-116)
 local status=addText(box,"",nil,72,-148,420)
 box.existing=addButton(box,"",236,498,-146,function()
  local a=box.match
  if a and ((a.studio and ns.Studio.Data()[a.studio]==a.s) or ns.alerts[a.key]==a) then ns.SelectAlert(a,"home") end
 end)
 local function resolve()
  local input=(box.input:GetText() or ""):match("^%s*(.-)%s*$")
  local key=input:match("|Hspell:(%d+)") or input:match("^spell:(%d+)$") or input
  if box.live and key~=tostring(box.live.id) then box.live=nil end
  local spell=box.live or ns.quickSpell(key)
  box.spell=spell
  icon:SetTexture(spell and spell.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
  status:SetText(spell and (spell.name.."  ·  "..spell.id) or (input=="" and "" or L["Spell not found. Try its ID."]))
  box.simple:SetEnabled(spell~=nil)
  box.advanced:SetEnabled(spell~=nil or input=="")
  box.match=nil
  if spell then
   for _,a in ipairs(ns.alerts) do
    if (not a.def.class or a.def.class==box.class) and view.matchesID(a,spell.id,"spell") then
     box.match=a;break
    end
   end
  end
  if spell and not box.match then
   for i,a in ipairs(ns.Studio.Data()) do
    if a.class==box.class then
     for _,rule in ipairs(a.rules) do
      if rule.id==spell.id and (rule.kind=="buff" or rule.kind=="debuff" or rule.kind=="stacks" or rule.kind=="ready" or rule.kind=="cooldown" or rule.kind=="cast") then
       box.match={studio=i,s=a,def={class=a.class,title=a.name}}
       break
      end
     end
     if box.match then break end
    end
   end
  end
  box.existing:SetShown(box.match~=nil)
  if box.match then box.existing:SetText(tr("Open existing alert","Vorhandenen Alarm öffnen")) end
  box.simple:SetText(box.match and tr("Create another alert","Weiteren Alarm erstellen") or tr("Create alert","Alarm erstellen"))
  box.help:SetText(box.match and tr("An alert already tracks this spell. Open it above or create another one.","Für diesen Zauber gibt es schon einen Alarm. Öffne ihn oben oder erstelle einen weiteren.")
   or tr("Create a normal alert now. Use Advanced to combine rules, bars or text.","„Alarm erstellen“ genügt für eine Regel. Unter „Erweitert“ kannst du Regeln, Balken und Text kombinieren."))
  box.advanced:SetText(spell and tr("Edit in Advanced","Erweitert bearbeiten") or tr("Start empty in Advanced","Erweitert ohne Vorlage"))
 end
 box.input=addEditBox(box,396,68,-116,resolve)
 box.input:SetMaxLetters(255)
 box.input:SetScript("OnTextChanged",resolve)
 box.input:SetScript("OnEscapePressed",function(self)
  if self:GetText()~="" then self:SetText("");resolve() else showPage("alerts") end
 end)
 local function drop()
  local id=view.cursorSpell()
  if not id then return end
  box.live=nil;box.input:SetText(tostring(id));resolve()
  if box.spell and ClearCursor then ClearCursor() end
 end
 box.input:SetScript("OnReceiveDrag",drop)
 box.input:SetScript("OnMouseDown",drop)
 box:EnableMouse(true)
 box:SetScript("OnReceiveDrag",drop)
 addHeader(box,tr("2. When should the alert appear?","2. Wann soll der Alarm erscheinen?"),8,-198,728)
 box.triggers={}
 local function choose(index)
  box.index=index
  local rule=ns.quickRules[index]
  for k,b in pairs(box.triggers) do markChosen(b,k==index) end
  local other=not box.triggers[index]
  markChosen(box.more,other)
  box.more:SetText(other and rule.label or tr("More triggers…","Weitere Auslöser …"))
  box.stacks:SetShown(rule.kind=="stacks");box.stacks.label:SetShown(rule.kind=="stacks")
  box.stacks:Refresh()
  box.sound.label:SetText(L["Sound"].." · "..rule.event)
 end
 local labels={tr("Buff active on me","Buff bei mir aktiv"),tr("Buff missing on me","Buff fehlt mir"),tr("At a stack count","Ab einer Stapelzahl"),tr("Spell ready","Zauber bereit"),tr("On cooldown","Abklingzeit läuft")}
 for i,index in ipairs({1,4,10,3,2}) do
  local b=addButton(box,labels[i],234,8+(i-1)%3*246,-232-math.floor((i-1)/3)*36,function() choose(index) end)
  b:SetHeight(29);box.triggers[index]=b
 end
 box.more=addButton(box,"",234,500,-268,function(self)
  local rows={}
  for k,rule in ipairs(ns.quickRules) do
   if not box.triggers[k] then rows[#rows+1]={text=rule.label,pick=function() choose(k) end} end
  end
  skin.showMenu(self,rows)
 end)
 box.more:SetHeight(29)
 box.scan=addButton(box,tr("Choose an active aura","Aktiven Effekt auswählen"),236,498,-116,function(self)
  local entries=ns.quickAuras()
  if not entries or #entries==0 then
   status:SetText(entries and L["No readable auras found."] or L["Auras are restricted right now (combat). Please scan out of combat."])
   return
  end
  local rows={}
  for _,entry in ipairs(entries) do
   rows[#rows+1]={text=ns.quickRules[entry.rule].label.." · "..entry.name.." ("..entry.id..")",pick=function()
    if not box:IsShown() then return end
    box.live=entry;choose(entry.rule);box.input:SetText(tostring(entry.id));resolve()
   end}
  end
  skin.showMenu(self,rows)
 end)
 local keep=sink
 sink={list={},changed=function() end}
 box.stacks=addSlider(box,"QuickStacks",L["Appears from stacks"],510,-342,1,10,1,tostring,function() return box.threshold end,function(value) box.threshold=value end)
 box.sound=addCheck(box,"",8,-312,function() return false end,function() end)
 box.combat=addCheck(box,L["Show in combat only"],8,-343,function() return false end,function() end)
 sink=keep
 addHeader(box,tr("3. Create your alert","3. Alarm anlegen"),8,-397,728)
 box.help=addText(box,"",nil,8,-426,718)
 local function valid()
  return not ns.Studio.Locked() and box.class==(ns.viewClass and ns.viewClass() or "SHAMAN")
 end
 box.simple=addButton(box,"",234,8,-472,function()
  if not valid() or not box.spell then return end
  local alert=ns.quickAlert(box.spell,box.index,box.sound:GetChecked(),box.combat:GetChecked(),box.threshold)
  if alert then ns.SelectAlert(alert,"home") end
 end)
 box.advanced=addButton(box,"",234,254,-472,function()
  if not valid() or (not box.spell and box.input:GetText():find("%S")) then return end
  local a=box.spell and ns.Studio.New(box.spell.name,box.spell.id) or ns.Studio.New()
  a.class=box.class
  if box.spell then
   local preset,r=ns.quickRules[box.index],a.rules[1]
   r.unit=preset.target and "target" or "player"
   r.mine=preset.mine==true
   if preset.kind=="ready" then r.kind=preset.invert and "cooldown" or "ready"
   elseif preset.kind=="stacks" then r.kind,r.value="stacks",box.threshold
   else
    r.kind=preset.harmful and "debuff" or "buff"
    if preset.kind=="missing" then r.op,r.value="=",0 end
   end
   if box.combat:GetChecked() then a.rules[2]=ns.Studio.Trigger("combat") end
   if box.sound:GetChecked() then a.sound=1 end
  end
  ns.Studio.Open(a)
 end)
 box.cancel=addButton(box,L["Cancel"],148,586,-472,function() showPage("alerts") end)
 for _,b in ipairs({box.simple,box.advanced,box.cancel}) do b:SetHeight(30) end
 addHeader(box,tr("Other ways to start","Weitere Möglichkeiten"),8,-552,728)
 addButton(box,tr("Equipment or enchant","Ausrüstung oder Verzauberung"),234,8,-585,function()
  ns.Proc.open(selected or ns.alerts[1],"gear",nil,box)
 end)
 addButton(box,tr("Import advanced alert","Erweiterten Alarm importieren"),234,254,-585,function()
  local editor=ns.Studio.Open()
  if editor then editor.switch(8) end
 end)
 addButton(box,tr("Empty normal alert","Leerer normaler Alarm"),234,500,-585,function() if valid() then ns.commands.new("") end end)
 box:SetScript("OnHide",function()
  box.input:ClearFocus()
  if skin.menu then skin.menu:Hide() end
 end)
 box.choose,box.resolve=choose,resolve
end

function view.buildLayers(window)
	-- Seite "Ebenen": alle Alarme in der Reihenfolge, in der sie übereinander liegen ----
	local layers = CreateFrame("Frame", nil, window)
	layers:SetPoint("TOPLEFT", window, "TOPLEFT", CONTENT_X, -28)
	layers:SetSize(CONTENT_W, PAGE_H)
	layers:Hide()
	pages.layers = layers
	addText(layers, L["Layers"], skin.font("GameFontNormalLarge"), 0, -8)
	addText(layers, L["Drag the alerts into the order you want, or use the arrows. The higher an alert stands, the further in front it lies: where two overlap, the upper one stays visible."],
		nil, 0, -32, CONTENT_W)
	-- Die Schicht gilt für alle Alarme zusammen: vor oder hinter Einheitenfenster und Leisten
	local function stepStrata()
		local order, index = ns.STRATA_ORDER, 1
		for position, key in ipairs(order) do
			if key == ns.db.strata then index = position end
		end
		ns.setStrata(order[index % #order + 1])
	end
	addText(layers, L["All alerts lie in the strata:"], nil, 0, -70)
	local strataButton = tip(addButton(layers, "", 300, 200, -65, stepStrata),
		L["Decides for all alerts together whether they lie in front of or behind other parts of the interface. Unit frames, raid frames and action bars mostly lie in Medium or Low: with Low or Background the alerts stay behind them."])
	strataButton.Refresh = function(self) self:SetText(ns.STRATA_NAMES[ns.db.strata] or ns.STRATA_NAMES.MEDIUM) end
	strataButton.strata = true
	addDropdown(strataButton, choicesOf(ns.STRATA_ORDER, ns.STRATA_NAMES),
		function() return ns.db.strata end,
		function(key) ns.setStrata(key) end)
	widgets[#widgets + 1] = strataButton
	local LAYER_TOP, LAYER_ROW_H, LAYER_COL_W, LAYER_GAP = 100, 22, 340, 24
	local perColumn = math.floor((PAGE_H - LAYER_TOP - 20) / LAYER_ROW_H)
	local layerRows, drag = {}, {}
	local capacity, offset, total, owner = 2 * perColumn, 0, 0, nil
	local function turn(delta)
		if drag.alert then return end
		offset = offset + capacity * delta
		view.refreshLayers()
	end
	local prev = addButton(layers, "<", 26, 526, -65, function() turn(-1) end)
	local nextPage = addButton(layers, ">", 26, 710, -65, function() turn(1) end)
	local counter = addText(layers, "", nil, 556, -70, 150)
	counter:SetJustifyH("CENTER")
	layers:EnableMouseWheel(true)
	layers:SetScript("OnMouseWheel", function(_, delta) turn(delta > 0 and -1 or 1) end)
	view.layers = layers
	local dropLine = layers:CreateTexture(nil, "OVERLAY")
	dropLine:SetColorTexture(skin.accent(0.9))
	dropLine:SetSize(LAYER_COL_W, 2)
	dropLine:Hide()
	local function cancelDrag()
		layers:SetScript("OnUpdate", nil)
		dropLine:Hide()
		drag.alert, drag.gap = nil, nil
	end
	layers:SetScript("OnHide", function() cancelDrag() owner = nil end)
	local function slot(index)
		local column, line = math.floor((index - 1) / perColumn), (index - 1) % perColumn
		return column * (LAYER_COL_W + LAYER_GAP), -(LAYER_TOP + line * LAYER_ROW_H)
	end
	-- Vor welchem Platz würde der gezogene Alarm landen? nil, wenn das Spiel die Maus nicht verrät.
	local function gapUnderCursor()
		if not GetCursorPosition then return nil end
		local ok, cx, cy = pcall(GetCursorPosition)
		local left, top = layers:GetLeft(), layers:GetTop()
		if not (ok and cx and cy and left and top) then return nil end
		local scale = layers.GetEffectiveScale and layers:GetEffectiveScale() or 1
		local x, y = cx / scale - left, top - cy / scale
		local count = math.min(capacity, total - offset)
		if count < 1 or x < 0 or x > 2 * LAYER_COL_W + LAYER_GAP or y < LAYER_TOP - 4
			or y > LAYER_TOP + perColumn * LAYER_ROW_H + 4 then return end
		local column = x >= LAYER_COL_W + LAYER_GAP / 2 and 1 or 0
		local lines = math.min(perColumn, count - column * perColumn)
		if lines <= 0 or y > LAYER_TOP + lines * LAYER_ROW_H + 4 then return end
		local line = math.max(0, math.min(perColumn, math.floor((y - LAYER_TOP) / LAYER_ROW_H + 0.5)))
		return offset + math.min(count + 1, column * perColumn + line + 1)
	end
	local function move(alert, target)
		local from = ns.layerPosition(alert)
		if not from then return end
		target = math.max(1, math.min(total, target))
		if from ~= target then ns.moveLayer(alert, target) end
		offset = math.floor((target - 1) / capacity) * capacity
	end
	local function refreshLayers()
		if not layers:IsShown() then return end
		local order = ns.layerOrder()
		total = #order
		if owner ~= selected then
			cancelDrag()
			owner, offset = selected, 0
			for i, alert in ipairs(order) do
				if selected == alert then offset = math.floor((i - 1) / capacity) * capacity break end
			end
		end
		local count = math.max(1, math.ceil(total / capacity))
		offset = math.max(0, math.min(offset, (count - 1) * capacity))
		prev:SetShown(count > 1)
		nextPage:SetShown(count > 1)
		counter:SetShown(count > 1)
		counter:SetText(L["Page %d/%d"]:format(1 + offset / capacity, count))
		prev:SetEnabled(offset > 0)
		nextPage:SetEnabled(offset + capacity < total)
		local visible = math.min(capacity, total - offset)
		for index = 1, visible do
			local rank = offset + index
			local alert = order[rank]
			local row = layerRows[index]
			if not row then
				row = CreateFrame("Button", nil, layers)
				row:SetSize(LAYER_COL_W - 44, LAYER_ROW_H - 2)
				row.mark = row:CreateTexture(nil, "BACKGROUND")
				row.mark:SetAllPoints(row)
				row.mark:SetColorTexture(skin.accent(0.2))
				local hover = row:CreateTexture(nil, "HIGHLIGHT")
				hover:SetAllPoints(row)
				hover:SetColorTexture(1, 1, 1, 0.08)
				row.dot = row:CreateTexture(nil, "ARTWORK")
				row.dot:SetSize(8, 8)
				row.dot:SetPoint("LEFT", row, "LEFT", 6, 0)
				row.label = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlight"))
				row.label:SetPoint("LEFT", row, "LEFT", 20, 0)
				row.label:SetPoint("RIGHT", row, "RIGHT", -4, 0)
				row.label:SetJustifyH("LEFT")
				if row.label.SetWordWrap then row.label:SetWordWrap(false) end
				row:SetScript("OnDoubleClick", function(self)
					if not drag.alert and self.alert then ns.SelectAlert(self.alert, "layout") end
				end)
				if row.RegisterForDrag then row:RegisterForDrag("LeftButton") end
				row:SetScript("OnDragStart", function(self)
					drag.alert = self.alert
					self.mark:Show()
					layers:SetScript("OnUpdate", function()
						local gap = gapUnderCursor()
						if not gap then return dropLine:Hide() end
						if drag.gap == gap and dropLine:IsShown() then return end
						drag.gap = gap
						local last = math.min(capacity, total - offset)
						local x, y = slot(math.min(gap - offset, last))
						if gap > offset + last then y = y - LAYER_ROW_H end
						dropLine:ClearAllPoints()
						dropLine:SetPoint("TOPLEFT", layers, "TOPLEFT", x, y + 1)
						dropLine:Show()
					end)
				end)
				row:SetScript("OnDragStop", function(self)
					local alert, gap = drag.alert, gapUnderCursor()
					cancelDrag()
					if alert and gap then
						local from = ns.layerPosition(alert)
						if from then move(alert, gap > from and gap - 1 or gap) end
					end
					ns.RefreshOptions()
				end)
				row:SetScript("OnEnter", function(self)
					if not (GameTooltip and self.alert) then return end
					GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
					GameTooltip:SetText(self.alert.def.title, 1, 0.82, 0)
					GameTooltip:AddLine(L["Drag up or down. Higher lies in front."], 1, 1, 1, true)
					GameTooltip:AddLine(L["Double-click to edit. Shift-click an arrow to move to the front or back."], 0.8, 0.8, 0.8, true)
					GameTooltip:Show()
				end)
				row:SetScript("OnLeave", hideTooltip)
				local function arrow(texture, offset, step)
					local button = CreateFrame("Button", nil, layers)
					button:SetSize(18, 18)
					button:SetPoint("LEFT", row, "RIGHT", offset, 0)
					button:SetNormalTexture("Interface\\Buttons\\Arrow-" .. texture .. "-Up")
					button:SetPushedTexture("Interface\\Buttons\\Arrow-" .. texture .. "-Down")
					button:SetDisabledTexture("Interface\\Buttons\\Arrow-" .. texture .. "-Disabled")
					button:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
					button.layerStep = step
					button:SetScript("OnClick", function()
						local from = ns.layerPosition(row.alert)
						if not from then return end
						local jump = IsShiftKeyDown and IsShiftKeyDown()
						move(row.alert, jump and (step < 0 and 1 or total) or from + step)
						ns.RefreshOptions()
					end)
					return button
				end
				row.up = arrow("Up", 4, -1)
				row.down = arrow("Down", 22, 1)
				row.layerRow = true
				layerRows[index] = row
			end
			local x, y = slot(index)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", layers, "TOPLEFT", x, y)
			row.alert = alert
			local state = alertState(alert)
			local color = STATE_COLORS[state]
			row.dot:SetColorTexture(color[1], color[2], color[3], 1)
			row.label:SetText(("%d.  %s"):format(rank, alert.def.title))
			if state == "on" then row.label:SetTextColor(1, 1, 1) else row.label:SetTextColor(0.6, 0.6, 0.6) end
			row.mark:SetShown((drag.alert or selected) == alert)
			row.up:SetEnabled(rank > 1)
			row.down:SetEnabled(rank < total)
			row:Show()
			row.up:Show()
			row.down:Show()
		end
		for index = visible + 1, #layerRows do
			layerRows[index]:Hide()
			layerRows[index].up:Hide()
			layerRows[index].down:Hide()
		end
	end
	view.refreshLayers = refreshLayers
	view.layerRows = layerRows
	view.layerGap = gapUnderCursor
end

-- Task-based entry point. The cards navigate to the existing editors and never
-- keep copies of settings. Search also includes destinations outside the alert.
function view.buildHome(home)
 local tr=ns.Studio.L
 local function fold(s)
  return s:lower():gsub("[%s%-_/]+"," "):gsub("Ä","ä"):gsub("Ö","ö"):gsub("Ü","ü"):gsub("ä","ae"):gsub("ö","oe"):gsub("ü","ue"):gsub("ß","ss")
 end
 local function matches(words,query)
  for word in query:gmatch("%S+") do
   if not words:find(word,1,true) then return false end
  end
  return true
 end
 local entries={
  {"look",tr("Choose artwork","Bild auswählen"),tr("Picture, icons, arcs, size and color","Bild, Symbole, Bögen, Größe und Farbe"),"texture textur bild grafik colour color opacity deckkraft transparenz blend leuchten neon groesse größe farbpicker farbe faerbung color picker glow schatten shadow tint animation pulsieren"},
  {"layout",tr("Move and arrange","Verschieben und anordnen"),tr("Drag, mirror, rotate or arrange copies","Mit der Maus platzieren, spiegeln, drehen"),"position layout grid raster kopien anordnung bogen platzieren x y verschieben skalieren ausrichten alignment breite hoehe width height spiegeln mirror abstand spacing snap"},
  {"effects",tr("Display effects","Anzeigeeffekte"),tr("Screen glow, counters and timers","Randlicht, Zähler und Restzeit"),"effekte effects procs timer rand füllrichtung fuellrichtung"},
  {"rules",tr("When to show","Wann anzeigen?"),tr("Combat, target and thresholds","Kampf, Ziel und Schwellenwerte"),"conditions bedingungen mana leben health target spec skillung stapel stacks schwelle reichweite range combat kampf gegner enemies zauberbereit"},
  {"sound",tr("Choose a sound","Ton auswählen"),tr("Listen to samples and change the sound","Sound anhören, ändern oder ausschalten"),"audio tonsignal stumm mute lautstärke"},
  {"aura",tr("Spell or buff","Zauber oder Buff"),tr("Choose the spell or aura to track","Überwachten Zauber oder Aura festlegen"),"spell id debuff auslöser trigger"},
  {"order",tr("Spell priority","Vorrang festlegen"),tr("Rotation, spell order and combat rules","Rotation, Zauberfolge und Kampfregeln"),"rotation rotationsvorschau rangfolge reihenfolge priority prioritaet vorrang talente talents gegnerzahl enemy count kampfdauer"},
  {"advanced",tr("Advanced rules","Erweiterte Regeln"),tr("Combine triggers, layers and reactions","Auslöser, Ebenen und Reaktionen kombinieren"),"advanced erweitert regeln balken text reaktionen reactions nachricht filter layers bar"},
 }
 local descriptions={
  totems={tr("Spells and cooldowns","Zauber und Abklingzeiten"),"cooldown totem leiste"},
  buffs={tr("Missing buffs and consumables","Fehlende Buffs und Verbrauchsgüter"),"essen food buff flask raid"},
  shopping={tr("Prepare for your next raid","Für den nächsten Raid einkaufen"),"einkauf buy shopping"},
  supplies={tr("Check what is in your bags","Tascheninhalt und Vorräte prüfen"),"taschen bestand consumables"},
  general={tr("Fonts, hotkeys, minimap and window","Schrift, Tasten, Minikarte und Fenster"),"schriftgröße font size minimap hotkeys skalierung hintergrund"},
  profiles={tr("Save, import or share settings","Sichern, importieren oder weitergeben"),"export import profil backup teilen"},
  help={tr("Tour and troubleshooting","Tour und Fehlersuche"),"hilfe debug diagnose status"},
 }
 for _,p in ipairs(PAGES) do
  local info=descriptions[p.key]
  entries[#entries+1]={p.key,p.name,info[1],info[2],p}
 end
 entries[#entries+1]={"gallery",tr("Compare styles","Grafikstile vergleichen"),tr("Preview artwork for multiple spells","Vorschau für mehrere Zauber"),"galerie grafikstile klassisch modern schlicht wow"}
 home.hints={home={"home",tr("Overview","Übersicht"),tr("Search all settings, including other pages.","Durchsuche alle Einstellungen, auch auf anderen Seiten.")}}
 for _,entry in ipairs(entries) do home.hints[entry[1]]=entry end
 local icons={
  look="INV_Misc_Eye_01",layout="Ability_Rogue_Sprint",effects="Spell_Nature_Lightning",
  rules="INV_Misc_PocketWatch_01",sound="INV_Misc_Horn_01",aura="INV_Misc_Book_09",
  order="INV_Scroll_03",advanced="INV_Gizmo_02",totems="Spell_Nature_TimeStop",
  buffs="Spell_Holy_WordFortitude",shopping="INV_Misc_Coin_01",supplies="INV_Misc_Bag_08",
  general="INV_Gizmo_01",profiles="INV_Misc_Book_11",help="INV_Misc_QuestionMark",gallery="INV_Misc_Map_01"
 }
 -- Keep search terms close to their destination, including features without tabs.
 local aliases={
  advanced="ebene ebenen layer ausloeser trigger chat nachricht gruppennachricht balken bar cooldown kreis ring text test testen simulation vorlage template",
  effects="stapeleffekt stapelreihenfolge bildschirmrand randlicht countdown",
  totems="doppelt doppelte duplikate duplicate totems schamanen",
  buffs="drachenodemchili drachenodemchilli dragonbreath chili winterfell feuerwasser firewater",
  general="fenstergroesse zoom lesbarkeit schriftart hotkey tastenbelegung",
  help="tour gefuehrte fuehrung guided diagnose fehler troubleshooting",
  profiles="sicherung wiederherstellen restore austausch teilen"
 }
 local cards={}
 local group,offset=1,0
 local search
 local function go(key)
  if not key then return end
  search:ClearFocus()
  if key=="classBuffs" then
   showPage("buffs")
   if ns.Buffs and ns.ShowClassBuffOptions then ns.ShowClassBuffOptions() end
  elseif key=="gallery" then ns.Proc.welcome(true)
  elseif key=="advanced" then view.studio:Click()
  elseif view.tabFrames[key] then
   ns.stopSample();activeTab=key;ns.RefreshOptions(true)
  else showPage(key) end
 end
 local function scope(g)
  group,offset=g,0
  search:SetText("");search:ClearFocus();home.paint()
 end
 local own=addButton(home,tr("This alert","Dieser Alarm"),150,0,0,function() scope(1) end)
 local global=addButton(home,tr("Addon and bars","Addon und Leisten"),172,156,0,function() scope(2) end)
 addText(home,tr("Find setting","Einstellung suchen"),nil,351,-5,130)
 search=addEditBox(home,224,480,0,function() go(cards[1].key) end)
 home.search,home.cards,home.global,home.own=search,cards,global,own
 search:SetMaxLetters(60)
 local clear=addButton(home,"X",26,720,0,function() scope(group) end)
 local heading=addText(home,"",skin.font("GameFontNormal"),0,-49,620)
 local prev=addButton(home,"<",42,654,-42,function() offset=math.max(0,offset-8);home.paint() end)
 local following=addButton(home,">",42,704,-42,function() offset=offset+8;home.paint() end)
 for i=1,8 do
  local b=CreateFrame("Button",nil,home)
  cards[i]=b
  b:SetSize(366,82)
  b:SetPoint("TOPLEFT",home,"TOPLEFT",(i-1)%2*380,-78-math.floor((i-1)/2)*94)
  skin.fill(b,"BACKGROUND",.11,.21,.31,.52)
  skin.fill(b,"HIGHLIGHT",.32,.68,.94,.18)
  b.icon=b:CreateTexture(nil,"ARTWORK")
  b.icon:SetSize(32,32)
  b.icon:SetPoint("LEFT",b,"LEFT",14,0)
  b.icon:SetTexCoord(.07,.93,.07,.93)
  b.title=addText(b,"",skin.font("GameFontNormalLarge"),60,-13,272)
  b.title:SetWordWrap(false)
  tip(b,"","")
  b.desc=addText(b,"",skin.font("GameFontHighlightSmall"),60,-38,272)
  addText(b,">",skin.font("GameFontHighlight"),340,-31)
  b:SetScript("OnClick",function(self) go(self.key) end)
 end
 local empty=addText(home,tr("No results. Try a short word like “sound” or “timer”.","Keine Treffer. Versuche ein kurzes Wort wie „Ton“ oder „Zeit“."),nil,0,-98,690)
 -- A static example, independent of the player's real stacks and settings.
 local example=CreateFrame("Button",nil,home)
 home.stackExample=example
 example:SetSize(746,66)
 example:SetPoint("TOPLEFT",home,"TOPLEFT",0,-456)
 skin.fill(example,"BACKGROUND",.08,.14,.21,.65)
 skin.fill(example,"HIGHLIGHT",.3,.58,.82,.16)
 example.caption=addText(example,"",skin.font("GameFontHighlight"),16,-13,430)
 addText(example,tr("Click to compare the last two stages.","Klicke zum Vergleichen der letzten beiden Stufen."),nil,16,-36,430)
 example.icons={}
 for i=1,8 do
  local icon=example:CreateTexture(nil,"ARTWORK")
  icon:SetSize(26,26)
  icon:SetTexCoord(.07,.93,.07,.93)
  example.icons[i]=icon
 end
 function example:paint()
  local n=self.total
  local count=self.full and n or n-1
  self.caption:SetText(tr("Example","Beispiel").."   ·   "..count.." / "..n..tr(" stacks"," Stapel"))
  for i,t in ipairs(self.icons) do
   t:SetShown(i<=n)
   if i<=n then
    t:ClearAllPoints()
    t:SetPoint("CENTER",self,"LEFT",596+(i-(n+1)/2)*32,7-14*((2*i-n-1)/(n-1))^2)
    t:SetTexture(self.picture)
    t:SetAlpha(i<=count and 1 or .18)
   end
  end
 end
 example:SetScript("OnClick",function(self) self.full=not self.full;self:paint() end)
 tip(example,tr("This preview does not edit your alert. Choose Stacks and effects to change the fill order or glow.","Die Vorschau ändert deinen Alarm nicht. Unter „Stapel und Effekte“ wählst du Füllrichtung und Leuchten."),tr("Stack preview","Stapelvorschau"))
 function home.paint()
  local query=fold(search:GetText() or ""):match("^%s*(.-)%s*$")
  local find=query~=""
  local kind=selected.def.kind
  if home.previous==selected and home.query==query and home.group==group and home.offset==offset and home.kind==kind and home.class==(ns.viewClass and ns.viewClass() or "SHAMAN") then return end
  home.previous,home.query,home.group,home.offset,home.kind,home.class=selected,query,group,offset,kind,(ns.viewClass and ns.viewClass() or "SHAMAN")
  local stack=kind=="stacks" or kind=="combo"
  local total=not find and group==1 and ns.Proc.stackCount(selected)
  example:SetShown(not not total)
  if total then
   example.total,example.picture,example.full=total,ns.resolveIcon(selected),false
   example:paint()
  end
  local results={}
  for i,e in ipairs(entries) do
   local title,hint=e[2],e[3]

   if e[1]=="look" and ns.Proc.stackCount(selected) then
    hint=tr("Graphic, arcs or one icon per stack","Grafik, Bögen oder ein Symbol pro Stapel")
   elseif e[1]=="effects" and stack then
    title=tr("Stacks and effects","Stapel und Effekte")
    hint=ns.Proc.stackCount(selected) and tr("Fill order, count and glow","Füllrichtung, Stapelzahl und Leuchten")
     or tr("Fill order, final stack, count and glow","Füllreihenfolge, letzter Stapel, Zahl und Leuchten")
   elseif e[1]=="rules" and stack then
    hint=tr("Set the number of stacks for a full alert","Stapelzahl für die volle Anzeige festlegen")
   end
   local match=(i<=8)==(group==1)
   if find then
    local words=fold(title.." "..hint.." "..e[4].." "..e[1].." "..(aliases[e[1]] or ""))
    if stack and e[1]=="effects" then
     words=words.." stacks stapel stack pulsieren reihenfolge fuellen fuellung volle voll letzter letztes letzte zaehler count glow pulse finish restzeit"
     end
    if e[1]=="look" then
     words=words.." weiche boegen bogen soft arcs standardgrafik vorherige grafik stil kopieren copy style look symbol icon"
     if ns.Proc.stackCount(selected) then words=words.." symbol symbole pro icon icons stapel stack "..selected.def.maxStacks end
    end
    if selected.key=="firenova" and e[1]=="rules" then words=words.." feuernova fire nova feuertotem totemhinweis reminder" end
    if kind=="ready" and e[1]=="order" then words=words.." boss bosse bossen bosses gegnerzahl enemy count" end
    match=matches(words,query)
   end
   if match then results[#results+1]={e[1],title,hint} end
  end
  if find and matches("klassenbuffs class buffs anfordern request segen der blessing of kings koenige weisheit wisdom macht might paladin automatisch auto chat",query) then
   table.insert(results,query=="chat" and #results+1 or 1,{"classBuffs",L["Class buffs"],tr("Choose blessings and chat requests per spec","Segen und Chatanfragen je Skillung festlegen")})
  end
  if offset>=#results then offset=0 end
  for i,b in ipairs(cards) do
   local e=results[offset+i]
   b.key=e and e[1]
   b:SetShown(e~=nil)
   if e then
    b.title:SetText(e[2]);b.desc:SetText(e[3])
    b.icon:SetTexture("Interface\\Icons\\"..(icons[e[1]] or icons.buffs))
    b.tipTitle,b.tipBody=e[2],e[3]
    if e[1]=="advanced" then
     b.tipBody=tr("Example: show a bar with an icon. Choose Display, Bar, then + Layer. Save when ready.","Beispiel für einen Balken mit Symbol. Wähle Anzeige, Balken und dann + Ebene. Zum Schluss speichern.")
    end
   end
  end
  empty:SetShown(#results==0)
  markChosen(own,not find and group==1);markChosen(global,not find and group==2)
  clear:SetShown(find);prev:SetShown(offset>0);following:SetShown(#results>offset+8)
  heading:SetText(find and (tr("Results in all settings","Treffer in allen Einstellungen").."  ·  "..#results)
   or group==1 and tr("What would you like to change?","Was möchtest du ändern?") or tr("Settings for the entire addon","Einstellungen für das gesamte Addon"))
 end
 search:SetScript("OnTextChanged",function() offset=0;home.paint() end)
 search:SetScript("OnEscapePressed",function() scope(group) end)
 home:SetScript("OnHide",function() search:ClearFocus() end)
 home.reset=function() scope(1) end
end

local function describe(alert)
	local kind=alert.def.kind
	-- Die 2.77 ergänzten Alarme bekommen ihren Satz aus ihrer Art und dem Namen ihres Zaubers.
	local sentence = DESCRIPTIONS[alert.key]
	if not sentence and not alert.def.custom then
		local def = alert.def
		local pattern = kind == "totem" and L["%s: warns in combat while none of your totems of this element is standing."]
			or kind == "ready" and (def.defaults.needCasting and L["%s: appears as soon as your target casts something that can be interrupted and the spell is ready."] or L["%s: appears as soon as it is ready."])
			or kind == "active" and L["%s: shows while it is active."]
		local name = def.elementName or def.noteName
		if pattern and name then sentence = (pattern:gsub("%%s", (name:gsub("%%", "%%%%")))) end
		-- das Feuertotem: nur für Schamanen, die Feuertotems stellen; mit "nur bei genug Mana" fragt es nach dem Mana für das Totem
		if sentence and kind == "totem" and def.element == 1 then sentence = sentence .. " " .. L["It only shows for a character who has placed a fire totem before. With \"Show only with enough mana\" it also waits until your mana is enough for the totem."]
			.. " " .. L["As Elemental an enemy within 20 yards is enough: against a single enemy the sim places Searing Totem, which reaches that far."] end
	end
	-- Umgekehrte Anzeige: ein Satz je Art, für eingebaute und eigene Alarme gleich
	if ns.inverted(alert) then
		sentence = kind == "ready" and L["Reversed display: shows while the spell is cooling down, with the time it has left."]
			or kind == "missing" and L["Reversed display: shows while the aura is there, with the time it has left."]
			or L["Reversed display: shows while the aura is missing."]
	end
	return sentence or KIND_DESCRIPTIONS[kind] or ""
end

function view.switchPicture(mode)
	local a=view.graphicTarget or selected
	if mode==a.s.display then return end
	ns.Proc.picture(a,mode=="icon" and "icon" or a.s.texture)
end
function view.presetCard(button)
 button:SetHeight(58)
 local caption=button:GetFontString()
 if caption then
  caption:ClearAllPoints()
  caption:SetPoint("BOTTOM",button,"BOTTOM",0,5)
 end
 button.pictures={}
 function button:paint(path,count)
  local side=count and math.min(21,math.floor(142/count)-2) or 38
  local total=count or 1
  for i=1,total do
   local t=self.pictures[i]
   if not t then
    t=self:CreateTexture(nil,"ARTWORK")
    self.pictures[i]=t
   end
   t:ClearAllPoints()
   local x=(i-(total+1)/2)*(side+3)
   local y=count and 6-14*((i-(total+1)/2)/((total-1)/2))^2 or 0
   t:SetPoint("CENTER",self,"TOP",x,y-20)
   t:SetSize(side,side)
   t:SetTexture(path)
   local crop=count and .08 or 0
   t:SetTexCoord(crop,1-crop,crop,1-crop)
   t:Show()
  end
  for i=total+1,#self.pictures do self.pictures[i]:Hide() end
 end
end
function view.pictureAction(button)
 button:SetHeight(28)
 local label=button:GetFontString()
 if label then
  label:ClearAllPoints()
  label:SetPoint("LEFT",button,"LEFT",28,0)
  label:SetPoint("RIGHT",button,"RIGHT",-3,0)
 end
 local thumb=button:CreateTexture(nil,"ARTWORK")
 thumb:SetSize(22,22)
 thumb:SetPoint("LEFT",button,"LEFT",4,0)
 return thumb
end
function view.buildPictureChoices(look,effects)
	local tr,P=ns.Studio.L,ns.Proc
	local function target() return view.graphicTarget or selected end
	local function update()
		changed()
		ns.RefreshOptions(true)
	end
	function effects.openGraphics()
		if view.graphicTarget then ns.Studio.window.openGraphics()
		else activeTab="look";ns.RefreshOptions(true) end
	end
	addHeader(look,tr("Graphic presets","Grafikvorlagen"),0,-384,292)
	view.arcs=tip(addButton(look,tr("Soft arcs","Weiche Bögen"),126,0,-404,function()
		local a=target()
		local picker=P.pickArc(look,a,a.s.texture,function(key)
			if a==target() and P.picture(a,key) then update() end
		end,look)
		picker.target=a
	end),tr("Choose a shape and color. Previous graphic restores your layout.","Form und Farbe auswählen. „Vorherige Grafik“ stellt deine Anordnung wieder her."))
	local icons=tip(addButton(look,"",160,132,-404,function()
		local a=target()
		if P.stackMode(a) then
			if P.restorePicture(a) then update() end
		elseif P.stackIcons(a) then update() end
	end),"")
	view.stackIcons=icons
	view.presetCard(view.arcs)
	view.presetCard(icons)
	view.previousPicture=tip(addButton(look,tr("Previous graphic","Vorherige Grafik"),144,0,-467,function()
		if P.previousPicture(target()) and P.restorePicture(target()) then update() end
	end),tr("Restore the picture and layout from before your first selection in this session or draft.","Stellt Bild und Anordnung vor der ersten Auswahl in dieser Sitzung oder diesem Entwurf wieder her."))
	view.defaultPicture=tip(addButton(look,tr("Default graphic","Standardgrafik"),142,150,-467,function()
		if P.restorePicture(target(),true) then update() end
	end),tr("Restore the original graphic and layout. Sound and trigger rules stay unchanged.","Stellt die ursprüngliche Grafik und Anordnung wieder her. Ton und Auslöser bleiben erhalten."))
	view.copyGraphic=tip(addButton(look,tr("Copy look from another alert…","Stil von anderem Alarm kopieren …"),292,0,-500,function()
		local host=look.styles
		if not host then
			host=CreateFrame("Frame",nil,look)
			look.styles=host
			host:SetAllPoints(look)
			host:EnableMouse(true)
			skin.fill(host,"BACKGROUND",.035,.055,.08,1)
			host.openGraphics=function() host:Hide() end
			host:SetScript("OnHide",function() if host.editor then host.editor:Hide() end end)
		end
		if P.open(target(),"style",changed,host) then host:Show() end
	end),tr("Copy artwork and colors. Position and triggers stay unchanged.","Übernimmt Grafik und Farben. Position und Auslöser bleiben unverändert."))
	local prior=view.pictureAction(view.previousPicture)
	local original=view.pictureAction(view.defaultPicture)
	view.pictureAction(view.copyGraphic):SetTexture("Interface\\Icons\\INV_Scroll_03")
	local function refresh()
		local a=target()
		local n=P.stackCount(a)
		if look.styles and look.styles.editor and look.styles.editor.target~=a then look.styles:Hide() end
		local s=a.s
		icons:SetShown(n~=nil)
		local active=P.stackMode(a)
		local old=P.previewIcon(a,"previous")
		local base=P.previewIcon(a,"default")
		prior:SetTexture(old or "Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
		prior:SetAlpha(old and 1 or .36)
		original:SetTexture(base)
		view.arcs:SetWidth(n and 126 or 292)
		view.arcs:paint(P.arcExample(a))
		if active then icons:paint(old or base)
		elseif n then icons:paint(P.previewIcon(a,"stack"),n) end
		icons:SetText(active and tr("Back to graphic","Zurück zur Grafik") or tr("One icon per stack","Ein Symbol pro Stapel"))
		icons.tipBody=active and tr("Restore the previous graphic, or the default if no earlier selection is available.","Stellt die vorherige Grafik wieder her. Fehlt sie, wird die Standardgrafik verwendet.")
			or tr("Places spell icons in an arc. Change the fill order under Effects.","Ordnet Zaubersymbole im Bogen an. Die Füllrichtung wählst du unter Effekte.")
		markChosen(view.arcs,s.display=="texture" and ns.TEXTURES[s.texture] and ns.TEXTURES[s.texture].arc)
		view.previousPicture:SetEnabled(P.previousPicture(a))
		view.defaultPicture:SetShown(a.def.defaults and a.def.defaults.texture~=nil or false)
		if look.picker and look.picker.target~=a then look.picker:Hide() end
	end
	widgets[#widgets+1]={Refresh=refresh}
	look:SetScript("OnHide",function()
		if look.picker then look.picker:Hide() end
		if look.styles then look.styles:Hide() end
	end)
end

function view.showRowTip(self)
	if not GameTooltip then return end
	if not self.alert then hideTooltip() return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	GameTooltip:SetText(self.alert.def.title, 1, 0.82, 0)
	GameTooltip:AddLine(STATE_TEXT[self.state] or "", 1, 1, 1, true)
	if not self.alert.studio then
		local detail=describe(self.alert)
		if detail and detail~="" then GameTooltip:AddLine(detail,.8,.9,1,true) end
	else
		local a=self.alert.s
		GameTooltip:AddLine(ns.Studio.L("Advanced","Erweitert").."   ·   "..#a.rules.." "..ns.Studio.L("triggers","Auslöser").."   ·   "..#a.effects.." "..ns.Studio.L("reactions","Reaktionen")..(a.group~="" and ("   ·   "..a.group) or ""),.4,.8,1,true)
	end
	GameTooltip:AddLine(L["Right-click: switch on or off."], 0.6, 0.6, 0.6, true)
	GameTooltip:Show()
end

local function createFrame()
	skin.modern = ns.db ~= nil and ns.db.optionsStyle == "modern"
	if skin.modern then skin.readTheme() end
	skin.face = skin.resolveFace()
	local ok, window
	if not skin.modern then ok, window = pcall(CreateFrame, "Frame", FRAME_NAME, UIParent, "BasicFrameTemplateWithInset") end
	if skin.modern then
		window = CreateFrame("Frame", FRAME_NAME, UIParent)
		skin.window(window)
		skin.addArt(window, SIDE_X + SIDE_W + 8)
	elseif not ok or not window then
		window = CreateFrame("Frame", FRAME_NAME, UIParent)
		local background = window:CreateTexture(nil, "BACKGROUND")
		background:SetAllPoints(window)
		background:SetColorTexture(0.05, 0.05, 0.07, 0.95)
		local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", window, "TOPRIGHT", 0, 0)
	end
	window:Hide()
	window:SetSize(WIDTH, HEIGHT)
	window.modern = skin.modern
	skin.applyScale(window, ns.db and ns.db.optionsScale or 1)
	tip(skin.addGrip(window, WIDTH, HEIGHT, function(scale)
		ns.db.optionsScale = scale
		ns.RefreshOptions()
	end), L["Drag to make the window bigger or smaller. A right click puts it back to 100 %."], L["Window size"])
	window:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -60)
	window:SetFrameStrata("DIALOG")
	window:SetToplevel(true)
	window:SetClampedToScreen(true)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", window.StartMoving)
	window:SetScript("OnDragStop", window.StopMovingOrSizing)
	if UISpecialFrames then tinsert(UISpecialFrames, FRAME_NAME) end -- schließt mit Escape

	-- Oben rechts: einklappen und die Größe des Fensters
	-- Eingeklappt bleibt die Vorschau des gewählten Alarms stehen: So sieht man sie
	-- auch dann, wenn das Fenster die Bildschirmmitte verdeckt hat.
	local collapseButton = tip(skin.addCollapse(window, function(parent, text, width, onClick)
		return addButton(parent, text, width, 0, 0, onClick)
	end, skin.keepPreview, skin.dropPreview), L["Hides the window behind a small bar, so you can see the game. A click on the bar brings the window back."], L["Collapse"])
	tip(window.mini.icon, L["Opens the options window again."], L["Expand"])
	tip(window.mini.expandButton, L["Opens the options window again."], L["Expand"])
	tip(window.mini.closeButton, L["Closes the bar. The window opens again from the minimap button or with the slash command."], L["Close"])
	do
		local keep = sink
		sink = { list = widgets, changed = function() end }
		local topScale = tip(addSlider(window, "TitleScale", L["Window size"], 0, 0, skin.SCALE_MIN * 100, skin.SCALE_MAX * 100, 5,
			function(value) return ("%d %%"):format(value) end,
			function() return math.floor((ns.db.optionsScale or 1) * 100 + 0.5) end,
			function(value)
				ns.db.optionsScale = value / 100
				-- Während des Ziehens bliebe der Regler nicht unter der Maus: erst beim Loslassen.
				if not (IsMouseButtonDown and IsMouseButtonDown("LeftButton")) then skin.applyScale(window, ns.db.optionsScale) end
			end),
			L["Makes the whole options window bigger or smaller. You can also drag the corner at the bottom right of the window."])
		topScale:SetScript("OnMouseUp", function()
			skin.applyScale(window, ns.db.optionsScale or 1)
			ns.RefreshOptions()
		end)
		topScale:SetWidth(110)
		topScale:ClearAllPoints()
		topScale:SetPoint("RIGHT", collapseButton, "LEFT", -12, 0)
		topScale.label:ClearAllPoints()
		topScale.label:SetPoint("RIGHT", topScale, "LEFT", -8, 0)
		window.topScale = topScale
		sink = keep
	end

	local title = window.TitleText or (window.TitleContainer and window.TitleContainer.TitleText)
	if type(title) ~= "table" or not title.SetText then
		title = window:CreateFontString(nil, "OVERLAY", skin.font("GameFontHighlight"))
		title:SetPoint("TOP", window, "TOP", 0, -5)
	end
	-- Die Version steht in der Titelzeile, das spart der Liste links eine Zeile.
	local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version")
	title:SetText("ShamanAlerts" .. (version and ("  |cff999999" .. tostring(version) .. "|r") or ""))
	-- Die Innenfläche der Vorlage reicht je nach Spielversion verschieden weit.
	-- Hier füllt sie das ganze Fenster unter der Titelzeile.
	if type(window.Inset) == "table" and window.Inset.ClearAllPoints then
		window.Inset:ClearAllPoints()
		window.Inset:SetPoint("TOPLEFT", window, "TOPLEFT", 4, -24)
		window.Inset:SetPoint("BOTTOMRIGHT", window, "BOTTOMRIGHT", -6, 4)
	end

	-- Links: Liste der Alarme und der übrigen Seiten ---------------------------
	local shade = window:CreateTexture(nil, "BORDER")
	shade:SetColorTexture(0, 0, 0, 0.28)
	shade:SetPoint("TOPLEFT", window, "TOPLEFT", SIDE_X - 6, -28)
	shade:SetSize(SIDE_W + 12, HEIGHT - 38)
	local divider = window:CreateTexture(nil, "ARTWORK")
	divider:SetColorTexture(1, 1, 1, 0.12)
	divider:SetSize(1, HEIGHT - 38)
	divider:SetPoint("TOPLEFT", window, "TOPLEFT", SIDE_X + SIDE_W + 7, -28)

	-- Tooltip einer Alarmzeile: Name, Zustand und der Hinweis auf den Rechtsklick
	view.rows = {}
	for index = 1, MAX_ROWS do
		local row = addRow(window, LIST_TOP - (index - 1) * ROW_H, function(self, button)
			if not self.alert then return end
			-- Rechtsklick schaltet den Alarm an oder aus, ohne die Auswahl zu ändern.
			if button == "RightButton" then
				local alert = self.alert
				if alert.studio then
					if ns.Studio.Toggle(alert.studio) then
						refreshSidebar()
						view.showRowTip(self)
					end
					return
				end
				alert.s.enabled = not alert.s.enabled
				ns.updateEngineSounds()
				if alert == selected then ns.applyPreview(alert) end
				ns.flushBuild(alert)
				ns.RefreshOptions()
				if not self.alert then hideTooltip()
				elseif GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then view.showRowTip(self) end
				return
			end
			selectAlert(self.alert)
		end)
		if row.RegisterForClicks then row:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
		row:SetScript("OnEnter", view.showRowTip)
		row:SetScript("OnLeave", hideTooltip)
		-- Mausrad: bei mehr Alarmen, als Zeilen da sind, durch die Liste rollen
		if row.EnableMouseWheel then row:EnableMouseWheel(true) end
		row:SetScript("OnMouseWheel", function(self, delta)
			local step = IsShiftKeyDown and IsShiftKeyDown() and MAX_ROWS - 1 or 3
			view.offset = (view.offset or 0) - (delta > 0 and step or -step)
			refreshSidebar()
			view.showRowTip(self)
		end)
		view.rows[index] = row
	end
	local listEnd = LIST_TOP - MAX_ROWS * ROW_H
	view.createSearch(window, listEnd)
	view.newAlert = tip(addButton(window, L["+ New alert"], SIDE_W - 82, SIDE_X, listEnd, function() view.openQuick() end),
		L["Creates your own alert for any buff, debuff or spell. Kind, name and looks are set on the right afterwards."])

	view.newAlert:SetScript("OnReceiveDrag", view.receiveSpell)

	-- Die übrigen Seiten stehen unter einer Überschrift, die wie die der Gruppen aussieht.
	local pagesHeading = addRow(window, listEnd - 30, function() end)
	pagesHeading.heading:SetText(ns.Studio.L("Addon and bars","Addon und Leisten"))
	pagesHeading.heading:Show()
	pagesHeading.rule:Show()
	pagesHeading.dot:Hide()
	pagesHeading.mark:Hide()
	pagesHeading.hover:SetAlpha(0)
	pagesHeading:EnableMouse(false)
	view.pagesHeading = pagesHeading
	view.backToAlert = tip(addButton(window, "‹  " .. L["Back to alerts"], SIDE_W, SIDE_X, listEnd - 24, function()
		activeTab="home";view.tabFrames.home.reset()
		if not view.revealSelection() then view.resetSearch() end
		selectAlert(selected)
	end), "", L["Back to alerts"])
	view.backToAlert:SetHeight(20)
	view.backToAlert:Hide()
	view.pageRows = {}
	for index, page in ipairs(PAGES) do
		local row = addRow(window, listEnd - 54 - (index - 1) * ROW_H, function(self) showPage(self.page) end)
		row.page = page.key
		row.dot:Hide()
		row.label:SetText(page.name)
		view.pageRows[index] = row
	end

	-- Rechts: Seite des gewählten Alarms ---------------------------------------
	local page = CreateFrame("Frame", nil, window)
	page:SetPoint("TOPLEFT", window, "TOPLEFT", CONTENT_X, -28)
	page:SetSize(CONTENT_W, PAGE_H)
	pages.alerts = page
	local create = CreateFrame("Frame", nil, window)
	create:SetAllPoints(page)
	create:Hide()
	pages.create = create
	local tr = ns.Studio.L
	view.buildCreator(create)

	view.title = addText(page, "", skin.font("GameFontNormalLarge"), 0, -8)
	view.kind = page:CreateFontString(nil, "ARTWORK", skin.font("GameFontDisableSmall"))
	view.title:SetWidth(286)
	view.title:SetWordWrap(false)
	view.kind:SetPoint("TOPLEFT", page, "TOPLEFT", 292, -11)
	view.kind:SetWidth(118)
	view.kind:SetJustifyH("RIGHT")
	view.kind:SetWordWrap(false)
	view.desc = addText(page, "", skin.font("GameFontHighlightSmall"), 0, -32, CONTENT_W - 120)
	view.desc:SetJustifyV("TOP")
	view.desc:SetHeight(30)
	if view.desc.SetMaxLines then view.desc:SetMaxLines(2) end
	view.info = tip(CreateFrame("Frame", nil, page), "", "")
	view.info:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -4)
	view.info:SetSize(410, 58)
	view.info:EnableMouse(true)
	view.infoLabel = addText(page, L["Details"] .. "  (?)", skin.font("GameFontHighlightSmall"), CONTENT_W - 110, -37, 100)
	view.infoLabel:SetJustifyH("RIGHT")
	view.infoLabel:SetWordWrap(false)
	view.infoHint = tip(CreateFrame("Frame", nil, page), "", "")
	view.infoHint:SetAllPoints(view.infoLabel)
	view.infoHint:EnableMouse(true)
	tip(addCheck(page, L["Enabled"], 418, -6,
		function()
			local i=selected and view.normalAlert==selected and ns.Studio.Linked(selected,"SHAMAN")
			if i then return ns.Studio.Data()[i].enabled end
			return cur().enabled
		end,
		function(value)
			local i=selected and view.normalAlert==selected and ns.Studio.Linked(selected,"SHAMAN")
			if i then
				if ns.Studio.Data()[i].enabled~=value then ns.Studio.Toggle(i) end
				ns.RefreshOptions()
				return
			end
			cur().enabled = value
			ns.updateEngineSounds()
			changed()
			ns.RefreshOptions()
		end), L["Switches this alert on or off. The other settings are kept."])

	-- Reiter
	local tabFrames = {}
	view.tabs = {}
	local tabWidth = math.floor((CONTENT_W - (#TABS - 1) * 4) / #TABS)
	for index, tab in ipairs(TABS) do
		local button = addButton(page, tab.name, tabWidth, (index - 1) * (tabWidth + 4), -66, function()
			if activeTab ~= tab.key then ns.stopSample() end
			activeTab = tab.key
			if activeTab=="home" then view.tabFrames.home.reset() end
			ns.RefreshOptions()
		end)
		button.tabKey = tab.key
		button:SetHeight(26)
		skin.asTab(button)
		button.underline = button:CreateTexture(nil, "OVERLAY")
		button.underline:SetColorTexture(skin.accent(1))
		button.underline:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 4, -1)
		button.underline:SetPoint("TOPRIGHT", button, "BOTTOMRIGHT", -4, -1)
		button.underline:SetHeight(2)
		view.tabs[index] = button
		local content = CreateFrame("Frame", nil, page)
		content:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -104)
		content:SetSize(CONTENT_W, PAGE_H - 104 - 46)
		tabFrames[tab.key] = content
	end
	view.tabFrames = tabFrames
	view.buildHome(tabFrames.home)
	for _,button in ipairs(view.tabs) do
		local info=tabFrames.home.hints[button.tabKey]
		if info then tip(button,info[3],button:GetText()) end
	end
	for _,row in ipairs(view.pageRows) do
		local info=tabFrames.home.hints[row.page]
		if info then tip(row,info[3],row.label:GetText()) end
	end
	local effects=tabFrames.effects
	local waitText=addText(effects,ns.Studio.L("You can edit effects after combat.","Effekte kannst du nach dem Kampf bearbeiten."),nil,24,-30,650)
	waitText:Hide()
	effects:RegisterEvent("PLAYER_REGEN_DISABLED")
	effects:RegisterEvent("PLAYER_REGEN_ENABLED")
	local function syncCombat()
		local locked=ns.Studio.Locked()
		waitText:SetShown(locked)
		if locked then
			if effects.editor then effects.editor:Hide() end
		elseif effects:IsVisible() then
			ns.Proc.open(view.graphicTarget or selected,"display",changed,effects)
		end
	end
	effects:SetScript("OnEvent",syncCombat)
	effects:SetScript("OnShow",syncCombat)
	effects:SetScript("OnHide",function(self)
		if self.editor then self.editor:Hide() end
	end)
	effects:Hide()
	local tabLine = page:CreateTexture(nil, "ARTWORK")
	if skin.modern then tabLine:SetColorTexture(1, 1, 1, 0.1) else tabLine:SetColorTexture(skin.accent(0.35)) end
	tabLine:SetSize(CONTENT_W, 1)
	tabLine:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -92)

	-- Reiter "Grafik" -----------------------------------------------------------
	view.artStart=#widgets+1
	local look = tabFrames.look
	addHeader(look, L["Appearance"], 0, 0, 292)
	view.appearanceInputs(look)
	local function setMotion(kind)
		cur().pulse,cur().animation=kind=="pulse",kind
		changed()
		ns.RefreshOptions()
	end
	view.motion=addButton(look,"",292,0,-109,function()
		local kinds=ns.Studio.animations
		for i,k in ipairs(kinds) do
			if ns.motion(cur())==k then setMotion(kinds[i%#kinds+1]);return end
		end
	end)
	view.motion.Refresh=function(self) self:SetText("Animation · "..ns.Studio.Title(ns.motion(cur()))) end
	addDropdown(view.motion,function()
		local items={}
		for i,k in ipairs(ns.Studio.animations) do items[i]={k,ns.Studio.Title(k)} end
		return items
	end,function() return ns.motion(cur()) end,setMotion)
	widgets[#widgets+1]=view.motion
	view.effects=addButton(look,"",292,0,-136,function()
		if view.graphicTarget then
			ns.Studio.window.openEffects()
		else
			activeTab="effects"
			ns.RefreshOptions()
		end
	end)
	function view.effects:Refresh()
		local kind=(view.graphicTarget or selected).def.kind
		local stack=kind=="stacks" or kind=="combo"
		self:SetText(stack and ns.Studio.L("Stacks and effects","Stapel und Effekte") or ns.Studio.L("Display effects","Anzeigeeffekte"))
	end
	widgets[#widgets+1]=view.effects

	view.buildPictureChoices(look,effects)
	local displayButton = tip(addButton(look, "", 292, 0, -172, function()
		view.switchPicture(cur().display == "icon" and "texture" or "icon")
		ns.RefreshOptions(true)
		changed()
	end), L["Switches between a painted picture and the icon of the spell as it appears on the action bars."])
	displayButton.Refresh = function(self)
		self:SetText(L["Display: "] .. (cur().display == "icon" and L["Spell icon"] or L["Texture"]))
	end
	widgets[#widgets + 1] = displayButton
	displayButton.displayMode = true
	addDropdown(displayButton, function() return { { "texture", L["Texture"] }, { "icon", L["Spell icon"] } } end,
		function() return cur().display == "icon" and "icon" or "texture" end,
		function(key)
			view.switchPicture(key)
			ns.RefreshOptions(true)
			changed()
		end)

	-- Textur: Auswahl, Farbe, Überblendung, eigener Pfad
	local textureGroup = {}
	local function inTextureGroup(region)
		textureGroup[#textureGroup + 1] = region
		if region.label then textureGroup[#textureGroup + 1] = region.label end
		return region
	end
	addHeader(look, L["Picture"], 320, 0, BROWSER_W)
	local browserView = addTextureBrowser(look, 320, -24)
	view.pictureThumbs = browserView.thumbs
	for _, region in ipairs(browserView.regions) do inTextureGroup(region) end

	inTextureGroup(addText(look, L["Color:"], nil, 0, -212))
	inTextureGroup(view.galleryColors(look))
	inTextureGroup(addText(look,"Blend",nil,0,-238))
	inTextureGroup(view.galleryBlend(look))

	view.pathToggle=inTextureGroup(addButton(look,"",292,0,-260,function()
		view.pathOwner=cur()
		view.pathOpen=not view.pathOpen
		ns.RefreshOptions()
		if view.pathOpen then view.pathBox:SetFocus() else view.pathBox:ClearFocus() end
	end))
	local pathBox = inTextureGroup(addEditBox(look, 284, 0, -284, function(_, text)
		if text == "" then return end
		ns.Proc.picture(view.graphicTarget or selected,ns.TEXTURES[text:lower()] and text:lower() or text)
		ns.RefreshOptions(true)
		changed()
	end))
	pathBox.field = "path"
	view.pathBox=pathBox
	view.bindEdit(pathBox, function(s) return not ns.TEXTURES[s.texture] and s.texture end)
	widgets[#widgets + 1] = pathBox

	-- Zaubersymbol: Vorschau, Zoom, Rahmen, Symbolwahl
	local iconGroup = {}
	local function inIconGroup(region)
		iconGroup[#iconGroup + 1] = region
		if region.label then iconGroup[#iconGroup + 1] = region.label end
		return region
	end
	inIconGroup(addText(look,
		ns.Studio.L("Uses the spell icon automatically. Choose a different spell below if needed.","Das Symbol des Zaubers wird automatisch verwendet. Bei Bedarf kannst du es unten ändern."),
		skin.font("GameFontDisableSmall"), 320, -26, BROWSER_W))
	local sample = CreateFrame("Frame", nil, look)
	view.iconSample = sample
	sample:SetSize(72, 72)
	sample:SetPoint("TOPLEFT", look, "TOPLEFT", 322, -76)
	sample.border = sample:CreateTexture(nil, "BACKGROUND")
	sample.border:SetAllPoints(sample)
	sample.icon = sample:CreateTexture(nil, "ARTWORK")
	sample.Refresh = function(self)
		local settings = cur()
		-- Rahmen im Verhältnis zur Alarmgröße, damit das Muster dem Original entspricht
		local border = settings.iconBorder * 72 / math.max(1, settings.size)
		local color = settings.iconBorderColor
		self.border:SetColorTexture(color[1], color[2], color[3], settings.iconBorder > 0 and 1 or 0)
		self.icon:ClearAllPoints()
		self.icon:SetPoint("TOPLEFT", self, "TOPLEFT", border, -border)
		self.icon:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -border, border)
		self.icon:SetTexture(ns.resolveIcon(view.graphicTarget or selected))
		local crop = settings.iconZoom / 100
		self.icon:SetTexCoord(crop, 1 - crop, crop, 1 - crop)
	end
	widgets[#widgets + 1] = sample
	inIconGroup(sample)

	inIconGroup(addSlider(look, "IconZoom", L["Zoom"], 420, -88, 0, 40, 1,
		function(value) return ("%d %%"):format(value) end,
		function() return cur().iconZoom end,
		function(value)
			cur().iconZoom = value
			sample:Refresh()
		end))
	inIconGroup(addSlider(look, "IconBorder", L["Border width"], 420, -134, 0, 8, 1,
		function(value) return ("%d"):format(value) end,
		function() return cur().iconBorder end,
		function(value)
			cur().iconBorder = value
			sample:Refresh()
		end))
	inIconGroup(addText(look, L["Border color:"], nil, 320, -174))
	inIconGroup(addSwatch(look, 404, -169, "iconBorderColor", "fill"))
	inIconGroup(addButton(look, L["Black"], 70, 434, -169, function()
		cur().iconBorderColor = { 0, 0, 0 }
		ns.RefreshOptions()
		changed()
	end))
	inIconGroup(addText(look, L["Other icon (spell ID, spell name or texture path). Leave empty for the usual icon:"], nil, 320, -208, BROWSER_W))
	local iconBox = inIconGroup(addEditBox(look, 300, 320, -238, function(_, text)
		cur().iconSpell = text
		ns.RefreshOptions()
		changed()
	end))
	iconBox.field = "iconSpell"
	view.bindEdit(iconBox, function(s) return s.iconSpell end)
	widgets[#widgets + 1] = iconBox

	do
		addText(look, L["Short label on the picture (optional)"], nil, 0, -324, 292)
		local caption = addEditBox(look, 284, 0, -346, function(_, text)
			cur().caption = text
			changed()
		end)
		caption:SetMaxLetters(32)
		caption.field = "caption"
		view.bindEdit(caption, function(s) return s.caption end)
		widgets[#widgets + 1] = caption
	end

	-- Blendet je nach Darstellung die eine oder die andere Gruppe ein.
	local displayToggle = {}
	displayToggle.Refresh = function()
		local icon = cur().display == "icon"
		for _, region in ipairs(textureGroup) do region:SetShown(not icon) end
		for _, region in ipairs(iconGroup) do region:SetShown(icon) end
		if view.pathOwner~=cur() then
			view.pathOwner=cur()
			view.pathOpen=not ns.TEXTURES[cur().texture]
		end
		view.pathToggle:SetText(view.pathOpen and L["Custom path (Enter applies):"] or ns.Studio.L("+ Use a custom image path","+ Eigenen Bildpfad verwenden"))
		view.pathBox:SetShown(not icon and view.pathOpen)
		if icon then
			for _, thumb in ipairs(browserView.thumbs) do thumb:Hide() end
			browserView.empty:Hide()
			for _, button in ipairs(browserView.alternatives) do button:Hide() end
		end
	end
	widgets[#widgets + 1] = displayToggle

	-- Reiter "Anordnung" --------------------------------------------------------
	view.artSplit=#widgets
	local place = tabFrames.layout
	addHeader(place, ns.Studio.L("Placement","Platzieren"), 0, 0, 440)
	do
		local tr=ns.Studio.L
		local left=462
		addHeader(place,tr("Quick layouts","Schnellauswahl"),left,0,268)
		view.presets={}
		local function preset(key,title,count,col,row,points)
			local b=addButton(place,title,130,left+col*137,-24-row*52,function()
				local s=cur()
				s.layout,s.count,s.copyOffsets=key,count,{}
				if key~="center" then s.distance=math.min(500,math.max(60,math.ceil(s.size*.7))) end
				changed();ns.RefreshOptions()
			end)
			b:SetHeight(46)
			local font=b:GetFontString()
			if font then font:ClearAllPoints();font:SetPoint("BOTTOM",b,"BOTTOM",0,5) end
			for i=1,#points,2 do
				local dot=b:CreateTexture(nil,"OVERLAY")
				dot:SetColorTexture(.38,.82,1,1)
				dot:SetSize(7,7)
				dot:SetPoint("TOP",b,"TOP",points[i],points[i+1]-12)
			end
			b.Refresh=function()
				local s=cur()
				markChosen(b,s.layout==key and (key=="center" or s.count==count) and not next(s.copyOffsets or {}))
			end
			view.presets[key]=b
			widgets[#widgets+1]=b
		end
		preset("center",tr("One picture","Ein Bild"),1,0,0,{0,0})
		preset("sides",tr("Left + right","Links + rechts"),1,1,0,{-12,0,12,0})
		preset("topbottom",tr("Above + below","Oben + unten"),1,0,1,{0,6,0,-6})
		preset("around",tr("Circle","Kreis"),4,1,1,{0,7,12,0,0,-7,-12,0})
		local reset=addButton(place,tr("Reset individual changes","Einzeländerungen zurücksetzen"),267,left,-132,function()
			cur().copyOffsets={}
			changed();ns.RefreshOptions()
		end)
		reset.Refresh=function() reset:SetEnabled(next(cur().copyOffsets or {})~=nil) end
		view.resetCopies=reset
		widgets[#widgets+1]=reset
		local hint=addText(place,tr("Drag to move. Resize with the bottom right corner or wheel.","Bild verschieben. Für die Größe unten rechts ziehen oder das Mausrad nutzen."),skin.font("GameFontDisableSmall"),left,-161,270)

		widgets[#widgets+1]=hint
	end
	local function setLayout(key)
		if cur().layout~=key then cur().copyOffsets={} end
		cur().layout = key
		ns.RefreshOptions()
		changed()
	end
	local function stepLayout()
		local index = 1
		for position, layout in ipairs(ns.LAYOUTS) do
			if layout.key == cur().layout then index = position end
		end
		setLayout(ns.LAYOUTS[index % #ns.LAYOUTS + 1].key)
	end
	local layoutButton = tip(addButton(place, "", 200, 0, -24, function(self)
		if not skin.modern and not (MenuUtil and MenuUtil.CreateContextMenu) then return stepLayout() end
		local ok = pcall(skin.contextMenu, self, function(_, root)
			for _, layout in ipairs(ns.LAYOUTS) do
				root:CreateRadio(layout.name,
					function() return cur().layout == layout.key end,
					function() setLayout(layout.key) end)
			end
		end)
		if not ok then stepLayout() end
	end), L["Where the copies of the graphic stand: in the center, as an arc on one side, on two sides or all around."], L["Layout"])
	skin.asDropdown(layoutButton)
	layoutButton.Refresh = function(self)
		self:SetText((ns.LAYOUTS[cur().layout] or ns.LAYOUTS.center).name)
	end
	widgets[#widgets + 1] = layoutButton
	view.layoutButton=layoutButton
	tip(addCheck(place, L["Rotate outwards"], 220, -23,
		function() return cur().rotate end,
		function(value)
			cur().rotate = value
			changed()
		end), L["Rotates each copy so that its top edge points away from the character."]).visibleIf = function() return cur().display ~= "icon" end
	tip(addSlider(place, "Count", L["Copies per arc"], 4, -76, 1, 8, 1,
		function(value) return ("%d"):format(value) end,
		function() return cur().count end,
		function(value) cur().count = value end), L["This many copies of the graphic stand side by side on each arc."])
	tip(addSlider(place, "Distance", L["Distance from the center"], 224, -76, 0, 500, 5,
		function(value) return ("%d"):format(value) end,
		function() return cur().distance end,
		function(value) cur().distance = value end), L["Distance of the graphic from the character in pixels."])
	tip(addSlider(place, "Spread", L["Angle between copies"], 4, -122, 5, 120, 1,
		function(value) return ("%d°"):format(value) end,
		function() return cur().spread end,
		function(value) cur().spread = value end), L["How far apart several copies stand on the arc."])
	tip(addCheck(place, L["One more copy per stack"], 220, -114,
		function() return cur().perStack end,
		function(value)
			cur().perStack = value
			changed()
		end, "stacks"), L["With every further stack one more copy appears, up to the set number."])
	-- Drehen und Spiegeln wirken nur auf Texturen, nicht auf Zaubersymbole.
	local function textureMode() return cur().display ~= "icon" end
	tip(addSlider(place, "Angle", L["Rotation of the texture"], 4, -168, 0, 345, 15,
		function(value) return ("%d°"):format(value) end,
		function() return cur().angle end,
		function(value) cur().angle = value end), L["Rotates the picture in steps of 15 degrees. Mirrored copies rotate the other way."]).visibleIf = textureMode
	tip(addCheck(place, L["Mirror"], 220, -160,
		function() return cur().flip end,
		function(value)
			cur().flip = value
			changed()
		end), L["Mirrors the picture horizontally."]).visibleIf = textureMode

	addHeader(place, L["Position"], 0, -206, CONTENT_W)
	local position = addText(place, "", nil, 0, -230, 350)
	position.Refresh = function(self)
		self:SetText(ns.Studio.L("Group center   X %d   Y %d","Gruppenmitte   X %d   Y %d"):format(cur().x, cur().y))
	end
	widgets[#widgets + 1] = position
	view.positionInputs(place, position)
	view.artEnd=#widgets
	-- Gemeinsame Lage: Wer sie teilt, bekommt ein Häkchen; wer sie vorgibt, eine Zeile mit den Namen.
	local function shareTitle()
		local key = selected.def.defaults.placeLike
		local leader = type(key) == "string" and key ~= "" and ns.alerts[key] or nil
		return leader and leader.def.title or nil
	end
	local shareCheck = tip(addCheck(place, "", 384, -254,
		function() return ns.internals.placeLeader(selected) ~= nil end,
		function(value)
			if value then
				cur().placeLike = selected.def.defaults.placeLike
				ns.internals.joinPlacement(selected)
			else
				cur().placeLike = ""
			end
			ns.RefreshOptions()
			changed()
		end), L["Place and size apply to all alerts with this checkbox together, only the picture changes. Moving or resizing one of them changes all. Without the checkbox this alert stands on its own."], L["Shared place"])
	view.shareTool,view.leadTool=shareCheck,nil
	shareCheck.visibleIf = function() return shareTitle() ~= nil end
	local shareRefresh = shareCheck.Refresh
	shareCheck.Refresh = function(self)
		self.label:SetText(L["Same place as \""] .. (shareTitle() or "") .. "\"")
		shareRefresh(self)
	end
	-- Beim Alarm, der die Stelle vorgibt: ein Häkchen, das alle auf einmal koppelt oder löst.
	local function followers()
		local list = {}
		for _, other in ipairs(ns.alerts) do
			if other ~= selected and other.def.defaults.placeLike == selected.key then list[#list + 1] = other end
		end
		return list
	end
	local leadCheck = tip(addCheck(place, "", 384, -254,
		function()
			for _, other in ipairs(followers()) do
				if ns.internals.placeLeader(other) == selected then return true end
			end
			return false
		end,
		function(value)
			for _, other in ipairs(followers()) do
				if value then
					other.s.placeLike = selected.key
					ns.internals.joinPlacement(other)
				else
					other.s.placeLike = ""
				end
				ns.scheduleBuild(other)
			end
			ns.RefreshOptions()
			changed()
		end), L["Place and size apply to all alerts with this checkbox together, only the picture changes. Moving or resizing one of them changes all. Without the checkbox this alert stands on its own."], L["Shared place"])
	view.leadTool=leadCheck
	leadCheck.visibleIf = function() return shareTitle() == nil and #followers() > 0 end
	leadCheck.label:SetWidth(330)
	leadCheck.label:SetJustifyH("LEFT")
	if leadCheck.label.SetWordWrap then leadCheck.label:SetWordWrap(true) end
	local leadRefresh = leadCheck.Refresh
	leadCheck.Refresh = function(self)
		local names = {}
		for _, other in ipairs(followers()) do names[#names + 1] = other.def.title end
		self.label:SetText(L["Place and size also apply to: "] .. table.concat(names, ", ") .. ".")
		leadRefresh(self)
	end
	view.placementHint=addText(place, ns.Studio.L("Individual changes one picture. Group changes all of them. Use Next to reach overlapping pictures.","Einzeln ändert ein Bild, Gruppe alle zusammen. Mit Weiter erreichst du auch verdeckte Bilder."),
		skin.font("GameFontDisableSmall"), 0, -290, 620)
	view.placementHint.visibleIf=function()
		local kind=(view.graphicTarget or selected).def.kind
		return kind~="stacks" and kind~="combo"
	end
	widgets[#widgets+1]=view.placementHint

	view.layerTools=CreateFrame("Frame",nil,place)
	view.layerTools:SetAllPoints(place)
	addHeader(view.layerTools, L["Layer"], 0, -336, CONTENT_W)
	local layerText = addText(view.layerTools, "", nil, 0, -364, 420)
	layerText.Refresh = function(self)
		self:SetText(L["Place %d of %d: the higher, the further in front."]:format(ns.layerPosition(selected) or 0, #ns.alerts))
	end
	widgets[#widgets + 1] = layerText
	tip(addButton(view.layerTools, L["Order layers"], 190, 430, -359, function() showPage("layers") end),
		L["Opens the list of all alerts. Drag them into the order in which they lie on top of each other."])

	-- Reiter "Bedingungen" ------------------------------------------------------
	-- Welche Bedingungen es gibt, hängt von der Art des Alarms ab. Beide Spalten
	-- sind deshalb fließend: Was zu sehen ist, rückt lückenlos untereinander.
	-- Die Plätze, die hier beim Anlegen stehen, sind nur Platzhalter.
	local rules = tabFrames.rules
	local left = newFlow(rules, 0, 356)
	local right = newFlow(rules, 390, 356)
	local rota = { tab = tabFrames.order }
	rota.left = newFlow(rota.tab, 0, 356)
	rota.right = newFlow(rota.tab, 390, 356)
	rota.left:section(ns.Studio.L("Priority of this alert","Vorrang dieses Alarms"))
	rota.right:section(L["Other spells and the fight"])
	view.flows = { left, right, rota.left, rota.right }

	local CHECK, SLIDER, RISE = 24, 46, 20 -- Zeilenhöhen; Regler tragen ihre Beschriftung darüber

	-- Links oben: wann der Alarm überhaupt erscheint -----------------------------
	left:section(L["When the alert appears"])
	left:add(tip(addSlider(rules, "Threshold", L["Appears from stacks"], 0, 0, 1, 10, 1,
		function(value) return ("%d"):format(value) end,
		function() return cur().threshold end,
		function(value)
			cur().threshold = value
			selected.lastStacks = nil
		end, "stacks"), L["From this many stacks of the buff the graphic appears."]), SLIDER, 4, RISE)
	local stackNote = addText(rules, L["For stack alerts the game draws the graphic itself. Further conditions are not possible there."], skin.font("GameFontDisableSmall"), 0, 0, 350)
	stackNote.kind = "stacks"
	widgets[#widgets + 1] = stackNote
	left:add(stackNote, 34, 0, 6)
	left:add(tip(addCheck(rules, L["Reversed display"], 0, 0,
		function() return cur().invert == true end,
		function(value)
			cur().invert = value
			selected.shownAt = nil
			ns.RefreshOptions() -- die Restzeit auf der Seite "Aussehen" gibt es nur passend dazu
			changed()
		end), L["Turns the alert around. A \"missing\" alert shows while the aura is there, with the time it has left. An \"is active\" alert shows while the aura is missing. A \"spell ready\" alert shows while the spell is cooling down, with the time left of the cooldown. What only tells whether the spell is worth casting right now does not apply then: enough mana, the health of the target, the number of enemies, the lead time, the early refresh and the priority among the alerts."]), CHECK).visibleIf = function()
			return ns.INVERTIBLE[selected.def.kind] == true
		end
	left:add(tip(addCheck(rules, L["Show in combat only"], 0, 0,
		function() return cur().combatOnly end,
		function(value)
			cur().combatOnly = value
			changed()
		end), L["Out of combat the alert stays invisible."]), CHECK).hideFor = "stacks"
	left:add(tip(addCheck(rules, L["Show only with enough mana"], 0, 0,
		function() return cur().needUsable end,
		function(value)
			cur().needUsable = value
			changed()
		end), L["Hides the alert while the game reports the spell as not usable, for example because mana is missing."]), CHECK).hideFor = "stacks"
	left:add(tip(addCheck(rules, L["In combat only with aggro"], 0, 0,
		function() return cur().needAggro end,
		function(value)
			cur().needAggro = value
			changed()
		end), L["In combat the alert only appears while an enemy is attacking you. Out of combat the condition does not apply."]), CHECK).hideFor = "stacks"
	left:add(tip(addCheck(rules, L["Not during the cooldown of the spell"], 0, 0,
		function() return cur().needReady end,
		function(value)
			cur().needReady = value
			changed()
			ns.RefreshOptions() -- der Regler "Früher anzeigen" kommt und geht damit
		end, "missing"), L["While the spell is on cooldown the aura cannot be renewed anyway. The alert then waits until shortly before the cooldown ends."]), CHECK)
	left:add(tip(addCheck(rules, L["Check the off hand too"], 0, 0,
		function() return cur().offhand end,
		function(value)
			cur().offhand = value
			changed()
			ns.RefreshOptions() -- der Knopf für die Nebenhand kommt und geht damit
		end, "weapon"), L["Also warns if only the off-hand weapon is missing its enchant."]), CHECK)
	-- Waffen-Alarm: welche Verzauberung jede Hand tragen soll
	for index, field in ipairs({ "mainImbue", "offImbue" }) do
		local button = tip(addButton(rules, "", 300, 0, 0, function()
			local list = { "", unpack(ns.IMBUES) }
			local position = 1
			for at, key in ipairs(list) do
				if key == (cur()[field] or "") then position = at end
			end
			ns.setImbue(selected, field, list[position % #list + 1])
			ns.afterChange(selected)
		end), L["Which enchant this weapon should carry. With \"any enchant\" every temporary enchant counts, also a sharpening stone or an oil."], L["Expected enchant"])
		button.Refresh = function(self)
			self:SetText((index == 1 and L["Main hand: %s"] or L["Off hand: %s"]):format(ns.imbueName(cur()[field])))
		end
		button.visibleIf = function() return selected.def.kind == "weapon" and (index == 1 or cur().offhand == true) end
		button.imbueField = field
		addDropdown(button, function()
			local list = { { "", ns.imbueName("") } }
			for _, key in ipairs(ns.IMBUES) do list[#list + 1] = { key, ns.imbueName(key) } end
			return list
		end, function() return cur()[field] or "" end,
		function(key)
			ns.setImbue(selected, field, key)
			ns.afterChange(selected)
			ns.RefreshOptions()
		end)
		widgets[#widgets + 1] = button
		left:add(button, 28, 0, 4)
	end
	left:add(tip(addCheck(rules, L["Only with a fire totem"], 0, 0,
		function() return cur().needFireTotem end,
		function(value)
			cur().needFireTotem = value
			changed()
		end, "ready"), L["The alert only appears while one of your fire totems stands."]), CHECK)
	left:add(tip(addCheck(rules, L["Without a fire totem show a totem instead"], 0, 0,
		function() return cur().totemHint end,
		function(value)
			cur().totemHint = value
			changed()
		end, "ready"), L["While none of your fire totems stands, the alert shows the picture of a fire totem in place of its own: first place the totem, then cast. Meant for Fire Nova."] .. " " .. ns.Studio.L("Fire Nova can still be on cooldown when the reminder appears.", "Der Totemhinweis erscheint auch während der Abklingzeit von Feuernova.")), CHECK)
	local enemiesCheck = tip(addCheck(rules, "", 0, 0,
		function() return cur().needEnemies end,
		function(value)
			cur().needEnemies = value
			changed()
		end), L["The nameplates of attackable enemies in range are counted, in combat only those that are fighting themselves. Enemy nameplates must be switched on for this."])
	enemiesCheck.isEnemiesCheck = true
	-- auch bei Totem-Alarmen: dort genügt ein Gegner im Umkreis (2.79.6)
	local function countsEnemies() return selected.def.kind == "ready" or selected.def.kind == "totem" end
	enemiesCheck.visibleIf = countsEnemies
	local refreshEnemiesCheck = enemiesCheck.Refresh
	enemiesCheck.Refresh = function(self)
		if selected.def.kind == "totem" then
			self.label:SetText((L["Only with an enemy within %d yd"]):format(cur().enemyRange or 10))
		else
			self.label:SetText((L["Only with %d+ enemies within %d yd"]):format(cur().minEnemies or 3, cur().enemyRange or 10))
		end
		refreshEnemiesCheck(self)
	end
	left:add(enemiesCheck, CHECK)
	-- Anzahl und Umkreis stehen eingerückt in einer Zeile unter dem Häkchen.
	left:add(tip(addSlider(rules, "MinEnemies", L["Enemies at least"], 0, 0, 2, 10, 1,
		function(value) return ("%d"):format(value) end,
		function() return cur().minEnemies or 3 end,
		function(value)
			cur().minEnemies = value
			enemiesCheck:Refresh()
		end, "ready"), L["This many enemies must stand in range for the alert to appear."]), 0, 28, RISE)
	local rangeButton = tip(addButton(rules, "", 130, 0, 0, function()
		local order = { 5, 10, 20 }
		local index = 2
		for position, yards in ipairs(order) do
			if yards == cur().enemyRange then index = position end
		end
		ns.FIELDS.enemyrange(selected, tostring(order[index % #order + 1]))
		ns.RefreshOptions()
		changed()
	end), L["Radius in which enemies are counted: 5, 10 or 20 yards."], L["Counting radius"])
	rangeButton.visibleIf = countsEnemies
	rangeButton.Refresh = function(self) self:SetText((L["Radius: %d yd"]):format(cur().enemyRange or 10)) end
	widgets[#widgets + 1] = rangeButton
	rangeButton.enemyRange = true
	addDropdown(rangeButton, function()
		local list = {}
		for _, yards in ipairs({ 5, 10, 20 }) do list[#list + 1] = { yards, (L["Radius: %d yd"]):format(yards) } end
		return list
	end, function() return cur().enemyRange or 10 end,
	function(yards)
		ns.FIELDS.enemyrange(selected, tostring(yards))
		ns.RefreshOptions()
		changed()
	end)
	left:add(rangeButton, 42, 214, RISE - 2)

	-- Wo der Alarm gilt: überall, in Gruppe oder Schlachtzug, in einer Instanz, allein
	local WHERE_ORDER = { "", "group", "raid", "instance", "solo" }
	local WHERE_NAMES = { [""] = L["everywhere"], group = L["in a group or raid"], raid = L["in a raid"], instance = L["in an instance"], solo = L["alone"] }
	local function setWhere(key)
		cur().where = key
		ns.RefreshOptions()
		changed()
	end
	local whereButton = tip(addButton(rules, "", 330, 0, 0, function()
		local index = 1
		for position, key in ipairs(WHERE_ORDER) do
			if key == (cur().where or "") then index = position end
		end
		setWhere(WHERE_ORDER[index % #WHERE_ORDER + 1])
	end), L["The alert only counts here: in a group or raid, in a raid, inside an instance, or while you are alone."], L["Where"])
	whereButton.Refresh = function(self) self:SetText(L["Where: "] .. WHERE_NAMES[cur().where or ""]) end
	whereButton.whereChoice = true
	widgets[#widgets + 1] = whereButton
	addDropdown(whereButton, choicesOf(WHERE_ORDER, WHERE_NAMES), function() return cur().where or "" end, setWhere)
	left:add(whereButton, 28, 0, 4)

	-- Links Mitte: alles, was vom Ziel abhängt -----------------------------------
	left:section(L["Target"])
	left:add(tip(addCheck(rules, L["Only with an attackable target"], 0, 0,
		function() return cur().needTarget end,
		function(value)
			cur().needTarget = value
			changed()
		end, "ready"), L["Without a living, attackable target the alert stays invisible."]), CHECK)
	left:add(tip(addCheck(rules, L["Only in range"], 0, 0,
		function() return cur().needRange end,
		function(value)
			cur().needRange = value
			changed()
		end, "ready"), L["The alert only appears if the target is close enough for this spell."]), CHECK)
	left:add(tip(addCheck(rules, L["Only with a target in attack range"], 0, 0,
		function() return cur().needReach end,
		function(value)
			cur().needReach = value
			changed()
		end), L["The alert only appears while an attackable target stands within reach of your farthest damage spell, mostly Lightning Bolt. Without a target it stays invisible."]), CHECK)
	left:add(tip(addCheck(rules, L["Only while the target casts"], 0, 0,
		function() return cur().needCasting end,
		function(value)
			cur().needCasting = value
			changed()
		end, "ready"), L["The alert only appears while the target casts or channels something that can be interrupted."]), CHECK)
	left:add(tip(addCheck(rules, L["Only against players (PvP)"], 0, 0,
		function() return cur().needPlayer end,
		function(value)
			cur().needPlayer = value
			if value then cur().noPlayer = false end -- beides zugleich ginge nie auf
			ns.RefreshOptions()
			changed()
		end), L["The alert only appears while your target is a player. Against ordinary enemies it stays invisible."]), CHECK).visibleIf = function()
			return selected.def.kind ~= "stacks" -- bei jedem Alarm, den das Addon selbst schaltet
		end
	left:add(tip(addCheck(rules, L["Not against players (PvP)"], 0, 0,
		function() return cur().noPlayer end,
		function(value)
			cur().noPlayer = value
			if value then cur().needPlayer = false end
			ns.RefreshOptions()
			changed()
		end), L["While your target is a player, the alert stays invisible. Against ordinary enemies it appears as usual."]), CHECK).visibleIf = function()
			return selected.def.kind ~= "stacks" -- bei jedem Alarm, den das Addon selbst schaltet
		end
	left:add(tip(addCheck(rules, L["Only against bosses"], 0, 0,
		function() return cur().needBoss == true end,
		function(value)
			cur().needBoss = value
			changed()
		end), L["The alert only counts while your target is a boss: what the game ranks as one or what shows a skull as its level."]), CHECK)
	left:add(tip(addCheck(rules, L["Always against bosses"], 0, 0,
		function() return cur().bossAlways end,
		function(value)
			cur().bossAlways = value
			changed()
		end), L["While your target is a boss, the health threshold does not apply: the alert appears however little health the boss has left. A boss is what the game ranks as one or what shows a skull as its level."]), CHECK).visibleIf = function()
			return selected.def.unit == "target" and selected.def.kind ~= "stacks"
		end
	-- Angriffsreichweite: bei jedem Alarm, auch bei Stapel-Alarmen
	local reachCheck = addCheck(rules, L["Fainter while no target is in attack range"], 0, 0,
		function() return cur().reachDim end,
		function(value)
			cur().reachDim = value
			ns.RefreshOptions() -- kein Neuaufbau nötig: die Deckkraft wird laufend nachgestellt
		end)
	local rangeTip = L["The farther away your target is, the fainter the graphic. It has full strength while the target is within reach of the spell of this alert. Beyond that it gets fainter in steps: melee, 20 yards, the reach of your damage spell with the longest range, usually Lightning Bolt. Farther away than that, or without a target, it is invisible. When it fades out after combat or without a target, it keeps the strength it had last. /sha reach on switches this on for all alerts at once."]
	left:add(tip(reachCheck, rangeTip), CHECK).visibleIf = function()
		reachCheck.tipBody = selected.key == "maelstrom" and ns.Studio.L(
			"Without an enemy in range, Maelstrom Weapon stays at half opacity in combat and hides outside combat.",
			"Ohne Gegner in Reichweite bleibt Mahlstrom im Kampf halb sichtbar. Außerhalb des Kampfes verschwindet die Anzeige.") or rangeTip
		return true
	end

	-- Rechts: Zeitpunkt, Schwellen und Vorrang -----------------------------------
	right:section(ns.Studio.L("Timing and thresholds","Zeitpunkt und Schwellenwerte"))
	local paired = {} -- Regler, die zu zweit in einer Zeile stehen ("ab" links, "bis" rechts)
	paired.Lead = tip(addSlider(rules, "Lead", L["Show earlier"], 0, 0, 0, 3, 0.1,
		function(value) return value == 0 and L["(off)"] or (("%.1f s"):format(value):gsub("%.", L["."])) end,
		function() return math.floor((cur().lead or 0) * 10 + 0.5) / 10 end,
		function(value) cur().lead = math.floor(value * 10 + 0.5) / 10 end),
		L["The alert already appears this many seconds before the cooldown ends."])
	paired.Lead.visibleIf = function()
			local kind = selected.def.kind
			return kind == "ready" or (kind == "missing" and cur().needReady == true)
	end
	paired.ShowFor = tip(addSlider(rules, "ShowFor", L["Show for at most"], 0, 0, 0, 30, 0.5,
		function(value) return value == 0 and L["(off)"] or (("%.1f s"):format(value):gsub("%.", L["."])) end,
		function() return cur().showFor or 0 end,
		function(value)
			cur().showFor = value
			selected.shownAt = nil
		end),
		L["The graphic disappears after this many seconds, even while its reason still holds. It comes back the next time the alert triggers, for example when the cooldown has run out again. 0 leaves it up as long as its conditions hold."])
	paired.ShowFor.visibleIf = function()
			return ns.SHOW_FOR_KINDS[selected.def.kind] == true
	end
	right:row({ paired.Lead, paired.ShowFor }, SLIDER, { 4, 190 }, RISE)
	right:add(tip(addSlider(rules, "MinHealth", L["Target has at least"], 0, 0, 0, 90, 5,
		function(value) return value == 0 and L["(off)"] or (L["%d %% health"]):format(value) end,
		function() return cur().minHealth end,
		function(value) cur().minHealth = value end),
		L["Below this health threshold of the target the alert stays invisible, because the spell is no longer worth it then."]), SLIDER, 4, RISE).visibleIf = function()
			return selected.def.unit == "target" and selected.def.kind ~= "stacks"
		end
	paired.MinMana = tip(addSlider(rules, "MinMana", L["Own mana at least"], 0, 0, 0, 95, 5,
		function(value) return value == 0 and L["(off)"] or ("%d %%"):format(value) end,
		function() return cur().minMana or 0 end,
		function(value)
			local was = (cur().minMana or 0) > 0
			cur().minMana = value
			if was ~= (value > 0) then ns.RefreshOptions() end -- "gilt nicht ab" kommt und geht mit der Schwelle
		end),
		L["The alert only appears while your own mana is at or above this share, so it does not ask for a spell you cannot afford. 0 switches the condition off."])
	paired.MinMana.visibleIf = function()
			local kind = selected.def.kind
			return selected.def.unit == "player" and (kind == "ready" or kind == "missing")
	end
	paired.MaxMana = tip(addSlider(rules, "MaxMana", L["Own mana at most"], 0, 0, 0, 95, 5,
		function(value) return value == 0 and L["(off)"] or ("%d %%"):format(value) end,
		function() return cur().maxMana or 0 end,
		function(value) cur().maxMana = value end),
		L["The alert only appears while your own mana is at or below this share. 0 switches the condition off."])
	paired.MaxMana.visibleIf = function()
			local kind = selected.def.kind
			return selected.def.unit == "player" and (kind == "ready" or kind == "missing")
	end
	right:row({ paired.MinMana, paired.MaxMana }, SLIDER, { 4, 190 }, RISE)
	paired.ManaEnemies = tip(addSlider(rules, "ManaEnemies", L["No mana minimum from"], 0, 0, 0, 10, 1,
		function(value) return value == 0 and L["(off)"] or (L["%d enemies"]):format(value) end,
		function() return cur().manaEnemies or 0 end,
		function(value) cur().manaEnemies = value end),
		L["From this many enemies in range, \"Own mana at least\" no longer applies: against a group the spell is worth its mana sooner. 0 keeps the mana minimum against any number of enemies. The range is the one of the enemy count on this tab. Enemy nameplates must be switched on for this."])
	paired.ManaEnemies.visibleIf = function()
			return selected.def.unit == "player" and selected.def.kind == "ready" and (cur().minMana or 0) > 0
	end
	right:add(paired.ManaEnemies, SLIDER, 4, RISE)
	paired.BossEnemies = tip(addSlider(rules, "BossEnemies", L["Against a boss only from"], 0, 0, 0, 10, 1,
		function(value) return value == 0 and L["(off)"] or (L["%d enemies"]):format(value) end,
		function() return cur().bossEnemies or 0 end,
		function(value)
			cur().bossEnemies = value
			changed()
		end),
		L["While your target is a boss, the alert only shows with at least this many enemies in range, the boss included: for a spell that is not worth its mana on a boss alone. 0 switches the condition off. The range is the one set for the enemy count. Enemy nameplates must be switched on for this."])
	paired.BossEnemies.visibleIf = function() return selected.def.kind == "ready" end
	paired.FrontEnemies = tip(addSlider(rules, "FrontEnemies", L["No standing back from"], 0, 0, 0, 10, 1,
		function(value) return value == 0 and L["(off)"] or (L["%d enemies"]):format(value) end,
		function() return cur().frontEnemies or 0 end,
		function(value)
			cur().frontEnemies = value
			changed()
		end),
		L["From this many enemies in range the alert no longer stands back behind the alerts of its priority: for a spell that moves to the front against a group, like Fire Nova. 0 switches this off. The range is the one set for the enemy count. Enemy nameplates must be switched on for this."])
	paired.FrontEnemies.visibleIf = function() return selected.def.kind == "ready" end
	right:row({ paired.BossEnemies, paired.FrontEnemies }, SLIDER, { 4, 190 }, RISE)
	-- Nur beim Schamanen: als Elementar erst ab so vielen Gegnern; daneben, bei Fehlt-Alarmen auf das Ziel, die Zahl der Ziele
	paired.EleEnemies = tip(addSlider(rules, "EleEnemies", L["As Elemental only from"], 0, 0, 0, 10, 1,
		function(value) return value == 0 and L["(off)"] or (L["%d enemies"]):format(value) end,
		function() return cur().eleEnemies or 0 end,
		function(value)
			cur().eleEnemies = value
			changed()
		end),
		L["As an Elemental shaman the alert only shows with at least this many enemies in range: in the list of the sim Elemental casts Fire Nova against several enemies only. 0 switches the condition off. The range is the one set for the enemy count. Enemy nameplates must be switched on for this."])
	paired.EleEnemies.visibleIf = function() return selected.def.kind == "ready" and selected.def.class == "SHAMAN" end
	paired.MaxTargets = tip(addSlider(rules, "MaxTargets", L["On at most"], 0, 0, 0, 10, 1,
		function(value) return value == 0 and L["(no limit)"] or (L["%d targets"]):format(value) end,
		function() return cur().maxTargets or 0 end,
		function(value)
			cur().maxTargets = value
			changed()
		end),
		L["Your debuff is kept on at most this many enemies at a time: while that many other enemies carry it, the alert stays silent, and so does the hint to switch the target. The addon goes by its own clock of your casts and by the enemy nameplates. 0 means no limit."])
	paired.MaxTargets.visibleIf = function() return selected.def.kind == "missing" and selected.def.unit == "target" end
	right:row({ paired.EleEnemies, paired.MaxTargets }, SLIDER, { 4, 190 }, RISE)
	-- 2.79.8: Pause nach einem anderen Zauber (Kettenblitz während der Blitzbeherrschung): wie lange, und ab wie vielen Gegnern nicht
	paired.PauseSeconds = tip(addSlider(rules, "PauseSeconds", L["Pause for"], 0, 0, 0, 30, 1,
		function(value) return value == 0 and L["(off)"] or ("%d s"):format(value) end,
		function() return cur().pauseSeconds or 0 end,
		function(value)
			cur().pauseSeconds = value
			changed()
		end),
		L["For this many seconds after you used Lightning Mastery the alert stays silent: in the list of the sim the Elemental shaman does not cast Chain Lightning against a single enemy while it runs. Lightning Mastery lasts 15 seconds. 0 switches the pause off. The addon goes by its own clock of your casts."])
	paired.PauseEnemies = tip(addSlider(rules, "PauseEnemies", L["No pause from"], 0, 0, 0, 10, 1,
		function(value) return value == 0 and L["(always pause)"] or (L["%d enemies"]):format(value) end,
		function() return cur().pauseEnemies or 0 end,
		function(value)
			cur().pauseEnemies = value
			changed()
		end),
		L["From this many enemies in range the pause does not apply: in the list of the sim the Elemental shaman casts Chain Lightning against several enemies even during Lightning Mastery. 0 means the pause always applies. The range is the one set for the enemy count. Enemy nameplates must be switched on for this."])
	paired.PauseSeconds.visibleIf = function() return selected.def.kind == "ready" and (cur().pauseAfter or "") ~= "" end
	paired.PauseEnemies.visibleIf = paired.PauseSeconds.visibleIf
	right:row({ paired.PauseSeconds, paired.PauseEnemies }, SLIDER - 6, { 4, 190 }, RISE) -- etwas enger, damit der Reiter beim Kettenblitz nicht überläuft
	paired.MinOwnHealth = tip(addSlider(rules, "MinOwnHealth", L["Own health at least"], 0, 0, 0, 95, 5,
		function(value) return value == 0 and L["(off)"] or ("%d %%"):format(value) end,
		function() return cur().minOwnHealth or 0 end,
		function(value) cur().minOwnHealth = value end),
		L["The alert only appears while your own health is at or above this share, for example a spell that costs health only above 50 %. 0 switches the condition off."])
	paired.MinOwnHealth.visibleIf = function()
			local kind = selected.def.kind
			return kind == "ready" or kind == "missing"
	end
	paired.MaxOwnHealth = tip(addSlider(rules, "MaxOwnHealth", L["Own health at most"], 0, 0, 0, 95, 5,
		function(value) return value == 0 and L["(off)"] or ("%d %%"):format(value) end,
		function() return cur().maxOwnHealth or 0 end,
		function(value) cur().maxOwnHealth = value end),
		L["The alert only appears while your own health is at or below this share, for example an emergency spell below 35 %. 0 switches the condition off."])
	paired.MaxOwnHealth.visibleIf = function()
			local kind = selected.def.kind
			return kind == "ready" or kind == "missing"
	end
	right:row({ paired.MinOwnHealth, paired.MaxOwnHealth }, SLIDER, { 4, 190 }, RISE)
	right:add(tip(addSlider(rules, "Refresh", L["Early refresh"], 0, 0, 0, 5, 0.5,
		function(value) return value == 0 and L["(off)"] or ((L["from %.1f s remaining"]):format(value):gsub("%.", L["."])) end,
		function() return cur().refresh or 0 end,
		function(value)
			cur().refresh = math.floor(value * 10 + 0.5) / 10
			ns.RefreshOptions() -- der Regler für die Laufzeit erscheint nur, wenn das hier an ist
		end),
		L["The alert already appears when the aura only has this many seconds left. That way it can be renewed before it runs out. The addon keeps its own time for this from the moment you cast the spell."]), SLIDER, 4, RISE).visibleIf = function()
			return selected.def.kind == "missing"
		end
	right:add(tip(addSlider(rules, "AuraDuration", L["Aura duration"], 0, 0, 1, 60, 1,
		function(value) return value <= 0 and L["unknown"] or (("%.1f s"):format(value):gsub("%.", L["."])) end,
		function() return cur().auraDuration or 0 end,
		function(value) cur().auraDuration = value end),
		L["This is how long the aura lasts after casting. The addon's own clock for the early refresh measures against it. Out of combat the addon learns the value itself as soon as it sees the aura."]), SLIDER, 4, RISE).visibleIf = function()
			return selected.def.kind == "missing" and (cur().refresh or 0) > 0
		end
	-- Vorrang: hinter welchem Alarm dieser zurücksteht
	function rota.ruleLabel(field, key, title)
		if key ~= "" and ns.rotationConflict(selected, field, key) then return "|cffffa237!|r " .. title end
		return title
	end
	local function yieldChoices()
		local list = { "" }
		for _, alert in ipairs(ns.sortedAlerts()) do
			if alert ~= selected and (alert.def.kind == "missing" or ns.PLAIN_KINDS[alert.def.kind]) then list[#list + 1] = alert.key end
		end
		return list
	end
	local yieldButton = tip(addButton(rota.tab, "", 340, 0, 0, function()
		local list = yieldChoices()
		local index = 1
		for position, key in ipairs(list) do
			if key == cur().yieldTo then index = position end
		end
		ns.FIELDS.yieldto(selected, list[index % #list + 1])
		ns.afterChange(selected)
	end), L["While the chosen other alert wants to show something, this one stays invisible."], L["Priority"])
	yieldButton.Refresh = function(self)
		local partner = ns.alerts[cur().yieldTo or ""]
		local key = cur().yieldTo or ""
		local warning = key ~= "" and ns.rotationConflict(selected, "yieldTo", key)
		self.tipBody = L["While the chosen other alert wants to show something, this one stays invisible."]
			.. (warning and ("\n\n|cffffa237" .. warning .. "|r") or "")
		self:SetText(rota.ruleLabel("yieldTo", key, L["Stands behind: "] .. (partner and partner.def.title or (key ~= "" and key or L["(none)"]))))
	end
	yieldButton.kind = "ready"
	widgets[#widgets + 1] = yieldButton
	yieldButton.yieldTo = true
	addDropdown(yieldButton, function()
		local list = {}
		for _, key in ipairs(yieldChoices()) do
			local partner = ns.alerts[key]
			list[#list + 1] = { key, rota.ruleLabel("yieldTo", key, partner and partner.def.title or L["(none)"]) }
		end
		return list
	end, function() return cur().yieldTo or "" end,
	function(key)
		ns.FIELDS.yieldto(selected, key)
		ns.afterChange(selected)
		ns.RefreshOptions()
	end)
	rota.left:add(yieldButton, 28, 0, 4)
	rota.left:add(tip(addCheck(rota.tab, L["Priority while the target casts"], 0, 0,
		function() return cur().castFirst end,
		function(value)
			cur().castFirst = value
			changed()
		end, "ready"), L["While your target casts something that can be interrupted and this spell is ready, this alert is shown, and the alerts it otherwise stands behind stay hidden."]), CHECK)
	local function keyList(field)
		local keys = {}
		for key in tostring(cur()[field] or ""):gmatch("[^,%s]+") do keys[#keys + 1] = key end
		return keys
	end
	local function addAlertPicker(field, label, body, allowed)
		local function choose(value, preset)
			cur()[field] = ns.referenceList(value)
			if field == "behind" and selected.def.behindHistory then
				cur().manualBehind = not preset and value ~= ""
			end
			ns.RefreshOptions()
			changed()
		end
		local function toggle(wanted)
			local keys, found = {}, false
			for _, key in ipairs(keyList(field)) do
				if key == wanted then found = true else keys[#keys + 1] = key end
			end
			if not found then keys[#keys + 1] = wanted end
			choose(table.concat(keys, ","))
		end
		local button = tip(addButton(rota.tab, "", 350, 0, 0, function(self)
			pcall(skin.contextMenu, self, function(_, root)
				if root.SetScrollMode then root:SetScrollMode(360) end
				root:CreateRadio(L["(nothing chosen)"], function() return #keyList(field) == 0 end, function() choose("") end)
				local preset = selected.def.defaults[field] or ""
				if preset ~= "" then
					root:CreateRadio(L["Preset"], function()
						return cur()[field] == preset and not (field == "behind" and cur().manualBehind)
					end, function() choose(preset, true) end)
				end
				local listed = {}
				for _, alert in ipairs(ns.sortedAlerts()) do
					if alert ~= selected and allowed(alert) then
						listed[alert.key] = true
						root:CreateRadio(rota.ruleLabel(field, alert.key, alert.def.title), function()
							for _, key in ipairs(keyList(field)) do
								if key == alert.key then return true end
							end
							return false
						end, function() toggle(alert.key) end)
					end
				end
				-- Verwaiste Verweise aus älteren Profilen einzeln abwählbar halten.
				for _, key in ipairs(keyList(field)) do
					if not listed[key] then
						listed[key] = true
						root:CreateRadio("|cffffa237!|r " .. (ns.alertSpellName(key) or key), function() return true end, function() toggle(key) end)
					end
				end
			end)
		end), body, label)
		button.Refresh = function(self)
			local names, warnings = {}, {}
			for _, key in ipairs(keyList(field)) do
				names[#names + 1] = ns.alertSpellName(key) or key
				local warning = ns.rotationConflict(selected, field, key)
				if warning then warnings[#warnings + 1] = warning end
			end
			local text = #names == 0 and L["(nothing chosen)"] or table.concat(names, ", ")
			self.tipBody = body .. (#names > 0 and ("\n\n" .. table.concat(names, "\n")) or "")
			if #text > 30 then text = (L["%d alerts"]):format(#names) end
			if #warnings > 0 then
				self.tipBody = self.tipBody .. "\n\n|cffffa237" .. table.concat(warnings, "\n") .. "|r"
			end
			self:SetText((#warnings > 0 and "|cffffa237!|r " or "") .. label .. ": " .. text)
		end
		button.alertPicker = field
		button.Toggle = function(_, key) toggle(key) end
		widgets[#widgets + 1] = button
		return button
	end
	local function ordered() return ns.canLead(selected) end
	local function readyOnly() return selected.def.kind == "ready" end
	-- Rangfolge: hinter diesen Alarmen tritt der Alarm zurück
	local behindPicker = addAlertPicker("behind", L["Steps back behind"],
		L["While one of the chosen alerts shows something, this one steps back: it fades or disappears, see the slider below. That gives a priority, for example Stormstrike before Earth Shock. Only alerts the addon switches itself can be chosen."], ns.canLead)
	behindPicker.visibleIf = ordered
	rota.left:add(behindPicker, 28, 0, 4)
	-- wie deutlich ein zurückstehender Alarm noch zu sehen ist: ein Wert für alle Alarme
	local behindSlider = tip(addSlider(rota.tab, "BehindAlpha", L["Opacity while it steps back"], 0, 0, 0, 80, 5,
		function(value) return value == 0 and L["(invisible)"] or ("%d %%"):format(value) end,
		function() return math.floor((ns.db.behindAlpha or 0) * 100 + 0.5) end,
		function(value) ns.setBehindAlpha(value / 100) end),
		L["While an alert further up in the order shows something, this one is not hidden but shown this faintly, so you already see which spell comes next. 0 hides it completely. The value applies to all alerts."])
	behindSlider.visibleIf = function() return ordered() and #keyList("behind") > 0 end
	rota.left:add(behindSlider, SLIDER, 4, RISE)
	rota.left:section(ns.Studio.L("Rotation preview for all alerts","Rotationsvorschau für alle Alarme"))
	do
		local help = L["In combat with a hostile target, show up to three current choices in priority order. Gold marks the first. Rechecks after each action. Hidden procs and future resources cannot be predicted."]
		-- Globale Regler: keinen Neuaufbau des gewählten Alarms auslösen.
		local previous = sink.changed
		sink.changed = function()
			if InCombatLockdown() or ns.db.rotationCount == 0 then ns.updateConditions()
			else ns.testRotation() end
		end
		local count = tip(addSlider(rota.tab, "RotationCount", L["Rotation preview"], 0, 0, 0, 3, 1,
			function(n) return n == 0 and L["Off"] or tostring(n) end,
			function() return ns.db.rotationCount end,
			function(n) ns.db.rotationCount = n; if n == 0 then ns.state.rotationTest = nil end end), help)
		local size = tip(addSlider(rota.tab, "RotationScale", L["Size"], 0, 0, 50, 200, 5,
			function(n) return n .. " %" end, function() return ns.db.rotationScale end,
			function(n) ns.db.rotationScale = n end), help)
		local x = tip(addSlider(rota.tab, "RotationX", L["Left and right"], 0, 0, -600, 600, 5,
			tostring, function() return ns.db.rotationX end,
			function(n) ns.db.rotationX = n end), help)
		local y = tip(addSlider(rota.tab, "RotationY", L["Preview height"], 0, 0, -450, 450, 5,
			tostring, function() return ns.db.rotationY end,
			function(n) ns.db.rotationY = n end), help)
		sink.changed = previous
		rota.left:row({ count, size }, SLIDER, { 4, 190 }, RISE)
		rota.left:row({ x, y }, SLIDER, { 4, 190 }, RISE)
		local test = tip(addButton(rota.tab, L["Test rotation"], 170, 0, 0, ns.testRotation),
			L["Test for five seconds outside combat. Your class uses enabled, learned spells for your specialization."])
		local reset = tip(addButton(rota.tab, L["Reset layout"], 170, 0, 0, function()
			ns.loadRotation({ rotationCount = ns.db.rotationCount })
			ns.RefreshOptions()
			if InCombatLockdown() then ns.updateConditions() else ns.testRotation() end
		end), L["Restore the size and position of the rotation preview."])
		test.rotationTest, reset.rotationReset = true, true
		widgets[#widgets + 1] = test
		widgets[#widgets + 1] = reset
		rota.left:row({ test, reset }, 28, { 4, 190 }, 0)
	end
	-- Bedingungen an die Zauber anderer Alarme
	local coolingPicker = addAlertPicker("whileCooling", L["Only while not ready"],
		L["The alert only shows while none of the chosen spells is ready and usable: first those, then this one. The hunter's melee weave uses it: walk in only once Aimed Shot and Arcane Shot are on cooldown."], function(alert) return alert.def.kind == "ready" end)
	coolingPicker.visibleIf = readyOnly
	rota.right:add(coolingPicker, 28, 0, 4)
	local readyPicker = addAlertPicker("whileReady", L["Only while ready"],
		L["The alert only shows while all chosen spells are ready: for a spell you only use together with another, like Divine Favor right before Holy Shock."], function(alert) return alert.def.kind == "ready" end)
	readyPicker.visibleIf = readyOnly
	rota.right:add(readyPicker, 28, 0, 4)
	-- Rechts unten: nur zeigen, solange einer der angehakten Talentbäume die meisten Punkte hat
	right:section(L["Specialization"])
	for index, key in ipairs(ns.SPECS) do
		local check = tip(addCheck(rules, ns.SPEC_NAMES[key], 0, 0,
			function() return ns.specWanted(selected, key) end,
			function(value)
				if not ns.setSpecWanted(selected, key, value) then ns.msg(L["At least one specialization must stay checked."]) end
				ns.RefreshOptions() -- kein Neuaufbau nötig: die Bedingung wird laufend geprüft
			end), L["The alert only appears while one of the checked talent trees holds most of your talent points. All three checked: always. /sha spec shows what the addon reads."])
		check.hideFor = "stacks"
		check.specKey = key
		right:add(check, index == #ns.SPECS and CHECK or 0, (index - 1) * 118) -- alle drei in einer Zeile
	end
	-- Welche Spezialisierung gilt: aus den Talenten gelesen (der Baum mit den meisten
	-- Punkten) oder von Hand festgelegt. Das gilt für alle Alarme und Vorräte.
	local function specChoices()
		local list = { { "", L["automatic"] } }
		for _, key in ipairs(ns.SPECS or {}) do list[#list + 1] = { key, (ns.SPEC_NAMES[key] or key) } end
		return list
	end
	local function setSpec(key) ns.setSpecOverride(key ~= "" and key or nil) end
	local specButton = tip(addButton(rules, "", 330, 0, 0, function()
		local list, index = specChoices(), 1
		for position, choice in ipairs(list) do
			if choice[1] == (ns.specOverride() or "") then index = position end
		end
		setSpec(list[index % #list + 1][1])
	end), L["The addon takes the talent tree that holds most of your points as your specialization. With a mixed build, set it yourself here. This applies to all alerts and supplies."], L["Your specialization"])
	specButton.Refresh = function(self)
		local forced = ns.specOverride()
		local read = ns.currentSpec()
		self:SetText(L["Your specialization: "] .. (forced and ns.SPEC_NAMES[forced] or L["automatic (%s)"]:format(read and ns.SPEC_NAMES[read] or L["unknown"])))
	end
	specButton.visibleIf = function() return true end
	specButton.specChoice = true
	widgets[#widgets + 1] = specButton
	addDropdown(specButton, specChoices, function() return ns.specOverride() or "" end, setSpec)
	right:add(specButton, 28, 0, 4)


	-- Reiter "Sound" ------------------------------------------------------------
	local sound = tabFrames.sound
	addHeader(sound, L["Sound"], 0, 0, CONTENT_W)
	for index = 1, 3 do
		local check = addCheck(sound, "", (index - 1) * 170, -24,
			function() return cur().sound == ns.soundModes(selected)[index] end,
			function()
				ns.setSoundMode(selected, ns.soundModes(selected)[index])
				if ns.state.pendingSounds then ns.msg(L["You are in combat, the sound mode takes effect after combat."]) end
				ns.RefreshOptions()
			end)
		check:SetSize(22, 22)
		check.soundMode = index
		local refreshChecked = check.Refresh
		check.Refresh = function(self)
			local mode = ns.soundModes(selected)[index]
			self:SetShown(mode ~= nil)
			self.label:SetShown(mode ~= nil)
			local texts = selected.def.kind == "ready" and SOUND_MODE_TEXT_READY or SOUND_MODE_TEXT
			self.label:SetText(mode and texts[mode] or "")
			refreshChecked(self)
		end
	end

	addButton(sound, "<", 24, 0, -58, function() stepSound(-1) end).soundStep = -1
	local soundButton = addButton(sound, "", 240, 28, -58, function(self) openSoundMenu(self) end)
	skin.asDropdown(soundButton)
	soundButton.Refresh = function(self)
		if not page:IsShown() or activeTab ~= "sound" then return end
		local list = soundChoices()
		local index = currentSoundIndex(list)
		self.listed = index ~= nil
		self:SetText(index and list[index].name or tostring(cur().soundFile))
	end
	widgets[#widgets + 1] = soundButton
	addButton(sound, ">", 24, 272, -58, function() stepSound(1) end).soundStep = 1
	addButton(sound, L["Listen"], 90, 304, -58, function() ns.playSample(cur().soundFile) end)
	if StopSound then addButton(sound, L["Stop"], 90, 400, -58, ns.stopSample) end

	local hint = addText(sound, "", skin.font("GameFontDisableSmall"), 0, -92, 640)
	hint:SetJustifyV("TOP")
	hint.Refresh = function(self) self:SetText(SOUND_HINT[selected.def.kind]) end
	widgets[#widgets + 1] = hint

	-- Eigener Klang: ein Dateipfad oder eine Datei-ID, wie beim eigenen Bild
	addText(sound, L["Custom sound (path or file ID, Enter applies):"], nil, 0, -138)
	local soundBox = tip(addEditBox(sound, 320, 0, -154, function(_, text)
		if text == "" then return end
		selectSound(tonumber(text) or text)
	end), L["Type the path of your own sound file, for example Interface\\AddOns\\MySounds\\ding.ogg, or a file ID of the game. Put the file (OGG or MP3) into a folder of its own inside Interface\\AddOns, not into the folder of this addon, and restart the game once. The sound plays right away: if you hear nothing, the game did not find the file."], L["Custom sound"])
	soundBox.soundPath = true
	view.bindEdit(soundBox, function(s)
		return not soundButton.listed and s.soundFile
	end)
	widgets[#widgets + 1] = soundBox

	-- Reiter "Zauber & Aura" ----------------------------------------------------
	local aura = tabFrames.aura
	local auraSection = {}
	local function inAuraSection(region)
		auraSection[#auraSection + 1] = region
		return region
	end
	addHeader(aura, L["Spell or aura"], 0, 0, CONTENT_W)
	inAuraSection(addText(aura, L["Name:"], nil, 0, -30))
	local nameBox = addEditBox(aura, 200, 42, -26, function(_, text)
		if text == "" then return end
		cur().auraName = text
		ns.state.lastScan = 0
		ns.onAuraChanged()
		ns.msg(L["Aura name: %s. The ID is learned as soon as the aura is readable out of combat."], text)
	end)
	nameBox.field = "auraName"
	view.bindEdit(nameBox, function(s) return s.auraName end)
	widgets[#widgets + 1] = nameBox

	inAuraSection(addText(aura, "ID:", nil, 266, -30))
	local function addID(box)
		local text = (box:GetText() or ""):match("^%s*(.-)%s*$")
		if text == "" then return end
		if ns.commands.id(selected.key .. " " .. text) then box:SetText("") end
	end
	local idBox = tip(addEditBox(aura, 254, 286, -26, function(self) addID(self) end),
		L["Enter one or more spell IDs separated by commas or spaces."], L["Spell IDs: "])
	idBox.field = "id"
	inAuraSection(addButton(aura, "+", 24, 554, -25, function() addID(idBox) end))
	inAuraSection(tip(addButton(aura, L["List auras"], 130, CONTENT_W - 130, -25, function() ns.commands.scan() end),
		L["Writes your buffs and your debuffs on the target with their IDs into the chat. This only works out of combat."]))

	-- Die IDs als kleine Knöpfe: ein Klick entfernt eine, ohne den Alarm zurückzusetzen.
	local ids = addText(aura, "", skin.font("GameFontDisableSmall"), 0, -60, 620)
	local CHIP_W, CHIP_X, CHIPS_PER_ROW, CHIP_ROWS = 72, 96, 7, 2
	local chips = {}
	ids.page = 1
	ids.previous = addButton(aura, "<", 26, 610, -64, function()
		ids.page = ids.page - 1
		ids:Refresh()
	end)
	ids.next = addButton(aura, ">", 26, 710, -64, function()
		ids.page = ids.page + 1
		ids:Refresh()
	end)
	ids.counter = addText(aura, "", nil, 646, -69, 60)
	ids.next.idNext, ids.previous.idPrevious = true, true
	local function spellName(id)
		local lookup = (C_Spell and C_Spell.GetSpellName) or GetSpellInfo
		if not lookup then return nil end
		local ok, name = pcall(lookup, id)
		return ok and type(name) == "string" and name or nil
	end
	for index = 1, CHIPS_PER_ROW * CHIP_ROWS do
		local column, row = (index - 1) % CHIPS_PER_ROW, math.floor((index - 1) / CHIPS_PER_ROW)
		local chip = addButton(aura, "", CHIP_W - 4, CHIP_X + column * CHIP_W, -54 - row * 24, function(self)
			if not self.spellID then return end
			ns.commands.id(selected.key .. " -" .. self.spellID)
			ns.RefreshOptions()
		end)
		chip:SetScript("OnEnter", function(self)
			if not (GameTooltip and self.spellID) then return end
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(spellName(self.spellID) or tostring(self.spellID), 1, 0.82, 0)
			GameTooltip:AddLine(L["Click to remove this ID. It is not learned again by itself; enter it above to add it back."], 1, 1, 1, true)
			GameTooltip:Show()
		end)
		chip:SetScript("OnLeave", hideTooltip)
		chip.spellChip = index
		chips[index] = chip -- sichtbar macht sie ids.Refresh, nicht der Abschnitt
	end
	ids.Refresh = function(self)
		if self.owner ~= selected then
			self.owner, self.page = selected, 1
			idBox:SetText("")
			idBox:ClearFocus()
		end
		local list = ns.sortedSpellIDs(selected)
		local pages = math.max(1, math.ceil(#list / #chips))
		self.page = math.min(math.max(1, self.page), pages)
		self.previous:SetShown(pages > 1)
		self.next:SetShown(pages > 1)
		self.counter:SetShown(pages > 1)
		self.previous:SetEnabled(self.page > 1)
		self.next:SetEnabled(self.page < pages)
		self.counter:SetText(self.page .. " / " .. pages)
		if selected.def.kind == "ready" and #list == 0 then
			self:SetText(L["Enter the name of the spell above. It must be in your spellbook."])
		elseif #list == 0 then
			self:SetText(L["No aura ID known yet. The alert only appears once you have had the aura out of combat or enter an ID."])
		else
			self:SetText(selected.def.kind == "ready" and L["Spell IDs: "] or L["Tracked IDs: "])
		end
		for index, chip in ipairs(chips) do
			local id = list[(self.page - 1) * #chips + index]
			chip.spellID = id
			chip:SetText(id and (id .. " x") or "")
			chip:SetShown(id ~= nil)
		end
	end
	widgets[#widgets + 1] = ids
	inAuraSection(nameBox)
	inAuraSection(idBox)
	inAuraSection(ids)
	local auraNote = addText(aura, L["This alert checks the weapons directly and needs no aura."], skin.font("GameFontDisableSmall"), 0, -30, 620)

	-- Nur bei eigenen Alarmen: Titel, Art, Einheit und Aura-Typ
	local customHeader = addHeader(aura, L["Custom alert"], 0, -116, CONTENT_W)
	local titleLabel = addText(aura, L["Title:"], nil, 0, -146)
	local titleBox = addEditBox(aura, 240, 42, -142, function(_, text)
		if text == "" then return end
		ns.FIELDS.title(selected, text)
		ns.afterChange(selected)
	end)
	titleBox.field = "title"
	view.bindEdit(titleBox, function() return selected.def.title end)
	widgets[#widgets + 1] = titleBox
	local function nextOf(list, current)
		for index, value in ipairs(list) do
			if value == current then return list[index % #list + 1] end
		end
		return list[1]
	end
	-- choices() nennt alle Möglichkeiten für die Liste am Pfeil, current() die
	-- gewählte, choose(key) stellt sie ein.
	local function customButton(x, width, describe, advance, choices, current, choose)
		local button = addButton(aura, "", width, x, -174, function()
			advance()
			ns.afterChange(selected)
		end)
		button.Refresh = function(self)
			if selected.def.custom then self:SetText(describe()) end
		end
		widgets[#widgets + 1] = button
		button.customChoice = true
		addDropdown(button, choices, current, function(key)
			choose(key)
			ns.afterChange(selected)
		end)
		return button
	end
	local AURA_TYPES = { "buff", "debuff", "mine" }
	local AURA_TYPE_NAMES = { buff = L["Buff"], debuff = L["Debuff"], mine = L["Own debuff"] }
	local function auraType()
		local spec = selected.def.spec
		return not spec.harmful and "buff" or (spec.mine and "mine" or "debuff")
	end

	view.newSpell = tip(addButton(page, L["New from spell"], 202, 216, -PAGE_H + 30, function() view.openQuick() end),
		L["Drag a spell here or enter its name or ID."])
	view.newSpell:SetScript("OnReceiveDrag", view.receiveSpell)
	if ns.Studio then
		view.newSpell:SetWidth(202)
		local tr=ns.Studio.L
		view.normal=addButton(page,"Normal",108,510,-8,function() end)
		markChosen(view.normal,true)
		view.studio=tip(addButton(page,tr("Advanced","Erweitert"),116,624,-8,function()
			if not selected then return end
			local i=ns.Studio.Linked(selected,"SHAMAN")
			if i then ns.Studio.Open(nil,i);return end
			ns.Studio.Open(ns.Studio.Extend(selected,"SHAMAN"))
		end),tr("Edit advanced rules. The original remains available after saving.","Erweiterte Regeln bearbeiten. Die ursprünglichen Einstellungen bleiben wiederherstellbar."))
	end
	-- Fußzeile der Alarm-Seite
	tip(addButton(page, L["Test"], 100, 0, -PAGE_H + 30, function() ns.commands.test(selected.key) end),
		L["Shows the alert in its place for three seconds and plays its sound."])
	tip(addButton(page, L["Status"], 100, 108, -PAGE_H + 30, function() ns.commands.status() end),
		L["Writes into the chat how the addon currently rates each alert."])
	local deleteButton = addButton(page, L["Delete"], 90, CONTENT_W - 120 - 98, -PAGE_H + 30, function()
		local alert = selected
		confirm((L["Delete the custom alert \"%s\"?"]):format(alert.def.title), function() ns.commands.delete(alert.key) end)
	end)
	addButton(page, L["Reset"], 120, CONTENT_W - 120, -PAGE_H + 30, function()
		local alert = selected
		confirm((L["Reset all settings of \"%s\" to the defaults?"]):format(alert.def.title), function() ns.commands.reset(alert.key) end)
	end)

	local customGroup = {
		customHeader, customHeader.line, titleLabel, titleBox, deleteButton,
		tip(addButton(aura, L["Duplicate alert"], 190, 304, -142, function()
			ns.duplicateAlert(selected)
		end), L["Creates a disabled copy with its own position. Edit the copy before enabling it."]),
		tip(customButton(0, 200, function() return L["Kind: "] .. ns.KIND_NAMES[selected.def.kind] end,
			function() ns.FIELDS.kind(selected, nextOf(ns.CUSTOM_KINDS, selected.def.kind)) end,
			choicesOf(ns.CUSTOM_KINDS, ns.KIND_NAMES),
			function() return selected.def.kind end,
			function(key) ns.FIELDS.kind(selected, key) end),
			L["When the alert appears: while the aura is active, while it is missing, from a number of stacks or as soon as a spell is ready."], L["Kind of alert"]),
	}
	-- Einheit und Aura-Typ gibt es nur bei Aura-Alarmen, nicht bei "Zauber bereit".
	local auraOnly = {
		customButton(204, 170, function() return L["Unit: "] .. (selected.def.unit == "player" and L["Player"] or L["Target"]) end,
			function() ns.FIELDS.unit(selected, selected.def.unit == "player" and "target" or "player") end,
			function() return { { "player", L["Player"] }, { "target", L["Target"] } } end,
			function() return selected.def.unit end,
			function(key) ns.FIELDS.unit(selected, key) end),
		customButton(378, 200, function() return L["Type: "] .. AURA_TYPE_NAMES[auraType()] end,
			function() ns.FIELDS.auratype(selected, nextOf(AURA_TYPES, auraType())) end,
			choicesOf(AURA_TYPES, AURA_TYPE_NAMES),
			function() return auraType() end,
			function(key) ns.FIELDS.auratype(selected, key) end),
	}
	local customToggle = {}
	customToggle.Refresh = function()
		local custom = selected.def.custom == true
		for _, region in ipairs(customGroup) do region:SetShown(custom) end
		for _, region in ipairs(auraOnly) do region:SetShown(custom and selected.def.kind ~= "ready") end
	end
	local auraToggle = {}
	auraToggle.Refresh = function()
		local usesAura = selected.def.kind ~= "weapon" and selected.def.kind ~= "totem" and not selected.def.anyAura
		for _, region in ipairs(auraSection) do region:SetShown(usesAura) end
		if not usesAura then
			for _, chip in ipairs(chips) do chip:Hide() end
			ids.previous:Hide()
			ids.next:Hide()
			ids.counter:Hide()
		end
		auraNote:SetText(selected.def.anyAura and selected.def.unit ~= "target" and L["The game itself picks every poison and disease on you that you can cure. This alert needs no aura ID."]
			or selected.def.kind == "totem" and L["This alert checks your totems directly and needs no aura."]
			or selected.def.anyAura and L["The game itself shows every buff on the target that you can purge. This alert needs no aura ID."]
			or L["This alert checks the weapons directly and needs no aura."])
		auraNote:SetShown(not usesAura)
	end
	widgets[#widgets + 1] = auraToggle
	widgets[#widgets + 1] = customToggle

	-- Seite "Hilfe & Diagnose" --------------------------------------------------
	local help = CreateFrame("Frame", nil, window)
	help:SetPoint("TOPLEFT", window, "TOPLEFT", CONTENT_X, -28)
	help:SetSize(CONTENT_W, PAGE_H)
	help:Hide()
	pages.help = help
	addText(help, L["Help & diagnostics"], skin.font("GameFontNormalLarge"), 0, -8)
	addHeader(help, L["Commands"], 0, -44, CONTENT_W)
	addText(help, table.concat({
		L["/sha – open or close this window"],
		L["/sha test [alert] – preview for three seconds, with the sound"],
		L["/sha status – write the state of all alerts into the chat"],
		L["/sha set <alert> <field> <value> – change a setting by command"],
		L["/sha new [title] and /sha delete <alert> – create and delete your own alerts"],
		L["/sha scan – list your buffs and your debuffs on the target with their IDs"],
		L["/sha totem – the page of the totem bar"],
		L["/sha profile – save and load profiles, share settings"],
		L["/sha minimap – show or hide the minimap button"],
		L["/sha supplies – warnings when water, ankh and other supplies run low"],
		L["/sha reset [alert] – reset one alert or everything"],
		L["/sha debug – record diagnostics"],
		L["/sha help – all commands and fields"],
	}, "\n"), nil, 0, -68, CONTENT_W)

	addHeader(help, L["Diagnostics"], 0, -234, CONTENT_W)
	addText(help, L["If an alert does not appear as expected: get into the situation where it goes wrong and click \"Record diagnostics\". For 30 seconds the addon writes down how it rates each alert. As soon as the chat says \"Diagnostics done\", type /reload. Only the /reload puts the recording on disk."],
		nil, 0, -258, CONTENT_W)
	addButton(help, L["Record diagnostics"], 190, 0, -316, function() ns.commands.debug("") end)
	addButton(help,ns.Studio.L("Search help","Hilfe durchsuchen"),190,396,-316,function()
		ns.Proc.open(selected or ns.alerts[1],"help",nil,help)
	end)
	addButton(help, L["Status to chat"], 190, 198, -316, function() ns.commands.status() end)

	addHeader(help, L["Reset everything"], 0, -362, CONTENT_W)
	addText(help, L["Resets all alerts and the totem bar to the defaults. Your own alerts stay but lose their settings. Saved profiles stay."], nil, 0, -386, CONTENT_W)
	addButton(help, L["Reset everything"], 190, 0, -420, function()
		confirm(L["Really reset all ShamanAlerts settings?"], function() ns.commands.reset("") end)
	end)

	addHeader(help, L["Guided tour"], 0, -466, CONTENT_W)
	addText(help, L["Walks you through the options window step by step and explains every page. It changes none of your settings."], nil, 0, -490, CONTENT_W)
	local tourButton = addButton(help, L["Start the tour"], 190, 0, -514, function() tour.start() end)
	tourButton.tourStart = true
	addButton(help,ns.Studio.L("Compare artwork","Grafikstile vergleichen"),202,396,-514,function() ns.Proc.welcome(true) end)
	addButton(help, L["What's new?"], 190, 198, -514, function() ns.ShowNews(true) end).newsButton = true

	view.buildLayers(window)

	-- Seite "Allgemein": was für alle Alarme und die Totem-Leiste zugleich gilt ----
	local general = CreateFrame("Frame", nil, window)
	general:SetPoint("TOPLEFT", window, "TOPLEFT", CONTENT_X, -28)
	general:SetSize(CONTENT_W, PAGE_H)
	general:Hide()
	pages.general = general
	addText(general, L["General"], skin.font("GameFontNormalLarge"), 0, -8)
	-- Diese Regler gehören zu keinem einzelnen Alarm und stoßen keinen Neuaufbau an.
	local alertSink = sink
	sink = { list = widgets, changed = function() end }

	addHeader(general, L["Alert graphics"], 0, -44, CONTENT_W)
	tip(addSlider(general, "FadeOut", L["Fade out after combat"], 4, -84, 0, 10, 0.5,
		function(value) return value == 0 and L["(off)"] or (("%.1f s"):format(value):gsub("%.", L["."])) end,
		function() return ns.db.fadeOut or 0 end,
		function(value) ns.db.fadeOut = value end),
		L["When the fight ends or your target is gone, the graphics that were just visible do not vanish at once but fade out over this time. If the fight goes on or a new target comes, they are back at once. 0 switches it off."])
	tip(addSlider(general, "OverlapDim", L["Fainter behind other graphics"], 330, -84, 0, 80, 10,
		function(value) return value == 0 and L["(off)"] or ("%d %%"):format(value) end,
		function() return math.floor((ns.db.overlapDim or 0) * 100 + 0.5) end,
		function(value) ns.db.overlapDim = value / 100 end),
		L["Where graphics lie on top of each other, the one further back becomes fainter by this share for every graphic in front of it. The front one stays readable and you still see that something else is waiting behind it. Front and back follow the order of the layers. Only graphics the addon switches itself count as in front (spell ready, weapon); whether the graphic of a buff or debuff is visible is decided by the game. 0 switches it off."])

	-- Die Tasten der Zauber an den Grafiken: Schalter, Stelle und Schriftgröße beisammen
	addHeader(general, L["Hotkeys"], 0, -124, CONTENT_W)
	tip(addCheck(general, L["Show hotkeys at the graphics"], 0, -146,
		function() return ns.db.hotkeys == true end,
		function(value) ns.commands.hotkeys(value and "on" or "off") end),
		L["An alert for a spell shows the key the spell is bound to, read from your action bars (macros included). Alerts without a spell of their own, like Maelstrom Weapon, show none."])
	local placeButton = tip(addButton(general, "", 220, 326, -146, function()
		local index = 1
		for position, key in ipairs(ns.HOTKEY_PLACES) do
			if key == ns.db.hotkeyPlace then index = position end
		end
		ns.db.hotkeyPlace = ns.HOTKEY_PLACES[index % #ns.HOTKEY_PLACES + 1]
		ns.refreshHotkeys()
		ns.RefreshOptions()
	end), L["Where the key stands on the picture."])
	placeButton.Refresh = function(self) self:SetText(L["Key: "] .. ns.HOTKEY_PLACE_NAMES[ns.db.hotkeyPlace]) end
	placeButton.hotkeyPlace = true
	addDropdown(placeButton, choicesOf(ns.HOTKEY_PLACES, ns.HOTKEY_PLACE_NAMES),
		function() return ns.db.hotkeyPlace end,
		function(key)
			ns.db.hotkeyPlace = key
			ns.refreshHotkeys()
			ns.RefreshOptions()
		end)
	widgets[#widgets + 1] = placeButton
	tip(addSlider(general, "HotkeyFontSize", L["Font size of the keys"], 4, -202, 6, 32, 1,
		function(value) return ("%d"):format(value) end,
		function() return ns.db.font.hotkeySize or ns.db.font.timerSize end,
		function(value)
			ns.db.font.hotkeySize = value
			ns.refreshHotkeys()
		end),
		L["How big the key stands on the graphics."])

	-- Schrift: gilt für die Totem-Leiste und für die Restzeit der Alarme
	addHeader(general, L["Font"], 0, -242, CONTENT_W)
	addText(general, L["Applies to the totem bar and to the time left on alerts."], skin.font("GameFontDisableSmall"), 0, -264, CONTENT_W)
	local function setFace(key)
		ns.db.font.face = key
		ns.refreshTexts()
	end
	local function stepFace()
		local choices = ns.fontChoices()
		local index = 1
		for position, choice in ipairs(choices) do
			if choice.key == ns.db.font.face then index = position end
		end
		setFace(choices[index % #choices + 1].key)
	end
	local fontButton = addButton(general, "", 318, 0, -284, function(self)
		if not skin.modern and not (MenuUtil and MenuUtil.CreateContextMenu) then return stepFace() end
		local choices = ns.fontChoices()
		local ok = pcall(skin.contextMenu, self, function(_, root)
			if root.SetScrollMode then root:SetScrollMode(360) end
			for _, choice in ipairs(choices) do
				root:CreateRadio(choice.name,
					function() return ns.db.font.face == choice.key end,
					function() setFace(choice.key) end)
			end
		end)
		if not ok then stepFace() end
	end)
	skin.asDropdown(fontButton)
	fontButton.Refresh = function(self)
		local face = ns.db.font.face
		self:SetText(face == "auto" and L["Automatic (like the action bars)"] or face)
	end
	fontButton.fontFace = true
	widgets[#widgets + 1] = fontButton
	local outlineButton = addButton(general, "", 318, 326, -284, function()
		local order = ns.OUTLINE_ORDER
		local index = 1
		for position, key in ipairs(order) do
			if key == ns.db.font.outline then index = position end
		end
		ns.db.font.outline = order[index % #order + 1]
		ns.refreshTexts()
	end)
	outlineButton.Refresh = function(self) self:SetText(L["Outline: "] .. ns.OUTLINE_NAMES[ns.db.font.outline]) end
	outlineButton.fontOutline = true
	widgets[#widgets + 1] = outlineButton
	addDropdown(outlineButton, choicesOf(ns.OUTLINE_ORDER, ns.OUTLINE_NAMES),
		function() return ns.db.font.outline end,
		function(key)
			ns.db.font.outline = key
			ns.refreshTexts()
			ns.RefreshOptions()
		end)
	sink.changed = ns.refreshTexts
	addSlider(general, "TimerFontSize", L["Font size of the time left on alerts"], 4, -340, 6, 32, 1,
		function(value) return ("%d"):format(value) end,
		function() return ns.db.font.timerSize end,
		function(value) ns.db.font.timerSize = value end)

	addHeader(general, L["Minimap"], 0, -380, CONTENT_W)
	tip(addCheck(general, L["Show minimap button"], 0, -402,
		function() return ns.Minimap ~= nil and ns.Minimap.IsShown() end,
		function(value)
			if ns.Minimap then ns.Minimap.SetShown(value) end
		end), L["A left click on the button opens this window, a right click the page of the totem bar. The addon is also listed in the addon menu of the minimap and under Options > AddOns."])
	-- Dieses Fenster: Größe und Aussehen
	sink.changed = function() end
	addHeader(general, L["This window"], 0, -442, CONTENT_W)
	local scaleSlider = tip(addSlider(general, "WindowScale", L["Window size"], 4, -482, skin.SCALE_MIN * 100, skin.SCALE_MAX * 100, 5,
		function(value) return ("%d %%"):format(value) end,
		function() return math.floor((ns.db.optionsScale or 1) * 100 + 0.5) end,
		function(value)
			ns.db.optionsScale = value / 100
			-- Während des Ziehens bliebe der Regler nicht unter der Maus: erst beim Loslassen.
			if not (IsMouseButtonDown and IsMouseButtonDown("LeftButton")) then skin.applyScale(window, ns.db.optionsScale) end
		end),
		L["Makes the whole options window bigger or smaller. You can also drag the corner at the bottom right of the window."])
	scaleSlider:SetScript("OnMouseUp", function() skin.applyScale(window, ns.db.optionsScale or 1) end)
	local function setLook(style)
		if style == ns.db.optionsStyle then return end
		ns.db.optionsStyle = style
		ns.RefreshOptions()
		if (style == "modern") ~= skin.modern then
			confirm(L["The new look applies after the interface is reloaded. Reload now?"], function()
				local reload = (C_UI and C_UI.Reload) or ReloadUI
				if reload then reload() end
			end)
		end
	end
	local lookButton = tip(addButton(general, "", 318, 326, -476, function()
		setLook(ns.db.optionsStyle == "modern" and "classic" or "modern")
	end), L["Classic uses the window frames of the game. Modern is flat and dark. The change applies after the interface is reloaded."])
	lookButton.Refresh = function(self) self:SetText(L["Look: "] .. skin.STYLE_NAMES[ns.db.optionsStyle == "modern" and "modern" or "classic"]) end
	lookButton.windowLook = true
	widgets[#widgets + 1] = lookButton
	addDropdown(lookButton, choicesOf(skin.STYLES, skin.STYLE_NAMES), function() return ns.db.optionsStyle end, setLook)
	-- Schrift des Fensters: automatisch, die des Spiels oder eine von LibSharedMedia
	local function faceChoices()
		local list = { { "auto", L["Automatic"] }, { "game", L["Font of the game"] } }
		for index, choice in ipairs(ns.fontChoices and ns.fontChoices() or {}) do
			if index > 1 then list[#list + 1] = { choice.key, choice.name } end
		end
		return list
	end
	local function setFace(key)
		ns.db.optionsFont = key
		skin.applyFace()
		ns.RefreshOptions()
	end
	local faceButton = tip(addButton(general, "", 318, 0, -520, function(self)
		local choices = faceChoices()
		local function step()
			local index = 1
			for position, choice in ipairs(choices) do
				if choice[1] == ns.db.optionsFont then index = position end
			end
			setFace(choices[index % #choices + 1][1])
		end
		if not skin.modern and not (MenuUtil and MenuUtil.CreateContextMenu) then return step() end
		local ok = pcall(skin.contextMenu, self, function(_, root)
			if root.SetScrollMode then root:SetScrollMode(360) end
			for _, choice in ipairs(choices) do
				root:CreateRadio(choice[2], function() return ns.db.optionsFont == choice[1] end, function() setFace(choice[1]) end)
			end
		end)
		if not ok then step() end
	end), L["The font of this window. Automatic takes the font of EllesmereUI when that addon is loaded, otherwise the font of the game. The list also offers the fonts other addons have registered."])
	skin.asDropdown(faceButton)
	faceButton.Refresh = function(self)
		local key = ns.db.optionsFont
		self:SetText(L["Window font: "] .. (key == "auto" and L["Automatic"] or key == "game" and L["Font of the game"] or key))
	end
	faceButton.windowFont = true
	widgets[#widgets + 1] = faceButton
	-- Hintergrundgrafik des modernen Fensters
	local artCheck = tip(addCheck(general, L["Background picture"], 326, -522,
		function() return ns.db.optionsArt == true end,
		function(value)
			ns.db.optionsArt = value
			skin.showArt(window)
		end), L["Shows a painted background with a soft glow behind the modern window. Without it the window is plain and dark."])
	artCheck.visibleIf = function() return skin.modern end
	artCheck.windowArt = true
	local lookHint = addText(general, "", skin.font("GameFontDisableSmall"), 326, -504, 318)
	lookHint.Refresh = function(self)
		self:SetText(((ns.db.optionsStyle == "modern") ~= skin.modern) and L["Applies after reloading (/reload)."] or "")
	end
	widgets[#widgets + 1] = lookHint
	sink = alertSink

	-- Seite "Vorräte": große Warnung, wenn Wasser, Ankh und anderes knapp werden ----
	local supply = CreateFrame("Frame", nil, window)
	supply:SetPoint("TOPLEFT", window, "TOPLEFT", CONTENT_X, -28)
	supply:SetSize(CONTENT_W, PAGE_H)
	supply:Hide()
	pages.supplies = supply
	-- 2.79.13: Buff-Leiste und Raid-Einkauf als eigene Seiten. Sie nehmen ihr Fenster in sich auf.
	for _, key in ipairs({ "buffs", "shopping" }) do
		local host = CreateFrame("Frame", nil, window)
		host:SetPoint("TOPLEFT", window, "TOPLEFT", CONTENT_X, -28)
		host:SetSize(CONTENT_W, PAGE_H)
		host:Hide()
		host.dockKey = key
		host:SetScript("OnShow", function(self)
			if key == "buffs" then
				self.docked = ns.ShowBuffOptions and ns.ShowBuffOptions(self)
			else
				self.docked = ns.ShowShopping and ns.ShowShopping(nil, nil, self)
			end
		end)
		host:SetScript("OnHide", function(self)
			if self.docked and self.docked.host == self then self.docked:Hide() end
		end)
		pages[key] = host
	end
	addText(supply, L["Supplies"], skin.font("GameFontNormalLarge"), 0, -8)
	addText(supply, L["A big warning with its own sound when something runs low that you should buy or take from the bank. Drinks, potions and food count what suits your level, you do not need to enter anything."],
		nil, 0, -32, CONTENT_W)
	local S = ns.Supplies
	local supplySink = sink
	sink = { list = widgets, changed = function() if S then S.Update() end end }
	local SUPPLY_TIPS = {
		water = L["Counts the drinks and foods that restore mana and suit your level: from vendors, mages, quests and events. From level 47, for example, Morning Glory Dew counts but Moonberry Juice no longer does."],
		ankh = L["From level 30, when shamans learn Reincarnation."],
		healing = L["Counts the healing potions that suit your level."],
		mana = L["Counts the mana potions that suit your level."],
		food = L["Counts the food that restores health and suits your level."],
		bandage = L["Counts all bandages."],
		totems = L["Warns while one of the four totems is missing from your bags whose element you already use."],
		hearth = L["Warns while your hearthstone is not in your bags."],
		raid = L["Lists what the WoW Forever sim takes for your class and specialization and is not in your bags: flask, food, elixirs, juju and the like, potions, runes, explosives. It warns only in a raid group. The button below chooses which items count."] .. " " .. L["Many more consumables, for example Elixir of the Grizzly, can be ticked there."],
		repair = L["Warns when an equipped item has at most this much durability left."],
		bags = L["Warns when your bags have at most this many free slots left."],
		wellfed = L["Warns in raids while no buff from food is on you. Every buff food counts. In combat the game hides your buffs, so the warning waits until the fight is over."],
		stones = L["Warns in raids while a weapon carries no weapon buff. Every sharpening stone, weightstone and oil counts, your shaman enchant does not."],
		weaponstock = L["Counts the weapon buffs in your bags that go on your weapon: sharpening stones, weightstones, wizard oil or mana oil, whichever suits weapon and specialization. Shadow oil goes on every weapon and counts as well."] .. " " .. L["With kinds picked by the button on the right, only those count and the scarcest one warns."],
	}
	local kinds = S and S.KINDS or {}
	local chosenKind = kinds[1]
	local function chosen() return S.kindSettings(chosenKind) end
	local MEDIA_PATH = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\"
	local function soundName(kind)
		local file = S.SoundFile(kind)
		for _, choice in ipairs(S.SoundChoices()) do
			if choice.file == file then return choice.name, true end
		end
		return tostring(file):match("([^\\/]+)$") or tostring(file)
	end
	local function chooseSound(kind, file)
		S.kindSettings(kind).sound = (file ~= MEDIA_PATH .. kind.sound) and file or nil
		S.PlayKind(kind)
		ns.RefreshOptions()
	end

	-- Gelöschter eigener Vorrat: zurück zum ersten
	widgets[#widgets + 1] = { Refresh = function()
		if not chosenKind or S.KINDS[chosenKind.key] ~= chosenKind then chosenKind = kinds[1] end
	end }

	-- Links: die Vorräte, je mit Haken zum Einschalten; ein Klick auf den Namen wählt ihn aus.
	tip(addButton(supply, L["+ New supply"], 170, 0, -60, function()
		local kind = S.AddCustom()
		if not kind then return ns.msg(L["At most %d own supplies."], S.MAX_CUSTOM) end
		chosenKind = kind
		ns.RefreshOptions()
	end), L["Creates your own supply: choose its text and the items it counts, for example arrows or reagents."])
	addText(supply, L["Click a supply to set it up on the right."], skin.font("GameFontDisableSmall"), 180, -66)
	for index = 1, (S and S.BUILT_IN or 0) + (S and S.MAX_CUSTOM or 0) do
		local y = -90 - (index - 1) * 21
		local function kindAt() return S.KINDS[index] end
		local enable = tip(addCheck(supply, "", 0, y,
			function() local kind = kindAt(); return kind ~= nil and S.kindSettings(kind).enabled end,
			function(value)
				local kind = kindAt()
				if not kind then return end
				S.SetEnabled(kind, value)
				S.Update()
				ns.RefreshOptions()
			end), L["Switches this warning on or off. The built-in warnings start switched off."])
		enable:SetSize(20, 20)
		enable.visibleIf = function() return kindAt() ~= nil end
		local enableRefresh = enable.Refresh
		enable.Refresh = function(self)
			local kind = kindAt()
			self.supplyEnabled = kind and kind.key
			self.tipTitle = kind and S.Text(kind)
			enableRefresh(self)
		end
		local row = CreateFrame("Button", nil, supply)
		row:SetPoint("TOPLEFT", supply, "TOPLEFT", 26, y + 1)
		row:SetSize(276, 21)
		row.chosenMark = row:CreateTexture(nil, "BACKGROUND")
		row.chosenMark:SetAllPoints(row)
		row.chosenMark:SetColorTexture(skin.accent(0.18))
		row.hover = row:CreateTexture(nil, "HIGHLIGHT")
		row.hover:SetAllPoints(row)
		row.hover:SetColorTexture(1, 1, 1, 0.08)
		row.label = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlight"))
		row.label:SetPoint("LEFT", row, "LEFT", 6, 0)
		row:SetScript("OnClick", function()
			if kindAt() then
				chosenKind = kindAt()
				ns.RefreshOptions()
			end
		end)
		tip(row, "")
		row.visibleIf = function() return kindAt() ~= nil end
		row.Refresh = function(self)
			local kind = kindAt()
			if not kind then return end
			local on = S.kindSettings(kind).enabled
			self.supplyKey = kind.key
			self.label:SetText(S.Text(kind))
			self.tipTitle = S.Text(kind)
			self.tipBody = kind.custom and L["Your own supply."] or SUPPLY_TIPS[kind.key] or ""
			self.chosenMark:SetShown(chosenKind == kind)
			if chosenKind == kind then self.label:SetTextColor(skin.accent()) elseif on then self.label:SetTextColor(1, 1, 1) else self.label:SetTextColor(0.6, 0.6, 0.6) end
		end
		widgets[#widgets + 1] = row
	end

	-- Rechts: Einstellungen des gewählten Vorrats
	local RX = 330
	local chosenTitle = addText(supply, "", skin.font("GameFontNormalLarge"), RX, -84)
	chosenTitle.Refresh = function(self) self:SetText(chosenKind.text) end
	widgets[#widgets + 1] = chosenTitle
	local chosenTip = addText(supply, "", skin.font("GameFontHighlightSmall"), RX, -108, CONTENT_W - RX)
	chosenTip.Refresh = function(self) self:SetText(SUPPLY_TIPS[chosenKind.key] or "") end
	chosenTip.visibleIf = function() return not chosenKind.custom end
	widgets[#widgets + 1] = chosenTip

	-- eigener Vorrat: Text, Gegenstände, Löschen
	local function customOnly(widget)
		widget.visibleIf = function() return chosenKind.custom == true end
		widgets[#widgets + 1] = widget
		return widget
	end
	customOnly(addText(supply, L["Text"], skin.font("GameFontNormalSmall"), RX, -112))
	local textBox = addEditBox(supply, 320, RX + 86, -108, function(_, text)
		S.SetCustomText(chosenKind, text)
		ns.RefreshOptions()
	end)
	view.bindEdit(textBox, function(kind) return kind.text end, function() return chosenKind end)
	textBox.supplyField = "text"
	customOnly(tip(textBox, L["The text of the warning. Press Enter to take it over."], L["Text"]))
	customOnly(addText(supply, L["Items"], skin.font("GameFontNormalSmall"), RX, -140))
	local itemsBox = addEditBox(supply, 320, RX + 86, -136, function(_, text)
		local missing = S.SetCustomItems(chosenKind, text)
		if #missing > 0 then ns.msg(L["Not found: %s. Enter an ID or a link instead (shift-click the item)."], table.concat(missing, ", ")) end
		ns.RefreshOptions()
	end)
	view.bindEdit(itemsBox, S.ItemsText, function() return chosenKind end)
	itemsBox.supplyField = "items"
	-- Gegenstand aus der Tasche hierher ziehen
	local function takeCursorItem()
		if not GetCursorInfo then return end
		local what, id = GetCursorInfo()
		if what == "item" and type(id) == "number" then
			S.AddCustomItem(chosenKind, id)
			if ClearCursor then ClearCursor() end
			ns.RefreshOptions()
		end
	end
	itemsBox:SetScript("OnReceiveDrag", takeCursorItem)
	itemsBox:SetScript("OnMouseDown", takeCursorItem)
	-- Umschalt-Klick auf einen Gegenstand fügt seinen Link ein, solange das Feld aktiv ist.
	if hooksecurefunc and ChatEdit_InsertLink then
		pcall(hooksecurefunc, "ChatEdit_InsertLink", function(link)
			if issecretvalue and issecretvalue(link) then return end
			if view.search:IsVisible() and view.search:HasFocus() then
				local query = view.linkQuery(link)
				if query then view.search:SetText(query) end
				return
			end
			if type(link) == "string" and link:find("item:", 1, true) and itemsBox:IsVisible() and itemsBox.HasFocus and itemsBox:HasFocus() then
				local current = itemsBox:GetText() or ""
				itemsBox:SetText((current:match("%S") and (current:gsub("[,%s]*$", "") .. ", ") or "") .. link)
			end
		end)
	end
	customOnly(tip(itemsBox, L["Names, IDs or links, separated by commas, then Enter. You can also drag an item from your bags onto the field or shift-click it while the field is active."] .. " " .. L["Counts these items in your bags, whatever your level."], L["Items"]))
	-- Bild des eigenen Vorrats: eines der Motive aus der Liste, sonst das Symbol des ersten Gegenstands; daneben ein eigener Pfad
	customOnly(addText(supply, L["Picture"], skin.font("GameFontNormalSmall"), RX, -166))
	local function pictureChoices()
		local list = { { "", L["icon of the first item"] } }
		for _, entry in ipairs(S.Pictures()) do list[#list + 1] = { "supply:" .. entry[1], entry[2] } end
		return list
	end
	local function customPicture() return chosenKind.custom and chosenKind.spec and chosenKind.spec.picture or "" end
	local pictureButton = tip(addButton(supply, "", 200, RX + 86, -162, function()
		local list = pictureChoices()
		local index = 0
		for position, choice in ipairs(list) do
			if choice[1] == customPicture() then index = position end
		end
		S.SetCustomPicture(chosenKind, list[index % #list + 1][1])
		ns.RefreshOptions()
	end), L["The picture in front of the text of this supply: one of the pictures made for the addon, or the icon of its first item. The pictures follow the style chosen below for all warnings."], L["Picture"])
	pictureButton.Refresh = function(self)
		local chosen, text = customPicture(), nil
		for _, choice in ipairs(pictureChoices()) do
			if choice[1] == chosen then text = choice[2] end
		end
		self:SetText(text or L["custom path"])
	end
	pictureButton.supplyPicture = true
	addDropdown(pictureButton, pictureChoices, customPicture, function(key)
		S.SetCustomPicture(chosenKind, key)
		ns.RefreshOptions()
	end)
	customOnly(pictureButton)
	local pictureBox = tip(addEditBox(supply, CONTENT_W - RX - 86 - 208 - 8, RX + 86 + 208, -162, function(_, text)
		if text == "" then return end
		S.SetCustomPicture(chosenKind, text)
		ns.RefreshOptions()
	end), L["Type the path of your own picture or of an icon of the game, for example Interface\\Icons\\INV_Potion_54, and press Enter. An empty field keeps the choice from the list."], L["Custom path"])
	pictureBox.supplyField = "picture"
	view.bindEdit(pictureBox, function()
		local chosen = customPicture()
		return not chosen:find("^supply:") and chosen
	end, function() return chosenKind end)
	customOnly(pictureBox)
	customOnly(tip(addButton(supply, L["Delete"], 110, CONTENT_W - 110, -82, function()
		local kind = chosenKind
		confirm(L["Really delete the supply \"%s\"?"]:format(kind.text), function()
			S.DeleteCustom(kind)
			chosenKind = kinds[1]
			ns.RefreshOptions()
		end)
	end), L["Deletes this own supply."])).supplyDelete = true

	local atSlider = addSlider(supply, "SupplyAt", L["Warn from"], RX + 4, -188, 0, 100, 1,
		function(value)
			if chosenKind.percent then return ("%d %%"):format(value) end
			if chosenKind.key == "bags" then return ("%d %s"):format(value, L["free slots"]) end
			return ("%d"):format(value)
		end,
		function() return chosen().at or 0 end,
		function(value) chosen().at = value end)
	tip(atSlider, L["The warning appears as soon as you have this many or fewer."])
	local atRefresh = atSlider.Refresh
	atSlider.Refresh = function(self)
		-- Bei einem eigenen Vorrat steht darüber die Bild-Zeile: ein Stück tiefer.
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", supply, "TOPLEFT", RX + 4, chosenKind.custom and -198 or -188)
		-- Ein kleinerer Bereich drückt den alten Wert zurecht und meldet das als
		-- Änderung. Das darf nicht beim gewählten Vorrat landen.
		self.refreshing = true
		self:SetMinMaxValues(0, chosenKind.max or 100)
		self:SetValueStep(chosenKind.step or 1)
		self.refreshing = false
		atRefresh(self)
	end
	atSlider.visibleIf = function() return not chosenKind.missing end
	-- Raid-Verbrauchsgüter: welche Gegenstände der Sim-Liste zählen. Ein Klick auf einen Eintrag schaltet ihn um.
	local function raidItems() return S.RaidItems(nil) end
	local raidButton = tip(addButton(supply, "", 206, RX, -184, function(self)
		pcall(skin.contextMenu, self, function(_, root)
			for _, id in ipairs(raidItems()) do
				local name = S.RaidName(id)
				if S.RaidIsPreset(id) then name = name .. " " .. L["(Sim)"] end
				root:CreateRadio(name, function() return S.RaidWanted(id) end, function()
					S.SetRaidWanted(id, not S.RaidWanted(id), nil)
					S.Update()
					ns.RefreshOptions()
				end)
			end
		end)
	end), L["Opens the list of consumables for your class and specialization. What the sim takes is marked (Sim) and counts from the start; everything else counts once you tick it, for example Elixir of the Grizzly. A click on an item switches it."], L["Raid consumables"])
	raidButton.Refresh = function(self)
		local wanted, total = 0, 0
		for _, id in ipairs(raidItems()) do
			total = total + 1
			if S.RaidWanted(id) then wanted = wanted + 1 end
		end
		self:SetText((L["Items: %d of %d count"]):format(wanted, total))
	end
	raidButton.visibleIf = function() return chosenKind.key == "raid" end
	raidButton.raidChoice = true
	widgets[#widgets + 1] = raidButton
	do -- zurück zum Stand ab Werk: was die Sim nimmt, zählt, sonst nichts
		local reset = tip(addButton(supply, L["Back to the sim's list"], 202, RX + 214, -184, function()
			S.ResetRaidChoices()
			S.Update()
			ns.RefreshOptions()
		end), L["Undoes every tick you set or removed in the list on the left: what the sim takes for your specialization counts again, everything else does not."], L["Back to the sim's list"])
		reset.visibleIf = function() return chosenKind.key == "raid" end
		reset.Refresh = function(self) self:SetEnabled(S.RaidChoicesChanged()) end
		reset.raidReset = true
		widgets[#widgets + 1] = reset
	end
	-- Der Raid-Einkauf: ein Knopf für das ganze Vorratsfenster, oben rechts, nicht erst bei den Raid-Verbrauchsgütern
	local shoppingButton = tip(addButton(supply, L["Raid shopping"], 200, CONTENT_W - 200, -6, function()
		ns.ShowShopping()
	end), L["Opens the raid shopping window: what to buy for the least gold, what to farm and where, and a button that sends the list to Auctionator. Also: /sha shopping"] .. "\n\n" .. L["Elixirs, scrolls and Jujus are chosen so that every stat they give is covered for the least gold: of each stat only the strongest counts, and the 2 % crit only once. With Elixir of the Mongoose for the crit, Strength then only needs a plain Strength elixir, not the Grizzly."], L["Raid shopping"])
	shoppingButton.raidShopping = true -- immer zu sehen, oben rechts neben der Überschrift
	-- Die Buff-Leiste: gleich daneben, ebenfalls für das ganze Vorratsfenster
	tip(addButton(supply, L["Buff bar"], 150, CONTENT_W - 200 - 8 - 150, -6, function()
		if ns.ShowBuffOptions then ns.ShowBuffOptions() end
	end), L["Opens the settings of the buff bar: a row of icons that shows which raid consumables are missing on you, how long the others still last and how many you carry. A click takes what is missing. Also: /sha buffs"], L["Buff bar"]).buffBar = true

	-- Waffenvorrat: welche Sorten er zählt (ohne Wahl die zur angelegten Waffe passende)
	local stockButton = tip(addButton(supply, "", 220, RX + 200, -184, function(self)
		pcall(skin.contextMenu, self, function(_, root)
			root:CreateRadio(L["Suits the equipped weapon"], function() return S.StockChosen() == nil end, function()
				S.SetStockWanted(nil)
				S.Update()
				ns.RefreshOptions()
			end)
			for _, key in ipairs(S.WEAPON_ORDER) do
				root:CreateRadio(S.WEAPON_SUPPLIES[key].label, function() return S.StockWanted(key) end, function()
					S.SetStockWanted(key, not S.StockWanted(key))
					S.Update()
					ns.RefreshOptions()
				end)
			end
		end)
	end), L["Chooses what this supply counts. Without a choice it counts what suits your equipped weapon and specialization. With one or more kinds ticked it counts those, whatever weapon you carry, and warns about the scarcest."], L["Counts"])
	stockButton.Refresh = function(self)
		local names = {}
		for _, key in ipairs(S.WEAPON_ORDER) do
			if S.StockWanted(key) then names[#names + 1] = S.WEAPON_SUPPLIES[key].label end
		end
		local shown = #names == 0 and L["suits the weapon"] or #names == 1 and names[1] or (L["%d kinds"]):format(#names)
		self:SetText((L["Counts: %s"]):format(shown))
	end
	stockButton.visibleIf = function() return chosenKind.key == "weaponstock" end
	stockButton.stockChoice = true
	widgets[#widgets + 1] = stockButton

	local soundButton = tip(addButton(supply, "", 250, RX, -220, function(self)
		local list = S.SoundChoices()
		if not skin.modern and not (MenuUtil and MenuUtil.CreateContextMenu) then
			local at = 0
			for position, choice in ipairs(list) do
				if choice.file == S.SoundFile(chosenKind) then at = position end
			end
			return chooseSound(chosenKind, list[at % #list + 1].file)
		end
		pcall(skin.contextMenu, self, function(_, root)
			if root.SetScrollMode then root:SetScrollMode(360) end
			for _, choice in ipairs(list) do
				root:CreateRadio(choice.name, function() return S.SoundFile(chosenKind) == choice.file end, function() chooseSound(chosenKind, choice.file) end)
			end
		end)
	end), L["The sound of this warning. Besides the sounds of ShamanAlerts you can pick every sound that other addons offer through LibSharedMedia."], L["Sound"])
	skin.asDropdown(soundButton)
	soundButton.Refresh = function(self)
		if not supply:IsShown() then return end
		local name, listed = soundName(chosenKind)
		self.listed = listed
		self:SetText(L["Sound"] .. ": " .. name)
	end
	soundButton.supplySound = true
	widgets[#widgets + 1] = soundButton
	if StopSound then addButton(supply, L["Stop"], 70, RX + 346, -220, ns.stopSample) end
	tip(addButton(supply, L["Play"], StopSound and 84 or 110, RX + 258, -220, function() S.PlayKind(chosenKind) end), L["Plays the sound of this warning once."])
	-- Eigener Klang für diesen Vorrat, rechts neben den Reglern
	addText(supply, L["Custom sound (path or file ID, Enter applies):"], skin.font("GameFontHighlightSmall"), RX + 196, -256, CONTENT_W - RX - 196)
	local supplySoundBox = tip(addEditBox(supply, CONTENT_W - RX - 204, RX + 196, -284, function(_, text)
		if text == "" then return end
		chooseSound(chosenKind, tonumber(text) or text)
	end), L["Type the path of your own sound file, for example Interface\\AddOns\\MySounds\\ding.ogg, or a file ID of the game. Put the file (OGG or MP3) into a folder of its own inside Interface\\AddOns, not into the folder of this addon, and restart the game once. The sound plays right away: if you hear nothing, the game did not find the file."], L["Custom sound"])
	supplySoundBox.supplyField = "sound"
	view.bindEdit(supplySoundBox, function(kind)
		return not soundButton.listed and S.SoundFile(kind)
	end, function() return chosenKind end)
	widgets[#widgets + 1] = supplySoundBox

	tip(addSlider(supply, "SupplyRepeats", L["Sound repeats"], RX + 4, -270, 0, 20, 1,
		function(value) return value == 0 and L["again and again"] or ("%d×"):format(value) end,
		function() return chosen().repeats end,
		function(value) chosen().repeats = value end),
		L["How often the sound comes while the warning stands. \"Again and again\" repeats it until the supply is fixed. A hint about a weaker kind sounds only once."])
	tip(addSlider(supply, "SupplyInterval", L["Repeat the sound every"], RX + 4, -316, 5, 120, 1,
		function(value) return ("%d s"):format(value) end,
		function() return chosen().interval end,
		function(value) chosen().interval = value end),
		L["Time between two sounds of this warning."])
	-- "excludes": ein Haken, der sich mit diesem nicht verträgt und beim Setzen weicht
	local function chosenFlag(text, field, y, body, title, excludes)
		return tip(addCheck(supply, text, RX, y,
			function() return chosen()[field] == true end,
			function(value)
				chosen()[field] = value
				if value and excludes then chosen()[excludes] = false end
				S.Update()
				ns.RefreshOptions()
			end), body, title)
	end
	chosenFlag(L["Only out of combat"], "combatHide", -348, L["In combat the warning waits until the fight is over."])
	chosenFlag(L["Not in instances"], "instanceHide", -372, L["There you can no longer buy anything anyway. Outside, in the open world and in cities, it warns."],
		L["Not in dungeons, raids, battlegrounds and arenas"], "instanceOnly")
	chosenFlag(L["Only in instances"], "instanceOnly", -396, L["Warns only in dungeons, raids, battlegrounds and arenas, for example about a missing weapon buff."],
		L["Only in dungeons, raids, battlegrounds and arenas"], "instanceHide")
	chosenFlag(L["Hide the text after the last sound"], "hideAfter", -420, L["When the set number of sounds is over, the text disappears too, once the interval has passed. It comes back as soon as the supply runs low again."])
	-- Nur als: wie bei den Alarmen, mindestens eine Spezialisierung bleibt angehakt
	addText(supply, L["Specialization"], skin.font("GameFontNormalSmall"), RX, -448)
	for index, key in ipairs(ns.SPECS) do
		local check = tip(addCheck(supply, ns.SPEC_NAMES[key], RX + (index - 1) * 130, -464,
			function() return ns.specWanted({ s = chosen() }, key) end,
			function(value)
				if not ns.setSpecWanted({ s = chosen() }, key, value) then ns.msg(L["At least one specialization must stay checked."]) end
				S.Update()
				ns.RefreshOptions()
			end), L["The warning only appears while one of the checked talent trees holds most of your talent points. All three checked: always. /sha spec shows what the addon reads."])
		check.supplySpec = key
	end

	-- Unten: was für alle Warnungen gilt
	addHeader(supply, L["All warnings"], 0, -510, CONTENT_W)
	local function supplyFlag(text, field, x, y, body)
		local check = tip(addCheck(supply, text, x, y,
			function() return S.settings[field] == true end,
			function(value)
				S.settings[field] = value
				S.Update()
			end), body)
		check.supplyFlag = field
		return check
	end
	supplyFlag(L["Play the sound"], "sound", 0, -532, L["Switches the sounds of all supply warnings on or off."])
	supplyFlag(L["Pulse"], "pulse", 250, -532, L["Warnings pulse gently. Hints about a weaker kind never pulse."])
	-- Was vor dem Text steht: ein gemaltes Bild in einem von drei Stilen, das Symbol des Gegenstands oder nichts
	local artButton = tip(addButton(supply, "", 216, 500, -532, function()
		local order = S.ART_ORDER
		local index = 1
		for position, key in ipairs(order) do
			if key == S.ArtChoice() then index = position end
		end
		S.SetArtChoice(order[index % #order + 1])
		ns.RefreshOptions()
	end), L["What stands in front of the text: a picture made for the addon in one of three styles, the icon of the item from the game, or nothing. A supply of your own always shows the icon of its item."], L["Picture"])
	artButton.Refresh = function(self) self:SetText(L["Picture"] .. ": " .. S.ART_NAMES[S.ArtChoice()]) end
	artButton.supplyArt = true
	widgets[#widgets + 1] = artButton
	addDropdown(artButton, choicesOf(S.ART_ORDER, S.ART_NAMES),
		function() return S.ArtChoice() end,
		function(key)
			S.SetArtChoice(key)
			ns.RefreshOptions()
		end)
	addSlider(supply, "SupplySize", L["Text size"], 4, -580, 24, 96, 2,
		function(value) return ("%d"):format(value) end,
		function() return S.settings.size end,
		function(value) S.settings.size = value end)
	local placeSupply = tip(addButton(supply, "", 200, 250, -576, function()
		S.SetUnlocked(not S.IsUnlocked())
		ns.RefreshOptions()
	end), L["Shows the warning and lets you drag it with the mouse. Click again to lock it."], L["Place"])
	placeSupply.Refresh = function(self) self:SetText(S.IsUnlocked() and L["Lock position"] or L["Place"]) end
	placeSupply.supplyPlace = true
	widgets[#widgets + 1] = placeSupply
	tip(addButton(supply, L["Test"], 200, 458, -576, function() S.Test(chosenKind) end), L["Shows the switched-on warnings for six seconds, with the sound of the first."])
	sink = supplySink

	-- Seite "Profile & Austausch" -----------------------------------------------
	local prof = CreateFrame("Frame", nil, window)
	prof:SetPoint("TOPLEFT", window, "TOPLEFT", CONTENT_X, -28)
	prof:SetSize(CONTENT_W, PAGE_H)
	prof:Hide()
	pages.profiles = prof
	addText(prof, L["Profiles & sharing"], skin.font("GameFontNormalLarge"), 0, -8)
	addHeader(prof, L["Profiles"], 0, -44, CONTENT_W)
	addText(prof, L["A profile is a saved state of all settings: alerts, your own alerts, totem bar and font. \"Save\" stores the current state under the name. \"Load\" replaces the current settings with the profile. Later changes only reach the profile with the next \"Save\"."],
		nil, 0, -68, CONTENT_W)
	local chosenProfile
	local profileNote = addText(prof, "", skin.font("GameFontNormalSmall"), 0, -186, CONTENT_W)
	local pickProfile, loadProfile, deleteProfile
	local function refreshProfiles()
		local names = ns.Profiles.List()
		local known = {}
		for _, name in ipairs(names) do known[name] = true end
		if not known[chosenProfile] then chosenProfile = known[ns.Profiles.Current()] and ns.Profiles.Current() or names[1] end
		pickProfile:SetText(chosenProfile and (L["Profile: "] .. chosenProfile) or L["No profile saved yet"])
		pickProfile:SetEnabled(#names > 0)
		loadProfile:SetEnabled(chosenProfile ~= nil)
		deleteProfile:SetEnabled(chosenProfile ~= nil)
		if view.profileButtons then
			local question = ns.Profiles.UndoInfo()
			view.profileButtons.undo:SetEnabled(question ~= nil)
			view.profileButtons.undo.tipBody = question or L["Nothing to undo."]
		end
	end
	local function report(note, ok, message)
		note:SetText(message or "")
		note:SetTextColor(ok and 0.4 or 1, ok and 1 or 0.35, 0.35)
		refreshProfiles()
	end
	addText(prof, L["Name:"], nil, 0, -122)
	local nameBox
	local function saveProfile()
		local name = ns.Profiles.CleanName(nameBox:GetText())
		if name == "" then return end
		local function save()
			local ok, message = ns.Profiles.Save(name)
			if ok then
				chosenProfile = ns.Profiles.Current()
				nameBox:SetText(chosenProfile)
			end
			report(profileNote, ok, message)
		end
		local existing = ns.Profiles.ExistingName(name)
		if existing then confirm(L["Overwrite profile %s?"]:format(existing), save) else save() end
	end
	nameBox = addEditBox(prof, 200, 44, -118, saveProfile)
	view.profileName = nameBox
	nameBox:SetMaxLetters(ns.Profiles.MAX_NAME)
	view.saveButton = tip(addButton(prof, L["Save"], 110, 262, -118, saveProfile), L["Stores the current state under this name. If the profile already exists, it is overwritten."])
	view.saveButton:SetEnabled(false)
	nameBox:SetScript("OnTextChanged", function(self)
		view.saveButton:SetEnabled(ns.Profiles.CleanName(self:GetText()) ~= "")
		profileNote:SetText("")
	end)
	local function stepProfile()
		local names = ns.Profiles.List()
		local index = 0
		for position, name in ipairs(names) do
			if name == chosenProfile then index = position end
		end
		chosenProfile = names[index % math.max(1, #names) + 1]
		refreshProfiles()
	end
	pickProfile = tip(addButton(prof, "", 250, 0, -150, function(self)
		if not skin.modern and not (MenuUtil and MenuUtil.CreateContextMenu) then return stepProfile() end
		local ok = pcall(skin.contextMenu, self, function(_, root)
			if root.SetScrollMode then root:SetScrollMode(360) end
			for _, name in ipairs(ns.Profiles.List()) do
				root:CreateRadio(name,
					function() return chosenProfile == name end,
					function()
						chosenProfile = name
						refreshProfiles()
					end)
			end
		end)
		if not ok then stepProfile() end
	end), L["Picks the profile to be loaded or deleted."], L["Profile"])
	loadProfile = tip(addButton(prof, L["Load"], 110, 262, -150, function()
		local name = chosenProfile
		confirm((L["Load profile \"%s\"? This replaces the current settings."]):format(tostring(name)), function()
			report(profileNote, ns.Profiles.Load(name))
		end)
	end), L["Replaces all current settings with the chosen profile. This does not work in combat."])
	deleteProfile = tip(addButton(prof, L["Delete"], 110, 378, -150, function()
		local name = chosenProfile
		confirm((L["Delete profile \"%s\"?"]):format(tostring(name)), function()
			report(profileNote, ns.Profiles.Delete(name))
		end)
	end), L["Deletes the chosen profile. The current settings stay as they are."])
	view.profileButtons = { pick = pickProfile, load = loadProfile, delete = deleteProfile }
	view.profileButtons.undo = tip(addButton(prof, L["Undo"], 150, 494, -150, function()
		local question, step = ns.Profiles.UndoInfo()
		if not question then return end
		confirm(question, function()
			local ok, message = ns.Profiles.Undo(step)
			if ok then chosenProfile = ns.Profiles.Current() or step.name end
			report(profileNote, ok, message)
		end)
	end), L["Nothing to undo."])
	skin.asDropdown(pickProfile)
	view.profileNote = profileNote

	addHeader(prof, L["Sharing"], 0, -220, CONTENT_W)
	addText(prof, L["\"Export\" writes the current settings as text into the field. Copy it with Ctrl+C and pass it on. To import, paste such a text with Ctrl+V and click \"Import\". This replaces the current settings. Saved profiles stay."],
		nil, 0, -244, CONTENT_W)
	local scroll = CreateFrame("ScrollFrame", FRAME_NAME .. "ExchangeScroll", prof, "UIPanelScrollFrameTemplate")
	scroll:SetPoint("TOPLEFT", prof, "TOPLEFT", 6, -296)
	scroll:SetSize(CONTENT_W - 38, 236)
	local scrollBack = prof:CreateTexture(nil, "BACKGROUND")
	scrollBack:SetColorTexture(0, 0, 0, 0.45)
	scrollBack:SetPoint("TOPLEFT", scroll, "TOPLEFT", -6, 6)
	scrollBack:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 6, -6)
	local exchange = CreateFrame("EditBox", nil, scroll)
	exchange:SetMultiLine(true)
	exchange:SetAutoFocus(false)
	exchange:SetFontObject(ChatFontNormal or GameFontHighlightSmall)
	exchange:SetWidth(CONTENT_W - 44)
	if exchange.SetMaxLetters then exchange:SetMaxLetters(0) end
	exchange:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	scroll:SetScrollChild(exchange)
	-- Ein Klick irgendwo ins Feld setzt die Schreibmarke, auch wenn es leer ist.
	if scroll.EnableMouse then scroll:EnableMouse(true) end
	scroll:SetScript("OnMouseDown", function() exchange:SetFocus() end)
	view.exchange = exchange
	local exchangeNote = addText(prof, "", skin.font("GameFontNormalSmall"), 0, -582, CONTENT_W)
	view.exchangeNote = exchangeNote
	local function writeExport(text)
		exchange:SetText(text)
		view.exchangeEdited = false
		exchange:SetFocus()
		if exchange.HighlightText then exchange:HighlightText() end
		if #ns.db.custom > 40 then
			return report(exchangeNote, false, L["Over 40 custom alerts. Save a local profile to keep them all."])
		end
		report(exchangeNote, true, (L["Export done, %d characters. The text is selected: Ctrl+C copies it."]):format(#text))
	end
	function view.exportNow()
		local previous = exchange:GetText() or ""
		local text = ns.Profiles.Export()
		if previous:find("%S") and previous ~= text and view.exchangeEdited then
			return confirm(L["Replace the text in the field with a new export?"], function()
				if exchange:GetText() == previous then writeExport(text) end
			end)
		end
		writeExport(text)
	end
	tip(addButton(prof, L["Export"], 120, 0, -550, view.exportNow), L["Writes the current settings as text into the field and selects it."])
	view.importButton = tip(addButton(prof, L["Import"], 120, 126, -550, function()
		local text = exchange:GetText() or ""
		local snapshot, problem = ns.Profiles.Read(text)
		if not snapshot then return report(exchangeNote, false, problem) end
		confirm(L["Take over the settings from the text? This replaces the current settings."], function()
			local ok, reason = ns.Profiles.Import(text)
			report(exchangeNote, ok, ok and L["Import done. The settings from the text apply now."] or reason)
		end)
	end), L["Reads the text in the field and replaces all current settings with it. Only what the addon knows is taken over. This does not work in combat."])
	view.clearButton = tip(addButton(prof, L["Clear field"], 120, 252, -550, function()
		exchange:SetText("")
		report(exchangeNote, true, "")
	end), L["Clears the field."])
	exchange:SetScript("OnTextChanged", function(self, userInput)
		if userInput ~= false then view.exchangeEdited = true end
		local text = self:GetText() or ""
		view.importButton:SetEnabled(text:find("%S") ~= nil)
		view.clearButton:SetEnabled(text ~= "")
		exchangeNote:SetText("")
	end)
	view.importButton:SetEnabled(false)
	view.clearButton:SetEnabled(false)
	view.refreshProfiles = refreshProfiles

	window.view = view
	window:SetScript("OnShow", function(self)
		self:Raise()
		showPage()
		if not (ns.db.firstLook and C_Timer and C_Timer.After) then tour.welcome() end
	end)
	window:SetScript("OnHide", function()
		if ns.Proc.panel then ns.Proc.panel:Hide() end
		tour.stop()
		ns.stopSample()
		if skin.menu then skin.menu:Hide() end
		ns.setMoving(nil)
		ns.flushScheduledBuilds()
		-- gibt die Totem-Leiste wieder frei, falls ihre Seite offen war
		if totemFrame and totemFrame:IsShown() then totemFrame:Hide() end
	end)
	return window
end

-- relocate: Textur-Auswahl auf die Seite mit der gewählten Textur blättern
function ns.RefreshOptions(relocate)
	if not frame or not frame:IsShown() then return end
	if activePage=="studio" and pages.studio.profileChanged then activePage="alerts"; showPage();return end
	-- Nach dem Laden eines Profils kann der gewählte eigene Alarm verschwunden sein.
	if selected and ns.alerts[selected.key] ~= selected then selected = ns.alerts[1] end
	if activePage == "profiles" and view.refreshProfiles then view.refreshProfiles() end
	if view.refreshLayers then view.refreshLayers() end
	if relocate then browser.relocate = true end
	if activePage == "alerts" and activeTab == "look" and browser.relocate then
		browser.relocate = nil
		locateSelection()
	end
	refreshSidebar()
	if view.graphicTarget then view.refreshArt(relocate);return end
	if activePage=="studio" or activePage=="create" then return end
	local kind = selected.def.kind
	if view.studio then
		local w=pages.studio
		local pending=w and w.dirty and w.draft and w.draft.classic==selected.key and w.draft.class==ns.StudioUI.class()
		local tr=ns.Studio.L
		view.studio:SetText(tr("Advanced","Erweitert")..(pending and " |cffffcc66*|r" or ""))
		view.studio.tipBody=pending and tr("Resume your unsaved draft.","Ungespeicherten Entwurf weiterbearbeiten.")
			or tr("Edit advanced rules. The original remains available after saving.","Erweiterte Regeln bearbeiten. Die ursprünglichen Einstellungen bleiben wiederherstellbar.")
	end
	view.title:SetText(selected.def.title)
	view.kind:SetText(ns.KIND_NAMES[kind] or "")
	local description = describe(selected)
	view.desc:SetText(description)
	local state = alertState(selected)
	local color = STATE_COLORS[state]
	view.infoLabel:SetTextColor(math.max(0.65, color[1]), math.max(0.65, color[2]), math.max(0.65, color[3]))
	view.info.tipTitle = selected.def.title
	view.info.tipBody = STATE_TEXT[state] .. (description ~= "" and "\n\n" .. description or "")
	view.infoHint.tipTitle, view.infoHint.tipBody = view.info.tipTitle, view.info.tipBody
	if activePage=="alerts" and activeTab=="home" then view.tabFrames.home.paint() end
	local effects=view.tabFrames.effects
	if activePage=="alerts" and activeTab=="effects" then
		ns.Proc.open(selected,"display",changed,effects)
	elseif effects.editor then effects.editor:Hide() end
	for _, button in ipairs(view.tabs) do
		button:SetShown(activeTab~="home")
		local chosen = button.tabKey == activeTab
		markChosen(button, chosen) -- der offene Reiter leuchtet und ist unterstrichen
		button.underline:SetShown(chosen)
		view.tabFrames[button.tabKey]:SetShown(chosen)
	end
	for _, widget in ipairs(widgets) do
		local visible = (widget.kind == nil or widget.kind == kind) and widget.hideFor ~= kind
			and (widget.visibleIf == nil or widget.visibleIf())
		if widget.kind ~= nil or widget.hideFor ~= nil or widget.visibleIf ~= nil then
			widget:SetShown(visible)
			if widget.label then widget.label:SetShown(visible) end
		end
		if visible and widget.Refresh then widget:Refresh() end
	end
	-- Erst jetzt steht fest, was zu sehen ist: die fließenden Spalten rücken nach.
	for _, flow in ipairs(view.flows or {}) do flow:arrange() end
end

-- Wählt einen Alarm im Fenster aus, zum Beispiel nach dem Anlegen oder Löschen.
function ns.SelectAlert(alert, tab)
	if view.resetSearch and (view.query ~= "" or view.enabledOnly ~= nil) then view.resetSearch() end
	if tab then activeTab = tab end -- ein neuer eigener Alarm braucht zuerst seinen Zauber
	if tab=="home" and view.tabFrames then view.tabFrames.home.reset() end
	if selected ~= nil or frame then selectAlert(alert) end
end

function ns.ToggleOptions(forceShow)
	if not ns.db then return end
	selected = selected or ns.alerts[1]
	frame = frame or createFrame()
	-- eingeklappt: wieder aufklappen
	if frame.mini then frame.mini:Hide() end
	if forceShow or not frame:IsShown() then
		if forceShow then activePage = "alerts" end
		if frame:IsShown() then showPage() else frame:Show() end
		if ns.db.firstLook and C_Timer and C_Timer.After then ns.Proc.welcome();return end
		tour.welcome()
		if not tour.active and ns.NewsPending and ns.NewsPending() then
			-- 2.79.13: beim ersten Öffnen nach einem Update kurz sagen, was es Neues gibt
			ns.ShowNews()
		end
	else
		frame:Hide()
	end
end

-------------------------------------------------------------------------------
-- Seite für die Totem-Leiste
-------------------------------------------------------------------------------

local TOTEM_FRAME_NAME = "ShamanAlertsTotemOptionsFrame"
local totemWidgets = {}

function createTotemFrame(parent)
	local totems = ns.Totems
	local function t() return totems.settings end
	local window = CreateFrame("Frame", TOTEM_FRAME_NAME, parent)
	window:Hide()
	window:SetSize(690, 600) -- links die Leiste, rechts die Abklingzeiten
	window:SetPoint("TOPLEFT", parent, "TOPLEFT", CONTENT_X - 16, -26)
	addText(window, L["Totem bar"], skin.font("GameFontNormalLarge"), 16, -10)

	local previous = sink
	sink = { list = totemWidgets, changed = totems.Apply }

	-- Linke Spalte: die Leiste selbst
	addHeader(window, L["Appearance"], 16, -36, 318)
	addCheck(window, L["Show totem bar"], 16, -58,
		function() return t().enabled end,
		function(value)
			t().enabled = value
			totems.Apply()
		end)

	local styleButton = addButton(window, "", 296, 16, -88, function()
		t().style = t().style == "icons" and "bars" or "icons"
		totems.Apply()
		ns.RefreshTotemOptions()
	end)
	styleButton.Refresh = function(self) self:SetText(L["Display: "] .. totems.STYLE_NAMES[t().style]) end
	totemWidgets[#totemWidgets + 1] = styleButton
	addDropdown(styleButton, function() return { { "icons", totems.STYLE_NAMES.icons }, { "bars", totems.STYLE_NAMES.bars } } end,
		function() return t().style end,
		function(key)
			t().style = key
			totems.Apply()
			ns.RefreshTotemOptions()
		end)

	local growthButton = addButton(window, "", 296, 16, -116, function()
		local index = 1
		for position, key in ipairs(totems.GROWTH_ORDER) do
			if key == t().growth then index = position end
		end
		t().growth = totems.GROWTH_ORDER[index % #totems.GROWTH_ORDER + 1]
		totems.Apply()
		ns.RefreshTotemOptions()
	end)
	growthButton.Refresh = function(self) self:SetText(L["Direction: "] .. totems.GROWTH_NAMES[t().growth]) end
	addDropdown(growthButton, choicesOf(totems.GROWTH_ORDER, totems.GROWTH_NAMES),
		function() return t().growth end,
		function(key)
			t().growth = key
			totems.Apply()
			ns.RefreshTotemOptions()
		end)
	totemWidgets[#totemWidgets + 1] = growthButton

	addSlider(window, "TotemSize", L["Icon size"], 20, -168, 16, 80, 2,
		function(value) return ("%d"):format(value) end,
		function() return t().iconSize end,
		function(value) t().iconSize = value end)
	addSlider(window, "TotemSpacing", L["Spacing of the slots"], 20, -214, 0, 40, 1,
		function(value) return ("%d"):format(value) end,
		function() return t().spacing end,
		function(value) t().spacing = value end)
	addSlider(window, "TotemBarWidth", L["Bar width"], 20, -260, 40, 400, 10,
		function(value) return ("%d"):format(value) end,
		function() return t().barWidth end,
		function(value) t().barWidth = value end)
	addSlider(window, "TotemAlpha", L["Opacity"], 20, -306, 10, 100, 5,
		function(value) return ("%d %%"):format(value) end,
		function() return math.floor(t().alpha * 100 + 0.5) end,
		function(value) t().alpha = value / 100 end)
	addSlider(window, "TotemFontSize", L["Font size of the totem bar"], 20, -352, 6, 32, 1,
		function(value) return ("%d"):format(value) end,
		function() return t().fontSize end,
		function(value) t().fontSize = value end)

	addCheck(window, L["Show totem names"], 16, -378,
		function() return t().showNames end,
		function(value)
			t().showNames = value
			totems.Apply()
		end)
	addCheck(window, L["Show empty slots"], 16, -402,
		function() return t().showEmpty end,
		function(value)
			t().showEmpty = value
			totems.Apply()
		end)

	tip(addCheck(window, L["Lock position"], 16, -426,
		function() return t().locked end,
		function(value)
			t().locked = value
			totems.Apply()
			ns.RefreshTotemOptions()
		end), L["Unlocked, the totem bar can be dragged with the mouse at any time. Locked, only while this page is open."])
	local position = addText(window, "", nil, 18, -456, 310)
	position.Refresh = function(self)
		local text = t().locked and L["Position X %d, Y %d. While this page is open the bar shows examples and can be dragged with the mouse."]
			or L["Position X %d, Y %d. The bar can be dragged with the mouse. While this page is open it shows examples."]
		self:SetText(text:format(t().x, t().y))
	end
	totemWidgets[#totemWidgets + 1] = position

	local resetBar = addButton(window, L["Reset"], 120, 16, -492, function()
		confirm(L["Reset the entire bar for %s, including its spells and position?"]:format(L["Totem bar"]), function()
			totems.Reset()
			ns.RefreshTotemOptions()
		end)
	end)

	tip(addCheck(window, L["Mark duplicates in red"], 150, -492,
		function() return t().markDuplicates end,
		function(value)
			t().markDuplicates = value
			totems.Apply()
		end), L["Highlights your totem when another shaman in your party casts the same one. Estimated duration. Excludes Grounding, Earthbind and Tremor."])

	-- Rechte Spalte: Abklingzeiten wichtiger Totems als Symbole an der Leiste
	local COLUMN = 356
	addHeader(window, L["Cooldowns at the bar"], COLUMN, -36, 318)
	addCheck(window, L["Show spell cooldowns at the bar"], COLUMN, -58,
		function() return t().cooldowns end,
		function(value)
			t().cooldowns = value
			totems.Apply()
			ns.RefreshTotemOptions()
		end)
	addCheck(window, L["Show hotkeys on the icons"], COLUMN, -82,
		function() return t().hotkeys end,
		function(value)
			t().hotkeys = value
			totems.Apply()
			ns.RefreshTotemOptions()
		end)
	local sideButton = addButton(window, "", 318, COLUMN, -114, function()
		local index = 1
		for position, key in ipairs(totems.CD_SIDE_ORDER) do
			if key == t().cdSide then index = position end
		end
		t().cdSide = totems.CD_SIDE_ORDER[index % #totems.CD_SIDE_ORDER + 1]
		totems.Apply()
		ns.RefreshTotemOptions()
	end)
	sideButton.Refresh = function(self) self:SetText(L["Place: "] .. totems.CD_SIDE_NAMES[t().cdSide]) end
	addDropdown(sideButton, choicesOf(totems.CD_SIDE_ORDER, totems.CD_SIDE_NAMES),
		function() return t().cdSide end,
		function(key)
			t().cdSide = key
			totems.Apply()
			ns.RefreshTotemOptions()
		end)
	totemWidgets[#totemWidgets + 1] = sideButton
	addSlider(window, "TotemCooldownSize", L["Size of the icons"], COLUMN + 4, -166, 12, 60, 2,
		function(value) return ("%d"):format(value) end,
		function() return t().cdSize end,
		function(value) t().cdSize = value end)
	addSlider(window, "TotemHotkeySize", L["Font size of the keys"], COLUMN + 4, -212, 0, 32, 1,
		function(value) return value < 6 and L["automatic"] or ("%d"):format(value) end,
		function() return t().hotkeySize or 0 end,
		function(value) t().hotkeySize = value < 6 and 0 or value end)
	-- Reihen: wie viele Symbole nebeneinander stehen, ihr Abstand, Gegenstände in eigener Reihe
	local perRowSlider = tip(addSlider(window, "TotemCdPerRow", L["Icons per row"], COLUMN + 4, -258, 0, 12, 1,
		function(value) return value < 1 and L["all in one"] or ("%d"):format(value) end,
		function() return t().cdPerRow or 0 end,
		function(value) t().cdPerRow = value end),
		L["After this many icons a new row begins. \"All in one\" keeps a single row. Every row is centred by itself."])
	perRowSlider:SetWidth(150)
	local gapSlider = tip(addSlider(window, "TotemCdGap", L["Spacing of the icons"], COLUMN + 166, -258, 0, 20, 1,
		function(value) return ("%d"):format(value) end,
		function() return t().cdGap or 4 end,
		function(value) t().cdGap = value end),
		L["The distance between the icons and between the rows."])
	gapSlider:SetWidth(150)
	local itemRowCheck = tip(addCheck(window, L["Items in a row of their own"], COLUMN, -280,
		function() return t().cdItemRow end,
		function(value)
			t().cdItemRow = value
			totems.Apply()
			ns.RefreshTotemOptions()
		end), L["Trinkets, potions and stones begin a new row behind the spells."])

	-- Die Zauber der Leiste als Symbole zum Anklicken. Die hellen stehen in der
	-- Leiste, in ihrer Reihenfolge; die blassen dahinter bietet die Klasse noch an.
	local PICK, PICK_GAP, PICK_COLUMNS = 30, 5, 9
	local spellsLabel = addText(window, L["Spells in the bar: click to add or remove, right-click to move forward."], nil, COLUMN + 2, -314, 316)
	local picker = CreateFrame("Frame", nil, window)
	picker:SetPoint("TOPLEFT", window, "TOPLEFT", COLUMN + 4, -346)
	picker:SetSize(316, PICK)
	picker.buttons = {}
	local perPage = PICK_COLUMNS * 3
	picker.page = 1
	local function turnPage(delta)
		picker.page = picker.page + delta
		picker:Refresh()
	end
	picker.previous = addButton(window, "<", 28, 0, 0, function() turnPage(-1) end)
	picker.next = addButton(window, ">", 28, 0, 0, function() turnPage(1) end)
	picker.counter = addText(window, "", nil, 0, 0)
	picker.previous:ClearAllPoints()
	picker.next:ClearAllPoints()
	picker.counter:ClearAllPoints()
	picker.previous:SetPoint("TOPLEFT", picker, "BOTTOMLEFT", 0, -6)
	picker.next:SetPoint("TOPRIGHT", picker, "BOTTOMRIGHT", -4, -6)
	picker.counter:SetPoint("TOP", picker, "BOTTOM", 0, -10)
	local function showPick(self)
		local entry = self.entry
		if not (entry and GameTooltip) then return hideTooltip() end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(entry.name, 1, 0.82, 0)
		GameTooltip:AddLine(entry.active and L["In the bar. Left click removes it, right click moves it one place forward."]
			or L["Not in the bar. Click to add it."], 1, 1, 1, true)
		if entry.active then
			GameTooltip:AddLine(L["Shift + right-click moves it one place back."], 0.8, 0.8, 0.8, true)
		end
		if entry.missing then
			GameTooltip:AddLine(L["Not there right now. It appears in the bar as soon as you wear or carry it."], 0.7, 0.7, 0.7, true)
		end
		if entry.known == false then
			GameTooltip:AddLine(L["Your character does not know this spell. It appears in the bar once learned."], 1, 0.4, 0.4, true)
		end
		GameTooltip:Show()
	end
	local function pickButton(index)
		local button = picker.buttons[index]
		if button then return button end
		button = CreateFrame("Button", nil, picker)
		button:SetSize(PICK, PICK)
		button:SetPoint("TOPLEFT", picker, "TOPLEFT", ((index - 1) % PICK_COLUMNS) * (PICK + PICK_GAP), -math.floor((index - 1) / PICK_COLUMNS) * (PICK + PICK_GAP))
		if button.RegisterForClicks then button:RegisterForClicks("LeftButtonUp", "RightButtonUp") end
		button.border = button:CreateTexture(nil, "BACKGROUND")
		button.border:SetPoint("TOPLEFT", button, "TOPLEFT", -2, 2)
		button.border:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 2, -2)
		button.icon = button:CreateTexture(nil, "ARTWORK")
		button.icon:SetAllPoints(button)
		button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		button.spellPick = true
		button:SetScript("OnClick", function(self, mouse)
			local entry = self.entry
			if not entry then return end
			if mouse == "RightButton" then
				if entry.active then
					local delta = IsShiftKeyDown and IsShiftKeyDown() and 1 or -1
					local target = (picker.page - 1) * perPage + index + delta
					if target >= 1 and target <= picker.activeCount then
						picker.page = math.ceil(target / perPage)
						totems.MoveSpell(entry.key, delta)
					end
				end
			else
				totems.ToggleSpell(entry.key)
			end
			-- Unter der Maus liegt jetzt womöglich ein anderer Zauber.
			if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(self) then showPick(self) end
		end)
		button:SetScript("OnEnter", showPick)
		button:SetScript("OnLeave", hideTooltip)
		picker.buttons[index] = button
		return button
	end
	picker.Refresh = function(self)
		if self.owner ~= t() then
			self.owner, self.page = t(), 1
			self.input:SetText("")
			self.input:ClearFocus()
		end
		local list = totems.SpellChoices()
		local pages = math.max(1, math.ceil(#list / perPage))
		self.page = math.max(1, math.min(self.page, pages))
		self.previous:SetShown(pages > 1)
		self.next:SetShown(pages > 1)
		self.counter:SetShown(pages > 1)
		self.previous:SetEnabled(self.page > 1)
		self.next:SetEnabled(self.page < pages)
		self.counter:SetText(L["Page %d/%d"]:format(self.page, pages))
		self.undo:SetEnabled(totems.CanUndoSpells())
		self.activeCount = 0
		for _, entry in ipairs(list) do
			if entry.active then self.activeCount = self.activeCount + 1 end
		end
		local offset = (self.page - 1) * perPage
		local visible = math.min(perPage, #list - offset)
		for index = 1, visible do
			local entry = list[offset + index]
			local button = pickButton(index)
			button.entry = entry
			button.icon:SetTexture(entry.icon)
			if button.icon.SetDesaturated then button.icon:SetDesaturated(not entry.active) end
			button.icon:SetAlpha(entry.active and 1 or 0.4)
			if not entry.active then
				button.border:SetColorTexture(0, 0, 0, 0.5)
			elseif entry.known == false then
				button.border:SetColorTexture(0.9, 0.25, 0.25, 1) -- gewählt, aber nicht im Zauberbuch
			else
				button.border:SetColorTexture(skin.accent(1))
			end
			button:Show()
		end
		for index = visible + 1, #self.buttons do
			self.buttons[index].entry = nil
			self.buttons[index]:Hide()
		end
		self.count = #list
		self:SetHeight(math.max(1, math.ceil(visible / PICK_COLUMNS)) * (PICK + PICK_GAP) - PICK_GAP)
		self.addLabel:ClearAllPoints()
		self.addLabel:SetPoint("TOPLEFT", self, "BOTTOMLEFT", -2, pages > 1 and -36 or -12)
	end
	totemWidgets[#totemWidgets + 1] = picker
	view.spellPicker = picker

	-- Was nicht zur Auswahl steht, lässt sich weiter mit Namen oder ID ergänzen.
	local addLabel = addText(window, L["Another spell (name or ID), Enter adds it:"], nil, 0, 0, 316)
	picker.addLabel = addLabel
	local spellBox = addEditBox(window, 196, 0, 0, function(self, text)
		if text ~= "" then totems.AddSpells(text) end
		self:SetText("")
	end)
	spellBox:ClearAllPoints()
	spellBox:SetPoint("TOPLEFT", addLabel, "BOTTOMLEFT", 6, -4)
	spellBox.spellAdd = true
	picker.input = spellBox
	spellBox:SetScript("OnReceiveDrag", function()
		local id = view.cursorSpell()
		if not id or not ns.quickSpell(id) then return end
		totems.AddSpells(tostring(id))
		if ClearCursor then ClearCursor() end
	end)
	picker.undo = tip(addButton(window, L["Undo"], 144, 0, 0, function()
		totems.UndoSpells()
	end), L["Undo the last change to spells or items on this bar. Keeps up to ten changes per class until reload."])
	picker.undo:ClearAllPoints()
	picker.undo:SetPoint("LEFT", resetBar, "RIGHT", 8, 0)
	local presetButton = tip(addButton(window, L["Preset"], 104, 0, 0, function()
		picker.page = 1
		totems.PresetSpells()
		picker:Refresh()
	end),
		L["Fills in the suggested cooldowns of this class. The bar starts empty."])
	presetButton:ClearAllPoints()
	presetButton:SetPoint("LEFT", spellBox, "RIGHT", 8, 0)
	local known = addText(window, "", nil, 0, 0, 316)
	known:ClearAllPoints()
	known:SetPoint("TOPLEFT", addLabel, "BOTTOMLEFT", 0, -32)
	known.Refresh = function(self)
		if picker.activeCount > PICK_COLUMNS then self:SetText(L["Selected for the bar: %d"]:format(picker.activeCount))
		else self:SetText(L["Found in your spellbook: "] .. totems.CooldownSummary() .. ".") end
	end
	totemWidgets[#totemWidgets + 1] = known
	local info = addText(window, L["Only spells your character knows are shown. A bright icon means ready, a gray one with a number is still cooling down. The row hangs on the totem bar and moves with it."], skin.font("GameFontDisableSmall"), 0, 0, 316)
	info:ClearAllPoints()
	info:SetPoint("TOPLEFT", known, "BOTTOMLEFT", 0, -10)

	sink = previous
	window:SetScript("OnShow", function()
		ns.RefreshTotemOptions()
		totems.SetUnlocked(true)
	end)
	window:SetScript("OnHide", function() spellBox:ClearFocus(); spellBox:SetText(""); totems.SetUnlocked(false) end)
	return window
end

function ns.RefreshTotemOptions()
	if not totemFrame or not totemFrame:IsShown() then return end
	for _, widget in ipairs(totemWidgets) do
		if widget.Refresh then widget:Refresh() end
	end
end

-- Öffnet das Fenster auf der Seite der Totem-Leiste. Steht sie schon offen,
-- schließt der Aufruf das Fenster.
function ns.ToggleTotemOptions(forceShow)
	if not (ns.db and ns.Totems and ns.Totems.settings) then return end
	local open = frame and frame:IsShown() and activePage == "totems" and totemFrame and totemFrame:IsShown()
	if open and not forceShow then return frame:Hide() end
	selected = selected or ns.alerts[1]
	frame = frame or createFrame()
	if frame.mini then frame.mini:Hide() end
	activePage = "totems"
	if frame:IsShown() then showPage() else frame:Show() end
end

-- Öffnet das Fenster auf einer bestimmten Seite: "alerts", "totems",
-- "general", "profiles" oder "help". action "export" füllt dort gleich das Austausch-Feld.
function ns.ShowOptionsPage(key, action)
	if not ns.db then return end
	if key == "totems" then return ns.ToggleTotemOptions(true) end
	selected = selected or ns.alerts[1]
	frame = frame or createFrame()
	if frame.mini then frame.mini:Hide() end
	activePage = pages[key] and key or "alerts"
	if frame:IsShown() then showPage() else frame:Show() end
	if action == "export" and activePage == "profiles" and view.exportNow then view.exportNow() end
end

-- Symbol im Addon-Menü an der Minimap (siehe .toc)
function ShamanAlerts_OnAddonCompartmentClick()
	ns.ToggleOptions()
end

-- Eintrag unter Optionen > AddOns, der das Fenster öffnet
do
	local panel = CreateFrame("Frame")
	panel.name = "ShamanAlerts"
	local logo = panel:CreateTexture(nil, "ARTWORK")
	logo:SetSize(48, 48)
	logo:SetPoint("TOPLEFT", panel, "TOPLEFT", 16, -16)
	logo:SetTexture("Interface\\AddOns\\ShamanAlerts\\Media\\icon.png")
	local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 12, -4)
	title:SetText("ShamanAlerts")
	local versionText = panel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
	versionText:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
	local number = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version")
	versionText:SetText(L["Version "] .. tostring(number or "?") .. "  ·  /sha")
	local text = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	text:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -14)
	text:SetJustifyH("LEFT")
	text:SetWidth(560)
	if text.SetWordWrap then text:SetWordWrap(true) end
	text:SetText(L["Alerts around your character for shamans: Maelstrom Weapon, the shocks, Stormstrike, shield, weapon enchant and more, plus a totem bar and your own alerts. Everything else is set in the window of the addon."])
	local panelButtons = {}
	local function panelButton(label, x, y, onClick)
		local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
		button:SetSize(200, 24)
		button:SetPoint("TOPLEFT", text, "BOTTOMLEFT", x, y)
		button:SetText(label)
		button:SetScript("OnClick", onClick)
		panelButtons[#panelButtons + 1] = button
		return button
	end
	local open = panelButton(L["Set up alerts"], 0, -16, function() ns.ToggleOptions(true) end)
	panelButton(L["Totem bar"], 208, -16, function() ns.ShowOptionsPage("totems") end)
	panelButton(L["Profiles & sharing"], 0, -46, function() ns.ShowOptionsPage("profiles") end)
	panelButton(L["Help & diagnostics"], 208, -46, function() ns.ShowOptionsPage("help") end)
	panelButton(L["Supplies"], 416, -16, function() ns.ShowOptionsPage("supplies") end)
	panelButton(L["What's new?"], 416, -46, function() ns.ShowNews(true) end)
	local minimapCheck = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
	minimapCheck:SetSize(24, 24)
	minimapCheck:SetPoint("TOPLEFT", text, "BOTTOMLEFT", -2, -84)
	local minimapLabel = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	minimapLabel:SetPoint("LEFT", minimapCheck, "RIGHT", 2, 0)
	minimapLabel:SetText(L["Show minimap button"])
	minimapCheck:SetScript("OnClick", function(self)
		if ns.Minimap then ns.Minimap.SetShown(self:GetChecked() and true or false) end
		ns.RefreshOptions()
	end)
	panel:SetScript("OnShow", function()
		minimapCheck:SetChecked(ns.Minimap ~= nil and ns.Minimap.IsShown())
	end)
	ns.settingsPanel = { panel = panel, open = open, buttons = panelButtons, minimap = minimapCheck }

	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
		local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, panel, "ShamanAlerts")
		if ok and category then pcall(Settings.RegisterAddOnCategory, category) end
	end
end

-------------------------------------------------------------------------------
-- Einkaufsfenster für die Raid-Verbrauchsgüter (2.79.10): was man kauft, mit Symbol und Preis; was man farmt,
-- mit dem Ersatz aus dem Auktionshaus; was die Auswahl überflüssig macht. Der Tooltip jeder Zeile zeigt den
-- Gegenstand und darunter, warum er dasteht. Die Daten liefert Supplies.Shopping.
-------------------------------------------------------------------------------
do
	local NAME = "ShamanAlertsShoppingFrame"
	local WIDTH, ROW, FARM_ROW, VIEW = 470, 24, 38, 520
	local window, view
	local shownClass, shownSpec

	local function itemIcon(id)
		local lookup = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
		if lookup then
			local ok, icon = pcall(lookup, id)
			if ok and icon then return icon end
		end
		return "Interface\\Icons\\INV_Misc_QuestionMark"
	end

	local function specTitle(key)
		return (ns.SPEC_NAMES and ns.SPEC_NAMES[key]) or (ns.ALL_SPEC_NAMES and ns.ALL_SPEC_NAMES[key]) or key
	end

	-- Tooltip einer Zeile: der Gegenstand, wie das Spiel ihn zeigt, darunter die Lage auf der Liste
	local function showTip(row)
		local entry = row.entry
		if not (entry and GameTooltip) then return end
		GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
		local shown = false
		if GameTooltip.SetItemByID then shown = pcall(GameTooltip.SetItemByID, GameTooltip, entry.buy) end
		if not shown and GameTooltip.SetHyperlink then shown = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. entry.buy) end
		if not shown then GameTooltip:SetText(ns.Supplies.ShoppingName(entry.buy)) end
		local S = ns.Supplies
		GameTooltip:AddLine(" ")
		if entry.bound then
			GameTooltip:AddLine(entry.source or L["bound to you, no source on record."], 1, 0.82, 0, true)
			local alt = entry.alt
			if alt and alt.gives and alt.gives ~= alt.of then
				GameTooltip:AddLine((L["Or buy %s for %s: it gives %d instead of %d and is on the list."]):format(S.ShoppingName(alt.id), S.Coins(alt.price), alt.gives, alt.of), 0.7, 0.9, 1, true)
			elseif alt and not alt.price then
				GameTooltip:AddLine((L["Or buy %s: it does the same and is on the list. Its price is not known yet."]):format(S.ShoppingName(alt.id)), 0.7, 0.9, 1, true)
			elseif alt then
				GameTooltip:AddLine((L["Or buy %s for %s: it does the same and is on the list."]):format(S.ShoppingName(alt.id), S.Coins(alt.price)), 0.7, 0.9, 1, true)
			end
		else
			GameTooltip:AddLine((L["Auction house: %s"]):format(entry.price and S.Coins(entry.price) or L["no price known"]), 1, 1, 1)
			if entry.price and entry.missing > 0 then
				GameTooltip:AddLine(("%d × %s = %s"):format(entry.missing, S.Coins(entry.price),
					S.Coins(entry.missing * entry.price)), 0.6, 1, 0.6, true)
			end
			if entry.instead then GameTooltip:AddLine((L["(cheaper than %s)"]):format(S.RaidName(entry.instead)), 0.6, 1, 0.6, true) end
			if entry.extra then GameTooltip:AddLine(L["(covers the same for less)"], 0.6, 1, 0.6, true) end
			if not entry.price and entry.source then GameTooltip:AddLine(entry.source, 1, 0.82, 0, true) end
		end
		GameTooltip:AddLine((L["For the raid night: %d, in your bags: %d."]):format(entry.need, entry.have), 0.8, 0.8, 0.8, true)
		GameTooltip:AddLine(S.RaidNeedText(entry.buy), 0.8, 0.8, 0.8, true)
		GameTooltip:Show()
	end

	local function makeRow(index)
		local row = CreateFrame("Button", nil, view.content)
		row:SetSize(WIDTH - 36, ROW)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(20, 20)
		row.icon:SetPoint("TOPLEFT", row, "TOPLEFT", 2, -2)
		row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		row.name = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlight"))
		row.name:SetPoint("TOPLEFT", row, "TOPLEFT", 28, -5)
		row.name:SetJustifyH("LEFT")
		-- Der Bestand bleibt auch bei langen Namen vollständig sichtbar.
		row.name:SetWidth(WIDTH - 36 - 28 - 212)
		row.stock = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlightSmall"))
		row.stock:SetPoint("TOPRIGHT", row, "TOPRIGHT", -146, -6)
		row.stock:SetJustifyH("RIGHT")
		row.stock:SetWidth(62)
		row.stock:SetWordWrap(false)
		if row.name.SetWordWrap then row.name:SetWordWrap(false) end
		row.price = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlightSmall"))
		row.price:SetPoint("TOPRIGHT", row, "TOPRIGHT", -4, -6)
		row.price:SetJustifyH("RIGHT")
		row.price:SetWidth(136)
		row.price:SetWordWrap(false)
		row.note = row:CreateFontString(nil, "ARTWORK", skin.font("GameFontDisableSmall"))
		row.note:SetPoint("TOPLEFT", row, "TOPLEFT", 28, -21)
		row.note:SetJustifyH("LEFT")
		row.note:SetWidth(WIDTH - 36 - 32)
		if row.note.SetWordWrap then row.note:SetWordWrap(false) end
		local glow = row:CreateTexture(nil, "HIGHLIGHT")
		glow:SetAllPoints(row)
		glow:SetColorTexture(1, 1, 1, 0.06)
		row:SetScript("OnEnter", showTip)
		row:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
		view.rows[index] = row
		return row
	end

	local function makeHeader(index)
		local text = view.content:CreateFontString(nil, "ARTWORK", skin.font("GameFontNormal"))
		text:SetJustifyH("LEFT")
		view.headers[index] = text
		return text
	end

	local function refresh()
		if not (window and window:IsShown()) then return end
		local S = ns.Supplies
		-- die Spezialisierungen zur Wahl: ansehen, was eine andere braucht, ohne umzuskillen
		local played = (shownClass == nil or shownClass == (ns.state and ns.state.class)) and ns.currentSpec and ns.currentSpec() or nil
		local specs = S.RaidSpecs(shownClass)
		local chosen = shownSpec
		if chosen then
			local known = false
			for _, key in ipairs(specs) do known = known or key == chosen end
			if not known then chosen, shownSpec = nil, nil end
		end
		local shownAs = chosen or played
		local top = #specs > 1 and 28 or 0
		for index, key in ipairs(#specs > 1 and specs or {}) do
			local button = view.specs[index]
			if not button then
				button = tip(addButton(window, "", 100, 0, 0, function(self)
					shownSpec = self.spec
					view.scroll:SetVerticalScroll(0)
					ns.RefreshShopping()
				end), L["Shows what this specialization needs, without changing anything else: for when you respec for a boss. Alerts, the bag warning and the buff bar keep following what you play."], "")
				view.specs[index] = button
			end
			local width = math.floor((WIDTH - 20 - (#specs - 1) * 4) / #specs)
			button.spec = key
			button.tipTitle = specTitle(key)
			button:SetWidth(width)
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", window, "TOPLEFT", 10 + (index - 1) * (width + 4), -30)
			button:SetText(specTitle(key) .. (key == played and " •" or ""))
			markChosen(button, key == shownAs)
			button:Show()
		end
		for index = (#specs > 1 and #specs or 0) + 1, #view.specs do view.specs[index]:Hide() end
		view.scroll:ClearAllPoints()
		view.scroll:SetPoint("TOPLEFT", window, "TOPLEFT", 10, -32 - top)
		for _, slider in ipairs(view.sliders) do slider:Refresh() end
		local entries, total, unpriced, dropped, evening = S.Shopping(shownClass, chosen)
		local buy, farm, canBuy, missing = {}, {}, false, 0
		for _, entry in ipairs(entries) do
			if entry.missing > 0 then
				missing = missing + 1
				if not entry.bound or entry.alt then canBuy = true end
			end
			if not view.hideStocked or entry.missing > 0 then
				local list = (entry.bound or (not entry.price and entry.source)) and farm or buy
				list[#list + 1] = entry
			end
		end
		local y, used, heads = 0, 0, 0
		local function header(text)
			heads = heads + 1
			local line = view.headers[heads] or makeHeader(heads)
			line:ClearAllPoints()
			line:SetPoint("TOPLEFT", view.content, "TOPLEFT", 2, -y - 4)
			line:SetText(text)
			line:Show()
			y = y + 24
		end
		local function place(entry, farmed)
			used = used + 1
			local row = view.rows[used] or makeRow(used)
			row.entry, row.farmed = entry, farmed
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", view.content, "TOPLEFT", 0, -y)
			row.icon:SetTexture(itemIcon(entry.buy))
			row.name:SetText(S.ShoppingName(entry.buy))
			row.stock:SetText(entry.have .. "/" .. entry.need)
			if entry.missing == 0 then row.stock:SetTextColor(0.35, 1, 0.4)
			else row.stock:SetTextColor(1, 0.82, 0.4) end
			local note, height = "", ROW
			if farmed then
				row.price:SetText(entry.missing == 0 and ("|cff40ff40" .. L["enough"] .. "|r") or (entry.bound and ("|cffffd100" .. entry.missing .. " × " .. L["farm"] .. "|r") or ("|cff9d9d9d" .. entry.missing .. " × " .. L["no price known"] .. "|r")))
				local alt = entry.alt
				if alt then
					note = "→ " .. S.ShoppingName(alt.id) .. (alt.gives and alt.gives ~= alt.of and ("  " .. alt.gives .. " / " .. alt.of) or "") .. "  " .. (alt.price and S.Coins(alt.price) or L["no price known"])
				end
				height = FARM_ROW
			else
				row.price:SetText(entry.missing == 0 and ("|cff40ff40" .. L["enough"] .. "|r") or (entry.missing .. " × " .. (entry.price and S.Coins(entry.price) or ("|cff9d9d9d" .. L["no price known"] .. "|r"))))
				if entry.instead then
					note = (L["(cheaper than %s)"]):format(S.RaidName(entry.instead))
				elseif entry.extra then
					note = L["(covers the same for less)"]
				end
				if note ~= "" then height = FARM_ROW end
			end
			row.note:SetText(note)
			row:SetHeight(height)
			row:Show()
			if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(row) then showTip(row) end
			y = y + height
		end
		if #entries > 0 and missing == 0 and view.hideStocked then header(L["Everything is in your bags."]) end
		if #buy > 0 then
			header(L["Buy at the auction house"])
			for _, entry in ipairs(buy) do place(entry, false) end
		end
		if #farm > 0 then
			y = y + 6
			header(L["Farm or fetch, not sold"])
			for _, entry in ipairs(farm) do place(entry, true) end
		end
		for index = used + 1, #view.rows do view.rows[index]:Hide() end
		for index = heads + 1, #view.headers do view.headers[index]:Hide() end
		local names = {}
		for index, id in ipairs(dropped) do names[index] = S.ShoppingName(id) end
		view.dropped:SetText(#names > 0 and (L["Already covered, not needed: %s"]):format(table.concat(names, ", ")) or "")
		if #entries == 0 then
			view.dropped:SetText(S.ShoppingManual() and L["No raid consumables count for this character: tick some under Supplies, Raid consumables."] or L["The sim has no list of raid consumables for this class."])
		end
		-- im Titel, wonach die Liste geht: die Spezialisierung, deren Liste der Sim gilt
		local specName = shownAs and specTitle(shownAs)
		view.title:SetText(L["Raid shopping"] .. (specName and (": " .. specName) or ""))
		view.manual:SetChecked(S.ShoppingManual())
		view.onlyMissing:Refresh()
		view.onlyMissing.label:SetText(("%s  (%d/%d)"):format(L["Only missing items"], missing, #entries))
		local sum = (L["For the raid night: %s"]):format(S.Coins(evening))
		if unpriced > 0 then sum = sum .. "  |cff9d9d9d" .. (L["%d without a known price: scan the auction house with Auctionator."]):format(unpriced) .. "|r" end
		local api = Auctionator and Auctionator.API and Auctionator.API.v1
		local hasAH = api and api.CreateShoppingList and api.ConvertToSearchString
		view.sum:SetText(hasAH and sum or "")
		view.send:SetEnabled(hasAH and canBuy or false)
		view.missing:SetText(hasAH and "" or L["The shopping list needs the addon Auctionator: it is not installed or too old."])
		view.content:SetHeight(math.max(y, 1))
		-- Beim Filtern soll das Fenster nicht unter dem Mauszeiger wegspringen.
		local limit = VIEW - 26 - (window.host and 50 or 0)
		if not view.hideStocked then view.fullHeight = y end
		local visible = math.min(math.max(y, view.fullHeight or 0), limit)
		view.scroll:SetHeight(math.max(visible, 1))
		local offset = view.scroll:GetVerticalScroll() or 0
		if offset > math.max(0, y - visible) then view.scroll:SetVerticalScroll(math.max(0, y - visible)) end
		window:SetHeight(34 + top + visible + 166)
		view.shownSpec, view.top = shownAs, top
		view.count, view.buy, view.farm = used, #buy, #farm
	end

	local function create()
		skin.modern = ns.db ~= nil and ns.db.optionsStyle == "modern"
		if skin.modern then skin.readTheme() end
		skin.face = skin.face or skin.resolveFace()
		window = CreateFrame("Frame", NAME, UIParent)
		skin.window(window)
		window:Hide()
		window:SetSize(WIDTH, 300)
		window:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
		window:SetFrameStrata("DIALOG")
		window:SetToplevel(true)
		window:SetClampedToScreen(true)
		window:EnableMouse(true)
		window:SetMovable(true)
		window:RegisterForDrag("LeftButton")
		window:SetScript("OnDragStart", function(self) if not self.host then self:StartMoving() end end)
		window:SetScript("OnDragStop", window.StopMovingOrSizing)
		if UISpecialFrames then tinsert(UISpecialFrames, NAME) end -- schließt mit Escape
		view = { rows = {}, headers = {}, specs = {}, sliders = {} }
		window.view = view
		view.title = addText(window, L["Raid shopping"], skin.font("GameFontNormal"), 10, -6)
		local scroll = CreateFrame("ScrollFrame", nil, window)
		scroll:SetPoint("TOPLEFT", window, "TOPLEFT", 10, -32)
		scroll:SetSize(WIDTH - 20, VIEW)
		local content = CreateFrame("Frame", nil, scroll)
		content:SetSize(WIDTH - 36, 1)
		scroll:SetScrollChild(content)
		scroll:EnableMouseWheel(true)
		scroll:SetScript("OnMouseWheel", function(self, delta)
			local range = math.max(0, (content:GetHeight() or 0) - (self:GetHeight() or 0))
			local wanted = math.max(0, math.min(range, (self:GetVerticalScroll() or 0) - delta * 48))
			self:SetVerticalScroll(wanted)
		end)
		view.scroll, view.content = scroll, content
		view.dropped = window:CreateFontString(nil, "ARTWORK", skin.font("GameFontDisableSmall"))
		view.dropped:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 12, 132)
		view.dropped:SetWidth(WIDTH - 24)
		view.dropped:SetJustifyH("LEFT")
		if view.dropped.SetWordWrap then view.dropped:SetWordWrap(true) end
		view.sum = window:CreateFontString(nil, "ARTWORK", skin.font("GameFontHighlight"))
		view.sum:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 12, 110)
		view.sum:SetWidth(WIDTH - 24)
		view.sum:SetJustifyH("LEFT")
		view.send = tip(addButton(window, L["Send to Auctionator"], 200, 12, 0, function()
			ns.Supplies.CreateShoppingList(shownClass, true, shownSpec)
		end), L["Creates the shopping list \"ShamanAlerts Raid\" in Auctionator from what stands under \"Buy at the auction house\", plus what can be bought in place of a bound item. An older list of that name is replaced."], L["Send to Auctionator"])
		view.send:ClearAllPoints()
		view.send:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 12, 10)
		view.missing = window:CreateFontString(nil, "ARTWORK", skin.font("GameFontDisableSmall"))
		view.missing:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 12, 110) -- an der Stelle der Summe: ohne Auctionator gibt es keine
		view.missing:SetWidth(WIDTH - 24)
		view.missing:SetJustifyH("LEFT")
		-- Ab Werk geht die Liste nach der Sim; wer will, nimmt stattdessen die eigenen Haken der Taschenwarnung
		view.manual = tip(addCheck(window, L["Only what I ticked"], 0, 0,
			function() return ns.Supplies.ShoppingManual() end,
			function(value)
				ns.Supplies.SetShoppingManual(value)
				ns.RefreshShopping()
			end), L["Without the tick the list takes by itself what the sim uses for your specialization. With it, it takes what you ticked under Supplies, Raid consumables, the same items the bag warning counts."], L["Only what I ticked"])
		view.onlyMissing = addCheck(window, L["Only missing items"], 0, 0,
			function() return view.hideStocked end, function(value)
				view.hideStocked = value
				view.scroll:SetVerticalScroll(0)
				refresh()
			end)
		view.onlyMissing:ClearAllPoints()
		view.onlyMissing:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 12, 78)
		view.manual:ClearAllPoints()
		view.manual:SetPoint("LEFT", view.send, "RIGHT", 14, 0)
		-- 2.79.12: der Raidabend, nach dem sich die Mengen richten
		do
			local keep = sink
			sink = { list = view.sliders, changed = function() ns.RefreshShopping() end }
			local body = L["How long the raid night lasts, how many bosses you fight and how often the raid wipes. From these the window works out how many of each item you need: buffs by how long they last plus one for each wipe (a flask survives death), potions and runes two per try, bombs and dynamite three, everything else one."]
			for index, plan in ipairs({ { "planHours", L["Hours"] }, { "planBosses", L["Bosses"] }, { "planWipes", L["Wipes"] } }) do
				local key = plan[1]
				local slider = tip(addSlider(window, "Shopping" .. key, plan[2], 0, 0, ns.Supplies.PLAN[key][2], ns.Supplies.PLAN[key][3], 1,
					function(value) return tostring(value) end,
					function() return ns.Supplies.RaidPlan(key) end,
					function(value) ns.Supplies.SetRaidPlan(key, value) end), body, plan[2])
				slider:SetWidth(138)
				slider:ClearAllPoints()
				slider:SetPoint("BOTTOMLEFT", window, "BOTTOMLEFT", 14 + (index - 1) * 152, 46)
				view[key] = slider
			end
			sink = keep
		end
		-- Taschen und frisch geladene Gegenstände ändern die Liste
		window:SetScript("OnEvent", function()
			if view.pending then return end
			if C_Timer and C_Timer.After then
				view.pending = true
				C_Timer.After(0.3, function() view.pending = nil refresh() end)
			else
				refresh()
			end
		end)
		window:SetScript("OnShow", function(self)
			pcall(self.RegisterEvent, self, "BAG_UPDATE_DELAYED")
			pcall(self.RegisterEvent, self, "GET_ITEM_INFO_RECEIVED")
		end)
		window:SetScript("OnHide", function(self) pcall(self.UnregisterAllEvents, self) end)
	end

	-- Öffnet das Fenster für die Klasse (ohne Angabe: die des Charakters)
	function ns.ShowShopping(class, spec, host)
		if not (ns.Supplies and ns.Supplies.Shopping) then return end
		if not window then create() end
		skin.dock(window, host)
		shownClass, shownSpec = class, spec
		view.fullHeight = nil
		view.scroll:SetVerticalScroll(0)
		window:Show()
		refresh()
		return window
	end
	ns.RefreshShopping = refresh
end

-------------------------------------------------------------------------------
-- 2.79.11: Einstellungen der Buff-Leiste und das Fenster, das bei einer Mischskillung fragt, was gespielt wird
-------------------------------------------------------------------------------
do
	local function specLabel(key) return (ns.SPEC_NAMES and ns.SPEC_NAMES[key]) or key end
	local function prepareSkin()
		skin.modern = ns.db ~= nil and ns.db.optionsStyle == "modern"
		if skin.modern then skin.readTheme() end
		skin.face = skin.face or skin.resolveFace()
	end

	local function newWindow(name, width, height)
		prepareSkin()
		local window = CreateFrame("Frame", name, UIParent)
		skin.window(window)
		window:Hide()
		window:SetSize(width, height)
		window:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
		window:SetFrameStrata("DIALOG")
		window:SetToplevel(true)
		window:SetClampedToScreen(true)
		window:EnableMouse(true)
		window:SetMovable(true)
		window:RegisterForDrag("LeftButton")
		window:SetScript("OnDragStart", function(self) if not self.host then self:StartMoving() end end)
		window:SetScript("OnDragStop", window.StopMovingOrSizing)
		if UISpecialFrames then tinsert(UISpecialFrames, name) end -- schließt mit Escape
		return window
	end

	-- Einstellungen der Buff-Leiste ---------------------------------------------
	-- The editor borrows the actual gallery and layout panels. Only their draft is writable.
	function view.refreshArt(relocate)
		local target=view.graphicTarget
		if not target then return end
		if browser.advanced=="effects" then
			ns.Proc.open(target,"display",changed,view.tabFrames.effects)
			return
		end
		if relocate and browser.advanced=="look" then locateSelection() end
		local look=browser.advanced=="look"
		for i=look and view.artStart or view.artSplit+1,look and view.artSplit or view.artEnd do
			local widget=widgets[i]
			local visible=(not widget.kind or widget.kind==target.def.kind) and widget.hideFor~=target.def.kind
				and (not widget.visibleIf or widget.visibleIf())
			if widget.kind or widget.hideFor or widget.visibleIf then
				widget:SetShown(visible)
				if widget.label then widget.label:SetShown(visible) end
			end
			if visible and widget.Refresh then widget:Refresh() end
		end
	end
	function view.closeArt()
		if not view.graphicTarget then return end
		hideZoom()
		if skin.menu then skin.menu:Hide() end
		if browser.search then browser.search:ClearFocus() end
		local panel=view.tabFrames[browser.advanced]
		if panel.editor then panel.editor:Hide() end
		panel:Hide()
		panel:ClearAllPoints()
		panel:SetParent(pages.alerts)
		panel:SetPoint("TOPLEFT",pages.alerts,"TOPLEFT",0,-104)
		view.layerTools:Show()
		view.graphicTarget,view.graphicChanged,browser.advanced=nil,nil,nil
		browser.relocate=true
	end
	function view.openArt(host,key,target,fn)
		view.closeArt()
		view.graphicTarget,view.graphicChanged,browser.advanced=target,fn,key
		local panel=view.tabFrames[key]
		panel:ClearAllPoints()
		panel:SetParent(host)
		panel:SetPoint("TOPLEFT",host,"TOPLEFT",0,-55)
		view.layerTools:Hide()
		view.placementHint:Hide()
		for _,b in ipairs({view.shareTool,view.leadTool}) do b:Hide();b.label:Hide() end
		panel:Show()
		view.refreshArt(true)
	end
	ns.StudioUI = { focusPosition=view.focusPosition,tip=tip,artColors=view.artColors,blendRow=view.blendRow, normal=function(alert)
			ns.Studio.Preview(nil)
			selectAlert(alert,true)
		end, openArt=view.openArt,closeArt=view.closeArt,refreshArt=view.refreshArt,text = addText, button = addButton, edit = addEditBox, dropdown = addDropdown, mark = markChosen,
		class = function() return "SHAMAN" end,
		window = function(name)
			if not frame then
				selected=selected or ns.alerts[1]
				frame=createFrame()
			end
			local host = CreateFrame("Frame", name, frame)
			host:SetPoint("TOPLEFT", frame, "TOPLEFT", CONTENT_X, -28)
			host:SetSize(CONTENT_W,PAGE_H)
			host:Hide()
			pages.studio = host
			return host
		end,
		open = function()
			if frame.mini then frame.mini:Hide() end
			view.normalAlert=nil
			activePage="studio"
			if not frame:IsShown() then frame:Show() end
			showPage("studio")
			view.revealSelection()
			refreshSidebar()
		end,
		refresh = function(reveal)
			if not frame or not frame:IsShown() then return end
			if activePage=="studio" and reveal and not view.revealSelection() and (view.query~="" or view.enabledOnly~=nil) then
				view.resetSearch()
				view.revealSelection()
			end
			refreshSidebar()
		end,
		menuClose = function() if skin.menu then skin.menu:Hide() end end,
	}
	local BAR_NAME = "ShamanAlertsBuffBarOptions"
	local BAR_W = math.floor((CONTENT_W - 10) / 2)
	local barWindow
	local barWidgets = {}

	local function refreshBar()
		if not (barWindow and barWindow:IsShown()) then return end
		local spec = ns.Buffs.SpecName()
		barWindow.specLine:SetText(spec and (L["It shows what the sim takes for: %s"]):format(spec) or "")
		for _, widget in ipairs(barWidgets) do
			if widget.Refresh then widget:Refresh() end
		end
	end

	local requestWindow
	local function showRequests()
		local B = ns.Buffs
		if (not barWindow or not barWindow:IsShown()) and not ns.ShowBuffOptions() then return end
		if not requestWindow then
			local w = newWindow(ADDON_NAME .. "ClassBuffOptions", BAR_W, 510)
			requestWindow = w
			-- Keep both columns at the same scale, including when docked.
			w:SetParent(barWindow)
			w.host=barWindow
			w:ClearAllPoints()
			w:SetPoint("TOPLEFT", barWindow, "TOPRIGHT", 10, 0)
			local keep, widgets = sink, {}
			sink = { list = widgets }
			addText(w, L["Class buffs"], skin.font("GameFontNormal"), 12, -6)
			local function cfg() return B.Preferences(w.spec) end
			local function specs()
				local list = {}
				for _, spec in ipairs(ns.SPECS) do
					list[#list + 1] = { spec, ns.SPEC_NAMES[spec] }
					if spec == "feral" then list[#list + 1] = { "bear", L["Bear"] } end
				end
				return list
			end
			local function refresh()
				w.pick:SetText(ns.SPEC_NAMES[w.spec] or L["Bear"])
				for _, widget in ipairs(widgets) do widget:Refresh() end
			end
			local function choose(spec)
				w.spec = spec
				refresh()
			end
			w.pick = addButton(w, "", 344, 12, -34, function()
				local list = specs()
				for i, entry in ipairs(list) do
					if entry[1] == w.spec then choose(list[i % #list + 1][1]); break end
				end
			end)
			addDropdown(w.pick, specs, function() return w.spec end, choose)
			addText(w, L["Blessings in order of preference"], skin.font("GameFontNormal"), 12, -68)
			local function changed()
				B.ResetRequests()
				refresh()
			end
			local function row(i, key)
				local function current() return key or cfg().order:sub(i, i) end
				local y = -92 - (i - 1) * 30
				local box = addCheck(w, "", 12, y, function() return cfg()[current()] end,
					function(on) cfg()[current()] = on; changed() end)
				local update = box.Refresh
				box.Refresh = function(self)
					update(self)
					self.label:SetText(B.classSpells[current()].label)
				end
				if not key then
					local function swap(j)
						local a = { cfg().order:sub(1, 1), cfg().order:sub(2, 2), cfg().order:sub(3, 3) }
						a[i], a[j] = a[j], a[i]
						cfg().order = table.concat(a)
						changed()
					end
					if i > 1 then tip(addButton(w, "|TInterface\\Buttons\\UI-ScrollBar-ScrollUpButton-Up:22|t", 30, 292, y, function() swap(i - 1) end),ns.Studio.L("Move up one place.","Um einen Platz nach oben verschieben."),L["Blessings in order of preference"]) end
					if i < 3 then tip(addButton(w, "|TInterface\\Buttons\\UI-ScrollBar-ScrollDownButton-Up:22|t", 30, 326, y, function() swap(i + 1) end),ns.Studio.L("Move down one place.","Um einen Platz nach unten verschieben."),L["Blessings in order of preference"]) end
				end
			end
			for i = 1, 3 do row(i) end
			for i, key in ipairs({ "D", "I", "S", "F" }) do row(i + 3, key) end
			w.auto = addCheck(w, L["Automatically ask for a different blessing"], 12, -318,
				function() return cfg().auto end, function(on) cfg().auto = on; changed() end)
			addText(w, L["Only outside combat after a new, unwanted blessing. One message per minute. Requires class buffs, even if the bar is hidden."], nil, 14, -354, 340)
			addButton(w, L["Reset"], 166, 12, -470, function() B.Preferences(w.spec, true); changed() end)
			addButton(w, L["Close"], 166, 190, -470, function() w:Hide() end)
			sink = keep
			w:SetScript("OnShow", function() choose(B.BuffSpec() or ns.SPECS[1]) end)
			barWindow:HookScript("OnHide", function() w:Hide() end)
		end
		requestWindow:Show()
		return requestWindow
	end
	ns.ShowClassBuffOptions = showRequests

	local function createBar()
		local B = ns.Buffs
		local function cfg() return B.Settings() end
		barWindow = newWindow(BAR_NAME, BAR_W, 510)
		barWindow.widgets = barWidgets
		addText(barWindow, L["Buff bar"], skin.font("GameFontNormal"), 10, -6)
		addText(barWindow, L["A row of icons, one for each kind of raid consumable the sim takes for your specialization. Red: the buff is missing, a click takes it. Green: it is on you, with the time left. Grey: none in your bags. Under the mouse an icon unfolds what else fits its place."],
			nil, 12, -32, BAR_W - 24)
		barWindow.specLine = addText(barWindow, "", skin.font("GameFontHighlightSmall"), 12, -118, BAR_W - 24)
		barWindow.specLine:SetTextColor(0.7, 0.9, 1)
		local keep = sink
		sink = { list = barWidgets, changed = function() B.Refresh() end }
		local function check(text, y, key, body)
			local box = tip(addCheck(barWindow, text, 10, y,
				function() return cfg()[key] end,
				function(value)
					if key == "enabled" then B.SetEnabled(value) else cfg()[key] = value end
					if key == "classBuffs" then B.ResetRequests() end
					B.Refresh()
				end), body, text)
			barWindow[key] = box
			return box
		end
		check(L["Show the buff bar"], -148, "enabled", L["Shows the bar. Drag it by the blue handle on its edge. Also: /sha buffs"])
		local showButton = tip(addButton(barWindow, "", 340, 12, -180, function()
			local order, index = B.SHOW_ORDER, 1
			for position, key in ipairs(order) do
				if key == cfg().show then index = position end
			end
			cfg().show = order[index % #order + 1]
			B.Refresh()
			refreshBar()
		end), L["Always: the bar stays. Only while something is missing: it shows as soon as a buff is missing, and under the mouse. Only under the mouse: it shows when the mouse is over its place."], L["Visible"])
		showButton.Refresh = function(self) self:SetText(L["Visible"] .. ": " .. (B.SHOW_NAMES[cfg().show] or "")) end
		barWidgets[#barWidgets + 1] = showButton
		addDropdown(showButton, function()
			local list = {}
			for _, key in ipairs(B.SHOW_ORDER) do list[#list + 1] = { key, B.SHOW_NAMES[key] } end
			return list
		end, function() return cfg().show end, function(key)
			cfg().show = key
			B.Refresh()
			refreshBar()
		end)
		barWindow.show = showButton
		check(L["Only what is missing"], -210, "onlyMissing", L["Hides the icons whose buff is on you."])
		check(L["Hide what I do not carry"], -236, "hideEmpty", L["Hides the icons of missing buffs that you have nothing for in your bags."])
		check(L["Hide in combat"], -262, "combatHide", L["Hides the bar while you fight. The game does not tell addons your buffs in combat anyway."])
		check(L["Top to bottom"], -288, "vertical", L["Stacks the icons in a column instead of a row."])
		check(L["Lock the bar"], -314, "locked", L["Hides the blue handle, so the bar can no longer be dragged."])
		check(L["Weapon buffs too"], -340, "weapons", L["Adds an icon for each weapon hand: the oil or stone the sim takes for your specialization, or the kinds you chose for the weapon buff supply. It shows whether one is on the weapon and for how long; a click applies it."])
		check(L["Request missing class buffs"], -366, "classBuffs", L["A question mark shows a missing buff when its class is in the group. Click to request it in chat outside combat."])
		barWindow.classOptions = tip(addButton(barWindow, L["Class buffs"] .. "...", 340, 12, -394, showRequests),
			ns.Studio.L("Choose preferred blessings per spec. Automatic requests are optional.","Wähle deine bevorzugten Segen je Skillung. Automatische Anfragen sind optional."))
		barWindow.size = tip(addSlider(barWindow, "BuffBarSize", L["Icon size"], 14, -446, 20, 56, 2,
			function(value) return tostring(value) end,
			function() return cfg().size end,
			function(value) cfg().size = value end), L["How large the icons of the bar are."], L["Icon size"])
		barWindow.shopping = addButton(barWindow, L["Raid shopping"], 150, BAR_W - 162, -468, function()
			if ns.ShowShopping then ns.ShowShopping() end
		end)
		sink = keep
		barWindow:SetScript("OnShow", refreshBar)
	end

	function ns.ShowBuffOptions(host)
		if not (ns.Buffs and ns.Buffs.Settings and ns.Buffs.Settings()) then return end
		if not barWindow then createBar() end
		skin.dock(barWindow, host)
		barWindow:Show()
		refreshBar()
		return barWindow
	end
	ns.RefreshBuffOptions = refreshBar

	-- Mischskillung: Was spielst du? --------------------------------------------
	local SPEC_NAME = "ShamanAlertsSpecChoice"
	local SPEC_W = 360
	local specWindow

	local function createSpec()
		specWindow = newWindow(SPEC_NAME, SPEC_W, 200)
		specWindow.buttons = {}
		addText(specWindow, L["Mixed build: what do you play?"], skin.font("GameFontNormal"), 10, -6)
		specWindow.text = addText(specWindow, "", nil, 12, -34, SPEC_W - 24)
		specWindow.auto = addButton(specWindow, "", SPEC_W - 24, 12, 0, function()
			specWindow:Hide()
			if specWindow.answer then specWindow.answer(nil) end
		end)
		specWindow.hint = addText(specWindow, L["You can change this any time in the options under \"Your specialization\"."], skin.font("GameFontDisableSmall"), 12, 0, SPEC_W - 24)
	end

	-- names: die Bäume, die in Frage kommen (der stärkste zuerst), points: Punkte je Baum,
	-- answer(spec oder nil): was gewählt wurde; nil heißt "aus den Talenten lesen"
	function ns.ShowSpecChoice(names, points, answer)
		if not specWindow then createSpec() end
		specWindow.answer = answer
		local parts = {}
		for index, key in ipairs(ns.SPECS or {}) do
			parts[#parts + 1] = specLabel(key) .. " " .. tostring(type(points) == "table" and points[index] or 0)
		end
		specWindow.text:SetText((L["Your talent points: %s."]):format(table.concat(parts, ", ")) .. "\n\n"
			.. L["With a mixed build the points do not tell for sure what you play. Alerts, supplies, the raid shopping and the buff bar follow your choice. It is remembered for this build."])
		local y = -112
		for index, key in ipairs(ns.SPECS or {}) do
			local button = specWindow.buttons[index]
			if not button then
				button = addButton(specWindow, "", SPEC_W - 24, 12, y, function(self)
					specWindow:Hide()
					if specWindow.answer then specWindow.answer(self.spec) end
				end)
				specWindow.buttons[index] = button
			end
			button.spec = key
			button:ClearAllPoints()
			button:SetPoint("TOPLEFT", specWindow, "TOPLEFT", 12, y)
			button:SetText(specLabel(key))
			button:Show()
			y = y - 26
		end
		for index = #(ns.SPECS or {}) + 1, #specWindow.buttons do specWindow.buttons[index]:Hide() end
		local lead = type(names) == "table" and names[1] or (ns.currentSpec and ns.currentSpec())
		specWindow.auto:ClearAllPoints()
		specWindow.auto:SetPoint("TOPLEFT", specWindow, "TOPLEFT", 12, y - 8)
		specWindow.auto:SetText(lead and (L["Go by the talents (%s)"]):format(specLabel(lead)) or L["Go by the talents"])
		specWindow.hint:ClearAllPoints()
		specWindow.hint:SetPoint("TOPLEFT", specWindow, "TOPLEFT", 12, y - 40)
		specWindow:SetHeight(-y + 40 + 34)
		specWindow:Show()
		return specWindow
	end

	-- 2.79.13: Was ist neu? -------------------------------------------------------
	-- Erscheint einmal, wenn man die Optionen zum ersten Mal nach einem Update öffnet, das Neuigkeiten
	-- mitbringt. Jede Neuigkeit trägt eine Nummer; gemerkt wird die höchste, die der Spieler gesehen hat.
	local NEWS_NAME = "ShamanAlertsNews"
	local NEWS_W = 460
	local NEWS = {
		-- "mana": nur für Klassen mit Mana
		{ id = 7, mana = true, title = L["Mana potion and rune"], body = L["On a boss two new alerts tell you to drink a mana potion or use a rune once your mana is low enough, as long as one is in your bags. Change the percentage under Conditions."],
			button = L["Conditions"], run = function()
				ns.ShowOptionsPage("alerts")
				local alert = ns.alerts and ns.alerts.use_manapotion
				if alert then ns.SelectAlert(alert, "rules") end
			end },
		{ id = 6, title = L["Rotation preview"], body = L["Choose up to three current spell suggestions in Rotation. Set their size and position and try them outside combat."],
			button = L["Rotation"], run = function()
				ns.ShowOptionsPage("alerts")
				if selected then ns.SelectAlert(selected, "order") end
			end },
		{ id = 5, title = L["New from spell"], body = L["Drag a spell from your spellbook onto New alert, or duplicate a custom alert in Spell & aura."],
			button = L["New from spell"], run = function() ns.ShowOptionsPage("alerts"); view.openQuick() end },
		{ id = 4, title = L["Profiles & sharing"], body = L["Undo the last save, load, deletion or import before reloading the UI."],
			button = L["Profiles & sharing"], run = function() ns.ShowOptionsPage("profiles") end },
	}
	ns.NEWS = NEWS
	local newsWindow

	local function latestNews()
		local top = 0
		for _, item in ipairs(NEWS) do
			if item.id > top then top = item.id end
		end
		return top
	end
	-- Was nur Klassen mit Mana betrifft, sehen Krieger und Schurken nicht.
	local function wanted(item)
		return not (item.mana and ns.NO_MANA and ns.state and ns.NO_MANA[ns.state.class or ""])
	end
	function ns.NewsPending()
		if ns.db == nil then return false end
		local seen = tonumber(ns.db.newsSeen) or 0
		for _, item in ipairs(NEWS) do
			if item.id > seen and wanted(item) then return true end
		end
		return false
	end
	function ns.MarkNewsSeen()
		if ns.db then ns.db.newsSeen = latestNews() end
	end

	-- all: alles zeigen, auch was schon gesehen ist (über den Knopf oder /sha news)
	function ns.ShowNews(all)
		if not ns.db then return end
		local seen = tonumber(ns.db.newsSeen) or 0
		local list = {}
		for _, item in ipairs(NEWS) do
			if (all or item.id > seen) and wanted(item) then list[#list + 1] = item end
		end
		if #list == 0 then list = NEWS end
		if not newsWindow then
			newsWindow = newWindow(NEWS_NAME, NEWS_W, 200)
			newsWindow.items = {}
			newsWindow.title = addText(newsWindow, "", skin.font("GameFontNormal"), 10, -6)
			newsWindow.hint = addText(newsWindow, L["This window opens again with /sha news."], skin.font("GameFontDisableSmall"), 12, 0, NEWS_W - 24)
		end
		local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(ADDON_NAME, "Version")
		newsWindow.title:SetText((L["New in %s"]):format(ADDON_NAME) .. (version and ("  |cff999999" .. tostring(version) .. "|r") or ""))
		local y = -36
		for index, item in ipairs(list) do
			local row = newsWindow.items[index]
			if not row then
				row = {}
				row.title = addText(newsWindow, "", skin.font("GameFontNormal"), 12, 0)
				row.body = addText(newsWindow, "", nil, 12, 0, NEWS_W - 24)
				row.button = addButton(newsWindow, "", 220, 12, 0, function(self)
					newsWindow:Hide()
					if self.run then self.run() end
				end)
				newsWindow.items[index] = row
			end
			row.item = item
			row.title:ClearAllPoints()
			row.title:SetPoint("TOPLEFT", newsWindow, "TOPLEFT", 12, y)
			row.title:SetText(item.title)
			row.title:Show()
			y = y - 18
			row.body:ClearAllPoints()
			row.body:SetPoint("TOPLEFT", newsWindow, "TOPLEFT", 12, y)
			row.body:SetText(item.body)
			row.body:Show()
			-- so hoch, wie der Text wirklich läuft; ohne Auskunft des Spiels geschätzt
			local height = row.body.GetStringHeight and row.body:GetStringHeight() or nil
			if type(height) ~= "number" or height <= 0 then height = 14 * math.ceil(#item.body / 62) end
			y = y - height - 6
			if item.button then
				row.button.run = item.run
				row.button:ClearAllPoints()
				row.button:SetPoint("TOPLEFT", newsWindow, "TOPLEFT", 12, y)
				row.button:SetText(item.button)
				row.button:Show()
				y = y - 28
			else
				row.button:Hide()
			end
			y = y - 10
		end
		for index = #list + 1, #newsWindow.items do
			local row = newsWindow.items[index]
			row.title:Hide(); row.body:Hide(); row.button:Hide()
		end
		newsWindow.hint:ClearAllPoints()
		newsWindow.hint:SetPoint("TOPLEFT", newsWindow, "TOPLEFT", 12, y)
		newsWindow:SetHeight(-y + 28)
		newsWindow.count = #list
		newsWindow:Show()
		if newsWindow.Raise then newsWindow:Raise() end
		ns.MarkNewsSeen()
		return newsWindow
	end
end
