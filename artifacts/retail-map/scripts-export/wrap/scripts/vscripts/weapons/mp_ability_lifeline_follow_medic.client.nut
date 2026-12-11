global function MpWeaponFollowingMedic_Init

global function OnWeaponOwnerChanged_ability_following_medic
global function OnWeaponAttemptOffhandSwitch_following_medic
global function OnWeaponActivate_following_medic
global function OnWeaponDeactivate_following_medic
global function OnWeaponPrimaryAttackAnimEvent_ability_follow_medic
global function PlayerDroneIsAssignedToAValidTarget


global function GetLifelineTacticalRui
global function GetAllyDroneTacticalRui
global function ServerToClient_CreateSimpleFollowRuiForDroneTarget
global function ServerToClient_DestroySimpleFollowRuiForDroneTarget
global function ServerToClient_FollowDroneAttachedTetherFX

	global function ServerToClient_FollowMedic_OnPlayerExitFighterMode








global const string FOLLOW_MEDIC_SCRIPT_NAME = "follow_medic"
global const string FOLLOW_MEDIC_OWN_DOC_HEAL_CHANGED_SIGNAL = "FollowMedic_OwnDOCHealChanged"

global const string MEDIC_ASSIGN_MOD = "medic_assign"


global const string LIFELINE_DRONE_FOLLOW_ENT_NETVAR = "lifeline_drone_follow_ent"
const string LIFELINE_DRONE_BEST_TARGET_NETVAR = "follow_drone_bestTarget"
global const string LIFELINE_DRONE_LIFETIME_NETVAR = "lifeline_drone_lifetime"

const asset DEPLOYABLE_MEDIC_DRONE_MODEL = $"mdl/props/lifeline_drone_rework/lifeline_drone_rework.rmdl"


const asset FX_DRONE_MEDIC_JET_CTR = $"P_LL_med_drone_jet_ctr_loop"
const asset FX_DRONE_MEDIC_EYE = $"P_LL_med_drone_eye"
const asset FX_DRONE_MEDIC_JET_LOOP = $"P_LL_med_drone_jet_loop"
const asset FX_DRONE_MEDIC_HEAL_COCKPIT_FX = $"P_heal_loop_screen"
const asset FOLLOW_DRONE_TELEPORT_TRAIL_FX = $"P_LLR_DOC_trail"
const asset FOLLOW_DRONE_ATTACHED_FX_1P = $"P_LLR_DOC_screen_indicator"


const string FOLLOW_MEDIC_HOVER_3P = "LifelineRevived_Tac_Drone_Mvmt_Hover_3p"
const string DEPLOYABLE_MEDIC_DEPLOY_CABLE_SOUND = "Lifeline_Drone_Cable_Deploy_3P"
const string DEPLOYABLE_MEDIC_ATTACH_SOUND_1P = "Lifeline_Drone_Attach_1P"
const string DEPLOYABLE_MEDIC_ATTACH_SOUND_3P = "Lifeline_Drone_Attach_3P"
const string DEPLOYABLE_MEDIC_DETATCH_SOUND_1P = "Lifeline_Drone_Detach_1P"
const string DEPLOYABLE_MEDIC_DETATCH_SOUND_3P = "Lifeline_Drone_Detach_3P"
const string DEPLOYABLE_MEDIC_HEAL_LOOP_SOUND_1P = "Lifeline_Drone_Healing_1P" 
const string DEPLOYABLE_MEDIC_HEAL_LOOP_SOUND_3P = "Lifeline_Drone_Healing_3P" 

const string FOLLOW_DRONE_FAILURE_TO_ASSIGN_1P = "LifelineRevived_Tac_Assign_Failed_1p"
const string TELEPORT_DEPARTURE_SOUND = "LifelineRevived_Tac_WarpOut_3p"
const string TELEPORT_ARRIVAL_SOUND = "LifelineRevived_Tac_WarpIn_3p"
const string GEO_PHASE_DEPARTURE_SOUND = "LifelineRevived_Tac_WarpOut_Quiet_3p"
const string GEO_PHASE_ARRIVAL_SOUND = "LifelineRevived_Tac_WarpIn_Quiet_3p"


const string MEDIC_ASSIGN_VO 		= "bc_tactical_assign"
const string MEDIC_ASSIGN_SOLO_VO 	= "bc_tactical_assignSelf"
const string MEDIC_RECALL_VO 		= "bc_tactical_recall"






const float FOLLOW_MEDIC_MAX_LIFETIME = 20


