-- Compact layout helpers for player, target and focus on 5.4.8.
-- The portrait and name/stats stack share their top edge; the backdrop
-- ends at the lower of the two. Do not include the old external badges.
function XPerl_Compact_UpdateHighlight(frame, portraitEnabled, portraitRight)
    if InCombatLockdown() then return end
    local highlight, name, stats, portrait = frame.highlight, frame.nameFrame, frame.statsFrame, frame.portraitFrame
    if not (highlight and name and stats and portrait) then return end
    local stackHeight = name:GetHeight() + stats:GetHeight() - 2
    local portraitHeight = portrait:GetHeight()
    local left, right, bottomOffset = name, stats, 0
    if portraitEnabled then
        if portraitRight then
            right = portrait
            bottomOffset = math.min(0, portraitHeight - stackHeight)
        else
            left = portrait
            bottomOffset = math.min(0, stackHeight - portraitHeight)
        end
    end
    highlight:ClearAllPoints()
    highlight:SetPoint("TOPLEFT", left, "TOPLEFT", 0, 0)
    highlight:SetPoint("BOTTOMRIGHT", right, "BOTTOMRIGHT", 0, bottomOffset)
    if highlight.tex then
        highlight.tex:ClearAllPoints()
        highlight.tex:SetAllPoints(highlight)
    end
end

-- A portrait badge is intentionally excluded from the global backdrop and
-- gradient lists, and uses the name bar as a fallback without a portrait.
local function CounterScale(counter)
    local anchor = counter._compactAnchor
    if not anchor then return end
    local scale = anchor:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if scale > 0 and counter:GetScale() ~= scale then counter:SetScale(scale) end
end

local function CounterVisibility(counter)
    local owner = counter._compactOwner
    if counter._compactRequested and owner and owner:IsVisible()
        and (owner ~= XPerl_Target or UnitExists("target")) then
        CounterScale(counter)
        counter:Show()
    else
        counter:Hide()
    end
end

function XPerl_Compact_SetCounterVisible(counter, visible)
    if not counter then return end
    counter._compactRequested = visible
    CounterVisibility(counter)
end

function XPerl_Compact_PositionCounter(frame, counter, portraitEnabled, portraitRight)
    if InCombatLockdown() or not (frame and counter and frame.portraitFrame and frame.nameFrame) then return end
    local anchor = portraitEnabled and frame.portraitFrame or frame.nameFrame
    -- Reborn's 3D model/secure unit hit region can cover a child badge even
    -- when its render level is raised. Make the badge an independent button.
    if counter:GetParent() ~= UIParent then counter:SetParent(UIParent) end
    counter._compactAnchor = anchor
    if not counter._compactOwner then
        counter._compactOwner = frame
        frame:HookScript("OnHide", function() counter:Hide() end)
        frame:HookScript("OnShow", function() CounterVisibility(counter) end)
        counter:HookScript("OnUpdate", function(self) CounterScale(self) end)
    end
    local model = frame.portraitFrame.portrait3D
    if model then model:EnableMouse(false) end
    CounterScale(counter)
    counter:ClearAllPoints()
    counter:SetSize(20, 18)
    local right = portraitEnabled and portraitRight
    if right then
        counter:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -2, -2)
    else
        counter:SetPoint("TOPLEFT", anchor, "TOPLEFT", 2, -2)
    end
    counter:SetFrameStrata("DIALOG")
    counter:SetFrameLevel(100)
    counter:EnableMouse(true)
    counter:SetHitRectInsets(-1, -1, -1, -1)
    counter:RegisterForClicks("LeftButtonUp")
    local label = counter:GetFontString()
    if label then
        label:ClearAllPoints()
        label:SetAllPoints(counter)
        label:SetJustifyH("CENTER")
        label:SetJustifyV("MIDDLE")
    end
    local highlight = counter:GetHighlightTexture()
    if highlight then
        highlight:ClearAllPoints()
        highlight:SetAllPoints(counter)
    end
    if counter.SetBackdrop then counter:SetBackdrop(nil) end
    if counter.gradient then counter.gradient:Hide() end
    CounterVisibility(counter)
end

-- Compact defaults: the player already knows their own class. On the
-- first use of an older Reborn profile, turn off its upstream default.
-- Later changes to the existing checkbox are respected.
function XPerl_Compact_InitPlayerClassIcon(config)
    local player = config and config.player
    if player and not player._compactClassIconInitialized then
        player.classIcon = nil
        player._compactClassIconInitialized = true
    end
end

-- Raid panel flags have historically been stored as both numbers and booleans.
function XPerl_Raid_Enabled(value)
    return value == true or value == 1
end

function XPerl_Compact_InitRaidLayout(config)
    local raid = config and config.raid
    if not raid then return end
    if type(raid.scale) ~= "number" then raid.scale = 0.8 end
    if type(raid.scaleExtra) ~= "number" then raid.scaleExtra = raid.scale end
    if type(raid.group) ~= "table" then
        raid.group = {1,1,1,1,1,1,1,1,1,1,1}
    end
    for i = 1,11 do
        raid.group[i] = XPerl_Raid_Enabled(raid.group[i])
    end
    raid.sortByClass = XPerl_Raid_Enabled(raid.sortByClass)
    raid.sortByRole = not raid.sortByClass and XPerl_Raid_Enabled(raid.sortByRole)
    raid.sortAlpha = XPerl_Raid_Enabled(raid.sortAlpha)
    raid.enable = XPerl_Raid_Enabled(raid.enable)
    raid.notInBG = XPerl_Raid_Enabled(raid.notInBG)
    raid.titles = XPerl_Raid_Enabled(raid.titles)
    for _, class in pairs(raid.class or {}) do
        class.enable = XPerl_Raid_Enabled(class.enable)
    end
