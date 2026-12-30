-- Reborn heal prediction: native totals, optional HealComm, then a local
-- estimate for a confirmed single-target player cast. No guessed base values.
local conf
local tracked = setmetatable({}, {__mode = "k"})
local sent, cast, completed, previewUntil
local learned = {}
local tooltip
local directIDs = {
    [2050]=true, [2060]=true, [2061]=true, -- priest
    [635]=true, [82326]=true, [19750]=true, -- paladin
    [331]=true, [77472]=true, [8004]=true, -- shaman
    [5185]=true, [50464]=true, -- druid
    [116694]=true, -- monk
}

local function Number(value)
    value = tonumber(value)
    return value and value == value and value < math.huge and math.max(0, value) or 0
end

local function Enabled()
    return conf and conf.healPrediction == 1
end

local function Native(unit, caster)
    if type(UnitGetIncomingHeals) ~= "function" then return 0 end
    local ok, amount
    if caster then ok, amount = pcall(UnitGetIncomingHeals, unit, caster)
    else ok, amount = pcall(UnitGetIncomingHeals, unit) end
    return ok and Number(amount) or 0
end

local function HealComm(unit, guid)
    local hc = LibStub and LibStub("LibHealComm-4.0", true)
    if hc and hc.GetHealAmount and hc.ALL_HEALS and guid then
        local ok, amount = pcall(hc.GetHealAmount, hc, guid, hc.ALL_HEALS, GetTime() + 5)
        if ok and Number(amount) > 0 then
            local modifier = 1
            if hc.GetHealModifier then
                local valid, value = pcall(hc.GetHealModifier, hc, guid)
                if valid and type(value) == "number" then modifier = Number(value) end
            end
            return Number(Number(amount) * modifier), "HealComm4"
        end
    end
    hc = LibStub and LibStub("LibHealComm-3.0", true)
    if hc and hc.UnitIncomingHealGet then
        local ok, amount = pcall(hc.UnitIncomingHealGet, hc, unit, GetTime() + 5)
        if ok and Number(amount) > 0 then
            local modifier = 1
            if hc.UnitHealModifierGet then
                local valid, value = pcall(hc.UnitHealModifierGet, hc, unit)
                if valid and type(value) == "number" then modifier = Number(value) end
            end
            return Number(Number(amount) * modifier), "HealComm3"
        end
    end
    return 0
end

-- Only a named recipient from SPELLCAST_SENT may identify the local cast.
-- Resolve the GUID once; changing targets must not redirect a prediction.
local function Recipient(name)
    if type(name) ~= "string" or name == "" then return end
    local result, ambiguous
    local function check(unit)
        if not UnitExists(unit) or (UnitCanAssist and not UnitCanAssist("player", unit)) then return end
        local short, realm = UnitName(unit)
        local full = short and realm and realm ~= "" and (short.."-"..realm)
        if short == name or full == name then
            local guid = UnitGUID(unit)
            if result and guid and result ~= guid then ambiguous = true else result = guid or result end
        end
    end
    for _, unit in ipairs({"player","target","focus","mouseover","pet","party1","party2","party3","party4"}) do check(unit) end
    if IsInRaid and IsInRaid() then
        for i=1, GetNumGroupMembers() do check("raid"..i) end
    end
    if not ambiguous then return result end
end

local function SpellID(spell)
    if type(spell) == "number" then return spell end
    if type(spell) ~= "string" or type(GetSpellInfo) ~= "function" then return end
    local _, _, _, _, _, _, id = GetSpellInfo(spell)
    if type(id) == "number" then return id end
    for id in pairs(directIDs) do
        if GetSpellInfo(id) == spell then return id end
    end
end