const int DEPLOYABLE_MEDIC_HEAL_MAX_TARGETS = 5
const float DEPLOYABLE_MEDIC_HEAL_START_DELAY = 1.0
const float DEPLOYABLE_MEDIC_HEAL_RADIUS = 256.0 
const float HEAL_TRIGGER_ABOVE_HEIGHT = 92
const float HEAL_TRIGGER_BELOW_HEIGHT = 80
const float FOLLOW_MEDIC_HEAL_PER_SEC = 8

const int ROPE_NODE_COUNT = 10
const float ROPE_LENGTH_MOD = 50
const float ROPE_SHOOT_OUT_TIME = 0.25
const float ROPE_REAL_IN_TIME = 0.25
const float MAX_ROPE_BREAK_DISTANCE_MOD = 100


const int FOLLOW_MEDIC_HEAL_WARNING_THRESHOLD = 0
const float DRONE_ASSIGNMENT_TARGETING_DISTANCE = 45 * METERS_TO_INCHES
const float TARGETING_CONE_DOT = DOT_50DEGREE
const float FOLLOW_DRONE_ORDER_DEBOUNCE = 0.25
const float FOLLOW_DRONE_ASSIGNMENT_TETHER_FX_DURATION = 2.0


const float MEDIC_FOLLOW_MIN_DISTANCE = 60.0
const float MEDIC_FOLLOW_MAX_DISTANCE = 85.0
const float MEDIC_FOLLOW_TARGET_DISTANCE_TOLERANCE_SQR = 100.0
const float MEDIC_FOLLOW_MIN_DISTANCE_CROUCHED = 35.0
const float MEDIC_FOLLOW_MAX_DISTANCE_CROUCHED = 45.0
const float DRONE_MIN_HOVER_HEIGHT = 40.0
const float HEIGHT_CORRECTION_TOLERANCE = 1.0
const float PARENT_GROUND_HEIGHT_DIFF_TOLERANCE = 7.0

const float BASE_SPEED_MULTIPLIER = 40.0
const float ADJUSTMENT_SPEED_MULTIPLIER = 3.0
const float VELOCITY_DECELERATION_DISTANCE = 7.0
const float PARENT_VELOCITY_FRACTION = 0.5
const float MAX_DISTANCE_FROM_TARGET_POS = 50.0
const float MAX_PARENT_VELOCITY_MULTIPLIER = 0.6

const vector HULL_OFFSET = <0.0, 0.0, 0.0> 
const float HULL_SCALE_FACTOR = 0.7


const float DRONE_POSE_PARAM_MAX_VAL = 45.0
const float DRONE_VEL_TO_PITCH_MAX = 20.0
const float DRONE_TURN_TO_ROLL_MAX = 17.0


const vector DRONE_VEHICLE_OFFSET = <0,0,10.0>


#if DEV
const bool FOLLOW_MEDIC_TARGETING_DEBUG = false
const bool FOLLOW_MEDIC_DRONE_POSE_PARAM_DEBUG = false
#endif


enum eLockResult
{
	FAILED_GENERIC,
	FAILED_OUT_OF_RANGE,
	FAILED_NOT_FACING_ALLY,
	SUCCESS,
}

struct HealData
{
	entity healTarget
	int    healResourceID
}

struct HealDeployableData
{
	array<entity>       healTargets = []
	array<HealData>     healDataArray = []
	array<entity>       particles = []
	entity healTrigger
}

struct
{








		int healFxHandle
		var droneFollowRui
		var allyDroneLeashedRui
		array<entity> trackedAllies


	table< entity, float > lastDroneOrderTime

	

	
	float droneLifetime

	
	bool healThroughWallsEnabled
	bool attachedPlayerBlocksDespawns
	float healRadius
	float healPerSec

	
	int healWarningThreshold
	float targetingDistance
	float targetingConeDOT
	float assignOrderDebounce
	float assignTetherFxDuration

	
	bool pitchParamEnabled
	bool rollParamEnabled
	float velToPitchMax
	float turnToRollmax

} file

