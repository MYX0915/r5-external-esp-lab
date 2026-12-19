global function MpWeaponFerroWall_Init
global function OnWeaponAttemptOffhandSwitch_weapon_ferro_wall

global function OnWeaponActivate_weapon_ferro_wall
global function OnWeaponDeactivate_weapon_ferro_wall
global function OnWeaponTossReleaseAnimEvent_weapon_ferro_wall
global function OnWeaponChargeBegin_weapon_ferro_wall
global function OnWeaponChargeEnd_weapon_ferro_wall
global function OnWeaponPrimaryAttack_weapon_ferro_wall

global function FerroWall_BlockScan

global function OnCreateClientOnlyModel_weapon_ferro_wall
global function OnCreateClientPreviewFX_weapon_ferro_wall
global function OnUpdateClientPreviewFX_weapon_ferro_wall
global function OnDestroyClientPreviewFX_weapon_ferro_wall




const asset FERRO_WALL_MODEL_A_SMALL = $"mdl/fx/ferrofluid_ult_wall_01.rmdl"
const asset FERRO_WALL_MODEL_A_MEDIUM = $"mdl/fx/ferrofluid_ult_wall_01_2x.rmdl"
const asset FERRO_WALL_MODEL_A_LARGE = $"mdl/fx/ferrofluid_ult_wall_01_3x.rmdl"
const asset FERRO_WALL_MODEL_B_SMALL = $"mdl/fx/ferrofluid_ult_wall_02.rmdl"
const asset FERRO_WALL_MODEL_B_MEDIUM = $"mdl/fx/ferrofluid_ult_wall_02_2x.rmdl"
const asset FERRO_WALL_MODEL_B_LARGE = $"mdl/fx/ferrofluid_ult_wall_02_3x.rmdl"
const asset FERRO_WALL_MODEL_C_SMALL = $"mdl/fx/ferrofluid_ult_wall_03.rmdl"
const asset FERRO_WALL_MODEL_C_MEDIUM = $"mdl/fx/ferrofluid_ult_wall_03_2x.rmdl"
const asset FERRO_WALL_MODEL_C_LARGE = $"mdl/fx/ferrofluid_ult_wall_03_3x.rmdl"
const asset FERRO_WALL_MODEL_AR = $"mdl/fx/ferrofluid_ult_ar.rmdl"
const asset FERRO_WALL_MODEL_AR_HORIZONTAL = $"mdl/fx/ferrofluid_ult_ar_hor.rmdl"
const asset FERRO_WALL_MODEL_SLOPE = $"mdl/fx/ferrofluid_ult_slope_01_3x.rmdl"
const array< asset > FERRO_WALL_MODEL_A_ARRAY = [ FERRO_WALL_MODEL_A_SMALL, FERRO_WALL_MODEL_A_MEDIUM, FERRO_WALL_MODEL_A_LARGE ]
const array< asset > FERRO_WALL_MODEL_B_ARRAY = [ FERRO_WALL_MODEL_B_SMALL, FERRO_WALL_MODEL_B_MEDIUM, FERRO_WALL_MODEL_B_LARGE ]
const array< asset > FERRO_WALL_MODEL_C_ARRAY = [ FERRO_WALL_MODEL_C_SMALL, FERRO_WALL_MODEL_C_MEDIUM, FERRO_WALL_MODEL_C_LARGE ]
const array< asset > FERRO_WALL_SMALL_MODEL_ARRAY = [ FERRO_WALL_MODEL_A_SMALL, FERRO_WALL_MODEL_B_SMALL, FERRO_WALL_MODEL_C_SMALL ]
const array< asset > FERRO_WALL_MEDIUM_MODEL_ARRAY = [ FERRO_WALL_MODEL_A_MEDIUM, FERRO_WALL_MODEL_B_MEDIUM, FERRO_WALL_MODEL_C_MEDIUM ]
const array< asset > FERRO_WALL_LARGE_MODEL_ARRAY = [ FERRO_WALL_MODEL_A_LARGE, FERRO_WALL_MODEL_B_LARGE, FERRO_WALL_MODEL_C_LARGE ]
const array< array< asset > > FERRO_WALL_MODEL_TYPE_ARRAY = [ FERRO_WALL_MODEL_A_ARRAY, FERRO_WALL_MODEL_B_ARRAY, FERRO_WALL_MODEL_C_ARRAY ]

const asset FERRO_WALL_BASE_FX_A_SMALL = $"P_ferro_wall_SM_A"
const asset FERRO_WALL_BASE_FX_A_MEDIUM = $"P_ferro_wall_MED_A"
const asset FERRO_WALL_BASE_FX_B_SMALL = $"P_ferro_wall_SM_B"
const asset FERRO_WALL_BASE_FX_B_MEDIUM = $"P_ferro_wall_MED_B"
const asset FERRO_WALL_BASE_FX_C_SMALL = $"P_ferro_wall_SM_C"
const asset FERRO_WALL_BASE_FX_C_MEDIUM = $"P_ferro_wall_MED_C"

const asset FERRO_WALL_BASE_FX_A_WALL_LARGE = $"P_ferro_wall_LRG_A_fast"
const asset FERRO_WALL_BASE_FX_B_WALL_LARGE = $"P_ferro_wall_LRG_B_fast"
const asset FERRO_WALL_BASE_FX_C_WALL_LARGE = $"P_ferro_wall_LRG_C_fast"
const array< asset > FERRO_WALL_BASE_FX_A_ARRAY = [ FERRO_WALL_BASE_FX_A_SMALL, FERRO_WALL_BASE_FX_A_MEDIUM, FERRO_WALL_BASE_FX_A_WALL_LARGE ]
const array< asset > FERRO_WALL_BASE_FX_B_ARRAY = [ FERRO_WALL_BASE_FX_B_SMALL, FERRO_WALL_BASE_FX_B_MEDIUM, FERRO_WALL_BASE_FX_B_WALL_LARGE ]
const array< asset > FERRO_WALL_BASE_FX_C_ARRAY = [ FERRO_WALL_BASE_FX_C_SMALL, FERRO_WALL_BASE_FX_C_MEDIUM, FERRO_WALL_BASE_FX_C_WALL_LARGE ]








const array< array< asset > > FERRO_WALL_BASE_FX_TYPE_ARRAY = [ FERRO_WALL_BASE_FX_A_ARRAY, FERRO_WALL_BASE_FX_B_ARRAY, FERRO_WALL_BASE_FX_C_ARRAY ]

