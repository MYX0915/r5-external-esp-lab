global function MpAbilityCryptoDrone_Init

global function CryptoDrone_OnWeaponActivate
global function CryptoDrone_OnWeaponTossReleaseAnimEvent
global function CryptoDrone_OnWeaponAttemptOffhandSwitch
global function CryptoDrone_OnWeaponTossPrep
global function CryptoDrone_OnWeaponToss

global function CryptoDrone_OnWeaponTossCancel

global function CryptoDrone_OnWeaponRegenEnd

global function IsPlayerInCryptoDroneCameraView
global function CryptoDrone_SetMaxZ

global function CryptoDrone_DeployCamera
global function Drone_GetDeployableCameraThrowPower


global function CryptoDrone_HasBattery
global function CryptoDrone_IsDeployPending
global function MarkedByDrone_GetDuration
global function Drone_GetBatteryDuration



global function AddCallback_OnEnterDroneView
global function RemoveCallback_OnEnterDroneView
global function AddCallback_OnLeaveDroneView
global function RemoveCallback_OnLeaveDroneView
global function AddCallback_OnRecallDrone
global function RemoveCallback_OnRecallDrone
global function GetCryptoEMPRange



global function CryptoDrone_OnClientAnimEvent
global function UpdateCameraVisibility
global function CreateCameraCircleStatusRui
global function DestroyCameraCircleStatusRui
global function CryptoDrone_GetUltimateRui
global function GetCameraCircleStatusRui
global function CreateCryptoAnimatedTacticalRui
global function DestroyCryptoAnimatedTacticalRui
global function GetCryptoAnimatedTacticalRui
global function CryptoDrone_OnViewPlayerChanged
global function TrackCryptoAnimatedTacticalRuiOffhandWeapon


global function ServerToClient_CryptoScreenTransition
global function ServerToClient_CryptoScreenTransitionCanceled
global function ServerToClient_CryptoDroneZapFX
global function ServerCallback_CreateMarkedByDroneRui


global function ServerToClient_CryptoDroneAutoReloadDone
global function ServerToClient_CryptoCloakFlicker_Activate
global function CryptoDrone_GetPlayerDrone




























global const asset CRYPTO_CAMERA_MODEL = $"mdl/props/crypto_drone/crypto_drone_s31_hitbox.rmdl"




const asset CRYPTO_CLOAK_FX = $"P_crypto_cloak"
const asset CAMERA_FX = $"P_drone_camera"
const asset VISOR_FX_3P = $"P_crypto_visor_ui"
const asset DRONE_RECALL_START_FX_3P = $"P_drone_recall_start"
const asset DRONE_RECALL_END_FX_3P = $"P_drone_recall_end"
const asset SCREEN_FX = $"P_crypto_hud_boot"
const asset SCREEN_FAST_FX = $"P_crypto_hud_boot_fast"
const string DRONE_PROPULSION_1P = "Crypto_Tactical_Drone_Hover_LP_1p"
const string DRONE_PROPULSION_3P = "Crypto_Tactical_Drone_Hover_LP_3p"
const string DRONE_PROPULSION_1P_UPGRADE = "Crypto_Tactical_Drone_LVL3_Hover_LP_1p"
const string DRONE_PROPULSION_3P_UPGRADE = "Crypto_Tactical_Drone_LVL3_Hover_LP_3p"
const string DRONE_EXPLOSION_3P = "Crypto_Tactical_Drone_Destroyed_3p"
const string DRONE_EXPLOSION_1P = "Crypto_Tactical_Drone_Destroyed_1p"

const string DRONE_ALERT_1P = "Crypto_Tactical_Drone_Detected_Attacker_1p"			
const string DRONE_ALERT_DOWNED_1P = "Crypto_Tactical_Drone_Detected_Attacker_1p"	
const string DRONE_ALERT_3P = "Crypto_Tactical_Drone_Detected_Attacker_1p"			

const string TRANSITION_OUT_CAMERA_1P = "Crypto_Tactical_Drone_Exit_Transition_1p"
const string HACK_SFX_1P = "Crypto_Drone_Antenna_Hack_1p" 
const string HACK_SFX_3P = "Crypto_Drone_Antenna_Hack_3p" 


const string DRONE_RECALL_1P = "Crypto_Tactical_Drone_Recall_1p"
const string DRONE_RECALL_3P = "Crypto_Tactical_Drone_Recall_1p"
const string DRONE_RECALL_CRYPTO_3P = "Crypto_Tactical_Drone_Recall_1p"

const float DRONE_ENTER_DURATION 			= 0.8

global const float EMP_RANGE = 1181.1
global const float EMP_RANGE_UPGRADE_MULTIPLIER = 1.25
const float UPGRADE_DRONE_EXIT_SPEED_DURATION = 5.0
const float UPGRADE_DRONE_EXIT_SPEED_INCREASE = 0.15
global const float MAX_FLIGHT_RANGE = 7913 
const float WARNING_RANGE = 5906 
const float CAMERA_FLIGHT_SPEED = 450 
const float CRYPTO_DRONE_DAMAGED_REENTER_DEBOUNCE = 0.3
const asset CAMERA_MAX_RANGE_SCREEN_FX = $"P_crypto_drone_screen_distort_CP"
const asset CAMERA_EXPLOSION_FX = $"P_crypto_drone_explosion"
const asset CAMERA_HIT_FX = $"P_drone_shield_hit"
const asset CAMERA_HIT_ENEMY_FX = $"P_drone_shield_hit_enemy"

const float NEUROLINK_VIEW_MINDOT = 80.0
const int CRYPTO_DRONE_HEALTH = 60

const float DEPLOYABLE_CAMERA_THROW_POWER = 600.0
const asset DRONE_SCAN_LINES_FRIENDLY = $"P_crypto_passive_scan_friendly"
const asset DRONE_SCAN_LINES_ENEMY = $"P_crypto_passive_scan_enemy"



const float NEUROLINK_VIEW_MINDOT_BUFFED = 120.0
const int CRYPTO_DRONE_HEALTH_PROJECTILE = 50
const float CRYPTO_DRONE_STICK_RANGE = 670.0


const vector CRYPTO_DRONE_HULL_TRACE_MIN	= <-14, -14, 0>
const vector CRYPTO_DRONE_HULL_TRACE_MAX	= <14, 14, 14>

const asset CRYPTO_DRONE_SIGHTBEAM_FX = $"P_drone_scan_SML_no_streaks" 


const bool CRYPTO_DRONE_USE_SONAR_FX = false



const string CRYPTO_SCAN_DEBUFF_STOP		= "crypto_scan_debuff_stop"
const float CRYPTO_CLOAK_SHIMMER_DELAY 		= 1.5
const float CRYPTO_CLOAK_SHIMMER_DISTANCE 	= 20
const asset CRYPTO_CLOAK_FLICKER_FX 		= $"P_crypto_flicker"

global const string CRYPTO_DRONE_WEAPON_CLASSNAME = "mp_ability_crypto_drone"
global const string CRYPTO_DRONE_SCRIPTNAME = "crypto_camera"
global const string CRYPTO_DRONE_TARGETNAME = "drone_no_minimap_object"

global const string DISABLE_WAYPOINT_SCRIPTNAME = "device_disable_waypoint"


global const string CRYPTO_DRONE_DEPLOY_FINISHED_SIGNAL = "CryptoDroneDeployFinished"
const string DRONE_ZAP_WEAPON = "mp_weapon_drone_zap"
const string CRYPTO_ZAP_COOLDOWN_END_TIME_NETVAR = "CryptoZapEndTime"
const float DRONE_ZAP_EMP_DURATION = 1.0
const int MAX_DRONES_IN_WORLD = 2
const float FIRE_POS_OFFSET = -15
const string DRONE_BATTERY_LOW_SOUND = "Crypto_Tactical_Drone_Battery_Low_1p"
const string DRONE_ZAP_COOLDOWN_REFRESHED_SOUND = "Crypto_Tactical_Drone_Mark_Shot_Cooldown_Refreshed_1p"
int DRONEZAP_1P_SCREEN_FX_ID
const asset CRYPTO_1P_DRONE_ZAP_MUZZLE_FLASH = $"P_crypto_drone_zapscan_muzzleflash_fp"

























const float CRYPTO_DRONE_RING_DMG_FRAC = 0.1
array<float> ringStageDroneDamageTable = [
	 0.10, 
	 0.10,
	 0.10,
	 0.15,
	 0.15,
	 0.20,
	 0.25, 
	 0.25,
	 0.25,
]

struct
{

		var            cameraRui
		var            cameraCircleStatusRui
		var            cryptoAnimatedTacticalRui

		var 			fakePlayerMarkerRui

		array <entity> allDrones
		bool		   isWeaponInPrep


		float          accessInputPressTime = -1.0
		entity         tacticalBatteryDrone
		table<entity, var> droneMarkIconRui

	
	
	





















	float neurolinkRange
	float droneMaxZ = 100000
	int   droneHealth
	bool  ForceExitDroneView = false


	table <entity, bool> zapOnCooldown
	table<entity, entity> cameraViewTransitionPending

	var cryptoViewRui
	var cameraViewRui



	array<entity> allCryptoDrones

	array<bool functionref( entity player )> onEnterDroneViewCallbacks
	array<void functionref( entity player )> onLeaveDroneViewCallbacks
	array<void functionref( entity player )> onRecallDroneCallbacks
} file

struct
{