void function MpWeaponFollowingMedic_Init()
{
	PrecacheScriptString( DEPLOYABLE_MEDIC_SCRIPT_NAME )

	PrecacheModel( DEPLOYABLE_MEDIC_DRONE_MODEL )
	PrecacheMaterial( $"models/cable/drone_medic_cable" )

	PrecacheParticleSystem( FX_DRONE_MEDIC_JET_CTR )
	PrecacheParticleSystem( FX_DRONE_MEDIC_EYE )
	PrecacheParticleSystem( FX_DRONE_MEDIC_JET_LOOP )
	PrecacheParticleSystem( FX_DRONE_MEDIC_HEAL_COCKPIT_FX )
	PrecacheParticleSystem( FOLLOW_DRONE_TELEPORT_TRAIL_FX )
	PrecacheParticleSystem( FOLLOW_DRONE_ATTACHED_FX_1P )

	RegisterNetworkedVariable( LIFELINE_DRONE_FOLLOW_ENT_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_ENTITY )
	RegisterNetworkedVariable( LIFELINE_DRONE_BEST_TARGET_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_ENTITY )
	RegisterNetworkedVariable( LIFELINE_DRONE_LIFETIME_NETVAR, SNDC_PLAYER_GLOBAL, SNVT_TIME, -1 )

	RegisterSignal( "TargetingStop" )











		RegisterConCommandTriggeredCallback( "+offhand1", FollowMedic_OnAbilityButtonPressed )
		RegisterConCommandTriggeredCallback( "+scriptCommand5", FollowMedic_OnCharacterButtonPressed )
		RegisterNetVarEntityChangeCallback( LIFELINE_DRONE_FOLLOW_ENT_NETVAR, LifelineDroneFollowPlayerChanged )
		AddCallback_OnWeaponStatusUpdate( LifelineDrone_WeaponStatusCheck )

		AddCallback_CreatePlayerPassiveRui( CreateLifelineTacticalRui_Internal )
		AddCallback_DestroyPlayerPassiveRui( DestroyLifelineTacticalRui )

		RegisterSignal( "EndDroneTether1PFX" )
		RegisterSignal( "EndLifelineTacticalRUI" )


	Remote_RegisterClientFunction( "ServerToClient_CreateSimpleFollowRuiForDroneTarget", "entity" )
	Remote_RegisterClientFunction( "ServerToClient_DestroySimpleFollowRuiForDroneTarget" )
	Remote_RegisterClientFunction( "ServerToClient_FollowDroneAttachedTetherFX", "entity" )

	Remote_RegisterServerFunction( "ClientCallback_DroneMedic_TryAssignOrRecall", "bool" )


	if ( Ability_SnapBack_FightersGear_IsEnabled() )
	{




		Remote_RegisterClientFunction( "ServerToClient_FollowMedic_OnPlayerExitFighterMode" )
	}


	

	
	file.droneLifetime					= GetCurrentPlaylistVarFloat( "lifeline_follow_medic_lifetime", FOLLOW_MEDIC_MAX_LIFETIME )

	
	file.healThroughWallsEnabled 		= GetCurrentPlaylistVarBool( "lifeline_follow_drone_healThroughWalls", true )
	file.attachedPlayerBlocksDespawns	= GetCurrentPlaylistVarBool( "lifeline_follow_drone_healBlocksDespawns", true )

	file.healRadius						= GetCurrentPlaylistVarFloat( "lifeline_follow_medic_healRadius", DEPLOYABLE_MEDIC_HEAL_RADIUS )
	file.healPerSec						= GetCurrentPlaylistVarFloat( "lifeline_follow_drone_healPerSec", FOLLOW_MEDIC_HEAL_PER_SEC )

	
	file.healWarningThreshold 			= GetCurrentPlaylistVarInt( "lifeline_follow_drone_heal_warning_threshold", FOLLOW_MEDIC_HEAL_WARNING_THRESHOLD )
	file.targetingDistance				= GetCurrentPlaylistVarFloat( "lifeline_follow_medic_targetingDistance", DRONE_ASSIGNMENT_TARGETING_DISTANCE )
	file.targetingConeDOT				= GetCurrentPlaylistVarFloat( "lifeline_follow_medic_targetingCone", TARGETING_CONE_DOT )
	file.assignOrderDebounce 			= GetCurrentPlaylistVarFloat( "lifeline_follow_drone_order_debounce", FOLLOW_DRONE_ORDER_DEBOUNCE )
	file.assignTetherFxDuration 		= GetCurrentPlaylistVarFloat( "lifeline_follow_drone_assign_thether_fx_duration", FOLLOW_DRONE_ASSIGNMENT_TETHER_FX_DURATION )

	
	file.pitchParamEnabled				= GetCurrentPlaylistVarBool( "lifeline_follow_drone_pitchParamEnabled", true )
	file.rollParamEnabled				= GetCurrentPlaylistVarBool( "lifeline_follow_drone_rollParamEnabled", true )
	file.velToPitchMax				    = GetCurrentPlaylistVarFloat( "lifeline_follow_medic_velToPitchMax", DRONE_VEL_TO_PITCH_MAX )
	file.turnToRollmax			        = GetCurrentPlaylistVarFloat( "lifeline_follow_medic_turnToRollmax", DRONE_TURN_TO_ROLL_MAX )
}