const asset FERRO_WALL_BASE_WATER_FX_A_SMALL = $"P_ferro_wall_SM_A_water"
const asset FERRO_WALL_BASE_WATER_FX_A_MEDIUM = $"P_ferro_wall_MED_A_water"
const asset FERRO_WALL_BASE_WATER_FX_A_LARGE = $"P_ferro_wall_LRG_A_water"
const asset FERRO_WALL_BASE_WATER_FX_B_SMALL = $"P_ferro_wall_SM_B_water"
const asset FERRO_WALL_BASE_WATER_FX_B_MEDIUM = $"P_ferro_wall_MED_B_water"
const asset FERRO_WALL_BASE_WATER_FX_B_LARGE = $"P_ferro_wall_LRG_B_water"
const asset FERRO_WALL_BASE_WATER_FX_C_SMALL = $"P_ferro_wall_SM_C_water"
const asset FERRO_WALL_BASE_WATER_FX_C_MEDIUM = $"P_ferro_wall_MED_C_water"
const asset FERRO_WALL_BASE_WATER_FX_C_LARGE = $"P_ferro_wall_LRG_C_water"

const asset FERRO_WALL_BASE_WATER_FX_A_WALL_LARGE = $"P_ferro_wall_LRG_A_water_fast"
const asset FERRO_WALL_BASE_WATER_FX_B_WALL_LARGE = $"P_ferro_wall_LRG_B_water_fast"
const asset FERRO_WALL_BASE_WATER_FX_C_WALL_LARGE = $"P_ferro_wall_LRG_C_water_fast"
const array< asset > FERRO_WALL_BASE_WATER_FX_A_ARRAY = [ FERRO_WALL_BASE_WATER_FX_A_SMALL, FERRO_WALL_BASE_WATER_FX_A_MEDIUM, FERRO_WALL_BASE_WATER_FX_A_WALL_LARGE ]
const array< asset > FERRO_WALL_BASE_WATER_FX_B_ARRAY = [ FERRO_WALL_BASE_WATER_FX_B_SMALL, FERRO_WALL_BASE_WATER_FX_B_MEDIUM, FERRO_WALL_BASE_WATER_FX_B_WALL_LARGE ]
const array< asset > FERRO_WALL_BASE_WATER_FX_C_ARRAY = [ FERRO_WALL_BASE_WATER_FX_C_SMALL, FERRO_WALL_BASE_WATER_FX_C_MEDIUM, FERRO_WALL_BASE_WATER_FX_C_WALL_LARGE ]





const array< array< asset > > FERRO_WALL_BASE_WATER_FX_TYPE_ARRAY = [ FERRO_WALL_BASE_WATER_FX_A_ARRAY, FERRO_WALL_BASE_WATER_FX_B_ARRAY, FERRO_WALL_BASE_WATER_FX_C_ARRAY ]

const asset FERRO_WALL_DARKEYE_VIGNETTE_FX = $"P_ferro_wall_veil_1p"
const asset FERRO_WALL_DEBUG_SPHERE_VISION_LIMIT_FX = $"P_ferro_wall_veil_dark_sphere"
const asset FERRO_WALL_DARK_ZONE_SHROUD_FX = $"P_ferro_wall_veil_3p_enemy"

const asset FERRO_WALL_BASE_FX_A = $"P_ferro_wall_base"
const asset FERRO_WALL_BASE_FX_B = $"P_ferro_wall_base_02"
const asset FERRO_WALL_BASE_FX_C = $"P_ferro_wall_base_03"
const array< asset > FERRO_WALL_BASE_FX_ARRAY = [ FERRO_WALL_BASE_FX_A, FERRO_WALL_BASE_FX_B, FERRO_WALL_BASE_FX_C ]

const asset FERRO_WALL_LAUNCH_FX_SMALL = $"P_ferro_wall_launch_SM"
const asset FERRO_WALL_LAUNCH_FX_MEDIUM = $"P_ferro_wall_launch_MED"
const asset FERRO_WALL_LAUNCH_FX_LARGE = $"P_ferro_wall_launch_LRG"
const array< asset > FERRO_WALL_LAUNCH_FX_ARRAY = [ FERRO_WALL_LAUNCH_FX_SMALL, FERRO_WALL_LAUNCH_FX_MEDIUM, FERRO_WALL_LAUNCH_FX_LARGE ]

const asset FERRO_WALL_LAUNCH_WATER_FX_SMALL = $"P_ferro_wall_launch_SM_water"
const asset FERRO_WALL_LAUNCH_WATER_FX_MEDIUM = $"P_ferro_wall_launch_MED_water"
const asset FERRO_WALL_LAUNCH_WATER_FX_LARGE = $"P_ferro_wall_launch_LRG_water"
const array< asset > FERRO_WALL_LAUNCH_WATER_FX_ARRAY = [ FERRO_WALL_LAUNCH_WATER_FX_SMALL, FERRO_WALL_LAUNCH_WATER_FX_MEDIUM, FERRO_WALL_LAUNCH_WATER_FX_LARGE ]

const asset FERRO_WALL_IDLE_FX_A = $"P_ferro_wall_idle_A"
const asset FERRO_WALL_IDLE_FX_B = $"P_ferro_wall_idle_B"
const asset FERRO_WALL_IDLE_FX_C = $"P_ferro_wall_idle_C"
const array< asset > FERRO_WALL_IDLE_FX_ARRAY = [ FERRO_WALL_IDLE_FX_A, FERRO_WALL_IDLE_FX_B, FERRO_WALL_IDLE_FX_C ]

const asset FERRO_WALL_IDLE_WATER_FX_A = $"P_ferro_wall_idle_A_water"
const asset FERRO_WALL_IDLE_WATER_FX_B = $"P_ferro_wall_idle_B_water"
const asset FERRO_WALL_IDLE_WATER_FX_C = $"P_ferro_wall_idle_C_water"
const array< asset > FERRO_WALL_IDLE_WATER_FX_ARRAY = [ FERRO_WALL_IDLE_WATER_FX_A, FERRO_WALL_IDLE_WATER_FX_B, FERRO_WALL_IDLE_WATER_FX_C ]

const asset FERRO_WALL_FINISHED_FX_SMALL = $"P_ferro_wall_finish_SM"
const asset FERRO_WALL_FINISHED_FX_MEDIUM = $"P_ferro_wall_finish_MED"
const asset FERRO_WALL_FINISHED_FX_LARGE = $"P_ferro_wall_finish_LRG"
const array< asset > FERRO_WALL_FINISHED_FX_ARRAY = [ FERRO_WALL_FINISHED_FX_SMALL, FERRO_WALL_FINISHED_FX_MEDIUM, FERRO_WALL_FINISHED_FX_LARGE ]

