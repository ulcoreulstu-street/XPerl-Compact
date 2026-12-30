-- Native MoP damage and heal absorb displays. No assumptions about custom Sirus aura IDs.
local ABSORB_RGB = {r = 0.4, g = 0.7, b = 1.0}
local HEALABSORB_RGB = {r = 0.9, g = 0.2, b = 0.4}

function XPerl_Absorb_Defaults()
	return {
		enable		= nil,
		party		= 1,
		raid		= 1,
		texture		= {"Default", "Interface\\TargetingFrame\\UI-StatusBar"},
		color		= {r = ABSORB_RGB.r, g = ABSORB_RGB.g, b = ABSORB_RGB.b},
		separateBar	= 1,
		overlay		= nil,
		healAbsorb	= {
			enable		= nil,
			texture		= {"Default", "Interface\\TargetingFrame\\UI-StatusBar"},
			color		= {r = HEALABSORB_RGB.r, g = HEALABSORB_RGB.g, b = HEALABSORB_RGB.b},
			separateBar	= nil,
			overlay		= 1,
		},
	}
end

function XPerl_Absorb_EnsureConfig(db)
	if (not db) then
		return XPerl_Absorb_Defaults()
	end
	-- Unchecked options store nil (GetChecked). Do not treat nil as "missing" for
	-- enable/party/raid/healAbsorb.enable — that would restore defaults on tab change / login.
	if (not db.absorb) then
		db.absorb = XPerl_Absorb_Defaults()
	else
		local d = XPerl_Absorb_Defaults()
		if (not db.absorb.texture) then
			db.absorb.texture = d.texture
		end
		if (not db.absorb.color) then
			db.absorb.color = d.color
		end
		if (not db.absorb.separateBar and not db.absorb.overlay) then
			db.absorb.separateBar = 1
			db.absorb.overlay = nil
		end
		if (not db.absorb.healAbsorb) then
			db.absorb.healAbsorb = d.healAbsorb
		else
			local h = db.absorb.healAbsorb
			if (not h.texture) then
				h.texture = d.healAbsorb.texture
			end
			if (not h.color) then
				h.color = d.healAbsorb.color
			end
			if (not h.separateBar and not h.overlay) then
				h.overlay = 1
				h.separateBar = nil
			end
		end
	end
	return db.absorb
end

local frames = setmetatable({}, {__mode = "k"})
local conf
local pending
local specs = {
    {key = "damage", api = "UnitGetTotalAbsorbs", direction = "RIGHT"},
    {key = "healing", api = "UnitGetTotalHealAbsorbs", direction = "LEFT"},
}

local function Config()
    return conf and XPerl_Absorb_EnsureConfig(conf)
end

local function Kind(frame)
    local name = frame:GetName() or ""
    if name == "XPerl_Player" or name == "XPerl_Target" or name == "XPerl_Focus" then return "unit" end
    if name:match("^XPerl_party%d+$") then return "party" end
    if name:match("^XPerl_Raid_Grp%d+UnitButton%d+$") or
       (name:match("^XPerl_Raid_Grp%d+") and frame.statsFrame and frame.statsFrame.healthBar) then
        return "raid"
    end
end

local function Enabled(cfg, kind, spec)
    if not cfg or not kind or (kind == "party" and not cfg.party) or (kind == "raid" and not cfg.raid) then return end
    local c = spec.key == "healing" and cfg.healAbsorb or cfg
    if c and c.enable and type(_G[spec.api]) == "function" then return c end
end

local function Extra(kind)
    local cfg, total = Config(), 0
    for _, spec in ipairs(specs) do
        local c = Enabled(cfg, kind, spec)
        if c and c.separateBar then total = total + (kind == "raid" and 8 or 12) end
    end
    return total
end

function XPerl_Absorb_RaidExtra()
    return Extra("raid")
end

-- Heights are always resolved from a native baseline, never from the last
-- rendered height. GetHeight() can round/lag after a scale or anchor update.
-- In particular, target/focus must not use that value as a fresh baseline.
local function Resize(region, extra, base)
    if not region then return end
    base = base or region._absorbNativeHeight
    if not base then return end
    region._absorbNativeHeight = base
    region._absorbExtraHeight = extra
    local height = base + extra
    if math.abs((region:GetHeight() or 0) - height) > 0.01 then region:SetHeight(height) end
