global function Companion_Launch_Init
global function OnWeaponActivate_companion_launch
global function OnWeaponDeactivate_companion_launch
global function OnWeaponPrimaryAttack_companion_launch
global function OnWeaponPrimaryAttackAnimEvent_companion_launch

global function OnWeaponAttemptOffhandSwitch_companion_launch

global function OnClientAnimEvent_companion_launch


global function CanLaunchToCompanion





global function CodeCallback_OnJetDriveStart
global function CodeCallback_OnJetDriveDoubleJump
global function CodeCallback_OnJetDriveWindowBegin
global function CodeCallback_OnJetDriveDuckCancel
global function CodeCallback_OnJetDrivePlayerStuck




const string JET_DRIVE_PRELAUNCH_BUILDUP_1P = "vantage_tac_buildup_1p"
const string JET_DRIVE_PRELAUNCH_BUILDUP_3P = "vantage_tac_buildup_3p"
const string JET_DRIVE_PRELAUNCH_BUILDUP_ABORT_1P = "Vantage_Tac_BuildupAbort_1p"
const string JET_DRIVE_PRELAUNCH_BUILTUP_WRIST_ABORT_1P = "Vantage_Tac_BuildupWristAbort_1p"
const string JET_DRIVE_PRELAUNCH_BUILDUP_ABORT_3P = "Vantage_Tac_BuildupAbort_3p"
const string JET_DRIVE_LAUNCH_1P = "vantage_tac_launch_1p"
const string JET_DRIVE_LAUNCH_3P = "vantage_tac_launch_3p"
const string JET_DRIVE_DOUBLE_JUMP_1P = "vantage_tac_launchdoublejump_1p"
const string JET_DRIVE_DOUBLE_JUMP_3P = "vantage_tac_launchdoublejump_3p"
const string JET_DRIVE_LAUNCH_ECHO_VOICE = "Vantage_Tac_Echo_Voice_JetPack"
const string JET_DRIVE_DEPLOY_ECHO_VOICE = "vantage_tac_draw"
const string JET_DRIVE_DEPLOY_ECHO_VOICE_3P = "vantage_tac_draw_3p"

const string JET_DRIVE_LAUNCH_CANCEL_1P = "vantage_tac_launchabort_1p"
const string JET_DRIVE_LAUNCH_CANCEL_3P = "vantage_tac_launchabort_3p"
const string ECHO_FIRST_DEPLOY_DIAG = "diag_mp_vantage_bc_tacticalfirst_1p"

const string JET_DRIVE_LAUNCH_END_1P = "vantage_tac_launchend_1p"
const string JET_DRIVE_LAUNCH_END_3P = "vantage_tac_launchend_3p"
const string JET_DRIVE_JUMP_WINDOW_SOUND_1P = "vantage_tac_doublejumpavailable_1p"


const JET_DRIVE_PRE_LAUNCH_FX = $"P_Vantage_thrusters_prelaunch" 
const JET_DRIVE_LAUNCH_FX = $"P_Vantage_thrusters_launch" 
const JET_DRIVE_DOUBLE_JUMP_FX = $"P_Vantage_thrusters_jump" 
const JET_DRIVE_SCREEN_FX = $"P_van_tac_launch_screen"

const string TAKE_OFF_IMPACT_FX_TABLE = "pilot_bodyslam"


const string IS_LAUNCHING_MOD = "vantage_is_launching_mod"
const string IS_LAUNCHING_ONEHAND_MOD = "vantage_is_launching_onehand_mod"
const string FAILED_LOS_MOD = "vantage_failed_los_mod"
const string FROM_PERCHED_MOD = "vantage_from_perched_mod"

const string WHISTLE_FWD_MOD = "vantage_whistle_fwd"
const string WHISTLE_BACK_MOD = "vantage_whistle_back"
const string WHISTLE_LEFT_MOD = "vantage_whistle_left"
const string WHISTLE_RIGHT_MOD = "vantage_whistle_right"
const string CAN_INTERRUPT_MOD = "vantage_can_interrupt"

const string JET_DRIVE_DOUBLE_JUMP_HINT_STRING = "#JUMP_PAD_DOUBLE_JUMP_HINT"
const string JET_DRIVE_CANCEL_HINT_STRING = "#JUMP_DRIVE_CANCEL_HINT"