bool function PlayerDroneIsAssignedToAValidTarget( entity player )
{
	return IsValid( player.GetPlayerNetEnt( LIFELINE_DRONE_FOLLOW_ENT_NETVAR ) )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________FollowMedicWeaponCallbacks___________________________(){}
#endif

void function OnWeaponOwnerChanged_ability_following_medic( entity weapon, WeaponOwnerChangedParams changeParams )
{

	if ( weapon.GetOwner() == GetLocalClientPlayer() )

	{
		if ( IsValid( changeParams.oldOwner ) )
		{
			changeParams.oldOwner.Signal( "TargetingStop" )
		}

		if ( IsValid( changeParams.newOwner ) )
		{
			thread FollowMedic_TargetingThread( changeParams.newOwner, weapon )
		}
	}
}

bool function OnWeaponAttemptOffhandSwitch_following_medic( entity weapon )
{
	entity owner = weapon.GetOwner()
	if( !IsValid( owner ) )
		return false

	return !PlayerDroneIsAssignedToAValidTarget( owner )
}

void function OnWeaponActivate_following_medic( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	if( !IsValid( owner ) )
		return

	entity followOrdersWeapon = GetFollowOrdersWeapon( owner )
	if( IsValid( owner.GetPlayerNetEnt( LIFELINE_DRONE_BEST_TARGET_NETVAR ) ) )
	{

		if( InPrediction() )

		{
			weapon.AddMod( MEDIC_ASSIGN_MOD )
			if( IsValid( followOrdersWeapon ) && followOrdersWeapon.GetWeaponClassName() == MEDIC_ORDERS_WEAPON_NAME )
			{
				if( !followOrdersWeapon.HasMod( MEDIC_ASSIGN_MOD ) )
					followOrdersWeapon.AddMod( MEDIC_ASSIGN_MOD )
			}
		}
	}
	else
	{

		if( InPrediction() )

		{
			weapon.RemoveMod( MEDIC_ASSIGN_MOD )
			if( IsValid( followOrdersWeapon ) && followOrdersWeapon.GetWeaponClassName() == MEDIC_ORDERS_WEAPON_NAME )
			{
				if( followOrdersWeapon.HasMod( MEDIC_ASSIGN_MOD ) )
					followOrdersWeapon.RemoveMod( MEDIC_ASSIGN_MOD )
			}
		}
	}





		if( file.droneFollowRui != null )
			RuiSetFloat( file.droneFollowRui, "orderedTransitionTime", Time() )

}

void function OnWeaponDeactivate_following_medic( entity weapon )
{
















}

var function OnWeaponPrimaryAttackAnimEvent_ability_follow_medic( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()
	if( !IsValid( owner ) )
		return

	int ammoReq = weapon.GetAmmoPerShot()

	weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )












	PlayerUsedOffhand( owner, weapon )

	return ammoReq
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________FollowMedicGetterFunctions___________________________(){}
#endif

float function GetRemainingDroneLifetime( entity player )
{
	return max( player.GetPlayerNetTime( LIFELINE_DRONE_LIFETIME_NETVAR ) - Time(), 0.0 )
}

float function GetDroneAssignmentUpgradedRangeScaler()
{
	return GetCurrentPlaylistVarFloat( "upgrade_lifeline_doc_range_scaler", 1.5 ) 
}

float function GetDroneAssignmentRange( entity player )
{
	float result = file.targetingDistance

	if( PlayerHasPassive( player, ePassives.PAS_TAC_UPGRADE_ONE ) ) 
	{
		result *= GetDroneAssignmentUpgradedRangeScaler()
	}

	return result
}

float function GetDroneAssignmentRangeSqr( entity player )
{
	float range = GetDroneAssignmentRange( player )
	return range * range
}

float function GetDroneMaxRopeLength()
{
	return file.healRadius + ROPE_LENGTH_MOD
}

float function GetMaxRopeBreakDistance()
{
	return GetDroneMaxRopeLength() + MAX_ROPE_BREAK_DISTANCE_MOD
}

float function GetMaxRopeBreakDistanceSqr()
{
	float ropeDist = GetMaxRopeBreakDistance()
	return ( ropeDist * ropeDist )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________FollowMedicTargetingFunctions___________________________(){}
#endif

void function FollowMedic_TargetingThread( entity player, entity weapon )
{
	EndSignal( weapon, "OnDestroy" )
	EndSignal( player, "OnDeath", "OnDestroy", "TargetingStop" )

	if ( !IsValid( player ) )
		return

	bool tacticalIncludeAlliances = GetCurrentPlaylistVarBool( "lifeline_tactical_includes_alliances", false )

	array<entity> allyArray
	entity currentBestTarget
	while ( true )
	{
		allyArray = GetArrayOfPossibleAlliesForPlayer( player, tacticalIncludeAlliances )

		float bestScore = 0
		entity bestTarget
		foreach ( ally in allyArray )
		{









				if ( !file.trackedAllies.contains( ally ) )
				{
					thread SingleTargetRui_Thread( player, ally, weapon )
				}

		}

















		WaitFrame()
	}
}





























































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________AssignFollowMedicFunctions___________________________(){}
#endif

void function TryDroneAssignOrRecall( entity player, bool isRecalling = false )
{









	if( player in file.lastDroneOrderTime )
	{
		if( Time() - file.lastDroneOrderTime[player] <= file.assignOrderDebounce )
			return
	}

	entity currentFollowTarget = player.GetPlayerNetEnt( LIFELINE_DRONE_FOLLOW_ENT_NETVAR )
	entity bestNewTarget = player.GetPlayerNetEnt( LIFELINE_DRONE_BEST_TARGET_NETVAR )

	if( currentFollowTarget != player && isRecalling )
	{

			IssueOrderToDrone( player, false )












		if( player in file.lastDroneOrderTime )
			file.lastDroneOrderTime[player] = Time()
		else
			file.lastDroneOrderTime[player] <- Time()
	}
	else if( IsValid( bestNewTarget ) && !isRecalling && currentFollowTarget != bestNewTarget && DistanceSqr( player.GetOrigin(), bestNewTarget.GetOrigin() ) <= GetDroneAssignmentRangeSqr( player ) )
	{

			IssueOrderToDrone( player, true )














		if( player in file.lastDroneOrderTime )
			file.lastDroneOrderTime[player] = Time()
		else
			file.lastDroneOrderTime[player] <- Time()
	}
	else
	{



	}
}

void function IssueOrderToDrone( entity player, bool isBeingAssigned )
{
	entity followOrdersWeapon = GetFollowOrdersWeapon( player )









		if( IsValid( followOrdersWeapon ) && followOrdersWeapon.GetWeaponClassName() == MEDIC_ORDERS_WEAPON_NAME )
			followOrdersWeapon.w.droneIsAssginedToATarget = isBeingAssigned


	player.TrySelectOffhand( eOffhandInv.BOMBARDMENT )
}

entity function GetFollowOrdersWeapon( entity player )
{
	return player.GetOffhandWeapon( eOffhandInv.BOMBARDMENT )
}




















































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________BaseFollowMedicFunctions___________________________(){}
#endif

































































































































































































































































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________FollowMedicHealingFunctions___________________________(){}
#endif
























































































































































































































































































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________FollowMedicClientFunctions___________________________(){}
#endif


void function LifelineDroneFollowPlayerChanged( entity player, entity newFollowTarget )
{
	bool newTargetIsValid = IsValid( newFollowTarget )

	entity followOrdersWeapon = GetFollowOrdersWeapon( player )
	if ( IsValid( followOrdersWeapon ) && followOrdersWeapon.GetWeaponClassName() == MEDIC_ORDERS_WEAPON_NAME )
		followOrdersWeapon.w.droneIsAssginedToATarget = newTargetIsValid

	if ( file.droneFollowRui == null )
		return

	if ( newTargetIsValid )
	{
		RuiSetBool( file.droneFollowRui, "isLeashed", true )
		RuiSetBool( file.droneFollowRui, "isVisible", true )
		RuiSetBool( file.droneFollowRui, "currentlyDeployedToSelf", newFollowTarget == player )
		RuiSetFloat( file.droneFollowRui, "redeployAnimTime", Time() )

		ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( newFollowTarget ), Loadout_Character() )
		asset icon           = CharacterClass_GetGalleryPortrait( character )
		RuiSetImage( file.droneFollowRui, "legendIcon", icon )
		RuiTrackInt( file.droneFollowRui, "teamMemberIndex", newFollowTarget, RUI_TRACK_PLAYER_TEAM_MEMBER_INDEX )
	}
	else
	{
		RuiSetBool( file.droneFollowRui, "isLeashed", false )
		RuiSetBool( file.droneFollowRui, "isVisible", false )
		RuiSetBool( file.droneFollowRui, "currentlyDeployedToSelf", false )
	}
}

void function FollowMedic_OnAbilityButtonPressed( entity player )
{
	if( !IsValid( player ) )
		return

	if ( !IsPlayerLifelineRevived( player ) )
		return

	if( !IsValid( file.droneFollowRui ) )
		return

	entity currentFollowedTarget = player.GetPlayerNetEnt( LIFELINE_DRONE_FOLLOW_ENT_NETVAR )
	if( !IsValid( currentFollowedTarget ) )
		return

	Remote_ServerCallFunction( "ClientCallback_DroneMedic_TryAssignOrRecall", false )
	TryDroneAssignOrRecall( player, false )
}

void function FollowMedic_OnCharacterButtonPressed( entity player )
{
	if( !IsValid( player ) )
		return

	if ( !TryCharacterButtonCommonReadyChecks( player ) )
		return

	if ( !IsPlayerLifelineRevived( player ) )
		return

	entity currentFollowedTarget = player.GetPlayerNetEnt( LIFELINE_DRONE_FOLLOW_ENT_NETVAR )
	if( !IsValid( currentFollowedTarget ) || currentFollowedTarget == player )
		return

	Remote_ServerCallFunction( "ClientCallback_DroneMedic_TryAssignOrRecall", true )
	TryDroneAssignOrRecall( player, true )
}

void function ServerToClient_CreateSimpleFollowRuiForDroneTarget( entity droneOwner )
{
	if( file.allyDroneLeashedRui != null )
		return

	entity player = GetLocalClientPlayer()
	if( !IsValid( player ) )
		return

	thread AllyFollowDroneRui_Thread( droneOwner )
}

void function ServerToClient_DestroySimpleFollowRuiForDroneTarget()
{
	if( file.allyDroneLeashedRui == null )
		return

	entity player = GetLocalClientPlayer()
	if( !IsValid( player ) )
		return

	RuiDestroyIfAlive( file.allyDroneLeashedRui )
	file.allyDroneLeashedRui = null
}

void function AllyFollowDroneRui_Thread( entity droneOwner )
{
	if( !IsValid( droneOwner ) )
		return

	EndSignal( droneOwner, "OnDeath", "OnDestroy" )

	file.allyDroneLeashedRui = CreateFullscreenRui( $"ui/ally_drone_leashed_hud.rpak", 32000 )

	while( file.allyDroneLeashedRui != null )
	{
		RuiSetFloat( file.allyDroneLeashedRui, "droneLeashedTimeRemaining", GetRemainingDroneLifetime( droneOwner ) )
		RuiSetBool( file.allyDroneLeashedRui, "shouldOffset", StatusEffect_HasSeverity( GetLocalClientPlayer(), eStatusEffect.shields_repairing ) )
		WaitFrame()
	}
}


var function GetLifelineTacticalRui()
{
	return file.droneFollowRui
}

var function GetAllyDroneTacticalRui()
{
	return file.allyDroneLeashedRui
}


void function CreateLifelineTacticalRui_Internal( entity player )
{
	if ( !IsPlayerLifelineRevived( player ) )
		return

	if( file.droneFollowRui == null )
		file.droneFollowRui = CreateCockpitPostFXRui( $"ui/meddrone_is_following_you_rui.rpak", HUD_Z_BASE )

	thread UpdateLifelineTacticalRui()
}

void function DestroyLifelineTacticalRui( entity player )
{
	if ( !IsPlayerLifelineRevived( player ) )
	{
		if ( file.droneFollowRui != null )
		{
			RuiDestroy( file.droneFollowRui )
			file.droneFollowRui = null
		}
	}
}

void function UpdateLifelineTacticalRui( )
{
	entity localViewPlayer = GetLocalViewPlayer()
	if( !IsValid( localViewPlayer ) )
		return

	localViewPlayer.Signal( "EndLifelineTacticalRUI" )
	localViewPlayer.EndSignal( "OnDeath", "OnDestroy", "EndLifelineTacticalRUI" )

	while( file.droneFollowRui != null && IsValid( localViewPlayer ) )
	{
		if ( !PlayerDroneIsAssignedToAValidTarget( localViewPlayer ) )
		{
			WaitFrame()
			continue
		}

		float timeFrac = GetRemainingDroneLifetime( localViewPlayer ) / file.droneLifetime
		RuiSetFloat( file.droneFollowRui, "durationFrac", timeFrac )

		entity possibleTarget = localViewPlayer.GetPlayerNetEnt( LIFELINE_DRONE_BEST_TARGET_NETVAR )
		entity currentAssignedTarget = localViewPlayer.GetPlayerNetEnt( LIFELINE_DRONE_FOLLOW_ENT_NETVAR )

		if ( IsValid( possibleTarget ) )
		{
			if( possibleTarget != currentAssignedTarget )
				RuiSetBool( file.droneFollowRui, "hasDeployTarget", true )
			else
				RuiSetBool( file.droneFollowRui, "hasDeployTarget", false )
		}
		else
		{
			RuiSetBool( file.droneFollowRui, "hasDeployTarget", false )
		}

		WaitFrame()
	}
}

void function DeployableMedic_HealVisualsEnabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	entity player = ent

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	Assert( !EffectDoesExist( file.healFxHandle ), "tried to start a second screen fx" )

	int fxID = GetParticleSystemIndex( FX_DRONE_MEDIC_HEAL_COCKPIT_FX )
	int healFxHandle = StartParticleEffectOnEntity( cockpit, fxID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( healFxHandle, true )
	file.healFxHandle = healFxHandle

	Chroma_StartHealingDroneEffect()

	thread DeployableMedic_HealVisualsThread( player, healFxHandle, statusEffect )
}

void function DeployableMedic_HealVisualsDisabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	if ( !EffectDoesExist( file.healFxHandle ) )
		return

	EffectStop( file.healFxHandle, false, true )

	Chroma_EndHealingDroneEffect()
}

