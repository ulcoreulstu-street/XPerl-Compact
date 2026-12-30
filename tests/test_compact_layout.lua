-- texlua tests/test_compact_layout.lua
local combat = false
function InCombatLockdown() return combat end
dofile("XPerlCompact/XPerl_CompactLayout.lua")
local function region(height, level)
    local f = {height = height, level = level or 1, points = {}}
    function f:GetHeight() return self.height end
    function f:SetScale(v) self.scale=v end
    function f:GetScale() return self.scale or 1 end
    function f:GetEffectiveScale() return self.scale or 1 end
    function f:IsVisible() return not self.hidden end
    function f:HookScript(event, handler) self[event]=handler end
    function f:SetFrameStrata(v) self.strata=v end
    function f:EnableMouse(v) self.mouse=v end
    function f:SetHitRectInsets(...) self.hit={...} end
    function f:RegisterForClicks(v) self.clicks=v end
    function f:GetFontString() return self.label end
    function f:GetHighlightTexture() return self.hover end
    function f:SetJustifyH(v) self.h=v end
    function f:SetJustifyV(v) self.v=v end
    function f:GetFrameLevel() return self.level end
    function f:SetFrameLevel(value) self.level = value end
    function f:ClearAllPoints() self.points = {} end
    function f:SetPoint(...) table.insert(self.points, {...}) end
    function f:SetAllPoints(ref) self.allPoints = ref end
    function f:SetSize(w,h) self.width, self.height = w,h end
    function f:SetWidth(w) self.width=w end
    function f:SetHeight(h) self.height=h end
    function f:GetParent() return self.parent end
    function f:SetParent(parent) self.parent = parent end
    function f:SetBackdrop(value) self.backdrop = value end
    function f:Hide() self.hidden = true end
    function f:Show() self.hidden = false end
    function f:SetTexture(v) self.texture=v end
    function f:SetTexCoord(...) self.uv={...} end
    return f
end
UIParent=region(0)
UIParent.scale=0.8
local f = {
    nameFrame = region(24, 2),
    statsFrame = region(40, 2),
    portraitFrame = region(62, 3),
    highlight = region(0),
}
f.highlight.tex = region(0)
function f:HookScript(event, handler) self[event]=handler end
function f:IsVisible() return not self.hidden end
f.portraitFrame.scale=1.2
f.portraitFrame.portrait3D=region(52)

