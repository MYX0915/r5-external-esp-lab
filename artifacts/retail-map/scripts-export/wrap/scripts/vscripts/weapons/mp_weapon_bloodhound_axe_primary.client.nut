global function MpWeaponBloodhoundAxePrimary_Init

global function OnWeaponActivate_weapon_bloodhound_axe_primary
global function OnWeaponDeactivate_weapon_bloodhound_axe_primary


const asset AXE_FX_GLOW_FP = $"P_wpn_bhaxe_gas_glow_FP"
const asset AXE_FX_GLOW_3P = $"P_wpn_bhaxe_gas_glow_3P"

const asset BHAXE_RT01_AMB_FP = $"P_bhaxe_rt01_gas_glow"
const asset BHAXE_RT01_AMB_3P = $"P_bhaxe_rt01_gas_glow_3P"

const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{
	["axe_rt01"] =
	{
		[eDamageSourceId.mp_weapon_bloodhound_axe_primary] = eDamageSourceId.mp_weapon_bloodhound_axe_rt01_primary,
		[eDamageSourceId.melee_bloodhound_axe] = eDamageSourceId.melee_bloodhound_axe_rt01,
	},
}

void function MpWeaponBloodhoundAxePrimary_Init()
{
	PrecacheParticleSystem( AXE_FX_GLOW_FP )
	PrecacheParticleSystem( AXE_FX_GLOW_3P )

	PrecacheParticleSystem( $"P_bhaxe_exec_idle" )
	PrecacheParticleSystem( $"P_bhaxe_exec_impact_base" )
	PrecacheParticleSystem( $"P_bhaxe_exec_impact_dir" )
	PrecacheParticleSystem( $"P_bhaxe_exec_impact_victim" )
	PrecacheParticleSystem( $"P_bhaxe_exec_swipe" )

	PrecacheParticleSystem( BHAXE_RT01_AMB_FP )
	PrecacheParticleSystem( BHAXE_RT01_AMB_3P )

	PrecacheParticleSystem( $"P_bhaxe_rt01_swipe" )
	PrecacheParticleSystem( $"P_bhaxe_rt01_swipe_3P" )
	PrecacheParticleSystem( $"P_bhaxe_rt01_exec_idle" )
	PrecacheParticleSystem( $"P_bhaxe_rt01_exec_impact_base" )
	PrecacheParticleSystem( $"P_bhaxe_rt01_exec_impact_dir" )
	PrecacheParticleSystem( $"P_bhaxe_rt01_exec_impact_victim" )
	PrecacheParticleSystem( $"P_bhaxe_rt01_exec_swipe" )

	PrecacheImpactEffectTable( "melee_bhaxe_rt01")





}








void function OnWeaponActivate_weapon_bloodhound_axe_primary( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "axe" )
	{
		weapon.PlayWeaponEffect( AXE_FX_GLOW_FP, AXE_FX_GLOW_3P, "FX_CROW_MOUTH", true )
	}
	else if ( meleeSkinName == "axe_rt01" )
	{
		weapon.PlayWeaponEffect( BHAXE_RT01_AMB_FP, BHAXE_RT01_AMB_3P, "FX_CROW_MOUTH", true )
	}
}

void function OnWeaponDeactivate_weapon_bloodhound_axe_primary( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "axe" )
	{
		weapon.StopWeaponEffect( AXE_FX_GLOW_FP, AXE_FX_GLOW_3P )
	}
	else if ( meleeSkinName == "axe_rt01" )
	{
		weapon.StopWeaponEffect( BHAXE_RT01_AMB_FP, BHAXE_RT01_AMB_3P )
	}

}
