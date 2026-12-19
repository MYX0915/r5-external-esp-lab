global function MeleeBangaloreHeirloom_Init

global function OnWeaponActivate_melee_bangalore_heirloom
global function OnWeaponDeactivate_melee_bangalore_heirloom

const GHURKA_FX_ATTACK_SWIPE_FP = $"P_wpn_ghurka_swipe_FP"
const GHURKA_FX_ATTACK_SWIPE_3P = $"P_wpn_ghurka_swipe_3P"

const GHURKA_FX_ATTACK_SWIPE_FP_RT01 = $"P_wpn_ghurka_rt01_swipe_FP"
const GHURKA_FX_ATTACK_SWIPE_3P_RT01 = $"P_wpn_ghurka_rt01_swipe_3P"

void function MeleeBangaloreHeirloom_Init()
{
	PrecacheParticleSystem( GHURKA_FX_ATTACK_SWIPE_FP )
	PrecacheParticleSystem( GHURKA_FX_ATTACK_SWIPE_3P )
	PrecacheParticleSystem( $"P_ghurka_rt01_amb_plasma_FP" )

	PrecacheParticleSystem( GHURKA_FX_ATTACK_SWIPE_FP_RT01 )
	PrecacheParticleSystem( GHURKA_FX_ATTACK_SWIPE_3P_RT01 )
}

void function OnWeaponActivate_melee_bangalore_heirloom( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "heirloom" )
	{
		weapon.PlayWeaponEffect( GHURKA_FX_ATTACK_SWIPE_FP, GHURKA_FX_ATTACK_SWIPE_3P, "blade_front" )
	}
	else if ( meleeSkinName == "heirloom_rt01" )
	{
		weapon.PlayWeaponEffect( GHURKA_FX_ATTACK_SWIPE_FP_RT01, GHURKA_FX_ATTACK_SWIPE_3P_RT01, "blade_front" )
	}
}

void function OnWeaponDeactivate_melee_bangalore_heirloom( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "heirloom" )
	{
		weapon.StopWeaponEffect( GHURKA_FX_ATTACK_SWIPE_FP, GHURKA_FX_ATTACK_SWIPE_3P )
	}
	else if ( meleeSkinName == "heirloom_rt01" )
	{
		weapon.StopWeaponEffect( GHURKA_FX_ATTACK_SWIPE_FP_RT01, GHURKA_FX_ATTACK_SWIPE_3P_RT01 )
	}
}