	float transitionTime = 0.40
	float tossReleaseOffset = 0.65
	float recallDuration = 6.0
	float accessHoldDuration = 0.25
	float screenTransitionExtraTime = 0.65
	float scanFov = 180
	float zapCooldown = 4.0
	float firstTimeDroneZapDelay = 2.0
	float batteryLife = 25.0
	float batteryIdleDrainRate = 1.0
	float batteryMovementDrainPerUnit = 0.0016
	float batteryZapCost = 0.0
	float zapRecallPauseDuration = 0.0
	float drone2dSpeed = 750.0
	float droneVertSpeed = 400.0
	float drone2dAccel = 800.0
	float droneVertAccel = 700.0
	float droneDecel = 1500.0
	float droneMarkTime = 8.0
	float droneMarkUpgradeIncreasedBy = 4.0
	float batteryUpgradeExtension = 10.0
	float projectileDistance = 3500











} tuning

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INITS___________________________(){}
#endif
void function MpAbilityCryptoDrone_Init()
{
	PrecacheModel( CRYPTO_CAMERA_MODEL )

	RegisterTuningStruct( "tuning", "crypto_drone_" )

	PrecacheParticleSystem( CRYPTO_CLOAK_FX )
	PrecacheParticleSystem( CAMERA_FX )
	PrecacheParticleSystem( CAMERA_EXPLOSION_FX )
	PrecacheParticleSystem( CAMERA_MAX_RANGE_SCREEN_FX )
	PrecacheParticleSystem( VISOR_FX_3P )
	PrecacheParticleSystem( DRONE_RECALL_START_FX_3P )
	PrecacheParticleSystem( DRONE_RECALL_END_FX_3P )
	PrecacheParticleSystem( SCREEN_FX )
	PrecacheParticleSystem( SCREEN_FAST_FX )
	PrecacheParticleSystem( CAMERA_HIT_FX )
	PrecacheParticleSystem( CAMERA_HIT_ENEMY_FX )
	PrecacheParticleSystem( CRYPTO_DRONE_SIGHTBEAM_FX )
	PrecacheParticleSystem( CRYPTO_CLOAK_FLICKER_FX )

	PrecacheScriptString( CRYPTO_DRONE_WEAPON_CLASSNAME )
	PrecacheScriptString( CRYPTO_DRONE_SCRIPTNAME )
	PrecacheScriptString( CRYPTO_DRONE_TARGETNAME )

	Remote_RegisterServerFunction( "ClientCallback_AttemptDroneRecall" )

	RegisterNetworkedVariable( "cameraNearbyEnemySquads", SNDC_PLAYER_EXCLUSIVE, SNVT_INT, 0 )


	PrecacheParticleSystem( DRONE_SCAN_LINES_FRIENDLY )
	PrecacheParticleSystem( DRONE_SCAN_LINES_ENEMY )
	DRONEZAP_1P_SCREEN_FX_ID = PrecacheParticleSystem( CRYPTO_1P_DRONE_ZAP_MUZZLE_FLASH )
	RegisterSignal( "StartForceRecall" )
	RegisterSignal( CRYPTO_DRONE_DEPLOY_FINISHED_SIGNAL )
	PrecacheWeapon( DRONE_ZAP_WEAPON )
	RegisterNetworkedVariable( CRYPTO_ZAP_COOLDOWN_END_TIME_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_TIME, -1.0 )
	Remote_RegisterClientFunction( "ServerToClient_CryptoDroneZapFX", "typed_entity", "player" )
	Remote_RegisterClientFunction( "ServerToClient_CryptoScreenTransition", "entity" )
	Remote_RegisterClientFunction( "ServerToClient_CryptoScreenTransitionCanceled", "entity" )
	Remote_RegisterClientFunction( "ServerCallback_CreateMarkedByDroneRui", "entity" )


	RegisterSignal( "OnCryptoPassiveChanged" )
	RegisterSignal( "CryptoDroneAccessTransitionCancelled" )
	AddCallback_OnRecallDrone( TwoStepUlt_CryptoRecallDestroy )
	AddCallback_OnRecallDrone( CryptoDrone_DestroyInWorldRui )



















		RegisterSignal( "StopUpdatingCameraRui" )
		RegisterSignal( "CameraViewEnd" )
		RegisterSignal( "CameraViewStart" )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.crypto_camera_is_recalling, Camera_OnBeginRecall )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.crypto_camera_is_recalling, Camera_OnEndRecall )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.camera_view, Camera_OnBeginView )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.camera_view, Camera_OnEndView )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.crypto_has_camera, Camera_OnCreate )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.crypto_has_camera, Camera_OnDestroy )
		AddCreateCallback( "player_vehicle", CryptoDrone_OnPropScriptCreated )
		AddDestroyCallback( "player_vehicle", CryptoDrone_OnPropScriptDestroyed )
		AddCallback_OnViewPlayerChanged( CryptoDrone_OnViewPlayerChanged )

		RegisterConCommandTriggeredCallback( "+scriptCommand5", AttemptDroneRecall )
		AddCallback_CreatePlayerPassiveRui( CreateCryptoAnimatedTacticalRui )
		AddCallback_DestroyPlayerPassiveRui( DestroyCryptoAnimatedTacticalRui )
		AddCallback_OnWeaponStatusUpdate( CryptoDrone_WeaponStatusCheck )

		AddCallback_OnPlayerLifeStateChanged( CryptoDrone_OnLifeStateChanged )
		AddCallback_CreatePlayerPassiveRui( CreateCameraCircleStatusRui )
		AddCallback_DestroyPlayerPassiveRui( DestroyCameraCircleStatusRui )

		RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.CRYPTO_DRONE, MINIMAP_OBJECT_RUI, MinimapPackage_CryptoDrone, FULLMAP_OBJECT_RUI, MinimapPackage_CryptoDrone )

		Remote_RegisterClientFunction( "ServerToClient_CryptoCloakFlicker_Activate", "entity" )

	if ( AutoReloadWhileInCryptoDroneCameraView() )
		Remote_RegisterClientFunction( "ServerToClient_CryptoDroneAutoReloadDone", "entity" )

	file.neurolinkRange = GetCurrentPlaylistVarFloat( "crypto_neurolink_range", EMP_RANGE )
	RegisterSignal( "Crypto_Immediate_Camera_Access_Confirmed" )
	RegisterSignal( "Crypto_StopSendPointThink" )
	file.droneHealth = GetCurrentPlaylistVarInt( "crypto_drone_health", CRYPTO_DRONE_HEALTH_PROJECTILE )












	RegisterSignal( CRYPTO_SCAN_DEBUFF_STOP )
}





















































































void function CryptoDrone_OnWeaponActivate( entity weapon )
{

	entity player = weapon.GetOwner()
	if( !IsValid( player ) )
		return

	if( player == GetLocalViewPlayer() )
	{
		file.isWeaponInPrep = false
	}

}


bool function CryptoDrone_HasBattery()
{
	return GetCurrentPlaylistVarBool( "drone_has_battery", true )
}

bool function CryptoDrone_IsDeployPending( entity player )
{
	entity tacticalWeapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
	return IsValid( tacticalWeapon ) && tacticalWeapon.GetScriptInt1() == 1
}

void function CryptoDrone_DeployPendingThink( entity weapon )
{
	Signal( weapon, CRYPTO_DRONE_DEPLOY_FINISHED_SIGNAL )

	EndSignal( weapon, "OnDestroy" )
	EndSignal( weapon, CRYPTO_DRONE_DEPLOY_FINISHED_SIGNAL )

	weapon.SetScriptInt1( 1 )

	OnThreadEnd(
		function() : ( weapon )
		{
			if ( IsValid( weapon ) )
			{
				weapon.SetScriptInt1( 0 )
			}
		}
	)

	WaitForever()
}

void function CryptoDrone_EnableBattery( entity camera )
{











}


bool function CryptoDrone_OnWeaponAttemptOffhandSwitch( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if( !IsValid( player ) )
		return false

	if ( IsPlayerInCryptoDroneCameraView( player ) )
		return false


	if ( player in file.cameraViewTransitionPending )
		return false


	if ( StatusEffect_HasSeverity( player, eStatusEffect.script_helper ) )
		return false

	if ( StatusEffect_HasSeverity( player, eStatusEffect.crypto_camera_is_recalling ) )
		return false


	if ( !PlayerCanUseCamera( player, false ) )
		return false



	if ( InPrediction() && file.accessInputPressTime < 0.0 )
		file.accessInputPressTime = Time()



	Holospray_DisableForTime( player, 2.0 )
	return true
}

void function CryptoDrone_OnWeaponTossPrep( entity weapon, WeaponTossPrepParams prepParams )
{
	entity player = weapon.GetOwner()








	float accessInputPressTime = -1.0




	if ( InPrediction() )





	{


		accessInputPressTime = file.accessInputPressTime
		file.accessInputPressTime = -1.0



		weapon.AddMod( "crypto_drone_access" )







	}


	if( player == GetLocalViewPlayer() )
	{
		file.isWeaponInPrep = true
	}


	if ( !StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera ) && !StatusEffect_HasSeverity( player, eStatusEffect.camera_view ) )
	{


		if ( InPrediction() )
		{
			thread CryptoDrone_WeaponInputThink( player, weapon, accessInputPressTime )
		}




	}

	if ( !weapon.HasMod( "crypto_has_camera" ) )
	{
		weapon.EmitWeaponSound_1p3p( "Crypto_Tactical_Drone_Deploy_1p", "Crypto_Tactical_Drone_Deploy_3p" )
	}
}


var function CryptoDrone_OnWeaponToss( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()
	int returnValue = 0

	if( player == GetLocalViewPlayer() )
	{
		file.isWeaponInPrep = false
	}


	Signal( player, "Crypto_Immediate_Camera_Access_Confirmed" )


	if ( !IsValid( player.p.cryptoActiveCamera ) )



	{
		CryptoDrone_DeployCamera( weapon, attackParams, Drone_GetDeployableCameraThrowPower( player ) )
		Signal( player, "Crypto_StopSendPointThink" )









		returnValue = -1
	}
	else if ( weapon.HasMod( "crypto_drone_access" ) )
	{
		returnValue = -1
	}










	TwoStepUltUI_ChangeCustomDeployText( "#EMP_ACTIVE_DRONE_PC")
	TwoStepUltUI_ChangeCustomDeployTextController( "#EMP_ACTIVE_DRONE_CONTROLLER")




	return returnValue
}


