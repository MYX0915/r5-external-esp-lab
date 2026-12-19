

global function PreGame_GetWaitingForPlayersHasBlackScreen
global function PreGame_GetWaitingForPlayersSpawningEnabled
global function PreGame_GetWaitingForPlayersDelayMin
global function PreGame_GetWaitingForPlayersDelayMax
global function PreGame_GetWaitingForPlayersCountdown
global function CharSelect_GetIntroMusicStartTime
global function CharSelect_GetIntroTransitionDuration
global function CharSelect_GetIntroCountdownDuration
global function CharSelect_GetPickingDelayBeforeAll
global function CharSelect_GetPickingDelayOnFirst
global function CharSelect_GetPickingSingleDurationMax
global function CharSelect_GetPickingSingleDurationMin
global function CharSelect_GetPickingDelayAfterEachLock
global function CharSelect_GetPickingDelayAfterAll
global function CharSelect_GetOutroSceneChangeDuration
global function CharSelect_GetOutroAllSquadsPresentDuration
global function CharSelect_GetOutroSquadPresentDuration
global function CharSelect_GetOutroMVPPresentDuration
global function CharSelect_GetOutroChampionPresentDuration
global function CharSelect_GetOutroTransitionDuration

global function CharSelect_GetAllSquadIntroEnabled
global function CharSelect_GetSquadIntroEnabled
global function CharSelect_GetGladiatorCardsEnabled
global function CharSelect_GetMVPGladCardEnabled

global function CharSelect_GetSquad3dPresentationEnabled
global function CharSelect_GetSquad3dPresentationDuration


global function Survival_AbilitiesEnabled
global function Survival_AbilitiesCharSelectUIVisible

global function Survival_HasInitialJumpmaster

global function HasFastIntro


global function GamemodeSurvivalShared_Init

global function Survival_PlayerCanDrop

global function Survival_GetCharacterSelectDuration
global function Survival_CharacterSelectEnabled

global function SetVictorySequencePlatformModel
global function GetVictorySequencePlatformModel

global function GetMusicForJump
global function Survival_SetCallback_GetMusicForJump

global function PlayerIsMarkedAsCanBeRespawned

global function Survival_GetSquadColorSrgb
global function Survival_ShouldDisplayStatsOnRoundEnd



global function CharacterSelectIsLockStep

























global function IsSquadDataPersistenceEmpty

global const float MAX_MAP_BOUNDS = 61000.0

global const float CHARACTER_SELECT_OPEN_TRANSITION_DURATION = 3.0
global const float CHARACTER_SELECT_CLOSE_TRANSITION_DURATION = 3.0
global const float CHARACTER_SELECT_CHARACTER_LOCK_DURATION = 0.5
global const float CHARACTER_SELECT_FINISHED_HOLD_DURATION = 2.5
global const float CHARACTER_SELECT_PRE_PICK_COUNTDOWN_DURATION = 4.0
global const float CHARACTER_SELECT_SCENE_ROTATE_DURATION = 4.0

global const float SURVIVAL_MINIMAP_RING_SCALE = 65536

global const SURVIVAL_SQUAD_SUMMARY_MODEL = $"mdl/levels_terrain/mp_lobby/mp_setting_menu.rmdl"

global const int AIR_DROP_BAD_PLACE_RADIUS = 196

const string PODIUM_FX_SPARKS_L1 = "sparks_L1"
const string PODIUM_FX_SPARKS_L2 = "sparks_L2"
const string PODIUM_FX_SPARKS_R1 = "sparks_R1"
const string PODIUM_FX_SPARKS_R2 = "sparks_R2"
const string PODIUM_FX_FIREBALL_L1 = "Fireball_L1"
const string PODIUM_FX_FIREBALL_L2 = "Fireball_L2"
const string PODIUM_FX_FIREBALL_R1 = "Fireball_R1"
const string PODIUM_FX_FIREBALL_R2 = "Fireball_R2"
const string PODIUM_FX_CONFETTI = "confetti_burst"


global const float CHARACTER_SELECT_3D_SQUAD_TIME = 8.0




global const int NUMBER_OF_SUMMARY_DISPLAY_VALUES = 7 
global const array< int > SUMMARY_DISPLAY_EMPTY_SET = [ 0, 0, 0, 0, 0, 0, 0 ]


global const float DEFAULT_PLANE_JUMP_DELAY = 9.0
global const float DEFAULT_PLANE_MOVE_SPEED = 2000.0
global const float DEFAULT_PLANE_HEIGHT_MULTIPLIER = 1.0