void function DeployableMedic_HealVisualsThread( entity viewPlayer, int fxHandle, int statusEffect )
{
	EndSignal( viewPlayer, "OnDeath" )

	OnThreadEnd(
		function() : ( viewPlayer, fxHandle )
		{
			if ( EffectDoesExist( fxHandle ) )
				EffectStop( fxHandle, false, true )

			if ( file.healFxHandle != -1 )
				file.healFxHandle = -1
		}
	)

	while ( StatusEffect_HasSeverity( viewPlayer, statusEffect ) )
		WaitFrame()
}

void function SingleTargetRui_Thread( entity player, entity target, entity weapon )
{
	if ( !IsValid( target ) )
		return

	if ( GetGameState() >= eGameState.Resolution )
		return

	EndSignal( target, "OnDestroy", "OnDeath", "OnModelChanged" )
	EndSignal( player, "OnDestroy", "OnDeath", "TargetingStop" )
	EndSignal( weapon, "OnDestroy" )

	file.trackedAllies.append( target )

	var rui = RuiCreate( $"ui/meddrone_targeting_rui.rpak", clGlobal.topoFullScreen, RUI_DRAW_HUD, RuiCalculateDistanceSortKey( player.EyePosition(), target.GetOrigin() ) )
	InitHUDRui( rui )

	RuiKeepSortKeyUpdated( rui, true, "pos" )

	RuiTrackFloat3( rui, "pos", target, RUI_TRACK_POINT_FOLLOW, target.LookupAttachment( "CHESTFOCUS" )  )

	target.DoModelChangeScriptCallback( true )
	OnThreadEnd(
		function() : ( rui, target, player )
		{
			RuiDestroyIfAlive( rui )

			if ( IsValid( target ) )
			{
				file.trackedAllies.fastremovebyvalue( target )
				target.DoModelChangeScriptCallback( false )
				target.SetTargetInfoStatusIcon( $"" )
				target.SetTargetInfoStatusIconColor( <1,1,1>, 1)
			}
		}
	)

	Assert( IsValid( weapon ), "lifeline_follow_medic: weapon" + weapon + "is invalid" )
	if( IsValid( weapon ) )
	{
		RuiTrackFloat( rui, "tacAmmoFrac", weapon, RUI_TRACK_WEAPON_CLIP_AMMO_FRACTION )
	}

	while( true )
	{
		bool isBestTarget = IsValid( target ) && target == player.GetPlayerNetEnt( LIFELINE_DRONE_BEST_TARGET_NETVAR )
		entity currentFollowedPlayer = player.GetPlayerNetEnt( LIFELINE_DRONE_FOLLOW_ENT_NETVAR )
		RuiSetBool( rui, "isDeployBestTarget", isBestTarget )
		RuiSetBool( rui, "droneIsDeployedToMe", target == currentFollowedPlayer )
		RuiSetBool( rui, "droneIsDeployed", IsValid( currentFollowedPlayer ) )

		float targetRange = DistanceSqr( player.GetOrigin(), target.GetOrigin() )
		bool showNeedsDrone = 	(  target.GetHealth() < ( target.GetMaxHealth() - file.healWarningThreshold ) )
								&& ( targetRange <= GetDroneAssignmentRangeSqr( player ) )
								&& !( Bleedout_IsBleedoutLogicActive() && ( Bleedout_IsBleedingOut( player ) || Bleedout_IsBleedingOut( target ) ) )

		RuiSetBool( rui, "needsDrone", showNeedsDrone)
		RuiSetInt( rui, "targetHealth", target.GetHealth() )
		RuiSetInt( rui, "healthWarningThreshold", target.GetMaxHealth() - file.healWarningThreshold )

		DeployableMedic_ShowOffscreenUIStatus( target )

		WaitFrame()
	}
}