const asset FERRO_WALL_FINISHED_WATER_FX_SMALL = $"P_ferro_wall_finish_SM_water"
const asset FERRO_WALL_FINISHED_WATER_FX_MEDIUM = $"P_ferro_wall_finish_MED_water"
const asset FERRO_WALL_FINISHED_WATER_FX_LARGE = $"P_ferro_wall_finish_LRG_water"
const array< asset > FERRO_WALL_FINISHED_WATER_FX_ARRAY = [ FERRO_WALL_FINISHED_WATER_FX_SMALL, FERRO_WALL_FINISHED_WATER_FX_MEDIUM, FERRO_WALL_FINISHED_WATER_FX_LARGE ]

const asset FERRO_WALL_WALKTHROUGH_SPLASH = $"P_ferro_wall_veil_splash_3p"
const asset FERRO_WALL_PASSTHROUGH_IMPACT = $"P_ferro_wall_impact"


const string FERRO_WALL_ACTIVATE_3P = "Catalyst_Ultimate_Activate_3P"
const string FERRO_WALL_COMPLETE_3P = "Catalyst_Ultimate_Wall_Complete_3p"
const string FERRO_WALL_IDLE_3P = "Catalyst_Ultimate_Idle_3p"
const string FERRO_WALL_BASE_RAISE_START = "Catalyst_Ultimate_Activate_FerroWallRise_3p"
const string FERRO_WALL_BASE_LAUNCH_3P = "Catalyst_Ultimate_Launch_Seq_GroundFerroSpikes_3p"
const string FERRO_WALL_BASE_RISING_3P = "Catalyst_Ultimate_Launch_Seq_FerroWallRising_3p"
const string FERRO_WALL_BASE_RISING_WATER_3P = "Catalyst_Ultimate_WallRising_Impact_Water_3p"
const string FERRO_WALL_BASE_FALLING_3P = "Catalyst_Ultimate_Wall_Dissolve_3p"
const string FERRO_WALL_PLAYER_PASSTHROUGH_1P = "flesh_catalyst_ult_ferrowall_damage_1p"
const string FERRO_WALL_PLAYER_PASSTHROUGH_3P = "flesh_catalyst_ult_ferrowall_damage_3p"
const string FERRO_WALL_FRIENDLY_START_PASSTHROUGH_1P = "Catalyst_Ult_FerroWall_Damage_StartLoop_Friendly_1p"
const string FERRO_WALL_FRIENDLY_END_PASSTHROUGH_1P = "Catalyst_Ult_FerroWall_Damage_End_Friendly_1p"
const string FERRO_WALL_ENEMY_START_PASSTHROUGH_1P = "Catalyst_Ult_FerroWall_Damage_StartLoop_Enemy_1p"
const string FERRO_WALL_ENEMY_END_PASSTHROUGH_1P = "Catalyst_Ult_FerroWall_Damage_End_Enemy_1p"
const string FERRO_WALL_FRIENDLY_START_PASSTHROUGH_3P = "Catalyst_Ult_FerroWall_Damage_StartLoop_Friendly_3p"
const string FERRO_WALL_FRIENDLY_END_PASSTHROUGH_3P = "Catalyst_Ult_FerroWall_Damage_End_Friendly_3p"
const string FERRO_WALL_ENEMY_START_PASSTHROUGH_3P = "Catalyst_Ult_FerroWall_Damage_StartLoop_Enemy_3p"
const string FERRO_WALL_ENEMY_END_PASSTHROUGH_3P = "Catalyst_Ult_FerroWall_Damage_End_Enemy_3p"

const string FERRO_WALL_BASE_LAUNCH_3P_HORIZONTAL = "Catalyst_Ultimate_Launch_Seq_GroundFerroSpikes_H_3p"
const string FERRO_WALL_BASE_RISING_3P_HORIZONTAL = "Catalyst_Ultimate_Launch_Seq_FerroWallRising_H_3p"
const string FERRO_WALL_BASE_FALLING_3P_HORIZONTAL = "Catalyst_Ultimate_Wall_Dissolve_H_3p"
const string FERRO_WALL_COMPLETE_3P_HORIZONTAL = "Catalyst_Ultimate_Wall_Complete_H_3p"


const string KILL_CLIENT_THREAD_SIGNAL = "ferro_wall_kill_client_thread"
const string START_SOUND_SIGNAL = "ferro_wall_start_sound"


const string FERRO_WALL_WEAPON_NAME = "mp_weapon_ferro_wall"
const string ABILITY_ACTIVE_MOD = "ability_active_mod"
const string ABILITY_USED_MOD = "ability_used_mod"
const string FERRO_WALL_INFO_TARGET_NAME = "ferro_wall_info"
global const string FERRO_WALL_SEGMENT_TARGET_NAME = "ferro_wall_segment"
const string EXTENDED_RANGE_MOD_NAME = "extended_placement_range"


const bool FERRO_WALL_DEBUG_DRAW = false
const vector FERRO_WALL_SOUND_MOVER_OFFSET = < 0, 0, 20 >
const vector FRIENDLY_FERRO_WALL_COLOR = <100, 160, 255>
const vector ENEMY_FERRO_WALL_COLOR = <223, 66, 30>

enum eFerroWallOrientation
{
	LEFT_TO_RIGHT
	FORWARD
}

enum eFerroWallModelType
{
	TYPE_A
	TYPE_B
	TYPE_C
	NUM_TYPES
}

enum eFerroWallModelSize
{
	SIZE_SMALL
	SIZE_MEDIUM
	SIZE_LARGE
	NUM_SIZES
}

struct FerroWallDarkVisionData
{
	int visionHandle
	int moveSlowHandle
	float endTime
}

struct TriggerMoveSlowData
{
	int handle
	int refCount
}

struct SoundMoverData
{
	entity groundMover
	entity scaleUpMover
	entity scaleDownMover
}

struct
{







	array< entity > targetingProxies
	int colorCorrection = -1
	int darkVisionFXID      = -1 
	int darkVisionLimit0FX  = -1
	int darkVisionLimit1FX  = -1
	int darkVisionLimit2FX  = -1
	int darkVisionLimit3FX  = -1
	float darkVisionFXAlpha = 1.0
	float flashlightFXAlpha = 1.0

}file

struct
{
	