global enum eSurvivalHints
{
	EQUIP,
	ORDNANCE,

	ORDNANCE_FUSE,
	ORDNANCE_FUSE_MULTI,

	CRYPTO_DRONE_ACCESS,




}

global enum ePodiumBanner
{
	NORMAL = 0,
	ANNIVERSARY,
	FREEDM,
	CONTROL,
	LTM,
	MIXTAPE,




	TURBO,
	_COUNT
}

global struct VictoryPlatformModelData
{
	bool   isSet = false 
	asset  modelAsset = $"mdl/dev/empty_model.rmdl"
	vector originOffset = < 0, 0, -10 >
	vector modelAngles = < 0, 0, 0 >
}

struct
{
	VictoryPlatformModelData & victorySequencePlatforData






		
		string functionref( entity ) GetMusicForJump_Callback

} file


bool function HasFastIntro()
{
	if ( GetCurrentPlaylistVarBool( "fast_intro", false ) )
		return true

	return GetConVarBool( "fast_intro" )
}


bool function PreGame_GetWaitingForPlayersHasBlackScreen()		{ return GetCurrentPlaylistVarBool( "waiting_for_players_has_black_screen", false ) }
bool function PreGame_GetWaitingForPlayersSpawningEnabled()		{ return GetCurrentPlaylistVarBool( "waiting_for_players_spawning_enabled", false ) }
float function PreGame_GetWaitingForPlayersDelayMin()			{ return GetCurrentPlaylistVarFloat( "waiting_for_players_min_wait", 0.0 ) }
float function PreGame_GetWaitingForPlayersDelayMax()			{ return GetCurrentPlaylistVarFloat( "waiting_for_players_timeout_seconds", 45.0 ) }
float function PreGame_GetWaitingForPlayersCountdown()			{ return (HasFastIntro() ? 0.0 : GetCurrentPlaylistVarFloat( "waiting_for_players_countdown_seconds", 8.0 ) ) }

float function CharSelect_GetIntroMusicStartTime()		 		{ return GetCurrentPlaylistVarFloat( "charselect_intro_music_start_time", -0.8 ) }
float function CharSelect_GetIntroTransitionDuration()			{ return GetCurrentPlaylistVarFloat( "charselect_intro_transition_duration", 3.0 ) }
float function CharSelect_GetIntroCountdownDuration()			{ return GetCurrentPlaylistVarFloat( "charselect_intro_countdown_duration", 0.0 ) }

float function CharSelect_GetPickingDelayBeforeAll()			{ return GetCurrentPlaylistVarFloat( "charselect_pick_intro_duration", 0.0 ) + GetCurrentPlaylistVarFloat( "charselect_picking_delay_before_all", 0.0 ) }
float function CharSelect_GetPickingDelayOnFirst()				{ return GetCurrentPlaylistVarFloat( "charselect_picking_delay_on_first", 1.5 ) }
float function CharSelect_GetPickingSingleDurationMax()			{ return (HasFastIntro() ? 0.0 : GetCurrentPlaylistVarFloat( "character_select_time_max", 7.0 ) ) }
float function CharSelect_GetPickingSingleDurationMin()			{ return (HasFastIntro() ? 0.0 : GetCurrentPlaylistVarFloat( "character_select_time_min", 7.0 ) ) }
float function CharSelect_GetPickingDelayAfterEachLock()		{ return GetCurrentPlaylistVarFloat( "charselect_picking_delay_after_each_lock", 0.5 ) }
float function CharSelect_GetPickingDelayAfterAll()				{ return GetCurrentPlaylistVarFloat( "charselect_picking_delay_after_all", 1.5 ) }


bool function CharSelect_GetAllSquadIntroEnabled()					{ return GetCurrentPlaylistVarBool( "survival_enable_all_squads_intro", false ) }

	bool function CharSelect_GetSquad3dPresentationEnabled()		{ return GetCurrentPlaylistVarBool( "survival_enable_3d_gladiator_intros", false ) }

bool function CharSelect_GetSquadIntroEnabled()					{ return GetCurrentPlaylistVarBool( "survival_enable_squad_intro", true ) }
bool function CharSelect_GetGladiatorCardsEnabled()				{ return GetCurrentPlaylistVarBool( "survival_enable_gladiator_intros", true ) }
bool function CharSelect_GetMVPGladCardEnabled()				{ return GetCurrentPlaylistVarBool( "survival_enable_mvp_intros", false ) }

float function CharSelect_GetOutroSceneChangeDuration()			{ return GetCurrentPlaylistVarFloat( "charselect_outro_scene_change_duration", 4.0 ) }
float function CharSelect_GetOutroTransitionDuration()			{ return GetCurrentPlaylistVarFloat( "charselect_outro_transition_duration", 3.0 ) }

