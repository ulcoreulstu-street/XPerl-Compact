-- Reborn heal prediction: native totals, optional HealComm, then a local
-- estimate for a confirmed player cast or an active periodic healing aura.
-- Healing amounts come from real tooltips or observed combat log ticks.
local conf
local tracked = setmetatable({}, {__mode = "k"})
local sent, cast, completed, previewUntil
local learned = {}
local hotSamples, hotLearned, hotAuraCache, hotDescriptions, auraDescriptions = {}, {}, {}, {}, {}
local tooltip
local lastEvent = {}
local tooltipText = {}
-- Base tick intervals are only a starting point until an actual tick
-- interval is observed. No fixed healing amounts or fixed aura durations.
-- Pure HoTs may additionally use their live tooltip before the first tick.
local hotSpecs = {
    [139]={period=3,tooltip=true},       -- Renew
    [774]={period=3,tooltip=true},       -- Rejuvenation
    [8936]={period=2},                   -- Regrowth
    [33763]={period=1},                  -- Lifebloom
    [48438]={period=1},                  -- Wild Growth (variable ticks)
    [28880]={period=3},                  -- Gift of the Naaru (percent-based)
    [61295]={period=3},                  -- Riptide
    [114163]={period=3},                 -- Eternal Flame
    [115151]={period=2,tooltip=true},    -- Renewing Mist
    [124682]={period=1,tooltip=true},    -- Enveloping Mist
}
-- Reborn retains ranked Wrath-era spells. The diagnostic from an actual
-- rank-11 Renew showed 25221; the stable branch also uses 25222.
-- The aliases share ONLY metadata (period/tooltip eligibility), not amounts.
hotSpecs[25221], hotSpecs[25222] = hotSpecs[139], hotSpecs[139]
hotSpecs[26982], hotSpecs[26980] = hotSpecs[774], hotSpecs[8936]
local function HotID(id)
    if id==119611 then return 115151 end -- Renewing Mist aura/tick alias
    return id
end
local directIDs = {
    [2050]=true, [2060]=true, [2061]=true, -- priest
    [635]=true, [82326]=true, [19750]=true, -- paladin
    [331]=true, [77472]=true, [8004]=true, -- shaman
    [5185]=true, [50464]=true, -- druid
    [116694]=true, -- monk
    [25233]=true, [25235]=true, [25213]=true, [6064]=true, -- ranked priest
    [26979]=true, [25396]=true, [25420]=true, [27137]=true, [27136]=true,
}
-- Resolve other ranks using the localized name of the spell family. Keep
-- the actual aura/cast ID for tooltip queries and sample caches.
local hotNames, directNames
local function NameMap(ids)
    local names={}
    if type(GetSpellInfo)=="function" then
        for id,value in pairs(ids) do
            local name=GetSpellInfo(id)
            if type(name)=="string" and name~="" then names[name]=value end
        end
    end
    return names
end
local function HotSpec(id,name)
    if hotSpecs[id] then return hotSpecs[id] end
    if not hotNames then hotNames=NameMap(hotSpecs) end
    return hotNames[name]
end
local function IsDirect(id,name)
    if directIDs[id] then return true end
    if not directNames then directNames=NameMap(directIDs) end
    return directNames[name]
end

local function Number(value)
    value = tonumber(value)
    return value and value == value and value < math.huge and math.max(0, value) or 0
end

local function Enabled()
    return conf and (conf.healPrediction == 1 or conf.healPrediction == true)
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

local function SpellID(spell, rank)
    if type(spell) == "number" then return spell end
    if type(spell) ~= "string" or type(GetSpellInfo) ~= "function" then return end
    -- The seventh return value is not a spell ID in every client generation.
    -- Only accept a candidate that round-trips to the same name and rank.
    local ok, _, _, _, _, _, _, id = pcall(GetSpellInfo,spell,rank)
    if ok and type(id) == "number" then
        local name, foundRank=GetSpellInfo(id)
        if name==spell and (not rank or rank=="" or foundRank==rank) then return id end
    end
    -- Never silently substitute a lower rank for a ranked spell.
    if rank and rank~="" then return end
    local match
    for known in pairs(directIDs) do
        if GetSpellInfo(known)==spell then
            if match then return end
            match=known
        end
    end
    return match
end