end

-- Reborn uses the MoP texture API, so do not depend on the newer
-- MaskTexture API. Seven contiguous strips sample the original class cell
-- at identical proportions, trimming only the four outside corners.
-- No extra artwork, backdrop, frame or mouse region is drawn over the icon.
local roundedBands = {
    {0, .045, .105},
    {.045, .095, .047},
    {.095, .16, .012},
    {.16, .84, 0},
    {.84, .905, .012},
    {.905, .955, .047},
    {.955, 1, .105},
}
local classAtlas = "Interface\\Glues\\CharacterCreate\\UI-CharacterCreate-Classes"

local function PositionRoundedBands(icon, size)
    for i, band in ipairs(roundedBands) do
        local y1, y2, inset = band[1], band[2], band[3]
        local strip = icon._compactClassStrips[i]
        strip:ClearAllPoints()
        strip:SetPoint("TOPLEFT", icon, "TOPLEFT", size * inset, -size * y1)
        strip:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -size * inset, size * (1 - y2))
    end
end

-- Create once, during target/focus OnLoad, so changing targets in combat
-- only changes texture coordinates and visibility, not frame geometry.
function XPerl_Compact_InitRoundedClassIcon(icon, texture)
    if not (icon and texture) or icon._compactClassStrips then return end
    icon._compactClassStrips = {}
    texture:Hide()
    for i in ipairs(roundedBands) do
        local strip = icon:CreateTexture(nil, "ARTWORK")
        strip:SetTexture(classAtlas)
        strip:Hide()
        icon._compactClassStrips[i] = strip
    end
    PositionRoundedBands(icon, icon:GetHeight())
end

function XPerl_Compact_SetRoundedClassIcon(icon, l, r, t, b)
    if not icon then return end
    if not icon._compactClassStrips then
        -- Defensive fallback for a partially initialized module.
        if icon.classTexture then
            icon.classTexture:SetTexCoord(l, r, t, b)
            icon.classTexture:Show()
        end
        return
    end
    icon.classTexture:Hide()
    local du, dv = r-l, b-t
    for i, band in ipairs(roundedBands) do
        local y1, y2, inset = band[1], band[2], band[3]
        local strip = icon._compactClassStrips[i]
        strip:SetTexCoord(l + du * inset, r - du * inset,
                          t + dv * y1, t + dv * y2)
        strip:Show()
    end
end

-- Keep the class symbol inside the name panel at every UI scale.
function XPerl_Compact_PositionClassIcon(frame, icon, texture)
    if InCombatLockdown() or not (frame and frame.nameFrame and icon and texture) then return end
    local size = math.max(1, math.min(14, frame.nameFrame:GetHeight() - 10))
    icon:ClearAllPoints()
    icon:SetSize(size, size)
    icon:SetPoint("RIGHT", frame.nameFrame, "RIGHT", -5, 0)
    icon:SetFrameLevel(frame.nameFrame:GetFrameLevel() + 8)
    if icon._compactClassStrips then
        texture:Hide()
        PositionRoundedBands(icon, size)
    else
        texture:ClearAllPoints()
        texture:SetAllPoints(icon)
    end
end

-- Combat swords previously used the very same RIGHT anchor as the class
-- icon. Reserve a separate 14px slot, to the left of class and (without
-- portrait) the level badge. Keep the slot stable during combat.
local function ClassAndLevelSpace(config)
    return (config.classIcon and not config.classText and 21 or 0)
        + (not config.portrait and config.level and 32 or 0)
end

function XPerl_Compact_TargetNameRightInset(config)
    return 3 + ClassAndLevelSpace(config) + 16
end

function XPerl_Compact_PositionTargetCombatIcon(frame)
    if InCombatLockdown() or not (frame and frame.conf and frame.nameFrame and frame.nameFrame.combatIcon) then return end
    local icon = frame.nameFrame.combatIcon
    icon:ClearAllPoints()
    icon:SetWidth(14)
    icon:SetHeight(14)
    icon:SetPoint("RIGHT", frame.nameFrame, "RIGHT", -3 - ClassAndLevelSpace(frame.conf), 0)
end

-- Dedicated high-resolution, single-stroke rounded border for Reborn.
-- Keep the original edge size/insets and independent picker colours.
function XPerl_Compact_UseThinBorder(frame)
    frame.edgeFile = "Interface\\Addons\\XPerlCompact\\Images\\XPerl_CrispEdge"
    frame.edgeSize = 16
    frame.edgeInsets = 4
    for _, subframe in pairs(frame.FlashFrames or {}) do
        local bd = subframe:GetBackdrop()
        if bd then
            local r, g, b, a = subframe:GetBackdropColor()
            local er, eg, eb, ea = subframe:GetBackdropBorderColor()
            bd.edgeFile = frame.edgeFile
            bd.edgeSize = frame.edgeSize
            bd.insets = {left = frame.edgeInsets, right = frame.edgeInsets,
                         top = frame.edgeInsets, bottom = frame.edgeInsets}
            subframe:SetBackdrop(bd)
            subframe:SetBackdropColor(r, g, b, a)
            subframe:SetBackdropBorderColor(er, eg, eb, ea)
        end
    end
end
