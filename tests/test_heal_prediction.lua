local config={highlight={HEAL=1}}
function XPerl_RequestConfig(fn) fn(config) end
local watch={}
UIParent={}
local spellTips={}
local scanner={lines={}}
function scanner:SetOwner() end
function scanner:ClearLines() self.lines={} end
function scanner:SetSpellByID(id) self.lines=spellTips[id] or {} end
function scanner:SetHyperlink(link) self.lines=spellTips[tonumber(link:match("%d+"))] or {} end
function scanner:NumLines() return #self.lines end
function scanner:Hide() end
for i=1,5 do
    _G["XPerlHealPredictionScanTextLeft"..i]={GetText=function() return scanner.lines[i] end}
end
function watch:RegisterEvent() end
function watch:SetScript(event,fn) self[event]=fn end
function CreateFrame(kind, name, parent)
    if kind=="GameTooltip" then return scanner end
    if not parent then return watch end
    local layer={level=0}
    function layer:SetAllPoints(obj) assert(obj==parent) end
    function layer:SetFrameLevel(v) self.level=v end
    function layer:GetFrameLevel() return self.level end
    function layer:EnableMouse(v) assert(v==false) end
    function layer:IsVisible() return parent:IsVisible() end
    function layer:CreateTexture() return parent:CreateTexture() end
    return layer
end
function InCombatLockdown() return false end
local incoming,current,total,exists,dead=300,600,1000,true,false
function UnitGetIncomingHeals() return incoming end
function UnitHealth() return current end
function UnitHealthMax() return total end
function UnitExists() return exists end
function UnitIsDeadOrGhost() return dead end
function UnitGUID() return "guid" end
local now=0
function GetTime() return now end
local tex={points={}}
function tex:SetDrawLayer(layer,n) assert(layer=="ARTWORK" and n==5) end
function tex:SetTexture(path) assert(path=="Interface\\TargetingFrame\\UI-StatusBar") end
function tex:SetVertexColor(r,g,b,a) assert(b==1 and a>0) end
function tex:IsShown() return self.shown end
function tex:Show() self.shown=true end
function tex:Hide() self.shown=false end
function tex:ClearAllPoints() self.points={} end
function tex:SetPoint(...) table.insert(self.points,{...}) end
local hp={width=200}
function hp:GetFrameLevel() return 4 end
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
incoming=0; watch:OnUpdate(.25); assert(not tex.shown)
incoming=500; config.healPrediction=0; XPerl_HealPrediction_RefreshAll(); assert(not tex.shown)
config.healPrediction=1; exists=false; XPerl_HealPrediction_Update(frame); assert(not tex.shown)
exists=true; dead=true; XPerl_HealPrediction_Update(frame); assert(not tex.shown)
dead=false; UnitGetIncomingHeals=function() error("unsupported") end
XPerl_HealPrediction_Update(frame); assert(not tex.shown)
local hc={ALL_HEALS=1,GetHealAmount=function() return 200 end,GetHealModifier=function() return 1.25 end}
LibStub=function(lib, silent) return hc end
check(100,150)
UnitGetIncomingHeals=function() return 100 end; check(100,120) -- do not double count
print("Prediction: native, fallback, clamped geometry, no double counting, cancelled cast, toggle, full/hidden/dead units and missing API passed.")

