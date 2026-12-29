-- X-Perl UnitFrames
-- Author: Zek <Boodhoof-EU>
-- License: GNU GPL v3, 29 June 2007 (see LICENSE.txt)

XPerl_ProductName		= "|cFFD00000XPerl Compact|r Reborn"
XPerl_ShortProductName	= "|cFFD00000XPerl Compact|r"
XPerl_Author			= "|cFFFF8080Ulcore@|r (Zek)"
XPerl_Description		= XPerl_ProductName.." by "..XPerl_Author
XPerl_VersionNumber 	= "3.7.5"
XPerl_Version			= XPerl_Description.." - 2.0.0-alpha09"
XPerl_LongDescription	= "UnitFrame replacement for new look Player, Pet, Party, Target, Target's Target, Focus, Raid"
XPerl_ModMenuIcon		= "Interface\\Icons\\INV_Misc_Gem_Pearl_02"

XPERL_COMMS_PREFIX		= "X-Perl"
XPERL_MINIMAP_HELP1		= "|c00FFFFFFLeft click|r for Options (and to |c0000FF00unlock frames|r)"
XPERL_MINIMAP_HELP2		= "|c00FFFFFFRight click|r to drag this icon"
XPERL_MINIMAP_HELP3		= "\rReal Raid Members: |c00FFFF80%d|r\rReal Party Members: |c00FFFF80%d|r"
XPERL_MINIMAP_HELP4		= "\rYou are leader of the real party/raid"
XPERL_MINIMAP_HELP5		= "|c00FFFFFFAlt|r for X-Perl memory usage"
XPERL_MINIMAP_HELP6		= "|c00FFFFFF+Shift|r for X-Perl memory usage since startup"

XPERL_MINIMENU_OPTIONS	= "Options"
XPERL_MINIMENU_ASSIST	= "Show Assists Frame"
XPERL_MINIMENU_CASTMON	= "Show Casting Monitor"
XPERL_MINIMENU_RAIDAD	= "Show Raid Admin"
XPERL_MINIMENU_ITEMCHK	= "Show Item Checker"
XPERL_MINIMENU_RAIDBUFF = "Raid Buffs"
XPERL_MINIMENU_ROSTERTEXT="Roster Text"
XPERL_MINIMENU_RAIDSORT = "Raid Sort"
XPERL_MINIMENU_RAIDSORT_GROUP = "Sort by Group"
XPERL_MINIMENU_RAIDSORT_CLASS = "Sort by Class"

XPERL_TYPE_NOT_SPECIFIED = "Not specified"
XPERL_TYPE_PET		= PET			-- "Pet"
XPERL_TYPE_BOSS 	= "Boss"
XPERL_TYPE_RAREPLUS = "Rare+"
XPERL_TYPE_ELITE	= "Elite"
XPERL_TYPE_RARE 	= "Rare"

-- Zones
XPERL_LOC_ZONE_SERPENTSHRINE_CAVERN	= "Serpentshrine Cavern"
XPERL_LOC_ZONE_BLACK_TEMPLE			= "Black Temple"
XPERL_LOC_ZONE_HYJAL_SUMMIT			= "Hyjal Summit"
XPERL_LOC_ZONE_KARAZHAN				= "Karazhan"
XPERL_LOC_ZONE_SUNWELL_PLATEAU		= "Sunwell Plateau"
XPERL_LOC_ZONE_NAXXRAMAS			= "Naxxramas"
XPERL_LOC_ZONE_OBSIDIAN_SANCTUM		= "The Obsidian Sanctum"
XPERL_LOC_ZONE_EYE_OF_ETERNITY		= "The Eye of Eternity"
XPERL_LOC_ZONE_ULDUAR				= "Ulduar"
XPERL_LOC_ZONE_TRIAL_OF_THE_CRUSADER= "Trial of the Crusader"
XPERL_LOC_ZONE_ICECROWN_CITADEL		= "Icecrown Citadel"
XPERL_LOC_ZONE_RUBY_SANCTUM			= "The Ruby Sanctum"
--Any zones 4.x and higher can all be localized from EJ, in 5.0, even these above zones are in EJ which means the rest can go bye bye too

-- Status
XPERL_LOC_DEAD		= DEAD			-- "Dead"
XPERL_LOC_GHOST 	= "Ghost"
XPERL_LOC_FEIGNDEATH	= "Feign Death"
XPERL_LOC_OFFLINE	= PLAYER_OFFLINE	-- "Offline"
XPERL_LOC_RESURRECTED	= "Resurrected"
XPERL_LOC_SS_AVAILABLE	= "SS Available"
XPERL_LOC_UPDATING	= "Updating"
XPERL_LOC_ACCEPTEDRES	= "Accepted"		-- Res accepted
XPERL_RAID_GROUP	= "Group %d"
XPERL_RAID_GROUPSHORT	= "G%d"