	float pillarSpacing						= 88.0
	float pillarSpacingInitial				= 0.0
	float pillarRadius						= 44.0
	float pillarThickness					= 15.0
	float pillarHeight						= 120.0
	float placementClimbHeight				= 95.0
	float placementClimbHeightInitial		= 80.0
	float placementRetryClimbHeightFrac		= 0.85
	float placementGroundTraceLength		= 500.0
	bool  canFlipPlacement					= true

	
	float wallDuration						= 15.0
	int   wallPillarCount					= 23
	float pillarSpawnDelayForward			= 0.05
	float pillarSpawnDelayHorizontal		= 0.1
	float pillarScaleUpDelay				= 0.2
	float pillarScaleUpTime					= 0.6
	float pillarScaleDownTime				= 0.85
	float pillarHealth						= 125.0
	float pillarZOffset						= 0.0
	float pillarHeightCheckBuffer			= 25.0
	float slopeModelThresholdDistanceMin	= 25.0
	float slopeModelThresholdDistanceMax	= 100.0
	int   maxWallsPerPlayer					= 1		
	int   maxWallsPerGame					= -1	

	
	float upgradedWallDuration				= 20.0
	int   upgradedWallPillarCount			= 27

	
	float slowServerityPlayer				= 0.5
	float slowServerityNPC					= 0.8
	bool  passthroughReducesDamage			= false
	int   passthroughImpactFXEnabled		= 1
	float passthroughImpactFXKillTime		= 1.2
	int   passthroughImpactFXMaxPerWall		= 32
	float passthroughSoundLoopEndThresholdTime	= 2.0

	
	float darkVisionDurationEnemy			= 5.0
	float darkVisionDurationTeam			= 1.0
	float darkVisionDurationNPC				= 2.0
	float darkVisionFXAlphaStart			= 0.0
	float darkVisionFXMaxAlphaEnemy			= 0.9
	float darkVisionFXMaxAlphaTeam			= 0.3
	float darkVisionFXMaxAlphaCatalyst		= 0.3
	float darkVisionFXScalarEnemy			= 0.5
	float darkVisionFXScalarTeam			= 0.5
	float darkVisionFXScalarCatalyst		= 0.5
	float darkVisionFlashlightOpacity		= 0.7
	int   darkVisionDistance				= 200
	float darkZoneOpacity					= 0.85

	
	float soundSnapDistance					= 300.0
	float soundMoverDuration				= 2.5
	float soundMoverDestroyDurationScale	= 2.0
} tuning

void function MpWeaponFerroWall_Init()
{
	RegisterTuningStruct( "tuning", "catalyst_wall_" )









		RegisterSignal( "DarkVisionMode_StopColorCorrection" )
		RegisterSignal( "DarkVisionMode_StopActivationScreenFX" )
		RegisterSignal( "DarkVisionMode_CancelFadeOut" )
		RegisterSignal( KILL_CLIENT_THREAD_SIGNAL )
		file.colorCorrection = ColorCorrection_Register( "materials/correction/ability_hunt_mode.raw_hdr" )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.ferro_darkvision, FerroWallDarkVision_StartVisualEffect )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.ferro_darkvision, FerroWallDarkVision_StopVisualEffect )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.ferro_darkvision_team, FerroWallDarkVision_StartVisualEffect )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.ferro_darkvision_team, FerroWallDarkVision_StopVisualEffect )
		AddTargetNameCreateCallback( FERRO_WALL_INFO_TARGET_NAME, OnFerroWallPillarCreated )

	PrecacheModel( FERRO_WALL_MODEL_AR )
	PrecacheModel( FERRO_WALL_MODEL_AR_HORIZONTAL )

	PrecacheModel( FERRO_WALL_MODEL_A_SMALL )
	PrecacheModel( FERRO_WALL_MODEL_A_MEDIUM )
	PrecacheModel( FERRO_WALL_MODEL_A_LARGE )
	PrecacheModel( FERRO_WALL_MODEL_B_SMALL )
	PrecacheModel( FERRO_WALL_MODEL_B_MEDIUM )
	PrecacheModel( FERRO_WALL_MODEL_B_LARGE )
	PrecacheModel( FERRO_WALL_MODEL_C_SMALL )
	PrecacheModel( FERRO_WALL_MODEL_C_MEDIUM )
	PrecacheModel( FERRO_WALL_MODEL_C_LARGE )
	PrecacheModel( FERRO_WALL_MODEL_SLOPE )
	PrecacheParticleSystem( FERRO_WALL_DARKEYE_VIGNETTE_FX )
	PrecacheParticleSystem( FERRO_WALL_DEBUG_SPHERE_VISION_LIMIT_FX )
	PrecacheParticleSystem( FERRO_WALL_DARK_ZONE_SHROUD_FX )
	PrecacheParticleSystem( FERRO_WALL_WALKTHROUGH_SPLASH )
	PrecacheParticleSystem( FERRO_WALL_PASSTHROUGH_IMPACT )

	AddCallback_OnPassThrough( FerroWallPassThroughFX )

	foreach ( fx in FERRO_WALL_BASE_FX_ARRAY )
	{
		PrecacheParticleSystem( fx )
	}
	foreach ( fx in FERRO_WALL_LAUNCH_FX_ARRAY )
	{
		PrecacheParticleSystem( fx )
	}
	foreach ( fx in FERRO_WALL_LAUNCH_WATER_FX_ARRAY )
	{
		PrecacheParticleSystem( fx )
	}
	foreach ( fx in FERRO_WALL_IDLE_FX_ARRAY )
	{
		PrecacheParticleSystem( fx )
	}
	foreach ( fx in FERRO_WALL_IDLE_WATER_FX_ARRAY )
	{
		PrecacheParticleSystem( fx )
	}
	foreach ( fx in FERRO_WALL_FINISHED_FX_ARRAY )
	{
		PrecacheParticleSystem( fx )
	}
	foreach ( fx in FERRO_WALL_FINISHED_WATER_FX_ARRAY )
	{
		PrecacheParticleSystem( fx )
	}

	foreach ( ar in FERRO_WALL_BASE_FX_TYPE_ARRAY )
	{
		foreach ( fx in ar )
		{
			PrecacheParticleSystem( fx )
		}
	}

	foreach ( ar in FERRO_WALL_BASE_WATER_FX_TYPE_ARRAY )
	{
		foreach ( fx in ar )
		{
			PrecacheParticleSystem( fx )
		}
	}
}

float function GetWallDuration( entity player )
{
	float result = tuning.wallDuration
	if( PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_TWO ) ) 
	{
		result = tuning.upgradedWallDuration
	}
	return result
}

