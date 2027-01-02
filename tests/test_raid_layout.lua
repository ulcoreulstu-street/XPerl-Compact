-- Raid preview/secure headers, independent group scales and profile migration.
local combat = false
local inRaid = false
local members = {}
local noop = function() end
local function frame(x)
    local f={scale=1,left=x or 0,top=500,width=80,shown=false,attrs={}}
    function f:GetScale() return self.scale end
    function f:GetEffectiveScale() return self.scale end
    function f:GetLeft() return self.left end
    function f:GetTop() return self.top end
    function f:GetWidth() return self.width end
    function f:SetScale(v) assert(not combat); self.scale=v end
    function f:ClearAllPoints() assert(not combat) end
    function f:SetPoint(a,b,c,x,y) assert(not combat); self.left=x or 0; self.top=y or 0 end
    function f:SetWidth(v) self.width=v end
    function f:SetHeight(v) self.height=v end
    function f:Show() assert(not combat); self.shown=true end
    function f:Hide() assert(not combat); self.shown=false end
    function f:IsShown() return self.shown end
    function f:SetAttribute(k,v) assert(not combat); self.attrs[k]=v end
    function f:GetParent() return self.parent end
    function f:EnableMouse(v) self.mouse=v end
    return setmetatable(f,{__index=function(_,k) return noop end})
end
UIParent=frame()
InCombatLockdown=function() return combat end
XPerl_OutOfCombatQueue={}
XPerl_ProtectedCall=function(fn,self) if combat then XPerl_OutOfCombatQueue[fn]=false else fn(self) end end
XPerl_GetReusableTable=function(...) return {...} end
XPerl_FreeTable=function(t) if t then for k in pairs(t) do t[k]=nil end end end
XPerl_CopyTable=noop
PERCENT_SYMBOL="%"
XPERL_RAID_GROUP="Group %d"
LOCALIZED_CLASS_NAMES_MALE={}
local classes={"WARRIOR","ROGUE","HUNTER","MAGE","WARLOCK","PRIEST","DRUID","SHAMAN","PALADIN","DEATHKNIGHT","MONK"}
local cfg={raid={enable=1, titles=1, group={1, true, 1, 1, 1,0,false,nil,false,0,true}, scale=1.64, sortByRole=0, sortByClass=0, spacing=0,anchor="TOP",class={}},party={},colour={frame={r=0,g=0,b=0,a=1},border={r=1,g=1,b=1}}}
for i,c in ipairs(classes) do cfg.raid.class[i]={name=c,enable=1}; LOCALIZED_CLASS_NAMES_MALE[c]=c end
tinsert=table.insert
NORMAL_FONT_COLOR={r=1,g=1,b=1}
HIGHLIGHT_FONT_COLOR=NORMAL_FONT_COLOR
XPERL_HIGHLIGHT_SPELLS={hotSpells={}}
XPerl_RebornSpellKey=function(id) return id end
GetSpellInfo=function(id) return "Spell"..id end
XPerl_Absorb_RaidExtra=function() return 0 end
XPerl_RequestConfig=function(fn) fn(cfg) end
XPerl_RegisterOptionChanger=noop
GetNumGroupMembers=function() return #members end
IsInRaid=function() return inRaid end
IsInInstance=function() return false,"none" end
UnitName=function(u) return u end
UnitIsUnit=function(a,b) return a==b end
UnitIsAFK=function() return false end
UnitIsDND=function() return false end
GetRaidRosterInfo=function(i) local m=members[i]; return "Name"..i,0,m[1],80,m[2],m[2] end
dofile("XPerlCompact/XPerl_CompactLayout.lua")
XPerl_Compact_InitRaidLayout(cfg)
assert(cfg.raid.scaleExtra==1.64 and cfg.raid.group[1] and cfg.raid.group[2])
assert(not cfg.raid.group[6] and not cfg.raid.group[7] and not cfg.raid.group[8])
assert(not cfg.raid.sortByRole and not cfg.raid.sortByClass)
cfg.raid.scaleExtra=.8
XPerl_Compact_InitRaidLayout(cfg)
assert(cfg.raid.scaleExtra==.8)
for i=1,11 do
    local title=frame(i*100)
    title.text=frame()
    title.virtual=frame()
    local header=frame()
    header.parent=title
    _G["XPerl_Raid_Title"..i]=title
    _G["XPerl_Raid_Grp"..i]=header
end
XPerl_Raid_Frame=frame()
dofile("XPerlCompact_RaidFrames/XPerl_Raid.lua")
XPerl_Raid_OnLoad(XPerl_Raid_Frame)
local function verify(i,enabled,preview)
    local title=_G["XPerl_Raid_Title"..i]
    local header=_G["XPerl_Raid_Grp"..i]
    assert(header:IsShown()==enabled, "header "..i)
    assert(title.virtual:IsShown()==preview, "virtual "..i)
    assert(title.mouse==preview, "mouse "..i)
end
XPerlLocked=0
XPerl_Raid_ChangeAttributes()
XPerl_RaidTitles()
for i=1,11 do verify(i,i<=5 or i==11,i<=5 or i==11) end
assert(XPerl_Raid_Grp11.attrs.groupFilter:match("^11,"))
assert(XPerl_Raid_Grp6.attrs.groupFilter=="")
assert(XPerl_Raid_Grp1.attrs.startingIndex==1)
XPerl_ScaleRaid()
for i=1,11 do
 local f=_G["XPerl_Raid_Title"..i]
 assert(f.scale==(i<=5 and 1.64 or .8))
 assert(math.abs(f.left*f.scale-i*100)<.001)
