global function MeleePathfinderGloves_Init

global function OnWeaponActivate_melee_pathfinder_gloves
global function OnWeaponDeactivate_melee_pathfinder_gloves



const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{
	["gloves_rt01"] =
	{
		[eDamageSourceId.mp_weapon_pathfinder_gloves_primary] = eDamageSourceId.mp_weapon_pathfinder_gloves_rt01_primary,
		[eDamageSourceId.melee_pathfinder_gloves] = eDamageSourceId.melee_pathfinder_gloves_rt01,
	},
}

void function MeleePathfinderGloves_Init()
{
	









}



void function OnWeaponActivate_melee_pathfinder_gloves( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "gloves" )
	{
		
	}







}








void function OnWeaponDeactivate_melee_pathfinder_gloves( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "gloves" )
	{
		
	}







}