int function GetWallPillarCount( entity player )
{
	int result = tuning.wallPillarCount
	if( PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_THREE ) ) 
	{
		result = tuning.upgradedWallPillarCount
	}
	return result
}

int function GetWallSegmentCount( entity player )	
{
	return GetWallPillarCount( player ) - 1
}


void function OnWeaponActivate_weapon_ferro_wall( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	bool serverOrPredicted = IsServer() || (InPrediction() && IsFirstTimePredicted())
	if ( serverOrPredicted )
	{
		weapon.AddMod( ABILITY_ACTIVE_MOD )
		weapon.RemoveMod( ABILITY_USED_MOD )
	}


		if( IsValid( ownerPlayer ) && ownerPlayer == GetLocalViewPlayer() && weapon.GetWeaponSettingEnum( eWeaponVar.fire_mode, eWeaponFireMode ) == eWeaponFireMode.offhandHybrid )
		{
		}


	if ( TwoStepUltUI_IsEnabled() && ownerPlayer == GetLocalClientPlayer() )
	{
		TwoStepUltData data
		TwoStepUlt_CreateRui( data )
	}






}


void function OnWeaponDeactivate_weapon_ferro_wall( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )


		if( ownerPlayer == GetLocalViewPlayer() )
		{
			weapon.Signal( KILL_CLIENT_THREAD_SIGNAL )
			HidePlayerHint( "#FERRO_WALL_ROTATE" )
		}


	if ( TwoStepUltUI_IsEnabled() && ownerPlayer == GetLocalClientPlayer() )
	{
		thread TwoStepUlt_DestroyRui()
	}













	bool serverOrPredicted = IsServer() || (InPrediction() && IsFirstTimePredicted())
	if ( serverOrPredicted )
	{
		weapon.RemoveMod( ABILITY_ACTIVE_MOD )
	}
}


bool function OnWeaponAttemptOffhandSwitch_weapon_ferro_wall( entity weapon )
{
	if( tuning.maxWallsPerGame == 0 || tuning.maxWallsPerPlayer == 0 )
		return false

	return true
}


var function OnWeaponTossReleaseAnimEvent_weapon_ferro_wall( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	return FerroWallAttack_Common( weapon, attackParams )
}

var function OnWeaponPrimaryAttack_weapon_ferro_wall( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	return FerroWallAttack_Common( weapon, attackParams )
}

var function FerroWallAttack_Common( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )


	vector targetOrigin
	vector ownerOrigin = ownerPlayer.EyePosition()
	bool doSideways = weapon.HasMod( EXTENDED_RANGE_MOD_NAME )

	entity placementParent = weapon.GetObjectPlacementParent()
	array<entity> ignoreArray = GetFerroWallIgnoreArray()
	if( weapon.ObjectPlacementHasValidSpot() && ( !IsValid( placementParent ) || !ignoreArray.contains( placementParent ) ) )
	{
		targetOrigin = weapon.GetObjectPlacementOrigin()
	}
	else
	{
		weapon.DoDryfire()
		return 0
	}













	PlayerUsedOffhand( ownerPlayer, weapon, true, null, { pos = targetOrigin } )






		if( ownerPlayer == GetLocalViewPlayer() )
			weapon.Signal( KILL_CLIENT_THREAD_SIGNAL )


	bool serverOrPredicted = IsServer() || ( InPrediction() && IsFirstTimePredicted() )
	if ( serverOrPredicted )
	{
		weapon.AddMod( ABILITY_USED_MOD )
	}

	int ammoReq = weapon.GetAmmoPerShot()
	return ammoReq
}

bool function OnWeaponChargeBegin_weapon_ferro_wall( entity weapon )
{
	return true
}

void function OnWeaponChargeEnd_weapon_ferro_wall( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )
}

bool function FerroWall_BlockScan( vector startPos, vector endPos )
{
	TraceResults traceResult = TraceLine( startPos, endPos, [], CONTENTS_BLOCKSCAN, TRACE_COLLISION_GROUP_NONE, null, true )
	bool retVal = ( traceResult.fraction < 1.0 )
	return retVal
}






















































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































void function EndThreadOn_DarkVisionCommon( entity player )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "BleedOut_OnStartDying" )




}


void function OnCreateClientOnlyModel_weapon_ferro_wall( entity weapon, entity model, bool validHighlight )
{
	model.Hide()
}

void function OnCreateClientPreviewFX_weapon_ferro_wall( entity weapon, entity player )
{
	if ( tuning.canFlipPlacement )
	{
		AddPlayerHint( 4.5, 0.25, $"", "#FERRO_WALL_ROTATE" )
	}

	int maxCharges = GetWallSegmentCount( player )
	for( int i = 0; i < maxCharges; i++ )
	{
		entity proxy = FerroWallCreatePlacementProxy( FERRO_WALL_MODEL_AR )
		proxy.e.baseModel = FERRO_WALL_MODEL_AR
		proxy.e.altModel = FERRO_WALL_MODEL_AR_HORIZONTAL
		proxy.EnableRenderAlways()
		proxy.Show()
		file.targetingProxies.append( proxy )
	}
}

void function OnUpdateClientPreviewFX_weapon_ferro_wall( entity weapon, entity player )
{
	for( int i = 0; i < file.targetingProxies.len(); i++ )
	{
		file.targetingProxies[ i ].Hide()
	}

	vector targetOrigin
	entity placementParent = weapon.GetObjectPlacementParent()
	array<entity> ignoreArray = GetFerroWallIgnoreArray()
	if( weapon.ObjectPlacementHasValidSpot() && ( !IsValid( placementParent ) || !ignoreArray.contains( placementParent ) ) )
	{
		targetOrigin = weapon.GetObjectPlacementOrigin()
	}
	else
	{
		return
	}

	bool doSideways = weapon.HasMod( EXTENDED_RANGE_MOD_NAME )
	if ( doSideways )
	{
		CreatePlacementWall( file.targetingProxies, ignoreArray, targetOrigin, player.GetViewRight(), true, tuning.pillarSpacing / 2.0 )
	}
	else
	{
		CreatePlacementWall( file.targetingProxies, ignoreArray, targetOrigin, player.GetViewForward(), false, tuning.pillarSpacingInitial )
	}
}

void function OnDestroyClientPreviewFX_weapon_ferro_wall( entity weapon, entity player )
{
	HidePlayerHint( "#FERRO_WALL_ROTATE" )

	for( int i = 0; i < file.targetingProxies.len(); i++ )
	{
		if ( IsValid( file.targetingProxies[ i ] ) )
			file.targetingProxies[ i ].Destroy()
	}
	file.targetingProxies.clear()
}

