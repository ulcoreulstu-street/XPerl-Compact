-- A prediction is a coloured segment of missing HP, not an entire status
-- bar underneath the opaque health background. Native MoP values are
-- preferred; a compatible, already-loaded HealComm may supply a fallback.
local conf
local tracked = setmetatable({}, {__mode = "k"})

local function Number(value)
    value = tonumber(value)
    return value and value == value and value < math.huge and math.max(0, value) or 0
end

function XPerl_HealPrediction_Amount(unit)
    if not unit or not UnitExists(unit) then return 0 end
    if type(UnitGetIncomingHeals) == "function" then
        local ok, amount = pcall(UnitGetIncomingHeals, unit)
        if ok and Number(amount) > 0 then return Number(amount) end
    end
    local hc = LibStub and LibStub("LibHealComm-4.0", true)
    if hc and hc.GetHealAmount and hc.ALL_HEALS then
        local guid = UnitGUID(unit)
        if guid then
            local ok, amount = pcall(hc.GetHealAmount, hc, guid, hc.ALL_HEALS, GetTime() + 5)
            if ok and Number(amount) > 0 then
                local modifier = 1
                if hc.GetHealModifier then
                    local valid, value = pcall(hc.GetHealModifier, hc, guid)
                    if valid and type(value) == "number" then modifier = Number(value) end
                end
                return Number(Number(amount) * modifier)
            end
        end
    end
    return 0
end

-- Called once at XML load, before secure frame geometry could be locked.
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
    if not (conf and conf.highlight and conf.highlight.HEAL and frame:IsVisible()
        and hp:IsVisible() and unit and UnitExists(unit) and not UnitIsDeadOrGhost(unit)) then
        tex:Hide()
        return
    end
    local maximum, current = Number(UnitHealthMax(unit)), Number(UnitHealth(unit))
    local width = hp:GetWidth()
    if maximum <= 0 or current >= maximum or not width or width <= 0 then
        tex:Hide()
        return
    end
    local amount = math.min(XPerl_HealPrediction_Amount(unit), maximum - current)
    if amount <= 0 then tex:Hide(); return end
    local left, right = width * current / maximum, width * (current + amount) / maximum
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", hp, "TOPLEFT", left, 0)
    tex:SetPoint("BOTTOMRIGHT", hp, "BOTTOMLEFT", right, 0)
    tex:Show()
end

function XPerl_HealPrediction_RefreshAll()
    for frame in pairs(tracked) do XPerl_HealPrediction_Update(frame) end
end

XPerl_RequestConfig(function(new)
    conf = new
    XPerl_HealPrediction_RefreshAll()
end, "$Revision: heal-reborn $")

-- Also refresh when a custom client omits UNIT_HEAL_PREDICTION or when
-- HealComm is loaded later. No combat-log estimates or guessed spell values.
local watch = CreateFrame("Frame")
for _, event in ipairs({"UNIT_HEAL_PREDICTION", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
    "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED"}) do
    pcall(watch.RegisterEvent, watch, event)
end
watch:SetScript("OnEvent", XPerl_HealPrediction_RefreshAll)
local elapsed, wasEnabled = 0, false
watch:SetScript("OnUpdate", function(self, dt)
    elapsed = elapsed + dt
    if elapsed < 0.15 then return end
    elapsed = 0
    local enabled = conf and conf.highlight and conf.highlight.HEAL
    if enabled or wasEnabled then XPerl_HealPrediction_RefreshAll() end
    wasEnabled = enabled
end)