var function CryptoDrone_OnWeaponTossCancel( entity weapon, WeaponPrimaryAttackParams attackParams )
{









	return 0
}












var function CryptoDrone_OnWeaponTossReleaseAnimEvent( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()
	PlayerUsedOffhand( player, weapon )

	if ( StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera ) && !StatusEffect_HasSeverity( player, eStatusEffect.camera_view ) )
	{


		file.cameraViewTransitionPending[player] <- player.p.cryptoActiveCamera





















		return 0
	}


	int ammoReq = weapon.GetAmmoPerShot()
	if ( !weapon.HasMod( "crypto_has_camera" ) )
	{
		weapon.EmitWeaponSound_1p3p( "null_remove_soundhook", "null_remove_soundhook" )




	}




}

void function CryptoDrone_OnWeaponRegenEnd( entity weapon )
{
	entity player = weapon.GetOwner()
	if ( !StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera ) )
		thread CryptoDrone_TestSendPoint_Think( player )







}


void function CryptoDrone_OnClientAnimEvent( entity weapon, string name )
{
	if ( name != "screen_transition" )
		return

	entity localViewPlayer = GetLocalViewPlayer()
	if ( !IsValid( localViewPlayer ) )
		return

	entity weaponOwner = weapon.GetWeaponOwner()
	if ( weaponOwner != localViewPlayer )
		return




}


void function ServerToClient_CryptoScreenTransition( entity player )
{
	entity localViewPlayer = GetLocalViewPlayer()
	if ( !IsValid( localViewPlayer ) )
		return

	if ( player != localViewPlayer )
		return

	file.cameraViewTransitionPending[player] <- player.p.cryptoActiveCamera
	entity tactical = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
	if ( IsValid( tactical ) )
	{
		thread PlayScreenTransition( player, tactical, true, !IsValid( player.p.cryptoActiveCamera ) )
	}
}

void function ServerToClient_CryptoScreenTransitionCanceled( entity player )
{
	Signal( player, "CryptoDroneAccessTransitionCancelled" )
	if ( player in file.cameraViewTransitionPending )
	{
		delete file.cameraViewTransitionPending[player]
	}
}



#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________DRONE_MANAGEMENT___________________________(){}
#endif


























































float function Drone_GetDeployableCameraThrowPower( entity player )
{
	float throwPower = DEPLOYABLE_CAMERA_THROW_POWER
	
	

	return throwPower
}




















void function Crypto_TryPlayScreenTransition( entity player, entity weapon, bool playFastTransition )
{
	if ( weapon.HasMod( "crypto_drone_access" ) )
		thread PlayScreenTransition( player, weapon, playFastTransition )
}

void function PlayScreenTransition( entity player, entity weapon, bool playFastTransition, bool allowWithoutDrone = false )
{
	if ( !IsValid( player ) || !IsValid( weapon ) )
		return

	entity drone = CryptoDrone_GetPlayerDrone( player )

	if ( !allowWithoutDrone && !IsValid( drone ) )
		return

	EndSignal( player, "OnDeath", "OnDestroy" )
	EndSignal( weapon, "OnDeath", "OnDestroy" )
	if ( IsValid( drone ) )
	{
		EndSignal( drone, "OnDeath", "OnDestroy" )
	}


	EndSignal( player, "CryptoDroneAccessTransitionCancelled" )


	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	
	int systemIndex = playFastTransition ? GetParticleSystemIndex( SCREEN_FAST_FX ) : GetParticleSystemIndex( SCREEN_FX )
	int fxID1       = StartParticleEffectOnEntity( player, systemIndex, FX_PATTACH_POINT_FOLLOW, cockpit.LookupAttachment( "CAMERA" ) )
	EffectSetIsWithCockpit( fxID1, true )


	var transitionRui




















	float endTime = Time() + tuning.transitionTime

	endTime += tuning.screenTransitionExtraTime


	
	OnThreadEnd(
		function() : ( player, drone, allowWithoutDrone, fxID1, transitionRui, endTime )
		{

			if ( allowWithoutDrone && ( player in file.cameraViewTransitionPending ) && file.cameraViewTransitionPending[player] == drone )
			{
				delete file.cameraViewTransitionPending[player]
			}


			if ( IsValid( player ) && IsAlive( player ) )
			{
				if ( EffectDoesExist( fxID1 ) )
				{
					if( Time() < endTime )
					{
						EffectStop( fxID1, true, false )
					}
					else
					{
						EffectStop( fxID1, false, true )
					}
				}
			}





			if ( IsValid( file.cameraRui ) )
				RuiSetBool( file.cameraRui, "inTransition", false )

			if ( IsValid( file.cameraCircleStatusRui ) )
				RuiSetBool( file.cameraCircleStatusRui, "isVisible", true )

			if ( IsValid( file.cryptoAnimatedTacticalRui ) )
				RuiSetBool( file.cryptoAnimatedTacticalRui, "inTransition", false )
		}
	)

	bool hasCancelledPrep = player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon && file.isWeaponInPrep
	while( Time() < endTime && !hasCancelledPrep)
	{
		if ( IsValid( file.cameraRui ) )
			RuiSetBool( file.cameraRui, "inTransition", true )
		if ( IsValid( file.cameraCircleStatusRui ) )
			RuiSetBool( file.cameraCircleStatusRui, "isVisible", false )
		WaitFrame()
		hasCancelledPrep = player.GetActiveWeapon( eActiveInventorySlot.mainHand ) != weapon && file.isWeaponInPrep
	}
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CAMERA___________________________(){}
#endif


void function AttemptDroneRecall( entity player )
{
	if ( !TryCharacterButtonCommonReadyChecks( player ) )
		return

	
	if ( IsControllerModeActive() )
	{
		if ( TryOnscreenPromptFunction( player, "quickchat" ) )
			return
	}

	Remote_ServerCallFunction( "ClientCallback_AttemptDroneRecall" )
}




void function TwoStepUlt_FinishedRecall( entity player )
{
	if ( !IsValid( player ) )
		return

	if ( player != GetLocalClientPlayer() || !IsLocalViewPlayer( player ) )
		return

	entity ultWeapon = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )
	bool ultReady = IsValid( ultWeapon ) && ultWeapon.GetWeaponPrimaryClipCount() == ultWeapon.GetWeaponPrimaryClipCountMax()

	if ( !ultReady )
		return

#if SUPPORTS_COMPACT_UI
	if ( IsUsingCompactUILayout() )
		return
#endif


	TwoStepUltData data
	bool isDroneDeployed = StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera )
	data.customDeployText = "#DEPLOY_AND_EMP_DRONE_PC"
	data.customDeployTextController = "#DEPLOY_AND_EMP_DRONE_CONTROLLER"
	data.sortKey = 0
	data.fadeInTime = 0.1
	data.fadeOutTime = 0.1
	data.containerResize = 0.815
	TwoStepUlt_CreateRui( data )

}

void function TwoStepUlt_CryptoRecallDestroy( entity player )
{

	if ( TwoStepUltUI_IsActive() && TwoStepUltUI_IsEnabled() )
	{
		thread TwoStepUlt_DestroyRui()
	}

}

void function CryptoDrone_DestroyInWorldRui( entity player )
{
	if ( file.cryptoViewRui != null )
	{
		RuiDestroyIfAlive( file.cryptoViewRui )
		file.cryptoViewRui = null
	}

	if ( file.cameraViewRui != null )
	{
		RuiDestroyIfAlive( file.cameraViewRui )
		file.cameraViewRui = null
	}
}
































































entity function CryptoDrone_DeployCamera( entity weapon, WeaponPrimaryAttackParams attackParams, float throwPower, vector ornull angularVelocity = null, bool clientPredicted = true )
{

		if ( !clientPredicted || !weapon.ShouldPredictProjectiles() )
			return null


	entity player = weapon.GetWeaponOwner()
	vector angles   = VectorToAngles( attackParams.dir )
	entity deployable = ThrowDeployable( weapon, attackParams, throwPower, CryptoDrone_CameraImpact, CryptoDrone_CameraImpact, <0,0,0>, -1, clientPredicted )

	if ( deployable )
	{
		deployable.SetAngles( <0, angles.y - 180, 0> )
		deployable.kv.collisionGroup = TRACE_COLLISION_GROUP_PLAYER





























	}
	else
	{





	}

	return deployable
}

















































































































































































bool function DroneTargeting_HasLOSToPlayer( entity trap, entity player, float maxDist )
{
	vector startOrigin = trap.GetOrigin() + trap.GetUpVector() * FIRE_POS_OFFSET
	int traceMask    = TRACE_MASK_BLOCKLOS  | CONTENTS_WINDOW_NOCOLLIDE | CONTENTS_WINDOW

	if( DistanceSqr( startOrigin, player.GetOrigin() ) > maxDist*maxDist )
		return false

	array<entity> ignoreEnts = GetPlayerArray_AliveConnected()
	ignoreEnts.append( trap )

	return IsEntityVisibleFromPoint( player, startOrigin, ignoreEnts, traceMask )
}




void function CryptoDrone_CameraImpact( entity projectile, DeployableCollisionParams collisionParams )
{
	if( GetCurrentPlaylistVarBool( "crypto_drone_spawn_at_origin_defensive_fix", true ) )
	{
		thread CryptoDrone_CameraImpact_Thread( projectile, collisionParams )
	}
	else
	{




















		projectile.SetVelocity( <0, 0, 0> )
	}
}

void function CryptoDrone_CameraImpact_Thread( entity projectile, DeployableCollisionParams collisionParams )
{
	Assert( IsNewThread(), "Must be threaded off" )

	if ( !IsValid( projectile ) )
		return

	projectile.EndSignal( "OnDestroy" )
	projectile.EndSignal( "OnDeath" )

	projectile.SetVelocity( <0, 0, 0> )























































}


















bool function CryptoDrone_WeaponInputCheck( entity player, entity weapon )
{
	if ( !IsValid( player ) || !IsValid( weapon ) )
		return false

	return player.IsInputCommandHeld( IN_OFFHAND1 )
}



































































































































