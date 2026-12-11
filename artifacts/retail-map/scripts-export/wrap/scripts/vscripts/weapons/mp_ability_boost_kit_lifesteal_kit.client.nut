
global function MpAbilityBoostKitLifestealKit_Init

global function LifestealKit_GetCooldownTotal


const string PVAR_LIFESTEAL_KIT_COOLDOWN_SEC = "boost_kit_lifesteal_kit_cooldown_sec"

const string LIFESTEAL_KIT_HEALTH_PER_SEC = "regen_health_per_sec"
const string LIFESTEAL_KIT_SHIELD_PER_SEC = "regen_shield_per_sec"
const string LIFESTEAL_KIT_DELAY_SEC = "regen_delay_sec"


global const string BOOST_KIT_LIFESTEAL_KIT_NAME = BOOST_KIT_NAME + "_lifesteal_kit"


const float LIFESTEAL_KIT_COOLDOWN_SEC = 0.0

void function MpAbilityBoostKitLifestealKit_Init()
{
	AddCallback_OnPassiveChanged( ePassives.PAS_LIFESTEAL_KIT, LifestealKit_OnPassiveChanged )
}

float function LifestealKit_GetCooldownTotal()
{
	return GetCurrentPlaylistVarFloat( PVAR_LIFESTEAL_KIT_COOLDOWN_SEC, LIFESTEAL_KIT_COOLDOWN_SEC )
}

void function LifestealKit_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{





			HealthRegen_StopRui( player )

	}

	if ( nowHas )
	{



















			HealthRegen_StartRui( player )

	}
}

bool function LifestealKit_TryActivate( entity player )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_LIFESTEAL_KIT ) )
		return false

	if ( !BoostKit_TryActivate( player, LifestealKit_GetCooldownTotal() ) )
		return false

	return true
}
      