float function CharSelect_GetOutroAllSquadsPresentDuration() {
	if( CharSelect_GetAllSquadIntroEnabled() )
		return GetCurrentPlaylistVarFloat( "charselect_outro_all_squads_present_duration", 0.0 )

	return 0
}


float function CharSelect_GetSquad3dPresentationDuration() {

	if ( GamemodeVariant_UH_HalloweenS30_IsEnabled() && CharSelect_GetSquad3dPresentationEnabled() )
	{
		float minDisplayDuration = GetCurrentPlaylistVarFloat( "halloween_faction_selection_min_duration", FACTION_MENU_SELECT_TIME )
		float timelineDuration = GetCurrentPlaylistVarFloat( "halloween_faction_selection_duration", 0.0 )
		if ( timelineDuration > minDisplayDuration )
			minDisplayDuration = timelineDuration
		return ( MAX_TEAM_PLAYERS ) * GetCurrentPlaylistVarFloat( "charselect_outro_squad_3d_present_duration", CHARACTER_SELECT_3D_SQUAD_TIME ) + minDisplayDuration
	}


	if( CharSelect_GetSquad3dPresentationEnabled() )
		return ( MAX_TEAM_PLAYERS ) * GetCurrentPlaylistVarFloat( "charselect_outro_squad_3d_present_duration", CHARACTER_SELECT_3D_SQUAD_TIME )

	return 0
}


bool function Survival_AbilitiesEnabled()
{
	return GetCurrentPlaylistVarBool( "survival_abilities_enabled", true )
}

bool function Survival_AbilitiesCharSelectUIVisible()
{
	return GetCurrentPlaylistVarBool( "survival_abilities_charselect_ui_visible", true )
}

float function CharSelect_GetOutroSquadPresentDuration() {
	if( CharSelect_GetSquadIntroEnabled() )
		return GetCurrentPlaylistVarFloat( "charselect_outro_squad_present_duration", 6.0  )

	return 0
}

float function CharSelect_GetOutroMVPPresentDuration() {
	if( CharSelect_GetMVPGladCardEnabled() )
		return GetCurrentPlaylistVarFloat( "charselect_outro_mvp_present_duration", 0.0 )

	return 0
}

float function CharSelect_GetOutroChampionPresentDuration()	{
	if( CharSelect_GetGladiatorCardsEnabled() )
		return GetCurrentPlaylistVarFloat( "charselect_outro_champion_present_duration", 8.0 )

	return 0
}

bool function Survival_HasInitialJumpmaster()
{
	
	

	bool planeEnabled = GetCurrentPlaylistVarBool( "jump_from_plane_enabled", true )
	planeEnabled = planeEnabled && !IsTestMap()


		bool forcedSpawnEnabled = GetCurrentPlaylistVarInt( "forced_spawn_mode", 0 ) != 0
		planeEnabled = planeEnabled && !forcedSpawnEnabled


	if ( planeEnabled )
		return true

	if ( GetCurrentPlaylistVarBool( "poiplayerspawning_exists", false ) )
		return false







		if ( forcedSpawnEnabled )
			return GetCurrentPlaylistVarBool( "forced_spawn_use_jumpmaster", false )


	return false
}


vector function Survival_GetSquadColorSrgb( int team )
{

		if( GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_WINTEREXPRESS ) )
		{



				return Squads_GetNonLinearSquadColor( Squads_GetSquadUIIndex( team ) )

		}


	return GetSkydiveSmokeColorForTeam( team )
}

