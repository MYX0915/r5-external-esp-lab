global function Valentines_S15_Mode_Init

global function Valentines_S15_ILoveYouEasterEggEnabled
global function Valentines_S15_SpawnTicks








global function ClValentines_Init


const string VALENTINES_DISABLE_MAPS_PLAYLIST_VAR = "valentines_disable_maps"
const string VALENTINES_I_LOVE_YOU_PLAYLIST_VAR = "valentines_s16_luv_u"
const string VALENTINES_BOW_RESKIN_PLAYLIST_VAR = "valentines_bow_reskin"
const string VALENTINES_SPAWN_ALL_TICKS_PLAYLIST_VAR = "valentines_spawn_all_ticks"
const string VALENTINES_SPAWN_TICKS_PLAYLIST_VAR = "valentines_spawn_ticks"
const string VALENTINES_TICKS_PER_CLUSTER_PLAYLIST_VAR = "valentines_ticks_per_cluster"

const int VALENTINES_TICKS_PER_CLUSTER = 4
global const int VALENTINES_SPECIAL_EVENT_LOOT_TIER = 6

const string VALENTINES_BOW_WEAPON_REF = "mp_weapon_bow_cupid"






struct
{



} file

bool function Valentines_S15_ILoveYouEasterEggEnabled()
{
	return GetCurrentPlaylistVarBool( VALENTINES_I_LOVE_YOU_PLAYLIST_VAR, true )
}

bool function Valentines_S15_BowReskinEnabled()
{
	return GetCurrentPlaylistVarBool( VALENTINES_BOW_RESKIN_PLAYLIST_VAR, true )
}

bool function IsValidGameMode()
{
	return !GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_RANKED )
}

bool function IsValidMap( string map )
{
	array<string> disabledMaps = split( GetCurrentPlaylistVarString( VALENTINES_DISABLE_MAPS_PLAYLIST_VAR, "" ), "," )
	return !disabledMaps.contains( map )
}

bool function Valentines_S15_SpawnTicks()
{
	return GetCurrentPlaylistVarBool( VALENTINES_SPAWN_TICKS_PLAYLIST_VAR, true )
}

bool function DebugAllValentinesTicks()
{
	return GetCurrentPlaylistVarBool( VALENTINES_SPAWN_ALL_TICKS_PLAYLIST_VAR, false )
}

void function Valentines_S15_Mode_Init()
{
	Assert( IsValidGameMode() )











}


void function ClValentines_Init()
{
	
	SurvivalCommentary_SetStringCallback( Valentines_S15_GetString )
}


































































































































































































































string function Valentines_S15_GetString( int infoId )
{
	string retVal = ""
	switch ( infoId )
	{
		case eSurvivalCommentary_SringtoPrint.NEWKILLLEADER_OBIT:
			retVal = "#SURVIVAL_NEWKILLLEADER_OBIT_DATE_NIGHT"

			break

		case eSurvivalCommentary_SringtoPrint.YOUAREKILLLEADER:
			retVal = "#SURVIVAL_YOUAREKILLLEADER_DATE_NIGHT"

			break

		case eSurvivalCommentary_SringtoPrint.CHAMPION_OBIT:
			retVal = "#SURVIVAL_CHAMPION_OBIT_DATE_NIGHT"

			break

		case eSurvivalCommentary_SringtoPrint.YOUKILLED_CHAMPION:
			retVal = "#SURVIVAL_YOUKILLED_CHAMPION_DATE_NIGHT"

			break

		case eSurvivalCommentary_SringtoPrint.KILLLEADER_OBIT:
			retVal = "#SURVIVAL_KILLLEADER_OBIT_DATE_NIGHT"

			break

		case eSurvivalCommentary_SringtoPrint.KILLLEADER_KILLS:
			retVal = "#SURVIVAL_KILLLEADERKILLS_DATE_NIGHT"

			break

		case eSurvivalCommentary_SringtoPrint.YOUKILLED_KILLLEADER:
			retVal = "#SURVIVAL_YOUKILLED_KILLLEADER_DATE_NIGHT"

			break

		default:
			SurvivalCommentary_GetCommentaryString( infoId )
			printt( "Passed DEFAULT String" )

			break
	}
	return retVal
}

