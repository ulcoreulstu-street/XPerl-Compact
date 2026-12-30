-- MoP aura tuples and real periodic combat log events, mocked clock.
local cfg={healPrediction=1}
function XPerl_RequestConfig(fn) fn(cfg) end
local watch={}
UIParent={}
local spellTips,auraTips={},{}
local buffs
local scanner={}
function scanner:SetOwner() end
function scanner:ClearLines() self.line=nil end
function scanner:SetSpellByID(id) self.line=spellTips[id] end
function scanner:SetHyperlink(link) self.line=spellTips[tonumber(link:match("%d+"))] end
function scanner:SetUnitBuff(unit,index,filter)
    local aura=buffs[unit] and buffs[unit][index]
    self.line=aura and auraTips[aura.id]
end
function scanner:NumLines() return self.line and 2 or 1 end
function scanner:Hide() end
XPerlHealPredictionScanTextLeft2={GetText=function() return scanner.line end}
function watch:RegisterEvent() end
function watch:SetScript(k,fn) self[k]=fn end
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
local now, hpValue = 0,600
function GetTime() return now end
function UnitExists(u) return u=="player" or u=="target" end
function UnitGUID(u) if u=="player" then return "self" elseif u=="target" then return "friend" end end
function UnitIsUnit(a,b) return a==b end
function UnitHealth() return hpValue end
function UnitHealthMax() return 2000 end
function UnitIsDeadOrGhost() return false end
function InCombatLockdown() return false end
function UnitGetIncomingHeals() return 0 end
function GetSpellHaste() return 0 end
function GetSpellInfo(id) if id==139 or id=="Renew" then return "Renew",nil,nil,nil,nil,nil,139 end end
local desc={}
function GetSpellDescription(id) return desc[id] end
buffs={}
local noPlayerFilter=false
function UnitBuff(unit,i,filter)
    assert(filter=="PLAYER" or filter=="HELPFUL")
    if noPlayerFilter and filter=="PLAYER" then return end
    local b=buffs[unit] and buffs[unit][i]
    if not b then return end
    if b.modern then return b.name,"icon",1,nil,b.duration,b.expires,b.caster,false,false,b.id end
    return b.name,b.rank or "", "icon",1,nil,b.duration,b.expires,b.caster,false,nil,b.id
end
local tex={points={}}
function tex:SetDrawLayer() end
function tex:SetTexture(path) assert(path=="Interface\\TargetingFrame\\UI-StatusBar") end
function tex:SetVertexColor(r,g,b,a) assert(b==1 and a>0) end
function tex:IsShown() return self.shown end
function tex:Show() self.shown=true end
function tex:Hide() self.shown=false end
function tex:ClearAllPoints() self.points={} end
function tex:SetPoint(...) table.insert(self.points,{...}) end
local bar={}
function bar:GetFrameLevel() return 4 end
function bar:GetWidth() return 200 end
function bar:IsVisible() return true end
function bar:CreateTexture() return tex end
local oldbar={Hide=function(self) self.hidden=true end,IsShown=function(self) return not self.hidden end}
local frame={partyid="player",statsFrame={healthBar=bar,expectedHealth=oldbar},IsVisible=function() return true end}
dofile("XPerlCompact/XPerl_HealPrediction.lua")
XPerl_HealPrediction_Update(frame)
assert(not tex.shown)
local function setBuff(unit,id,name,duration,expires,caster,modern)
    buffs[unit]={{id=id,name=name,duration=duration,expires=expires,caster=caster,modern=modern}}
    watch:OnEvent("UNIT_AURA",unit)
end
local function result(unit,n)
    local amount,source=XPerl_HealPrediction_Amount(unit)
    assert(math.abs(amount-n)<.01,("at %.1f: expected %.1f, actual %.1f (%s)"):format(now,n,amount,source))
end
local function tick(unit,id,name,amount,crit,overheal)
    watch:OnEvent("COMBAT_LOG_EVENT_UNFILTERED",now,"SPELL_PERIODIC_HEAL",false,"self","Priest",0,0,UnitGUID(unit),unit,0,0,id,name,2,amount,overheal or 0,0,crit or false)