void function GamemodeSurvivalShared_Init()
{

		PakHandle pakHandle = RequestPakFile( "ui_ingame_core", TRACK_FEATURE_UI )


	BleedoutShared_Init()
	ShApexScreens_Init()









	Sh_RespawnBeacon_Init()

	MobileRespawnBeacon_Init()
	Sh_Airdrops_Init()


	FreeRespawns_Init()










	ShSurvivalCommentary_Init()
	ShAmbientDialogue_Init()

	SurvivalFreefall_Init()
	SurvivalShip_Init()



	Sh_ArenaDeathField_Init()

	ObjectiveResourceSystem_Init()

	PrecacheImpactEffectTable( "dropship_dust" )
	PrecacheModel( SURVIVAL_SQUAD_SUMMARY_MODEL )

	AddCallback_PlayerCanUseZipline( Sur_CanUseZipline )
	POILootTierDefaults_Init()
	MapZones_SharedInit()








	ClientMusic_SharedInit()

	AddCallback_CanStartCustomWeaponActivity( ACT_VM_WEAPON_INSPECT, CanWeaponInspect )

	Remote_RegisterServerFunction( "ClientCallback_Sur_RequestSquadDataPersistence" )
	Remote_RegisterServerFunction( "ClientCallback_Sur_UpdateCharacterLock", "bool")

	
	int numItems = CountLootItemsFromDatatables()
	Remote_RegisterServerFunction( "ClientCallback_Sur_DropBackpackItem", "int", -1, numItems, "int", 0, INT_MAX )
	Remote_RegisterServerFunction( "ClientCallback_Sur_DropBackpackItem_Box", "int", -1, numItems, "int", 0, INT_MAX, "int",INT_MIN, INT_MAX )
	Remote_RegisterServerFunction( "ClientCallback_Sur_DropEquipment", "int", 0, eEquipmentSlotType.COUNT )
	Remote_RegisterServerFunction( "ClientCallback_Sur_EquipOrdnance", "int", -1, numItems )
	Remote_RegisterServerFunction( "ClientCallback_Sur_EquipGadget", "int", -1, numItems )
	Remote_RegisterServerFunction( "ClientCallback_Sur_GadgetButtonDown", "int", -1, numItems )
	Remote_RegisterServerFunction( "ClientCallback_Sur_GadgetButtonUp", "int", -1, numItems )
	Remote_RegisterServerFunction( "ClientCallback_Sur_EquipAttachment", "int", -1, numItems, "int", -1, INT_MAX )
	Remote_RegisterServerFunction( "ClientCallback_Sur_UnequipAttachment", "int", -1, numItems, "int", -1, INT_MAX, "bool" )
	Remote_RegisterServerFunction( "ClientCallback_Sur_TransferAttachment", "int", -1, numItems, "int", WEAPON_INVENTORY_SLOT_PRIMARY_0, WEAPON_INVENTORY_SLOT_PRIMARY_1 )

	Remote_RegisterServerFunction( "ClientCallback_TPPromptGoToMapPoint", "float", -FLT_MAX, FLT_MAX, 32, "float", -FLT_MAX, FLT_MAX, 32 )
	RegisterNetworkedVariable( "numberOfAirdropRoundsLeft", SNDC_GLOBAL, SNVT_INT, 0 )











	if ( FreelanceSystemsAreEnabled() )
	{
		NPCs_Init()
		SkitSystem_Init()











	}











	AddCallback_EntitiesDidLoad( EntitiesDidLoad )
}



void function EntitiesDidLoad()
{
	




		string entityToCheck = "podium_info_target"


	array< entity > podiumInfoTargets = GetEntArrayByScriptName(entityToCheck )
	if ( podiumInfoTargets.len() != 1 )
		return 

	SetVictorySequencePlatformModel( $"mdl/dev/empty_model.rmdl", < 0, 0, -10 >, < 0, 0, 0 > )

	SetVictorySequenceLocationFromInfoNode()

















}















bool function Survival_PlayerCanDrop( entity player )
{
	if ( !IsAlive( player ) )
		return false

	if ( IsEventFinale() )
		return false

	
	


	if( GameMode_IsActive( eGameModes.ARENAS ) && !GamePlaying() )
		return false


	if ( player.ContextAction_IsActive() && !player.ContextAction_IsRodeo() )
	{
		if ( player.ContextAction_IsZipline() )
		{
			return true
		}
		else
		{
			return false
		}
	}

	if ( PlayerDrone_IsPlayerInDroneView( player ) )
		return false

	if ( Bleedout_IsBleedingOut( player ) )
		return false

	if ( player.IsPhaseShifted() )
		return false

	if ( player.IsGrappleActive() )
		return false

	if ( player.IsTraversing() || player.IsWallHanging() || player.IsWallRunning() )
		return false

	if ( player.p.isInExtendedUse )
		return false

	if ( IsPlayerInCryptoDroneCameraView( player ) )
		return false


	if ( ExplosiveHold_IsPlayerPlantingGrenade( player ) )
		return false


	if ( player.PlayerMelee_GetState() == PLAYER_MELEE_STATE_SLAM_ATTACK )
		return false

	return true
}



float function Survival_GetCharacterSelectDuration( int pickIndex )
{
	float min = CharSelect_GetPickingSingleDurationMin()
	float max = CharSelect_GetPickingSingleDurationMax()
	return GraphCapped( pickIndex, 0, (MAX_TEAM_PLAYERS - 1), max, min )
}



bool function Survival_CharacterSelectEnabled()
{
	return Survival_GetCharacterSelectDuration( 0 ) > 0.0
}



