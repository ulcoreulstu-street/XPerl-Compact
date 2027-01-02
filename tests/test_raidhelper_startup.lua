-- Regression: SavedVariables may be absent and frame updates precede login.
local mode = arg[1] or "fresh"
local noop = function() end
local function Frame()
    local f = {events={}, corner={}, visible=false}
    function f:RegisterEvent(e) self.events[e]=true end
    function f:UnregisterEvent(e) self.events[e]=nil end
    function f:SetScript(e,fn) self[e]=fn end
    function f:Show() self.visible=true end
    function f:Hide() self.visible=false end
    function f:SetWidth(n) self.width=n end
    function f:SetHeight(n) self.height=n end
    function f:SetText(n) self.text=n end
    return setmetatable(f,{__index=function(_,k)
        if k=="LastSetView" or k=="assists" or k=="targetting" or k=="text" then return nil end
        return noop
    end})
end
for _,name in ipairs({
    "XPerl_Frame","XPerl_Assists_Frame","XPerl_MTList_Anchor","XPerl_MTTargets","XPerl_RaidHelperCheck",
    "XPerl_Assists_FrameAnchor","XPerlAssistPin","XPerl_Frame_Pin","XPerl_Frame_ToggleMTTargets",
    "XPerl_Frame_ToggleLabels","XPerl_Frame_ToggleShowMT","XPerlScrollSeperator",
    "XPerl_Target_Targetting_ScrollFrame","XPerl_Target_Assists_ScrollFrame",
    "XPerl_Player_TargettingFrame","XPerl_Target_AssistFrame","XPerl_Player_TargettingFrametext",
    "XPerl_Target_AssistFrametext","XPerl_Player","XPerl_Target",
    "XPerl_Target_Assists_ScrollChild_AssistsText","XPerl_Target_Assists_ScrollChild_TargettingText"
}) do _G[name]=Frame() end
XPERL_TOOLTIP_ASSISTING="Assisting"
XPERL_TOOLTIP_HEALERS="Healers"
XPERL_TOOLTIP_ALLONME="All on me"
XPERL_TOOLTIP_ENEMYONME="Enemy on me"
XPerlColourTable={PRIEST="|cffffffff"}
SlashCmdList={}
tinsert=table.insert
sort=table.sort
XPerl_SetModuleRevision=noop
XPerl_RequestConfig=function(fn) fn({highlight={}}) end
local registered=0
XPerl_RegisterOptionChanger=function() registered=registered+1 end
XPerl_RegisterPerlFrames=noop
XPerl_SavePosition=noop
XPerl_SetupFrameSimple=noop
local scales=0
XPerl_RegisterScalableFrame=function(f) scales=scales+1; f.corner={} end
XPerl_Compact_SetCounterVisible=function(f, v) if f then f.visible=v end end
local allocations=0
XPerl_GetReusableTable=function(...) allocations=allocations+1; return {...} end
XPerl_FreeTable=function(t) if t then for k in pairs(t) do t[k]=nil end end end
UnitClass=function() return "Priest","PRIEST" end
UnitName=function(u) if u=="player" or u=="target" then return "Impresoul" end end
UnitExists=function(u) return u=="player" or u=="target" or u=="playertarget" end
UnitIsDeadOrGhost=function() return false end
UnitIsUnit=function(a,b)
    local function canonical(u) if u=="target" or u=="playertarget" then return "player" end return u end
    return UnitExists(a) and UnitExists(b) and canonical(a)==canonical(b)
end
UnitCanAttack=function() return false end
UnitIsFriend=function() return false end
GetNumGroupMembers=function() return 0 end
GetNumSubgroupMembers=function() return 0 end
IsInRaid=function() return false end
IsLoggedIn=function() return mode=="late" end
dofile("XPerlCompact_RaidHelper/XPerl_Config.lua")
dofile("XPerlCompact_RaidHelper/XPerl_RaidHelper.lua")
dofile("XPerlCompact_RaidHelper/XPerl_AssistFrame.lua")
local sizes=0
XPerl_SetFrameSizes=function() sizes=sizes+1 end
XPerl_OnLoad(XPerl_Frame)
XPerl_Assists_OnLoad(XPerl_Assists_Frame)
assert(XPerl_Frame.events.ADDON_LOADED and XPerl_Frame.events.PLAYER_LOGIN)
assert(not XPerl_Assists_Frame.events.VARIABLES_LOADED)
assert(XPerlConfigHelper==nil)
XPerl_Assists_OnEvent(XPerl_Assists_Frame,"PLAYER_ENTERING_WORLD")
XPerl_Assists_OnEvent(XPerl_Assists_Frame,"PLAYER_DEAD")
XPerl_Assists_OnUpdate(XPerl_Assists_Frame,0.3)
XPerl_UpdateAssists()
XPerl_ShowAssists()
assert(allocations==0 and XPerlConfigHelper==nil)
XPerl_OnEvent(XPerl_Frame,"ADDON_LOADED","OtherAddon")
assert(XPerlConfigHelper==nil and registered==0)
local saved
if mode=="saved" then
    saved={TargetCounters=0, RaidHelper=0, AssistsFrame=0, TargettingFrame=0, sizeAssistsX=234, sizeAssistsY=80, AssistPinned=true}
    XPerlConfigHelper=saved
elseif mode=="malformed" then XPerlConfigHelper="invalid" end
if mode~="login-only" then XPerl_OnEvent(XPerl_Frame,"ADDON_LOADED","XPerlCompact_RaidHelper") end
if mode~="late" then
    assert(registered==0)
    XPerl_Assists_OnEvent(XPerl_Assists_Frame,"PLAYER_TARGET_CHANGED")
    XPerl_Assists_OnUpdate(XPerl_Assists_Frame,0.3)
    assert(allocations==0)
    XPerl_OnEvent(XPerl_Frame,"PLAYER_LOGIN")
end
assert(type(XPerlConfigHelper)=="table")
assert(XPerlConfigHelper.TargetCountersSelf==1)
assert(registered==2 and scales==1 and sizes==1)
XPerl_OnEvent(XPerl_Frame,"PLAYER_LOGIN")
assert(registered==2 and scales==1 and sizes==1)
assert(not XPerl_Frame.events.ADDON_LOADED and not XPerl_Frame.events.PLAYER_LOGIN)
if saved then
    assert(XPerlConfigHelper==saved and saved.TargetCounters==0 and saved.RaidHelper==0 and saved.AssistPinned)
    assert(XPerl_Assists_Frame.width==234 and XPerl_Assists_Frame.height==80)
    XPerl_Assists_OnUpdate(XPerl_Assists_Frame,0.3)
    assert(not XPerl_Player_TargettingFrame.visible and not XPerl_Target_AssistFrame.visible)
    saved.TargetCounters=1
    XPerl_Assists_OnEvent(XPerl_Assists_Frame,"PLAYER_TARGET_CHANGED")
end
XPerl_Assists_OnUpdate(XPerl_Assists_Frame,0.3)
assert(XPerl_Player_TargettingFrame.visible and XPerl_Target_AssistFrame.visible)
assert(XPerl_Player_TargettingFrametext.text==1 and XPerl_Target_AssistFrametext.text==1)
-- If configuration is ever unavailable again, skip scans rather than crashing.
XPerlConfigHelper=nil
XPerl_Assists_OnUpdate(XPerl_Assists_Frame,0.3)
XPerl_UpdateAssists()
XPerl_ShowAssists()
print("RaidHelper startup OK: "..mode)
