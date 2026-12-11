global function MeleeOctaneKnife_Init

global function OnWeaponActivate_melee_octane_knife
global function OnWeaponDeactivate_melee_octane_knife


const array<asset> OCTANE_KNIFE_FX_ASSETS_REFERENCES = [
	$"P_knife_impact_base",

	$"P_octane_knife_blur_geo_FP",
	$"P_octane_knife_blur_geo_ccw_FP",
	$"P_octane_knife_needle_liquid",
	$"P_octane_knife_needle_liquid_trail_1p",
	$"P_octane_knife_swipe_geo_FP",
	$"P_octane_knife_swipe_med_1p",
	$"P_octane_knife_swipe_thin_1p",
	$"P_octane_knife_swipe_thin_down_1p",

	$"P_octane_knife_blur_geo_rt01_1p",
	$"P_octane_knife_blur_geo_ccw_rt01_1p",
	$"P_octane_knife_needle_liquid_rt01_1p",
	$"P_octane_knife_needle_liquid_trail_rt01_1p",
	$"P_octane_knife_swipe_geo_rt01_1p",
	$"P_octane_knife_swipe_med_rt01_1p",
	$"P_octane_knife_swipe_thin_rt01_1p",
	$"P_octane_knife_swipe_thin_down_rt01_1p",
]





void function MeleeOctaneKnife_Init()
{
	foreach ( asset fxAsset in OCTANE_KNIFE_FX_ASSETS_REFERENCES )
	{
		PrecacheParticleSystem( fxAsset )
	}





}



void function OnWeaponActivate_melee_octane_knife( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "knife" )
	{
		
	}







}

void function OnWeaponDeactivate_melee_octane_knife( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "knife" )
	{
		
	}







}
