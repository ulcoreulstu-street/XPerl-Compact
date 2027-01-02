# Changelog

## 2.0.1 — Raid layout and RaidHelper startup fixes

- Load per-character RaidHelper settings on its own ADDON_LOADED; start assist counters after PLAYER_LOGIN, including late-load and missing-event fallbacks.
- Wait for initialization before computing counters, and preserve existing settings and assist window dimensions.
- Regression tests cover early frame updates, fresh/malformed/saved settings, late loading and login without ADDON_LOADED.
- Add independent raid scales for panels 1–5 and 6–11, keep old profiles at their previous scale, and align enabled panels in screen coordinates.
- Fix numeric/boolean group visibility, secure header filters and edit-mode previews; add an Only 1–5 group preset.
- Promote the tested update to the stable `reborn` branch; all 16 modules retain the Sirus Launcher update metadata.

## 2.0.0 — First Reborn release branch

- Promote the tested alpha17 code to the dedicated `reborn` release branch for Interface 50400.
- Set consistent version 2.0.0 and per-module Sirus Launcher update URLs to `tree/reborn/<module>`.
- No gameplay, profile, layout or healing code changes. Launcher recognition must be confirmed in the Reborn client.

## 2.0.0-alpha17 — Crisp rounded unit-frame borders

- Original high-resolution, single-stroke rounded BLP2 border textures for unit frames.
- Thin standard and small raid borders with crisp alpha coverage; preserve frame geometry, tint, transparency and combat/debuff colors.
- No profile, healing or aura behavior changes.

## 2.0.0-alpha16 — Unified profiles and direct heal rendering

- Merge character settings and saved frame positions in the left profile list; remove the separate right dropdown and relocate the mode/reset controls.
- Preserve named and legacy entries, protect character records from accidental deletion, label partial records and retain named-only login auto-apply.
- Reject unresolved Reborn spell-description variables, use real exact-rank observations over partial incoming-heal totals, and distinguish cast lines when processing delayed stop events.
- Keep the working HoT-only path and capture last-cast rendering/stop diagnostics.

## 2.0.0-alpha15 — Health-relative damage absorb overlay

- Anchor the damage absorb HP overlay at the current health boundary instead of the fixed right edge.
- Fit overflow within the bar, retain visibility at full HP, mirror in inverse-health mode and follow width and HP changes without altering protected frame geometry.
- Preserve the separate amount rows, heal-absorb overlay and alpha14 incoming-heal prediction.

## 2.0.0-alpha14 — Direct heal amount correction

- Direct healing tooltip parsing now requires an actual healing clause and an explicit amount, preventing spell name/rank or cast time from being read as HP.
- Prefer a fresh noncritical measured heal of the exact rank and recipient; retain the existing bounded fallback window for missing or grossly underestimated descriptions.
- Report both the parsed direct tooltip amount and selected estimate in diagnostics.
- Keep alpha13 periodic-heal calculation unchanged.

## 2.0.0-alpha13 — Ranked healing on Reborn

- Handle ranked HoT IDs (including Renew 25221) and other localized ranks using spell-family metadata without mixing amounts between ranks.
- Read the exact rank spell tooltip and fall back to the active aura tooltip; if neither has a usable amount, the first actual tick of a known HoT establishes the estimate.
- Ranked cast events use the authoritative START ID and SENT recipient/line ID, rather than a guessed base spell ID; retain exact-rank observed direct heals for the same recipient.
- Diagnostics include actual aura IDs, ranks, unavailable tooltip text and last cast estimate.

## 2.0.0-alpha12 — Independent incoming-heal overlay

- Explicit mouse-transparent overlay above the health bar, independent of the legacy expectedHealth widget; fixed anchors and native texture path.
- Register primary frames independently of health events, support inverted bars and boolean settings; check HELPFUL auras when PLAYER filtering returns no usable aura.
- Ten-second preview and expanded diagnostic report of actual visual state, raw buffs, spellcast events and observed local healing.

## 2.0.0-alpha11 — Periodic heal prediction

- Local five-second HoT estimates for own active healing auras, using localized pure-HoT tooltips and observed periodic combat-log ticks.
- Account for aura expiry, removal, observed tick timing, recipient GUID and custom spell ID/name matching; do not double count native/HealComm data.
- Expanded heal diagnostics show active local periodic healing and its estimated source.