end
-- Renew from localized live tooltip: one tick in the first five seconds.
desc[139]="Исцеляет цель на 1 200 ед. здоровья в течение 12 сек."
setBuff("player",139,"Renew",12,12,"player")
result("player",300)
assert(tex.shown)
assert(math.abs(tex.points[1][4]-60)<.01 and math.abs(tex.points[2][4]-90)<.01)
-- Four seconds in: ticks at 6 and 9 are within five seconds.
now=4; result("player",600)
-- Observed healing amounts supplant tooltip; phase follows actual haste.
now=4.5; tick("player",139,"Renew",350)
result("player",350)
now=7; tick("player",139,"Renew",350)
result("player",700)
now=11; result("player",350)
now=12; result("player",0)
XPerl_HealPrediction_Update(frame); assert(not tex.shown)
-- New application reuses recent measured tick; removal must immediately hide.
now=20; setBuff("player",139,"Renew",12,32,"player")
assert(XPerl_HealPrediction_Amount("player")>0 and tex.shown)
buffs.player={}; watch:OnEvent("UNIT_AURA","player")
result("player",0); assert(not tex.shown)
-- Foreign caster must be excluded even if custom client fails the PLAYER filter.
setBuff("player",139,"Renew",12,32,"party1")
result("player",0)
-- Unknown/custom periodic spell: no guessed amount, two ticks establish cadence.
now=40; setBuff("player",98765,"Custom HoT",12,52,"player",true)
result("player",0)
now=43; tick("player",98765,"Custom HoT",200)
result("player",0)
now=46; tick("player",98765,"Custom HoT",220)
result("player",220); assert((XPerl_HealPrediction_Amount("player"))==220)
-- Same-name shifted combat-log/aura ID, exact recipient only.
now=60; setBuff("target",98766,"Different ID",12,72,"player",true)
now=63; tick("target",98767,"Different ID",150)
now=66; tick("target",98767,"Different ID",180)
result("target",180); result("player",0)
-- Spell with explicit tick text, rank-less tuple.
now=80; desc[774]="Restores 450 health every 3 sec for 12 sec."
setBuff("player",774,"Rejuvenation",12,92,"player",true)
result("player",450)
-- Authoritative total is never added to a local estimate.
UnitGetIncomingHeals=function() return 700 end
result("player",700)
UnitGetIncomingHeals=function() return 0 end
-- Test disabled state immediately hides visual; no change to real health.
cfg.healPrediction=0; XPerl_HealPrediction_RefreshAll()
assert(not tex.shown and hpValue==600)
print("HoTs: localized tooltip, remaining ticks, observed amount/cadence, removal, foreign caster, custom aura aliases, rank-less API and no double counting passed.")

-- Sirus may return no data for PLAYER while HELPFUL supplies caster.
cfg.healPrediction=1; now=100; noPlayerFilter=true; setBuff("player",774,"Rejuvenation",12,112,"player",true)
result("player",450); assert(tex.shown)
setBuff("player",774,"Rejuvenation",12,112,"party1",true); result("player",0)
print("HoTs: missing PLAYER filter fallback and foreign-caster rejection passed.")


-- Reborn real diagnostic: rank 11 Renew has ID 25221, lasts 15 seconds,
-- and has an observed heal of 357. Its first segment must be present before
-- *any* combat-log tick, using the exact ranked spell tooltip.
noPlayerFilter=false
watch:OnEvent("SPELLS_CHANGED")
local function spellInfo(id)
    if id==139 then return "Обновление","Уровень 1",nil,nil,nil,nil,0 end
    if id==25221 then return "Обновление","Уровень 11",nil,nil,nil,nil,0 end
    if id==25222 then return "Обновление","Уровень 12",nil,nil,nil,nil,0 end
    if id==98769 then return "Обновление","Уровень 10",nil,nil,nil,nil,0 end
end
GetSpellInfo=spellInfo
-- The first-rank description is deliberately different.
desc[139]="Восстанавливает 50 ед. здоровья в течение 15 сек."
desc[25221]="Восстанавливает 1 785 ед. здоровья в течение 15 сек."
now=45624.499
setBuff("player",25221,"Обновление",15,45639.499,"player")
buffs.player[1].rank="Уровень 11"
result("player",357); assert(tex.shown)
now=45627.499; tick("player",25221,"Обновление",357)
result("player",357)
-- Another rank with same localized name must use its own exact ID.
desc[98769]="Восстанавливает 1 000 ед. здоровья в течение 15 сек."
now=45630.499; setBuff("player",98769,"Обновление",15,45645.499,"player")
result("player",200)
-- If spell description is unavailable, the actual active aura tooltip works.
desc[25222]=nil; auraTips[25222]="Восстанавливает 400 ед. здоровья раз в 3 сек."
now=45650; setBuff("player",25222,"Обновление",15,45665,"player")
result("player",400); assert(tex.shown)
-- Both tooltips missing: one observed tick is enough for a known ranked HoT.
watch:OnEvent("SPELLS_CHANGED"); desc[25221]=nil; auraTips[25222]=nil
now=45670; setBuff("player",25221,"Обновление",15,45685,"player")
result("player",0)
now=45673; tick("player",25221,"Обновление",357); result("player",357)
watch:OnUpdate(.25); assert(tex.shown)
-- A fresh same-rank application can now predict before the next first tick.
now=45690; setBuff("player",25221,"Обновление",15,45705,"player")
result("player",357)
-- No bleeding of amounts between different ranks (even with same spell name).
now=45691; setBuff("player",25222,"Обновление",15,45706,"player")
result("player",0)
print("Reborn ranked Renew: exact 25221 live tooltip before first tick, 15s duration, actual 357 tick, other rank, aura tooltip, one-tick fallback and rank isolation passed.")