end

function XPerl_Absorb_SetNativeHeight(region, height)
    Resize(region, region._absorbExtraHeight or 0, height)
end

function XPerl_Absorb_GetExtra(frame)
    local state = frames[frame]
    return state and state.extra or 0
end

function XPerl_Absorb_SetPortraitHeight(frame, height)
    local extra = XPerl_Absorb_GetExtra(frame)
    XPerl_Absorb_SetNativeHeight(frame.portraitFrame, height)
    if not InCombatLockdown() then Resize(frame.portraitFrame, extra) end
end

local function HideVisual(visual)
    if visual then visual.row:Hide(); visual.overlay:Hide() end
end

local function MakeVisual(frame, spec)
    local hp = frame.statsFrame.healthBar
    local bar = CreateFrame("StatusBar", nil, frame.statsFrame)
    bar:EnableMouse(false)
    bar:SetFrameLevel(hp:GetFrameLevel())
    local bg = bar:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints(bar)
    bg:SetTexture(0.07, 0.07, 0.07, 0.8)
    local label = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetAllPoints(bar)
    label:SetJustifyH("CENTER")
    label:SetJustifyV("MIDDLE")
    label:SetTextColor(1, 1, 1)
    local sideLabel = bar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    sideLabel:SetPoint("LEFT", bar, "RIGHT", 0, 1)
    sideLabel:SetWidth(35)
    sideLabel:SetJustifyH("LEFT")
    sideLabel:SetTextColor(1, 1, 1)
    sideLabel:Hide()
    if XPerl_RegisterUnitText then
        XPerl_RegisterUnitText(label)
        XPerl_RegisterUnitText(sideLabel)
    end
    local overlay = hp:CreateTexture(nil, "ARTWORK")
    overlay:SetDrawLayer("ARTWORK", 2)
    local dir = spec.direction
    overlay:SetPoint("TOP"..dir, hp, "TOP"..dir, 0, 0)
    overlay:SetPoint("BOTTOM"..dir, hp, "BOTTOM"..dir, 0, 0)
    bar:Hide(); overlay:Hide()
    return {row = bar, label = label, sideLabel = sideLabel, overlay = overlay}
end

local function Amount(api, unit)
    if type(_G[api]) ~= "function" then return 0 end
    local ok, amount = pcall(_G[api], unit)
    amount = ok and tonumber(amount) or 0
    if not amount or amount ~= amount or amount == math.huge then return 0 end
    return math.max(0, amount)
end

-- Anchor a damage shield at the filled health boundary (not at the
-- fixed end of the health bar). Keep the whole proportional segment
-- visible if HP + absorb exceeds max HP: fit its overflow back within
-- the health bar. This also keeps shields visible at full health.
-- Only the unprotected texture region moves, never the unit frame.
local function PositionDamageOverlay(overlay, hp, unit, amount, maxHealth)
    local width = hp:GetWidth()
    local current = tonumber(UnitHealth(unit))
    if not width or width <= 0 or not current or current ~= current or current <= 0 then
        overlay:Hide()
        return
    end
    current = math.min(current, maxHealth)
    local shield = math.min(amount, maxHealth)
    local left = width * math.min(current, maxHealth-shield) / maxHealth
    local right = math.min(width, left + width * shield / maxHealth)
    -- X-Perl inverse mode fills the missing portion, from left to right.
    -- Mirror the segment so it still touches the displayed HP boundary.
    if conf and conf.bar and conf.bar.inverse then left, right = width-right, width-left end
    if overlay._xpLeft ~= left or overlay._xpRight ~= right then
        overlay:ClearAllPoints()
        overlay:SetPoint("TOPLEFT", hp, "TOPLEFT", left, 0)
        overlay:SetPoint("BOTTOMRIGHT", hp, "BOTTOMLEFT", right, 0)
        overlay._xpLeft, overlay._xpRight = left, right
    end
    overlay:Show()
end