const float LAUNCH_TARGET_UP_OFFSET = -1.75 * METERS_TO_INCHES
const float LAUNCH_TARGET_FWD_OFFSET = 0 * METERS_TO_INCHES

const float JET_DRIVE_DEPLOY_WEAPONS_TIME = 0.2
const float JET_DRIVE_PATH_ACCEL = 40 * METERS_TO_INCHES
const float JET_DRIVE_PATH_SPEED = 21 * METERS_TO_INCHES




const vector JET_DRIVE_DOUBLE_JUMP_VEL = < 14 * METERS_TO_INCHES, 0, 12 * METERS_TO_INCHES > 
const float JET_DRIVE_DOUBLE_JUMP_BACK_VEL_FRAC = 0.8 

global const vector ECHO_INITIAL_DEPLOY_OFFSET = <30, -15, 80>

global const string VANTAGE_LAUNCH_WEAPON_CLASSNAME = "mp_ability_companion_launch"

global function DEV_DoMoreEchoTraces
bool ECHO_DO_ADDITIONAL_VIS_TRACES = true


const bool JET_DRIVE_DEBUG_DRAW = false
const bool JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS = true
const bool JET_DRIVE_DEBUG_DRAW_TRAVEL_PATH = false

const int JET_DRIVE_DISABLE_WEAPON_TYPES = WPT_ALL_EXCEPT_VIEWHANDS_OR_INCAP & ~WPT_TACTICAL

const string VANTAGE_FAST_FALL_MOD			= "vantage_fast_fall"
const string VANTAGE_SMOOTH_LANDING_MOD		= "vantage_smooth_landing"


const asset VANTAGE_SOFT_LANDING_1P_FX		= $"P_soft_landing_1p"


const string VANTAGE_SOFT_LANDING_1P_AUDIO  = "Vantage_Tac_SoftLanding_1P"
const string VANTAGE_SOFT_LANDING_3P_AUDIO  = "Vantage_Tac_SoftLanding_3P"




struct
{
	table<entity, bool> isButtonHeld
	table<entity, string> cachedLastWeaponName
	table<entity, vector> cachedOrderPos






	int softLandingFxId


} file

global enum eCanLaunchResult
{
	SUCCESS,
	INVALID,
	PLAYER_STATE
	NO_OFF_SCREEN,
	NO_LOS_FAIL
}

void function Companion_Launch_Init()
{
	PrecacheParticleSystem( JET_DRIVE_PRE_LAUNCH_FX )
	PrecacheParticleSystem( JET_DRIVE_LAUNCH_FX )
	PrecacheParticleSystem( JET_DRIVE_DOUBLE_JUMP_FX )
	PrecacheParticleSystem( JET_DRIVE_SCREEN_FX )
	PrecacheImpactEffectTable( TAKE_OFF_IMPACT_FX_TABLE )
	PrecacheScriptString( VANTAGE_LAUNCH_WEAPON_CLASSNAME )

	RegisterSignal( "VantageLaunched_Signal" )
	RegisterSignal( "JetDrive_EndPrelaunch" )
	RegisterSignal( "Vantage_RemoveAllTacMods" )

	

	RegisterConCommandTriggeredCallback( "+weaponcycle", AttemptCancelLaunch )
	RegisterConCommandTriggeredCallback( "+melee", AttemptCancelLaunch )


	Remote_RegisterServerFunction( "ClientToServer_AttemptCancelLaunch" )





	file.softLandingFxId = PrecacheParticleSystem( VANTAGE_SOFT_LANDING_1P_FX )

}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________WEAPON_CALLBACKS___________________________(){}
#endif
bool function OnWeaponAttemptOffhandSwitch_companion_launch( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return false

	if ( player.IsInputCommandHeld( IN_PING ) || player.IsInputCommandPressed( IN_PING ) )
	{
		if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
			printt( "VANTAGE TAC CANCELLED - OffhandSwitch" )

		return false
	}

	if ( VantageCompanion_GetPlayerLaunchState( player ) != ePlayerLaunchState.NONE )
		return false

	return true
}

