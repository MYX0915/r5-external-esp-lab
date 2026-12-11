global function MeleeRivnation_Init

global function OnWeaponActivate_melee_agnostic_rivnation
global function OnWeaponDeactivate_melee_agnostic_rivnation

const asset BAT_FX_THRUSTER_SWIPE_L_FP = $"P_bat_thruster_swipe"
const asset BAT_FX_THRUSTER_SWIPE_R_FP = $"P_bat_thruster_swipe"
const asset BAT_FX_THRUSTER_SWIPE_L_3P = $"P_bat_thruster_swipe_l_3P" 
const asset BAT_FX_THRUSTER_SWIPE_R_3P = $"P_bat_thruster_swipe_r_3P" 
const asset BAT_FX_THRUSTER_SWIPE_INIT_FP = $"P_bat_swp_thruster_init"

const asset BAT_FX_RT01_THRUSTER_SWIPE_L_FP = $"P_bat_rt01_thruster_swipe"
const asset BAT_FX_RT01_THRUSTER_SWIPE_R_FP = $"P_bat_rt01_thruster_swipe"
const asset BAT_FX_RT01_THRUSTER_SWIPE_L_3P = $"P_bat_rt01_thruster_swipe_l_3P" 
const asset BAT_FX_RT01_THRUSTER_SWIPE_R_3P = $"P_bat_rt01_thruster_swipe_r_3P" 
const asset BAT_FX_RT01_THRUSTER_SWIPE_INIT_FP = $"P_bat_rt01_swp_thruster_init"

const asset BAT_FX_RT02_THRUSTER_SWIPE_L_FP = $"P_bat_rt02_thruster_swipe"
const asset BAT_FX_RT02_THRUSTER_SWIPE_R_FP = $"P_bat_rt02_thruster_swipe"
const asset BAT_FX_RT02_THRUSTER_SWIPE_L_3P = $"P_bat_rt02_thruster_swipe_l_3P" 
const asset BAT_FX_RT02_THRUSTER_SWIPE_R_3P = $"P_bat_rt02_thruster_swipe_r_3P" 
const asset BAT_FX_RT02_THRUSTER_SWIPE_INIT_FP = $"P_bat_rt02_swp_thruster_init"

const asset BAT_FX_RT03_THRUSTER_SWIPE_L_FP = $"P_bat_rt03_thruster_swipe"
const asset BAT_FX_RT03_THRUSTER_SWIPE_R_FP = $"P_bat_rt03_thruster_swipe"
const asset BAT_FX_RT03_THRUSTER_SWIPE_L_3P = $"P_bat_rt03_thruster_swipe_l_3P" 
const asset BAT_FX_RT03_THRUSTER_SWIPE_R_3P = $"P_bat_rt03_thruster_swipe_r_3P" 
const asset BAT_FX_RT03_THRUSTER_SWIPE_INIT_FP = $"P_bat_rt03_swp_thruster_init"


const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{
	["rivnation_rt01"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_rivnation_primary] = eDamageSourceId.mp_weapon_agnostic_rivnation_rt01_primary,
		[eDamageSourceId.melee_agnostic_rivnation] = eDamageSourceId.melee_agnostic_rivnation_rt01,
	},
	["rivnation_rt02"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_rivnation_primary] = eDamageSourceId.mp_weapon_agnostic_rivnation_rt02_primary,
		[eDamageSourceId.melee_agnostic_rivnation] = eDamageSourceId.melee_agnostic_rivnation_rt02,
	},
	["rivnation_rt03"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_rivnation_primary] = eDamageSourceId.mp_weapon_agnostic_rivnation_rt03_primary,
		[eDamageSourceId.melee_agnostic_rivnation] = eDamageSourceId.melee_agnostic_rivnation_rt03,
	},
}

void function MeleeRivnation_Init()
{





	PrecacheParticleSystem( BAT_FX_THRUSTER_SWIPE_L_FP )
	PrecacheParticleSystem( BAT_FX_THRUSTER_SWIPE_R_FP )
	PrecacheParticleSystem( BAT_FX_THRUSTER_SWIPE_L_3P )
	PrecacheParticleSystem( BAT_FX_THRUSTER_SWIPE_R_3P )
	PrecacheParticleSystem( BAT_FX_THRUSTER_SWIPE_INIT_FP )
	
	PrecacheParticleSystem( BAT_FX_RT01_THRUSTER_SWIPE_L_FP )
	PrecacheParticleSystem( BAT_FX_RT01_THRUSTER_SWIPE_R_FP )
	PrecacheParticleSystem( BAT_FX_RT01_THRUSTER_SWIPE_L_3P )
	PrecacheParticleSystem( BAT_FX_RT01_THRUSTER_SWIPE_R_3P )
	PrecacheParticleSystem( BAT_FX_RT01_THRUSTER_SWIPE_INIT_FP )
	
	PrecacheParticleSystem( BAT_FX_RT02_THRUSTER_SWIPE_L_FP )
	PrecacheParticleSystem( BAT_FX_RT02_THRUSTER_SWIPE_R_FP )
	PrecacheParticleSystem( BAT_FX_RT02_THRUSTER_SWIPE_L_3P )
	PrecacheParticleSystem( BAT_FX_RT02_THRUSTER_SWIPE_R_3P )
	PrecacheParticleSystem( BAT_FX_RT02_THRUSTER_SWIPE_INIT_FP )
	
	PrecacheParticleSystem( BAT_FX_RT03_THRUSTER_SWIPE_L_FP )
	PrecacheParticleSystem( BAT_FX_RT03_THRUSTER_SWIPE_R_FP )
	PrecacheParticleSystem( BAT_FX_RT03_THRUSTER_SWIPE_L_3P )
	PrecacheParticleSystem( BAT_FX_RT03_THRUSTER_SWIPE_R_3P )
	PrecacheParticleSystem( BAT_FX_RT03_THRUSTER_SWIPE_INIT_FP )
	

}