void function FerroWallDarkVision_UpdatePlayerScreenVFX_Thread( entity player, int statusEffect )
{
	if ( !IsValid( player ) || !IsLocalClientPlayer( player ) )
		return

	EndThreadOn_DarkVisionCommon( player )
	player.EndSignal( "DarkVisionMode_StopColorCorrection" )

	ColorCorrection_SetExclusive( file.colorCorrection, true )
	ColorCorrection_SetWeight( file.colorCorrection, 1.0 )

	
	int index = GetParticleSystemIndex( FERRO_WALL_DARKEYE_VIGNETTE_FX )
	file.darkVisionFXID = StartParticleEffectOnEntity( player, index, FX_PATTACH_POINT_FOLLOW, player.GetCockpit().LookupAttachment( "CAMERA" ) )
	EffectSetIsWithCockpit( file.darkVisionFXID, true )

	
	
	if ( StatusEffect_HasSeverity( player, eStatusEffect.ferro_darkvision ) )
	{
		int debuglimitFXID = GetParticleSystemIndex( FERRO_WALL_DEBUG_SPHERE_VISION_LIMIT_FX )

		bool isCatalyst = PlayerHasPassive( player, ePassives.PAS_LOCKDOWN )




		{
			file.darkVisionLimit1FX = StartParticleEffectOnEntity( player, debuglimitFXID, FX_PATTACH_POINT_FOLLOW, player.GetCockpit().LookupAttachment( "CAMERA" ) )
			EffectSetControlPointVector( file.darkVisionLimit1FX, 2, <0, 0, 0> )
			
			EffectSetControlPointVector( file.darkVisionLimit1FX, 1, <0, 15, 0> )
		}
	}


	OnThreadEnd(
		function() : ( player )
		{
			ColorCorrection_SetWeight( file.colorCorrection, 0.0 )
			ColorCorrection_SetExclusive( file.colorCorrection, false )

			if ( EffectDoesExist( file.darkVisionFXID ) )
			{
				EffectStop( file.darkVisionFXID, false, true )
			}
			if ( EffectDoesExist( file.darkVisionLimit0FX ) )
			{
				EffectStop( file.darkVisionLimit0FX, false, true )
			}
			if ( EffectDoesExist( file.darkVisionLimit1FX ) )
			{
				EffectStop( file.darkVisionLimit1FX, false, true )
			}
			if ( EffectDoesExist( file.darkVisionLimit2FX ) )
			{
				EffectStop( file.darkVisionLimit2FX, false, true )
			}
			if ( EffectDoesExist( file.darkVisionLimit3FX ) )
			{
				EffectStop( file.darkVisionLimit3FX, false, true )
			}
		}
	)

	
	float fadeTime = 0.5
	thread FerroWallDarkVision_FadePlayerScreenVFX_Thread( player, fadeTime, false, statusEffect )

	WaitForever()
}

void function FerroWallDarkVision_FadePlayerScreenVFX_Thread( entity player, float fadeTime, bool isFadeOut, int statusEffect )
{
	if ( !IsValid( player ) || !IsLocalClientPlayer( player ) )
		return

	EndSignal( player, "OnDestroy" )
	EndSignal( player, "OnDeath" )
	EndSignal( player, "DarkVisionMode_CancelFadeOut" )

	const LERP_IN_TIME = 0.0125    

	float darkVisionAlphaTarget = 1.0
	float flashlightFXAlphaTarget = isFadeOut ? 0.0 : 1.0





	{
		if ( statusEffect == eStatusEffect.ferro_darkvision_team )
		{
			darkVisionAlphaTarget = tuning.darkVisionFXMaxAlphaTeam
			flashlightFXAlphaTarget = tuning.darkVisionFlashlightOpacity*tuning.darkVisionFXScalarTeam
		}
		else if ( statusEffect == eStatusEffect.ferro_darkvision )
		{
			darkVisionAlphaTarget = tuning.darkVisionFXMaxAlphaEnemy
			flashlightFXAlphaTarget = tuning.darkVisionFlashlightOpacity*tuning.darkVisionFXScalarEnemy
		}
	}








	float darkVisionAlphaStart		= isFadeOut ? darkVisionAlphaTarget : tuning.darkVisionFXAlphaStart
	float darkVisionAlphaEnd		= isFadeOut ? 0.0 : darkVisionAlphaTarget
	float flashlightFXAlphaStart	= isFadeOut ? flashlightFXAlphaTarget : 0.0
	float flashlightFXAlphaEnd		= isFadeOut ? 0.0 : flashlightFXAlphaTarget

	float startTime = Time()
	float endTime = startTime + fadeTime

	
	while ( Time() <= endTime )
	{
		float lerpPercent = 1 - ((endTime - Time()) / fadeTime)

		file.darkVisionFXAlpha = LerpFloat( darkVisionAlphaStart, darkVisionAlphaEnd, lerpPercent )
		file.flashlightFXAlpha = LerpFloat( flashlightFXAlphaStart, flashlightFXAlphaEnd, lerpPercent )

		if ( EffectDoesExist( file.darkVisionFXID ) )
		{
			EffectSetControlPointVector( file.darkVisionFXID, 1, <file.darkVisionFXAlpha, 0, 0> )
		}

		if( EffectDoesExist( file.darkVisionLimit1FX ) )
		{
			EffectSetControlPointVector( file.darkVisionLimit1FX, 1, < tuning.darkVisionDistance, 0, file.flashlightFXAlpha * 4.0 > )
		}

		float weight = StatusEffect_GetSeverity( player, eStatusEffect.ferro_darkvision )
		weight = GraphCapped( Time() - startTime, 0, LERP_IN_TIME, 0, weight )
		ColorCorrection_SetWeight( file.colorCorrection, weight*0.5 )

		WaitFrame()
	}

	if ( ( StatusEffect_GetTimeRemaining( player, eStatusEffect.ferro_darkvision ) <= 0 ) && ( StatusEffect_GetTimeRemaining( player, eStatusEffect.ferro_darkvision_team ) <= 0 ) )
	{
		player.Signal( "DarkVisionMode_StopColorCorrection" )
		player.Signal( "DarkVisionMode_StopActivationScreenFX" )
	}
}

