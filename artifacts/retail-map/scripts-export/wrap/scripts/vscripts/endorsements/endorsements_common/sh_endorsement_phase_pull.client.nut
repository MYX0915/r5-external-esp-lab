


global function Endorsement_PhasePull_Init
global function Endorsement_PhasePull_CheckCanUse

const string MELEE_DEFAULT = "melee_pilot_emptyhanded"

void function Endorsement_PhasePull_Init()
{
	AddCallback_OnPassiveChanged( ePassives.PAS_ENDORSEMENT_PHASE_PULL, Endorsement_PhasePull_OnPassiveChanged )




}

void function Endorsement_PhasePull_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{




	}

	if ( nowHas )
	{




	}
}

bool function Endorsement_PhasePull_DoesHaveMeleeOverride( entity player, entity weapon )
{
	if ( !IsValid( player ) && !IsValid( weapon ) )
		return false

	if ( !player.HasPassive( ePassives.PAS_ENDORSEMENT_PHASE_PULL ) )
		return false

	if ( weapon.GetWeaponClassName() != MELEE_GRAPPLE_WEAPON_NAME )
		return false

	return true
}

bool function Endorsement_PhasePull_CheckCanUse( entity player )
{
	if ( Bleedout_IsBleedingOut( player ) && player.HasPassive( ePassives.PAS_ENDORSEMENT_PHASE_PULL ) )
		return false

	return true
}