void function OnWeaponActivate_melee_agnostic_rivnation( entity weapon )
{

entity player = weapon.GetWeaponOwner()
string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

if ( meleeSkinName == "rivnation" )
{
weapon.PlayWeaponEffect( BAT_FX_THRUSTER_SWIPE_L_FP, BAT_FX_THRUSTER_SWIPE_L_3P, "fx_top_jet_l", true )
weapon.PlayWeaponEffect( BAT_FX_THRUSTER_SWIPE_R_FP, BAT_FX_THRUSTER_SWIPE_R_3P, "fx_top_jet_r", true )

}
else if ( meleeSkinName == "rivnation_rt01" )
{
weapon.PlayWeaponEffect( BAT_FX_RT01_THRUSTER_SWIPE_L_FP, BAT_FX_RT01_THRUSTER_SWIPE_L_3P, "fx_top_jet_l", true )
weapon.PlayWeaponEffect( BAT_FX_RT01_THRUSTER_SWIPE_R_FP, BAT_FX_RT01_THRUSTER_SWIPE_R_3P, "fx_top_jet_r", true )
}
else if ( meleeSkinName == "rivnation_rt02" )
{
weapon.PlayWeaponEffect( BAT_FX_RT02_THRUSTER_SWIPE_L_FP, BAT_FX_RT02_THRUSTER_SWIPE_L_3P, "fx_top_jet_l", true )
weapon.PlayWeaponEffect( BAT_FX_RT02_THRUSTER_SWIPE_R_FP, BAT_FX_RT02_THRUSTER_SWIPE_R_3P, "fx_top_jet_r", true )
}
else if ( meleeSkinName == "rivnation_rt03" )
{
weapon.PlayWeaponEffect( BAT_FX_RT03_THRUSTER_SWIPE_L_FP, BAT_FX_RT03_THRUSTER_SWIPE_L_3P, "fx_top_jet_l", true )
weapon.PlayWeaponEffect( BAT_FX_RT03_THRUSTER_SWIPE_R_FP, BAT_FX_RT03_THRUSTER_SWIPE_R_3P, "fx_top_jet_r", true )
}
}



void function OnWeaponDeactivate_melee_agnostic_rivnation( entity weapon )
{

	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "rivnation" )
	{
		weapon.StopWeaponEffect( BAT_FX_THRUSTER_SWIPE_L_FP, BAT_FX_THRUSTER_SWIPE_L_3P )
		weapon.StopWeaponEffect( BAT_FX_THRUSTER_SWIPE_R_FP, BAT_FX_THRUSTER_SWIPE_R_3P )
	}
	else if ( meleeSkinName == "rivnation_rt01" )
	{
		weapon.StopWeaponEffect( BAT_FX_RT01_THRUSTER_SWIPE_L_FP, BAT_FX_RT01_THRUSTER_SWIPE_L_3P )
		weapon.StopWeaponEffect( BAT_FX_RT01_THRUSTER_SWIPE_R_FP, BAT_FX_RT01_THRUSTER_SWIPE_R_3P )
	}

	else if ( meleeSkinName == "rivnation_rt02" )
	{
		weapon.StopWeaponEffect( BAT_FX_RT02_THRUSTER_SWIPE_L_FP, BAT_FX_RT02_THRUSTER_SWIPE_L_3P )
		weapon.StopWeaponEffect( BAT_FX_RT02_THRUSTER_SWIPE_R_FP, BAT_FX_RT02_THRUSTER_SWIPE_R_3P )
	}

	else if ( meleeSkinName == "rivnation_rt03" )
	{
		weapon.StopWeaponEffect( BAT_FX_RT03_THRUSTER_SWIPE_L_FP, BAT_FX_RT03_THRUSTER_SWIPE_L_3P )
		weapon.StopWeaponEffect( BAT_FX_RT03_THRUSTER_SWIPE_R_FP, BAT_FX_RT03_THRUSTER_SWIPE_R_3P )
	}
}