void function CryptoDrone_WeaponInputThink( entity player, entity weapon, float accessInputPressTime = -1.0 )
{
	Signal( player, "Crypto_Immediate_Camera_Access_Confirmed" )
	EndSignal( player, "Crypto_Immediate_Camera_Access_Confirmed" )

	if ( !IsValid( player ) || !IsValid( weapon ) )
		return

	EndSignal( player, "OnDestroy" )
	EndSignal( weapon, "OnDestroy" )


	float holdStartTime = accessInputPressTime >= 0.0 ? accessInputPressTime : Time()
	float holdEndTime = holdStartTime + tuning.accessHoldDuration
	while ( player.IsInputCommandHeld( IN_OFFHAND1 ) && weapon.HasMod( "crypto_drone_access" ) && Time() < holdEndTime )
		WaitFrame()

	if ( weapon.HasMod( "crypto_drone_access" ) && !player.IsInputCommandHeld( IN_OFFHAND1 ) && Time() < holdEndTime )






	{

		if ( InPrediction() )

			weapon.RemoveMod( "crypto_drone_access" )
	}
}






































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































void function AddCallback_OnEnterDroneView( bool functionref( entity player ) cb )
{
	Assert( !file.onEnterDroneViewCallbacks.contains( cb ) )
	file.onEnterDroneViewCallbacks.append( cb )
}

void function RemoveCallback_OnEnterDroneView( bool functionref( entity player ) cb )
{
	Assert( file.onEnterDroneViewCallbacks.contains( cb ) )
	file.onEnterDroneViewCallbacks.removebyvalue( cb )
}

void function AddCallback_OnLeaveDroneView( void functionref( entity player ) cb )
{
	Assert( !file.onLeaveDroneViewCallbacks.contains( cb ) )
	file.onLeaveDroneViewCallbacks.append( cb )
}

void function RemoveCallback_OnLeaveDroneView( void functionref( entity player ) cb )
{
	Assert( file.onLeaveDroneViewCallbacks.contains( cb ) )
	file.onLeaveDroneViewCallbacks.removebyvalue( cb )
}

void function AddCallback_OnRecallDrone( void functionref( entity player ) cb )
{
	Assert( !file.onRecallDroneCallbacks.contains( cb ) )
	file.onRecallDroneCallbacks.append( cb )
}


void function RemoveCallback_OnRecallDrone( void functionref( entity player ) cb )
{
	Assert( file.onRecallDroneCallbacks.contains( cb ) )
	file.onRecallDroneCallbacks.removebyvalue( cb )
}



void function Camera_OnCreate( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return


	if ( RuiIsAlive( file.cryptoAnimatedTacticalRui ) )
		RuiSetBool( file.cryptoAnimatedTacticalRui, "hideBattery", false )


	thread TempUpdateRuiDistance( player )
}

void function Camera_OnDestroy( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	player.Signal( "StopUpdatingCameraRui" )

	if ( IsValid( file.cryptoAnimatedTacticalRui ) )
	{
		RuiSetFloat( file.cryptoAnimatedTacticalRui, "loopStartTime", Time() )
		RuiSetFloat( file.cryptoAnimatedTacticalRui, "recallTransitionEndTime", Time() + 0.66 )
		RuiSetFloat( file.cryptoAnimatedTacticalRui, "distanceToCrypto", 0 )
	}
}

void function Camera_OnBeginView( entity player, int statusEffect, bool actuallyChanged )
{

	if ( player in file.cameraViewTransitionPending )
		delete file.cameraViewTransitionPending[player]


	thread Camera_OnBeginView_Think( player, statusEffect, actuallyChanged )
}


void function ServerToClient_CryptoDroneZapFX( entity player )
{
	if ( !IsValid( player ) || player != GetLocalViewPlayer() || !IsPlayerInCryptoDroneCameraView( player ) )
		return

	thread CryptoDrone_PlayZapFX_Thread( player )
}

void function CryptoDrone_PlayZapFX_Thread( entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy", "CameraViewEnd" )
	EndSignal( clGlobal.signalDummy, "ViewPlayerChanged" )

	int fxHandle = StartParticleEffectOnEntityWithPos( player, DRONEZAP_1P_SCREEN_FX_ID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, player.EyePosition(), <0, 0, 0> )
	EffectSetIsWithCockpit( fxHandle, true )

	OnThreadEnd(
		function() : ( fxHandle )
		{
			if ( EffectDoesExist( fxHandle ) )
			{
				EffectStop( fxHandle, false, true )
			}
		}
	)

	wait 0.2
}


void function Camera_OnBeginView_Think( entity player, int statusEffect, bool actuallyChanged )
{
	if ( !IsValid( player ) || player != GetLocalViewPlayer() )
		return

	EndSignal( player, "OnDeath", "OnDestroy", "CameraViewEnd" )
	EndSignal( clGlobal.signalDummy, "ViewPlayerChanged" )

	foreach ( bool functionref( entity ) cb in file.onEnterDroneViewCallbacks )
	{
		if ( !cb( player ) )
			return
	}

	entity activeCamera
	while ( !IsValid( activeCamera ) )
	{
		activeCamera = GetActiveDrone( player )

		if( IsValid( activeCamera ) )
		{
			break
		}

		WaitFrame()
	}


	Signal( activeCamera, "CameraViewStart" )

	
	

	
	
	


	file.cameraRui = CreateFullscreenRui( $"ui/camera_view.rpak" )
	RuiTrackFloat( file.cameraRui, "empFrac", player, RUI_TRACK_STATUS_EFFECT_SEVERITY, eStatusEffect.crypto_camera_is_emp )

	entity statusEffectEntity = GetStatusEffectEntity( player, activeCamera )
	RuiTrackFloat( file.cameraRui, "recallFrac", statusEffectEntity, RUI_TRACK_STATUS_EFFECT_SEVERITY, eStatusEffect.crypto_camera_is_recalling )

	RuiTrackFloat( file.cameraRui, "beaconFrac", player, RUI_TRACK_STATUS_EFFECT_SEVERITY, eStatusEffect.crypto_beacon_scan )

		
		RuiSetBool( file.cameraRui, "droneHealth", true )
		RuiTrackFloat( file.cameraRui, "playerHealthFrac", activeCamera, RUI_TRACK_HEALTH )





	RuiTrackFloat3( file.cameraRui, "playerAngles", player, RUI_TRACK_CAMANGLES_FOLLOW )
	RuiTrackFloat3( file.cameraRui, "playerOrigin", player, RUI_TRACK_ABSORIGIN_FOLLOW )
	RuiSetFloat( file.cameraRui, "shieldSegments", float( player.GetShieldHealthMax() / 25 ) )
	RuiSetBool( file.cameraRui, "isVisible", !Fullmap_IsVisible() )
	


	RuiTrackFloat( file.cameraRui, "zapCooldownEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( CRYPTO_ZAP_COOLDOWN_END_TIME_NETVAR ) )
	if( CryptoDrone_HasBattery() )
	{
		RuiTrackFloat( file.cameraRui, "batteryFrac", activeCamera, RUI_TRACK_CRYPTO_DRONE_BATTERY_FRACTION )
	}


	ChangeHUDVisibilityWhenInCryptoDrone( true )


		Minimap_SetSizeScale( 0.7 )
		Minimap_SetMasterTint( < .21, .79, .34 > )
		Minimap_SetOffset( 0.01, 0.022 )
		if ( GetCompassRui() != null )
			RuiSetBool( GetCompassRui(), "isVisible", false )

		file.fakePlayerMarkerRui = Minimap_AddIconAtPosition( player.GetOrigin(), player.GetAngles(), $"rui/hud/minimap/compass_icon_player", 1.0, GetPlayerInfoColor( player ) / 255.0 )
		Minimap_StartTrackVehicleData( activeCamera )


	entity offhandWeapon = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )
	if ( IsValid( offhandWeapon ) )
	{
		RuiTrackFloat( file.cameraRui, "clipAmmoFrac", offhandWeapon, RUI_TRACK_WEAPON_CLIP_AMMO_FRACTION )
		RuiSetFloat( file.cameraRui, "refillRate", offhandWeapon.GetWeaponSettingFloat( eWeaponVar.regen_ammo_refill_rate ) )
	}

	if( IsValid( activeCamera ) )
	{
		thread TrackControllerInputStrings( player, activeCamera )
	}











	ClGameState_SetHasScreenBorder( true )

	HideLootPrompts()

	

	thread CameraView_CreateHUDMarker( player )
}

void function TrackControllerInputStrings( entity player, entity activeCamera )
{
	EndSignal( player, "OnDeath", "OnDestroy", "CameraViewEnd" )
	EndSignal( activeCamera, "OnDestroy", "CameraViewStart" )

	while( true )
	{
		if ( IsControllerModeActive() )
		{
			RuiSetString( file.cameraRui, "ultimateHint", "#EMP_HIT_FOR_CONTROLLER" )
		}
		else
		{
			RuiSetString( file.cameraRui, "ultimateHint", "#WPN_CAMERA_EMP" )
		}

		WaitFrame()
	}
}


void function CryptoDrone_BindTacticalBatteryRui( entity drone )
{
	entity player = GetLocalViewPlayer()
	if ( !CryptoDrone_HasBattery() || !IsValid( player ) || !IsValid( drone ) || drone.GetOwner() != player || !RuiIsAlive( file.cryptoAnimatedTacticalRui ) )
		return

	file.tacticalBatteryDrone = drone
	RuiTrackFloat( file.cryptoAnimatedTacticalRui, "batteryFrac", drone, RUI_TRACK_CRYPTO_DRONE_BATTERY_FRACTION )
	RuiSetBool( file.cryptoAnimatedTacticalRui, "hideBattery", true )
	if ( StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera ) )
		RuiSetBool( file.cryptoAnimatedTacticalRui, "hideBattery", false )
}