-- Parse an actual direct healing clause, never a bare number next to the
-- spell name or rank (e.g. "Быстрое исцеление (Уровень 1)"). Spell tooltips
-- on Reborn can contain such headers before the actual effect description.
local function ParseDescription(text)
    if type(text)~="string" then return 0 end
    text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        :gsub("\194\160"," "):gsub("\226\128\175"," "):gsub("–","-"):gsub("—","-")
    local function ParseLine(line)
        -- Reborn returned "Восстанавливает $s1 ед. здоровья союзнику."
        -- The digit is an unresolved spell-effect index, not HP.
        if line:find("%$[%w]") then return 0 end
        local lower=line:lower()
        local direct=lower:find("heals",1,true) or lower:find("restores",1,true)
            or line:find("Исцеляет",1,true) or line:find("исцеляет",1,true)
            or line:find("Исцелит",1,true) or line:find("исцелит",1,true)
            or line:find("Восстанавливает",1,true) or line:find("восстанавливает",1,true)
            or line:find("Восполняет",1,true) or line:find("восполняет",1,true)
        local healingPhrase=direct or line:find("Исцеление цели",1,true)
            or line:find("исцеление цели",1,true) or line:find("Исцеление на",1,true)
            or line:find("исцеление на",1,true)
        if not healingPhrase then return 0 end
        if line:find("%%") or lower:find(" every ",1,true) or lower:find(" over ",1,true)
            or line:find("кажд",1,true) or line:find("в течение",1,true) then return 0 end
        -- Join locale thousands separators, including spaces and NBSP.
        repeat
            local n,count=line:gsub("(%d)[ ,%.](%d%d%d)(%D)","%1%2%3")
            line=n
            if count==0 then break end
        until false
        line=line:gsub("(%d)[ ,%.](%d%d%d)$","%1%2")
        lower=line:lower()
        local function TailAmount(prefix)
            local a,b=prefix:match("(%d+)%s*%-%s*(%d+)%s*$")
            if not a then a,b=prefix:match("(%d+)%s+to%s+(%d+)%s*$") end
            if not a then a,b=prefix:match("(%d+)%s+до%s+(%d+)%s*$") end
            if not a then a,b=prefix:match("(%d+)%s+and%s+(%d+)%s*$") end
            if a and b then
                if Number(a)>0 and Number(b)>=Number(a) then return (Number(a)+Number(b))/2 end
                return 0
            end
            -- Do not interpret the fractional part of a decimal as HP.
            if prefix:match("%d+[.,]%d+%s*$") then return 0 end
            return Number(prefix:match("(%d+)%s*$"))
        end
        -- Match numbers directly attached to health units. Unrelated
        -- numbers earlier in the sentence cannot win the parser.
        local healthPatterns={"ед%.%s*здоровья","единиц%s+здоровья","единица%s+здоровья","единицы%s+здоровья","очков%s+здоровья",
            "здоровья","health%f[%A]","hit%s+points%f[%A]","hp%f[%A]"}
        for _,pattern in ipairs(healthPatterns) do
            local from=1
            while true do
                local first,last=lower:find(pattern,from)
                if not first then break end
                local amount=TailAmount(lower:sub(1,first-1))
                if amount>0 then return amount end
                from=last+1
            end
        end
        -- For real direct-heal sentences without a printed health unit,
        -- accept only an explicitly introduced amount at the very end.
        if direct then
            local tail=lower:match(" for%s+([^\r\n]+)$") or lower:match(" на%s+([^\r\n]+)$")
            if tail then
                tail=tail:gsub("[%s%.!]+$","")
                if tail:match("^%d+$") or tail:match("^%d+%s*%-%s*%d+$")
                    or tail:match("^%d+%s+to%s+%d+$") or tail:match("^%d+%s+до%s+%d+$") then
                    return TailAmount(tail)
                end
            end
        end
        return 0
    end
    for line in text:gmatch("[^\r\n]+") do
        local amount=ParseLine(line)
        if amount>0 then return amount end
    end
    return 0
end

local function ReadTooltip(id, parser, aura)
    local function valid(v)
        return type(v)=="table" or (type(v)=="number" and v>0)
    end
    local function parse(line)
        if type(line)~="string" then return end
        -- Retain the relevant text for explicit /xpreborn heal diagnostics.
        if line:find("здоров",1,true) or line:lower():find("heal",1,true)
            or line:find("Исцел",1,true) or line:find("исцел",1,true) then
            tooltipText[id]=line:sub(1,320)
        end
        local value=parser(line)
        if valid(value) then return value end
    end
    if not aura then
        local description = type(GetSpellDescription) == "function" and GetSpellDescription
            or (C_Spell and C_Spell.GetSpellDescription)
        if type(description) == "function" then
            local ok, line = pcall(description, id)
            if ok then
                local result = parse(line)
                if result then return result end
            end
        end
    end
    if not tooltip then
        local ok, tip = pcall(CreateFrame, "GameTooltip", "XPerlHealPredictionScan", UIParent, "GameTooltipTemplate")
        if ok and tip and tip.SetOwner then tooltip = tip end
    end
    if not tooltip then return nil end
    local ok, result = pcall(function()
        tooltip:SetOwner(UIParent, "ANCHOR_NONE")
        tooltip:ClearLines()
        if aura then
            if not tooltip.SetUnitBuff then return end
            tooltip:SetUnitBuff(aura.unit,aura.index,aura.filter)
        else
            -- Some custom clients implement only one of these spell readers.
            local loaded=false
            if tooltip.SetSpellByID then loaded=pcall(tooltip.SetSpellByID,tooltip,id) end
            if (not loaded or tooltip:NumLines()<2) and tooltip.SetHyperlink then
                tooltip:ClearLines()
                tooltip:SetHyperlink("spell:"..id)
            end
        end
        for i=2,tooltip:NumLines() do
            local font = _G["XPerlHealPredictionScanTextLeft"..i]
            local value = font and parse(font:GetText())
            if value then return value end
        end
    end)
    tooltip:Hide()
    return ok and result or nil
