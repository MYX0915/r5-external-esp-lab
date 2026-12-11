global function MeleeVeloform_Init

global function OnWeaponActivate_melee_agnostic_veloform
global function OnWeaponDeactivate_melee_agnostic_veloform

const string FX_ALIAS_SWIPE_1P = "P_veloform_swipe_1P"










const array<asset> AGNOSTIC_VELOFORM_FX_ASSETS_REFERENCES = [
	$"P_veloform_swipe_1P",
	$"P_veloform_swipe_3P",

	$"P_veloform_swipe_rt1_1P",
	$"P_veloform_swipe_rt1_3P",

	$"P_veloform_swipe_rt2_1P",
	$"P_veloform_swipe_rt2_3P",

	$"P_veloform_swipe_rt3_1P",
	$"P_veloform_swipe_rt3_3P",
]

const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{
	["veloform_rt02"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_veloform_primary] = eDamageSourceId.mp_weapon_agnostic_veloform_rt02_primary,
		[eDamageSourceId.melee_agnostic_veloform] = eDamageSourceId.melee_agnostic_veloform_rt02,
	},
	["veloform_rt03"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_veloform_primary] = eDamageSourceId.mp_weapon_agnostic_veloform_rt03_primary,
		[eDamageSourceId.melee_agnostic_veloform] = eDamageSourceId.melee_agnostic_veloform_rt03,
	},
	["veloform_rt01"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_veloform_primary] = eDamageSourceId.mp_weapon_agnostic_veloform_rt01_primary,
		[eDamageSourceId.melee_agnostic_veloform] = eDamageSourceId.melee_agnostic_veloform_rt01,
	},
}

void function MeleeVeloform_Init()
{




}








void function OnWeaponActivate_melee_agnostic_veloform( entity weapon )
{
	
	
	
	if ( weapon.GetItemFlavorGUID() != 0 )
	{
		weapon.e.activatedWeaponEffects = true

		weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_SWIPE_1P ), $"", "fx_swipe_long", true )
		weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_SWIPE_1P ), $"", "fx_swipe_short", true )
	}
}

void function OnWeaponDeactivate_melee_agnostic_veloform( entity weapon )
{
	if ( weapon.e.activatedWeaponEffects )
	{
		weapon.StopWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_SWIPE_1P ), $"" )
	}
}