void function UpdateCameraVisibility()
{
	if ( file.cameraRui != null )
	{
		RuiSetBool( file.cameraRui, "isVisible", !Fullmap_IsVisible() )
	}
	if ( file.cameraCircleStatusRui != null )
	{
		bool isVisible = !Fullmap_IsVisible() && file.cameraRui != null
		RuiSetBool( file.cameraCircleStatusRui, "isVisible", isVisible )
	}
}

void function Camera_OnEndView( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	player.Signal( "CameraViewEnd" )

	foreach ( void functionref( entity ) cb in file.onLeaveDroneViewCallbacks )
		cb( player )

	if ( IsValid( file.cameraCircleStatusRui ) )
		RuiSetBool( file.cameraCircleStatusRui, "isVisible", false )

	ClGameState_SetHasScreenBorder( false )


		Minimap_SetSizeScale( 1.0 )
		Minimap_SetMasterTint( < 1.0, 1.0, 1.0 > )
		Minimap_SetOffset( 0.0, 0.0 )
		if ( GetCompassRui() != null )
			RuiSetBool( GetCompassRui(), "isVisible", true )

		entity drone = CryptoDrone_GetPlayerDrone( player )





		
		

		
		
		

		if ( file.fakePlayerMarkerRui != null )
		{
			Minimap_CommonCleanup( file.fakePlayerMarkerRui )
			file.fakePlayerMarkerRui = null
		}
		Minimap_StopTrackVehicleData()


	

	if ( file.cameraRui != null )
	{
		RuiDestroyIfAlive( file.cameraRui )
		file.cameraRui = null
		if ( file.cryptoAnimatedTacticalRui != null )
			ChangeHUDVisibilityWhenInCryptoDrone(false)
	}
}

void function Camera_OnBeginRecall( entity player, int statusEffect, bool actuallyChanged )
{
	foreach ( void functionref( entity ) cb in file.onRecallDroneCallbacks )
		cb( player )
}


void function Camera_OnEndRecall( entity player, int statusEffect, bool actuallyChanged )
{

	TwoStepUlt_FinishedRecall( player )

}



void function TempUpdateRuiDistance( entity player )
{
	EndSignal( player,  "OnDestroy", "StopUpdatingCameraRui" )

	entity activeCamera
	while( !IsValid( activeCamera ) )
	{
		array<entity> cameras = GetEntArrayByScriptName( CRYPTO_DRONE_SCRIPTNAME )
		foreach ( camera in cameras )
		{
			if ( camera.GetOwner() == player )
			{
				activeCamera = camera
				break
			}
		}

		WaitFrame()
	}

	EndSignal( activeCamera, "OnDestroy" )
	OnThreadEnd(
		function() : ( activeCamera )
		{
			if ( EffectDoesExist( activeCamera.e.cameraMaxRangeFXHandle ) )
				EffectStop( activeCamera.e.cameraMaxRangeFXHandle, true, false )
		}
	)
	bool outOfRange          = false
	bool inWarningRange      = false
	bool useInputWasDownLast = player.IsUserCommandButtonHeld( IN_USE )
	while( true )
	{
		if( IsValid( activeCamera ) )
		{
			bool useInputIsDown  = player.IsUserCommandButtonHeld( IN_USE )
			bool useInputPressed = (useInputIsDown && !useInputWasDownLast)
			useInputWasDownLast = useInputIsDown

			bool flightModeInputIsHeld = player.IsUserCommandButtonHeld( IN_ZOOM | IN_ZOOM_TOGGLE )

			float distanceToCrypto = Distance( player.GetOrigin(), activeCamera.GetOrigin() )
			inWarningRange = distanceToCrypto > WARNING_RANGE || activeCamera.GetOrigin().z > file.droneMaxZ - 400.0
			if ( activeCamera.e.cameraMaxRangeFXHandle > -1 && (!inWarningRange || !IsValid( file.cameraRui )) ) 
			{
				if ( EffectDoesExist( activeCamera.e.cameraMaxRangeFXHandle ) )
					EffectStop( activeCamera.e.cameraMaxRangeFXHandle, true, false )
				activeCamera.e.cameraMaxRangeFXHandle = -1
			}
			if ( IsValid( file.cameraRui ) )
			{
				if ( inWarningRange )
				{
					if ( activeCamera.e.cameraMaxRangeFXHandle == -1 )
					{
						entity cockpit = player.GetCockpit()
						if ( IsValid( cockpit ) )
						{
							activeCamera.e.cameraMaxRangeFXHandle = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( CAMERA_MAX_RANGE_SCREEN_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
							EffectSetIsWithCockpit( activeCamera.e.cameraMaxRangeFXHandle, true )
						}
					}
					outOfRange = distanceToCrypto > MAX_FLIGHT_RANGE || activeCamera.GetOrigin().z > file.droneMaxZ
					if ( EffectDoesExist( activeCamera.e.cameraMaxRangeFXHandle ) )
					{
						if ( outOfRange )
							EffectSetControlPointVector( activeCamera.e.cameraMaxRangeFXHandle, 1, <1, 0, 0> )
						else
							EffectSetControlPointVector( activeCamera.e.cameraMaxRangeFXHandle, 1, <0.1, 0, 0> )
					}
				}
				float distanceToTarget = Distance( player.GetCrosshairTraceEndPos(), activeCamera.GetOrigin() )
				RuiSetFloat( file.cameraRui, "crossDist", distanceToTarget )
				string targetString = ""
				TraceResults trace  = TraceLineHighDetail( player.EyePosition(), player.EyePosition() + player.GetPlayerOrNPCViewVector() * 300, [player, activeCamera], TRACE_MASK_SHOT | TRACE_MASK_BLOCKLOS, TRACE_COLLISION_GROUP_NONE )
				if ( IsValid( trace.hitEnt ) )
				{
					entity isLootBin = GetLootBinForHitEnt( trace.hitEnt )
					entity isAirdrop = GetAirdropForHitEnt( trace.hitEnt )
					entity parentEnt = trace.hitEnt.GetParent()
					if ( IsDoor( trace.hitEnt ) && DroneCanOpenDoor( activeCamera,  trace.hitEnt ) )
					{
						targetString = "#CAMERA_INTERACT_DOOR"
					}
					else if ( IsValid( parentEnt ) && IsDoor( parentEnt ) && DroneCanOpenDoor( activeCamera, parentEnt ) )
					{
						targetString = "#CAMERA_INTERACT_DOOR"
					}
					else if ( trace.hitEnt.GetScriptName() == PASSIVE_REINFORCE_REBUILT_DOOR_SCRIPT_NAME && IsReinforced( trace.hitEnt ) && IsFriendlyTeam( activeCamera.GetTeam(), trace.hitEnt.GetTeam() ) )
					{
						targetString = "#ABL_REINFORCE_BREAK_REBUILT"
					}

					else if ( (IsVaultPanel( trace.hitEnt ) || IsVaultPanel( parentEnt )) )
					{
						UniqueVaultData vaultData = GetUniqueVaultData( trace.hitEnt )
						if ( HasVaultKey( player ) )
							targetString = vaultData.hintVaultKeyUse
					}

					else if ( IsValid( isLootBin ) && !LootBin_IsBusy( isLootBin ) && !LootBin_IsFullyOpenedForPlayer( isLootBin, player ) )
					{
						targetString = "#CAMERA_INTERACT_LOOT_BIN"
					}
					else if ( IsValid( isAirdrop ) && !GradeFlagsHas( isAirdrop, eGradeFlags.IS_BUSY ) && !isAirdrop.e.isBusy )
					{
						targetString = "#CAMERA_INTERACT_AIRDROP"
					}
					else if ( trace.hitEnt.GetScriptName() == DEATH_BOX_SCRIPTNAME && ShouldPickupDNAFromDeathBox( trace.hitEnt, player ) )
					{
						if ( trace.hitEnt.GetCustomOwnerName() != "" )
							targetString = Localize( "#CAMERA_INTERACT_DEATHBOX", trace.hitEnt.GetCustomOwnerName() )
						else
							targetString = Localize( "#CAMERA_INTERACT_DEATHBOX", trace.hitEnt.GetOwner().GetPlayerName() )
					}
					else if ( IsRespawnBeacon( trace.hitEnt ) && CountTeammatesWaitingToBeRespawned( player.GetTeam() ) > 0 && trace.hitEnt.e.isBusy == false )
					{

						if ( ReusableBeacon_AreInfiniteRespawnBeaconUsesEnabled() && ReusableBeacon_IsValidReusableMapBeacon( trace.hitEnt ) && !ReusableBeacon_IsBeaconUsable( trace.hitEnt, player.GetTeam() ) )
						{
							targetString = ""
						}
						else

						{
							targetString = "#CAMERA_INTERACT_RESPAWN"
						}
					}
					else if ( IsBunkerLoreScreen( trace.hitEnt ) && !IsBunkerLoreScreenHacked( trace.hitEnt, player ) )
					{
						targetString = "#CAMERA_HOLD_INTERACT_LORE_MESSAGE"
					}
					else if ( SurveyBeacon_IsSurveyBeacon( trace.hitEnt ) || ( IsValid( parentEnt ) && SurveyBeacon_IsSurveyBeacon( parentEnt ) ) )
					{

						entity surveyBeacon = SurveyBeacon_IsSurveyBeacon( trace.hitEnt ) ? trace.hitEnt : parentEnt
						if( ControlPanel_CanUseFunction( player, surveyBeacon, 0 ) )
						{
							if( SurveyBeacon_CanUseFunction( player, surveyBeacon, 0 ) && SurveyBeacon_CanActivate( player, surveyBeacon ) )
							{
								targetString = "#CAMERA_INTERACT_SURVEY_BEACON"
							}
							else
							{
								string scriptName = surveyBeacon.GetScriptName()
								if( scriptName == ENEMY_SURVEY_BEACON_SCRIPTNAME )
								{
									targetString = "#SURVEY_ENEMY_ALREADY_ACTIVE"
								}
								else
								{
									targetString = "#CONTROLLER_SURVEY_TEAM_MESSAGE"
								}
							}
						}









					}












					else if ( trace.hitEnt.GetScriptName() == UPGRADE_CORE_CONSOLE_SCRIPT_NAME && UpgradeCore_CanUseConsole( player, trace.hitEnt ) && GetCurrentPlaylistVarBool( "crypto_drone_harvest", true ) )
					{
						targetString = "#CAMERA_INTERACT_EVO_HARVESTER"
					}

					if ( (targetString != "") && useInputPressed )
						RuiSetGameTime( file.cameraRui, "playerAttemptedUse", Time() )
				}

				RuiSetString( file.cameraRui, "interactHint", targetString )
				RuiSetFloat( file.cameraRui, "distanceToCrypto", distanceToCrypto )
				RuiSetFloat( file.cameraRui, "maxFlightRange", MAX_FLIGHT_RANGE )
				RuiSetFloat( file.cameraRui, "maxZ", file.droneMaxZ )
				RuiSetBool( file.cameraRui, "flightModeInputIsHeld", flightModeInputIsHeld )
				RuiSetFloat3( file.cameraRui, "cameraOrigin", activeCamera.GetOrigin() )

				vector cameraVel   = activeCamera.GetVehicleVelocity()
				vector cameraVel2D = < cameraVel.x, cameraVel.y, 0.0 >
				float cameraSpeed  = Length( cameraVel2D ) / 350.0
				RuiSetFloat( file.cameraRui, "velocityScale", cameraSpeed )
			}
			if ( IsValid( file.cryptoAnimatedTacticalRui ) )
			{
				RuiSetFloat( file.cryptoAnimatedTacticalRui, "distanceToCrypto", distanceToCrypto )
			}
		}
		WaitFrame()
	}
}


bool function PlayerCanUseCamera( entity ownerPlayer, bool needsValidCamera )
{
	if ( ownerPlayer.IsTraversing() )
		return false

	if( PlayerDrone_ShouldSetContextAction() )
	{
		
		if ( ownerPlayer.ContextAction_IsActive() )
			return false
	}
	else
	{
		if ( ownerPlayer.ContextAction_IsActive() && (!ownerPlayer.ContextAction_IsZipline()) )
			return false
	}

	if ( ownerPlayer.Player_IsSkywardLaunching() )
		return false

	if ( ownerPlayer.IsPhaseShifted() )
		return false

	if( Bleedout_IsBleedingOut( ownerPlayer ) )
		return false

	if ( needsValidCamera && !IsValid( ownerPlayer.p.cryptoActiveCamera ) )
		return false


		if ( ownerPlayer.IsDrivingVehicle() )
			return false


	array <entity> activeWeapons = ownerPlayer.GetAllActiveWeapons()
	if ( activeWeapons.len() > 1 )
	{
		entity offhandWeapon = activeWeapons[1]

		if ( IsValid( offhandWeapon ) && offhandWeapon.GetWeaponClassName() == HOLO_PROJECTOR_WEAPON_NAME )
		{
			return false
		}
	}

	return true
}














#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________NEUROLINK___________________________(){}
#endif


































































































































































































































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________HUD___________________________(){}
#endif
void function CryptoDrone_TestSendPoint_Think( entity player )
{
	EndSignal( player, "OnDestroy", "Crypto_StopSendPointThink" )

	OnThreadEnd(
		function() : ( player )
		{
			entity weapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
			bool isPredictedOrServer = InPrediction() && IsFirstTimePredicted()




			if ( isPredictedOrServer )
			{
				if ( IsValid( weapon ) )
					weapon.SetScriptInt0( 0 )
			}
		}
	)

	while ( true )
	{
		
		TraceResults tr = TraceHull( player.EyePosition(), player.EyePosition() + player.GetPlayerOrNPCViewVector() * CRYPTO_DRONE_STICK_RANGE, CRYPTO_DRONE_HULL_TRACE_MIN, CRYPTO_DRONE_HULL_TRACE_MAX, [ player ], TRACE_MASK_NPCSOLID, TRACE_COLLISION_GROUP_PLAYER )
		int pointInRange = tr.fraction < 1.0 ? 1 : 0

		entity weapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )

		bool isPredictedOrServer = InPrediction() && IsFirstTimePredicted()




		if ( isPredictedOrServer )
		{
			if ( IsValid( weapon ) )
				weapon.SetScriptInt0( pointInRange )
		}
		WaitFrame()
	}


}