## 2.0.0-alpha10 — Healing fallback and lighter options load

- Separate saved prediction setting, native player-caster query, optional HealComm 4/3 and local direct-heal cast estimates from tooltips/observed heals.
- Diagnostic source report and out-of-combat five-second rendering test.
- Preload options after world entry; defer first open into a separate frame, catch load failures and delay hidden-tab label measurements.

## 2.0.0-alpha09 — Counter input and healing

- Independent portrait counter hit regions, following unit scale and visibility.
- Separate absorb values in the existing numeric column when enabled.
- Incoming heal segment above health background, native API with optional loaded HealComm fallback.
- LDB callbacks registered at object creation, supporting alternate click signatures.

## 2.0.0-alpha08 — Class icon polish

- Trim the four corners of target/focus class icons using slices of the native 5.4.8 atlas, without a background or modern masking API.
- Move the combat indication into a distinct compact slot and reserve name text space so the combat and class symbols never overlap.

## 2.0.0-alpha07 — Geometry and minimap fixes

- Absolute native heights for the target/focus and absorb layout, independent of floating-point rounding or repeated tab switches.
- Use the original rounded X-Perl BLP outline with matching background insets, including debuff highlights.
- Anchor the minimap icon around the actual current rim, clear stale anchors, and use effective scale for dragging.

## 2.0.0-alpha06 — Rounded edges, counters, Custom Sirus

- Single rounded edge atlas, preserving independent border/background colors.
- Centered, elevated, mouse-enabled counter buttons, with matching hover geometry.
- Custom Sirus: damage and healing absorption (separate bars or HP overlays, texture/color, party/raid options) using native 5.4.8 getters; disabled by default and gracefully omitted if unavailable.
- Existing incoming-heal prediction available in Custom Sirus.
- Unified named profiles in the original left sidebar; auto-apply and active-profile indicator restored there.

## 2.0.0-alpha05 — Compact frame appearance
- Own class icon defaults to hidden; older Reborn profiles receive this setting once on activation. The existing player class-icon checkbox remains available.
- Inset player (optional), target and focus class icons to 14 units with 5-unit right padding and vertical centering.
- Player, target and focus use the bundled thin border with separately configurable edge and background colors; debuff highlight restores the same border.
- No profile reset or layout migration.

## 2.0.0-alpha04 — Target-of-target auras
- Always update both sibling aura containers on target-of-target and related frames, including when the last aura type is turned off.
- Clear cached hidden icons and layout state when both types are disabled or the unit disappears; keep independent buff/debuff settings.
- Localize the target-of-target debuff option and tooltip in Russian.
- No SavedVariables reset or migration required.

## 2.0.0-alpha03 — Compact portrait geometry
- Correct player, target and focus selection outlines using actual name/stats/portrait bounds, including portrait-off and tall bars.
- Player class icon moved into name bar; reserve space for long names and optional level badge.
- Player targetting count and target assist count are transparent text badges at the top portrait corners. Keep tooltip and click behavior.
- Remove the counter backdrop and gradient registration; preserve hostile warning via text color.
- SavedVariables compatible with alpha02; no change to aura or custom absorb behavior.

## 2.0.0-alpha02 — options module detection
- Fix all stale upstream addon IDs in options XML, including player buff/debuff visibility, cast bar, pet/target-of-target, raid pets, custom highlight and module toggles.
- Keep optional modules hidden/disabled when actually absent. Normalize boolean reload checks.
- Add module visibility diagnostics to /xpreborn and a regression test for addon lookups and the player buff panel.
- Existing Reborn alpha01 SavedVariables remain compatible.

## 2.0.0-alpha01 — Reborn testing
- Separate branch, 5.4.8 upstream r860 plus tested Reborn startup compatibility.
- Compact portrait level and target display layout.
- Full-settings named profile snapshots and frame positions; isolated copies and per-character active profile state.
- Synchronize scale limits when applying profiles.
- Aura blacklist on supported non-secure unit frames; player aura filter disabled.
- 16 modules, Interface 50400. No launcher auto-update or automatic WotLK profile migration.
- In-client verification pending for Compact itself. Stable 3.3.5a edition stays on main.
