

global function LootBinReset_MultiRound_Enabled
global function Sh_Lootbin_Reset_MultiRound_Init
global function LootBinReset_GetMinLootTierPerRound
global function ShouldTriggerLootbinReset_MultiRound







global const string TIER00_BIN_RESET_SKIN_NAME = "tier_00"
const string TIER01_BIN_RESET_SKIN_NAME = "tier_01"
const string TIER02_BIN_RESET_SKIN_NAME = "tier_02"
global const string TIER03_BIN_RESET_SKIN_NAME = "tier_03"

global const table< int, string > LOOTBINRESET_MULTI_ROUNDTOBINSKIN = {
	[0] = TIER01_BIN_RESET_SKIN_NAME,
	[1] = TIER02_BIN_RESET_SKIN_NAME,
	[2] = TIER03_BIN_RESET_SKIN_NAME,
}

const string LOOTBINRESET_DEATHSTAGECLOSETRIGGERS_DEFAULTS 	= "0 1 2 3"
const string LOOTBINRESET_MINLOOTTIERPERROUND_DEFAULTS = "0:2 1:3 2:4 3:4 4:4"

struct
{
	bool lootBinResetMultiRoundEnabled = false
	array<int> deathfieldTriggerStages
	table<int,int> minLootTierPerRound
} multiRoundTunings

bool function Sh_Lootbin_Reset_MultiRound_Init()
{
	Init_TuningVars_MultiRound()

	if ( !LootBinReset_MultiRound_Enabled() )
		return false

	LootBinReset_RegisterMultiRoundSystem()

	return true
}

void function Init_TuningVars_MultiRound()
{
	multiRoundTunings.lootBinResetMultiRoundEnabled = LootBinReset_MultiRound_Enabled()

	string lootbin_Reset_DeathStage_String = LootBinReset_DeathstageCloseTriggers_PLV()
	array< string > lootbin_Reset_DeathStage_StrArray = GetTrimmedSplitString( lootbin_Reset_DeathStage_String, " " )
	foreach( string ltStr in lootbin_Reset_DeathStage_StrArray )
	{
		multiRoundTunings.deathfieldTriggerStages.append( int( ltStr ) )
	}

	
	string minLootTierPerRoundPlayltstVar = GetCurrentPlaylistVarString( "lootbin_reset_multiround_min_loot_tier_per_round", LOOTBINRESET_MINLOOTTIERPERROUND_DEFAULTS )

	array<string> minLootTierStrings = GetTrimmedSplitString( minLootTierPerRoundPlayltstVar, " " )
	foreach( string minLootTierString in minLootTierStrings )
	{
		array<string> tokens = GetTrimmedSplitString( minLootTierString, ":" )

		int round = int(tokens[0])
		int tier = int(tokens[1])

		if ( round < 0 || tier <= 0 )
			continue

		multiRoundTunings.minLootTierPerRound[round] <- tier
	}
}

void function LootBinReset_RegisterMultiRoundSystem()
{
	LootbinResetSystem system
	system.systemType = eLootBinResetSystemType.MULTI_ROUND
	system.GetMinResetLootTier = LootBinReset_GetMinLootTierPerRound







	LootBinReset_RegisterSystem( system )
}

bool function LootBinReset_MultiRound_Enabled()
{
	return LootBinReset_PVAR_LootBinResetType() == eLootBinResetSystemType.MULTI_ROUND
}

int function LootBinReset_GetMinLootTierPerRound( int deathStage )
{
	if ( deathStage in multiRoundTunings.minLootTierPerRound )
	{
		return multiRoundTunings.minLootTierPerRound[deathStage]
	}

	return 1
}

array<int> function LootBinReset_DeathstageCloseTriggers()
{
	return multiRoundTunings.deathfieldTriggerStages
}

string function LootBinReset_DeathstageCloseTriggers_PLV()
{
	return( GetCurrentPlaylistVarString( "lootbin_reset_multiround_deathstage_triggers", 	LOOTBINRESET_DEATHSTAGECLOSETRIGGERS_DEFAULTS ) )
}

bool function ShouldTriggerLootbinReset_ForRound_MultiRound( int round )
{
	return LootBinReset_DeathstageCloseTriggers().contains( round )
}

bool function ShouldTriggerLootbinReset_MultiRound()
{
	int deathStage = SURVIVAL_GetCurrentDeathFieldStage()
	return ShouldTriggerLootbinReset_ForRound_MultiRound( deathStage )
}




































































































