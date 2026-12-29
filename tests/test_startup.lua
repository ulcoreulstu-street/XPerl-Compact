local mode = arg[1] or "mixed"
local root = './'
SlashCmdList = {}
PERCENT_SYMBOL = "%"
SPELL_POWER_MANA=0
SPELL_POWER_RAGE=1
SPELL_POWER_FOCUS=2
SPELL_POWER_ENERGY=3
SPELL_POWER_RUNES=5
SPELL_POWER_RUNIC_POWER=6
SPELL_POWER_ALTERNATE_POWER=10
COMBATLOG_OBJECT_AFFILIATION_MINE=1
COMBATLOG_OBJECT_AFFILIATION_PARTY=2
COMBATLOG_OBJECT_AFFILIATION_RAID=4
GetSpellInfo = function(id)
    if mode == "none" or (mode == "mixed" and (id == 28880 or id == 1463 or id == 61648 or id == 83968 or id == 33076)) then
        return nil
    end
    return "spell:" .. tostring(id)
end
GetItemInfo = function() return nil end
GetBuildInfo = function() return "5.4.8", "test", "date", 50400 end
UnitExists = function() return false end
GetLocale = function() return "ruRU" end
XPerl_RequestConfig = function() end
XPerl_SetModuleRevision = function() end
XPerl_RegisterOptionChanger = function() end
XPerl_SetModuleRevision = function() end
XPerl_RegisterPerlFrames = function() end
bit = { band = function() end }
local no_op = function() end
CreateFrame = function(typ, name)
  local f = setmetatable({}, {__index=function() return no_op end})
  if name then _G[name] = f end
  return f
end
hooksecurefunc = no_op
LOCALIZED_CLASS_NAMES_MALE = {}
dofile(root.."XPerlCompact/XPerl_Reborn.lua")
dofile(root.."XPerlCompact/localization.lua")
assert(type(XPERL_HIGHLIGHT_SPELLS.hotSpells) == "table")
assert(type(XPerl_DefaultRangeSpells) == "table")
assert(type(XPerl_ArcaneExclusions) == "table")
if mode == "mixed" then
    assert(XPERL_HIGHLIGHT_SPELLS.hotSpells[28880] == 15)
    assert(XPERL_HIGHLIGHT_SPELLS.hotSpells["spell:774"] == 12)
    assert(XPERL_HIGHLIGHT_SPELLS.pomSpells[33076] == 30)
end
for _, file in ipairs({
    "XPerlCompact/XPerl_Absorb.lua", "XPerlCompact/XPerl_HealPrediction.lua", "XPerlCompact/XPerl.lua", "XPerlCompact/XPerl_Highlight.lua", "XPerlCompact_RaidFrames/XPerl_Raid.lua"
}) do
    local ok, err = pcall(dofile,root..file)
    print(file,ok,err or "")
    assert(ok, err)
end
assert(type(XPerl_UnitBuff) == "function")
assert(type(XPerl_Highlight) == "table")
print("Test successful: "..mode)