-- Only parse direct, known single-target spells, using the localized live
-- tooltip, not a hardcoded spell amount. Ignore costs, range, duration, and
-- descriptions containing a percentage, multiple unrelated numbers or ticks.
local function ParseDescription(line)
    if type(line) ~= "string" then return 0 end
    line = line:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        :gsub("\194\160"," "):gsub("\226\128\175"," "):gsub("–","-"):gsub("—","-")
    local lower = line:lower()
    if not (lower:find("heals",1,true) or lower:find("healing",1,true)
        or line:find("здоров",1,true) or line:find("Исцел",1,true) or line:find("исцел",1,true)) then return 0 end
    if line:find("%%") or lower:find(" every ",1,true) or lower:find(" over ",1,true)
        or line:find("кажд",1,true) or line:find(" в течение ",1,true) then return 0 end
    -- Join locale thousands separators only when followed by exactly three digits.
    repeat
        local n, count = line:gsub("(%d)[ ,%.](%d%d%d)(%D)", "%1%2%3")
        line = n
        if count == 0 then break end
    until false
    line = line:gsub("(%d)[ ,%.](%d%d%d)$", "%1%2")
    local a,b = line:match("(%d+)%s*%-%s*(%d+)")
    if not a then a,b = line:match("(%d+)%s+to%s+(%d+)") end
    if not a then a,b = line:match("(%d+)%s+до%s+(%d+)") end
    local count = 0
    for _ in line:gmatch("%d+") do count=count+1 end
    if a and count == 2 then return (Number(a)+Number(b))/2 end
    if count == 1 then return Number(line:match("%d+")) end
    return 0
end

local function TooltipAmount(id)
    if not directIDs[id] then return 0 end
    local description = type(GetSpellDescription) == "function" and GetSpellDescription
        or (C_Spell and C_Spell.GetSpellDescription)
    if type(description) == "function" then
        local ok, line = pcall(description, id)
        if ok then
            local amount = ParseDescription(line)
            if amount > 0 then return amount end
        end
    end
    if not tooltip then
        local ok, tip = pcall(CreateFrame, "GameTooltip", "XPerlHealPredictionScan", UIParent, "GameTooltipTemplate")
        if ok and tip and tip.SetOwner then tooltip = tip end
    end
    if not tooltip then return 0 end
    local ok, amount = pcall(function()
        tooltip:SetOwner(UIParent, "ANCHOR_NONE")
        tooltip:ClearLines()
        if tooltip.SetSpellByID then tooltip:SetSpellByID(id)
        else tooltip:SetHyperlink("spell:"..id) end
        for i=2,tooltip:NumLines() do
            local font = _G["XPerlHealPredictionScanTextLeft"..i]
            local value = font and ParseDescription(font:GetText()) or 0
            if value > 0 then return value end
        end
        return 0
    end)
    tooltip:Hide()
    return ok and Number(amount) or 0
end

local function LocalAmount(guid)
    if not cast or not guid or guid ~= cast.guid or GetTime() > cast.ends then return 0 end
    return cast.amount or 0
end

function XPerl_HealPrediction_Amount(unit)
    if not unit or not UnitExists(unit) then return 0, "none" end
    local amount = Native(unit)
    if amount > 0 then return amount, "native" end
    -- Some clients return zero for all casters but support the player query.
    amount = Native(unit, "player")
    if amount > 0 then return amount, "native-player" end
    local guid = UnitGUID(unit)
    local comm, source = HealComm(unit, guid)
    if comm > 0 then return comm, source end
    amount = LocalAmount(guid)
    if amount > 0 then return amount, "local-"..cast.source end
    return 0, "none"
end

-- The texture belongs to the actual health bar and is above the fill,
-- but below the numeric health text. Never change the frame dimensions.
function XPerl_HealPrediction_Prepare(stats)
    if not stats then return end
    local hp = stats.healthBar or (stats:GetName() and _G[stats:GetName().."healthBar"])
    if not hp or hp._healPrediction then return end
    local tex = hp:CreateTexture(nil, "ARTWORK")
    tex:SetDrawLayer("ARTWORK", 5)
    tex:SetTexture(0.15, 0.95, 0.70, 0.78)
    tex:Hide()
    hp._healPrediction = tex
end

local function Hide(tex)
    if tex._xpShown then tex:Hide(); tex._xpShown = nil end
end