function XPerl_Absorb_Update(frame)
    local state = frames[frame]
    if not state then return end
    local cfg = Config()
    local unit = frame.partyid or (frame.GetAttribute and frame:GetAttribute("unit"))
    local visible = frame:IsVisible() and unit and UnitExists(unit)
    local maxHealth = visible and UnitHealthMax(unit) or 0
    for _, spec in ipairs(specs) do
        local visual = state[spec.key]
        local c = Enabled(cfg, state.kind, spec)
        if visual then
            if not c or not visible or maxHealth <= 0 then
                HideVisual(visual)
            else
                local amount = Amount(spec.api, unit)
                if c.separateBar and visual.rowReady then
                    visual.row:SetMinMaxValues(0, math.max(1, maxHealth, amount))
                    visual.row:SetValue(amount)
                    local hp = frame.statsFrame.healthBar
                    local mp = frame.statsFrame.manaBar
                    local side = (hp.percent and hp.percent:IsShown()) or
                        (mp and mp.percent and mp.percent:IsShown())
                    local label = amount >= 1000000 and string.format("%.1fM", amount / 1000000)
                        or amount >= 10000 and string.format("%.1fK", amount / 1000)
                        or tostring(math.floor(amount + 0.5))
                    if side then
                        visual.label:SetText("")
                        visual.label:Hide()
                        visual.sideLabel:SetText(label)
                        visual.sideLabel:Show()
                    else
                        visual.sideLabel:Hide()
                        visual.label:SetText(label)
                        visual.label:Show()
                    end
                    visual.row:Show()
                else
                    visual.row:Hide()
                end
                if c.overlay and amount > 0 then
                    local hp = frame.statsFrame.healthBar
                    if spec.key == "damage" then
                        PositionDamageOverlay(visual.overlay, hp, unit, amount, maxHealth)
                    else
                        -- Heal-absorb is a different effect; preserve its
                        -- existing display mode and placement.
                        visual.overlay:SetWidth(math.max(0.01, hp:GetWidth() * math.min(1, amount / maxHealth)))
                        visual.overlay:Show()
                    end
                else
                    visual.overlay:Hide()
                end
            end
        end
    end
end

-- Invoked by the existing native layout code before setting health anchors.
-- Never alter protected unit-frame geometry in combat.
function XPerl_Absorb_PrepareLayout(frame)
    local kind = Kind(frame)
    if not kind then return 0 end
    local state = frames[frame]
    if InCombatLockdown() then
        local cfg = Config()
        if Extra(kind) ~= (state and state.extra or 0) or
            (not state and (Enabled(cfg, kind, specs[1]) or Enabled(cfg, kind, specs[2]))) then
            pending = true
        end
        return state and state.extra or 0
    end
    if not state then state = {kind = kind, extra = 0}; frames[frame] = state end
    local cfg = Config()
    local extra = Extra(kind)
    state.extra = extra
    if frame == XPerl_Target or frame == XPerl_Focus then
        -- All three native heights in the 5.4.8 XML are fixed. Mana visibility
        -- alone selects the shorter stats frame; changing tabs or scale cannot
        -- change the baseline. Use SetHeight only with the absolute result.
        local manaShown = frame.statsFrame.manaBar:IsShown()
        local fat = conf and conf.bar and conf.bar.fat
        local statsHeight = manaShown and 40 or (28 + (fat and fat ~= 0 and 2 or 0))
        Resize(frame.statsFrame, extra, statsHeight)
        Resize(frame.portraitFrame, extra, 62)
        Resize(frame, extra, 60)
    elseif kind == "party" then
        Resize(frame.statsFrame, extra, 41)
        Resize(frame.portraitFrame, extra, 62)
        Resize(frame, extra, 60)
        if frame.levelFrame then
            Resize(frame.levelFrame, frame.portraitFrame:IsShown() and 0 or extra,
                frame.portraitFrame:IsShown() and 22 or 41)
        end
    elseif frame == XPerl_Player then
        -- Player power, XP and reputation bars explicitly set native heights.
        Resize(frame.statsFrame, extra, frame.statsFrame._absorbNativeHeight or 40)
        Resize(frame.portraitFrame, extra, frame.portraitFrame._absorbNativeHeight or 62)
    elseif kind == "raid" then
        Resize(frame.statsFrame, extra, frame.statsFrame._absorbNativeHeight or 21)
    end
    for _, spec in ipairs(specs) do
        local c = Enabled(cfg, kind, spec)
        local visual = state[spec.key]
        if c then
            if not visual then visual = MakeVisual(frame, spec); state[spec.key] = visual end
            local tex = c.texture[2] or "Interface\\TargetingFrame\\UI-StatusBar"
            local r, g, b = c.color.r, c.color.g, c.color.b
            visual.row:SetStatusBarTexture(tex)
            visual.row:SetStatusBarColor(r, g, b)
            visual.overlay:SetTexture(tex)
            visual.overlay:SetVertexColor(r, g, b, 0.68)
        else
            HideVisual(visual)
        end
    end
    return extra