local function check(portrait, right, leftAnchor, rightAnchor, y)
    XPerl_Compact_UpdateHighlight(f, portrait, right)
    assert(#f.highlight.points == 2)
    local a,b = f.highlight.points[1],f.highlight.points[2]
    assert(a[1]=="TOPLEFT" and a[2]==leftAnchor and a[4]==0 and a[5]==0)
    assert(b[1]=="BOTTOMRIGHT" and b[2]==rightAnchor and b[4]==0 and b[5]==y)
    assert(f.highlight.tex.allPoints==f.highlight)
end
check(1,false,f.portraitFrame,f.statsFrame,0)
check(1,true,f.nameFrame,f.portraitFrame,0)
check(nil,false,f.nameFrame,f.statsFrame,0)
check(nil,true,f.nameFrame,f.statsFrame,0)
f.statsFrame.height = 60
check(1,false,f.portraitFrame,f.statsFrame,0)
check(1,true,f.nameFrame,f.portraitFrame,-20)
f.portraitFrame.height=102
check(1,false,f.portraitFrame,f.statsFrame,-20)
check(1,true,f.nameFrame,f.portraitFrame,0)
local saved = f.highlight.points
combat=true
XPerl_Compact_UpdateHighlight(f,nil,true)
assert(f.highlight.points==saved)
combat=false
local badge = region(20)
badge.backdrop={}; badge.gradient=region(18); badge.label=region(18); badge.hover=region(18)
XPerl_Compact_PositionCounter(f,badge,true,false)
assert(badge.parent==UIParent and badge.points[1][1]=="TOPLEFT" and badge.points[1][2]==f.portraitFrame)
assert(badge.width==20 and badge.height==18 and badge.level==100 and badge.backdrop==nil and badge.gradient.hidden)
assert(badge.strata=="DIALOG" and badge.mouse and badge.clicks=="LeftButtonUp")
assert(badge.hit[1]==-1 and badge.hit[2]==-1 and badge.hit[3]==-1 and badge.hit[4]==-1)
assert(badge.label.allPoints==badge and badge.label.h=="CENTER" and badge.label.v=="MIDDLE")
assert(badge.hover.allPoints==badge)
assert(math.abs(badge.scale-1.5)<0.0001 and not f.portraitFrame.portrait3D.mouse)
XPerl_Compact_SetCounterVisible(badge,true)
assert(not badge.hidden)
f.hidden=true; f:OnHide(); assert(badge.hidden)
f.hidden=false; f:OnShow(); assert(not badge.hidden)
f.portraitFrame.scale=1.6; badge:OnUpdate(); assert(badge.scale==2)
XPerl_Compact_SetCounterVisible(badge,false)
assert(badge.hidden); f:OnShow(); assert(badge.hidden)
XPerl_Compact_PositionCounter(f,badge,true,true)
assert(badge.points[1][1]=="TOPRIGHT" and badge.points[1][4]==-2)
XPerl_Compact_PositionCounter(f,badge,nil,true)
assert(badge.points[1][1]=="TOPLEFT" and badge.points[1][2]==f.nameFrame)
local savedCounter=badge.points
combat=true
XPerl_Compact_PositionCounter(f,badge,true,false)
assert(badge.points==savedCounter)
combat=false
XPerl_Compact_PositionCounter(f,nil,true,false)
XPerl_Compact_PositionCounter(nil,badge,true,false)
print("Compact layout: normal/tall stats and portrait, no portrait, both counters, optional modules and combat guard passed.")

-- Own class defaults are migrated once, without changing any other option.
local legacy = {player={classIcon=1, scale=1.5},target={classIcon=1},focus={classIcon=1}}
XPerl_Compact_InitPlayerClassIcon(legacy)
assert(legacy.player.classIcon==nil and legacy.player._compactClassIconInitialized)
assert(legacy.player.scale==1.5 and legacy.target.classIcon==1 and legacy.focus.classIcon==1)
legacy.player.classIcon=1
XPerl_Compact_InitPlayerClassIcon(legacy)
assert(legacy.player.classIcon==1)
XPerl_Compact_InitPlayerClassIcon(nil)
XPerl_Compact_InitPlayerClassIcon({})

local icon, texture = region(16),region(16)
f.nameFrame.height=24
XPerl_Compact_PositionClassIcon(f,icon,texture)
assert(icon.width==14 and icon.height==14 and #icon.points==1)
assert(icon.points[1][1]=="RIGHT" and icon.points[1][2]==f.nameFrame and icon.points[1][4]==-5)
assert((f.nameFrame.height-icon.height)/2==5 and texture.allPoints==icon)
f.nameFrame.height=20
XPerl_Compact_PositionClassIcon(f,icon,texture)
assert(icon.width==10 and icon.height==10)
f.nameFrame.height=24
combat=true
local old=icon.points
XPerl_Compact_PositionClassIcon(f,icon,texture)
assert(icon.points==old and icon.width==10)
combat=false

-- Target/focus rounded class strips share the source atlas and have
-- contiguous geometry and UVs. They must not show the original square,
-- allocate new strips on target swaps, or change anchors in combat.
local rounded=region(14, 3)
rounded.classTexture=region(14)
rounded.created=0
function rounded:CreateTexture(name,layer)
    assert(not combat and layer=="ARTWORK")
    self.created=self.created+1
    return region(0)
end
XPerl_Compact_InitRoundedClassIcon(rounded, rounded.classTexture)
assert(rounded.created==7 and rounded.classTexture.hidden)
XPerl_Compact_InitRoundedClassIcon(rounded, rounded.classTexture)
assert(rounded.created==7)
XPerl_Compact_PositionClassIcon(f, rounded, rounded.classTexture)
XPerl_Compact_SetRoundedClassIcon(rounded, .25, .5, .75, 1)
local function near(a,b) assert(math.abs(a-b)<.00001, tostring(a).." ~= "..tostring(b)) end
for i,strip in ipairs(rounded._compactClassStrips) do
    assert(not strip.hidden and strip.texture:find("UI%-CharacterCreate%-Classes"))
    assert(#strip.points==2)
    local a,b=strip.points[1],strip.points[2]
    near(strip.uv[1], .25 + .25*a[4]/14)
    near(strip.uv[2], .5 + .25*b[4]/14)
    near(strip.uv[3], .75 - .25*a[5]/14)
    near(strip.uv[4], 1 - .25*b[5]/14)
    if i>1 then
        local prev=rounded._compactClassStrips[i-1]
        near(prev.uv[4], strip.uv[3]) -- no gaps
    end
end
assert(rounded.classTexture.hidden)
local first, middle, last=rounded._compactClassStrips[1],rounded._compactClassStrips[4],rounded._compactClassStrips[7]
assert(first.points[1][4]>0 and last.points[1][4]>0 and middle.points[1][4]==0)
local saved = first.points
combat=true
XPerl_Compact_SetRoundedClassIcon(rounded, 0, .25, 0, .25)
XPerl_Compact_PositionClassIcon(f, rounded, rounded.classTexture)
assert(first.points==saved and first.uv[1]<.25 and rounded.created==7 and rounded.classTexture.hidden)
combat=false
f.nameFrame.height=20
XPerl_Compact_PositionClassIcon(f,rounded,rounded.classTexture)
near(first.points[1][4], .105*10)
f.nameFrame.height=24
-- Separate sword slot cannot overlap the class or no-portrait level badge.
f.nameFrame.combatIcon=region(32)
for _,c in ipairs({
    {portrait=1,classIcon=1,level=1},
    {portrait=1,level=1},
    {classIcon=1,level=1},
    {level=1},
    {classIcon=1,classText=1,level=1},
    {},
}) do
    f.conf=c
    XPerl_Compact_PositionTargetCombatIcon(f)
    local sword=f.nameFrame.combatIcon
    assert(sword.width==14 and sword.height==14 and #sword.points==1)
    local right=-sword.points[1][4]
    if c.classIcon and not c.classText then assert(right>=19) end
    if not c.portrait and c.level then
        assert(right>=(c.classIcon and not c.classText and 54 or 34))
    end
    assert(XPerl_Compact_TargetNameRightInset(c)>=right+14)
end
print("Rounded icons: clipped UVs and contiguous strips, combat-safe target swaps, non-overlapping sword/level/class/name slots passed.")

-- Backdrop replacement must preserve both independent picker colors.
local function makePanel()
    local r=region(24)
    r.bg={0.27,0.32,0.44,0.65}
    r.edge={0.7,0.6,0.8,0.9}
    r.bd={bgFile="flat-bg",edgeFile="client-tooltip",edgeSize=16,tile=true,tileSize=32,
        insets={left=4,right=4,top=4,bottom=4}}
    function r:GetBackdrop() return self.bd end
    function r:GetBackdropColor() return table.unpack(self.bg) end
    function r:GetBackdropBorderColor() return table.unpack(self.edge) end
    function r:SetBackdrop(bd)
        -- WoW copies the descriptor. Simulate reset of the picker colors.
        self.bd={bgFile=bd.bgFile,edgeFile=bd.edgeFile,edgeSize=bd.edgeSize,tile=bd.tile,tileSize=bd.tileSize,
          insets={left=bd.insets.left,right=bd.insets.right,top=bd.insets.top,bottom=bd.insets.bottom}}
        self.bg={1,1,1,1}; self.edge={1,1,1,1}
    end
    function r:SetBackdropColor(...) self.bg={...} end
    function r:SetBackdropBorderColor(...) self.edge={...} end
    return r
end
local mainPanel, otherPanel = makePanel(),makePanel()
local unit={FlashFrames={mainPanel,otherPanel}, partyid="player"}
XPerl_Compact_UseThinBorder(unit)
assert(unit.edgeFile:find("XPerl_CrispEdge",1,true) and unit.edgeSize==16 and unit.edgeInsets==4)
assert(mainPanel.bd.edgeFile==unit.edgeFile and otherPanel.bd.edgeFile==unit.edgeFile)
assert(mainPanel.bd.bgFile=="flat-bg" and mainPanel.bd.insets.right==4 and mainPanel.bd.tileSize==32)
assert(mainPanel.bg[1]==0.27 and mainPanel.bg[4]==0.65 and mainPanel.edge[1]==0.7 and mainPanel.edge[4]==0.9)

-- Exercise the actual aura-border implementation, including a switch between
-- frame types and restoring the normal border after a debuff.
local file=assert(io.open("XPerlCompact/XPerl.lua","rb"))
local code=file:read("*a");file:close()
local begin=assert(code:find("local bgDef = {bgFile =",1,true))
local stop=assert(code:find("-- XPerl_GetSavePositionTable",begin,true))
local config={highlightDebuffs={enable=1,border=1,frame=1},target={highlightDebuffs={}},
    colour={frame={r=0.27,g=0.32,b=0.44,a=0.65},border={r=0.7,g=0.6,b=0.8,a=0.9}}}
local getShow=function(c) return c.Magic end
local loadFn=loadstring or load
local factory=assert(loadFn("local conf, getShow, ArcaneExclusions = ...\n"..code:sub(begin,stop-1)))
factory(config,getShow,{})
DebuffTypeColor={Magic={r=0.1,g=0.2,b=1}}
local hasAura=true
function UnitClass() return "Warrior","WARRIOR" end
function UnitDebuff(_,i)
    if hasAura and i==1 then return "Spell",nil,"icon",1,"Magic" end
end
local standard={FlashFrames={makePanel()}}
XPerl_CheckDebuffs(standard,"party1",true)
assert(standard.FlashFrames[1].bd.edgeSize==16)
XPerl_CheckDebuffs(unit,"player",false)
assert(mainPanel.bd.edgeFile:find("XPerl_CrispEdge",1,true) and mainPanel.bd.edgeSize==16)
assert(mainPanel.edge[3]==1)
hasAura=false
XPerl_CheckDebuffs(unit,"player",false)
assert(mainPanel.bd.edgeFile==unit.edgeFile and mainPanel.bd.edgeSize==16 and mainPanel.bd.insets.left==4)
assert(mainPanel.bg[1]==0.27 and mainPanel.edge[1]==0.7)
XPerl_CheckDebuffs(standard,"party1",true)
assert(standard.FlashFrames[1].bd.edgeSize==16 and standard.FlashFrames[1].bd.insets.left==4)
print("Compact appearance: one-time class-icon default, optional re-enable, inset geometry, independent picker colors and normal/debuff border transitions passed.")

local small={FlashFrames={makePanel()},edgeFile="Interface\\Addons\\XPerlCompact\\Images\\XPerl_CrispEdgeSmall",edgeSize=10,edgeInsets=2}
hasAura=true
XPerl_CheckDebuffs(small,"raid1",false)
assert(small.FlashFrames[1].bd.edgeFile==small.edgeFile and small.FlashFrames[1].bd.edgeSize==10)
assert(small.FlashFrames[1].edge[3]==1 and small.FlashFrames[1].bd.insets.left==2)
hasAura=false
XPerl_CheckDebuffs(small,"raid1",false)
assert(small.FlashFrames[1].bd.edgeFile==small.edgeFile and small.FlashFrames[1].edge[1]==0.7)
print("Crisp edges: normal/small atlas survives debuff colouring with original dimensions.")
