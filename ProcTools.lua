-- Shared visual presets and optional proc display. No changes to existing defaults.
local addon,ns=...
local S=ns.Studio
local L,copy=S.L,S.Copy
local P={}
ns.Proc=P
local media="Interface\\AddOns\\"..addon.."\\Media\\Lines\\"
local function locked() return InCombatLockdown and InCombatLockdown() end
local function secret(v) return issecretvalue and issecretvalue(v) end
local families={
 L("Halo","Heiligenschein"),L("Crescents","Sicheln"),L("Orbit","Orbit"),L("Brackets","Klammern"),
 L("Chevron","Winkel"),L("Diamond","Raute"),L("Sigil","Siegel"),L("Bolt","Blitz"),
 L("Heartbeat","Herzschlag"),L("Wings","Flügel"),L("Sun","Sonne"),L("Spark","Funke"),
 L("Corners","Ecken"),L("Fangs","Fänge"),L("Shards","Splitter"),L("Shield","Schild")}
local finishes={L("Fine","Fein"),L("Bold","Kräftig"),L("Dashes","Striche"),L("Dots","Punkte"),
 L("Double","Doppelt"),L("Soft","Weich"),L("Ice","Eis"),L("Amber","Bernstein"),L("Orchid","Orchidee"),L("Jade","Jade")}
local arcNames={L("Sides","Seiten"),L("Below","Unten"),L("Above","Oben"),L("Above and below","Oben und unten"),
 L("Twin moons","Doppelmond"),L("Twin below","Doppelbogen unten"),L("Split ring","Geteilter Ring"),
 L("Left","Links"),L("Right","Rechts"),L("Low curve","Flach unten"),L("High curve","Flach oben"),
 L("Short sides","Kurze Seiten"),L("Triple moons","Dreifachmond"),L("Split below","Geteilt unten"),
 L("Split above","Geteilt oben"),L("Split sides","Geteilte Seiten")}