void function OnWeaponActivate_companion_launch( entity weapon )
{
	if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
		printt( "VANTAGE TAC: Activate -----------------------------------" )

	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return

	if ( !HasPlayerMovementEventCallback( player, ePlayerMovementEvents.TOUCH_GROUND, CompanionLaunch_OnTouchGround ) )
	{
		AddPlayerMovementEventCallback( player, ePlayerMovementEvents.TOUCH_GROUND, CompanionLaunch_OnTouchGround )
	}

	VantageCompanion_SetPlayerLaunchState( player, ePlayerLaunchState.NONE )
	RemoveAllTacMods( weapon )

	int companionState = player.GetPlayerNetInt( VANTAGE_COMPANION_STATE_NETINT )

	if ( companionState == eCompanionState.PERCHED )
	{

		if ( InPrediction() )

			weapon.AddMod( FROM_PERCHED_MOD )
	}

	thread CheckForHoldInput_Thread( player, weapon )
}

void function OnWeaponDeactivate_companion_launch( entity weapon )
{
	if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
		printt( "VANTAGE TAC: Deactivate -----------------------------------" )

	entity weaponOwner = weapon.GetWeaponOwner()

	if ( IsValid(weaponOwner ) )
		weaponOwner.Signal( "JetDrive_EndPrelaunch" )

	if ( weaponOwner in file.cachedOrderPos )
		delete file.cachedOrderPos[weaponOwner]

	bool dryFire = false


		if ( weaponOwner == GetLocalViewPlayer() )
		{

			int ammoReq  = weapon.GetAmmoPerShot()
			int currAmmo = weapon.GetWeaponPrimaryClipCount()
			dryFire = currAmmo < ammoReq

		}


	RemoveAllTacMods( weapon, dryFire )
}

var function OnWeaponPrimaryAttack_companion_launch( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()
	Assert( player.IsPlayer() )

	entity tacWeapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )

	int ammoReq  = tacWeapon.GetAmmoPerShot()
	int currAmmo = tacWeapon.GetWeaponPrimaryClipCount()
	int ammoUsed = -1

	if ( player.IsInputCommandHeld( IN_PING ) || player.IsInputCommandPressed( IN_PING ) )
	{
		
		return 0
	}

	int companionState = player.GetPlayerNetInt( VANTAGE_COMPANION_STATE_NETINT )
	entity companionEnt = VantageCompanion_GetEnt( player )

	if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
		printt( "VANTAGE TAC: PRIMATK" )


	if ( companionState == eCompanionState.PERCHED )
	{
		entity localClient = GetLocalClientPlayer()
		entity localView = GetLocalViewPlayer()
		if ( player == GetLocalViewPlayer() )
		{
			if ( IsValid( companionEnt ) )
			{
				EmitSoundOnEntity( companionEnt, JET_DRIVE_DEPLOY_ECHO_VOICE )
			}
		}
	}


	if ( (player in file.isButtonHeld) && file.isButtonHeld[player] == true )
	{
		if ( currAmmo >= ammoReq )
		{
			if ( !IsValid( companionEnt ) )
				return 0

			RemoveAllTacMods( weapon )

				if ( InPrediction() )

				AddLaunchingMod( player, weapon ) 

			if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
				printt( "--VANTAGE TAC: PRIMATK PRE LAUNCH" )

			if ( companionState == eCompanionState.PERCHED )
			{
				if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
					printt( "---VANTAGE TAC: PRIMATK PERCHED ORDER" )
				
				VantageCompanion_OrderCompanion( player )



			}

			entity mainHandWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
			if ( IsValid( mainHandWeapon) )
			{
				if ( !IsBitFlagSet( mainHandWeapon.GetWeaponTypeFlags(), WPT_ULTIMATE ) )
					file.cachedLastWeaponName[player] <- mainHandWeapon.GetWeaponClassName()

				if ( !IsBitFlagSet( mainHandWeapon.GetWeaponTypeFlags(), WPT_VIEWHANDS ) )
				{
					
					mainHandWeapon.FastHolster()
				}
			}

			

			thread PreLaunch_Thread( player )
		}
		else
		{

			AddPlayerHint( 2.0, 0.25, $"", "#TAC_NO_AMMO" )

			weapon.DoDryfire()
			
			RemoveAllTacMods( weapon )
			weapon.AddMod( FROM_PERCHED_MOD )
			ammoUsed = 0 
		}
	}
	else 
	{
		if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
			printt( "--VANTAGE TAC: PRIMATK REG CACHE ORDER" )

		

		if ( InPrediction() && IsFirstTimePredicted() )
		{

			if ( !IsValid( companionEnt ) )
				return 0

			file.cachedOrderPos[player] <- VantageCompanion_FindAndDisplayOrderPos( player )
			if ( companionState != eCompanionState.PERCHED )
			{
				RemoveAllTacMods( weapon )

				vector toEcho = FlattenNormalizeVec(companionEnt.GetOrigin() - player.GetOrigin())
				vector toEchoLeft = CrossProduct(toEcho, UP_VECTOR )

				
				
				vector echoToOrderPos = FlattenNormalizeVec(file.cachedOrderPos[player] - companionEnt.GetOrigin() )
				float dot = DotProduct( toEcho, echoToOrderPos )

				if ( dot >= DOT_45DEGREE )
				{
					
					weapon.AddMod( WHISTLE_FWD_MOD )
				}
				
				
				
				
				
				else
				{
					float leftDot = DotProduct( toEchoLeft, echoToOrderPos )
					if ( leftDot <= 0 )
					{
						
						weapon.AddMod( WHISTLE_RIGHT_MOD )
					}
					else
					{
						
						weapon.AddMod( WHISTLE_LEFT_MOD )
					}
				}
				
			}

		}


	}

	return ammoUsed
}