bool function Sur_CanUseZipline( entity player, entity zipline, vector ziplineClosestPoint )
{
	if ( player.IsGrapplingZipline() )
		return true

	if ( player.Player_IsSkywardFollowing() || player.Player_IsSkywardLaunching() )
		return false

	if ( player.GetWeaponDisableFlags() == WEAPON_DISABLE_FLAGS_ALL )
	{
		bool allowZipAttachFromUpdraft = GetCurrentPlaylistVarBool( "updraft_zipline_attach", true )
		bool allowZipAttachDuringDNAPickup = GetCurrentPlaylistVarBool( "DNA_pickup_zipline_attach", true )
		bool allowZipAttachDuringSkydiveAnticipation = GetCurrentPlaylistVarBool( "skydive_zipline_anticipating_attach", false )

		bool allowedDuringWeaponDisable = false

		if ( allowZipAttachDuringDNAPickup )
		{
			entity firstPersonProxy = player.GetPredictedFirstPersonProxy()
			string firstPersonAnim = firstPersonProxy.GetCurrentSequenceName()
			bool isPlayingPickupAnimation = firstPersonAnim.find( PICKING_UP_RESPAWN_BANNER_ANIM ) > -1 && IsPlayingFirstPersonAnimation( player )

			if ( isPlayingPickupAnimation )
			{
				allowedDuringWeaponDisable = true
			}
		}

		if ( allowZipAttachFromUpdraft )
		{
			if ( player.Player_IsSkydiveAnticipating() && player.Skydive_IsFromUpdraft() )
			{
				allowedDuringWeaponDisable = true
			}
		}

		if ( allowZipAttachDuringSkydiveAnticipation )
		{
			if ( player.Player_IsSkydiveAnticipating() )
			{
				allowedDuringWeaponDisable = true
			}
		}

		return allowedDuringWeaponDisable
	}

	
	

	if ( Bleedout_IsBleedingOut( player ) )
		return false

	return true
}





























bool function CanWeaponInspect( entity player, int activity )
{
	if ( Bleedout_IsBleedingOut( player ) )
		return false

	return GetCurrentPlaylistVarBool( "enable_weapon_inspect", true )
}



































































































































































































































































































































void function SetVictorySequencePlatformModel( asset model, vector originOffset, vector modelAngles )
{
	VictoryPlatformModelData data
	data.isSet = true 
	data.modelAsset = model
	data.originOffset = originOffset
	data.modelAngles = modelAngles
	file.victorySequencePlatforData = data

	PrecacheModel( model )
}

VictoryPlatformModelData function GetVictorySequencePlatformModel()
{
	return file.victorySequencePlatforData
}

void function Survival_SetCallback_GetMusicForJump( string functionref( entity ) func )
{
	Assert( file.GetMusicForJump_Callback == null, "Tried setting a function override in " + FUNC_NAME() + " but one already exists" )
	file.GetMusicForJump_Callback = func
}


string function GetMusicForJump( entity player )
{
	if ( file.GetMusicForJump_Callback != null )
		return file.GetMusicForJump_Callback( player )

	string override = GetCurrentPlaylistVarString( "music_override_skydive", "" )

	if ( override.len() > 0 )
		return override


	return CharacterSelectIsLockStep() ? MusicPack_GetSkydiveMusic( GetMusicPackForPlayer( player ) ) : MusicPack_GetSkydiveAsyncMusic( GetMusicPackForPlayer( player ) )



}

bool function PlayerIsMarkedAsCanBeRespawned( entity player )
{
	int respawnStatus = GetRespawnStatus( player )
	switch ( respawnStatus )
	{
		case eRespawnStatus.WAITING_FOR_DELIVERY:
		case eRespawnStatus.WAITING_FOR_PICKUP:
		case eRespawnStatus.WAITING_FOR_RESPAWN:
		case eRespawnStatus.WAITING_FOR_DROPPOD:
			return true
	}

	return false
}



bool function IsSquadDataPersistenceEmpty( entity player )
{
	int maxTrackedSquadMembers = PersistenceGetArrayCount( "lastGameSquadStats" )
	for ( int i = 0 ; i < maxTrackedSquadMembers ; i++ )
	{
		int eHandle = player.GetPersistentVarAsInt( "lastGameSquadStats[" + i + "].eHandle" )

		
		if ( eHandle > 0 )
			return false
	}
	return true
}













bool function CharacterSelectIsLockStep()
{
	return GetCurrentPlaylistVarBool( "character_select_is_lockstep", true )
}






bool function Survival_ShouldDisplayStatsOnRoundEnd()
{
	return GetCurrentPlaylistVarBool( "display_match_stats_each_survival_round", false )
}