end

function XPerl_Absorb_LayoutRows(frame)
    if InCombatLockdown() then return end
    local state = frames[frame]
    if not state then return end
    local cfg, offset = Config(), 0
    local rowHeight = state.kind == "raid" and 8 or 12
    local hp = frame.statsFrame.healthBar
    for _, spec in ipairs(specs) do
        local visual = state[spec.key]
        local c = Enabled(cfg, state.kind, spec)
        if visual then
            visual.rowReady = c and c.separateBar
            if visual.rowReady then
                visual.row:ClearAllPoints()
                visual.row:SetPoint("BOTTOMLEFT", hp, "TOPLEFT", 0, offset + 1)
                visual.row:SetPoint("BOTTOMRIGHT", hp, "TOPRIGHT", 0, offset + 1)
                visual.row:SetHeight(rowHeight - 1)
                offset = offset + rowHeight
            end
        end
    end
    XPerl_Absorb_Update(frame)
    if state.kind == "unit" and frame.conf and XPerl_Compact_UpdateHighlight then
        XPerl_Compact_UpdateHighlight(frame, frame.conf.portrait, frame ~= XPerl_Player)
    end
end

function XPerl_Absorb_LayoutRaid(frame, fullHeight, statsHeight)
    if InCombatLockdown() then
        if not frames[frame] and (Extra("raid") > 0 or Enabled(Config(), "raid", specs[1]) or Enabled(Config(), "raid", specs[2])) then pending = true end
        return
    end
    local extra = Extra("raid")
    Resize(frame, extra, fullHeight)
    Resize(frame.statsFrame, extra, statsHeight)
    XPerl_Absorb_PrepareLayout(frame)
    local hp = frame.statsFrame.healthBar
    hp:ClearAllPoints()
    hp:SetPoint("TOPLEFT", frame.statsFrame, "TOPLEFT", 3, -3 - extra)
    hp:SetPoint("BOTTOMRIGHT", frame.statsFrame, "TOPRIGHT", -3, -18 - extra)
    XPerl_Absorb_LayoutRows(frame)
end

function XPerl_Absorb_APIStatus()
    local missing = {}
    for _, spec in ipairs(specs) do
        if type(_G[spec.api]) ~= "function" then table.insert(missing, spec.api) end
    end
    if #missing == 0 then return "" end
    return (XPERL_CONF_ABSORB_API_MISSING or "Client API unavailable:") .. "\n" .. table.concat(missing, "\n")
end

function XPerl_Absorb_RefreshAll()
    if InCombatLockdown() then pending = true; return end
    pending = nil
    if conf and XPerl_OptionActions then XPerl_OptionActions() end
    for frame in pairs(frames) do XPerl_Absorb_Update(frame) end
end

XPerl_RequestConfig(function(new)
    conf = new
    if conf then XPerl_Absorb_EnsureConfig(conf) end
end, "$Revision: absorb-reborn $")

local watch = CreateFrame("Frame")
for _, event in ipairs({"UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_HEAL_ABSORB_AMOUNT_CHANGED",
    "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED"}) do
    pcall(watch.RegisterEvent, watch, event)
end
watch:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_REGEN_ENABLED" and pending then XPerl_Absorb_RefreshAll() end
    for frame in pairs(frames) do XPerl_Absorb_Update(frame) end
end)
-- Some custom clients expose the MoP getters but omit absorb-change events.
local elapsed = 0
watch:SetScript("OnUpdate", function(self, dt)
    elapsed = elapsed + dt
    if elapsed < 0.25 then return end
    elapsed = 0
    local c = Config()
    if c and (c.enable or c.healAbsorb.enable) then
        for frame in pairs(frames) do XPerl_Absorb_Update(frame) end
    end
end)
