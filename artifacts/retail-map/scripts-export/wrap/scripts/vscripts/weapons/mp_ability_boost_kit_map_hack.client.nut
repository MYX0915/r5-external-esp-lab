global function MpAbilityBoostKitMapHack_Init

global function MapHack_GetCooldownTotal








global function ServerToClient_MapHack_ScanEnemies



const string PVAR_MAP_HACK_COOLDOWN_SEC = "boost_kit_map_hack_cooldown_sec"

const string MAP_HACK_RADIUS = "map_hack_radius"
const string MAP_HACK_DURATION_SEC = "map_hack_duration_sec"


const string SIG_MAP_HACK_STOP = "MapHack_Stop"
const string SIG_MAP_HACK_STOP_CLEAR = "MapHack_StopClearAttempt"


global const string BOOST_KIT_MAP_HACK_NAME = "mp_ability_boost_kit_map_hack"


const float MAP_HACK_COOLDOWN_SEC = 10.0
const float MAP_HACK_STEP = 0.5
const float MAP_HACK_FULLMAP_CLEANUP_WAIT_MODIFIER = 0.9


global const string SFX_MAP_HACK_ACTIVE_1P = "pilot_pulseblade_sonar_pulse_1p"
const string SFX_MAP_HACK_ACTIVE_3P = "pilot_pulseblade_sonar_pulse_3p"

void function MpAbilityBoostKitMapHack_Init()
{
	Remote_RegisterClientFunction( "ServerToClient_MapHack_ScanEnemies", "entity", "entity", "vector", -MAX_MAP_BOUNDS, MAX_MAP_BOUNDS, 32, "float", -1.0, 50000.0, 15, "float", -1.0, 60.0, 6 )
	AddCallback_OnPassiveChanged( ePassives.PAS_MAP_HACK, MapHack_OnPassiveChanged )





		RegisterSignal( SIG_MAP_HACK_STOP_CLEAR )

}

float function MapHack_GetCooldownTotal()
{
	return GetCurrentPlaylistVarFloat( PVAR_MAP_HACK_COOLDOWN_SEC, MAP_HACK_COOLDOWN_SEC )
}

void function MapHack_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{





	}

	if ( nowHas )
	{






	}
}




















bool function MapHack_TryActivate( entity player )
{

		{
			if ( !PlayerHasPassive( player, ePassives.PAS_MAP_HACK ) )
				return false

			if ( !BoostKit_TryActivate( player, MapHack_GetCooldownTotal() ) )
				return false





			return true
		}





}






















void function ServerToClient_MapHack_ScanEnemies( entity scanner, entity ally, vector origin, float radius, float duration )
{
	if ( ally != GetLocalViewPlayer() )
		return

	
	ally.Signal( SIG_MAP_HACK_STOP_CLEAR )
	BeaconScanEnemy_ClearEnemiesOnMinimap( ally )

	float curTime         = Time()
	float endTime         = curTime + duration
	float timeToStartFade = curTime + (duration / 2)
	float timeToEndFade   = endTime

	BeaconScanEnemy_SateliteScanEnemies( scanner, origin, radius, timeToStartFade, timeToEndFade )
	ServerCallback_SonarPulseFromPosition( origin, radius, 1, 0.0, 5.0, false )
	FullMap_PlayCryptoPulseSequence( origin, true, duration - 1, radius )

	thread MapHack_ClearEnemiesOnFullMap_Thread( ally )
}



void function MapHack_ClearEnemiesOnFullMap_Thread( entity player )
{
	player.EndSignal( SIG_MAP_HACK_STOP_CLEAR )

	float modifiedWaitTime = MapHack_GetCooldownTotal() * MAP_HACK_FULLMAP_CLEANUP_WAIT_MODIFIER
	wait modifiedWaitTime

	if ( !IsValid( player ) )
		return

	BeaconScanEnemy_ClearEnemiesOnMinimap( player )
}