-- Custom server supplies no native total, but may supply a caster query.
UnitGetIncomingHeals=function(unit, caster) return caster=="player" and 175 or 0 end
check(100,135)
-- Stable HealComm v3 is supported too.
UnitGetIncomingHeals=function() return 0 end
LibStub=function(lib) if lib=="LibHealComm-3.0" then return {UnitIncomingHealGet=function() return 200 end, UnitHealModifierGet=function() return .5 end} end end
check(100,120)
LibStub=nil
-- MoP cast event signatures, direct spell tooltip and target GUID.
local selected="guid"
function UnitExists(u) return u=="player" or u=="target" end
function UnitGUID(u) return u=="player" and "self" or selected end
function UnitName(u) return u=="player" and "Impresoul" or "Friend" end
function UnitCanAssist() return true end
function GetSpellInfo(id) if id==2050 or id=="Heal" then return "Heal",nil,nil,nil,nil,nil,2050 end end
function UnitCastingInfo() return "Heal", "", "Heal", "icon", now*1000, (now+3)*1000 end
function GetSpellDescription() return "Исцеляет союзника на 1 000–1 500 ед. здоровья." end
frame.partyid="target"; total=2000; current=500
watch:OnEvent("UNIT_SPELLCAST_SENT","player","Heal","","Friend",12)
watch:OnEvent("UNIT_SPELLCAST_START","player","Heal","",12,2050)
check(50,175)
assert(XPerl_HealPrediction_Amount("target")==1250 and XPerl_HealPrediction_Amount("player")==0)
selected="new-target"
XPerl_HealPrediction_Update(frame); assert(not tex.shown)
selected="guid"
watch:OnEvent("UNIT_SPELLCAST_INTERRUPTED","player","Heal","",12,2050)
assert(XPerl_HealPrediction_Amount("target")==0 and not tex.shown)
-- Unsupported tooltip: learn actual noncritical, nonabsorbed amount from matching cast.
GetSpellDescription=function() return "unknown" end
watch:OnEvent("UNIT_SPELLCAST_SENT","player","Heal","","Friend",13)
watch:OnEvent("UNIT_SPELLCAST_START","player","Heal","",13,2050)
assert(XPerl_HealPrediction_Amount("target")==0)
watch:OnEvent("UNIT_SPELLCAST_STOP","player","Heal","",13,2050)
watch:OnEvent("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_HEAL",false,"self","Impresoul",0,0,"guid","Friend",0,0,2050,"Heal",2,800,0,0,false)
-- Modern forwarded events are supported too.
now=5
watch:OnEvent("UNIT_SPELLCAST_SENT","player","Friend","Cast-123",2050)
watch:OnEvent("UNIT_SPELLCAST_START","player","Cast-123",2050)
assert(XPerl_HealPrediction_Amount("target")==800)
check(50,130)
watch:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","Cast-123",2050)
assert(XPerl_HealPrediction_Amount("target")==0 and not tex.shown)
-- Explicit preview never alters reported incoming health.
XPerl_HealPrediction_Test()
assert(tex.shown and XPerl_HealPrediction_Amount("target")==0)
now=16; watch:OnUpdate(.25); assert(not tex.shown)
print("Prediction: explicit independent setting, per-caster API, HealComm3, Russian tooltip, learned value, cast targeting/cancellation/success and test-only preview passed.")

-- Seed an actual player frame with no old expectedHealth widget; boolean
-- profile settings and an inverse bar are valid, too.
frame.partyid="player"; frame.statsFrame.expectedHealth=nil; XPerl_Player=frame
config.healPrediction=true; config.bar={inverse=true}; UnitGetIncomingHeals=function() return 200 end
XPerl_HealPrediction_RefreshAll("player")
assert(tex.shown and math.abs(tex.points[1][4]-130)<.001 and math.abs(tex.points[2][4]-150)<.001)
assert(hp._healPredictionLayer:GetFrameLevel()==5)
print("Prediction: independent overlay and optional old widget, explicit scale and inverted HP passed.")


-- Reborn's rankful SENT has name, rank, recipient, line ID. Its START
-- supplies the real rank spell ID; GetSpellInfo's seventh value could be
-- cast time instead of an ID. Use the exact START ID, not the base spell.
watch:OnEvent("SPELLS_CHANGED")
config.bar.inverse=false
UnitGetIncomingHeals=function() return 0 end
function GetSpellInfo(id)
    if id==2061 or id=="Быстрое исцеление" then return "Быстрое исцеление","Уровень 1",nil,nil,nil,nil,1500 end
    if id==25233 then return "Быстрое исцеление","Уровень 8",nil,nil,nil,nil,1500 end
end
function UnitCastingInfo() return "Быстрое исцеление","Уровень 8","Быстрое исцеление","icon",now*1000,(now+1.5)*1000 end
function GetSpellDescription(id)
    if id==25233 then return "Исцеляет цель на 1 300–1 400 ед. здоровья." end
    if id==2061 then return "Исцеляет цель на 90 ед. здоровья." end
