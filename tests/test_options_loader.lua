-- Exercise the real loader functions without loading the real WoW GUI.
local f=assert(io.open("XPerlCompact/XPerl_Globals.lua","rb"))
local s=f:read("*a"); f:close()
local a=assert(s:find("function XPerl_LoadOptions()",1,true))
local b=assert(s:find("-- XPerl_ImportOldConfig",a,true))
assert((loadstring or load)(s:sub(a,b-1)))()
local loaded, combat, loadCount, openCount, fail, notice=false,false,0,0,false,nil
local frame
function IsAddOnLoaded() return loaded end
function EnableAddOn() end
function LoadAddOn()
    loadCount=loadCount+1
    if fail then error("script ran too long") end
    loaded=true
    XPerl_Options={}
    XPerl_Options_Defaults=function() end
    return true
end
function InCombatLockdown() return combat end
function XPerl_Notice(msg) notice=msg end
function XPerl_UnlockFrames() openCount=openCount+1 end
function CreateFrame()
    frame={shown=true}
    function frame:SetScript(_,fn) self.tick=fn end
    function frame:Show() self.shown=true end
    function frame:Hide() self.shown=false end
    return frame
end
XPerl_QueueOptions(false)
assert(loadCount==0 and frame.shown)
frame:tick(1)
assert(loadCount==0)
combat=true; frame:tick(5); assert(loadCount==0)
combat=false; frame:tick(1.1)
assert(loadCount==1 and openCount==0 and not frame.shown)
-- Click when unloaded: load and show are separate updates.
loaded=false; XPerl_Options=nil
XPerl_QueueOptions(true)
XPerl_QueueOptions(true)
assert(loadCount==1 and openCount==0)
frame:tick(.01); assert(loadCount==2 and openCount==0)
frame:tick(.01); assert(loadCount==2 and openCount==1 and not frame.shown)
-- A throwing native loader must not unlock or loop; a later click may retry.
loaded=false; fail=true
XPerl_QueueOptions(true); frame:tick(.01)
assert(loadCount==3 and openCount==1 and not frame.shown and notice:find("script ran too long",1,true))
fail=false
XPerl_QueueOptions(true); frame:tick(.01); frame:tick(.01)
assert(loadCount==4 and openCount==2 and not frame.shown)
print("Options: deferred preload, combat guard, coalesced clicks, distinct open frame, throwing loader and explicit retry passed.")