void function CryptoDrone_OnPropScriptCreated( entity ent )
{
	if ( ent.GetScriptName() == CRYPTO_DRONE_SCRIPTNAME )
	{
		if ( ent.GetOwner() == GetLocalViewPlayer() )
		{
			ModelFX_EnableGroup( ent, "thrusters_owner" )
		}
		else
		{
			ModelFX_EnableGroup( ent, "thrusters_friend" )
			ModelFX_EnableGroup( ent, "thrusters_foe" )
		}
		if ( ent.GetOwner() == GetLocalViewPlayer() )
			thread CryptoDrone_CreateHUDMarker( ent )

		file.allDrones.append( ent )

		entity localViewPlayer = GetLocalViewPlayer()
		if ( !IsValid( localViewPlayer ) )
			return
		if( !PlayerHasPassive( localViewPlayer, ePassives.PAS_CRYPTO ) )
			return
		if ( ent.GetOwner() == GetLocalViewPlayer() )
		{
			localViewPlayer.p.cryptoActiveCamera = ent


			CryptoDrone_BindTacticalBatteryRui( ent )

		}

		CustomTutorialPopup( "crypto_passive_01" )

	}
}

void function CryptoDrone_OnPropScriptDestroyed( entity ent )
{
	if ( file.allDrones.contains( ent ) )
	{
		file.allDrones.fastremovebyvalue( ent )

		entity localViewPlayer = GetLocalViewPlayer()
		if ( !IsValid( localViewPlayer ) )
			return

		if ( file.tacticalBatteryDrone == ent )
		{
			file.tacticalBatteryDrone = null
			entity drone = CryptoDrone_GetPlayerDrone( localViewPlayer )
			if ( IsValid( drone ) )
				CryptoDrone_BindTacticalBatteryRui( drone )
			else if ( RuiIsAlive( file.cryptoAnimatedTacticalRui ) )
				RuiSetBool( file.cryptoAnimatedTacticalRui, "hideBattery", false )
		}

		if ( localViewPlayer.p.cryptoActiveCamera == ent )
			localViewPlayer.p.cryptoActiveCamera = null
	}
}

void function CryptoDrone_OnViewPlayerChanged( entity player )
{
	foreach ( drone in file.allDrones )
	{
		if ( IsValid( drone ) )
		{
			
			ModelFX_DisableGroup( drone, "thrusters_friend" )
			ModelFX_DisableGroup( drone, "thrusters_foe" )
			ModelFX_DisableGroup( drone, "thrusters_owner" )

			if ( drone.GetOwner() == player )
			{
				ModelFX_EnableGroup( drone, "thrusters_owner" )
			}
			else
			{
				ModelFX_EnableGroup( drone, "thrusters_friend" )
				ModelFX_EnableGroup( drone, "thrusters_foe" )
			}
		}
	}
}

entity function CryptoDrone_GetPlayerDrone( entity player )
{
	foreach ( drone in file.allDrones )
	{
		if ( !IsValid( drone ) )
			continue

		entity owner = drone.GetOwner()

		if ( !IsValid( owner ) )
			continue

		if ( owner == player )
			return drone
	}

	return null
}

void function CryptoDrone_CreateHUDMarker( entity drone )
{
	EndSignal( drone, "OnDestroy", "CameraViewStart" )
	entity localViewPlayer = GetLocalViewPlayer()


	file.cryptoViewRui = CreateFullscreenRui( $"ui/crytpo_drone_offscreen.rpak", RuiCalculateDistanceSortKey( localViewPlayer.EyePosition(), drone.GetOrigin() ) )





	RuiSetImage( file.cryptoViewRui, "icon", $"rui/hud/tactical_icons/tactical_crypto" )
	RuiSetBool( file.cryptoViewRui, "isVisible", true )
	RuiSetBool( file.cryptoViewRui, "pinToEdge", true )
	RuiSetBool( file.cryptoViewRui, "showClampArrow", true )









	RuiSetBool( file.cryptoViewRui, "useBackground", true )
	RuiSetBool( file.cryptoViewRui, "showIconOnScreen", true )
	RuiSetImage( file.cryptoViewRui, "backgroundIcon", $"rui/hud/gametype_icons/obj_background_diamond_fill" )








	RuiSetBool( file.cryptoViewRui, "adsFade", true )
	RuiTrackFloat3( file.cryptoViewRui, "pos", drone, RUI_TRACK_OVERHEAD_FOLLOW )






	OnThreadEnd(
		function()
		{
			if ( RuiIsAlive( file.cryptoViewRui ) || file.cryptoViewRui != null)
			{
				RuiDestroy( file.cryptoViewRui )
				file.cryptoViewRui = null
			}
		}
	)










	RuiSetImage( file.cryptoViewRui, "backgroundFillIcon", $"rui/hud/gametype_icons/obj_background_diamond" )
	if ( CryptoDrone_HasBattery() )
	{
		RuiTrackFloat( file.cryptoViewRui, "batteryFrac", drone, RUI_TRACK_CRYPTO_DRONE_BATTERY_FRACTION )
		WaitForever()
	}
	else
	{
		RuiSetBool( file.cryptoViewRui, "hideBatteryBar", true )
		WaitForever()
	}



}