var function OnWeaponPrimaryAttackAnimEvent_companion_launch( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()
	Assert( player.IsPlayer() )

	if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
		printt( "VANTAGE TAC: ATK ANIM , Launch state: "+ VantageCompanion_GetPlayerLaunchState( player ) )

	int playerLaunchState = VantageCompanion_GetPlayerLaunchState( player )
	if ( playerLaunchState != ePlayerLaunchState.NONE )
	{
		player.Signal( "JetDrive_EndPrelaunch" )














































	}
	else
	{
		if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
			printt( "--VANTAGE TAC: ATK ANIM REG SEND ORDER" )

		

		if ( player in file.cachedOrderPos )
		{

			if ( InPrediction() && IsFirstTimePredicted() )

			{
				weapon.AddMod( CAN_INTERRUPT_MOD )
			}


			VantageCompanion_OrderCompanion( player, false, file.cachedOrderPos[player] )

















		}
		else
		{
			printt( "Vantage companion launch, player: " + player + " not in file.cachedOrderPos. " )





				printt( "--Vantage Client " + (InPrediction() ? "Predicted" : "NOT Predicted") + " " + (IsFirstTimePredicted() ? "FirstTime" : "NOT FirstTime" )  )

		}

	}

	return -1
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________SCRIPT_CALLBACKS___________________________(){}
#endif










#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________JET_DRIVE___________________________(){}
#endif
vector function GetDoubleJumpVelocity( entity player )
{
	vector result = JET_DRIVE_DOUBLE_JUMP_VEL
	return result
}

float function GetDoubleJumpBackVelocityFrac( entity player )
{
	float result = JET_DRIVE_DOUBLE_JUMP_BACK_VEL_FRAC
	return result
}

void function AddLaunchingMod( entity player, entity weapon )
{
	
	string modToAdd = IS_LAUNCHING_MOD
	if ( IsMeleeWeaponNotFists( player ) )
		modToAdd = IS_LAUNCHING_ONEHAND_MOD

	weapon.AddMod( modToAdd )
}

vector function GetInitialDeployPos( entity player )
{
	vector initialDeploy = player.EyePosition() + (player.GetViewForward() * ECHO_INITIAL_DEPLOY_OFFSET.x)
												+ (player.GetViewRight() * ECHO_INITIAL_DEPLOY_OFFSET.y)
												+ (player.GetViewUp() * ECHO_INITIAL_DEPLOY_OFFSET.z)
	return initialDeploy
}

void function RemoveAllTacMods( entity weapon, bool instant = true )
{

	if ( InPrediction() )

	{
		weapon.Signal( "Vantage_RemoveAllTacMods" )

		if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
					printt( "--VANTAGE TAC: RemoveAllTacMods" )

		weapon.RemoveMod( IS_LAUNCHING_MOD )
		weapon.RemoveMod( IS_LAUNCHING_ONEHAND_MOD )
		weapon.RemoveMod( FAILED_LOS_MOD )
		if ( instant )
			weapon.RemoveMod( FROM_PERCHED_MOD )
		else
		{
			if ( weapon.HasMod( FROM_PERCHED_MOD ) )
				thread RemoveModAfterDelay( weapon, FROM_PERCHED_MOD, 0.4 )
		}
		weapon.RemoveMod( WHISTLE_FWD_MOD )
		weapon.RemoveMod( WHISTLE_BACK_MOD )
		weapon.RemoveMod( WHISTLE_LEFT_MOD )
		weapon.RemoveMod( WHISTLE_RIGHT_MOD )
		weapon.RemoveMod( CAN_INTERRUPT_MOD )
	}
}

void function RemoveModAfterDelay( entity weapon, string mod, float delay )
{
	Assert ( IsNewThread(), "Must be threaded off" )
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( "Vantage_RemoveAllTacMods" )

	OnThreadEnd(
		function() : ( weapon, mod )
		{

			if ( InPrediction() )
			{

				if ( IsValid( weapon ) )
					weapon.RemoveMod( mod )

			}

		}
	)

	wait delay
}


void function CheckForHoldInput_Thread( entity player, entity weapon )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "VantageLaunched_Signal" )

	
	
	
	


	file.isButtonHeld[player] <- true

	OnThreadEnd(
		function() : ( player, weapon  )
		{
			
			
			
			
			
			
			
			

			file.isButtonHeld[player] = false
		}
	)

	while ( player.IsInputCommandHeld( IN_OFFHAND1 ) )
	{
		if ( player.IsInputCommandHeld( IN_PING ) || player.IsInputCommandPressed( IN_PING ) )
		{
			
			return
		}
		WaitFrame()
	}
}