XPERL_LOC_NONEWATCHED	= "none watched"

XPERL_LOC_STATUSTIP = "Status Highlights: " 	-- Tooltip explanation of status highlight on unit
XPERL_LOC_STATUSTIPLIST = {
	HOT = "Heal over Time",
	AGGRO = "Aggro",
	MISSING = "Missing your class' buff",
	HEAL = "Being healed",
	SHIELD = "Shielded"
}

XPERL_OK		= "OK"
XPERL_CANCEL		= "Cancel"

XPERL_LOC_LARGENUMDIV	= 1000
XPERL_LOC_LARGENUMTAG	= "K"
XPERL_LOC_HUGENUMDIV	= 1000000
XPERL_LOC_HUGENUMTAG	= "M"

BINDING_HEADER_XPERL = XPerl_ProductName
BINDING_NAME_TOGGLERAID = "Toggle Raid Windows"
BINDING_NAME_TOGGLERAIDSORT = "Toggle Raid Sort by Class/Group"
BINDING_NAME_TOGGLERAIDPETS = "Toggle Raid Pets"
BINDING_NAME_TOGGLEOPTIONS = "Toggle Options Window"
BINDING_NAME_TOGGLEBUFFTYPE = "Toggle Buffs/Debuffs/none"
BINDING_NAME_TOGGLEBUFFCASTABLE = "Toggle Castable/Curable"
BINDING_NAME_TEAMSPEAKMONITOR = "Teamspeak Monitor"
BINDING_NAME_TOGGLERANGEFINDER = "Toggle Range Finder"

XPERL_KEY_NOTICE_RAID_BUFFANY = "All buffs/debuffs shown"
XPERL_KEY_NOTICE_RAID_BUFFCURECAST = "Only castable/curable buffs or debuffs shown"
XPERL_KEY_NOTICE_RAID_BUFFS = "Raid Buffs shown"
XPERL_KEY_NOTICE_RAID_DEBUFFS = "Raid Debuffs shown"
XPERL_KEY_NOTICE_RAID_NOBUFFS = "No raid buffs shown"

XPERL_DRAGHINT1		= "|c00FFFFFFClick|r to scale window"
XPERL_DRAGHINT2		= "|c00FFFFFFShift+Click|r to resize window"

-- Usage
XPerlUsageNameList	= {XPerlCompact = "Core", XPerlCompact_Player = "Player", XPerlCompact_PlayerPet = "Pet", XPerlCompact_Target = "Target", XPerlCompact_TargetTarget = "Target's Target", XPerlCompact_Party = "Party", XPerlCompact_PartyPet = "Party Pets", XPerlCompact_RaidFrames = "Raid Frames", XPerlCompact_RaidHelper = "Raid Helper", XPerlCompact_RaidAdmin = "Raid Admin", XPerl_TeamSpeak = "TS Monitor", XPerlCompact_RaidMonitor = "Raid Monitor", XPerlCompact_RaidPets = "Raid Pets", XPerlCompact_ArcaneBar = "Arcane Bar", XPerlCompact_PlayerBuffs = "Player Buffs", XPerl_GrimReaper = "Grim Reaper"}
XPERL_USAGE_MEMMAX	= "UI Mem Max: %d"
XPERL_USAGE_MODULES = "Modules: "
XPERL_USAGE_NEWVERSION	= "*Newer version"
XPERL_USAGE_AVAILABLE	= "%s |c00FFFFFF%s|r is available for download"

XPERL_CMD_MENU		= "menu"
XPERL_CMD_OPTIONS	= "options"
XPERL_CMD_LOCK		= "lock"
XPERL_CMD_UNLOCK	= "unlock"
XPERL_CMD_CONFIG	= "config"
XPERL_CMD_LIST		= "list"
XPERL_CMD_DELETE	= "delete"
XPERL_CMD_HELP		= "|c00FFFF80Usage: |c00FFFFFF/xperl menu | lock | unlock | config list | config delete <realm> <name>"
XPERL_CANNOT_DELETE_CURRENT = "Cannot delete you current config"
XPERL_CONFIG_DELETED		= "Deleted config for %s/%s"
XPERL_CANNOT_FIND_DELETE_TARGET = "Cannot find config to delete (%s/%s)"
XPERL_CANNOT_DELETE_BADARGS = "Please give realm name and player name"
XPERL_CONFIG_LIST		= "Config List:"
XPERL_CONFIG_CURRENT		= " (Current)"

