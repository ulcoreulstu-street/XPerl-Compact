# XPerl Compact Reborn

**2.0.1** (hotfix candidate) for WoW 5.4.8 (Interface 50400), Sirus Reborn. The stable Reborn branch is `reborn` (2.0.0 until this hotfix is tested); the stable 3.3.5a edition remains on `main`. Development continues separately on `feature/reborn-5.4.8`.

Based on X-Perl 3.7.5 r860 and the Reborn compatibility Alpha 01 that Anton tested on build 18414. The Compact layer adapts portrait level badges, target class/combo layout, named account-wide profiles (full settings and frame positions), scale slider synchronization, and configurable buff/debuff filtering for ordinary unit frames. The 5.4.8 modules and native heal prediction are retained. Player aura filtering is intentionally disabled because the 5.4.8 player aura module uses secure headers. The WotLK-specific absorption API was replaced by native MoP getters in alpha06. HD model adjustments and experimental extended aura limits are not included in this release.

## Installation

Close Reborn, back up its WTF folder and move aside all existing XPerl and XPerlCompact folders from that client's Interface/AddOns. Copy all 16 XPerlCompact* directories to Interface/AddOns and enable the needed modules. Use /xperl for settings and /xpreborn for read-only diagnostics. Do not install alongside other X-Perl variants; the global frame identifiers overlap. Do not overwrite your stable 3.3.5a install or import its profile SavedVariables directly. The release enables Sirus Launcher update metadata on all 16 modules. Install this release manually once if upgrading from alphas that intentionally omitted the metadata; subsequent launcher updates should use the `reborn` branch.

All profile management is in the bottom-left sidebar. Save a named profile to capture complete settings and positions. Select another character there to copy both when available, then click Load. Character entries cannot be deleted; old position-only entries and settings-only entries carry a suffix and tooltip. With shared settings, applying a profile changes the account-wide configuration; enable Per character to keep edits local. The login checkbox only reapplies the last explicitly saved named profile. Reset restores current settings without removing saved named profiles.

## Sirus Launcher (WoW 5.4.8)

Every module declares `Interface: 50400`, `Version: 2.0.1`, `X-Sirus-Category: 16` and its own directory URL:

```ini
## X-Sirus-Update: https://github.com/ulcoreulstu-street/XPerl-Compact/tree/reborn/XPerlCompact
```

