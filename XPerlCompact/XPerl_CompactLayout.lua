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
function XPerl_Compact_PositionCounter(frame, counter, portraitEnabled, portraitRight)
    if InCombatLockdown() or not (frame and counter and frame.portraitFrame and frame.nameFrame) then return end
    local anchor = portraitEnabled and frame.portraitFrame or frame.nameFrame
    if counter:GetParent() ~= frame then counter:SetParent(frame) end
    counter:ClearAllPoints()
    counter:SetSize(20, 18)
    local right = portraitEnabled and portraitRight
    if right then
        counter:SetPoint("TOPRIGHT", anchor, "TOPRIGHT", -2, -2)
    else
        counter:SetPoint("TOPLEFT", anchor, "TOPLEFT", 2, -2)
    end
    counter:SetScale(1)
    counter:SetFrameStrata("HIGH")
    counter:SetFrameLevel(anchor:GetFrameLevel() + 15)
    counter:EnableMouse(true)
    counter:SetHitRectInsets(0, 0, 0, 0)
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

-- Keep the square atlas icon within the rounded name panel at every UI scale.
function XPerl_Compact_PositionClassIcon(frame, icon, texture)
    if InCombatLockdown() or not (frame and frame.nameFrame and icon and texture) then return end
    local size = math.max(1, math.min(14, frame.nameFrame:GetHeight() - 10))
    icon:ClearAllPoints()
    icon:SetSize(size, size)
    icon:SetPoint("RIGHT", frame.nameFrame, "RIGHT", -5, 0)
    icon:SetFrameLevel(frame.nameFrame:GetFrameLevel() + 8)
    texture:ClearAllPoints()
    texture:SetAllPoints(icon)
end

-- The original X-Perl BLP has a visibly rounded single contour. The Reborn
-- client already renders it for debuff highlights, unlike the alpha06 TGA.
-- Retain the separate backdrop/edge colour controls and aura border overrides.
function XPerl_Compact_UseThinBorder(frame)
    frame.edgeFile = "Interface\\Addons\\XPerlCompact\\Images\\XPerl_Curse"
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