int function CanLaunchToCompanion( entity player, entity companion )
{
	if ( !IsValid( companion) )
		return eCanLaunchResult.INVALID

	if ( player.ContextAction_IsBusy() )
		return eCanLaunchResult.PLAYER_STATE
	if ( player.ContextAction_IsActive() )
		return eCanLaunchResult.PLAYER_STATE
	if ( player.IsPhaseShifted() )
		return eCanLaunchResult.PLAYER_STATE
	if ( player.Player_IsSkywardFollowing() )
		return eCanLaunchResult.PLAYER_STATE
	if ( HoverVehicle_IsPlayerInAnyVehicle( player ) )
		return eCanLaunchResult.PLAYER_STATE

	vector companionPos = companion.GetOrigin()

	bool shouldCheckOnScreen = GetCurrentPlaylistVarBool( "vantage_los_check_onscreen", true )
	if ( shouldCheckOnScreen )
	{
		
		vector playerToCompanionPos = companionPos - player.EyePosition()
		float dotToCompanionPos     = DotProduct( player.GetViewVector(), Normalize( playerToCompanionPos ) )
		if ( dotToCompanionPos < DOT_75DEGREE )
		{
			return eCanLaunchResult.NO_OFF_SCREEN
		}
	}

	bool shouldCheckBlocked = GetCurrentPlaylistVarBool( "vantage_los_check_blocked", false )

	if ( shouldCheckBlocked )
	{
		
		vector startTrace = player.EyePosition()
		vector endTrace = companion.GetOrigin()
		TraceResults tr = TraceLine( startTrace, endTrace , [],TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER, player )
		
		if ( tr.fraction < 1.0 )
		{
			
			if ( ECHO_DO_ADDITIONAL_VIS_TRACES )
			{
				vector offset = (player.GetViewRight()*METERS_TO_INCHES*0.5)
				startTrace = player.EyePosition() + offset + (UP_VECTOR*METERS_TO_INCHES*0.5)
				tr = TraceLine( startTrace, endTrace , [],TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER, player )
				
				if ( tr.fraction < 1.0 )
				{
					startTrace = player.EyePosition()  - offset + (UP_VECTOR*METERS_TO_INCHES*0.5)
					tr = TraceLine( startTrace, endTrace , [],TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_PLAYER, player )
					
					if ( tr.fraction < 1.0 )
					{
						return eCanLaunchResult.NO_LOS_FAIL
					}
				}
			}
			else
			{
				return eCanLaunchResult.NO_LOS_FAIL
			}
		}
	}

	return eCanLaunchResult.SUCCESS
}