void function LifelineDrone_WeaponStatusCheck( entity player, var rui, int slot )
{
	if ( !IsPlayerLifelineRevived( player ) )
		return

	switch ( slot )
	{
		case eOffhandInv.TACTICAL:
			entity offhandWeapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
			if ( IsValid( offhandWeapon ) )
			{
				if( PlayerDroneIsAssignedToAValidTarget( player ) )
				{
					RuiSetBool( rui, "isVisible", false )
				}
				else
				{
					RuiSetBool( rui, "isVisible", true )
				}
			}
			break
	}
}

void function DeployableMedic_ShowOffscreenUIStatus( entity target )
{
	int targetHealth = target.GetHealth()

	if (targetHealth <= 25 )
	{
		target.SetTargetInfoStatusIcon( $"rui/hud/tactical_icons/tactical_lifeline_danger_offscreen_status_3" )
		target.SetTargetInfoStatusIconColor( SrgbToLinear( GetKeyColor( COLORID_DANGER_WARNING_RED )/255 ), 0 )
	}
	else if ( targetHealth <= 50 )
	{
		target.SetTargetInfoStatusIcon( $"rui/hud/tactical_icons/tactical_lifeline_danger_offscreen_status_2" )
		target.SetTargetInfoStatusIconColor( SrgbToLinear( GetKeyColor( COLORID_DANGER_WARNING_ORANGE )/255 ), 0 )
	}
	else if ( targetHealth < ( target.GetMaxHealth() - file.healWarningThreshold ) )
	{
		target.SetTargetInfoStatusIcon( $"rui/hud/tactical_icons/tactical_lifeline_danger_offscreen_status_1" )
		target.SetTargetInfoStatusIconColor( SrgbToLinear( GetKeyColor( COLORID_DANGER_WARNING_YELLOW )/255 ), 0 )
	}
	else
	{
		target.SetTargetInfoStatusIcon( $"" )
		target.SetTargetInfoStatusIconColor( <1,1,1>, 0 )
	}
}

