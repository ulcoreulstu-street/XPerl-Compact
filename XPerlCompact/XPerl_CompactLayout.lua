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
    counter:SetFrameLevel(anchor:GetFrameLevel() + 5)
    if counter.SetBackdrop then counter:SetBackdrop(nil) end
    if counter.gradient then counter.gradient:Hide() end
end
