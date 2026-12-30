-- Isolated regression test for the 5.4.8 profiles and aura blacklist.
format=string.format; tinsert=table.insert; sort=table.sort; strmatch=string.match
wipe=function(t) for k in pairs(t) do t[k]=nil end end
local player, combat = "Main", false
GetRealmName=function() return "Reborn" end
UnitName=function() return player end
InCombatLockdown=function() return combat end
GetSpellInfo=function(id) return "Spell "..id end
XPerl_RequestConfig=function() end
CreateFrame=function() return {RegisterEvent=function() end,SetScript=function() end} end
XPerlConfigNew={Reborn={},savedPositions={Reborn={}}}
XPerlConfigSavePerCharacter=true
XPerl_OutOfCombatQueue={}
function XPerl_GetSavePositionTable(create)
 local p=XPerlConfigNew.savedPositions.Reborn
 if create and not p[player] then p[player]={} end
 return p[player]
end
function XPerl_GiveConfig()
 XPerlDB=XPerlConfigSavePerCharacter and XPerlConfigNew.Reborn[player] or XPerlConfigNew.global
end
XPerl_OptionActions=function() end
XPerl_RestoreAllPositions=function() end
dofile("XPerlCompact/XPerl_HiddenDebuffs.lua")
dofile("XPerlCompact/XPerl_Profiles.lua")
XPerlConfigNew.Reborn.Main={player={scale=.7},target={portrait=false},maximumScale=2,hiddenDebuffs={buffs={[123]=true},debuffs={["Hidden"]=true},enable=true,target=true,player=true}}
XPerlConfigNew.savedPositions.Reborn.Main={XPerl_Player={top=100,left=30}}
XPerl_GiveConfig()
assert(XPerl_Profiles_Save("Compact"))
player="New"
XPerlConfigNew.Reborn.New={player={scale=1.2},target={portrait=true,level=true},maximumScale=1.5}
XPerl_GiveConfig()
assert(XPerl_Profiles_Apply("Compact"))
assert(XPerlDB.player.scale==.7 and XPerlDB.maximumScale==2)
assert(XPerlDB.target.portrait==false and XPerlDB.target.level==nil)
assert(XPerl_GetSavePositionTable().XPerl_Player.left==30)
assert(XPerl_Profiles_GetActive()=="Compact")
local frame=function(name) return {GetName=function() return name end} end
assert(XPerl_HiddenDebuffs_ShouldHide(frame("XPerl_Target"),"Spell 123",123,false))
assert(XPerl_HiddenDebuffs_ShouldHide(frame("XPerl_Target"),"Hidden",nil,true))
assert(not XPerl_HiddenDebuffs_ShouldHide(frame("XPerl_Player"),"Spell 123",123,false))
XPerlDB.player.scale=1.4
XPerl_GetSavePositionTable().XPerl_Player.left=999
assert(XPerlConfigNew.Reborn.Main.player.scale==.7)
assert(XPerlConfigNew.savedPositions.Reborn.Main.XPerl_Player.left==30)
combat=true
assert(not XPerl_Profiles_Apply("Compact"))
assert(XPerlDB.player.scale==1.4)
combat=false
for f,v in pairs(XPerl_OutOfCombatQueue) do assert(f(v)); XPerl_OutOfCombatQueue[f]=nil end
assert(XPerlDB.player.scale==.7)
XPerlConfigSavePerCharacter=false
XPerlConfigNew.global={player={scale=1.5}}
XPerl_GiveConfig()
assert(XPerl_Profiles_Apply("Compact"))
assert(XPerlConfigNew.global.player.scale==.7)
assert(XPerl_Profiles_Delete("Compact"))
assert(XPerl_Profiles_GetActive()==nil)
player="Main"
assert(XPerl_Profiles_GetActive()==nil)
print("Profiles: cross-character, nil flags, positions, copy isolation, combat queue, global settings, aura filters OK")

-- Previously, the left character list loaded only positions and the
-- right dropdown loaded only config. Both now use the same atomic copy.
local function valid(c)
 for _,key in ipairs({"player","pet","colour","target","targettarget","focus","party","partypet","raid","rangeFinder","highlight","highlightDebuffs","buffs","buffHelper","bar"}) do
   c[key]=c[key] or {}
 end
 return c
end
XPerlConfigSavePerCharacter=true
XPerlConfigNew.Reborn.Main=valid(XPerlConfigNew.Reborn.Main)
XPerlConfigNew.Reborn.New=valid(XPerlConfigNew.Reborn.New)
XPerlConfigNew.Reborn.ConfigOnly=valid({player={scale=.9},healPrediction=1})
XPerlConfigNew.savedPositions.saved={OldLayout={XPerl_Player={left=555}}}
XPerlConfigNew.savedPositions.Reborn.PosOnly={XPerl_Player={left=333}}
player="New"; XPerl_GiveConfig()
local entries=XPerl_Profiles_GetEntries()
assert(entries["Reborn(Main)"].config and entries["Reborn(Main)"].positions)
assert(entries["Reborn(ConfigOnly)"].config and not entries["Reborn(ConfigOnly)"].positions)
assert(not entries["Reborn(PosOnly)"].config and entries["Reborn(PosOnly)"].positions)
assert(entries.OldLayout.kind=="legacy")
assert(XPerl_Profiles_Apply("Reborn(Main)"))
assert(XPerlDB.player.scale==.7 and XPerl_GetSavePositionTable().XPerl_Player.left==30)
assert(XPerlDB.target.portrait==false and XPerl_Profiles_GetActive()==nil)
XPerlDB.player.scale=1.9; XPerl_GetSavePositionTable().XPerl_Player.left=777
assert(XPerlConfigNew.Reborn.Main.player.scale==.7 and XPerlConfigNew.savedPositions.Reborn.Main.XPerl_Player.left==30)
assert(XPerl_Profiles_Apply("Reborn(ConfigOnly)"))
assert(XPerlDB.player.scale==.9 and XPerl_GetSavePositionTable().XPerl_Player.left==777)
assert(XPerl_Profiles_Apply("OldLayout"))
assert(XPerlDB.player.scale==.9 and XPerl_GetSavePositionTable().XPerl_Player.left==555)
assert(not XPerl_Profiles_DeleteEntry("Reborn(Main)"))
assert(not XPerl_Profiles_DeleteEntry("Reborn(PosOnly)"))
assert(XPerl_Profiles_DeleteEntry("OldLayout"))
assert(not XPerl_Profiles_CanSave("Reborn(Main)") and not XPerl_Profiles_CanSave("current"))
assert(XPerl_Profiles_Save("Full"))
assert(XPerl_Profiles_DeleteEntry("Full"))
assert(XPerl_Profiles_GetActive()==nil)
print("Unified character rows: settings and position copy, config-only/legacy fallbacks, no source mutation, protected character data, named deletion passed.")