void function ServerToClient_FollowDroneAttachedTetherFX( entity droneMedic )
{
	entity player = GetLocalViewPlayer()

	if ( IsValid( player ) && IsValid( droneMedic ) )
	{
		thread TetherDirectionalEffect_Thread( player, droneMedic )
	}
}

void function TetherDirectionalEffect_Thread( entity player, entity droneMedic )
{
	player.Signal( "EndDroneTether1PFX" )
	EndSignal( player, "OnDeath", "OnDestroy", "EndDroneTether1PFX" )
	EndSignal( droneMedic, "OnDestroy" )

	int tetherDirectionalIndicator = StartParticleEffectOnEntity( player, GetParticleSystemIndex( FOLLOW_DRONE_ATTACHED_FX_1P ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )

	OnThreadEnd(
		function() : ( tetherDirectionalIndicator )
		{
			if ( EffectDoesExist( tetherDirectionalIndicator ) )
			{
				EffectStop( tetherDirectionalIndicator, true, true )
			}
		}
	)

	float endTime = Time() + file.assignTetherFxDuration
	while ( Time() < endTime )
	{
		if ( !EffectDoesExist( tetherDirectionalIndicator ) )
			return

		vector playerToTether = droneMedic.GetOrigin() - player.GetOrigin()

		vector playerToTetherAngles = VectorToAngles( FlattenVec( playerToTether ) )
		playerToTetherAngles -= <0, 180.0, 0>

		vector eyeAngles = player.EyeAngles()
		eyeAngles = FlattenAngles( eyeAngles )

		vector fxAngle = playerToTetherAngles - eyeAngles + <0, 90, 0>
		fxAngle.y = AngleNormalize( fxAngle.y )
		if ( fabs( fxAngle.y + 90.0 ) < 70.0 )
			fxAngle.y = fxAngle.y > -90.0 ? -20.0 : -160.0

		EffectSetControlPointAngles( tetherDirectionalIndicator, 10, fxAngle )
		EffectSetControlPointVector( tetherDirectionalIndicator, 4, droneMedic.GetOrigin() )

		WaitFrame()
	}
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CUSTOM_EVENT___________________________(){}
#endif










void function ServerToClient_FollowMedic_OnPlayerExitFighterMode()
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	if ( PlayerDroneIsAssignedToAValidTarget( player ) )
	{
		CreateLifelineTacticalRui_Internal( player )
		LifelineDroneFollowPlayerChanged( player, player.GetPlayerNetEnt( LIFELINE_DRONE_FOLLOW_ENT_NETVAR ) )

		float startTime = player.GetPlayerNetTime( LIFELINE_DRONE_LIFETIME_NETVAR ) - file.droneLifetime
		if ( startTime <= 0 )
		{
			startTime = Time()
		}

		if ( file.droneFollowRui != null && RuiIsAlive( file.droneFollowRui ) )
		{
			RuiSetFloat( file.droneFollowRui, "orderedTransitionTime", startTime )
		}
	}
}

                                  