void function CameraView_CreateHUDMarker( entity player )
{
	EndSignal( player, "OnDestroy", "CameraViewEnd" )


	file.cameraViewRui = CreateFullscreenRui( $"ui/crytpo_drone_offscreen.rpak", RuiCalculateDistanceSortKey( player.EyePosition(), player.GetOrigin() ) )
	RuiSetImage( file.cameraViewRui, "icon", $"rui/hud/common/crypto_logo" )
	RuiSetBool( file.cameraViewRui, "isVisible", true )
	RuiSetBool( file.cameraViewRui, "pinToEdge", true )
	RuiSetBool( file.cameraViewRui, "showClampArrow", true )
	RuiSetBool( file.cameraViewRui, "showIconOnScreen", true )










	RuiSetBool( file.cameraViewRui, "hideBatteryBar", true )
	RuiSetBool( file.cameraViewRui, "inCamera", true )
	RuiSetImage( file.cameraViewRui, "backgroundFillIcon", $"rui/hud/gametype_icons/obj_background_diamond" )







	RuiTrackFloat3( file.cameraViewRui, "pos", player, RUI_TRACK_POINT_FOLLOW, player.LookupAttachment( "CHESTFOCUS" ) )






	RuiSetBool( file.cameraViewRui, "useBackground", true )
	RuiSetImage( file.cameraViewRui, "backgroundIcon", $"rui/hud/gametype_icons/obj_background_diamond_semi_fill_thin" )







	OnThreadEnd(
		function()
		{
			if ( RuiIsAlive( file.cameraViewRui ) || file.cameraViewRui != null)
			{
				RuiDestroy( file.cameraViewRui )
				file.cameraViewRui = null
			}
		}
	)









	WaitForever()
}

var function GetCameraCircleStatusRui()
{
	return file.cameraCircleStatusRui
}

var function CryptoDrone_GetUltimateRui()
{
	entity localPlayer = GetLocalClientPlayer()
	if ( !IsValid( localPlayer ) )
	{
		return GetUltimateRui()
	}

	var cameraRui
	if( StatusEffect_HasSeverity( localPlayer, eStatusEffect.camera_view ) )
	{
		cameraRui = file.cameraRui
	}
	if( !IsValid( cameraRui ) )
	{
		cameraRui = GetUltimateRui()
	}
	return cameraRui
}


void function CreateCameraCircleStatusRui( entity player )
{
	if ( file.cameraCircleStatusRui != null )
		return

	if ( PlayerHasPassive( player, ePassives.PAS_CRYPTO ) )
	{










			file.cameraCircleStatusRui = CreateFullscreenRui( $"ui/camera_circle_status.rpak" )

			entity localViewPlayer = GetLocalViewPlayer()
			RuiTrackFloat( file.cameraCircleStatusRui, "deathfieldDistance", localViewPlayer, RUI_TRACK_DEATHFIELD_DISTANCE )
			RuiTrackFloat( file.cameraCircleStatusRui, "cameraViewFrac", localViewPlayer, RUI_TRACK_STATUS_EFFECT_SEVERITY, eStatusEffect.camera_view )

				RuiSetBool( file.cameraCircleStatusRui, "cryptoHudUpdate", true )

	}
}

void function DestroyCameraCircleStatusRui( entity player )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_CRYPTO ) )
	{
		if ( file.cameraCircleStatusRui != null )
		{
			RuiDestroyIfAlive( file.cameraCircleStatusRui )
			file.cameraCircleStatusRui = null
		}
	}
}

var function GetCryptoAnimatedTacticalRui()
{
	return file.cryptoAnimatedTacticalRui
}

void function CreateCryptoAnimatedTacticalRui( entity player )
{
	if( file.cryptoAnimatedTacticalRui != null )
		return

	if ( PlayerHasPassive( player, ePassives.PAS_CRYPTO ) )
	{
		file.cryptoAnimatedTacticalRui = CreateCockpitPostFXRui( $"ui/crypto_tactical.rpak", HUD_Z_BASE )
		UpdateCryptoAnimatedTacticalRui()


		if( CryptoDrone_HasBattery() )
		{
			entity drone = CryptoDrone_GetPlayerDrone( player )
			if ( IsValid( drone ) )
				CryptoDrone_BindTacticalBatteryRui( drone )
		}

	}
}

void function UpdateCryptoAnimatedTacticalRui()
{
	entity localViewPlayer = GetLocalViewPlayer()
	entity activeCamera

	if ( IsValid( localViewPlayer ) )
	{

		activeCamera = GetActiveDrone( localViewPlayer )



		RuiTrackFloat( file.cryptoAnimatedTacticalRui, "empFrac", localViewPlayer, RUI_TRACK_STATUS_EFFECT_SEVERITY, eStatusEffect.crypto_camera_is_emp )

		entity statusEffectEntity = GetStatusEffectEntity( localViewPlayer, activeCamera )
		if( IsValid( statusEffectEntity ) )
			RuiTrackFloat( file.cryptoAnimatedTacticalRui, "recallFrac", statusEffectEntity, RUI_TRACK_STATUS_EFFECT_SEVERITY, eStatusEffect.crypto_camera_is_recalling )

		RuiTrackFloat( file.cryptoAnimatedTacticalRui, "hasCamera", localViewPlayer, RUI_TRACK_STATUS_EFFECT_SEVERITY, eStatusEffect.crypto_has_camera )
		RuiSetFloat( file.cryptoAnimatedTacticalRui, "maxFlightRange", MAX_FLIGHT_RANGE )
		RuiTrackFloat( file.cryptoAnimatedTacticalRui, "bleedoutEndTime", localViewPlayer, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "bleedoutEndTime" ) )
		RuiTrackFloat( file.cryptoAnimatedTacticalRui, "reviveEndTime", localViewPlayer, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "reviveEndTime" ) )

		entity offhandWeapon = localViewPlayer.GetOffhandWeapon( eOffhandInv.TACTICAL )
		if ( IsValid( offhandWeapon ) )
		{
			RuiTrackFloat( file.cryptoAnimatedTacticalRui, "stockAmmoFrac", offhandWeapon, RUI_TRACK_WEAPON_REMAINING_AMMO_FRACTION )
			RuiTrackFloat( file.cryptoAnimatedTacticalRui, "clipAmmoFrac", offhandWeapon, RUI_TRACK_WEAPON_CLIP_AMMO_FRACTION )
			RuiTrackFloat( file.cryptoAnimatedTacticalRui, "maxMagAmmo", offhandWeapon, RUI_TRACK_WEAPON_CLIP_AMMO_MAX )
			RuiTrackFloat( file.cryptoAnimatedTacticalRui, "maxAmmo", offhandWeapon, RUI_TRACK_WEAPON_AMMO_MAX )
			RuiTrackFloat( file.cryptoAnimatedTacticalRui, "regenAmmoRate", offhandWeapon, RUI_TRACK_WEAPON_AMMO_REGEN_RATE )

			int maxAmmoReady  = offhandWeapon.GetWeaponPrimaryClipCountMax()
			int ammoPerShot   = offhandWeapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
			int ammoMinToFire = offhandWeapon.GetWeaponSettingInt( eWeaponVar.ammo_min_to_fire )

			if ( maxAmmoReady == 0 )
				maxAmmoReady = 1

			RuiSetFloat( file.cryptoAnimatedTacticalRui, "minFireFrac", float( ammoMinToFire ) / float( maxAmmoReady ) )
			RuiSetInt( file.cryptoAnimatedTacticalRui, "ammoMinToFire", ammoMinToFire )

			if ( ammoPerShot == 0 )
				ammoPerShot = 1

			RuiSetInt( file.cryptoAnimatedTacticalRui, "segments", maxAmmoReady / ammoPerShot )
		}


			if ( StatusEffect_HasSeverity( localViewPlayer, eStatusEffect.is_boxing ) )
				RuiSetBool( file.cryptoAnimatedTacticalRui, "isBoxing", true )
			else
				RuiSetBool( file.cryptoAnimatedTacticalRui, "isBoxing", false )

	}
}

void function TrackCryptoAnimatedTacticalRuiOffhandWeapon()
{
	if ( file.cryptoAnimatedTacticalRui != null )
	{
		entity localViewPlayer = GetLocalViewPlayer()
		if ( IsValid( localViewPlayer ) )
		{
			entity offhandWeapon = localViewPlayer.GetOffhandWeapon( eOffhandInv.TACTICAL )
			if ( IsValid( offhandWeapon ) )
			{
				RuiTrackFloat( file.cryptoAnimatedTacticalRui, "clipAmmoFrac", offhandWeapon, RUI_TRACK_WEAPON_CLIP_AMMO_FRACTION )


				if ( GameMode_IsActive( eGameModes.ARENAS ) )
				{
					Arenas_TrackOffhandWeaponRui( file.cryptoAnimatedTacticalRui, offhandWeapon )
				}

			}
		}
	}
}

void function DestroyCryptoAnimatedTacticalRui( entity player )
{
	if( !PlayerHasPassive( player, ePassives.PAS_CRYPTO ) )
	{
		if ( file.cryptoAnimatedTacticalRui != null )
		{
			RuiDestroy( file.cryptoAnimatedTacticalRui )
			file.cryptoAnimatedTacticalRui = null
		}
	}
}