end

local function TooltipAmount(id,name)
    if not IsDirect(id,name) then return 0 end
    tooltipText[id]=nil
    return Number(ReadTooltip(id, ParseDescription))
end

-- Parse only a genuine periodic healing phrase on a known pure HoT.
-- Accept a total over N seconds or a per-tick amount every N seconds,
-- including localized Russian grouping separators. Ambiguous text is
-- ignored; the combat log will establish a value after the first tick.
local function ParseHotDescription(line)
    if type(line)~="string" then return end
    line=line:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        :gsub("\194\160"," "):gsub("\226\128\175"," "):gsub("–","-"):gsub("—","-")
    local lower=line:lower()
    if not (lower:find("heal",1,true) or line:find("здоров",1,true)
        or line:find("Исцел",1,true) or line:find("исцел",1,true)) or line:find("%%") then return end
    repeat
        local n,count=line:gsub("(%d)[ ,%.](%d%d%d)(%D)","%1%2%3")
        line=n
        if count==0 then break end
    until false
    local function Locate(patterns)
        for _,pattern in ipairs(patterns) do
            local first,last,n=line:find(pattern)
            if first then return first,last,Number(n) end
        end
    end
    local function Amount(prefix)
        local n=0
        for _ in prefix:gmatch("%d+") do n=n+1 end
        if n==1 then return Number(prefix:match("%d+")) end
        if n==2 then
            local a,b=prefix:match("(%d+)%s*%-%s*(%d+)")
            if not a then a,b=prefix:match("(%d+)%s+to%s+(%d+)") end
            if not a then a,b=prefix:match("(%d+)%s+до%s+(%d+)") end
            if a then return (Number(a)+Number(b))/2 end
        end
        return 0
    end
    local tickStart,_,tick=Locate({"every%s+(%d+%.?%d*)%s+sec","каждые%s+(%d+%.?%d*)%s+сек","каждую%s+(%d+%.?%d*)%s+сек","раз%s+в%s+(%d+%.?%d*)%s+сек"})
    if tickStart and tick>0 then
        local value=Amount(line:sub(1,tickStart-1))
        if value>0 then return {tick=value,period=tick} end
        return
    end
    local start,finish,duration=Locate({"over%s+(%d+%.?%d*)%s+sec","for%s+(%d+%.?%d*)%s+sec",
        "в течение%s+(%d+%.?%d*)%s+сек","В течение%s+(%d+%.?%d*)%s+сек","за%s+(%d+%.?%d*)%s+сек"})
    if start and duration>0 then
        local value=Amount(line:sub(1,start-1))
        -- Some localized descriptions begin with the duration.
        if value==0 then value=Amount(line:sub(finish+1)) end
        if value>0 then return {total=value,duration=duration} end
    end
end

local function HotDescription(id, name, now, aura, guid)
    local spec=HotSpec(id,name)
    if not spec or not spec.tooltip then return end
    local cached=hotDescriptions[id]
    if not cached or now-cached.time>=60 then
        cached={time=now,value=ReadTooltip(id,ParseHotDescription)}
        hotDescriptions[id]=cached
    end
    if cached.value then return cached.value end
    -- The spell tooltip may lack amounts, but the active ranked aura's
    -- tooltip can expose the actual tick. Cache once per application.
    if not aura or not guid then return end
    local list=auraDescriptions[guid]
    if not list then list={}; auraDescriptions[guid]=list end
    local entry=list[id]
    if not entry or entry.expires~=aura.expires then
        entry={expires=aura.expires,value=ReadTooltip(id,ParseHotDescription,aura)}
        list[id]=entry
    end
    return entry.value
end

