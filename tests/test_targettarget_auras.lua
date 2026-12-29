-- Run from the repository root: texlua tests/test_targettarget_auras.lua
-- Extract the shipping implementations, not a second copy of their logic.
local function extract(path, first, nextMarker)
    local f = assert(io.open(path, "rb"))
    local source = f:read("*a"); f:close()
    local a = assert(source:find(first, 1, true))
    local b = assert(source:find(nextMarker, a + #first, true))
    return source:sub(a, b - 1)
end
local compile = loadstring or load
assert(compile(extract("XPerlCompact/XPerl.lua",
    "function XPerl_Unit_UpdateBuffs(self,", "-- XPerl_SetBuffSize")))()
assert(compile(extract("XPerlCompact_Target/XPerl_Target.lua",
    "local function XPerl_Targets_BuffPositions(self)", "-- GetComboColour")))()
local refresh = assert(compile(extract("XPerlCompact_TargetTarget/XPerl_TargetTarget.lua",
    "local function XPerl_TargetTarget_Buff_UpdateAll(self)", "-- XPerl_TargetTarget_RaidIconUpdate")
    .. "\nreturn XPerl_TargetTarget_Buff_UpdateAll"))()
local exists, hostile = true, false
function UnitExists() return exists end
function UnitCanAttack() return hostile and 1 or nil end
function XPerl_UnitBuff(_, index)
    if index <= 2 then return "Buff"..index, nil, "icon", 1, nil, nil, nil, "player" end
end
function XPerl_UnitDebuff(_, index)
    if index <= 2 then return "Debuff"..index, nil, "icon", 1, nil, nil, nil, "player" end
end
function XPerl_HiddenDebuffs_ShouldHide() return false end
DebuffTypeColor = {none = {r=1,g=1,b=1}}
local function obj(parent)
    local b = {shown=false, parent=parent}
    function b:Show() self.shown=true end
    function b:Hide() self.shown=false end
    function b:IsShown() return self.shown end
    function b:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
    function b:SetTexture() end
    function b:SetText() end
    function b:SetScale() end
    function b:SetAlpha() end
    function b:SetVertexColor() end
    return b
end
function XPerl_GetBuffButton(self, i, debuff)
    local key = debuff == 1 and "debuff" or "buff"
    local list = self.buffFrame[key]
    if not list then list = {}; self.buffFrame[key] = list end
    if not list[i] then
        local b = obj(debuff == 1 and self.debuffFrame or self.buffFrame)
        b.icon,b.count,b.border = obj(b), obj(b),obj(b)
        list[i] = b
    end
    return list[i]
end
function XPerl_Unit_BuffPositions(self)
    self.buffOptMix = "positioned"
    self.prevBuff = self.buffFrame.buff[1]
end
local function check(frame, b, d)
    refresh(frame)
    assert(frame.buffFrame:IsShown() == b, frame.partyid..": buff container")
    assert(frame.debuffFrame:IsShown() == d, frame.partyid..": debuff container")
    assert(frame.perlBuffs == (b and 2 or 0) and frame.perlDebuffs == (d and 2 or 0), frame.partyid..": counts")
    for key, active in pairs({buff=b,debuff=d}) do
        for _, button in ipairs(frame.buffFrame[key] or {}) do
            assert(button:IsVisible() == active, frame.partyid..": stale "..key.." icon")
            if not active then assert(not button:IsShown()) end
        end
    end
    if not b and not d then assert(frame.buffOptMix == nil and frame.prevBuff == nil) end
end
for _, unit in ipairs({"targettarget", "targettargettarget", "focustarget", "pettarget"}) do
    for _, enemy in ipairs({false,true}) do
        hostile = enemy
        local f = {partyid=unit, conf={buffs={enable=1,size=16},debuffs={enable=1,size=16}},
                   buffFrame=obj(), debuffFrame=obj()}
        check(f,true,true)
        f.conf.buffs.enable=nil
        check(f,false,true)
        f.conf.debuffs.enable=nil
        check(f,false,false) -- alpha03 skipped hiding the debuff container here
        check(f,false,false)
        f.conf.buffs.enable=1
        check(f,true,false)
        f.conf.buffs.enable=nil
        check(f,false,false)
        f.conf.debuffs.enable=1
        check(f,false,true)
        f.conf.buffs.enable=1
        check(f,true,true)
        f.conf.debuffs.enable=nil
        check(f,true,false)
        f.conf.debuffs.enable=1
        check(f,true,true)
        exists=false
        check(f,false,false)
        exists=true
        check(f,true,true)
    end
end
print("Target-family auras: all visibility combinations, repeated updates and disappearing/reappearing units passed (friendly and hostile).")
