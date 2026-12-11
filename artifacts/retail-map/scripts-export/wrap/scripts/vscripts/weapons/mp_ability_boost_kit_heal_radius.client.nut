
global function MpAbilityBoostKitHealRadius_Init

global function HealRadius_GetCooldownTotal


const string PVAR_HEAL_RADIUS_COOLDOWN_SEC = "boost_kit_heal_radius_cooldown_sec"


global const string BOOST_KIT_HEAL_RADIUS_NAME = BOOST_KIT_NAME + "_heal_radius"


const float HEAL_RADIUS_COOLDOWN_SEC = 0.0

void function MpAbilityBoostKitHealRadius_Init()
{



}

float function HealRadius_GetCooldownTotal()
{
	return GetCurrentPlaylistVarFloat( PVAR_HEAL_RADIUS_COOLDOWN_SEC, HEAL_RADIUS_COOLDOWN_SEC )
}

void function HealRadius_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{
		if ( IsValidSignal( SQUAD_HEAL_CANCELED_SIGNAL ) )
		{
			player.Signal(SQUAD_HEAL_CANCELED_SIGNAL)
		}
	}

	if ( nowHas )
	{
	}
}

bool function HealRadius_TryActivate( entity player )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_HEAL_RADIUS ) )
		return false

	if ( !BoostKit_TryActivate( player, HealRadius_GetCooldownTotal() ) )
		return false

	return true
}
      