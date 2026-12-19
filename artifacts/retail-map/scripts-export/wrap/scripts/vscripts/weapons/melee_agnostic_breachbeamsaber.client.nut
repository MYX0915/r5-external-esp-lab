
global function MeleeBreachbeamsaber_Init

global function OnWeaponActivate_melee_agnostic_breachbeamsaber
global function OnWeaponDeactivate_melee_agnostic_breachbeamsaber


const SABER_FX_BASE_SWIPE_FP = $"P_beamsaber_swipe_1p"
const SABER_FX_BASE_SWIPE_3P = $"P_beamsaber_swipe_3p"

const SABER_FX_RC01_BASE_SWIPE_FP = $"P_beamsaber_swipe_1p_rc01"
const SABER_FX_RC01_BASE_SWIPE_3P = $"P_beamsaber_swipe_3p_rc01"

const SABER_FX_RC02_BASE_SWIPE_FP = $"P_beamsaber_swipe_1p_rc02"
const SABER_FX_RC02_BASE_SWIPE_3P = $"P_beamsaber_swipe_3p_rc02"

const SABER_FX_RC03_BASE_SWIPE_FP = $"P_beamsaber_swipe_1p_rc03"
const SABER_FX_RC03_BASE_SWIPE_3P = $"P_beamsaber_swipe_3p_rc03"

const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{

	["breachbeamsaber_rc01"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_breachbeamsaber_primary] = eDamageSourceId.mp_weapon_agnostic_breachbeamsaber_rc01_primary,
		[eDamageSourceId.melee_agnostic_breachbeamsaber] = eDamageSourceId.melee_agnostic_breachbeamsaber_rc01,
	},


	["breachbeamsaber_rc02"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_breachbeamsaber_primary] = eDamageSourceId.mp_weapon_agnostic_breachbeamsaber_rc02_primary,
		[eDamageSourceId.melee_agnostic_breachbeamsaber] = eDamageSourceId.melee_agnostic_breachbeamsaber_rc02,
	},


	["breachbeamsaber_rc03"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_breachbeamsaber_primary] = eDamageSourceId.mp_weapon_agnostic_breachbeamsaber_rc03_primary,
		[eDamageSourceId.melee_agnostic_breachbeamsaber] = eDamageSourceId.melee_agnostic_breachbeamsaber_rc03,
	},

}

void function MeleeBreachbeamsaber_Init()
{
	PrecacheParticleSystem( SABER_FX_BASE_SWIPE_FP )
	PrecacheParticleSystem( SABER_FX_BASE_SWIPE_3P )





}








void function OnWeaponActivate_melee_agnostic_breachbeamsaber( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "breachbeamsaber" )
	{
		weapon.PlayWeaponEffect( SABER_FX_BASE_SWIPE_FP, SABER_FX_BASE_SWIPE_3P, "FX_blade_1" )
	}

	else if ( meleeSkinName == "breachbeamsaber_rc01" )
	{
		weapon.PlayWeaponEffect( SABER_FX_RC01_BASE_SWIPE_FP, SABER_FX_RC01_BASE_SWIPE_3P, "FX_blade_1" )
	}
	else if ( meleeSkinName == "breachbeamsaber_rc02" )
	{
		weapon.PlayWeaponEffect( SABER_FX_RC02_BASE_SWIPE_FP, SABER_FX_RC02_BASE_SWIPE_3P, "FX_blade_1" )
	}
	else if ( meleeSkinName == "breachbeamsaber_rc03" )
	{
		weapon.PlayWeaponEffect( SABER_FX_RC03_BASE_SWIPE_FP, SABER_FX_RC03_BASE_SWIPE_3P, "FX_blade_1" )
	}

}

void function OnWeaponDeactivate_melee_agnostic_breachbeamsaber( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "breachbeamsaber" )
	{
		weapon.StopWeaponEffect( SABER_FX_BASE_SWIPE_FP, SABER_FX_BASE_SWIPE_3P )
	}

	else if ( meleeSkinName == "breachbeamsaber_rc01" )
	{
		weapon.StopWeaponEffect( SABER_FX_RC01_BASE_SWIPE_FP, SABER_FX_RC01_BASE_SWIPE_3P )
	}
	else if ( meleeSkinName == "breachbeamsaber_rc02" )
	{
		weapon.StopWeaponEffect( SABER_FX_RC02_BASE_SWIPE_FP, SABER_FX_RC02_BASE_SWIPE_3P )
	}
	else if ( meleeSkinName == "breachbeamsaber_rc03" )
	{
		weapon.StopWeaponEffect( SABER_FX_RC03_BASE_SWIPE_FP, SABER_FX_RC03_BASE_SWIPE_3P )
	}

}


