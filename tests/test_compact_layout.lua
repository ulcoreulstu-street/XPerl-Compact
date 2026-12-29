-- texlua tests/test_compact_layout.lua
local combat = false
function InCombatLockdown() return combat end
dofile("XPerlCompact/XPerl_CompactLayout.lua")
local function region(height, level)
    local f = {height = height, level = level or 1, points = {}}
    function f:GetHeight() return self.height end
    function f:GetFrameLevel() return self.level end
    function f:SetFrameLevel(value) self.level = value end
    function f:ClearAllPoints() self.points = {} end
    function f:SetPoint(...) table.insert(self.points, {...}) end
    function f:SetAllPoints(ref) self.allPoints = ref end
    function f:SetSize(w,h) self.width, self.height = w,h end
    function f:GetParent() return self.parent end
    function f:SetParent(parent) self.parent = parent end
    function f:SetBackdrop(value) self.backdrop = value end
    function f:Hide() self.hidden = true end
    return f
end
local f = {
    nameFrame = region(24, 2),
    statsFrame = region(40, 2),
    portraitFrame = region(62, 3),
    highlight = region(0),
}
f.highlight.tex = region(0)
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
badge.backdrop={}; badge.gradient=region(18)
XPerl_Compact_PositionCounter(f,badge,true,false)
assert(badge.parent==f and badge.points[1][1]=="TOPLEFT" and badge.points[1][2]==f.portraitFrame)
assert(badge.width==20 and badge.height==18 and badge.level==8 and badge.backdrop==nil and badge.gradient.hidden)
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
