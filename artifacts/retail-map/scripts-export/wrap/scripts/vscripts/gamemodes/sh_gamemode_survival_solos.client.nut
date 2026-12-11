


global function Sh_Survival_Solos_Init



global function Survival_Solos_Announcement_SquadElimination
global function Survival_Solos_SetDeathScreenCallbacks



const string NETFUNC_SET_DEATH_SCREEN_CALLBACKS = "Survival_Solos_SetDeathScreenCallbacks"

const float TIME_ANNOUNCEMENT_SQUAD_ELIMINATED = 4.0








const string RUIVAR_DEATH_SCREEN_TITLE = "headerText"
const string RUIVAR_DEATH_SCREEN_KILLS = "killsText"

const string TEXT_SQUAD_PLACEMENT_WIN = "#SQUAD_PLACEMENT_GCARDS_TITLE"
const string TEXT_SQUAD_PLACEMENT_LOSE = "#SQUAD_HEADER_DEFEAT"
const string TEXT_SQUAD_PLACEMENT_KILLS = "#DEATH_SCREEN_SUMMARY_KILLS"
const string TEXT_DEATH_SCREEN_SUMMARY_KILLS = "#DEATH_SCREEN_SUMMARY_KILLS"
const string TEXT_DEATH_SCREEN_SUMMARY_DAMAGE = "#DEATH_SCREEN_SUMMARY_DAMAGE_DEALT"
const string TEXT_DEATH_SCREEN_SUMMARY_TIME = "#DEATH_SCREEN_SUMMARY_SURVIVAL_TIME"
const string TEXT_DEATH_SCREEN_SUMMARY_RESPAWN_TOKENS_USED = "#DEATH_SCREEN_SUMMARY_RESPAWN_TOKENS_USED"
const string TEXT_DEATH_SCREEN_SUMMARY_RESPAWN_TOKENS_REMAINING = "#DEATH_SCREEN_SUMMARY_RESPAWN_TOKENS_REMAINING"

const string SFX_SQUAD_ELIMINATED = "UI_3Strikes_EnemySquadEliminated"





global enum eSurvivalSolosStat {
	EXTRA_LIVES_USED = 5,
	EXTRA_LIVES_PRESERVED = 6,
}

struct
{
} file



void function Sh_Survival_Solos_Init()
{
	Sh_Survival_Solos_RegisterNetworking()











}



void function Sh_Survival_Solos_RegisterNetworking()
{
	Remote_RegisterClientFunction( NETFUNC_SET_DEATH_SCREEN_CALLBACKS )
}





















































































































































































void function Survival_Solos_SetDeathScreenCallbacks()
{
	DeathScreen_SetModeSpecificRuiUpdateFunc( Survival_Solos_DeathScreenUpdate )
	DeathScreen_SetDataRuiAssetForGamemode( $"ui/header_data_solo.rpak" )
	SetSummaryDataDisplayStringsCallback( Survival_Solos_PopulateSummaryDataStrings )
	AddCallback_ShouldShowDeathScreen( Survival_Solos_ShouldShowDeathScreen )
}



void function Survival_Solos_DeathScreenUpdate( var rui )
{
	SquadSummaryData squadData = GetSquadSummaryData()
	string titleString = squadData.squadPlacement == 1 ? TEXT_SQUAD_PLACEMENT_WIN : TEXT_SQUAD_PLACEMENT_LOSE
	string killsText = TEXT_SQUAD_PLACEMENT_KILLS
	RuiSetString( rui, RUIVAR_DEATH_SCREEN_TITLE, titleString )
	RuiSetString( rui, RUIVAR_DEATH_SCREEN_KILLS, killsText )
	RuiSetBool( rui, "isAwaitingRespawn", Respawn_Token_CanLocalPlayerRespawnOrIsRespawning() )
}



bool function Survival_Solos_ShouldShowDeathScreen()
{
	return true 
}



void function Survival_Solos_PopulateSummaryDataStrings( SquadSummaryPlayerData data )
{
	data.modeSpecificSummaryData[0].displayString = TEXT_DEATH_SCREEN_SUMMARY_KILLS
	data.modeSpecificSummaryData[1].displayString = ""
	data.modeSpecificSummaryData[2].displayString = ""
	data.modeSpecificSummaryData[3].displayString = TEXT_DEATH_SCREEN_SUMMARY_DAMAGE
	data.modeSpecificSummaryData[4].displayString = TEXT_DEATH_SCREEN_SUMMARY_TIME
	data.modeSpecificSummaryData[5].displayString = TEXT_DEATH_SCREEN_SUMMARY_RESPAWN_TOKENS_USED
	data.modeSpecificSummaryData[6].displayString = TEXT_DEATH_SCREEN_SUMMARY_RESPAWN_TOKENS_REMAINING
}



void function Survival_Solos_Announcement_SquadElimination()
{
	string message = ""

	AnnouncementData announcement = Announcement_Create( message )

	Announcement_SetDuration( announcement, TIME_ANNOUNCEMENT_SQUAD_ELIMINATED )
	Announcement_SetStyle( announcement, ANNOUNCEMENT_STYLE_MILESTONE_SMALL )
	Announcement_SetTitleColor( announcement, < 1,1,1 > )

	AnnouncementFromClass( GetLocalViewPlayer(), announcement )
	EmitSoundOnEntity( GetLocalViewPlayer(), SFX_SQUAD_ELIMINATED )
}


bool function GetPlaylistVar_AmmoOnKillEnabled()
{
	return GetCurrentPlaylistVarBool( "respawn_token_ammo_on_kill_enabled", false )
}

float function GetPlaylistVar_AmmoOnKillMultiplier()
{
	return GetCurrentPlaylistVarFloat( "respawn_token_ammo_on_kill_multiplier", 1.0 )
}

float function GetPlaylistVar_AmmoOnKillMultiplierSpecial()
{
	return GetCurrentPlaylistVarFloat( "respawn_token_ammo_on_kill_multiplier_special", 1.0 )
}

bool function GetPlaylistVar_ArmorOnKillEnabled()
{
	return GetCurrentPlaylistVarBool( "respawn_token_armor_on_kill_enabled", false )
}