void function FerroWallDarkVision_StartVisualEffect( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	if ( ent.IsBot() )
		return

	if ( StatusEffect_HasSeverity( ent, eStatusEffect.slide_gate_boosting ) )
		StopSlideGateBoostFX( ent, eStatusEffect.slide_gate_boosting, true )

	ent.Signal( "DarkVisionMode_CancelFadeOut" )
	ent.Signal( "DarkVisionMode_StopColorCorrection" )

	if( statusEffect == eStatusEffect.ferro_darkvision )
		GfxDesaturateOn()

	thread FerroWallDarkVision_UpdatePlayerScreenVFX_Thread( ent, statusEffect )

	
	int contextId = HighlightContext_GetId( "always_on_enemy_assist" )
	if ( contextId == HIGHLIGHT_INVALID_ID )
		return

	HighlightContext_SetParam( contextId, 1, < 85, 0, 0 > )


}

void function FerroWallDarkVision_StopVisualEffect( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	if( statusEffect == eStatusEffect.ferro_darkvision )
		GfxDesaturateOff()

	
	float fadeTime = 1.5
	thread FerroWallDarkVision_FadePlayerScreenVFX_Thread( ent, fadeTime, true, statusEffect )
	thread FerroWallDarkVision_ClearPlayerScreenFX_Thread( ent, fadeTime)


	

	int contextId = HighlightContext_GetId( "always_on_enemy_assist" )
	if ( contextId == HIGHLIGHT_INVALID_ID )
		return

	HighlightContext_SetParam( contextId, 1, < 85, GetAlwaysOnHighlightRadius(), 0 > )


}

void function FerroWallDarkVision_ClearPlayerScreenFX_Thread( entity ent, float fadeTime )
{
	EndSignal( ent, "DarkVisionMode_CancelFadeOut" )

	wait fadeTime

	ent.Signal( "DarkVisionMode_StopColorCorrection" )
	ent.Signal( "DarkVisionMode_StopActivationScreenFX" )
}


entity function FerroWallCreatePlacementProxy( asset modelName )
{
	entity proxy = CreateClientSidePropDynamic( <0, 0, 0>, <0, 0, 0>, modelName )
	proxy.EnableRenderAlways()
	proxy.kv.rendermode = 2
	proxy.kv.renderamt = 175
	proxy.Hide()

	return proxy
}