XPERL_RAID_TOOLTIP_WITHBUFF	= "With buff: (%s)"
XPERL_RAID_TOOLTIP_WITHOUTBUFF	= "Without buff: (%s)"
XPERL_RAID_TOOLTIP_BUFFEXPIRING	= "%s's %s expires in %s"	-- Name, buff name, time to expire


-- Status highlight spells
XPERL_HIGHLIGHT_SPELLS = {
	hotSpells  = {
		[XPerl_RebornSpellKey(774)] = 12,			-- Rejuvenation (old id 26982)
		[XPerl_RebornSpellKey(8936)] = 6,			-- Regrowth (old id 26980)
		[XPerl_RebornSpellKey(139)] = 12,			-- Renew (old id 25222)
	    [XPerl_RebornSpellKey(48438)] = 7,			-- Wild Growth 
		[XPerl_RebornSpellKey(33763)] = 8,			-- Lifebloom
		[XPerl_RebornSpellKey(28880)] = 15,			-- Gift of the Naaru (Racial)
		[XPerl_RebornSpellKey(61295)] = 15,			-- Riptide
		[XPerl_RebornSpellKey(115151)] = 18,		-- Renewing Mist
		[XPerl_RebornSpellKey(115175)] = 8,			-- Soothing Mist
		[XPerl_RebornSpellKey(124682)] = 6,			-- Enveloping Mist
		[XPerl_RebornSpellKey(124682)] = 30,		-- Eternal Flame
	},
	pomSpells = {
		[XPerl_RebornSpellKey(33076)] = 30			-- Prayer of Mending
	},
	shieldSpells = {
		[XPerl_RebornSpellKey(17)] = 30,			-- Power Word: Shield
		[XPerl_RebornSpellKey(76669)] = 6,			-- Illuminated Healing
		[XPerl_RebornSpellKey(974)] = 600			-- Earth Shield	(old id 32594)
	},
}


-- Default spells for range checking in the healer visual out-of-range cues.
XPerl_DefaultRangeSpells = {
	DRUID	= {spell = GetSpellInfo(5185)},				-- Healing Touch
	PALADIN = {spell = GetSpellInfo(635)},				-- Holy Light
	PRIEST	= {spell = GetSpellInfo(2061)},				-- Flash Heal
	SHAMAN	= {spell = GetSpellInfo(331)},				-- Healing Wave
	MAGE	= {spell = GetSpellInfo(475)},				-- Remove Lesser Curse
	WARLOCK	= {spell = GetSpellInfo(5697)},				-- Underwater Breathing
	ANY		= {item = GetItemInfo(21991)}				-- Heavy Netherweave Bandage
}

-- Don't highlight these magical debuffs
XPerl_ArcaneExclusions = {
	[XPerl_RebornSpellKey(63559)] = true,						-- Bind Life
	[XPerl_RebornSpellKey(30451)] = true,						-- Arcane Blast (again) (old 42897)
	[XPerl_RebornSpellKey(30108)] = true,						-- Unstable Affliction (old 30405)
	[XPerl_RebornSpellKey(15822)] = true,						-- Dreamless Sleep
	[XPerl_RebornSpellKey(24360)] = true,						-- Greater Dreamless Sleep
	[XPerl_RebornSpellKey(28504)] = true,						-- Major Dreamless Sleep
	[XPerl_RebornSpellKey(31257)] = true,						-- Chilled
	[XPerl_RebornSpellKey(710)] = true,							-- Banish
	[XPerl_RebornSpellKey(44836)] = true,						-- Also Banish !?
	[XPerl_RebornSpellKey(24306)] = true,						-- Delusions of Jin'do
	[XPerl_RebornSpellKey(46543)] = {ROGUE = true, WARRIOR = true},	-- Ignite Mana
	[XPerl_RebornSpellKey(16567)] = {ROGUE = true, WARRIOR = true},	-- Tainted Mind
	[XPerl_RebornSpellKey(39052)] = {ROGUE = true},				-- Sonic Burst
	[XPerl_RebornSpellKey(41190)] = {ROGUE = true, WARRIOR = true}, -- Mind-numbing Poison
	[XPerl_RebornSpellKey(25195)] = {ROGUE = true},				-- Curse of Tongues
	[XPerl_RebornSpellKey(30129)] = true,						-- Charred Earth - Nightbane debuff, can't be cleansed, but shows as magic
	[XPerl_RebornSpellKey(31651)] = {MAGE = true, WARLOCK = true, PRIEST = true},	-- Banshee Curse, Melee hit rating debuff
	[XPerl_RebornSpellKey(38913)] = {ROGUE = true},				-- Silence
	[XPerl_RebornSpellKey(31555)] = {ROGUE = true, WARRIOR = true}, -- Decayed Intellect
}
XPERL_MINIMENU_PROFILES = "Profiles"
