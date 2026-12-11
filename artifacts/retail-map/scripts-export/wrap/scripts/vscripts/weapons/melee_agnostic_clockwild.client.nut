global function MeleeClockwild_Init

global function OnWeaponActivate_melee_agnostic_clockwild
global function OnWeaponDeactivate_melee_agnostic_clockwild

const string FX_ALIAS_SWIPE_1P = "P_clockwild_tonfa_swipe"
const string FX_ALIAS_SWIPE_3P = "P_clockwild_tonfa_swipe_3P"

const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{
	["clockwild_rt01"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_clockwild_primary] = eDamageSourceId.mp_weapon_agnostic_clockwild_rt01_primary,
		[eDamageSourceId.melee_agnostic_clockwild] = eDamageSourceId.melee_agnostic_clockwild_rt01,
	},
	["clockwild_rt02"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_clockwild_primary] = eDamageSourceId.mp_weapon_agnostic_clockwild_rt02_primary,
		[eDamageSourceId.melee_agnostic_clockwild] = eDamageSourceId.melee_agnostic_clockwild_rt02,
	},
	["clockwild_rt03"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_clockwild_primary] = eDamageSourceId.mp_weapon_agnostic_clockwild_rt03_primary,
		[eDamageSourceId.melee_agnostic_clockwild] = eDamageSourceId.melee_agnostic_clockwild_rt03,
	},
}

void function MeleeClockwild_Init()
{





}








void function OnWeaponActivate_melee_agnostic_clockwild( entity weapon )
{
	weapon.e.activatedWeaponEffects = true
	weapon.PlayWeaponEffectWithAlias( FX_ALIAS_SWIPE_1P, FX_ALIAS_SWIPE_3P, "FX_blade", true )
	weapon.PlayWeaponEffectWithAlias( FX_ALIAS_SWIPE_1P, "", "FX_blade_left", true )
}

void function OnWeaponDeactivate_melee_agnostic_clockwild( entity weapon )
{
	if ( weapon.e.activatedWeaponEffects )
	{
		weapon.StopWeaponEffectWithAlias( FX_ALIAS_SWIPE_1P, FX_ALIAS_SWIPE_3P )
	}
}