function XPerl_HealPrediction_Update(frame)
    local stats = frame and frame.statsFrame
    local hp = stats and stats.healthBar
    if not hp or not stats.expectedHealth then return end
    tracked[frame] = true
    if stats.expectedHealth:IsShown() then stats.expectedHealth:Hide() end
    if not hp._healPrediction then
        if InCombatLockdown() then return end
        XPerl_HealPrediction_Prepare(stats)
    end
    local tex = hp._healPrediction
    if not tex then return end
    local unit = frame.partyid or (frame.GetAttribute and frame:GetAttribute("unit"))
    local preview = previewUntil and GetTime() < previewUntil and not InCombatLockdown()
    if not ((Enabled() or preview) and frame:IsVisible()
        and hp:IsVisible() and unit and UnitExists(unit) and not UnitIsDeadOrGhost(unit)) then
        Hide(tex)
        return
    end
    local maximum, current = Number(UnitHealthMax(unit)), Number(UnitHealth(unit))
    local width = hp:GetWidth()
    if maximum <= 0 or current >= maximum or not width or width <= 0 then Hide(tex); return end
    local amount = 0
    if Enabled() then amount = XPerl_HealPrediction_Amount(unit) end
    if preview and (unit == "player" or unit == "target") then amount = (maximum-current)*0.65 end
    amount = math.min(amount, maximum-current)
    if amount <= 0 then Hide(tex); return end
    local left, right = width * current / maximum, width * (current + amount) / maximum
    if tex._xpLeft ~= left or tex._xpRight ~= right then
        tex:ClearAllPoints()
        tex:SetPoint("TOPLEFT", hp, "TOPLEFT", left, 0)
        tex:SetPoint("BOTTOMRIGHT", hp, "BOTTOMLEFT", right, 0)
        tex._xpLeft, tex._xpRight = left, right
    end
    if not tex._xpShown then tex:Show(); tex._xpShown = true end
end

function XPerl_HealPrediction_RefreshAll(unit)
    for frame in pairs(tracked) do
        if not unit or frame.partyid == unit or (frame.partyid and UnitIsUnit and UnitIsUnit(frame.partyid, unit)) then
            XPerl_HealPrediction_Update(frame)
        end
    end
end

function XPerl_HealPrediction_Test()
    if InCombatLockdown() then print("Heal prediction test: leave combat first."); return end
    previewUntil = GetTime() + 5
    XPerl_HealPrediction_RefreshAll()
    print("Heal prediction TEST ONLY: 5 sec, injured player/target. No real healing estimate.")
end

function XPerl_HealPrediction_Diagnostics()
    print("Heal prediction="..tostring(Enabled()).." native API="..type(UnitGetIncomingHeals)
        .." HealComm4="..tostring(LibStub and LibStub("LibHealComm-4.0",true) ~= nil)
        .." HealComm3="..tostring(LibStub and LibStub("LibHealComm-3.0",true) ~= nil))
    for _,u in ipairs({"player","target"}) do
        if UnitExists(u) then
            local amount, source = XPerl_HealPrediction_Amount(u)
            print(u.." native="..Native(u).." native player="..Native(u,"player").." result="..amount.." ("..source..")")
        end
    end
    if cast then print("Local cast id="..tostring(cast.id).." amount="..tostring(cast.amount).." source="..tostring(cast.source)) end
end

XPerl_RequestConfig(function(new)
    conf = new
    -- Older alphas stored the prediction checkbox in the glow option.
    -- Keep existing choices while allowing independent future toggles.
    if conf and conf.healPrediction == nil then
        conf.healPrediction = conf.highlight and (conf.highlight.HEAL == 1 or conf.highlight.HEAL == true) and 1 or 0
    end
    XPerl_HealPrediction_RefreshAll()
end, "$Revision: heal-reborn $")

local function StartCast(unit, a, b, c, d)
    if unit ~= "player" or not sent or GetTime()-sent.time > 3 then return end
    local id = type(d) == "number" and d or (type(b) == "number" and b) or sent.id or SpellID(a)
    if sent.id and id and sent.id ~= id then return end
    local name, v2, v3, v4, v5, v6 = UnitCastingInfo("player")
    local finish = type(v6) == "number" and v6 or (type(v5) == "number" and v5)
    if not name or type(finish) ~= "number" or not id or finish/1000 <= GetTime() then return end
    if sent.name and sent.name ~= name then return end
    local amount, source = TooltipAmount(id), "tooltip"
    local sample = learned[id]
    if amount <= 0 and sample and GetTime()-sample.time < 300 then amount, source = sample.amount, "observed" end
    cast = {id=id, name=name, guid=sent.guid, ends=finish/1000, amount=amount, source=amount > 0 and source or "unavailable"}
    sent = nil
    XPerl_HealPrediction_RefreshAll()
end

