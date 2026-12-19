global function MpWeaponPathfinderGlovesPrimary_Init

global function OnWeaponActivate_weapon_pathfinder_gloves_primary
global function OnWeaponDeactivate_weapon_pathfinder_gloves_primary

global function PathfinderGloves_ScriptAnimWindowStartCallback
global function PathfinderGloves_ScriptAnimWindowStopCallback


const string PATHFINDER_GLOVES_CALLBACK_NAME = "Pathfinder_Gloves"
const string NOIR_FILTER_FADEOUT_SIGNAL = "Noir_Filter_Fadeout"

struct
{

		int colorCorrection = -1

} file





void function MpWeaponPathfinderGlovesPrimary_Init()
{
	
	RegisterScriptAnimWindowCallbacks( PATHFINDER_GLOVES_CALLBACK_NAME, PathfinderGloves_ScriptAnimWindowStartCallback, PathfinderGloves_ScriptAnimWindowStopCallback )

		RegisterSignal(NOIR_FILTER_FADEOUT_SIGNAL)
		file.colorCorrection = ColorCorrection_Register( "materials/correction/pathfinder_gloves_noir.raw_hdr" )






}

void function OnWeaponActivate_weapon_pathfinder_gloves_primary( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "gloves" )
	{
		
	}







}

void function OnWeaponDeactivate_weapon_pathfinder_gloves_primary( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "gloves" )
	{
		
	}







}

void function PathfinderGloves_ScriptAnimWindowStartCallback( entity ent, string parameter )
{
	if ( parameter == "Noir_Filter" )
	{

		thread PathfinderGloves_NoirFilter_Thread()

	}
}



const float UPDATE_FREQUENCY_SEC = 0.0167 
const float TARGET_VALUE = 10.0
const float ANIMATION_DURATION_FALLBACK_SEC = 8.0 
void function PathfinderGloves_NoirFilter_Thread()
{
	EndSignal( level, NOIR_FILTER_FADEOUT_SIGNAL )

	PassByReferenceFloat current
	current.value = 0
	float increment = TARGET_VALUE * UPDATE_FREQUENCY_SEC

	OnThreadEnd(
		function() : ( current, increment )
		{
			thread function() : ( current, increment ) {
				while ( current.value > 0.0 )
				{
					wait UPDATE_FREQUENCY_SEC * 0.5 

					current.value -= increment
					ColorCorrection_SetWeight( file.colorCorrection, current.value )
				}

				ColorCorrection_SetWeight( file.colorCorrection , 0.0 )
				ColorCorrection_SetExclusive( file.colorCorrection , false )
			}()
		}
	)

	ColorCorrection_SetExclusive( file.colorCorrection , true )
	while ( current.value <= TARGET_VALUE )
	{
		wait UPDATE_FREQUENCY_SEC

		current.value += increment
		ColorCorrection_SetWeight( file.colorCorrection, current.value )
	}

	wait ANIMATION_DURATION_FALLBACK_SEC
}




void function PathfinderGloves_ScriptAnimWindowStopCallback( entity ent, string parameter )
{
	if ( parameter == "Noir_Filter" )
	{

		Signal( level, NOIR_FILTER_FADEOUT_SIGNAL )

	}
}