The core website link also points to [reborn](https://github.com/ulcoreulstu-street/XPerl-Compact/tree/reborn). The launcher must be pointed at the Reborn client's AddOns directory, not the 3.3.5a client. Do not reuse the same AddOns folders across clients. A fresh launcher scan in the Reborn UI is required to confirm detection; this repository cannot validate the launcher runtime. If a module is not recognized, install the release zip manually and report the launcher version and displayed URL.

Release discipline: publish future tested changes to `reborn` only after incrementing the version consistently in all 16 TOCs and in the version strings. Keep development work on `feature/reborn-5.4.8`, and keep 3.3.5a on `main`.

## Raid layout

In the Raid settings, set scales for panels 1–5 and 6–11 independently. Existing profiles inherit their former scale for both blocks. Group toggles hide the corresponding actual headers and edit-mode previews; Only 1–5 is a shortcut for group or role mode (class filters stay independent). In class sort mode, choose enabled classes instead. Alignment and gap controls use enabled panels and support mixed scales. Run `texlua tests/test_raid_layout.lua` for mock regression checks.

## Appearance

The own-class icon defaults to off. Earlier Reborn profiles receive this default once when activated; turn the Player tab class-icon checkbox back on if desired. The target/focus icons remain independent. Unit frames use dedicated high-resolution, rounded, single-stroke BLP contours, retaining color, transparency and debuff highlighting.

## Testing

From the repository root, run `texlua tests/test_startup.lua all`, `texlua tests/test_startup.lua mixed`, `texlua tests/test_startup.lua none` and `texlua tests/test_profiles.lua`. Run `python3 tests/test_option_modules.py` to check addon IDs and simulate player-buff panel visibility. Run `texlua tests/test_compact_layout.lua` and `python3 tests/test_compact_xml.py` for the compact frame geometry and transparent counters. Run `texlua tests/test_absorb.lua` to test both absorb modes and missing APIs. Run `texlua tests/test_heal_prediction.lua`, `texlua tests/test_hot_prediction.lua` and `texlua tests/test_minimap.lua` for incoming-heal overlays and launcher callbacks. Run `texlua tests/test_targettarget_auras.lua` to exercise all aura visibility combinations and re-enabling on target-family frames. Run `texlua tests/test_raidhelper_startup.lua fresh` and repeat with `saved`, `malformed`, `late` and `login-only` for RaidHelper initialization. These use mocked WoW API calls; they do not replace in-client tests. Check login, target swapping, focus, group/raid, combat, scale, profiles across fresh characters, and aura filtering in Reborn when testing further updates. All 2.0.0 changes from alpha17 are release metadata/documentation only.

## Credits and license

Original X-Perl UnitFrames by Zek (Nymbia) and community maintainers. Sirus adaptation lineage associated with Sesqiwake; Compact edition maintained by Ulcore@. Distributed under GNU GPL v3; see XPerlCompact/LICENSE.txt. Original notices retained.

### Alpha06
Custom Sirus now contains aura filtering, native MoP absorb / heal-absorb controls and the existing heal prediction switch. Named profiles and login auto-apply are in the sidebar; active profile is green. Absorb displays start disabled and use the native UnitGetTotalAbsorbs / UnitGetTotalHealAbsorbs getters when available. Separate rows and overlays support player, target, focus and optionally party and raid members.

### Alpha07
Reapply absolute native health/portrait heights instead of inferring from rendered sizes. Retain the original rounded BLP on primary frames. The minimap icon follows the actual map dimensions and preserves the saved angle and relative radius.

### Alpha08
Target and focus class icons use softly trimmed corner geometry; the combat swords have a separate name-bar slot and no longer overlap the class icon.

### Alpha09
Independent counter hit buttons, side-aligned absorb values, visible incoming-heal segments and robust launcher callbacks. Heal prediction uses the native client API or a compatible already-loaded LibHealComm-4.0, at that stage without estimating spell amounts.

### Alpha10
Heal prediction uses a separate saved setting like 3.3.5a. Native incoming totals, the native player-caster query and optional compatible HealComm 4/3 take precedence. If those omit a confirmed single-target player cast, a live direct-heal spell tooltip or recent observed noncritical heal supplies a local estimate; heals by others without a data source cannot be predicted. Use `/xpreborn heal` during a cast to inspect data sources or `/xpreborn healtest` out of combat on an injured unit to display an explicitly diagnostic segment. Configuration loads in a dedicated delayed update after entering the world or clicking the launcher, and opens in a separate update; hidden checkbox label layout is deferred.

### Alpha11
When the native incoming-heals API and compatible HealComm return no amount, active own HoTs also contribute to the next-five-second local estimate. Renew and other supported pure periodic heals use localized spell descriptions if readable, then observed noncritical combat-log ticks and their timing. Known tick intervals are approximate before observation; custom auras can be recognized from matching observed ticks. Actual aura lifetime and removal cap the prediction; native/HealComm results remain authoritative and are never added to the local estimate. `/xpreborn heal` now prints active local HoT names, estimated tick counts, amounts and source.

### Alpha12 diagnostic overlay

Healing is rendered on a dedicated non-interactive layer anchored to the actual health bar. Use `/xpreborn heal on` to enable prediction in the current profile without opening its settings. `/xpreborn healtest` displays only an artificial blue segment, for 10 seconds while injured and out of combat; it does not change HP or report artificial healing as incoming data. `/xpreborn heal` prints the real estimate, rendering state, visible aura tuples and latest player cast/heal events. These diagnostics distinguish a rendering problem from missing client healing data.

### Alpha13: ranked Sirus healing

Reborn's rankful aura/cast diagnostics confirmed Renew 25221 (rank 11, 15 seconds) and direct healing ID 25233. Exact-rank spell descriptions and, if needed, the active aura tooltip provide estimates. A known HoT with no readable tooltip needs only one measured noncritical tick before the estimate can appear; a repeated application may use the recent observed sample. Different spell ranks retain separate caches. For direct casts, the explicit START spell ID supersedes any name-based lookup; the SENT recipient and line ID bind the estimate. Native incoming-heal totals and compatible HealComm still take precedence. Local estimates are not guarantees of actual future healing and do not predict unknown remote casters. Use `/xpreborn heal` to inspect the real source after any preview expires.

### Alpha14: direct-heal amount correction

The Reborn tester's Flash Heal 25233 cast was correctly identified, but the tooltip parser returned 1 instead of the observed 1354 HP. Direct-heal descriptions must now contain an actual healing clause and an explicit amount rather than a rank/name/cast-time header. A recent noncritical measured heal from the same exact spell rank to the same recipient takes priority over a possibly inaccurate tooltip; as before, native/HealComm results take precedence. The measured fallback expires and is cleared on character spell/stat configuration events. If no readable tooltip or relevant measured heal exists, the first cast may have no estimate before it lands; the next matching cast can use the observed amount. The direct cast diagnostic prints both the estimate and the parsed tooltip. Alpha13 HoT prediction is unchanged.

### Alpha15: damage absorb placement

In the HP overlay mode, the damage shield now begins at the current health boundary, using the shield amount divided by max HP for its proportional width. If health plus shield exceeds max HP, the excess is drawn back inside the existing health bar so a shield is still visible at full HP. The displayed width is capped at one bar, and inverse-health mode mirrors these coordinates. Independent absorb rows, heal-absorb display, existing colors/textures and incoming healing estimates are unchanged. Tests cover 801/4305 HP, health changes in combat, overflow, full health, inverse bars and scale changes.

### Alpha16

Profile management is consolidated into a single sidebar including the individual-settings toggle and reset. Character rows now copy both settings and frame positions; incomplete legacy rows are explicitly labeled. Direct incoming heals ignore unresolved spell-effect placeholders such as `$s1`, preserve short-lived same-rank observations across SPELLS_CHANGED, and prevent a smaller partial native/library total or a delayed STOP from an earlier cast masking a confirmed active heal. Direct local estimates need a real tooltip or a recent observed heal to the same recipient. Existing periodic-only behavior is retained. The `/xpreborn heal` report records the last actual cast's visual state and stop event even after the cast ends.

### Alpha17

Replaces fuzzy legacy unit-frame edges with original 512×64 alpha-only rounded BLP2 atlases. Standard and small raid/pet styles retain their established frame dimensions and use a single narrow stroke. Debuff and combat coloring still use the configured colors; no changes to profile or healing logic.