void function CreatePlacementWall( array< entity > proxies, array< entity > ignoreArray, vector pos, vector dir, bool sideways, float initalStep )
{
	float traceStep = initalStep
	dir = <dir.x, dir.y, 0.0>
	dir = Normalize( dir )
	vector angles = VectorToAngles( dir )
	angles = RotateAnglesAboutAxis( angles, UP_VECTOR, 90 )

	bool firstTrace = true
	vector traceStart = pos + < 0, 0, tuning.placementClimbHeightInitial >
	bool endTraces = false

	int numSegments = proxies.len()

	bool doneReverse = false
	bool sidewaysEndedEarly = false
	for ( int i = 0; i < numSegments; i++ )
	{
		
		if ( sideways && !doneReverse && (i >= numSegments / 2 || sidewaysEndedEarly) )
		{
			traceStart = pos + < 0, 0, tuning.placementClimbHeightInitial >
			dir *= -1
			angles.y += 180.0
			traceStep = initalStep
			firstTrace = true
			doneReverse = true

			if ( sidewaysEndedEarly )
				i = numSegments / 2
		}

		vector traceFwdEnd = traceStart + ( dir * traceStep )
		TraceResults forwardTrace = TraceLine( traceStart, traceFwdEnd, ignoreArray, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
		if( forwardTrace.fraction < 1.0 )
		{
			vector traceUpEnd = forwardTrace.endPos + < 0, 0, ( tuning.placementClimbHeight * tuning.placementRetryClimbHeightFrac ) >
			TraceResults upTrace = TraceLine( forwardTrace.endPos, traceUpEnd, ignoreArray, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
			traceStart = upTrace.endPos
			traceFwdEnd = traceStart + ( dir * ( traceStep * ( 1.0 - forwardTrace.fraction ) ) )
			forwardTrace = TraceLine( traceStart, traceFwdEnd, ignoreArray, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
			if( forwardTrace.fraction < 1.0 )
			{
				if ( sideways && !doneReverse )
				{
					sidewaysEndedEarly = true
					continue
				}
				else
				{
					break
				}
			}
		}
#if ( DEV && FERRO_WALL_DEBUG_DRAW )
			DebugDrawLine( traceStart, forwardTrace.endPos, COLOR_GREEN, true, 0.1 )
#endif

		vector traceDownEnd = forwardTrace.endPos + < 0, 0, -tuning.placementGroundTraceLength >
		TraceResults downTrace = TraceLine( forwardTrace.endPos, traceDownEnd, ignoreArray, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS )
		if( downTrace.fraction == 1.0 )
		{
			endTraces = true
		}
		else
		{
			proxies[ i ].SetOrigin( downTrace.endPos + < 0, 0, tuning.pillarZOffset > )
			if ( sideways )
			{
				vector up = downTrace.surfaceNormal
				vector right = CrossProduct( up, dir )
				vector forward = CrossProduct( right, up )
				vector newAngles = ForwardUpToAngles( forward, up )
				proxies[ i ].SetAngles( newAngles )
				proxies[ i ].SetModel( proxies[ i ].e.altModel )
			}
			else
			{
				proxies[ i ].SetAngles( angles )
				proxies[ i ].SetModel( proxies[ i ].e.baseModel )
			}
			proxies[ i ].Show()
			traceStart = downTrace.endPos + < 0, 0, tuning.placementClimbHeight >
		}
#if ( DEV && FERRO_WALL_DEBUG_DRAW )
			DebugDrawLine( forwardTrace.endPos, downTrace.endPos, COLOR_BLUE, true, 0.1 )
#endif

		if( endTraces )
		{
			if ( sideways && !doneReverse )
			{
				sidewaysEndedEarly = true
				endTraces = false
				continue
			}
			else
			{
				break
			}
		}

		if( firstTrace )
		{
			traceStep = tuning.pillarSpacing
			firstTrace = false
		}
	}
}

void function OnFerroWallPillarCreated( entity infoTarget )
{
	if( IsValid( infoTarget ) )
		thread OnFerroWallPillarCreatedThread( infoTarget )
}

void function OnFerroWallPillarCreatedThread( entity infoTarget )
{
	EndSignal( infoTarget, "OnDestroy" )

	entity localPlayer = GetLocalViewPlayer()
	if( !IsValid( localPlayer ) )
		return
	EndSignal( localPlayer, "OnDestroy" )

	entity clientAG = CreateClientSideAmbientGeneric( infoTarget.GetOrigin() , FERRO_WALL_IDLE_3P, 0 )
	clientAG.RemoveFromAllRealms()
	clientAG.AddToOtherEntitysRealms( infoTarget )
	clientAG.SetParent( infoTarget, "", true )
	SetTeam( clientAG, infoTarget.GetTeam() )
	clientAG.SetEnabled( true )

	OnThreadEnd(
		function() : ( clientAG )
		{
			if ( IsValid( clientAG ) )
			{
				clientAG.Destroy()
			}
		}
	)

	int prevNumSegments = 0
	while( true )
	{
		array< entity > segments = infoTarget.GetLinkEntArray()
		int currentNumSegments   = segments.len()
		if ( currentNumSegments != prevNumSegments )
		{
			prevNumSegments = currentNumSegments
			if ( currentNumSegments == 0 )
			{
				clientAG.SetEnabled( false )
			}


			clientAG.RemoveAllSegments()
			foreach( wallSegment in segments )
			{
				if( IsValid( wallSegment ) )
				{
					vector startPoint = wallSegment.GetOrigin() + < 0, 0, tuning.pillarHeight * 0.75 > + wallSegment.GetRightVector() * tuning.pillarRadius
					vector endPoint = wallSegment.GetOrigin() + < 0, 0, tuning.pillarHeight * 0.75 > - wallSegment.GetRightVector() * tuning.pillarRadius

					clientAG.AddSegment( startPoint, endPoint )
				}
			}
		}
		WaitFrame()
	}
}
void function FerroWallPassThroughFXThread_Client( entity hitOwner, entity wall, vector hitPos )
{
	EndSignal( wall, "OnDestroy" )
	int handle = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( FERRO_WALL_PASSTHROUGH_IMPACT ), hitPos, wall.GetAngles() )

	OnThreadEnd(
		function () : ( handle )
		{
			if ( EffectDoesExist( handle ) )
				EffectStop( handle, false, true )
		}
	)

	wait tuning.passthroughImpactFXKillTime
}


void function FerroWallPassThroughFX( entity hitOwner, entity wall, vector hitPos )
{

	if( IsValid( hitOwner ) && hitOwner == GetLocalViewPlayer() && InPrediction() )

	{
		if( tuning.passthroughImpactFXEnabled != 0 && IsValid( wall ) && wall.GetTargetName() == FERRO_WALL_SEGMENT_TARGET_NAME )
		{
			float maxHeight = 0
			if( FERRO_WALL_SMALL_MODEL_ARRAY.contains( wall.GetModelName() ) )
			{
				maxHeight = tuning.pillarHeight - ( tuning.pillarHeightCheckBuffer * 0.3 )
			}
			else if( FERRO_WALL_MEDIUM_MODEL_ARRAY.contains( wall.GetModelName() ) )
			{
				maxHeight = tuning.pillarHeight * 2.0 - ( tuning.pillarHeightCheckBuffer * 0.6 )
			}
			else if( FERRO_WALL_LARGE_MODEL_ARRAY.contains( wall.GetModelName() ) )
			{
				maxHeight = tuning.pillarHeight * 3.0 - tuning.pillarHeightCheckBuffer
			}
			else if( wall.GetModelName() == FERRO_WALL_MODEL_SLOPE )
			{
				maxHeight = tuning.pillarHeight * 3.0 - tuning.pillarHeightCheckBuffer - 20.0
			}
			else
			{
				return
			}

			vector testPoint = wall.GetOrigin() + ( wall.GetUpVector() * maxHeight )

			if( IsPointInFrontofLine( hitPos, testPoint, wall.GetUpVector() ) )
				return


			thread FerroWallPassThroughFXThread_Client( hitOwner, wall, hitPos )




		}
	}
}

array<entity> function GetFerroWallIgnoreArray()
{
	array<entity> ignoreArray

	ignoreArray.extend( GetPlayerArray() )
	ignoreArray.extend( GetAllResinShards() )
	ignoreArray.extend( GetNPCArray() )
	ignoreArray.extend( GetEntArrayByScriptName( TROPHY_SYSTEM_NAME ) ) 						
	ignoreArray.extend( GetEntArrayByScriptName( TESLA_TRAP_NAME ) )							
	ignoreArray.extend( GetEntArrayByScriptName( DIRTY_BOMB_SCRIPTNAME ) )					
	ignoreArray.extend( GetEntArrayByScriptName( DEATH_TOTEM_SCRIPTNAME ) )					
	ignoreArray.extend( GetEntArrayByScriptName( BLACKHOLE_PROP_SCRIPTNAME ) )				
	ignoreArray.extend( GetEntArrayByScriptName( BLACK_MARKET_SCRIPTNAME ) )					
	ignoreArray.extend( GetEntArrayByScriptName( BASE_WALL_SCRIPT_NAME ) )					
	ignoreArray.extend( GetEntArrayByScriptName( MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME ) )		
	ignoreArray.extend( GetEntArrayByScriptName( ECHO_LOCATOR_SCRIPT_NAME ) )					
	ignoreArray.extend( GetEntArrayByScriptName( SHIELD_THROW_SCRIPTNAME ) )					
	ignoreArray.extend( GetEntArrayByScriptName( MOBILE_SHIELD_SCRIPTNAME ) )					
	ignoreArray.extend( GetEntArrayByScriptName( CRYPTO_DRONE_SCRIPTNAME ) )					
	ignoreArray.extend( GetEntArrayByScriptName( VANTAGE_COMPANION_SCRIPTNAME ) )				
	ignoreArray.extend( GetPlayerDecoyArray() )														
	ignoreArray.extend( GetEntArrayByScriptName( "LootRoller" ) )
	ignoreArray.extend( GetAllDeathboxes() )
	ignoreArray.extend( GetEntArrayByScriptName( WORKBENCH_CLUSTER_SCRIPTNAME ) )
	ignoreArray.extend( GetEntArrayByScriptName( HOVER_VEHICLE_SCRIPTNAME ) )
	ignoreArray.extend( GetEntArrayByScriptName( "TROPICS_BEACH_BALL" ) )

	
	ignoreArray.extend( GetEntArrayByScriptName( GIBRALTAR_DOME_SCRIPTNAME ) )                    
	ignoreArray.extend( GetEntArrayByScriptName( HALO_SHIELD_SCRIPTNAME ) )                        
	
	ignoreArray.extend( GetAllBreakableDoors() )        

	return ignoreArray
}