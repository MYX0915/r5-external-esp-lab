
global function MpAbilityBoostKitThreatSmoke_Init

global function ThreatSmoke_GetCooldownTotal


const string PVAR_THREAT_SMOKE_COOLDOWN_SEC = "boost_kit_threat_smoke_cooldown_sec"

const string THREAT_SMOKE_DURATION_SEC = "threat_smoke_duration_sec"
const string THREAT_SMOKE_USE_STINKY_CLOUD = "threat_smoke_stinky"


global const string BOOST_KIT_THREAT_SMOKE_NAME = BOOST_KIT_NAME + "_threat_smoke"


const float THREAT_SMOKE_COOLDOWN_SEC = 30.0
const float THREAT_SMOKE_DISPERSAL_SEC = 3.0


const asset VFX_THREAT_SMOKE = $"P_smokescreen_FD"


const string SFX_THREAT_SMOKE_DEPLOY_1P = "bangalore_smoke_screen_3p"
const string SFX_THREAT_SMOKE_DEPLOY_3P = "bangalore_smoke_screen_3p"
const string SFX_THREAT_SMOKE_STOP_1P = "bangalore_smoke_screen_stop_3p"
const string SFX_THREAT_SMOKE_STOP_3P = "bangalore_smoke_screen_stop_3p"

void function MpAbilityBoostKitThreatSmoke_Init()
{
	PrecacheParticleSystem( VFX_THREAT_SMOKE )




}

float function ThreatSmoke_GetCooldownTotal()
{
	return GetCurrentPlaylistVarFloat( PVAR_THREAT_SMOKE_COOLDOWN_SEC, THREAT_SMOKE_COOLDOWN_SEC )
}

float function ThreatSmoke_GetDurationSec()
{
	return GetWeaponInfoFileKeyField_GlobalFloat( BOOST_KIT_THREAT_SMOKE_NAME, THREAT_SMOKE_DURATION_SEC )
}

bool function ThreatSmoke_UseStinkyCloud()
{
	return GetWeaponInfoFileKeyField_GlobalInt( BOOST_KIT_THREAT_SMOKE_NAME, THREAT_SMOKE_USE_STINKY_CLOUD ) == 1
}

void function ThreatSmoke_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{



	}

	if ( nowHas )
	{



	}
}

bool function ThreatSmoke_TryActivate( entity player )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_THREAT_SMOKE ) )
		return false

	if ( !BoostKit_TryActivate( player, ThreatSmoke_GetCooldownTotal() ) )
		return false

	return true
}



























































































































































                       