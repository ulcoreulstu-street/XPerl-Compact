-- Mock 5.4.8 native absorb APIs and frame regions; no game is required.
local combat = false
function InCombatLockdown() return combat end
local config = {}
function XPerl_RequestConfig(callback) callback(config) end
local function region(name, h)
    local r = {name=name, height=h or 0, width=100, shown=true, points={}}
    function r:GetName() return self.name end
    function r:GetHeight() return self.height end
    function r:GetWidth() return self.width end
    function r:GetFrameLevel() return 2 end
    function r:SetFrameLevel(v) self.level=v end
    function r:SetHeight(v) self.height=v end
    function r:SetWidth(v) self.width=v end
    function r:SetPoint(...) table.insert(self.points,{...}) end
    function r:ClearAllPoints() self.points={} end
    function r:SetAllPoints(frame) self.allPoints=frame end
    function r:Hide() self.shown=false end
    function r:Show() self.shown=true end
    function r:IsShown() return self.shown end
    function r:IsVisible() return self.shown end
    function r:EnableMouse(v) self.mouse=v end
    function r:SetMinMaxValues(a,b) self.min=a; self.max=b end
    function r:SetValue(v) self.value=v end
    function r:SetText(v) self.text=v end
    function r:SetStatusBarTexture(v) self.texture=v end
    function r:SetStatusBarColor(...) self.color={...} end
    function r:SetTexture(...) self.texture={...} end
    function r:SetVertexColor(...) self.color={...} end
    function r:SetDrawLayer(...) end
    function r:SetJustifyH(...) end
    function r:SetJustifyV(...) end
    function r:SetTextColor(...) end
    function r:CreateTexture(_,layer)
        local t=region()
        self[layer]=t
        self.textures=self.textures or {}
        self.textures[#self.textures+1]=t
        return t
    end
    function r:CreateFontString()
        local label=region()
        if not self.label then self.label=label else self.sideLabel=label end
        return label
    end
    function r:RegisterEvent(event) if event=="UNIT_HEAL_ABSORB_AMOUNT_CHANGED" then error("unknown event") end end
    function r:SetScript(name, fn) self[name]=fn end
    return r
end
local bars = {}
function CreateFrame(typ, name, parent)
    local r=region(name)
    if typ=="StatusBar" then table.insert(bars,r) end
    return r
end
local exists=true
function UnitExists(unit) return exists end
local maxHP,currentHP=2000,2000
function UnitHealthMax(unit) return maxHP end
function UnitHealth(unit) return currentHP end
local dmg, heal=500,250
dofile("XPerlCompact/XPerl_Absorb.lua")
local function unit(name)
    local frame=region(name,62)
    frame.partyid="player"
    frame.portraitFrame=region(name.."portraitFrame",62)
    frame.nameFrame=region(name.."nameFrame",24)
    frame.statsFrame=region(name.."statsFrame",40)
    frame.statsFrame.healthBar=region(name.."healthBar",20)
    frame.statsFrame.manaBar=region(name.."manaBar",10)
    return frame
end
local frame=unit("XPerl_Player")
XPerl_Player=frame
local cfg=config.absorb
assert(not cfg.enable and cfg.party and cfg.raid and not cfg.healAbsorb.enable)
cfg.enable=1; cfg.healAbsorb.enable=1
assert(XPerl_Absorb_PrepareLayout(frame)==0)
assert(#bars==0 and frame.statsFrame.height==40)
assert(XPerl_Absorb_APIStatus():find("UnitGetTotalAbsorbs",1,true))
function UnitGetTotalAbsorbs(unit) return dmg end
function UnitGetTotalHealAbsorbs(unit) return heal end
assert(XPerl_Absorb_APIStatus()=="")
assert(XPerl_Absorb_PrepareLayout(frame)==12)
assert(frame.statsFrame.height==52 and frame.portraitFrame.height==74)
XPerl_Absorb_LayoutRows(frame)
assert(bars[1].shown and bars[1].value==500 and bars[1].label.text=="500" and bars[1].mouse==false)
assert(bars[1].points[1][1]=="BOTTOMLEFT" and bars[1].height==11)
local healOverlay=frame.statsFrame.healthBar.ARTWORK
assert(healOverlay.shown and healOverlay.width==12.5)
assert(not bars[2].shown)
assert(XPerl_Absorb_PrepareLayout(frame)==12 and frame.statsFrame.height==52)
-- independent modes, both separate, no accumulation
cfg.healAbsorb.separateBar=1; cfg.healAbsorb.overlay=nil
assert(XPerl_Absorb_PrepareLayout(frame)==24)
XPerl_Absorb_LayoutRows(frame)
assert(frame.statsFrame.height==64 and bars[2].shown and bars[2].points[1][5]==13)
assert(not healOverlay.shown)
-- same base height explicitly reset by native options
XPerl_Absorb_SetNativeHeight(frame.statsFrame,40)
assert(XPerl_Absorb_PrepareLayout(frame)==24 and frame.statsFrame.height==64)
-- unit disappears; bars do not retain previous unit's values
exists=false; XPerl_Absorb_Update(frame)
assert(not bars[1].shown and not bars[2].shown)
exists=true
dmg=0; heal=100; XPerl_Absorb_Update(frame)
assert(bars[1].label.text=="0" and bars[2].value==100)
frame.statsFrame.healthBar.percent=region("percent")
XPerl_Absorb_Update(frame)
assert(not bars[1].label.shown and bars[1].label.text=="" and bars[1].sideLabel.shown and bars[1].sideLabel.text=="0")
assert(bars[2].sideLabel.text=="100" and bars[2].sideLabel.points[1][1]=="LEFT" and bars[2].sideLabel.points[1][3]=="RIGHT")
dmg=15400; XPerl_Absorb_Update(frame); assert(bars[1].sideLabel.text=="15.4K")
frame.statsFrame.healthBar.percent:Hide(); XPerl_Absorb_Update(frame)
assert(bars[1].label.shown and not bars[1].sideLabel.shown)
-- a throwing getter cannot break updates
UnitGetTotalAbsorbs=function() error("not implemented") end
XPerl_Absorb_Update(frame); assert(bars[1].value==0)
UnitGetTotalAbsorbs=function() return 600 end
-- protected dimensions are not changed in combat
combat=true; cfg.enable=nil; cfg.healAbsorb.enable=nil
assert(XPerl_Absorb_PrepareLayout(frame)==24 and frame.statsFrame.height==64)
combat=false; assert(XPerl_Absorb_PrepareLayout(frame)==0)
XPerl_Absorb_LayoutRows(frame)
assert(frame.statsFrame.height==40 and frame.portraitFrame.height==62 and not bars[1].shown and not bars[2].shown)
-- party/raid scope toggles and raid dimensions
cfg.enable=1; cfg.party=nil; cfg.raid=1
local party=unit("XPerl_party1")
assert(XPerl_Absorb_PrepareLayout(party)==0 and party.statsFrame.height==41)
cfg.party=1; assert(XPerl_Absorb_PrepareLayout(party)==12 and party.height==72)
cfg.party=nil; assert(XPerl_Absorb_PrepareLayout(party)==0 and party.height==60)
local raid=unit("XPerl_Raid_Grp1UnitButton1")
XPerl_Absorb_LayoutRaid(raid,43,26)
assert(raid.height==51 and raid.statsFrame.height==34)
XPerl_Absorb_LayoutRaid(raid,43,26)
assert(raid.height==51 and raid.statsFrame.height==34)
cfg.raid=nil
XPerl_Absorb_LayoutRaid(raid,38,21)
assert(raid.height==38 and raid.statsFrame.height==21)
assert(XPerl_Absorb_PrepareLayout(unit("XPerl_TargetTarget"))==0)
-- Regression: repeated option tab switches call the same stats layout even
-- when reported frame dimensions drift after UI scale changes.
cfg.enable=1; cfg.healAbsorb.enable=nil
config.bar={fat=1}
for _, name in ipairs({"XPerl_Target","XPerl_Focus"}) do
    local f=unit(name)
    _G[name]=f
    f.statsFrame.height=132; f.portraitFrame.height=154; f.height=150
    local function drift(v)
        local native = v.GetHeight
        v.GetHeight=function(self) return native(self)+0.033 end
    end
    drift(f); drift(f.statsFrame); drift(f.portraitFrame)
    for i=1,100 do
        assert(XPerl_Absorb_PrepareLayout(f)==12)
        XPerl_Absorb_LayoutRows(f)
        assert(f.statsFrame.height==52 and f.portraitFrame.height==74 and f.height==72)
    end
    f.statsFrame.manaBar:Hide()
    assert(XPerl_Absorb_PrepareLayout(f)==12 and f.statsFrame.height==42)
    f.statsFrame.manaBar:Show()
    assert(XPerl_Absorb_PrepareLayout(f)==12 and f.statsFrame.height==52)
    cfg.healAbsorb.enable=1; cfg.healAbsorb.separateBar=1; cfg.healAbsorb.overlay=nil
    assert(XPerl_Absorb_PrepareLayout(f)==24 and f.statsFrame.height==64)
    cfg.enable=nil; cfg.healAbsorb.enable=nil
    assert(XPerl_Absorb_PrepareLayout(f)==0 and f.statsFrame.height==40 and f.portraitFrame.height==62 and f.height==60)
    cfg.enable=1
end
print("Target/focus tab-switch regression: 100 repeated passes, scale rounding, oversized state, mana toggles and two rows passed.")
print("Native absorbs: missing/throwing getters, two modes, layout, visibility, repeated settings, party/raid, combat guard passed.")


-- Reborn screenshot regression: 801/4305 HP, with a shield near the right
-- edge instead of immediately following the red health fill.
local f=unit("XPerl_Player")
XPerl_Player=f
cfg.enable=1; cfg.separateBar=nil; cfg.overlay=1
cfg.healAbsorb.enable=1; cfg.healAbsorb.separateBar=nil; cfg.healAbsorb.overlay=1
config.bar.inverse=nil
maxHP=4305; currentHP=801; heal=200
-- Mock a 1,250 HP shield; the exact amount in the screenshot was unknown.
dmg=1250
UnitGetTotalAbsorbs=function() return dmg end
assert(XPerl_Absorb_PrepareLayout(f)==0)
XPerl_Absorb_LayoutRows(f)
local hp=f.statsFrame.healthBar
local shield,antiHeal=hp.textures[1],hp.textures[2]
local function near(a,b) return math.abs(a-b)<.0001 end
local function segment(l,r)
    assert(shield.shown and #shield.points==2)
    assert(shield.points[1][1]=="TOPLEFT" and shield.points[1][2]==hp and shield.points[1][3]=="TOPLEFT")
    assert(shield.points[2][1]=="BOTTOMRIGHT" and shield.points[2][3]=="BOTTOMLEFT")
    assert(near(shield.points[1][4],l) and near(shield.points[2][4],r))
end
segment(100*801/4305,100*(801+1250)/4305)
assert(antiHeal.shown and antiHeal.points[1][1]=="TOPLEFT" and near(antiHeal.width,100*200/4305))
-- The same shield must follow HP changes, including while in combat.
combat=true; currentHP=1500
XPerl_Absorb_Update(f)
segment(100*1500/4305,100*(1500+1250)/4305)
assert(f.statsFrame.height==40 and f.portraitFrame.height==62)
currentHP=4000
XPerl_Absorb_Update(f)
segment(100*(4305-1250)/4305,100)
-- Full HP: show a meaningful shield in the bar rather than hiding it.
currentHP=maxHP
XPerl_Absorb_Update(f)
segment(100*(4305-1250)/4305,100)
-- Absorb larger than max HP clamps to the full health bar.
dmg=10000
XPerl_Absorb_Update(f); segment(0,100)
-- Geometry also follows an inverse/missing-health bar and a new width.
dmg=1250; currentHP=801; config.bar.inverse=1
XPerl_Absorb_Update(f)
segment(100*(4305-801-1250)/4305,100*(4305-801)/4305)
hp.width=160
XPerl_Absorb_Update(f)
segment(160*(4305-801-1250)/4305,160*(4305-801)/4305)
currentHP=maxHP
XPerl_Absorb_Update(f); segment(0,160*1250/4305)
-- Dead, absent or zero shield must not leave stale overlay segments.
currentHP=0; XPerl_Absorb_Update(f); assert(not shield.shown)
currentHP=801; dmg=0; XPerl_Absorb_Update(f); assert(not shield.shown and antiHeal.shown)
dmg=1250; hp.width=0; XPerl_Absorb_Update(f); assert(not shield.shown)
hp.width=100; exists=false; XPerl_Absorb_Update(f); assert(not shield.shown and not antiHeal.shown)
exists=true; combat=false; config.bar.inverse=nil
-- Switching back to a separate row removes the moving overlay.
cfg.separateBar=1; cfg.overlay=nil
assert(XPerl_Absorb_PrepareLayout(f)==12)
XPerl_Absorb_LayoutRows(f)
assert(not shield.shown and antiHeal.shown)
print("Damage absorb: low HP attachment, health/combat changes, overflow/full HP, clamp, inverse, width, hide and separate-mode regressions passed.")