local function RegisterHotTick(guid,id,name,amount,absorbed,critical)
    id=HotID(id)
    if not guid or not id then return end
    local now=GetTime()
    local list=hotSamples[guid]
    if not list then list={}; hotSamples[guid]=list end
    local sample=list[id] or {}
    local delta=sample.lastTick and now-sample.lastTick
    local spec=HotSpec(id,name)
    local base=spec and spec.period
    if delta and delta>=0.3 and delta<=6
        and (not base or (delta>=base*.3 and delta<=base*1.4)) then
        sample.period=delta
    elseif delta and delta>8 then
        sample.period=nil
    end
    sample.lastTick=now
    sample.name=name
    if not critical and Number(absorbed)==0 and Number(amount)>0 then
        sample.amount=Number(amount)
        sample.amountTime=now
        -- Useful immediately on a later application, while still preferring
        -- the real target's recent observed ticks when available.
        if spec then hotLearned[id]={amount=sample.amount,time=now,period=sample.period} end
    end
    list[id]=sample
end

local function HotSampleFor(samples,id,name)
    if samples[id] then return samples[id] end
    local match
    for other,sample in pairs(samples) do
        local sameRank=sample.name==name
        if sameRank and HotSpec(id,name) then
            local _,rank,otherRank
            if type(GetSpellInfo)=="function" then
                _,rank=GetSpellInfo(id)
                _,otherRank=GetSpellInfo(other)
            end
            sameRank=type(rank)=="string" and rank~="" and rank==otherRank
        end
        if sameRank then
            if match then return nil end
            match=sample
        end
    end
    return match
end

local function FindHotID(id,name,rank)
    if type(id)=="number" then return HotID(id) end
    if type(GetSpellInfo)~="function" or not name then return end
    local resolved=SpellID(name,rank)
    if resolved then return HotID(resolved) end
    -- Rank-less name fallback only; actual ranked auras need their own ID.
    if rank and rank~="" then return end
    local match
    for known in pairs(hotSpecs) do
        if GetSpellInfo(known)==name then
            if match then return end
            match=known
        end
    end
    return match
end

-- Query the real aura list, not X-Perl's filtered display icons. Cache by
-- recipient GUID and invalidate on UNIT_AURA to keep raid updates cheap.
local function ActiveHots(unit,guid,now)
    if not guid or type(UnitBuff)~="function" then return {} end
    local cached=hotAuraCache[guid]
    if cached and now-cached.time<1 then return cached.list end
    local list={}
    local samples=hotSamples[guid] or {}
    local function scan(filter)
    for i=1,80 do
        local name,a2,a3,a4,a5,a6,a7,a8,a9,a10,a11=UnitBuff(unit,i,filter)
        if not name then break end
        local duration,expires,caster,id,rank=a6,a7,a8,a11,a2
        -- Old MoP has rank; some Reborn APIs forward the rank-less tuple.
        if type(a6)~="number" or type(a7)~="number" then
            duration,expires,caster,id,rank=a5,a6,a7,a10,nil
        end
        id=FindHotID(id,name,rank)
        if id and (HotSpec(id,name) or HotSampleFor(samples,id,name)) then
            local same=type(caster)=="string" and UnitIsUnit and UnitIsUnit(caster,"player")
            local own=caster=="player" or caster==true or caster==1 or same==true or same==1
            -- The PLAYER filter is authoritative if the custom API omits
            -- its caster field; never accept an explicitly different caster.
            if (own or (caster==nil and (filter=="PLAYER" or HotSampleFor(samples,id,name)))) and type(duration)=="number" and duration>0
                and type(expires)=="number" and expires>now then
                list[id]={id=id,name=name,duration=duration,expires=expires,unit=unit,index=i,filter=filter}
            end
        end
    end
    end
    scan("PLAYER")
    if not next(list) then scan("HELPFUL") end
    hotAuraCache[guid]={time=now,list=list}
    return list
end

local function ReadHaste()
    local getter=GetSpellHaste or UnitSpellHaste
    if type(getter)~="function" then return 0 end
    local ok,value=pcall(getter,"player")
    if not ok then ok,value=pcall(getter) end
    return ok and Number(value) or 0
end