void function PreLaunch_Thread( entity player )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "JetDrive_EndPrelaunch" )

	array<entity> jumpJetFXs
	int disableWallClimbHandle

	OnThreadEnd(
		function() : ( player, disableWallClimbHandle, jumpJetFXs )
		{
			if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
				printt( "JETDRIVE PreLaunch OnThreadEnd" )

			if ( IsValid( player ) )
				VantageCompanion_SetPlayerLaunchState( player, ePlayerLaunchState.NONE )




















			if ( IsValid( player ) )
				StopSoundOnEntity( player,JET_DRIVE_PRELAUNCH_BUILDUP_1P )


		}
	)


	VantageCompanion_SetPlayerLaunchState( player, ePlayerLaunchState.PRELAUNCHING )
























	const float TIMEOUT = 2.0
	float endTime = Time() + TIMEOUT
	while ( Time() < endTime )
	{
		if ( JET_DRIVE_DEBUG_DRAW_FLOW_PRINTS )
			printt("JETDRIVE Prelaunch thread..." + (Time() - (endTime - TIMEOUT)) )
		WaitFrame()
	}
}















































































































































































































void function WaitForGround_Thread( entity player )
{
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )

	OnThreadEnd(
		function() : ( player )
		{
			if ( IsValid(player) && player.IsOnGround() )
			{



					StopSoundOnEntity( player, JET_DRIVE_LAUNCH_END_1P )

			}
		}
	)

	while ( !player.IsOnGround() )
	{
		WaitFrame()
	}
}

void function CodeCallback_OnJetDriveStart( entity player )
{

		
		

		player.EnableJetDriveDoubleJump( GetDoubleJumpVelocity( player ), GetDoubleJumpBackVelocityFrac( player ), JET_DRIVE_DOUBLE_JUMP_1P, JET_DRIVE_DOUBLE_JUMP_3P )

		if ( InPrediction() )
		{
			thread JetDriveClientThread( player )
		}

}


void function CodeCallback_OnJetDriveDuckCancel( entity player )
{
	if ( !IsValid( player ) )
		return


		if ( InPrediction() && IsFirstTimePredicted() )
		{
			if ( player == GetLocalViewPlayer() )
			{
				EmitSoundOnEntity( player, JET_DRIVE_LAUNCH_CANCEL_1P )
				StopSoundOnEntity( player, JET_DRIVE_LAUNCH_1P )
			}
		}









}

void function CodeCallback_OnJetDrivePlayerStuck( entity player, float fracCompleted )
{























}

void function CodeCallback_OnJetDriveDoubleJump( entity player )
{

		HidePlayerHint( JET_DRIVE_DOUBLE_JUMP_HINT_STRING )
		StopSoundOnEntity( player, JET_DRIVE_JUMP_WINDOW_SOUND_1P )

	StopSoundOnEntity( player, JET_DRIVE_LAUNCH_END_1P )






}

void function CodeCallback_OnJetDriveWindowBegin( entity player, float windowTimeOut )
{







		HidePlayerHint( JET_DRIVE_CANCEL_HINT_STRING )

		if ( InPrediction() && IsFirstTimePredicted() )
		{
			if ( player == GetLocalViewPlayer() )
				EmitSoundOnEntity( player, JET_DRIVE_LAUNCH_END_1P )

			float time = windowTimeOut - Time()
			thread PlayJetDriveDoubleJumpWindowSound( player, windowTimeOut )
			AddPlayerHint( time, 0, $"", JET_DRIVE_DOUBLE_JUMP_HINT_STRING )
		}

}