local watch = CreateFrame("Frame")
for _, event in ipairs({"UNIT_HEAL_PREDICTION", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
    "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "UNIT_SPELLCAST_SENT",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "COMBAT_LOG_EVENT_UNFILTERED",
    "PLAYER_EQUIPMENT_CHANGED", "PLAYER_SPECIALIZATION_CHANGED"}) do
    pcall(watch.RegisterEvent, watch, event)
end
watch:SetScript("OnEvent", function(self,event,...)
    local unit,a,b,c,d = ...
    if event == "UNIT_SPELLCAST_SENT" and unit == "player" then
        if not Enabled() then sent=nil; return end
        local name, target, id
        if type(b)=="string" and type(c)=="number" then -- modern forwarded form
            target,id=a,c
        else -- MoP: player, spell, rank, target, lineID
            name,target,id=a,c,SpellID(a)
        end
        local guid = Recipient(target)
        sent = guid and {guid=guid,id=id,name=name,time=GetTime()} or nil
    elseif event == "UNIT_SPELLCAST_START" then
        if Enabled() and UnitCastingInfo then StartCast(unit,a,b,c,d) end
    elseif event == "UNIT_SPELLCAST_DELAYED" and unit == "player" and cast and UnitCastingInfo then
        local name, _, _, v4, v5, v6 = UnitCastingInfo("player")
        local finish=type(v6)=="number" and v6 or (type(v5)=="number" and v5)
        if name == cast.name and finish then cast.ends=finish/1000 end
    elseif (event=="UNIT_SPELLCAST_STOP" or event=="UNIT_SPELLCAST_SUCCEEDED"
        or event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED") and unit=="player" then
        -- Keep a completed candidate briefly for the combat log, never for rendering.
        local eventID = type(d)=="number" and d or (type(b)=="number" and b) or SpellID(a)
        if cast and eventID and eventID ~= cast.id then return end
        if cast then
            if event=="UNIT_SPELLCAST_STOP" or event=="UNIT_SPELLCAST_SUCCEEDED" then
                completed=cast; completed.completed=GetTime()
            else
                completed=nil
            end
            cast=nil
        elseif event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
            completed=nil
        end
        XPerl_HealPrediction_RefreshAll()
    elseif event=="COMBAT_LOG_EVENT_UNFILTERED" then
        local _, subevent, _, src, _, _, _, dst, _, _, _, id, _, _, amount, overheal, absorbed, critical = ...
        -- Reborn may also expose the retail combat-log getter.
        if not subevent and CombatLogGetCurrentEventInfo then
            _, subevent, _, src, _, _, _, dst, _, _, _, id, _, _, amount, overheal, absorbed, critical = CombatLogGetCurrentEventInfo()
        end
        if subevent=="SPELL_HEAL" and type(id)=="number" and src==UnitGUID("player")
            and not (critical==true or critical==1) and Number(absorbed)==0 and Number(amount)>0 then
            local candidate = cast or completed
            if candidate and candidate.id==id and candidate.guid==dst
                and (not candidate.completed or GetTime()-candidate.completed<2) then
                learned[id]={amount=Number(amount),time=GetTime()}
            end
        end
    elseif event=="PLAYER_EQUIPMENT_CHANGED" or event=="PLAYER_SPECIALIZATION_CHANGED" then
        learned={}
    elseif event=="UNIT_HEAL_PREDICTION" then
        if Enabled() then XPerl_HealPrediction_RefreshAll(unit) end
    elseif event=="PLAYER_REGEN_DISABLED" then
        previewUntil=nil
        XPerl_HealPrediction_RefreshAll()
    else
        XPerl_HealPrediction_RefreshAll()
    end
end)
local elapsed, wasEnabled = 0, false
watch:SetScript("OnUpdate", function(self, dt)
    elapsed = elapsed + dt
    if elapsed < 0.2 then return end
    elapsed = 0
    if cast and GetTime() > cast.ends then
        completed=cast; completed.completed=GetTime(); cast=nil
    end
    if completed and GetTime()-completed.completed>2 then completed=nil end
    local hadPreview = previewUntil ~= nil
    if previewUntil and GetTime() >= previewUntil then previewUntil = nil end
    local enabled = Enabled() or previewUntil ~= nil
    if enabled or wasEnabled or hadPreview then XPerl_HealPrediction_RefreshAll() end
    wasEnabled = enabled
end)
