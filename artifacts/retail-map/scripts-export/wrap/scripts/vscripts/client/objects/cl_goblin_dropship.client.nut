global function ClGoblinDropship_ModelFX_Init

const DROPSHIP_FIN_LIGHT_FRIEND_FX = $"P_light_dropship_blink_friend"
const DROPSHIP_FIN_LIGHT_FOE_FX = $"P_light_dropship_blink_foe"

void function ClGoblinDropship_ModelFX_Init()
{
	ModelFX_BeginData( "friend_lights", $"mdl/vehicle/goblin_dropship/goblin_dropship.rmdl", "friend", true )
		
		
		
		
		ModelFX_AddTagSpawnFX( "light_Green0",		DROPSHIP_FIN_LIGHT_FRIEND_FX )
	ModelFX_EndData()

	ModelFX_BeginData( "foe_lights", $"mdl/vehicle/goblin_dropship/goblin_dropship.rmdl", "foe", true )
		
		
		
		
		ModelFX_AddTagSpawnFX( "light_Green0",		DROPSHIP_FIN_LIGHT_FOE_FX )
	ModelFX_EndData()

	ModelFX_BeginData( "thrusters", $"mdl/vehicle/goblin_dropship/goblin_dropship.rmdl", "all", true )
		
		
		
		ModelFX_AddTagSpawnFX( "L_exhaust_rear_1", $"P_veh_dropship_jet_full" )
		ModelFX_AddTagSpawnFX( "L_exhaust_rear_2", $"P_veh_dropship_jet_full" )
		ModelFX_AddTagSpawnFX( "L_exhaust_front_1", $"P_veh_dropship_jet_full" )

		ModelFX_AddTagSpawnFX( "R_exhaust_rear_1", $"P_veh_dropship_jet_full" )
		ModelFX_AddTagSpawnFX( "R_exhaust_rear_2", $"P_veh_dropship_jet_full" )
		ModelFX_AddTagSpawnFX( "R_exhaust_front_1", $"P_veh_dropship_jet_full" )
	ModelFX_EndData()

	ModelFX_BeginData( "dropshipDamage", $"mdl/vehicle/goblin_dropship/goblin_dropship.rmdl", "all", true )
		
		
		
		ModelFX_AddTagHealthFX( 0.80, "L_exhaust_rear_1", $"xo_health_smoke_white", false )
		ModelFX_AddTagHealthFX( 0.60, "R_exhaust_rear_2", $"xo_health_smoke_white", false )
		ModelFX_AddTagHealthFX( 0.40, "L_exhaust_rear_1", $"xo_health_smoke_black", false )
		ModelFX_AddTagHealthFX( 0.20, "R_exhaust_rear_2", $"xo_health_smoke_black", false )
	ModelFX_EndData()














}
