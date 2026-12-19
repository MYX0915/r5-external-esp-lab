
global function MpAbilityBoostKitPhaseRewind_Init

global function OnWeaponPrimaryAttack_ability_phase_rewind
global function OnWeaponPrimaryAttackAnimEvent_ability_phase_rewind
global function OnWeaponAttemptOffhandSwitch_ability_phase_rewind

global function PhaseRewind_GetCooldownTotal
global function PhaseRewind_TryActivate


const string PVAR_PHASE_REWIND_COOLDOWN_SEC = "boost_kit_phase_rewind_cooldown_sec"

const string PHASE_REWIND_DURATION_SEC = "phase_rewind_duration_sec"
const string PHASE_REWIND_TIME_TO_REWIND = "phase_rewind_travel_sec"


global const string BOOST_KIT_PHASE_REWIND_NAME = BOOST_KIT_NAME + "_phase_rewind"
const string BOOST_KIT_PHASE_REWIND_OFFHAND_NAME = BOOST_KIT_PHASE_REWIND_NAME + "_offhand"


const float PHASE_REWIND_COOLDOWN_SEC = 30.0

void function MpAbilityBoostKitPhaseRewind_Init()
{
	PrecacheWeapon( BOOST_KIT_PHASE_REWIND_OFFHAND_NAME )




}

float function PhaseRewind_GetCooldownTotal()
{
	return GetCurrentPlaylistVarFloat( PVAR_PHASE_REWIND_COOLDOWN_SEC, PHASE_REWIND_COOLDOWN_SEC )
}

void function PhaseRewind_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{






	}

	if ( nowHas )
	{





	}
}

bool function PhaseRewind_TryActivate( entity player, entity gadget )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_PHASE_REWIND ) )
		return false

	if ( !BoostKit_IsValidOffhand( player, BOOST_KIT_PHASE_REWIND_OFFHAND_NAME ) )
		return false

	if ( HoverVehicle_IsPlayerInAnyVehicle( player ) )
		return false

	if ( !BoostKit_TryActivate( player, PhaseRewind_GetCooldownTotal() ) )
		return false

	player.ClearOffhand( eActiveInventorySlot.altHand )

	BoostKit_ActivateOffhand( player )

	return true
}

var function OnWeaponPrimaryAttack_ability_phase_rewind( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	return 1
}

var function OnWeaponPrimaryAttackAnimEvent_ability_phase_rewind( entity weapon, WeaponPrimaryAttackParams attackParams )
{













	return 1
}

bool function OnWeaponAttemptOffhandSwitch_ability_phase_rewind( entity weapon )
{
	return true
}
                       