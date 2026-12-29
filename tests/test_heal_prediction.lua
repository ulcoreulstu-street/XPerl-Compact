local config={highlight={HEAL=1}}
function XPerl_RequestConfig(fn) fn(config) end
local watch={}
function watch:RegisterEvent() end
function watch:SetScript(event,fn) self[event]=fn end
function CreateFrame() return watch end
function InCombatLockdown() return false end
local incoming,current,total,exists,dead=300,600,1000,true,false
function UnitGetIncomingHeals() return incoming end
function UnitHealth() return current end
function UnitHealthMax() return total end
function UnitExists() return exists end
function UnitIsDeadOrGhost() return dead end
function UnitGUID() return "guid" end
function GetTime() return 0 end
local tex={points={}}
function tex:SetDrawLayer(layer,n) assert(layer=="ARTWORK" and n==5) end
function tex:SetTexture() end
function tex:Show() self.shown=true end
function tex:Hide() self.shown=false end
function tex:ClearAllPoints() self.points={} end
function tex:SetPoint(...) table.insert(self.points,{...}) end
local hp={width=200}
function hp:GetWidth() return self.width end
function hp:IsVisible() return true end
function hp:CreateTexture() return tex end
local oldbar={Hide=function(self) self.hidden=true end,IsShown=function(self) return not self.hidden end}
local frame={partyid="player",statsFrame={healthBar=hp,expectedHealth=oldbar},IsVisible=function() return true end}
dofile("XPerlCompact/XPerl_HealPrediction.lua")
XPerl_HealPrediction_Prepare(frame.statsFrame)
local function check(left,right)
    XPerl_HealPrediction_Update(frame)
    assert(tex.shown and oldbar.hidden and #tex.points==2)
    assert(math.abs(tex.points[1][4]-left)<0.0001 and math.abs(tex.points[2][4]-right)<0.0001)
end
check(120,180)
incoming=10000; check(120,200)
current=1000; XPerl_HealPrediction_Update(frame); assert(not tex.shown)
current=500; incoming=100; check(100,120)
incoming=0; watch:OnUpdate(.16); assert(not tex.shown)
incoming=500; config.highlight.HEAL=nil; XPerl_HealPrediction_RefreshAll(); assert(not tex.shown)
config.highlight.HEAL=1; exists=false; XPerl_HealPrediction_Update(frame); assert(not tex.shown)
exists=true; dead=true; XPerl_HealPrediction_Update(frame); assert(not tex.shown)
dead=false; UnitGetIncomingHeals=function() error("unsupported") end
XPerl_HealPrediction_Update(frame); assert(not tex.shown)
local hc={ALL_HEALS=1,GetHealAmount=function() return 200 end,GetHealModifier=function() return 1.25 end}
LibStub=function(lib, silent) return hc end
check(100,150)
UnitGetIncomingHeals=function() return 100 end; check(100,120) -- do not double count
print("Prediction: native, fallback, clamped geometry, no double counting, cancelled cast, toggle, full/hidden/dead units and missing API passed.")