void function AttemptCancelLaunch( entity player )
{
	if ( player != GetLocalViewPlayer() )
		return

	if ( !PlayerHasPassive( player, ePassives.PAS_VANTAGE ) )
		return

	if ( VantageCompanion_GetPlayerLaunchState( player ) != ePlayerLaunchState.PRELAUNCHING )
		return

	Remote_ServerCallFunction( "ClientToServer_AttemptCancelLaunch" )
}

void function JetDriveClientThread( entity player )
{
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )

	int screenFXID = GetParticleSystemIndex( JET_DRIVE_SCREEN_FX )
	int screenFXHandle = StartParticleEffectOnEntityWithPos( player, screenFXID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, player.EyePosition(), <0, 0, 0> )
	EffectSetIsWithCockpit( screenFXHandle, true )

	AddPlayerHint( 5, 0, $"", JET_DRIVE_CANCEL_HINT_STRING )

	OnThreadEnd(
		function() : ( player, screenFXHandle )
		{
			if ( EffectDoesExist( screenFXHandle ) )
			{
				EffectStop( screenFXHandle, false, true )
			}

			HidePlayerHint( JET_DRIVE_DOUBLE_JUMP_HINT_STRING )
			HidePlayerHint( JET_DRIVE_CANCEL_HINT_STRING )

			if ( IsValid ( player ) )
			{
				StopSoundOnEntity( player, JET_DRIVE_JUMP_WINDOW_SOUND_1P )
				StopSoundOnEntity( player, JET_DRIVE_LAUNCH_1P )

				if ( player == GetLocalViewPlayer() )
				{
					thread WaitForGround_Thread( player )

					if( IsVantageBuffsEnabled() )
						AttemptRecallCompanion( player )
				}
			}
		}
	)

	while ( player.IsJetDriveActive() )
	{
		WaitFrame()
	}

}

void function OnClientAnimEvent_companion_launch( entity weapon, string name )
{
	entity localViewPlayer = GetLocalViewPlayer()
	if ( !IsValid( localViewPlayer ) )
		return

	entity weaponOwner = weapon.GetWeaponOwner()
	if ( weaponOwner != localViewPlayer )
		return

	ClientCodeCallback_HandleClientAnimEvent( weaponOwner, name )
}

void function PlayJetDriveDoubleJumpWindowSound(  entity player, float timeout )
{
	if ( !IsValid(player) )
		return

	if ( InPrediction() && IsFirstTimePredicted() )
	{
		EmitSoundOnEntity(player, JET_DRIVE_JUMP_WINDOW_SOUND_1P )

		OnThreadEnd(
			function() : ( player)
			{
				if ( IsValid(player) )
					StopSoundOnEntity( player, JET_DRIVE_JUMP_WINDOW_SOUND_1P )
			}
		)
		while ( Time() < timeout )
			WaitFrame()
	}
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________DEV___________________________(){}
#endif
void function DEV_DebugDrawPathPoints( array<vector> pathPoints, float time = 5 )
{
	vector prevPathPoint = ZERO_VECTOR
	foreach( point in pathPoints )
	{
		DebugDrawSphere( point, 10, COLOR_YELLOW, false, time )
		if ( prevPathPoint != ZERO_VECTOR )
		{
			DebugDrawLine( point, prevPathPoint, <100,255,0>,false, time )
		}
		prevPathPoint = point
	}
}

void function DEV_DoMoreEchoTraces( bool val )
{
	ECHO_DO_ADDITIONAL_VIS_TRACES = val
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________SMOOTH_LANDING___________________________(){}
#endif
void function CompanionLaunch_OnTouchGround( entity player )
{
	if( HasPlayerSettingMod( player, VANTAGE_SMOOTH_LANDING_MOD ) )
	{

		EmitSoundOnEntity( player, VANTAGE_SOFT_LANDING_1P_AUDIO )
		ScreenFlash( 1.6, 1.6, 1.6, 0.15, 0.6 )
		ClientScreenShake( 2, 100, 0.15, ZERO_VECTOR )
		int fxHandle = StartParticleEffectOnEntityWithPos( player, file.softLandingFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, player.EyePosition(), <0, 0, 0> )
		EffectSetIsWithCockpit( fxHandle, true )





	}
}





















































