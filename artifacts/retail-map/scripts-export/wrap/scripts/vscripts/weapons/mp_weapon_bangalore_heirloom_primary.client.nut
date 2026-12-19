global function MpWeaponBangaloreHeirloomPrimary_Init

global function OnWeaponActivate_weapon_bangalore_heirloom_primary
global function OnWeaponDeactivate_weapon_bangalore_heirloom_primary


const asset GHURKA_AMB_FP = $"P_ghurka_amb_plasma_FP"
const asset GHURKA_AMB_3P = $"P_ghurka_amb_plasma_3P"
const asset GHURKA_AMB_PLASMA_FP = $"P_ghurka_plasma_mdl"
const asset GHURKA_AMB_PLASMA_3P = $"P_ghurka_plasma_mdl_3P"

const asset GHURKA_AMB_FP_RT01 = $"P_ghurka_rt01_amb_plasma_FP"
const asset GHURKA_AMB_3P_RT01 = $"P_ghurka_rt01_amb_plasma_3P"
const asset GHURKA_AMB_PLASMA_FP_RT01 = $"P_ghurka_rt01_plasma_mdl"
const asset GHURKA_AMB_PLASMA_3P_RT01 = $"P_ghurka_rt01_plasma_mdl_3P"

const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{
	["heirloom_rt01"] =
	{
		[eDamageSourceId.mp_weapon_bangalore_heirloom] = eDamageSourceId.mp_weapon_bangalore_heirloom_rt01_primary,
		[eDamageSourceId.melee_bangalore_heirloom] = eDamageSourceId.melee_bangalore_heirloom_rt01,
	},
}

void function MpWeaponBangaloreHeirloomPrimary_Init()
{
	PrecacheParticleSystem( GHURKA_AMB_FP )
	PrecacheParticleSystem( GHURKA_AMB_3P )
	PrecacheParticleSystem( GHURKA_AMB_PLASMA_FP )
	PrecacheParticleSystem( GHURKA_AMB_PLASMA_3P )

	PrecacheParticleSystem( $"P_wpn_ghurka_swipe_FP" )
	PrecacheParticleSystem( $"P_wpn_ghurka_swipe_3P" )
	PrecacheParticleSystem( $"P_wpn_ghurka_swipe_spin_3P" )
	PrecacheParticleSystem( $"P_ghurka_exe_kick_impact" )
	PrecacheParticleSystem( $"p_wpn_ghurka_blade_Tip" )

	
	PrecacheParticleSystem( GHURKA_AMB_FP_RT01 )
	PrecacheParticleSystem( GHURKA_AMB_3P_RT01 )
	PrecacheParticleSystem( GHURKA_AMB_PLASMA_FP_RT01 )
	PrecacheParticleSystem( GHURKA_AMB_PLASMA_3P_RT01 )

	PrecacheParticleSystem( $"P_wpn_ghurka_rt01_swipe_FP" )
	PrecacheParticleSystem( $"P_wpn_ghurka_rt01_swipe_3P" )
	PrecacheParticleSystem( $"P_wpn_ghurka_rt01_inspect_sharpening" )
	PrecacheParticleSystem( $"P_ghurka_rt01_airsprint" )
	PrecacheParticleSystem( $"P_wpn_ghurka_rt01_swipe_Drill_FP" )
	PrecacheParticleSystem( $"P_wpn_ghurka_rt01_swipe_spin_3P" )
	PrecacheParticleSystem( $"P_ghurka_rt01_exe_kick_impact" )
	PrecacheParticleSystem( $"p_wpn_ghurka_rt01_blade_Tip" )
	PrecacheParticleSystem( $"P_ghurka_rt01_impact" )

	PrecacheImpactEffectTable( "melee_gurkha_rt01")





}








void function OnWeaponActivate_weapon_bangalore_heirloom_primary( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "heirloom" )
	{
		weapon.PlayWeaponEffect( GHURKA_AMB_FP, GHURKA_AMB_3P, "blade_front", true )
		weapon.PlayWeaponEffect( GHURKA_AMB_PLASMA_FP, GHURKA_AMB_PLASMA_3P, "fx_main", true )
	}
	else if ( meleeSkinName == "heirloom_rt01" )
	{
		weapon.PlayWeaponEffect( GHURKA_AMB_FP_RT01, GHURKA_AMB_3P_RT01, "blade_front", true )
		weapon.PlayWeaponEffect( GHURKA_AMB_PLASMA_FP_RT01, GHURKA_AMB_PLASMA_3P_RT01, "fx_main", true )
	}
}

void function OnWeaponDeactivate_weapon_bangalore_heirloom_primary( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "heirloom" )
	{
		weapon.StopWeaponEffect( GHURKA_AMB_FP, GHURKA_AMB_3P )
		weapon.StopWeaponEffect( GHURKA_AMB_PLASMA_FP, GHURKA_AMB_PLASMA_3P )
	}
	else if ( meleeSkinName == "heirloom_rt01" )
	{
		weapon.StopWeaponEffect( GHURKA_AMB_FP_RT01, GHURKA_AMB_3P_RT01 )
		weapon.StopWeaponEffect( GHURKA_AMB_PLASMA_FP_RT01, GHURKA_AMB_PLASMA_3P_RT01 )
	}
}