void function CryptoDrone_WeaponStatusCheck( entity player, var rui, int slot )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_CRYPTO ) )
		return

	switch ( slot )
	{
		case eOffhandInv.TACTICAL:
			entity offhandWeapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
			if ( IsValid( offhandWeapon ) && file.cryptoAnimatedTacticalRui != null )
			{
				UpdateCryptoAnimatedTacticalRui()
				RuiTrackFloat( file.cryptoAnimatedTacticalRui, "clipAmmoFrac", offhandWeapon, RUI_TRACK_WEAPON_CLIP_AMMO_FRACTION )
			}
			RuiSetBool( rui, "isVisible", false )
			break

		case eOffhandInv.ULTIMATE:

			entity tacticalWeapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
			if ( IsValid( tacticalWeapon ) )
			{
				int MaxClipCount 	= tacticalWeapon.GetWeaponPrimaryClipCountMax()
				int CurrentClipCount 	= tacticalWeapon.GetWeaponPrimaryClipCount()

#if SUPPORTS_COMPACT_UI
				if ( !IsUsingCompactUILayout() )
				{
					if ( !StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera ) && CurrentClipCount < MaxClipCount ) 
					{
						RuiSetString( rui, "hintText", Localize( "#CRYPTO_DRONE_REQUIRED" ) )
					}
					else if ( !StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera ) )
					{
						if ( IsControllerModeActive() )
						{
							RuiSetString( rui, "hintText", Localize( "#EMP_ACTIVE_DRONE_CONTROLLER" ) )
						}
						else
						{
							RuiSetString( rui, "hintText", Localize( "#EMP_ACTIVE_DRONE_PC" ) )
						}
					}
					else
					{
						if ( IsControllerModeActive() )
						{
							RuiSetString( rui, "hintText", Localize( "#EMP_ACTIVE_DRONE_CONTROLLER" ) )
						}
						else
						{
							RuiSetString( rui, "hintText", Localize( "#EMP_ACTIVE_DRONE_PC" ) )
						}
					}
				}
				else
				{
					if ( IsControllerModeActive() )
						RuiSetString( rui, "hintText", Localize( "#EMP_ACTIVE_DRONE_CONTROLLER_COMPACT_UI" ) )
					else
						RuiSetString( rui, "hintText", Localize( "#WPN_CAMERA_EMP" ) )
				}
#else
				if ( !StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera ) && CurrentClipCount < MaxClipCount ) 
				{
					RuiSetString( rui, "hintText", Localize( "#CRYPTO_DRONE_REQUIRED" ) )
				}
				else if ( !StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera ) )
				{
					if ( IsControllerModeActive() )
					{
						RuiSetString( rui, "hintText", Localize( "#EMP_ACTIVE_DRONE_CONTROLLER" ) )
					}
					else
					{
						RuiSetString( rui, "hintText", Localize( "#EMP_ACTIVE_DRONE_PC" ) )
					}
				}
				else
				{
					if ( IsControllerModeActive() )
					{
						RuiSetString( rui, "hintText", Localize( "#EMP_ACTIVE_DRONE_CONTROLLER" ) )
					}
					else
					{
						RuiSetString( rui, "hintText", Localize( "#EMP_ACTIVE_DRONE_PC" ) )
					}
				}
#endif
			}







			if ( SnapBack_IsPlayerInFightersGear( player ) )
			{
				RuiSetString( rui, "hintText", Localize( "" ) )
			}

			break
	}
}

void function CryptoDrone_OnLifeStateChanged( entity player, int oldLifeState, int newLifeState )
{
	entity localViewPlayer = GetLocalViewPlayer()
	if ( player != localViewPlayer )
		return

	if ( newLifeState != LIFE_ALIVE )
		return

	if ( IsValid( file.cryptoAnimatedTacticalRui ) )
	{
		entity offhandWeapon = localViewPlayer.GetOffhandWeapon( eOffhandInv.TACTICAL )
		if ( IsValid( offhandWeapon ) )
			RuiTrackFloat( file.cryptoAnimatedTacticalRui, "clipAmmoFrac", offhandWeapon, RUI_TRACK_WEAPON_CLIP_AMMO_FRACTION )
	}
}



void function ServerToClient_CryptoDroneAutoReloadDone( entity weapon )
{
	if ( !IsValid( weapon ) )
		return

	if ( file.cameraRui == null )
		return

	string weaponName = weapon.GetWeaponSettingString( eWeaponVar.shortprintname )
	asset weaponIcon  = weapon.GetWeaponSettingAsset( eWeaponVar.hud_icon )
	RuiSetString( file.cameraRui, "weaponReloadedHintText", format( "%s %%$%s%%",
		Localize( "#CRYPTO_AUTO_RELOAD_DONE", Localize( weaponName ) ),
		string(weaponIcon) ) )
	RuiSetGameTime( file.cameraRui, "weaponReloadedHintChangeTime", Time() )
}



void function ServerToClient_CryptoCloakFlicker_Activate ( entity player )
{
	if( !IsValid( player ) )
		return

	if( !player.HasPassive( ePassives.PAS_CRYPTO ) )
		return

	int cloakFX = StartParticleEffectOnEntity( player, GetParticleSystemIndex( CRYPTO_CLOAK_FLICKER_FX ), FX_PATTACH_POINT_FOLLOW, player.LookupAttachment( "CHESTFOCUS" ) )

}


bool function IsPlayerInCryptoDroneCameraView( entity player )
{
	return StatusEffect_HasSeverity( player, eStatusEffect.camera_view )
}

bool function AutoReloadWhileInCryptoDroneCameraView()
{
	return GetCurrentPlaylistVarBool( "crypto_tactical_auto_reload_weapons", true )
}

float function GetNeurolinkRange( entity player )
{
	if( IsValid( player ) && player.HasPassive( ePassives.PAS_PAS_UPGRADE_ONE ) && !player.GetPlayerNetBool( "isDoingEMPSequence" ) ) 
		file.neurolinkRange = GetCurrentPlaylistVarFloat( "crypto_neurolink_range", EMP_RANGE ) * EMP_RANGE_UPGRADE_MULTIPLIER
	return file.neurolinkRange
}

float function GetCryptoEMPRange( entity player )
{
	return GetNeurolinkRange( player )
}

bool function DroneCanOpenDoor( entity drone, entity door )
{
	if ( IsVaultDoor( door ) )
		return false

	if( IsReinforced( door ) && !IsFriendlyTeam( drone.GetTeam(), door.GetTeam() ) )
		return false

	return !IsDoorLocked( door )
}

void function CryptoDrone_SetMaxZ( float maxZ )
{
	file.droneMaxZ = maxZ
}

void function SetForceExitDroneView (bool forcing)
{
	file.ForceExitDroneView = forcing
}

bool function DroneHasMaxZ()
{
	return file.droneMaxZ < 60000
}



void function MinimapPackage_PlayerDummy( entity ent, var rui )
{
	RuiSetImage( rui, "defaultIcon", $"rui/hud/minimap/compass_icon_player" )
	RuiSetImage( rui, "clampedDefaultIcon", $"rui/hud/minimap/compass_icon_player_clamped" )
	RuiSetBool( rui, "useTeamColor", false )
	RuiSetFloat( rui, "iconBlend", 0.0 )
	RuiSetBool( rui, "invertCameraViewFrac", false )

	RuiTrackFloat( rui, "cameraViewFrac", ent, RUI_TRACK_STATUS_EFFECT_SEVERITY, eStatusEffect.camera_view )
}


void function MinimapPackage_CryptoDrone( entity ent, var rui )
{
#if MINIMAP_DEBUG
		printt( "Adding 'rui/hud/tactical_icons/tactical_crypto' icon to minimap" )
#endif
	RuiSetImage( rui, "defaultIcon", $"rui/hud/tactical_icons/tactical_crypto" )
	RuiSetImage( rui, "clampedDefaultIcon", $"rui/hud/tactical_icons/tactical_crypto" )
	RuiSetBool( rui, "useTeamColor", false )
	RuiSetFloat( rui, "iconBlend", 0.0 )

	
	

}


void function ServerCallback_CreateMarkedByDroneRui( entity target )
{
	if( !IsValid( target ) || target in file.droneMarkIconRui )
		return

	entity player = GetLocalClientPlayer()
	var rui = RuiCreate( $"ui/marked_by_drone.rpak", clGlobal.topoFullScreen, RUI_DRAW_HUD, RuiCalculateDistanceSortKey( player.EyePosition(), target.GetOrigin() ) )

	InitHUDRui( rui )

	RuiTrackFloat3( rui, "pos", target, RUI_TRACK_OVERHEAD_FOLLOW )
	RuiKeepSortKeyUpdated( rui, true, "pos" )

	file.droneMarkIconRui[target] <- rui

	thread TrackDroneMarkIconLifeTimeAndVisibility( player, target )
}

void function TrackDroneMarkIconLifeTimeAndVisibility( entity player, entity target )
{
	EndSignal( target, "OnDeath", "OnDestroy", "BleedOut_OnStartDying" )
	EndSignal( player, "OnDeath", "OnDestroy" )

	OnThreadEnd(
		function() : ( target )
		{
			RuiDestroyIfAlive( file.droneMarkIconRui[target] )
			delete file.droneMarkIconRui[target]
		}
	)

	RuiSetBool( file.droneMarkIconRui[target], "isVisible", true )

	
	
	
	WaitFrame()

	while( StatusEffect_HasSeverity( target, eStatusEffect.marked_by_drone ) )
	{
		if (target.IsPlayer() && target.GetPlayerSettingsMods().contains( "targetinfo_ffa_squad" ) )
			RuiSetFloat( file.droneMarkIconRui[target], "yOffset", -40 )
			RuiSetBool( file.droneMarkIconRui[target], "isShowingEnemyHPBar", DisplayEnemyHealthBar() )

		WaitFrame()
	}
}


entity function GetActiveDrone( entity player )
{
	if ( !IsValid( player ) )
		return null

	entity activeCamera

	foreach ( camera in file.allDrones )
	{
		if ( camera.IsPlayerInVehicle( player ) )
		{
			activeCamera = camera
		}
	}

	return activeCamera
}



float function MarkedByDrone_GetDuration( entity player )
{
	if( player.HasPassive( ePassives.PAS_TAC_UPGRADE_ONE ) )
		return GetCurrentPlaylistVarFloat( "crypto_marked_by_drone_duration", tuning.droneMarkTime ) + tuning.droneMarkUpgradeIncreasedBy

	return GetCurrentPlaylistVarFloat( "crypto_marked_by_drone_duration", tuning.droneMarkTime )
}

float function Drone_GetBatteryDuration( entity player )
{
	if( player.HasPassive( ePassives.PAS_TAC_UPGRADE_TWO ) )
		return tuning.batteryLife + tuning.batteryUpgradeExtension

	return tuning.batteryLife
}


entity function GetStatusEffectEntity( entity owner, entity camera )
{
	return owner
}
