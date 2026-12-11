global function MpGenericOffhand_Init
global function OnWeaponActivate_GenericOffhand
global function OnWeaponDeactivate_GenericOffhand
global function OnWeaponAttemptOffhandSwitch_GenericOffhand
global function GenericOffhand_AddSunglasses


global function Thread_GenericOffhand_PlaySunglassesVFX



global const string GENERIC_OFFHAND_WEAPON_NAME = "mp_ability_generic_offhand"
global const int GENERIC_OFFHAND_INDEX = 7
const asset SUNGLASSES_FX_ASSET    = $"P_heatwave_glasses_puton_1p"

global const float SUNGLASSES_FX_STARTUP = 0.90
global const float SUNGLASSES_FX_DURATION = 1


global function ActivateGenericOffhand

struct
{
	int sunglassesFXHandle
} file

void function MpGenericOffhand_Init()
{
	PrecacheWeapon( GENERIC_OFFHAND_WEAPON_NAME )
	PrecacheParticleSystem( SUNGLASSES_FX_ASSET )
}

void function OnWeaponActivate_GenericOffhand( entity weapon )
{
}

void function OnWeaponDeactivate_GenericOffhand( entity weapon )
{
}

bool function OnWeaponAttemptOffhandSwitch_GenericOffhand( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return false

	return !player.IsUsingOffhandWeapon( eActiveInventorySlot.altHand )
}

void function ActivateGenericOffhand( entity player)
{
	entity weapon = player.GetOffhandWeapon( GENERIC_OFFHAND_INDEX )

	if ( !IsValid( weapon ) )
		return

	if ( weapon.GetWeaponClassName() != GENERIC_OFFHAND_WEAPON_NAME )
		return









	thread __ActivateGenericOffhand( player )
}

void function __ActivateGenericOffhand( entity player )
{
	player.EndSignal( "OnDestroy" )
	player.TrySelectOffhand( GENERIC_OFFHAND_INDEX )






}

void function GenericOffhand_AddSunglasses (entity player)
{
	entity weapon = player.GetOffhandWeapon( GENERIC_OFFHAND_INDEX )
	if ( IsValid( weapon ) )
		weapon.AddMod( "sunglasses" )
}


void function Thread_GenericOffhand_PlaySunglassesVFX (entity player)
{
		int damageFxID    = GetParticleSystemIndex( SUNGLASSES_FX_ASSET )
		entity cockpit = player.GetCockpit()
		wait(SUNGLASSES_FX_STARTUP)
		file.sunglassesFXHandle = StartParticleEffectOnEntity( cockpit, damageFxID , FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
		wait(SUNGLASSES_FX_DURATION)
		EffectStop(file.sunglassesFXHandle, false, true )
}

