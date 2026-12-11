global function Shocked_Init
global function Shocked_CanDamageEnt
global function Shocked_CanDestroyEnt
global function Shocked_CanRemoveEnt





struct
{
	array< string >	destroyedEntsScriptNames = []
	array< string > damagedEntScriptNames = []
	array< string > removedEntsScriptNames = []
} file

struct
{
	int shockDamage = 100
} tuning

void function Shocked_Init()
{
	file.destroyedEntsScriptNames.append( DIRTY_BOMB_SCRIPTNAME ) 					
	file.destroyedEntsScriptNames.append( SONAR_DART_SCRIPT_NAME )					
	file.destroyedEntsScriptNames.append( DECOY_SCRIPTNAME )						
	file.destroyedEntsScriptNames.append( CONTROLLED_DECOY_SCRIPTNAME )				
	file.destroyedEntsScriptNames.append( TESLA_TRAP_NAME )							
	file.destroyedEntsScriptNames.append( MOBILE_SHIELD_SCRIPTNAME )				
	file.destroyedEntsScriptNames.append( AMPED_WALL_SCRIPT_NAME )					
	file.destroyedEntsScriptNames.append( CRYPTO_DRONE_SCRIPTNAME )					
	file.destroyedEntsScriptNames.append( SLIDEGATE_SCRIPTNAME )					
	
	file.destroyedEntsScriptNames.append( "busy" )									

	file.damagedEntScriptNames.append( BOW_ULT_MISSILE_READY_SCRIPT_NAME )			
	file.damagedEntScriptNames.append( BOW_ULT_MISSILE_FIRING_SCRIPT_NAME )			
	file.damagedEntScriptNames.append( BOW_ULT_MISSILE_CLOSING_SCRIPT_NAME )		
	file.damagedEntScriptNames.append( TRANSPORT_PORTAL_RECEIVER_SCRIPTNAME )		
	file.damagedEntScriptNames.append( WRECKING_BALL_BALL_SCRIPT_NAME )				
	file.damagedEntScriptNames.append( JUMP_PAD_SCRIPTNAME )						
	file.damagedEntScriptNames.append( BLACK_MARKET_SCRIPTNAME )					
	file.damagedEntScriptNames.append( TROPHY_SYSTEM_NAME )							
	file.damagedEntScriptNames.append( BLACKHOLE_PROP_SCRIPTNAME )					
	file.damagedEntScriptNames.append( SHIELD_MINE_PROP_SCRIPTNAME )				
	file.damagedEntScriptNames.append( ARMORED_LEAP_SHIELD_ANCHOR_SCRIPTNAME )		
	file.damagedEntScriptNames.append( MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME )		
	file.damagedEntScriptNames.append( ECHO_LOCATOR_SCRIPT_NAME )					
	file.damagedEntScriptNames.append( BREACH_GLASS_SCRIPTNAME )					
	file.damagedEntScriptNames.append( FRAG_DRONE_MOVER_SCRIPTNAME )			

	file.removedEntsScriptNames.append( FORGED_SHADOWS_SHIELD_NAME )				




	tuning.shockDamage = GetCurrentPlaylistVarInt( "shock_damage", tuning.shockDamage )
}

bool function Shocked_CanDamageEnt( entity ent )
{
	if( !IsValid( ent ) )
		return false

	return file.damagedEntScriptNames.contains( ent.GetScriptName() )
}

bool function Shocked_CanDestroyEnt( entity ent )
{
	if( !IsValid( ent ) )
		return false

	return file.destroyedEntsScriptNames.contains( ent.GetScriptName() )
}


bool function Shocked_CanRemoveEnt( entity ent )
{
	if( !IsValid( ent ) )
		return false

	return file.removedEntsScriptNames.contains( ent.GetScriptName() )
}





