end
now=30; total=4305; current=2000
watch:OnEvent("UNIT_SPELLCAST_SENT","player","Быстрое исцеление","Уровень 8","Impresoul",16)
watch:OnEvent("UNIT_SPELLCAST_START","player","Быстрое исцеление","Уровень 8",16,25233)
assert(XPerl_HealPrediction_Amount("player")==1350 and tex.shown)
watch:OnEvent("UNIT_SPELLCAST_INTERRUPTED","player","Быстрое исцеление","Уровень 8",16,25233)
assert(XPerl_HealPrediction_Amount("player")==0 and not tex.shown)
-- Wrong line ID must not attach a stale SENT recipient to a different cast.
watch:OnEvent("UNIT_SPELLCAST_SENT","player","Быстрое исцеление","Уровень 8","Friend",17)
watch:OnEvent("UNIT_SPELLCAST_START","player","Быстрое исцеление","Уровень 8",18,25233)
assert(XPerl_HealPrediction_Amount("target")==0)
-- Even if the first cast was missed, the measured actual rank heals may
-- be used on the next confirmed cast to the same recipient.
GetSpellDescription=function() return nil end
watch:OnEvent("COMBAT_LOG_EVENT_UNFILTERED",now,"SPELL_HEAL",false,"self","Impresoul",0,0,"self","Impresoul",0,0,25233,"Быстрое исцеление",2,1345,657,0,nil)
now=33
watch:OnEvent("UNIT_SPELLCAST_SENT","player","Быстрое исцеление","Уровень 8","Impresoul",19)
watch:OnEvent("UNIT_SPELLCAST_START","player","Быстрое исцеление","Уровень 8",19,25233)
assert(XPerl_HealPrediction_Amount("player")==1345)
watch:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","Быстрое исцеление","Уровень 8",19,25233)
assert(XPerl_HealPrediction_Amount("player")==0)
print("Reborn ranked direct casts: actual START ID 25233, seventh return cast time, tooltip, recipient, line ID, interrupted cast and observed 1345 fallback passed.")


-- Actual Reborn report: START ID 25233 was correctly recognized, but an
-- unrelated "1" from the tooltip won over the observed 1354 HP heal.
watch:OnEvent("PLAYER_EQUIPMENT_CHANGED")
config.bar.inverse=false; now=40; total=4305; current=2000
local function flashStart(line,recipient)
    watch:OnEvent("UNIT_SPELLCAST_SENT","player","Быстрое исцеление","Уровень 8",recipient or "Impresoul",line)
    watch:OnEvent("UNIT_SPELLCAST_START","player","Быстрое исцеление","Уровень 8",line,25233)
end
local function flashStop(line)
    watch:OnEvent("UNIT_SPELLCAST_SUCCEEDED","player","Быстрое исцеление","Уровень 8",line,25233)
