-- X-Perl Reborn compatibility, alpha 01
-- License: GNU GPL v3 (see LICENSE.txt)
-- Loaded before the original localization tables. Do not override WoW API globals.
local unresolved = {}

function XPerl_RebornSpellKey(id)
    local name = GetSpellInfo(id)
    if type(name) == "string" and name ~= "" then
        unresolved[id] = nil
        return name
    end
    unresolved[id] = true
    -- Original tables are indexed by spell name. A numeric key is harmless for
    -- those lookups, and lets the absorb code use its existing spell-ID fallback.
    return id
end

-- Read-only diagnostics for tester feedback; no changes to SavedVariables or UI.
local function status(name)
    return name .. "=" .. type(_G[name])
end

local function frameStatus(name)
    local f = _G[name]
    if not f then return name .. "=missing" end
    local unit = f.GetAttribute and f:GetAttribute("unit")
    return name .. ": shown=" .. tostring(f:IsShown())
        .. " unit=" .. tostring(unit) .. " conf=" .. type(f.conf)
end

SLASH_XPERLREBORN1 = "/xpreborn"
SlashCmdList["XPERLREBORN"] = function(msg)
    if msg == "healtest" and XPerl_HealPrediction_Test then XPerl_HealPrediction_Test(); return end
    if msg == "heal on" and XPerl_HealPrediction_Enable then XPerl_HealPrediction_Enable(); return end
    if msg == "heal" and XPerl_HealPrediction_Diagnostics then XPerl_HealPrediction_Diagnostics(); return end
    local version, build, _, toc = GetBuildInfo()
    print("XPerl Compact Reborn 2.0.0-alpha14 | client " .. tostring(version)
        .. " build " .. tostring(build) .. " TOC " .. tostring(toc))
    print(status("XPerl_Highlight") .. " " .. status("XPerl_DefaultRangeSpells")
        .. " " .. status("XPerlDB"))
    print(frameStatus("XPerl_Player"))
    print(frameStatus("XPerl_Target"))
    print(frameStatus("XPerl_Focus"))
    print(frameStatus("TargetFrame"))
    print("PlayerBuffs loaded=" .. tostring(IsAddOnLoaded("XPerlCompact_PlayerBuffs"))
        .. " ArcaneBar loaded=" .. tostring(IsAddOnLoaded("XPerlCompact_ArcaneBar")))
    local buffOptions = XPerl_Options_Player_Options_Buffs
    print("Player buffs options=" .. (buffOptions and tostring(buffOptions:IsShown()) or "not initialized"))
    print(status("XPerl_Profiles_Apply") .. " " .. status("XPerl_HiddenDebuffs_ShouldHide") .. " " .. status("UnitGetTotalAbsorbs"))
    print("target exists=" .. tostring(UnitExists("target"))
        .. " " .. status("ComboFrame"))
    if XPerl_HealPrediction_Diagnostics then XPerl_HealPrediction_Diagnostics() end
    local ids = {}
    for id in pairs(unresolved) do ids[#ids + 1] = id end
    table.sort(ids)
    local buffer = {}
    for i, id in ipairs(ids) do
        buffer[#buffer + 1] = tostring(id)
        if #buffer == 12 or i == #ids then
            print("Unresolved spell IDs: " .. table.concat(buffer, ", "))
            buffer = {}
        end
    end
    if #ids == 0 then print("Unresolved spell IDs: none") end
end
