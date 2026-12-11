global function NPCSpectre_Init







const asset MODEL_NPC_SPECTRE = $"mdl/Humans/class/medium/spectre_v20_orange_ai.rmdl"
const asset MODEL_SPECTRE_GIB_ARM_L = $"mdl/robots/spectre/spectre_assault_d_gib_arm_l.rmdl"
const asset MODEL_SPECTRE_GIB_ARM_R = $"mdl/robots/spectre/spectre_assault_d_gib_arm_r.rmdl"
const asset MODEL_SPECTRE_GIB_LEG_L = $"mdl/robots/spectre/spectre_assault_d_gib_leg_l.rmdl"
const asset MODEL_SPECTRE_GIB_LEG_R = $"mdl/robots/spectre/spectre_assault_d_gib_leg_r.rmdl"

const asset WEAPON_NPC_SPECTRE = $"npc_weapon_hemlok"
const asset OFFHAND_NPC_SPECTRE = $"npc_weapon_thermite_grenade"

const asset WEAPON_NPC_DEATH_SPECTRE = $"npc_weapon_lstar"

const asset WEAPON_NPC_SHOTGUN_SPECTRE = $"npc_weapon_shotgun"
const asset OFFHAND_NPC_SHOTGUN_SPECTRE = $"npc_weapon_thermite_grenade" 

struct {
	bool initialised = false
} file

void function NPCSpectre_Init()
{
	if ( file.initialised )
		return

	file.initialised = true

	PrecacheParticleSystem( $"P_spectre_eye_foe" )
	PrecacheParticleSystem( $"P_spectre_eye_friend" )

	SetNPCAsset( eNPC.SPECTRE, eNPCAsset.BODY, MODEL_NPC_SPECTRE )
	SetNPCAsset( eNPC.SPECTRE, eNPCAsset.GIB_PIECE_0, MODEL_SPECTRE_GIB_ARM_L )
	SetNPCAsset( eNPC.SPECTRE, eNPCAsset.GIB_PIECE_1, MODEL_SPECTRE_GIB_ARM_R )
	SetNPCAsset( eNPC.SPECTRE, eNPCAsset.GIB_PIECE_2, MODEL_SPECTRE_GIB_LEG_L )
	SetNPCAsset( eNPC.SPECTRE, eNPCAsset.GIB_PIECE_3, MODEL_SPECTRE_GIB_LEG_R )

	SetNPCAsset( eNPC.SPECTRE, eNPCAsset.WEAPON_0, WEAPON_NPC_SPECTRE )
	SetNPCAsset( eNPC.SPECTRE, eNPCAsset.WEAPON_GRENADE, OFFHAND_NPC_SPECTRE )

	SetNPCAsset( eNPC.DEATH_SPECTRE, eNPCAsset.WEAPON_0, WEAPON_NPC_DEATH_SPECTRE )

	PrecacheParticleSystem( $"P_headshot_pilot_spectre" )
	RegisterSignal( "SpectreGlowEYEGLOW" )


	CloneNPCAssets( eNPC.SHOTGUN_SPECTRE, eNPC.SPECTRE )
	SetNPCAsset( eNPC.SHOTGUN_SPECTRE, eNPCAsset.WEAPON_0, WEAPON_NPC_SHOTGUN_SPECTRE )
	
	SetNPCAsset( eNPC.SHOTGUN_SPECTRE, eNPCAsset.WEAPON_GRENADE, OFFHAND_NPC_SHOTGUN_SPECTRE )







	AddCreateCallback( "npc_spectre", NPCSuperSpectre_ClientCreated )
	NPCSpectre_RegisterMinimap()












































}


void function NPCSuperSpectre_InitModelData()
{
	
	
	
	ModelFX_BeginData( "friend_lights", MODEL_NPC_SPECTRE, "friend", true )
		ModelFX_HideFromLocalPlayer()
		ModelFX_AddTagSpawnFX( "EYEGLOW",		$"P_spectre_eye_friend" )
	ModelFX_EndData()

	
	
	
	ModelFX_BeginData( "foe_lights", MODEL_NPC_SPECTRE, "foe", true )
		ModelFX_HideFromLocalPlayer()
		
		ModelFX_AddTagSpawnFX( "EYEGLOW",		$"P_spectre_eye_friend" )
	ModelFX_EndData()
}

void function NPCSuperSpectre_ClientCreated( entity spectre )
{
	AddAnimEvent( spectre, "create_dataknife", CreateThirdPersonDataKnife )
	spectre.DoBodyGroupChangeScriptCallback( true, spectre.FindBodygroup( "removableHead" ) )
}

void function NPCSpectre_RegisterMinimap()
{
	RegisterDefaultMinimapPackage( "npc_spectre", MINIMAP_OBJECT_RUI, MinimapPackage_NPCHumanSizedInit )
}

























































































