end
GetSpellDescription=function() return "Быстрое исцеление (Уровень 1)" end
spellTips[25233]={"Быстрое исцеление","Быстрое исцеление: Уровень 1","1 сек. — применение","Исцеляет цель на 1 300–1 400 ед. здоровья."}
flashStart(20)
assert(XPerl_HealPrediction_Amount("player")==1350 and tex.shown)
flashStop(20)
-- A rank/name header alone cannot yield 1 HP, nor a cast time.
spellTips[25233]={"Быстрое исцеление","Уровень 1","Быстрое исцеление: 1 сек."}
flashStart(21)
assert(XPerl_HealPrediction_Amount("player")==0 and not tex.shown)
flashStop(21)
-- Multiple lines in GetSpellDescription are handled separately.
GetSpellDescription=function() return "Быстрое исцеление (Уровень 1)\nИсцеляет цель на 1 300–1 400 ед. здоровья." end
flashStart(22)
assert(XPerl_HealPrediction_Amount("player")==1350 and tex.shown)
flashStop(22)
-- Measured heal for this exact rank and recipient overrides a tiny parsed
-- amount, even if the server actually returns a misleading healing clause.
watch:OnEvent("COMBAT_LOG_EVENT_UNFILTERED",now,"SPELL_HEAL",false,"self","Impresoul",0,0,"self","Impresoul",0,0,25233,"Быстрое исцеление",2,1354,79,0,nil)
GetSpellDescription=function() return "Исцеляет цель на 1 ед. здоровья." end
now=42
flashStart(23)
assert(XPerl_HealPrediction_Amount("player")==1354 and tex.shown)
check(200*2000/4305,200*(2000+1354)/4305)
flashStop(23)
-- A stale, implausible tooltip still loses to a measured sample during the
-- five-minute fallback window, but never transfer target-specific samples.
now=110
flashStart(24)
assert(XPerl_HealPrediction_Amount("player")==1354)
flashStop(24)
GetSpellDescription=function() return "Исцеляет цель на 1 200 до 1 400 ед. здоровья." end
flashStart(25,"Friend")
assert(XPerl_HealPrediction_Amount("target")==1300)
flashStop(25)
-- A credible tooltip with a recent sample chooses the sample; after the
-- fresh window it chooses the credible tooltip again.
now=45; flashStart(26)
assert(XPerl_HealPrediction_Amount("player")==1354)
flashStop(26)
now=115; flashStart(27)
assert(XPerl_HealPrediction_Amount("player")==1300)
flashStop(27)
-- Expired samples are not kept forever.
now=350; GetSpellDescription=function() return "Быстрое исцеление (Уровень 1)" end
flashStart(28)
assert(XPerl_HealPrediction_Amount("player")==0)
flashStop(28)
print("Reborn 25233 report regression: rank header rejected, effect line parsed, measured 1354 overrides bogus 1, exact-recipient geometry and bounded sample age passed.")

-- Actual alpha15 report: spell template "$s1", successful measured
-- rank 9 cast, partial native/HealComm totals, and a queued same-spell stop.
now=400; total=4549; current=2963
watch:OnEvent("PLAYER_EQUIPMENT_CHANGED")
function GetSpellInfo(id)
    if id==25235 or id==2061 or id=="Быстрое исцеление" then return "Быстрое исцеление","Уровень 9" end
end
GetSpellDescription=function() return "Восстанавливает $s1 ед. здоровья союзнику." end
spellTips[25235]={"Быстрое исцеление","Восстанавливает $s1 ед. здоровья союзнику."}
local function rank9(line)
    watch:OnEvent("UNIT_SPELLCAST_SENT","player","Быстрое исцеление","Уровень 9","Impresoul",line)
    watch:OnEvent("UNIT_SPELLCAST_START","player","Быстрое исцеление","Уровень 9",line,25235)
end
local function rank9Stop(line)
    watch:OnEvent("UNIT_SPELLCAST_STOP","player","Быстрое исцеление","Уровень 9",line,25235)
end
rank9(30)
assert(XPerl_HealPrediction_Amount("player")==0 and not tex.shown)
rank9Stop(30)
watch:OnEvent("COMBAT_LOG_EVENT_UNFILTERED",now,"SPELL_HEAL",false,"self","Impresoul",0,0,"self","Impresoul",0,0,25235,"Быстрое исцеление",2,1447,0,0,nil)
watch:OnEvent("SPELLS_CHANGED")
UnitGetIncomingHeals=function() return 1 end
LibStub=function() return {ALL_HEALS=1,GetHealAmount=function() return 357 end} end
now=403; rank9(31)
assert(XPerl_HealPrediction_Amount("player")==1447 and tex.shown)
check(200*2963/4549,200*(2963+1447)/4549)
rank9Stop(30) -- previous cast's delayed STOP cannot erase the new one
assert(XPerl_HealPrediction_Amount("player")==1447 and tex.shown)
UnitGetIncomingHeals=function() return 1500 end
assert(XPerl_HealPrediction_Amount("player")==1500) -- no double-count
UnitGetIncomingHeals=function() return 0 end
LibStub=nil
watch:OnEvent("UNIT_SPELLCAST_INTERRUPTED","player","Быстрое исцеление","Уровень 9",31,25235)
assert(XPerl_HealPrediction_Amount("player")==0 and not tex.shown)
print("Reborn alpha15 observed 1447: unresolved $s1 rejected, observed amount survives SPELLS_CHANGED, partial sources cannot mask it, delayed STOP ignored, interruption hides.")