end
cfg.raid.scale=1.2
XPerl_ScaleRaid()
assert(XPerl_Raid_Title1.scale==1.2 and XPerl_Raid_Title6.scale==.8)
cfg.raid.group[6]=true
cfg.raid.group[2]=0
XPerl_Raid_ChangeAttributes()
XPerl_RaidTitles()
verify(2,false,false)
verify(6,true,true)
XPerlLocked=1
inRaid=true
members={{1,"PRIEST"},{6,"PRIEST"},{11,"MAGE"},{2,"MAGE"}}
XPerl_Raid_Position()
assert(XPerl_RaidGroupCounts()[6]==1)
assert(XPerl_Raid_Title6.text:IsShown())
assert(not XPerl_Raid_Title2.text:IsShown())
assert(not XPerl_Raid_Title5.text:IsShown())
assert(not XPerl_Raid_Title6.virtual:IsShown())
cfg.raid.sortByClass=true
cfg.raid.class[4].enable=0
XPerl_Raid_ChangeAttributes()
XPerl_Raid_Position()
assert(XPerl_Raid_Grp6:IsShown() and not XPerl_Raid_Grp4:IsShown())
assert(XPerl_RaidGroupCounts()[6]==2 and XPerl_RaidGroupCounts()[4]==0)
cfg.raid.sortByClass=0
cfg.raid.sortByRole=true
XPerl_Raid_ChangeAttributes()
XPerl_Raid_Position()
assert(XPerl_RaidGroupCounts()[1]==2 and XPerl_RaidGroupCounts()[6]==0)
assert(XPerl_Raid_Grp6.attrs.startingIndex==26)
assert(XPerl_Raid_Grp6.attrs.maxColumns==1)
cfg.raid.sortByRole=0
XPerl_Raid_ChangeAttributes()
assert(XPerl_Raid_Grp6.attrs.startingIndex==1 and XPerl_Raid_Grp6.attrs.groupFilter:match("^6,"))
combat=true
XPerl_RaidTitles(); XPerl_ScaleRaid(); XPerl_Raid_ChangeAttributes(); XPerl_Raid_HideShowRaid(); XPerl_Raid_Position()
assert(XPerl_OutOfCombatQueue[XPerl_RaidTitles]~=nil and XPerl_OutOfCombatQueue[XPerl_ScaleRaid]~=nil)
combat=false
cfg.raid.enable=0
XPerlLocked=0
XPerl_Raid_HideShowRaid(); XPerl_RaidTitles()
for i=1,11 do verify(i,false,false) end
print("Raid layout: old profile, 11 panels, separate scaling, disabled previews/headers, class/role modes, combat deferral passed.")
-- Exercise the actual option-panel alignment helpers without loading the full UI.
local file=assert(io.open("XPerlCompact_Options/XPerl_FrameOptions.lua","rb"))
local source=file:read("*a"); file:close()
local a=assert(source:find("-- Raid alignment works",1,true))
local b=assert(source:find("-------------------------- LAYOUT STUFF",a,true))
local e=assert(source:sub(a,b-1):match("^.*()--------------------------------------------------------------------"))
assert(load(source:sub(a,a+e-2)))()
XPerlDB=cfg
XPerl_Options={raidAlign="all"}
XPerl_SavePosition=noop
floor=math.floor
cfg.raid.enable=true
for i=1,11 do cfg.raid.group[i]=i<=5 or i==7 end
XPerl_Raid_AlignTop()
XPerl_Raid_SetGap(4)
assert(XPerl_Raid_GetGap()==4)
local f5,f6,f7=XPerl_Raid_Title5,XPerl_Raid_Title6,XPerl_Raid_Title7
assert(math.abs(f7.left*f7.scale-f5.left*f5.scale-f5.width*f5.scale-4)<.001)
assert(math.abs(f7.top*f7.scale-f5.top*f5.scale)<.001)
assert(math.abs(f6.left*f6.scale-600)<.001)
XPerl_Options.raidAlign="last4"
XPerl_Raid_SetGap(0)
assert(XPerl_Raid_GetGap()==0)
XPerl_Options.raidAlign="all"
for i=1,11 do cfg.raid.group[i]=false end
XPerl_Raid_AlignTop(); XPerl_Raid_AlignLeft(); XPerl_Raid_SetGap(4)
assert(XPerl_Raid_GetGap()==0)
print("Raid alignment: mixed scales, enabled panels only, empty selection passed.")
local a2=assert(source:find("function XPerl_Options_RaidFirstFive",1,true))
local b2=assert(source:find("-- XPerl_Options_SetupStatsFrames",a2,true))
assert(load(source:sub(a2,b2-1)))()
local panel={GetName=function() return "TestGroups" end}
local button={GetParent=function() return panel end}
for i=1,11 do
    local f=frame()
    function f:SetChecked(v) self.checked=v end
    _G["TestGroups_Grp"..i]=f
end
local changes=0
XPerl_Raid_ChangeAttributes=function() changes=changes+1 end
XPerl_Raid_OptionActions=function() changes=changes+1 end
local savedScale=cfg.raid.scaleExtra
local savedClass=cfg.raid.class[4].enable
XPerl_Options_RaidFirstFive(button)
assert(changes==2 and cfg.raid.scaleExtra==savedScale and cfg.raid.class[4].enable==savedClass)
for i=1,11 do assert(cfg.raid.group[i]==(i<=5) and _G["TestGroups_Grp"..i].checked==(i<=5)) end
print("Raid preset: groups 1–5 only, class filters and scales preserved.")
