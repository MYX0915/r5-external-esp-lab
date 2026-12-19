global function MeleeProrookie_Init

global function OnWeaponActivate_melee_agnostic_prorookie
global function OnWeaponDeactivate_melee_agnostic_prorookie

const asset SCEPTER_FX_ATK = 			$"P_scepter_atk_blade"
const asset SCEPTER_FX_3P_ATK = 		$"P_scepter_atk_blade_3p"
const asset SCEPTER_BLK_FX_ATK = 			$"P_scepter_blk_atk_blade"
const asset SCEPTER_BLK_FX_3P_ATK = 		$"P_scepter_blk_atk_blade_3p"
const asset SCEPTER_PNK_FX_ATK = 			$"P_scepter_pnk_atk_blade"
const asset SCEPTER_PNK_FX_3P_ATK = 		$"P_scepter_pnk_atk_blade_3p"
const asset SCEPTER_GRN_FX_ATK = 			$"P_scepter_grn_atk_blade"
const asset SCEPTER_GRN_FX_3P_ATK = 		$"P_scepter_grn_atk_blade_3p"

const asset SCEPTER_FX_ATK_SWIPE = 		$"P_scepter_atk_swipe_1p"
const asset SCEPTER_FX_3P_ATK_SWIPE = 	$"P_scepter_atk_swipe_3p"
const asset SCEPTER_BLK_FX_ATK_SWIPE = 		$"P_scepter_blk_atk_swipe_1p"
const asset SCEPTER_BLK_FX_3P_ATK_SWIPE = 	$"P_scepter_blk_atk_swipe_3p"
const asset SCEPTER_PNK_FX_ATK_SWIPE = 		$"P_scepter_pnk_atk_swipe_1p"
const asset SCEPTER_PNK_FX_3P_ATK_SWIPE = 	$"P_scepter_pnk_atk_swipe_3p"
const asset SCEPTER_GRN_FX_ATK_SWIPE = 		$"P_scepter_grn_atk_swipe_1p"
const asset SCEPTER_GRN_FX_3P_ATK_SWIPE = 	$"P_scepter_grn_atk_swipe_3p"


const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{
	["prorookie_rt01"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_prorookie_primary] = eDamageSourceId.mp_weapon_agnostic_prorookie_rt01_primary,
		[eDamageSourceId.melee_agnostic_prorookie] = eDamageSourceId.melee_agnostic_prorookie_rt01,
	},
	["prorookie_rt02"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_prorookie_primary] = eDamageSourceId.mp_weapon_agnostic_prorookie_rt02_primary,
		[eDamageSourceId.melee_agnostic_prorookie] = eDamageSourceId.melee_agnostic_prorookie_rt02,
	},
	["prorookie_rt03"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_prorookie_primary] = eDamageSourceId.mp_weapon_agnostic_prorookie_rt03_primary,
		[eDamageSourceId.melee_agnostic_prorookie] = eDamageSourceId.melee_agnostic_prorookie_rt03,
	},
}

void function MeleeProrookie_Init()
{
	PrecacheParticleSystem( SCEPTER_FX_ATK )
	PrecacheParticleSystem( SCEPTER_FX_3P_ATK )
	PrecacheParticleSystem( SCEPTER_BLK_FX_ATK )
	PrecacheParticleSystem( SCEPTER_BLK_FX_3P_ATK )
	PrecacheParticleSystem( SCEPTER_PNK_FX_ATK ) 
	PrecacheParticleSystem( SCEPTER_PNK_FX_3P_ATK )
	PrecacheParticleSystem( SCEPTER_GRN_FX_ATK ) 
	PrecacheParticleSystem( SCEPTER_GRN_FX_3P_ATK )

	PrecacheParticleSystem( SCEPTER_FX_ATK_SWIPE )
	PrecacheParticleSystem( SCEPTER_FX_3P_ATK_SWIPE )
	PrecacheParticleSystem( SCEPTER_BLK_FX_ATK_SWIPE )
	PrecacheParticleSystem( SCEPTER_BLK_FX_3P_ATK_SWIPE )
	PrecacheParticleSystem( SCEPTER_PNK_FX_ATK_SWIPE )
	PrecacheParticleSystem( SCEPTER_PNK_FX_3P_ATK_SWIPE )
	PrecacheParticleSystem( SCEPTER_GRN_FX_ATK_SWIPE ) 
	PrecacheParticleSystem( SCEPTER_GRN_FX_3P_ATK_SWIPE )





}








void function OnWeaponActivate_melee_agnostic_prorookie( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "prorookie" )
	{
		weapon.PlayWeaponEffect( SCEPTER_FX_ATK, $"", "FX_handle_end", true )
		weapon.PlayWeaponEffect( $"", SCEPTER_FX_3P_ATK, "FX_CORE", true )
		weapon.PlayWeaponEffect( SCEPTER_FX_ATK_SWIPE, SCEPTER_FX_3P_ATK_SWIPE, "fx_origin_shape", true )
	}






















}

void function OnWeaponDeactivate_melee_agnostic_prorookie( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "prorookie" )
	{
		weapon.StopWeaponEffect( SCEPTER_FX_ATK, SCEPTER_FX_3P_ATK )
		weapon.StopWeaponEffect( SCEPTER_FX_ATK_SWIPE, SCEPTER_FX_3P_ATK_SWIPE )
	}



















}