local function HotPrediction(unit,guid,details)
    if not guid then return 0 end
    local now=GetTime()
    local samples=hotSamples[guid] or {}
    local total=0
    for id,aura in pairs(ActiveHots(unit,guid,now)) do
        if aura.expires>now then
            local sample=HotSampleFor(samples,id,aura.name)
            local previous=hotLearned[id]
            local spec=HotSpec(id,aura.name)
            local desc=HotDescription(id,aura.name,now,aura,guid)
            local start=aura.expires-aura.duration
            local activeSample=sample and sample.lastTick and sample.lastTick>=start-.2
            local period=activeSample and sample.period
                or (previous and now-previous.time<300 and previous.period)
                or (desc and desc.period)
                or (spec and spec.period/(1+ReadHaste()/100))
            local amount,source
            if sample and sample.amount and now-sample.amountTime<30 then
                amount,source=sample.amount,"observed"
            elseif desc and period and period>0 then
                amount,source=desc.tick or (desc.total and desc.total/math.max(1,math.floor((desc.duration or aura.duration)/period+.5))),"tooltip"
            elseif previous and now-previous.time<300 then
                amount,source=previous.amount,"learned"
            end
            if amount and period and period>0 and amount>0 then
                -- Count actual future ticks, never assume healing after the
                -- aura expires. Before the first tick, infer phase from expiry.
                local phase=activeSample and sample.lastTick or aura.expires
                local nextTick=phase+(math.floor((now-phase)/period+.00001)+1)*period
                local deadline=math.min(now+5,aura.expires)
                local ticks=math.max(0,math.floor((deadline-nextTick+.08)/period)+1)
                total=total+ticks*amount
                if details then details[#details+1]=aura.name.." ["..id.."] "..ticks.." x "..math.floor(amount+.5).." ("..source..")" end
            elseif details then
                details[#details+1]=aura.name.." ["..id.."] (waiting for tick data; tooltip="
                    ..tostring(tooltipText[id] or "unavailable")..")"
            end
        end
    end
    return total
end

local function DirectEstimate(id, guid, tooltipAmount)
    local sample=learned[id]
    if sample and sample.guid==guid then
        local age=GetTime()-sample.time
        if age<60 or (age<300 and (tooltipAmount<=0 or tooltipAmount<sample.amount*.25)) then
            return sample.amount, "observed"
        end
    end
    return tooltipAmount, tooltipAmount>0 and "tooltip" or "unavailable"
end

local function LocalAmount(guid)
    if not cast or not guid or guid ~= cast.guid or GetTime() > cast.ends then return 0 end
    -- A preceding heal may reach the combat log after the next cast starts.
    cast.amount,cast.source=DirectEstimate(cast.id,cast.guid,cast.tooltipAmount or 0)
    return cast.amount or 0
end

function XPerl_HealPrediction_Amount(unit)
    if not unit or not UnitExists(unit) then return 0, "none" end
    local guid = UnitGUID(unit)
    local direct = LocalAmount(guid)
    local native = Native(unit)
    local own = Native(unit, "player")
    -- Native/HealComm may report a partial or placeholder total during a
    -- confirmed cast. Never let a smaller reported total suppress a known
    -- own heal. Use the largest *alternative* total, not their sum.
    if direct>0 then
        local comm, commSource=HealComm(unit,guid)
        local hot=HotPrediction(unit,guid)
        local localTotal=direct+hot
        if native>=localTotal and native>=own and native>=comm then return native,"native" end
        if own>=localTotal and own>=comm then return own,"native-player" end
        if comm>=localTotal then return comm,commSource end
        return localTotal,hot>0 and "local-cast+hot" or "local-"..cast.source
    end
    -- Preserve the proven HoT/native path when no direct cast is pending.
    if native>0 then return native, "native" end
    if own>0 then return own, "native-player" end
    local comm, source = HealComm(unit, guid)
    if comm > 0 then return comm, source end
    local hot = HotPrediction(unit,guid)
    if hot > 0 then return hot, "local-hot" end
    return 0, "none"
end

-- An independent, mouse-transparent frame avoids StatusBar texture
-- ordering/clipping differences in the Reborn renderer. Its anchors never
-- change in combat; only the texture region is moved to the missing HP.
local function HealthBar(stats)
    if not stats then return end
    return stats.healthBar or (stats.GetName and stats:GetName() and _G[stats:GetName().."healthBar"])
end

local function FrameUnit(frame)
    return frame.partyid or (frame.GetAttribute and frame:GetAttribute("unit"))
end

local function TraceCastFrame(unit)
    if not cast or not unit or UnitGUID(unit)~=cast.guid then return false end
    -- A hidden target-of-target must not overwrite the player's trace.
    if cast.guid==UnitGUID("player") then return unit=="player" end
    return unit=="target" or unit=="focus"
end

function XPerl_HealPrediction_Prepare(stats)
    local hp = HealthBar(stats)
    if not hp then return end
    local owner = stats.GetParent and stats:GetParent()
    if owner then tracked[owner] = true end
    if hp._healPrediction or InCombatLockdown() then return end
    local layer = CreateFrame("Frame", nil, hp)
    layer:SetAllPoints(hp)
    layer:SetFrameLevel(hp:GetFrameLevel()+1)
    layer:EnableMouse(false)
    local tex = layer:CreateTexture(nil, "ARTWORK")
    tex:SetTexture("Interface\\TargetingFrame\\UI-StatusBar")
    tex:SetVertexColor(0.27, 0.75, 1, 0.65)
    tex:Hide()
    hp._healPrediction, hp._healPredictionLayer = tex, layer
end

local function Hide(tex)
    if tex:IsShown() then tex:Hide() end
end

function XPerl_HealPrediction_Update(frame)
    if not frame then return end
    local stats = frame.statsFrame
    local hp = HealthBar(stats)
    tracked[frame] = true
    if not hp then frame._xpHealState = "no health bar"; return end
    if stats.expectedHealth and stats.expectedHealth:IsShown() then stats.expectedHealth:Hide() end
    if not hp._healPrediction then XPerl_HealPrediction_Prepare(stats) end
    local tex = hp._healPrediction
    if not tex then frame._xpHealState = "no texture"; return end
    local unit = FrameUnit(frame)
    local preview = previewUntil and GetTime() < previewUntil and not InCombatLockdown()
        and (unit == "player" or unit == "target")
    local function skip(reason)
        frame._xpHealState = reason
        if TraceCastFrame(unit) then
            lastEvent.visual=unit.." "..reason
        end
        Hide(tex)
    end
    if not (Enabled() or preview) then return skip("disabled") end
    if not frame:IsVisible() or not hp:IsVisible() then return skip("hidden frame") end
    if not unit or not UnitExists(unit) or UnitIsDeadOrGhost(unit) then return skip("no living unit") end
    local maximum, current = Number(UnitHealthMax(unit)), Number(UnitHealth(unit))
    local width = hp:GetWidth()
    if maximum <= 0 or current >= maximum or not width or width <= 0 then return skip("full HP or no width") end
    local amount, source = 0, "none"
    if Enabled() then amount, source = XPerl_HealPrediction_Amount(unit) end
    if preview then amount, source = (maximum-current)*0.65, "TEST" end
    amount = math.min(amount, maximum-current)
    if amount <= 0 then return skip("no incoming heal") end
    local left, right = width * current / maximum, width * (current + amount) / maximum
    if conf and conf.bar and conf.bar.inverse then left, right = width-right, width-left end
    if tex._xpLeft ~= left or tex._xpRight ~= right then
        tex:ClearAllPoints()
        tex:SetPoint("TOPLEFT", hp, "TOPLEFT", left, 0)
        tex:SetPoint("BOTTOMRIGHT", hp, "BOTTOMLEFT", right, 0)
        tex._xpLeft, tex._xpRight = left, right
    end
    -- Reborn can change sibling levels during settings/layout changes.
    local layer=hp._healPredictionLayer
    if not InCombatLockdown() and layer:GetFrameLevel() ~= hp:GetFrameLevel()+1 then
        layer:SetFrameLevel(hp:GetFrameLevel()+1)
    end
    if not tex:IsShown() then tex:Show() end
    frame._xpHealState = ("shown %d (%s)"):format(math.floor(amount+.5),source)
    if TraceCastFrame(unit) then
        lastEvent.visual=unit.." "..frame._xpHealState.." HP="..current.."/"..maximum.." seconds="..("%.2f"):format(cast.ends-GetTime())
    end
end

local primaryFrames = {player="XPerl_Player",target="XPerl_Target",focus="XPerl_Focus"}
local function SeedFrames()
    for _,name in pairs(primaryFrames) do
        local frame = _G[name]
        if frame and frame.statsFrame then tracked[frame] = true end
    end
end

function XPerl_HealPrediction_RefreshAll(unit)
    SeedFrames()
    for frame in pairs(tracked) do
        local id=FrameUnit(frame)
        if not unit or id==unit or (id and UnitIsUnit and UnitIsUnit(id, unit)) then
            XPerl_HealPrediction_Update(frame)
        end
    end
end

local function VisualStatus(unit)
    local frame = _G[primaryFrames[unit]]
    local hp=frame and HealthBar(frame.statsFrame)
    local tex=hp and hp._healPrediction
    print(unit.." visual="..tostring(frame and frame._xpHealState or "unregistered")
        .." tex="..tostring(tex and tex:IsShown()).." layer="..tostring(hp and hp._healPredictionLayer and hp._healPredictionLayer:IsVisible())
        .." HP="..tostring(UnitHealth(unit)).."/"..tostring(UnitHealthMax(unit))
        .." width="..tostring(hp and math.floor(hp:GetWidth()+.5)))
end

function XPerl_HealPrediction_Test()
    if InCombatLockdown() then print("Heal prediction test: leave combat first."); return end
    previewUntil = GetTime() + 10
    XPerl_HealPrediction_RefreshAll()
    print("Heal prediction TEST ONLY: 10 sec, injured player/target. No real healing estimate.")
    if UnitExists("player") then VisualStatus("player") end
    if UnitExists("target") then VisualStatus("target") end
end

function XPerl_HealPrediction_Enable()
    if not conf then print("Heal prediction settings not loaded yet."); return end
    conf.healPrediction = 1
    XPerl_HealPrediction_RefreshAll()
    print("Heal prediction enabled for the current configuration.")
end

function XPerl_HealPrediction_Diagnostics()
    XPerl_HealPrediction_RefreshAll()
    print("Heal prediction="..tostring(Enabled()).." setting="..tostring(conf and conf.healPrediction)
        .." native API="..type(UnitGetIncomingHeals)
        .." HealComm4="..tostring(LibStub and LibStub("LibHealComm-4.0",true) ~= nil)
        .." HealComm3="..tostring(LibStub and LibStub("LibHealComm-3.0",true) ~= nil))
    for _,u in ipairs({"player","target"}) do
        if UnitExists(u) then
            local amount, source = XPerl_HealPrediction_Amount(u)
            print(u.." native="..Native(u).." native player="..Native(u,"player").." result="..amount.." ("..source..")")
            local details={}
            local hot=HotPrediction(u,UnitGUID(u),details)
            print(u.." local HoT="..math.floor(hot+.5).." ["..table.concat(details,", ").."]")
            VisualStatus(u)
            if type(UnitBuff)=="function" then
                for i=1,10 do
                    local name,rank,_,_,_,a6,a7,a8,_,a10,a11=UnitBuff(u,i,"HELPFUL")
                    if not name then break end
                    print(u.." aura "..i.." "..name.." | "..tostring(a6)..","..tostring(a7)..","..tostring(a8)
                        .." | ID "..tostring(a10)..","..tostring(a11).." rank="..tostring(rank))
                end
            end
        end
    end
    for _,key in ipairs({"sent","start","cast","visual","stop","heal","periodic"}) do
        local e=lastEvent[key]
        if e then print(key.." "..e) end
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
    local explicit = type(d) == "number" and d or (type(b) == "number" and b)
    local id = explicit or sent.id or SpellID(a,b)
    if sent.id and explicit and sent.id ~= explicit then return end
    if sent.line and type(c)=="number" and sent.line~=c then return end
    local name, v2, v3, v4, v5, v6 = UnitCastingInfo("player")
    local finish = type(v6) == "number" and v6 or (type(v5) == "number" and v5)
    if not name or type(finish) ~= "number" or not id or finish/1000 <= GetTime() then return end
    if sent.name and sent.name ~= name then return end
    local tooltipAmount = TooltipAmount(id,name)
    local amount, source = DirectEstimate(id,sent.guid,tooltipAmount)
    local line = type(d)=="number" and c or (type(b)=="number" and a)
    cast = {id=id, name=name, guid=sent.guid, line=line, ends=finish/1000,
        amount=amount, tooltipAmount=tooltipAmount, source=source}
    lastEvent.visual=nil
    lastEvent.stop=nil
    lastEvent.cast="id="..id.." "..name.." amount="..math.floor(amount+.5).." source="..cast.source
        .." parsed="..math.floor(tooltipAmount+.5).." tooltip="..tostring(tooltipText[id] or "unavailable")
    sent = nil
    XPerl_HealPrediction_RefreshAll()
end

local watch = CreateFrame("Frame")
for _, event in ipairs({"UNIT_HEAL_PREDICTION", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
    "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "UNIT_SPELLCAST_SENT",
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "COMBAT_LOG_EVENT_UNFILTERED",
    "PLAYER_EQUIPMENT_CHANGED", "PLAYER_SPECIALIZATION_CHANGED", "SPELLS_CHANGED", "UNIT_AURA"}) do
    pcall(watch.RegisterEvent, watch, event)
end
watch:SetScript("OnEvent", function(self,event,...)
    local unit,a,b,c,d = ...
    if event == "UNIT_SPELLCAST_SENT" and unit == "player" then
        lastEvent.sent=table.concat({tostring(a),tostring(b),tostring(c),tostring(d)}, " | ")
        if not Enabled() then sent=nil; return end
        local name, target, id, line
        if type(b)=="string" and type(c)=="number" then -- modern forwarded form
            target,id=a,c
        else -- MoP: player, spell, rank, target, lineID
            name,target,line=a,c,type(d)=="number" and d or nil
        end
        local guid = Recipient(target)
        sent = guid and {guid=guid,id=id,name=name,line=line,time=GetTime()} or nil
    elseif event == "UNIT_SPELLCAST_START" then
        if unit=="player" then lastEvent.start=table.concat({tostring(a),tostring(b),tostring(c),tostring(d)}, " | ") end
        if Enabled() and UnitCastingInfo then StartCast(unit,a,b,c,d) end
    elseif event == "UNIT_SPELLCAST_DELAYED" and unit == "player" and cast and UnitCastingInfo then
        local name, _, _, v4, v5, v6 = UnitCastingInfo("player")
        local finish=type(v6)=="number" and v6 or (type(v5)=="number" and v5)
        if name == cast.name and finish then cast.ends=finish/1000 end
    elseif (event=="UNIT_SPELLCAST_STOP" or event=="UNIT_SPELLCAST_SUCCEEDED"
        or event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED") and unit=="player" then
        -- Keep a completed candidate briefly for the combat log, never for rendering.
        local eventID = type(d)=="number" and d or (type(b)=="number" and b)
        local line=type(d)=="number" and c or (type(b)=="number" and a)
        if cast and cast.line and line and line~=cast.line then return end
        if cast and eventID and eventID ~= cast.id then return end
        if cast and not eventID and type(a)=="string" and a~=cast.name then return end
        if cast then
            lastEvent.stop=event.." id="..cast.id.." line="..tostring(line)
                .." remaining="..("%.2f"):format(cast.ends-GetTime())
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
        local _, subevent, _, src, _, _, _, dst, _, _, _, id, spellName, _, amount, overheal, absorbed, critical = ...
        -- Reborn may also expose the retail combat-log getter.
        if not subevent and CombatLogGetCurrentEventInfo then
            _, subevent, _, src, _, _, _, dst, _, _, _, id, spellName, _, amount, overheal, absorbed, critical = CombatLogGetCurrentEventInfo()
        end
        if (subevent=="SPELL_HEAL" or subevent=="SPELL_PERIODIC_HEAL") and src==UnitGUID("player") then
            local key=subevent=="SPELL_HEAL" and "heal" or "periodic"
            lastEvent[key]="id="..tostring(id).." amount="..tostring(amount).." overheal="..tostring(overheal)
                .." absorbed="..tostring(absorbed).." crit="..tostring(critical)
        end
        if subevent=="SPELL_PERIODIC_HEAL" and Enabled() and type(id)=="number" and src==UnitGUID("player") then
            -- The event's spell name is argument 13 in the MoP/modern log.
            if not spellName and GetSpellInfo then spellName=GetSpellInfo(id) end
            RegisterHotTick(dst,id,spellName,math.max(Number(amount),Number(overheal)),absorbed,critical==true or critical==1)
            -- A new tick can establish a previously unknown custom HoT.
            if dst then hotAuraCache[dst]=nil end
        end
        if subevent=="SPELL_HEAL" and type(id)=="number" and src==UnitGUID("player")
            and not (critical==true or critical==1) and Number(absorbed)==0 and Number(amount)>0 then
            local candidate = cast or completed
            if IsDirect(id,spellName) or (candidate and candidate.id==id and candidate.guid==dst
                and (not candidate.completed or GetTime()-candidate.completed<2)) then
                learned[id]={amount=Number(amount),time=GetTime(),guid=dst}
            end
        end
    elseif event=="PLAYER_EQUIPMENT_CHANGED" or event=="PLAYER_SPECIALIZATION_CHANGED" or event=="SPELLS_CHANGED" then
        -- SPELLS_CHANGED can be emitted without a stat change; exact-rank
        -- combat-log observations remain usable for their bounded lifetime.
        if event~="SPELLS_CHANGED" then learned={} end
        hotLearned={}; hotDescriptions={}; hotSamples={}; auraDescriptions={}; hotAuraCache={}
        hotNames=nil; directNames=nil; tooltipText={}
    elseif event=="UNIT_AURA" and unit then
        local guid=UnitGUID(unit)
        if guid then hotAuraCache[guid]=nil end
        if Enabled() then XPerl_HealPrediction_RefreshAll(unit) end
    elseif event=="UNIT_HEAL_PREDICTION" then
        if Enabled() then XPerl_HealPrediction_RefreshAll(unit) end
    elseif event=="PLAYER_REGEN_DISABLED" then
        previewUntil=nil
        XPerl_HealPrediction_RefreshAll()
    else
        XPerl_HealPrediction_RefreshAll()
    end
end)
local elapsed, wasEnabled, lastPrune = 0, false, 0
watch:SetScript("OnUpdate", function(self, dt)
    elapsed = elapsed + dt
    if elapsed < 0.2 then return end
    elapsed = 0
    local now=GetTime()
    if now-lastPrune>=30 then
        lastPrune=now
        for guid,cache in pairs(hotAuraCache) do if now-cache.time>30 then hotAuraCache[guid]=nil end end
        for guid,list in pairs(auraDescriptions) do
            for id,entry in pairs(list) do if now-entry.expires>1 then list[id]=nil end end
            if not next(list) then auraDescriptions[guid]=nil end
        end
        for guid,list in pairs(hotSamples) do
            for id,sample in pairs(list) do if now-sample.lastTick>30 then list[id]=nil end end
            if not next(list) then hotSamples[guid]=nil end
        end
    end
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