local arcHues={L("Violet","Violett"),L("Fire","Feuer"),L("Frost","Frost"),L("Gold","Gold"),L("Jade","Jade"),L("Rose","Rosa")}
local function arc(i,j) return "aura_"..i.."_"..j end
local arcCategory={name=L("Simple","Schlicht"),keys={}}
ns.TEXTURE_CATEGORIES[4].name=L("Stacks","Stapel")
local classic=ns.TEXTURE_CATEGORIES[3]
classic.name=L("Classic","Klassisch")
ns.TEXTURE_CATEGORIES[3]=arcCategory
table.insert(ns.TEXTURE_CATEGORIES,classic)
for j,hue in ipairs(arcHues) do
 for i,title in ipairs(arcNames) do
  local k=arc(i,j)
  ns.TEXTURES[k]={name=title.." · "..hue,path=media.."a"..i.."_"..j..".png",colored=true,blend="BLEND",arc=true}
  arcCategory.keys[#arcCategory.keys+1]=k
 end
end
local arcClass={MAGE=3,SHAMAN=3,WARRIOR=2,ROGUE=4,HUNTER=5,DRUID=5,PRIEST=6,WARLOCK=1,PALADIN=4}
local function recommended(a)
 local layout=a.def.defaults.layout
 return ({bottom=2,top=3,left=8,right=9,sides=1,topbottom=4,around=7})[layout] or 1,
  arcClass[a.def.class or ns.state.class] or 1
end
function P.setArc(s,key)
 s.texture,s.display=key,"texture"
 s.size,s.layout,s.count=340,"center",1
 s.x,s.y,s.angle,s.rotate,s.flip,s.perStack=0,0,0,false,false,false
 s.copyOffsets,s.recolor,s.blendMode={},false,"BLEND"
end
local category={name=L("Modern","Modern"),keys={}}
table.insert(ns.TEXTURE_CATEGORIES,category)
for _,j in ipairs({7,8,9,10,1,2,3,4,5,6}) do
 for i,title in ipairs(families) do
  local id="l"..i.."_"..j
  local key="line_"..id
  ns.TEXTURES[key]={name=title.." · "..finishes[j],path=media..id..".png",colored=j>=7,blend="BLEND"}
  category.keys[#category.keys+1]=key
 end
end
local ribbons={L("Arc","Bogen"),L("Moon","Mond"),L("Ring","Ring"),L("Twin","Doppelsichel"),L("Wave","Welle"),L("Brackets","Klammern"),L("Fangs","Fänge"),L("Star","Stern"),L("Rune","Rune"),L("Echo","Echo"),L("Bar","Balken"),L("Frame","Rahmen")}
for j,hue in ipairs({L("Void","Leere"),L("Fel","Teufelsgrün"),L("Ember","Glut"),L("Frost","Frost")}) do
 for i,title in ipairs(ribbons) do
  local id="l"..(16+i).."_"..(j+6)
  local key="line_"..id
  ns.TEXTURES[key]={name=title.." · "..hue,path=media..id..".png",colored=true,blend="BLEND"}
  category.keys[#category.keys+1]=key
 end
end
local classFinish={MAGE=7,SHAMAN=7,WARRIOR=8,ROGUE=8,HUNTER=10,DRUID=10,PRIEST=9,WARLOCK=9,PALADIN=8}
local function family(a)
 if a.key=="maelstrom" then return 8 end
 if a.key=="stormstrike" then return 14 end
 local seed=0
 for i=1,#a.key do seed=(31*seed+a.key:byte(i))%16 end
 return seed+1
end
function P.texture(a)
 return "line_l"..family(a).."_"..(classFinish[a.def.class or ns.state.class] or 7)
end
local function accept(a)
 return a and a.s and not a.def.custom and not (S.Linked(a,a.def.class or ns.state.class))
end
local appearance={"texture","display","recolor","color","alpha","iconBorder","iconBorderColor","iconZoom",
 "additive","blendMode","artEffect","animation","pulse","stackFinish"}
function P.transfer(source,target)
 local preset=ns.TEXTURES[source.texture]
 if preset and preset.parts and preset.parts~=target.def.maxStacks then return false end
 for _,key in ipairs(appearance) do target.s[key]=copy(source[key]) end
 return true
end
local settings={
 start={1,10},mode={1,6},last={1,6},side={20,380},dx={-1000,1000},dy={-800,800},
 edge={1,5},number={0,1},font={9,72},nx={-1000,1000},ny={-800,800},timer={0,1},
 tx={-1000,1000},ty={-800,800},timeSize={9,72},reset={0,1},ghost={0,1},}
function P.valid(t)
 if type(t)~="table" then return false end
 for k,v in pairs(t) do
  local b=settings[k]
  if not b or type(v)~="number" or v~=math.floor(v) or v<b[1] or v>b[2] then return false end
 end
 return true
end
function P.clean(s,out)
 if P.valid(s.proc) then out.proc=copy(s.proc) end
 local b=s.beforeArc
 if type(b)=="table" and ns.LAYOUTS[b.layout] and type(b.count)=="number" and b.count>=1 and b.count<=16 then
  local t={layout=b.layout,count=math.floor(b.count)}
  local ok=true
  for _,k in ipairs({"size","x","y","angle"}) do
   if type(b[k])~="number" or math.abs(b[k])>8000 then ok=false else t[k]=b[k] end
  end
  for _,k in ipairs({"rotate","flip","perStack","recolor"}) do if type(b[k])=="boolean" then t[k]=b[k] end end
  if ns.validOffsets(b.copyOffsets) then t.copyOffsets=copy(b.copyOffsets) end
  if ns.blendModes[b.blendMode] then t.blendMode=b.blendMode end
  if ok and t.size>=12 and t.size<=1000 then out.beforeArc=t end
 end
 if ns.stackOrders[s.stackOrder] then out.stackOrder=s.stackOrder end
 if ns.stackFinishes[s.stackFinish] then out.stackFinish=s.stackFinish end
 if ns.validOffsets(s.copyOffsets) then out.copyOffsets=copy(s.copyOffsets) end
 if ns.blendModes[s.blendMode] then out.blendMode=s.blendMode end
 if ns.artEffects[s.artEffect] then out.artEffect=s.artEffect end
 if type(s.recolor)=="boolean" then out.recolor=s.recolor end
end
local colors={{0,0,0},{.22,.7,1},{1,.38,.07},{.76,.2,1},{.12,1,.62}}
local function edge(frame,side,c)
 local t=frame:CreateTexture(nil,"OVERLAY")
 t:SetAllPoints(frame)
 t:SetTexture(media.."edge.png")
 local coords={{0,0,0,1,1,0,1,1},{0,1,0,0,1,1,1,0},{0,0,1,0,0,1,1,1},{0,1,1,1,0,0,1,0}}
 t:SetTexCoord(unpack(coords[side]))
 t:SetVertexColor(c[1],c[2],c[3],.82)
 t:SetBlendMode("ADD")
end
local sides={"TOP","BOTTOM","LEFT","RIGHT"}
function P.edges(parent,style,layout)
 local c=colors[style]
 if not c or style==1 then return end
 for i,point in ipairs(sides) do
  local f=layout and layout(parent) or CreateFrame("Frame",nil,parent)
  f:SetPoint(point,UIParent,point)
  if i<=2 then f:SetSize(UIParent:GetWidth(),58) else f:SetSize(58,UIParent:GetHeight()) end
  edge(f,i,c)
 end
end
local function box(parent,w,h,x,y)
 local f=CreateFrame("Frame",nil,parent)
 f:SetSize(w,h)
 f:SetPoint("CENTER",parent,"CENTER",x or 0,y or 0)
 return f
end
local function bar(button,clip,max,stride,vertical)
 local b=CreateFrame("StatusBar",nil,clip)
 if vertical then
  b:SetOrientation("VERTICAL")
  b:SetSize(1,stride*max)
  b:SetPoint("TOP",clip,"CENTER",0,stride*max)
 else
  b:SetSize(stride*max,1)
  b:SetPoint("RIGHT",clip,"CENTER",stride*max,0)
 end
 b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
 b:SetStatusBarColor(0,0,0,0)
 b:SetMinMaxValues(0,max)
 b:SetValue(0)
 local immediate=Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
 if not pcall(button.SetApplicationBar,button,b,{maxApplications=max,interpolation=immediate}) then
  button:SetApplicationBar(b,{maxApplications=max})
 end
 return b:GetStatusBarTexture()
end
-- Select a frame by clipping a strip moved by the client's own application bar.
-- Never inspect a protected application count or cache the last visible count.
local function strip(button,w,h,max,paint)
 local clip=box(button,w,h)
 clip:SetClipsChildren(true)
 local vertical=w>h
 local stride=math.min(w,h)+12
 local anchor=bar(button,clip,max,stride,vertical)
 for n=1,max do
  local cell=paint(clip,n)
  if cell then
   cell:ClearAllPoints()
   if vertical then cell:SetPoint("CENTER",anchor,"TOP",0,-n*stride)
   else cell:SetPoint("CENTER",anchor,"RIGHT",-n*stride,0) end
  end
 end
end
local function slot(a,container,key,filter,host,fn)
 local initialized
 local button=container:AddAuraSlot(key,a.def.filter,{candidateFilters=filter,
  initializeFrame=function(b)
   local ok,err=pcall(function()
    b:EnableMouse(false)
    b:ClearAllPoints()
    b:SetAllPoints(host)
    fn(b)
   end)
   if ok then initialized=true else a.initError=tostring(err) end
  end})
 if not button and not initialized then error("Missing aura slot "..key) end
end
local function lastStyle(s,p)
 local last=p.last or 1
 if last<=1 then return end
 local g=setmetatable({size=p.side or 140,perStack=false,display="texture",layout="center",count=1,
  stackFinish=s.stackFinish,angle=0,flip=false,rotate=false,copyOffsets={},caption=""},{__index=s})
 if last==2 then g.display="icon"
 elseif last>2 then g.texture=({"line_l8_7","line_l3_8","line_l10_9","line_l11_10"})[last-2] end
 return g
end
local function crop(parent,side,fraction,mode)
 if fraction>=1 or mode<3 then return parent end
 local horizontal=mode<5
 local clip=box(parent,horizontal and side*fraction or side,horizontal and side or side*fraction)
 local anchor=({"","","LEFT","RIGHT","BOTTOM","TOP"})[mode]
 clip:ClearAllPoints();clip:SetPoint(anchor,parent,anchor)
 clip:SetClipsChildren(true)
 local fixed=box(clip,side,side)
 fixed:ClearAllPoints();fixed:SetPoint("CENTER",parent,"CENTER")
 return fixed
end
local function draw(parent,a,s,spot,i,total,n,side,p)
 local api=ns.studioGraphics
 local preset=s.display~="icon" and ns.TEXTURES[s.texture]
 local parts=preset and preset.parts or 1
 local fraction=n/s.threshold
 local mode=p.mode or 1
 local active=n>=math.min(p.start or 1,s.threshold)
 if not active then return end
 local holder=crop(parent,side,fraction,mode)
 local source={s=s,def=a.def}
 for part=1,parts do
  local need=api.threshold(s,i,total,spot,part,parts)
  local visible=n>=need or (mode>1 and not s.perStack and parts==1)
  if visible or p.ghost==1 then
   local layer=box(holder,side,side)
   layer:SetAlpha(visible and (mode==2 and (.18+.82*fraction) or 1) or .13)
   local g=api.create(layer)
   g.back:SetAllPoints(layer)
   api.style(g,source,spot,n>=s.threshold,parts>1 and preset.partPath:format(part) or nil,part)
  end
 end
end
function P.stack(a,s,container,filter,spots,host)
 local icon=a.stackIcon
 if icon then
  local plan=S.StackIconPlan(icon,5)
  local w,h=math.max(220,plan.side+16),plan.side+100
  local root=host(w,h,s.x,s.y)
  slot(a,container,"stackColors",filter,root,function(button)
   strip(button,w,h,5,function(parent,n)
    if not plan[n] then return end
    local cell=box(parent,w,h)
    local step=plan[n]
    if step.options then
     -- Keep the client's visibility curve separate from the icon's pulse.
     local first=box(cell,w,h)
     S.PaintStackIcon(first,icon,step)
     local key=step.idx or 0
     local variant={default=key,choices={[key]=first},selected=key}
     for index in pairs(step.options) do
      local f=box(cell,w,h)
      S.PaintStackIcon(f,icon,{values=step.values,idx=index})
      f:Hide()
      variant.choices[index]=f
     end
     local c=a.current
     c.variants=c.variants or {}
     table.insert(c.variants,variant)
    else
     S.PaintStackIcon(cell,icon,step)
    end
    return cell
   end)
  end)
  return true
 end
 local p=s.proc
 if not p then return false end
 local max=math.min(10,math.max(1,math.floor(s.threshold)))
 local last=lastStyle(s,p)
 local custom=last or (p.mode or 1)>1 or (p.start or 1)>1 or p.ghost==1
 if custom then
  for i,spot in ipairs(spots) do
   local side=spot.size or s.size
   local h=host(side,side,s.x+spot.x,s.y+spot.y)
   slot(a,container,"phase"..i,filter,h,function(button)
    strip(button,side,side,max,function(parent,n)
     if last and n==max then return end
     local cell=box(parent,side,side)
     draw(cell,a,s,spot,i,#spots,n,side,p)
     return cell
    end)
   end)
  end
  if last then
   local h=host(last.size,last.size,s.x+(p.dx or 0),s.y+(p.dy or 0))
   slot(a,container,"finish",filter,h,function(b)
    strip(b,last.size,last.size,max,function(parent,n)
     if n==max then
      local cell=box(parent,last.size,last.size)
      draw(cell,a,last,{rank=1,finalPart=1,x=0,y=0,rotation=0,mirror=false},1,1,n,last.size,{})
      return cell
     end
    end)
   end)
  end
 end
 if p.number==1 or p.timer==1 then
  local h=host(1,1,s.x,s.y)
  slot(a,container,"digits",filter,h,function(b)
   if p.number==1 then
    local t=b:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge")
    t:SetPoint("CENTER",b,"CENTER",p.nx or 0,p.ny or 0)
    ns.applyFont(t,p.font or 26)
    b:SetApplicationCount(t)
   end
   if p.timer==1 then
    local t=b:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge")
    t:SetPoint("CENTER",b,"CENTER",p.tx or 0,p.ty or -38)
    ns.applyFont(t,p.timeSize or 16)
    b:SetDurationText(t)
   end
  end)
 end
 if (p.edge or 1)>1 then
  -- One clipped strip per side. Keep the application bar narrow enough for every resolution.
  for i,point in ipairs(sides) do
   local w,h=i<=2 and UIParent:GetWidth() or 58,i<=2 and 58 or UIParent:GetHeight()
   local root=host(w,h,0,0)
   root:ClearAllPoints();root:SetPoint(point,UIParent,point)
   slot(a,container,"edge"..i,filter,root,function(b)
    strip(b,w,h,max,function(parent,n)
     if n==max then local f=box(parent,w,h);edge(f,i,colors[p.edge]);return f end
    end)
   end)
  end
 end
 return custom and true or false
end


function P.time(t,owner,s,standard)
 local p=s.proc
 if not p or not (p.tx or p.ty or p.timeSize) then return end
 t:ClearAllPoints()
 t:SetPoint("TOP",owner,"BOTTOM",p.tx or 0,p.ty or -2)
 ns.applyFont(t,p.timeSize or standard)
end
-- Ready alerts and other ordinary frames can own a full-screen overlay directly.
function P.attach(a,layout,filter,template)
 local s=ns.visualSettings(a)
 local p=s.proc
 if not p or a.def.kind=="stacks" then return end
 local current=a.current
 local v=current.visuals[1]
 if not v then return end
 if (p.edge or 1)>1 and ns.PLAIN_KINDS[a.def.kind] and a.def.kind~="combo" then P.edges(v,p.edge)
 elseif (p.edge or 1)>1 and (a.def.kind=="active" or a.def.kind=="missing") then
  P.auraEdge(a,layout,filter,template,p.edge)
 end
 if a.key=="stormstrike" and p.reset==1 then
  local fx=box(v,s.size*1.5,s.size*1.5)
  local t=fx:CreateTexture(nil,"OVERLAY")
  t:SetAllPoints(fx);t:SetTexture(media.."l3_8.png");t:SetBlendMode("ADD")
  fx:Hide()
  current.resetFX=fx
 end
end
-- A reset is an observed early ready transition. Never infer one from a GCD,
-- a hidden value, a reload, a target change or an ordinary cooldown ending.
function P.storm(a,ready,now)
 local c=a.current
 if not c.resetFX then return end
 if ready==false then
  c.expected=nil -- do not carry a previous estimate across an unreadable cooldown
  local id=ns.internals.readySpell(a)
  local get=C_Spell and C_Spell.GetSpellCooldown
  if get and id then
   local ok,d=pcall(get,id)
   if ok and not secret(d) and type(d)=="table" and not secret(d.startTime) and not secret(d.duration)
    and not secret(d.isOnGCD) and not d.isOnGCD and type(d.duration)=="number" and type(d.startTime)=="number"
    and d.duration>1.6 and d.startTime>0 then c.expected=d.startTime+d.duration end
  end
  c.flash=nil
 elseif ready==true then
  if c.expected and c.expected>now+.4 then c.flash=now+1.25 end
  c.expected=nil
 else c.expected,c.flash=nil,nil end
 c.resetFX:SetShown(c.flash~=nil and c.flash>now)
end
local revelation={MAGE=1248808,PRIEST=1323377,WARLOCK=1323392,DRUID=1323400,HUNTER=1323410,SHAMAN=1323418,PALADIN=1323419}
function P.items()
 local rows={}
 for _,slotID in ipairs({13,14,16,17,18}) do
  local id=GetInventoryItemID and GetInventoryItemID("player",slotID)
  if not secret(id) and id then
   local get=C_Item and C_Item.GetItemSpell or GetItemSpell
   local spellID
   if get then
    local ok,_,spell=pcall(get,id)
    if ok and not secret(spell) then spellID=spell end
   end
   local getName=C_Item and C_Item.GetItemNameByID or GetItemInfo
   local name=getName and getName(id)
   rows[#rows+1]={label=not secret(name) and name or ("Item "..id),id=spellID,item=id}
  end
 end
 return rows
end
function P.enchants()
 local list={{label=L("Crusader","Kreuzfahrer"),id=20007},{label=L("Insight","Einsicht"),id=1299796}}
 local id=revelation[ns.viewClass and ns.viewClass() or "SHAMAN"]
 if id then list[3]={label=L("Revelation","Offenbarung"),id=id} end
 return list
end
function P.add(id)
 if locked() or type(id)~="number" or id<1 or id>2147483647 or math.floor(id)~=id then return end
 local spell=ns.quickSpell(id)
 if not spell then return end
 local class=ns.viewClass and ns.viewClass() or "SHAMAN"
 for _,a in ipairs(ns.alerts) do
  if (not a.def.class or a.def.class==class) and a.def.kind=="active" and a.def.unit=="player" and a.s.spellIDs and a.s.spellIDs[id] then return a end
 end
 local a=ns.quickAlert(spell,1,false,false)
 if a then
  a.s.timer=true
  a.s.iconSpell=tostring(id)
  a.s.display="icon"
  ns.scheduleBuild(a)
 end
 return a
end
-- Reuse the same artwork for every step of the editor preview.
function P.sample(parent,a,n,scale)
 local s=a.s
 local p=s.proc or {}
 local final=n>=s.threshold and lastStyle(s,p)
 if final then s=final end
 local spots=ns.computeSpots(s)
 local preset=s.display~="icon" and ns.TEXTURES[s.texture]
 ns.planStacks(s,spots,preset and preset.parts or 1)
 for i,spot in ipairs(spots) do
  local side=(spot.size or s.size)*scale
  local f=box(parent,side,side,(spot.x+(final and (p.dx or 0) or 0))*scale,(spot.y+(final and (p.dy or 0) or 0))*scale)
  draw(f,a,s,spot,i,#spots,n,side,final and {} or p)
 end
end


-- One reusable, movable window. All sample images are pooled and anchored locally.
local function text(f,x,y,w,font)
 local t=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
 t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y);t:SetWidth(w);t:SetJustifyH("LEFT")
 return t
end
local function button(f,title,x,y,w,fn)
 local b=ns.skin.button and ns.skin.modern and ns.skin.button(f) or CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
 b:SetSize(w,26);b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y);b:SetText(title);b:SetScript("OnClick",fn)
 return b
end
local function panel(name,w,h)
 local f=CreateFrame("Frame",addon..name,UIParent)
 f:SetSize(w,h);f:SetPoint("CENTER");f:SetFrameStrata("FULLSCREEN_DIALOG")
 f:EnableMouse(true);f:SetMovable(true);f:SetClampedToScreen(true);f:RegisterForDrag("LeftButton")
 f:SetScript("OnDragStart",f.StartMoving);f:SetScript("OnDragStop",f.StopMovingOrSizing)
 f:SetScale(math.min(1,UIParent:GetHeight()/(h+32),UIParent:GetWidth()/(w+32)))
 local bg=f:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints(f);bg:SetColorTexture(.025,.046,.078,.99)
 ns.skin.edge(f,.28,.62,.81,.8)
 if UISpecialFrames then tinsert(UISpecialFrames,addon..name) end
 f:RegisterEvent("PLAYER_REGEN_DISABLED")
 f:SetScript("OnEvent",function(self) self:Hide() end)
 f:Hide()
 return f
end
P.arcFields={"size","layout","count","x","y","angle","rotate","flip","perStack","copyOffsets","recolor","blendMode"}
function P.select(s,k)
 local nextArc=ns.TEXTURES[k] and ns.TEXTURES[k].arc
 if nextArc then
  if not s.beforeArc then
   s.beforeArc={}
   for _,field in ipairs(P.arcFields) do s.beforeArc[field]=copy(s[field]) end
  end
  if s.display=="icon" or not (ns.TEXTURES[s.texture] and ns.TEXTURES[s.texture].arc) then P.setArc(s,k)
  else s.texture,s.display=k,"texture" end
 else
  if s.beforeArc then
   for _,field in ipairs(P.arcFields) do s[field]=copy(s.beforeArc[field]) end
   s.beforeArc=nil
  end
  if k=="icon" then s.display="icon"
  else s.texture,s.display=k,"texture" end
 end
end
local styles={L("Arcs","Bögen"),L("WoW","WoW"),L("Painted","Gemalt"),L("Modern","Modern"),L("Neon","Neon"),L("Stacks","Stapel"),L("Icon","Symbol"),L("Classic","Klassisch")}
local function choices(a,col)
 local d=a.def
 local base=tostring(d.defaults.texture or ""):gsub("^%w+_","")
 local out,seen={},{}
 local function take(k)
  if not seen[k] and (ns.TEXTURES[k] or k=="icon") then seen[k]=true;out[#out+1]=k end
 end
 if col==1 then
  local index,hue=recommended(a)
  take(arc(index,hue))
  for i=1,16 do take(arc(i,hue)) end
 elseif col<=3 or col==8 then
  if col==8 then col=1 end
  local prefix=({"simple_","wow_","art_"})[col]
  local key=d.art or a.key
  if col==3 then
   local alt={shield="lightning_shield",weapon="windfury_weapon",flameshock="flame_shock_burst",bloodfury="blood_fury",interrupt="interrupt_fist"}
   if alt[a.key] then take("art_"..alt[a.key]) end
  end
  take(prefix..base);take(prefix..key);take(prefix..key.."_2")
  local stem=base
  while stem:find("_") do stem=stem:gsub("_[^_]+$","");take(prefix..stem) end
  for _,k in ipairs(ns.TEXTURE_CATEGORIES[({5,2,1})[col]].keys) do
   if k:sub(1,#prefix+#key+1)==prefix..key.."_" then take(k) end
  end
  if #out==0 then
   local c=ns.TEXTURE_CATEGORIES[({5,2,1})[col]].keys
   take(c[family(a)%#c+1])
  end
 elseif col==4 then
  take(P.texture(a))
  for i=1,16 do take("line_l"..i.."_"..(classFinish[d.class or ns.state.class] or 7)) end
 elseif col==5 then
  for _,j in ipairs({10,7,8,9}) do
   for i=1,12 do take("line_l"..(17+(family(a)+i-2)%12).."_"..j) end
  end
 elseif col==6 then
  local count=d.maxStacks or (d.kind=="combo" and 5)
  if count then
   for _,k in ipairs(ns.TEXTURE_CATEGORIES[4].keys) do
    if ns.TEXTURES[k].parts==count then take(k) end
   end
  end
 else take("icon") end
 return out
end
P.choices=choices
local function allAlerts()
 local list={}
 for _,d in ipairs(ns.ALERT_DEFS) do
  local a=ns.alerts[d.key] or {key=d.key,def=d,s=ns.db.alerts[d.key] or d.defaults}
  if not S.Linked(a,d.class or ns.state.class) then list[#list+1]=a end
 end
 for _,a in ipairs(ns.alerts) do
  if a.def.custom and not S.Linked(a,a.def.class or ns.state.class) then list[#list+1]=a end
 end
 return list
end
local function iconFor(a,k)
 if k=="icon" then return ns.resolveIcon(a) or "Interface\\Icons\\INV_Misc_QuestionMark" end
 return ns.TEXTURES[k] and ns.TEXTURES[k].path
end
local function gallery()
 local f=panel("FirstLook",914,668)
 local rows,classes={},{}
 f.rows=rows
 text(f,22,18,870,"GameFontNormalLarge"):SetText(addon.."    /    "..L("Choose your artwork","Grafikstil auswählen"))
 text(f,22,51,868):SetText(L("Click a column for all matches or a picture for one spell. Click again to cycle variants.",
  "Spaltenkopf für alle Treffer, Bild für einen Zauber. Erneut klicken für weitere Varianten."))
 local search=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
 search:SetPoint("TOPLEFT",f,"TOPLEFT",31,-88);search:SetSize(284,28);search:SetAutoFocus(false)
 f.search=search
 local note=text(f,328,94,260)
 local counts=text(f,24,612,244)
 local function className(c)
  return c=="*" and L("All classes","Alle Klassen") or c=="ALL" and L("General","Allgemein") or (LOCALIZED_CLASS_NAMES_MALE or {})[c] or c
 end
 local empty=text(f,96,334,720,"GameFontNormal")
 empty:SetJustifyH("CENTER")
 empty:SetText(L("No matches. Clear the search or choose a different class.","Keine Treffer. Suche leeren oder eine andere Klasse wählen."))
 local function variants(a,col)
  local cache=f.variants[a]
  if not cache then cache={};f.variants[a]=cache end
  if not cache[col] then cache[col]=choices(a,col) end
  return cache[col]
 end
 local function matches()
  local l={}
  local q=search:GetText():lower()
  for _,a in ipairs(f.all) do
   local c=a.def.class or "ALL"
   if (not f.review or f.pending[a.key]) and (f.class=="*" or f.class==c) and (a.def.title.." "..a.key):lower():find(q,1,true) then l[#l+1]=a end
  end
  return l
 end
 local function paint()
  if not next(f.pending) then f.review=false end
  local l=matches()
  empty:SetShown(#l==0)
  f.pages=math.max(1,math.ceil(#l/7));f.page=math.max(1,math.min(f.page,f.pages))
  note:SetText(L("Search spells","Zauber suchen").."   ·   "..#l)
  local count=0
  for _ in pairs(f.pending) do count=count+1 end
  counts:SetText(L("Page","Seite").." "..f.page.." / "..f.pages.."    ·    "..count.." "..L("selected","ausgewählt"))
  f.prev:SetEnabled(f.page>1);f.next:SetEnabled(f.page<f.pages)
  f.classButton:SetText(className(f.class).."   ▾")
  f.classButton:SetShown(#classes>2)
  f.reviewButton:SetEnabled(count>0)
  f.reviewButton:SetText(f.review and L("Show all spells","Alle Zauber anzeigen") or L("Review selection","Auswahl prüfen"))
  f.apply:SetEnabled(count>0)
  f.apply:SetText(count>0 and L("Apply","Übernehmen").." ("..count..")" or L("Apply","Übernehmen"))
  f.clear:SetEnabled(count>0)
  f.clearSearch:SetShown(search:GetText()~="")
  for i,r in ipairs(rows) do
   local a=l[(f.page-1)*7+i];r.a=a
   r.name:SetText(a and a.def.title or "")
   r.remove:SetShown(a~=nil and f.pending[a.key]~=nil)
   r.now:SetShown(a~=nil)
   if a then r.now:SetTexture(iconFor(a,f.pending[a.key] or (a.s.display=="icon" and "icon" or a.s.texture))) end
   for col,b in ipairs(r) do
    b:SetShown(a~=nil)
    if a then
     local list=variants(a,col)
     local current=f.pending[a.key] or (a.s.display=="icon" and "icon" or a.s.texture)
     local index=1
     for j,k in ipairs(list) do if k==current then index=j;break end end
     local key=list[index]
     b.list,b.index=list,index
     b:SetEnabled(key~=nil)
     b.image:SetTexture(key and iconFor(a,key) or nil)
     local parts=key and ns.TEXTURES[key] and ns.TEXTURES[key].parts
     b.partsLabel:SetShown(not not parts)
     if parts then b.partsLabel:SetText(parts.."×") end
     local mark=current==key and key~=nil
     b.tint:SetColorTexture(.16,.68,.94,mark and .4 or .055)
     b.marker:SetText(mark and "✓" or key and #list>1 and "+" or key and "" or "–")
    end
   end
  end
 end
 f.paint=paint
 search:SetScript("OnTextChanged",function() if f.all then f.page=1;paint() end end)
 search:SetScript("OnEscapePressed",function(self) self:SetText("");self:ClearFocus() end)
 f.clearSearch=button(f,"X",318,88,26,function() search:SetText("");search:ClearFocus();f.page=1;paint() end)
 note:ClearAllPoints();note:SetPoint("TOPLEFT",f,"TOPLEFT",356,-94);note:SetWidth(225)
 f.classButton=button(f,"",590,88,194,function(self)
  local list={}
  for i,c in ipairs(classes) do
   list[i]={text=className(c),checked=function() return f.class==c end,pick=function() f.class=c;f.page=1;paint() end}
  end
  ns.skin.showMenu(self,list)
 end)
 f.reviewButton=button(f,"",274,606,212,function()
  f.review=not f.review
  f.class="*";f.page=1;search:SetText("");search:ClearFocus();paint()
 end)
 f:SetScript("OnHide",function()
  search:ClearFocus()
  if ns.skin.menu then ns.skin.menu:Hide() end
  if P.arcPicker then P.arcPicker:Hide() end
 end)
 f.prev=button(f,"<",796,88,44,function() f.page=f.page-1;paint() end)
 f.next=button(f,">",846,88,44,function() f.page=f.page+1;paint() end)
 f:EnableMouseWheel(true);f:SetScript("OnMouseWheel",function(_,dir) f.page=f.page-dir;paint() end)
 f.clear=button(f,L("Clear selection","Auswahl zurücksetzen"),22,133,204,function() f.pending={};paint() end)
 for j,label in ipairs(styles) do
  button(f,label,240+(j-1)*82,133,80,function()
   for _,a in ipairs(matches()) do
    local k=variants(a,j)[1]
    if k then f.pending[a.key]=k end
   end
   paint()
  end)
 end
 for i=1,7 do
  local y=163+(i-1)*61
  local r={name=text(f,69,y+13,132)}
  r.remove=button(f,"X",204,y+15,26,function()
   if r.a then f.pending[r.a.key]=nil;paint() end
  end)
  r.remove:SetScript("OnEnter",function(self)
   GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
   GameTooltip:SetText(L("Keep the original artwork for this spell","Für diesen Zauber die bisherige Grafik behalten"))
   GameTooltip:Show()
  end)
  r.remove:SetScript("OnLeave",function() GameTooltip:Hide() end)
  rows[i]=r
  r.now=f:CreateTexture(nil,"ARTWORK");r.now:SetSize(40,40);r.now:SetPoint("TOPLEFT",f,"TOPLEFT",22,-y-9)
  for col=1,#styles do
   local b=CreateFrame("Button",nil,f)
   r[col]=b
   b:SetSize(79,57);b:SetPoint("TOPLEFT",f,"TOPLEFT",240+(col-1)*82,-y)
   b.tint=b:CreateTexture(nil,"BACKGROUND");b.tint:SetAllPoints(b)
   if col==1 then
    b.scene=b:CreateTexture(nil,"BORDER");b.scene:SetPoint("CENTER");b.scene:SetSize(54,54);b.scene:SetTexture(media.."preview.png")
   end
   b.image=b:CreateTexture(nil,"ARTWORK");b.image:SetSize(54,54);b.image:SetPoint("CENTER")
   b.marker=text(b,62,5,16,"GameFontNormalSmall")
   b.partsLabel=text(b,2,38,28,"GameFontHighlight")
   b.partsLabel:SetTextColor(.42,.91,1)
   b:RegisterForClicks("LeftButtonUp","RightButtonUp")
   b:SetScript("OnClick",function(self,which)
    if not r.a or #self.list==0 then return end
    local key=r.a.key
    if col==1 then P.pickArc(f,r.a,f.pending[key] or self.list[self.index],function(k) f.pending[key]=k;paint() end);return end
    local idx=self.index
    if f.pending[key]==self.list[idx] then idx=(idx-1+(which=="RightButton" and -1 or 1))%#self.list+1 end
    f.pending[key]=self.list[idx];paint()
   end)
   b:SetScript("OnEnter",function(self)
    local k=self.list[self.index]
    if not k then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText((ns.TEXTURES[k] and ns.TEXTURES[k].name or r.a.def.title).."   "..self.index.." / "..#self.list)
    local parts=ns.TEXTURES[k] and ns.TEXTURES[k].parts
    if parts then GameTooltip:AddLine(L("One picture for %d stacks. Each stack reveals another part.","Ein Bild für %d Stapel. Jeder Stapel ergänzt ein Teil."):format(parts),.42,.91,1,true) end
    if GameTooltip.AddTexture then pcall(GameTooltip.AddTexture,GameTooltip,iconFor(r.a,k),{width=116,height=116}) end
    GameTooltip:Show()
   end)
   b:SetScript("OnLeave",function() GameTooltip:Hide() end)
  end
 end
 f.cancel=button(f,L("Keep current","Beibehalten"),502,606,172,function()
  ns.db.firstLook=nil;f:Hide()
 end)
 f.apply=button(f,L("Apply selection","Auswahl übernehmen"),682,606,208,function()
  if locked() or f.db~=ns.db.alerts then return end
  for _,a in ipairs(f.all) do
   local k=f.pending[a.key]
   if k and k~=(a.s.display=="icon" and "icon" or a.s.texture) then
    local s=ns.db.alerts[a.key]
    if not s then s=copy(a.def.defaults);ns.db.alerts[a.key]=s end
    P.select(s,k)
    if ns.alerts[a.key] then ns.flushBuild(ns.alerts[a.key],true) end
   end
  end
  ns.db.firstLook=nil;f:Hide();ns.applyLayers();ns.updateConditions();ns.RefreshOptions(true)
  if ns.state.moving then ns.applyPreview(ns.state.moving) end
 end)
 function f.begin()
  f.review=false;f.variants={}
  f.page,f.pending,f.all,f.db=1,{},allAlerts(),ns.db.alerts
  f.class="*";classes={"*"}
  local seen={}
  for _,a in ipairs(f.all) do
   local c=a.def.class or "ALL"
   if not seen[c] then classes[#classes+1]=c;seen[c]=true end
  end
  search:SetText("");paint();f:Show()
 end
 return f
end
function P.welcome(manual)
 if (not manual and not ns.db.firstLook) or locked() or (addon=="ShamanAlerts" and ns.state.class~="SHAMAN") then return end
 P.intro=P.intro or gallery()
 if not P.intro:IsShown() then P.intro.begin() end
 return P.intro
end
local faq={
 {L("No proc in combat?","Kein Proc im Kampf?"),L("Use Status during the proc. A hidden count is normal when the client draws the bar. Check the native display, range, aura ID and enabled rules.","Beim Proc auf Status klicken. Die Zahl darf unbekannt sein, wenn das Spiel zeichnet. Prüfe native Anzeige, Reichweite, Aura-ID und aktive Regeln.")},
 {L("Stacks","Stapel"),L("Graphics > Stacks shows pictures that fill piece by piece. 5× means five stacks in one picture. Hover to preview. For separate icons, use One icon per stack.","Unter „Grafik“ findest du bei „Stapel“ mehrteilige Bilder. 5× bedeutet fünf Stapel in einem Bild. Halte die Maus darüber, um den Aufbau zu sehen. Für einzelne Symbole wähle „Ein Symbol pro Stapel“.")},
 {L("Moving and rotating","Verschieben und drehen"),L("Drag to move. Wheel resizes. Shift + wheel rotates artwork. Choose Group for the whole layout.","Ziehen verschiebt. Mausrad skaliert. Umschalt + Mausrad dreht Grafiken. Gruppe bewegt alle Teile.")},
 {L("Trinkets and weapons","Schmuck und Waffen"),L("An item spell may differ from its buff. Verify the buff ID before adding it. Passive procs sometimes need the ID entered manually.","Der Gegenstandszauber kann vom Buff abweichen. Prüfe vor dem Anlegen die Buff-ID. Passive Procs erfordern manchmal eine manuelle ID.")},
 {L("Profiles","Profile"),L("Save your current profile before changing a whole class. Copy look leaves triggers, sounds and positions alone.","Vor Klassenänderungen das Profil speichern. Aussehen kopieren behält Auslöser, Ton und Position bei.")},
 {L("Reset","Zurücksetzung"),L("Stormstrike glows if it becomes ready before its observed cooldown ends. Secret cooldowns cannot be checked.","Sturmschlag leuchtet bei vorzeitiger Bereitschaft. Verborgene Abklingzeiten sind nicht prüfbar.")}
}
local function track(f,a)
 local s=a.s
 local total=math.min(10,math.max(1,s.threshold or 1))
 local p=s.proc or {}
 local _,_,_,w,h=ns.studioGraphics.bounds(s)
 local unit=642/total
 local lastSize=(p.last or 1)>1 and (p.side or 140) or 0
 local scale=math.min((unit-8)/math.max(1,w,math.abs(p.dx or 0)*2+lastSize),74/math.max(1,h,math.abs(p.dy or 0)*2+lastSize))
 local used=0
 for n=1,total do
  local final=n==total and lastStyle(s,p)
  local g=final or s
  local spots=ns.computeSpots(g)
  local preset=g.display~="icon" and ns.TEXTURES[g.texture]
  local parts=preset and preset.parts or 1
  ns.planStacks(g,spots,parts)
  local center=24+(n-.5)*unit
  local _,ox,oy=ns.studioGraphics.bounds(g)
  for i,spot in ipairs(spots) do
   for j=1,parts do
    local mode=final and 1 or p.mode or 1
    local visible=n>=ns.studioGraphics.threshold(g,i,#spots,spot,j,parts) or (mode>1 and not g.perStack and parts==1)
    if n>=math.min(total,p.start or 1) and (visible or p.ghost==1) then
     used=used+1
     local sample=f.samples[used]
     if not sample then
      local clip=CreateFrame("Frame",nil,f)
      clip:SetClipsChildren(true)
      sample={clip=clip,graphic=ns.studioGraphics.create(clip)}
      f.samples[used]=sample
     end
     local d=(spot.size or g.size)*scale
     local q=n/total
     local dx=(mode==3 and -1 or mode==4 and 1 or 0)*d*(1-q)/2
     local dy=(mode==5 and -1 or mode==6 and 1 or 0)*d*(1-q)/2
     local clip=sample.clip
     clip:ClearAllPoints()
     clip:SetSize(math.max(1,dx~=0 and d*q or d),math.max(1,dy~=0 and d*q or d))
     clip:SetPoint("CENTER",f,"TOPLEFT",center+(spot.x-ox+(final and (p.dx or 0) or 0))*scale+dx,
      -145+(spot.y-oy+(final and (p.dy or 0) or 0))*scale+dy)
     local art=sample.graphic
     art.back:ClearAllPoints();art.back:SetSize(d,d);art.back:SetPoint("CENTER",clip,"CENTER",-dx,-dy)
     ns.studioGraphics.style(art,{s=g,def=a.def},spot,false,parts>1 and preset.partPath:format(j) or nil,j)
     clip:SetAlpha(visible and (mode==2 and .18+.82*q or 1) or .13);clip:Show()
    end
   end
  end
  local t=f.counts[n]
  t:ClearAllPoints();t:SetPoint("CENTER",f,"TOPLEFT",center,-197);t:SetText(n);t:Show()
 end
 for i=used+1,#f.samples do f.samples[i].clip:Hide() end
end
-- The position editor and the effects preview share one stack layout.
function P.stackCount(a)
 local n=a.def.maxStacks
 if a.def.kind~="stacks" or type(n)~="number" or n<2 or n>8 then return end
 if not a.stackRule and ns.alerts[a.key]~=a then return end
 return n
end
-- Keep a return point per settings table. Preset changes must not overwrite
-- it, and changing a different alert or closing the tab must not discard it.
local previous=setmetatable({},{__mode="k"})
local pictureKeys={"display","texture","iconSpell","icon","distance","spread","beforeArc"}
for _,k in ipairs(P.arcFields) do pictureKeys[#pictureKeys+1]=k end
local function remember(a)
 local s=a.s
 if previous[s] then return end
 local p=s.proc or {}
 local old={threshold=s.threshold,rule=a.stackRule and a.stackRule.value,mode=p.mode,last=p.last,start=p.start}
 for _,k in ipairs(pictureKeys) do old[k]=copy(s[k]) end
 previous[s]=old
end
-- Return only the texture for the preset button. Never apply the preset to preview it.
function P.previewIcon(a,which)
 local s=which=="previous" and previous[a.s] or which=="default" and a.def.defaults
 if which=="stack" or s and s.display=="icon" then
  return ns.resolveIcon({def=a.def,s={iconSpell=s and s.iconSpell or "",spellIDs=a.s.spellIDs or {}}})
 end
 if not s then return end
 local preset=ns.TEXTURES[s.texture]
 return preset and preset.path or ns.picturePath(s.texture)
end
function P.arcExample(a)
 local preset=ns.TEXTURES[a.s.texture]
 if a.s.display=="texture" and preset and preset.arc then return preset.path end
 return ns.TEXTURES[arc(recommended(a))].path
end
function P.previousPicture(a) return previous[a.s]~=nil end
function P.restorePicture(a,standard)
 if locked() then return end
 local s=a.s
 local old=not standard and previous[s]
 local source=old or a.def.defaults
 if not source or (not old and not source.texture) then return end
 if not old then
  remember(a)
  local saved=previous[s]
  saved.standard=true
  if saved.stacks and s.threshold==a.def.maxStacks then
   s.threshold=saved.threshold
   if a.stackRule then a.stackRule.value=saved.rule end
  end
 end
 for _,k in ipairs(pictureKeys) do s[k]=copy(source[k]) end
 if old then
  previous[s]=nil
  if old.style then
   for _,k in ipairs(appearance) do s[k]=copy(old.style[k]) end
  end
  if old.stacks and s.threshold==a.def.maxStacks then
   s.threshold=old.threshold
   if a.stackRule then a.stackRule.value=old.rule end
  end
  if old.stacks or old.standard then
   local p=copy(s.proc or {})
   p.mode,p.last,p.start=old.mode,old.last,old.start
   s.proc=next(p) and p or nil
  end
 else
  s.copyOffsets={}
  s.recolor=false
  if s.proc then
   local p=copy(s.proc)
   p.last,p.mode,p.start=nil,nil,nil
   s.proc=next(p) and p or nil
  end
 end
 a.lastStacks=nil
 return true
end
function P.stackMode(a)
 local s=a.s
 local n=P.stackCount(a)
 return n and s.display=="icon" and s.perStack and s.count==n and s.layout=="top"
end
function P.picture(a,key)
 if locked() then return end
 local s=a.s
 -- Older saved presets have no live return point. Drop their five-copy
 -- layout before showing a single texture, keeping their configured trigger.
 if P.stackMode(a) or previous[s] and previous[s].stacks then P.restorePicture(a) end
 remember(a)
 P.select(s,key)
 return true
end
function P.stackIcons(a)
 local n=P.stackCount(a)
 if not n then return end
 if locked() then return end
 local s=a.s
 remember(a)
 local old=previous[s]
 if not old.stacks then
  old.threshold,old.rule=s.threshold,a.stackRule and a.stackRule.value
  old.stacks=true
 end
 s.display,s.iconSpell,s.icon="icon","",false
 s.layout,s.count,s.threshold,s.perStack="top",n,n,true
 s.size,s.distance,s.spread,s.copyOffsets=36,140,20,{}
 -- A former single-picture fill or replacement must not hide the icons.
 if s.proc then
  s.proc=copy(s.proc)
  s.proc.mode,s.proc.last,s.proc.start=nil,nil,nil
  if not next(s.proc) then s.proc=nil end
 end
 if a.stackRule then a.stackRule.value=n else a.lastStacks=nil end
 return true
end
-- Limit undo to this editor's fields. Never restore unrelated alert rules.
local effectKeys={"proc","timer","icon","iconSpell","beforeArc","distance","spread","threshold","stackOrder"}
for _,list in ipairs({P.arcFields,appearance}) do
 for _,key in ipairs(list) do effectKeys[#effectKeys+1]=key end
end
local function snapshot(a)
 local out={}
 for _,key in ipairs(effectKeys) do out[key]=copy(a.s[key]) end
 if a.stackRule then out.rule=a.stackRule.value end
 return out
end
local function make(host)
 local f
 if host then
  -- Same content coordinates as the lists, with the window header omitted.
  f=CreateFrame("Frame",nil,host)
  f.host=host
  f:SetSize(690,555)
  f:SetPoint("TOP",host,"TOP",0,51)
  f:Hide()
 else
  f=panel("ProcPanel",690,574)
 end
 f.rows,f.samples,f.counts={},{},{}
 f.title=text(f,24,18,362,"GameFontNormalLarge")
 f.hint=text(f,24,505,642)
 f.detail=text(f,24,102,642)
 f.sourceHint=text(f,24,142,642)
 f.message=text(f,24,542,642,"GameFontNormal")
 f.graphics=button(f,L("Change graphic","Grafik ändern"),212,54,182,function()
  if not locked() and f.host and f.host.openGraphics then f.host.openGraphics() end
 end)
 f.close=button(f,L("Done","Fertig"),564,14,100,function() f:Hide() end)
 f.stackRow=P.makeStackRow(f)
 f.undo=button(f,L("Undo","Rückgängig"),500,54,164,function()
  if locked() or not f.previous then return end
  local a=f.target
  for _,key in ipairs(effectKeys) do a.s[key]=copy(f.previous[key]) end
  if a.stackRule then a.stackRule.value=f.previous.rule else a.lastStacks=nil end
  f.extra=nil
  f.save(true);f.refresh()
 end)
 if host then
  f.title:Hide();f.close:Hide()
  local function at(b,x,width)
   b:ClearAllPoints();b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-54);b:SetWidth(width)
  end
  at(f.graphics,24,190);at(f.undo,550,116)
 end
 f.section=text(f,24,57,642,"GameFontNormal")
 for i=1,10 do f.counts[i]=f:CreateFontString(nil,"OVERLAY","GameFontNormal") end
 f.query=CreateFrame("EditBox",nil,f,"InputBoxTemplate")
 f.query:SetAutoFocus(false);f.query:SetSize(375,28);f.query:SetPoint("TOPLEFT",f,"TOPLEFT",32,-92)
 f.query:SetScript("OnTextChanged",function(_,manual) if manual then f.index=1;f.refresh() end end)
 f.query:SetScript("OnEscapePressed",function(self) self:ClearFocus();self:SetText("");f.refresh() end)
 f.prev=button(f,"<",431,92,42,function() f.index=math.max(1,f.index-1);f.refresh() end)
 f.next=button(f,">",479,92,42,function() f.index=f.index+1;f.refresh() end)
 f.action=button(f,"",529,92,137,function() if f.go then f.go() end end)
 f:SetScript("OnHide",function(self)
  self.query:ClearFocus()
  if ns.skin.menu then ns.skin.menu:Hide() end
  if self.picker then self.picker:Hide() end
 end)
 return f
end
local function row(f,x,y,width,label,fn)
 f.used=f.used+1
 local b=f.rows[f.used]
 if not b then b=button(f,"",x,y,width,fn);f.rows[f.used]=b end
 b:ClearAllPoints();b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y);b:SetWidth(width)
 b:SetEnabled(true);b:RegisterForClicks("LeftButtonUp")
 b:SetText(label);b:SetScript("OnClick",fn)
 b:SetScript("OnMouseWheel",nil);b:EnableMouseWheel(false)
 b:Show()
 return b
end
local function display(f,a)
 local s,kind=a.s,a.def.kind
 local p=s.proc or {}
 local stack=kind=="stacks" or kind=="combo"
 local timer=kind=="stacks" or (kind=="active" or kind=="missing") and ns.showsPresent(a) or kind=="ready" and ns.inverted(a)
 local multi=false
 if stack then
  track(f,a)
  f.stackRow:Refresh()
  multi=f.stackRow:IsShown()
 else
  f.detail:SetText(f.target==ns.alerts[f.target.key] and L("Changes apply immediately to this alert.","Änderungen gelten sofort für diesen Alarm.") or L("Apply to keep these changes in your draft.","Mit Übernehmen bleiben die Änderungen im Entwurf."))
 end
 local y=stack and (multi and 268 or 218) or 154
 local num=0
 local function set(k,v)
  if locked() then return end
  if k=="start" then v=math.min(v,s.threshold) end
  if k=="icon" then s.icon=v==1;f.save();f.refresh();return end
  if p[k]==v and k~="timer" then return end
  p=copy(p);p[k]=v;s.proc=p
  if k=="timer" and not stack then s.timer=v==1 end
  f.save();f.refresh()
 end
 local function field(key,title,default,options,step)
  local v=p[key] or default
  local lo,hi=unpack(settings[key])
  if key=="start" then hi=math.min(hi,s.threshold);v=math.min(v,hi) end
  local function bump(delta)
   if options then set(key,(v-lo+delta)%#options+lo)
   else set(key,math.min(hi,math.max(lo,v+delta*(step or 1)))) end
  end
  local x,top=24+(num%2)*326,y+math.floor(num/2)*32
  local label=title.."   |cff70d8ff"..tostring(options and options[v] or v).."|r"
  local b=row(f,x,top,options and 316 or 244,options and label.."   ▾" or label,function(self,which)
   if not options or which=="RightButton" then bump(which=="RightButton" and -1 or 1);return end
   local entries={}
   for i,title in ipairs(options) do
    local value=lo+i-1
    entries[i]={text=title,checked=function() return value==v end,pick=function() set(key,value) end}
   end
   ns.skin.showMenu(self,entries)
  end)
  f.fields[key]=b
  b:RegisterForClicks("LeftButtonUp","RightButtonUp")
  b:EnableMouseWheel(true);b:SetScript("OnMouseWheel",function(_,d) bump(d>0 and 1 or -1) end)
  if not options then
   row(f,x+248,top,32,"-",function() bump(-1) end):SetEnabled(v>lo)
   row(f,x+284,top,32,"+",function() bump(1) end):SetEnabled(v<hi)
  end
  num=num+1
 end
 local function switch(k,label,default)
  local v=p[k]
  if v==nil then v=default or 0 end
  if k=="timer" and not stack then v=s.timer and 1 or 0 end
  local status=v==1 and "|cff70e6b0"..L("On","An") or "|cffaaaaaa"..L("Off","Aus")
  row(f,24+(num%2)*326,y+math.floor(num/2)*32,316,label.."    "..status.."|r",function() set(k,1-v) end)
  num=num+1
 end
 if stack then
  if multi or (p.mode or 1)>1 or (p.start or 1)>1 then field("start",L("Show from stack","Bild ab Stapel"),1) end
  if multi then switch("ghost",L("Dim empty slots","Leere Plätze andeuten")) end
  if not multi or (p.mode or 1)>1 then field("mode",L("Fill picture","Bild füllen"),1,{L("Default","Standard"),L("Brighten","Aufhellen"),L("From left","Von links"),L("From right","Von rechts"),L("From bottom","Von unten"),L("From top","Von oben")}) end
  switch("number",L("Show count","Stapelzahl anzeigen"))
  if kind=="stacks" then switch("icon",L("Extra buff icon","Zusätzliches Buffsymbol"),s.icon and 1 or 0) end
 end
 if timer then switch("timer",L("Show time left","Restzeit anzeigen")) end
 if stack then
  field("last",L("Full stacks","Bei voller Zahl"),1,{L("Same picture","Gleiches Bild"),L("Icon","Symbol"),L("Bolt","Blitz"),L("Ring","Ring"),L("Wings","Flügel"),L("Star","Stern")})
 end
 field("edge",L("Screen glow","Randlicht"),1,{L("Off","Aus"),L("Ice","Eis"),L("Fire","Feuer"),L("Violet","Violett"),L("Jade","Jade")})
 if a.key=="stormstrike" then switch("reset",L("Glow on early reset","Bei früher Bereitschaft leuchten")) end
 y=y+math.ceil(num/2)*32+4
 num=0
 local last=stack and (p.last or 1)>1
 local number=stack and p.number==1
 local time=timer and ((stack and p.timer==1) or (not stack and s.timer))
 if last or number or time then
  local function detail(key,title,prefix,size,default,dy)
   local open=f.extra==key
   row(f,24+num*216,y,210,(open and "−  " or "+  ")..title,function()
    f.extra=not open and key or nil;f.refresh()
   end)
   num=num+1
   if open then
    local prev,top=num,y
    y=y+32;num=0
    field(size,L("Size","Größe"),default,nil,size=="side" and 5 or 1)
    field(prefix.."x",L("Horizontal","Waagerecht"),0,nil,5)
    field(prefix.."y",L("Vertical","Senkrecht"),dy,nil,5)
    num,y=prev,top
   end
  end
  if number then detail("count",L("Adjust count","Zahl anpassen"),"n","font",26,0) end
  if time then detail("time",L("Adjust timer","Zeit anpassen"),"t","timeSize",16,stack and -38 or -2) end
  if last then detail("last",L("Adjust final picture","Endbild anpassen"),"d","side",140,0) end
 end
 f.hint:SetText(stack and L("The preview shows each stack. Screen glow appears at full stacks.","Die Vorschau zeigt jeden Stapel. Das Randlicht erscheint bei voller Stapelzahl.") or
  L("Screen glow lights up the edges of your screen while the alert is active.","Das Randlicht leuchtet am Bildschirmrand, solange der Alarm aktiv ist."))
 f.message:SetText("")
end

local function listPage(f,a)
 local page=f.page
 local q=f.query:GetText():lower()
 local rows={}
 local function add(title,action,detail)
  if (title.." "..(detail or "")):lower():find(q,1,true) then rows[#rows+1]={title,action,detail} end
 end
 local function confirm(k,label,fn)
  if locked() then return end
  if f.confirm==k then f.confirm=nil;fn()
  else f.confirm=k;f.message:SetText(label) end
 end
 if page=="style" then
  f.action:SetText(L("Copy to class","Für Klasse"))
  f.go=function()
   confirm("class",L("Click again to apply this look to all compatible alerts of this class.","Erneut klicken, um das Aussehen für alle passenden Alarme der Klasse zu übernehmen."),function()
    local n=0
    for _,other in ipairs(ns.alerts) do
     if other~=a and other.def.class==(a.def.class or ns.state.class) and accept(other) and P.transfer(a.s,other) then
      ns.scheduleBuild(other);n=n+1
     end
    end
    f.message:SetText(L("Updated alerts","Geänderte Alarme").." · "..n)
   end)
  end
  f.sourceHint:SetText(L("Select an alert to use its artwork here.","Wähle einen Alarm aus, um sein Aussehen zu übernehmen."))
  f.sourceHint:Show()
  if ns.alerts[a.key]~=a then f.action:Hide();f.go=nil end
  for _,other in ipairs(ns.alerts) do
   if other~=a and other.s then
    local source=ns.visualSettings(other)
    local art=ns.TEXTURES[source.texture]
    add(other.def.title.."   ·   "..(source.display=="icon" and L("Icon","Symbol") or art and art.name or ""),function()
     if locked() then return end
     local before=snapshot(a)
     if P.transfer(source,a) then
      local old=previous[a.s]
      if not old then
       local p=before.proc or {}
       old={mode=p.mode,start=p.start,last=p.last}
       for _,key in ipairs(pictureKeys) do old[key]=copy(before[key]) end
       previous[a.s]=old
      end
      if not old.style then
       old.style=before
       for _,key in ipairs(pictureKeys) do old.style[key]=copy(old[key]) end
      end
      f.save()
      f.message:SetText(L("Look copied","Aussehen kopiert"))
     else f.message:SetText(L("Different number of stacks","Andere Stapelzahl")) end
    end)
   end
  end
  f.hint:SetText(L("Search by name. Click an alert to copy its look here. Positions and rules stay unchanged.","Name suchen und Aussehen eines Alarms übernehmen. Positionen und Regeln bleiben erhalten."))
 elseif page=="gear" then
  local function choose(id)
   local new=P.add(tonumber(id))
   if new then f:Hide();ns.SelectAlert(new,"look")
   else f.message:SetText(L("Enter a valid buff spell ID.","Gültige Zauber-ID des Buffs eingeben.")) end
  end
  f.action:SetText(L("Add buff ID","Buff-ID anlegen"))
  f.go=function() choose(q) end
  for _,group in ipairs({P.items(),P.enchants()}) do
   for _,r in ipairs(group) do
    local label=(r.item and L("Equipped","Angelegt") or L("Enchant","Verzauberung")).."   ·   "..r.label.."   ·   "..(r.id or L("Enter buff ID","Buff-ID eingeben"))
    add(label,function()
     if r.item then
      f.query:SetText(tostring(r.id or ""));f.query:SetFocus()
      f.message:SetText(L("Verify the buff ID, then click Add buff ID.","Buff-ID prüfen und auf Buff-ID anlegen klicken."))
     else choose(r.id) end
    end)
   end
  end
  f.hint:SetText(L("Item spells can differ from proc buffs. Enter the actual buff ID for passive effects.","Bei passiven Effekten die tatsächliche Buff-ID eingeben. Gegenstandszauber können abweichen."))
 else
  f.action:SetText("Status")
  f.go=function() ns.commands.status(a.key) end
  for _,pair in ipairs(faq) do add(pair[1],function() f.hint:SetText(pair[2]) end,pair[2]) end
  f.hint:SetText(L("Enter a search term above, then select a question.","Oben Suchwort eingeben, dann eine Frage auswählen."))
 end
 local pages=math.max(1,math.ceil(#rows/9))
 f.index=math.min(f.index,pages)
 f.prev:SetEnabled(f.index>1);f.next:SetEnabled(f.index<pages)
 for i=1,9 do
  local item=rows[(f.index-1)*9+i]
  if item then row(f,24,176+(i-1)*34,642,item[1],item[2]):RegisterForClicks("LeftButtonUp") end
 end
 f.message:SetText(L("Page","Seite").." "..f.index.." / "..pages.."     ·     "..#rows.." "..L("results","Treffer"))
end
function P.open(a,page,save,parent)
 if not a or not a.s then return end
 local editing=page==nil or page=="display" or page=="style"
 local f
 if editing then
  if not parent then return end
  if locked() then
   if parent.editor then parent.editor:Hide() end
   return
  end
  f=parent.editor or make(parent)
  parent.editor=f
  if f:IsShown() and f.target==a and f.settings==a.s and f.page==(page or "display") then return f end
  if f.picker then f.picker:Hide() end
  f.settings=a.s
 else
  if locked() then return end
  f=P.panel or make()
  P.panel=f
  f:SetParent(parent or UIParent)
  f:SetFrameLevel((parent or UIParent):GetFrameLevel()+32)
  f:ClearAllPoints();f:SetPoint("CENTER",UIParent,"CENTER")
 end
 local update=save or function() ns.scheduleBuild(a) end
 f.previous=nil
 f.baseline=editing and snapshot(a) or nil
 function f.save(undo)
  if undo then f.previous=nil else f.previous=f.baseline end
  f.baseline=snapshot(a)
  update()
  ns.RefreshOptions(true)
  f.undo:SetEnabled(f.previous~=nil)
 end
 f.target,f.extra=a,nil
 f.page=page or "display"
 f.title:SetText(f.page=="gear" and L("Equipment","Ausrüstung") or f.page=="help" and L("Help","Hilfe") or a.def.title or addon)
 f.query:SetText("");f.index=1;f.confirm=nil
 function f.refresh()
  f.fields={}
  f.sourceHint:Hide()
  f.used=0;f.message:SetText("");f.detail:SetText("")
  for _,b in ipairs(f.rows) do b:Hide() end
  for _,sample in ipairs(f.samples) do sample.clip:Hide() end
  for _,t in ipairs(f.counts) do t:Hide() end
  f.stackRow:Hide()
  f.graphics:SetShown(editing and f.host and f.host.openGraphics~=nil or false)
  f.graphics:SetText(f.page=="style" and L("Back to graphics","Zurück zur Grafik") or L("Change graphic","Grafik ändern"))
  f.undo:SetShown(editing);f.undo:SetEnabled(f.previous~=nil)
  f.section:SetText(f.page=="gear" and L("Create an equipment alert","Alarm für Ausrüstung erstellen") or f.page=="help" and L("Search help","Hilfe durchsuchen") or "")
  for _,w in ipairs({f.query,f.prev,f.next,f.action}) do w:SetShown(f.page~="display") end
  if f.page=="display" then display(f,a) else listPage(f,a) end
 end
 f.refresh()
 f:Show()
 return f
end


-- Only the first condition is delegated to the client's aura display.
-- Additional AND conditions are checked separately, never inferred from a secret.
function P.backup(a)
 if locked() or a.native or a.group~="" or a.layout~="fixed" then return end
 local r=a.rules[1]
 local base=S.RuleSource(a,r)
 local view=S.View(a)
 if (r.unit~="player" and r.unit~="target") or r.id<=0 or r.join=="data"
  or (view~="icon" and view~="art" and view~="original") then return end
 local kind
 if r.kind=="stacks" and r.op==">=" and r.value>=1 and r.value<=10 and r.value==math.floor(r.value) then
  kind="stacks"
 elseif r.kind=="buff" or r.kind=="debuff" then
  if r.op==">=" and r.value==1 then kind="active"
  elseif r.op=="=" and r.value==0 then kind="missing" end
 end
 if not kind then return end
 for i=2,#a.rules do
  local join=a.rules[i].join
  if join=="or" or not base and join~="data" then return end
 end
 local g=S.GraphicsDraft(a)
 local s=g.s
 if view=="original" and not a.graphics and S.Original(a) then
  s=copy(S.Original(a).s)
  s.x,s.y=a.x,a.y
 elseif not a.graphics then
  s.layout,s.count,s.copyOffsets,s.perStack="center",1,{},false
 end
 local ids=base and copy(base.s.spellIDs or {}) or {}
 ids[r.id]=true
 local maelstrom=ids[408505] or ids[53817] or ids[344179]
 if maelstrom and not base then ids={[408505]=true,[53817]=true,[344179]=true} end
 s.spellIDs,s.threshold,s.invert,s.refresh=ids,math.max(1,r.value),false,0
 if kind~="stacks" then s.perStack=false end
 local proxy={def={key=maelstrom and "maelstrom" or g.key,title=a.name,kind=kind,
   unit=r.unit,filter=S.AuraFilter(r,base),anyAura=base and base.def.anyAura,
   defaultIcon=g.def.defaultIcon},s=s}
 if maelstrom and kind=="stacks" and r.value<=5 and view=="icon"
  and not a.graphics and #a.effects>0 then
  proxy.stackIcon=a
  s.reachDim=false
 end
 if ns.procBuild(proxy) then return proxy end
 return nil,true
end
function P.backupVisible(proxy,on,effect,gate,branch)
 if not proxy or not proxy.current then return end
 local c=proxy.current
 local alpha=on and ns.reachAlpha(proxy) or 0
 if on and c.variants then
  for _,v in ipairs(c.variants) do
   local idx=v.choices[effect] and effect or v.default
   local split=branch and v.choices[branch.index] and branch.index>idx
   if idx~=v.selected or split or v.split then
    local ok=true
    for key,frame in pairs(v.choices) do
     local opacity=1
     if split and key==idx then opacity=branch.other
     elseif split and key==branch.index then opacity=branch.match end
     if not pcall(frame.SetAlpha,frame,opacity) or
        not pcall(frame.SetShown,frame,key==idx or (split and key==branch.index) or false) then ok=false end
    end
    v.selected,v.split=ok and idx or nil,split
    if not ok then alpha=0 end
   end
  end
 end
 if proxy.def.kind~="stacks" then
  local gated=secret(gate) or gate~=nil
  if gated or c.wasGated then
   if not gated then gate=1 end
   for _,v in ipairs(c.visuals) do
    if not pcall(v.SetAlpha,v,gate) then alpha=0 end
   end
   c.wasGated=gated
  end
  if c.backupAlpha~=alpha then
   local shown=alpha>0
   local applied=true
   for _,v in ipairs(c.visuals) do
    if not pcall(v.SetShown,v,shown) then applied=false end
    if v.reachWrap and not pcall(v.reachWrap.SetAlpha,v.reachWrap,alpha) then applied=false end
   end
   if c.timers and not pcall(c.timers.SetAlpha,c.timers,alpha) then applied=false end
   if c.screenEdge and not pcall(c.screenEdge.SetShown,c.screenEdge,shown) then applied=false end
   c.backupAlpha=applied and alpha or nil
  end
  return
 end
 local wrap=c.stackWrap or c.container
 if alpha~=c.backupAlpha and pcall(wrap.SetAlpha,wrap,alpha) then c.backupAlpha=alpha end
end

function P.combo(a,visual)
 local s=ns.visualSettings(a)
 local p=s.proc
 if not p or not (p.last or p.mode or p.start or p.ghost or p.number or p.edge) then return end
 local max=math.min(5,s.threshold)
 local list={}
 for n=1,max do
  local cell=box(visual,1,1)
  cell:ClearAllPoints();cell:SetPoint("CENTER",UIParent,"CENTER",s.x,s.y)
  cell:SetAlpha(0)
  P.sample(cell,{def=a.def,s=s},n,1)
  if p.number==1 then
   local t=cell:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge")
   t:SetPoint("CENTER",cell,"CENTER",p.nx or 0,p.ny or 0)
   ns.applyFont(t,p.font or 26);t:SetText(n)
  end
  if n==max then P.edges(cell,p.edge) end
  list[n]=cell
 end
 a.current.phases=list
end
function P.comboAlpha(a,points,getAlpha)
 local list=a.current.phases
 if not list then return end
 for n,f in ipairs(list) do
  local alpha=0
  if points~=nil then alpha=math.min(#list,points)==n and 1 or 0
  else alpha=getAlpha(n,#list) end
  pcall(f.SetAlpha,f,alpha)
 end
end

function P.pickArc(parent,a,current,save,anchor)
 local inline=anchor~=nil or parent.host~=nil
 local f=parent.picker
 if not f then
  if inline then
   f=CreateFrame("Frame",nil,parent)
   f:SetSize(742,500)
   f:SetPoint("TOP",anchor or parent.host,"TOP")
   f:EnableMouse(true)
   ns.skin.fill(f,"BACKGROUND",.035,.055,.08,1)
  else
   f=panel("Arcs",768,630)
   P.arcPicker=f
  end
  parent.picker=f
  f.title=text(f,20,20,660,"GameFontNormalLarge")
  f.hues,f.cells={},{}
  button(f,L("Back","Zurück"),inline and 622 or 644,15,104,function() f:Hide() end)
  for j,hue in ipairs(arcHues) do
   f.hues[j]=button(f,hue,20+(inline and 118 or 122)*(j-1),58,inline and 112 or 117,function() f.hue=j;f.paint() end)
  end
  for i,title in ipairs(arcNames) do
   local b=CreateFrame("Button",nil,f)
   f.cells[i]=b
   b:SetPoint("TOPLEFT",f,"TOPLEFT",20+(i-1)%4*(inline and 177 or 183),-98-math.floor((i-1)/4)*(inline and 100 or 131))
   b:SetSize(inline and 171 or 177,inline and 96 or 126)
   b.bg=b:CreateTexture(nil,"BACKGROUND");b.bg:SetAllPoints(b)
   b.scene=b:CreateTexture(nil,"BORDER");b.scene:SetPoint("TOP");b.scene:SetSize(inline and 74 or 104,inline and 74 or 104)
   b.scene:SetTexture(media.."preview.png")
   b.image=b:CreateTexture(nil,"ARTWORK");b.image:SetPoint("TOP");b.image:SetSize(inline and 76 or 106,inline and 76 or 106)
   local label=text(b,0,inline and 76 or 105,inline and 171 or 177,"GameFontHighlightSmall");label:SetJustifyH("CENTER");label:SetText(title)
   b:SetScript("OnEnter",function(self) self.bg:SetColorTexture(.14,.28,.44,.75) end)
   b:SetScript("OnLeave",function() f.paint() end)
   b:SetScript("OnClick",function() f.save(arc(i,f.hue));f:Hide() end)
  end
  function f.paint()
   for j,b in ipairs(f.hues) do b:SetEnabled(j~=f.hue) end
   for i,b in ipairs(f.cells) do
    local k=arc(i,f.hue)
    b.bg:SetColorTexture(.16,.36,.53,k==f.key and .75 or .14)
    b.image:SetTexture(ns.TEXTURES[k].path)
   end
  end
 end
 f:SetFrameLevel(parent:GetFrameLevel()+20)
 if not inline then f:SetParent(parent);f:ClearAllPoints();f:SetPoint("CENTER",UIParent,"CENTER") end
 f.save,f.key=save,current or a.s.texture
 local _,hue=recommended(a)
 f.hue=tonumber(tostring(f.key):match("^aura_%d+_(%d+)$")) or hue
 f.title:SetText(L("Soft arcs","Weiche Bögen").."   ·   "..(a.def.title or addon))
 f.paint();f:Show()
 return f
end

-- A full-width native group shifts a clipping window by one viewport.
-- This works for missing and present auras without querying secret visibility.
function P.auraEdge(a,layout,filter,template,style)
 local c=a.current
 local w,h=UIParent:GetWidth(),UIParent:GetHeight()
 local container=CreateFrame("AuraContainer",nil,UIParent,template)
 c.containers[#c.containers+1]=container
 container:SetEnabled(false);container:Hide();container:SetAlpha(0)
 container:ClearAllPoints();container:SetPoint("TOPLEFT",UIParent,"TOPLEFT")
 local clip=layout(UIParent)
 c.frames[#c.frames+1]=clip
 clip:SetClipsChildren(true);clip:SetSize(w,h)
 clip:SetPoint("TOPLEFT",container,"TOPRIGHT",ns.showsPresent(a) and -(w+1) or -1,0)
 local root=layout(clip)
 root:SetAllPoints(UIParent)
 root:Hide()
 c.screenEdge=root
 container:SetFlowLayoutAxis(AnchorUtil.FlowLayoutAxis.Horizontal)
 container:SetFlowLayoutAnchorPoint("TOPLEFT")
 container:SetFlowLayoutGrowthDirection(1,-1)
 container:SetFlowLayoutPadding(0,0,0,0)
 container:SetFlowLayoutMaximumLineSize(w+2)
 container:AddAuraGroup("screen",a.def.filter,{candidateFilters=filter,maxFrameCount=1,
  layout={elementWidth=w+1,elementHeight=1,elementSpacing=0,lineSpacing=0,groupSpacing=0,groupLineSpacing=0},
  initializeFrame=function(b) b:SetSize(1,1);b:EnableMouse(false) end})
 container:SetUnit(a.def.unit);container:SetEnabled(true);container:Show();container:UpdateAllAuras()
 P.edges(root,style,layout)
end

function P.labels(parent,a,count,x,y)
 local s=a.s
 local p=s.proc
 local stack=a.def.kind=="stacks" or a.def.kind=="combo"
 if parent.procCount then parent.procCount:Hide() end
 if parent.procTime then parent.procTime:Hide() end
 if not p then return end
 if stack and p.number==1 then
  local t=parent.procCount or parent:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge")
  parent.procCount=t
  t:ClearAllPoints();t:SetPoint("CENTER",parent,"CENTER",(p.nx or 0)-x,(p.ny or 0)-y)
  ns.applyFont(t,p.font or 26);t:SetText(count or s.threshold);t:Show()
 end
 if not count and p.timer==1 then
  local t=parent.procTime or parent:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge")
  parent.procTime=t
  t:ClearAllPoints();t:SetPoint("CENTER",parent,"CENTER",(p.tx or 0)-x,(p.ty or (stack and -38 or -2))-y-(stack and 0 or s.size/2))
  ns.applyFont(t,p.timeSize or 16);t:SetText("7");t:Show()
 end
end

-- Reuse each rendered step until the alert is edited. This path is used when
-- counts are readable, in the standalone editor and on clients lacking slots.
function P.phase(parent,a,n,scale,token,offsetX,offsetY,remaining)
 local s=a.s
 local p=s.proc
 local old=parent.procStep
 if not p or not n or not s.threshold or s.threshold<=0 or s.threshold>10 then
  if old then old:Hide();parent.procStep=nil end
  return false
 end
 n=math.min(s.threshold,n)
 local cache=parent.steps
 if not cache or cache.token~=token or cache.scale~=scale or cache.config~=p then
  cache={token=token,scale=scale,config=p}
  parent.steps=cache
 end
 local step=cache[n]
 if old and old~=step then old:Hide() end
 if not step then
  step=box(parent,1,1,-(offsetX or 0),-(offsetY or 0))
  cache[n]=step
  if n>=math.min(s.threshold,p.start or 1) then P.sample(step,a,n,scale) end
  if n==s.threshold then P.edges(step,p.edge) end
  P.labels(step,a,n,0,0)
  if p.timer==1 then
   step.clockText=step:CreateFontString(nil,"OVERLAY","GameFontHighlightLarge")
   step.clockText:SetPoint("CENTER",step,"CENTER",p.tx or 0,p.ty or -38)
   ns.applyFont(step.clockText,p.timeSize or 16)
  end
 end
 if step.clockText then
  local seconds=remaining and math.ceil(remaining) or ""
  if step.seconds~=seconds then step.clockText:SetText(seconds);step.seconds=seconds end
 end
 if old~=step or not step:IsShown() then step:Show() end
 parent.procStep=step
 return true
end
