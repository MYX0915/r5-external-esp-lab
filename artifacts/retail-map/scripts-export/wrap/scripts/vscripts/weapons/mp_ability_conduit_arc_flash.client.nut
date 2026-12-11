global function MpAbilityConduitArcFlash_Init

global function OnWeaponOwnerChanged_ability_conduit_arc_flash



global function OnWeaponActivate_ability_conduit_arc_flash
global function OnWeaponDeactivate_ability_conduit_arc_flash
global function OnWeaponReadyToFire_ability_conduit_arc_flash
global function OnWeaponAttemptOffhandSwitch_ability_conduit_arc_flash
global function OnWeaponPrimaryAttack_ability_conduit_arc_flash
global function OnWeaponPrimaryAttackAnimEvent_ability_conduit_arc_flash

global function GetArcFlashState











global function GetConduitShieldRui



const string ARC_FLASH_NAME = "mp_ability_conduit_arc_flash"


global const string CONDUIT_ARC_FLASH_BEST_TARGET_NETVAR = "conduit_arc_flash_bestTarget"
global const string TEMPSHIELD_ACTIVE_NETVAR = "tempshields_active"


const string SOUND_ARC_FLASH_BEAM_1P = "Conduit_Tac_Fire_1p"
const string SOUND_ARC_FLASH_BEAM_3P	= "Conduit_Tac_Fire_3p"
const string SOUND_ARC_FLASH_BEAM_1P_UPG_INSTANT = "Conduit_Tac_Fire_LVL3_1p"
const string SOUND_ARC_FLASH_BEAM_3P_UPG_INSTANT	= "Conduit_Tac_Fire_LVL3_3p"

const string SOUND_ARC_FLASH_LESSER_BEAM_1P = "Conduit_Tac_FireSelf_1p"
const string SOUND_ARC_FLASH_LESSER_BEAM_3P	= "Conduit_Tac_FireSelf_3p"
const string SOUND_ARC_FLASH_LESSER_BEAM_1P_UPG_INSTANT = "Conduit_Tac_FireSelf_LVL3_1p"
const string SOUND_ARC_FLASH_LESSER_BEAM_3P_UPG_INSTANT	= "Conduit_Tac_FireSelf_LVL3_3p"

const string SOUND_ARC_FLASH_RECEIVE_1P = "Conduit_Tac_ImpactTeam_1p"
const string SOUND_ARC_FLASH_RECEIVE_3P = "Conduit_Tac_ImpactTeam_3p"
const string SOUND_ARC_FLASH_RECEIVE_1P_UPG_INSTANT = "Conduit_Tac_ImpactTeam_LVL3_1p"
const string SOUND_ARC_FLASH_RECEIVE_3P_UPG_INSTANT = "Conduit_Tac_ImpactTeam_LVL3_3p"

const string SOUND_TEMPSHIELD_CHARGE_1P = "Conduit_Tac_Healing_Loop_1p"
const string SOUND_TEMPSHIELD_CHARGE_3P = "Conduit_Tac_Healing_Loop_3p"
const string SOUND_TEMPSHIELD_CHARGE_END_1P = "Conduit_Tac_Healing_End_1p"
const string SOUND_TEMPSHIELD_CHARGE_END_3P = "Conduit_Tac_Healing_End_3p"
const string SOUND_TEMPSHIELD_CHARGE_FINISHING_1P = "Conduit_Tac_Healing_Finishing_1p"
const string SOUND_TEMPSHIELD_SHIELD_WARNING_1P = "Conduit_Tac_Shields_Ending_Warning_1p"


const asset FX_TAC_MUZZLE_FLASH = $"P_con_tac_MuzzleFX"
const asset FX_TAC_BEAM = $"P_con_tac_energyRope"
const asset FX_TEMPSHIELD_1P = $"P_con_tac_buff_1p"
const asset FX_TEMPSHIELD_3P = $"P_con_tac_regen_test"
const asset FX_TEMPSHIELD_HIT_3P = $"P_con_tac_hitFX"
const string MUZZLE_ATTACH = "attach_l_drone_arm_b"

const asset FX_TEMPSHIELD_1P_UPG_INSTANT = $"P_armor_FP_charging_CP"
const asset FX_TEMPSHIELD_3P_UPG_ENDURING = $"P_con_tac_instant_3p"





const asset DEBUG_SPHERE_SOFT_FX = $"debug_sphere_soft"
const asset DEBUG_SPHERE_ADD_EDGE_FX = $"debug_sphere_add_edge"

enum eLockResult
{
	FAILED_GENERIC,
	FAILED_NOT_FACING_ALLY,
	FAILED_OUT_OF_RANGE,
	SUCCESS,
}

global enum eArcFlashState
{
	NONE,
	CHARGE,
	ACTIVE,
	DECAY,
	COUNT
}


#if DEV
array<string> sArcFlashStateStrings =
[
	"NONE"
	"CHARGE",
	"ACTIVE",
	"DECAY"
]
#endif



enum eShieldState
{
	INVALID,
	FULL,
	HIGH,
	LOW,
	CRITICAL,
}


struct
{

		var shieldsRepairingRui = null
		int fxHandle = -1
		int instantFxHandle = -1


	table< entity, array<entity> > trackedAllys



} file

struct
{
	
	bool debugTargeting = false
	float targetingConeDot = DOT_50DEGREE
	float minRange = 5 * METERS_TO_INCHES
	float maxRange = 50 * METERS_TO_INCHES

	float  weight_shield_frac = 25
	float  weight_dist = 0
	float  weight_angle = 35








	bool debugRegen = false

	
	float regenDuration = 8.1
	float regenShieldPerFrame = 2.0
	float regenSelfMultiplier = 0.75
	float damagedRegenShieldMult = 0.0
	float regenDamageDelay = 1.0
	float regenSeverity = 1.0
	float regenInterval = 0.2

	
	int tempShieldMaxAmount = 125
	float tempShieldDuration = 20.0
	float tempShieldSeverity = 0.5
	int tempShieldDecayRate = 2
	float tempShieldDecaySeverity = 0.1








	
	float tempShieldChargeFinishingSoundDuration = 4.0
	float tempShieldShieldWarningSoundDuration = 2.0

	
	float upgradeMaxRangeScalar = 1.2 
	float upgradeExtraChargeRegenScalar = 0.5
	float upgradeEnduringRegenShieldMult = 1.0
	int upgradeInstantShield = 25

	float upgradeInstantRegenDuration = 6.1
} tuning

void function MpAbilityConduitArcFlash_Init()
{
	RegisterTuningStruct( "tuning",  "conduit_arc_flash_")

	PrecacheParticleSystem( FX_TAC_MUZZLE_FLASH )
	PrecacheParticleSystem( FX_TAC_BEAM )
	PrecacheParticleSystem( FX_TEMPSHIELD_1P )
	PrecacheParticleSystem( FX_TEMPSHIELD_3P )
	PrecacheParticleSystem( FX_TEMPSHIELD_HIT_3P )
	PrecacheParticleSystem( DEBUG_SPHERE_SOFT_FX )
	PrecacheParticleSystem( DEBUG_SPHERE_ADD_EDGE_FX )

	PrecacheParticleSystem( FX_TEMPSHIELD_1P_UPG_INSTANT )
	PrecacheParticleSystem( FX_TEMPSHIELD_3P_UPG_ENDURING )

	RegisterSignal( "TargetingStop" )




	RegisterSignal( "RefreshTempshield" )
	RegisterSignal( "EndTempshield" )

	RegisterNetworkedVariable( CONDUIT_ARC_FLASH_BEST_TARGET_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_ENTITY )
	RegisterNetworkedVariable( TEMPSHIELD_ACTIVE_NETVAR, SNDC_PLAYER_GLOBAL, SNVT_BOOL, false )






#if DEV
	Assert( eArcFlashState.COUNT == sArcFlashStateStrings.len(), "Must define a string for each state." )
#endif


		StatusEffect_RegisterEnabledCallback( eStatusEffect.shields_repairing, ArcFlash_StartShieldsRepairing )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.shields_repairing, ArcFlash_StopShieldsRepairing )

		StatusEffect_RegisterEnabledCallback( eStatusEffect.shields_repairing_fx, ArcFlash_StartShieldsRepairingFX )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.shields_repairing_fx, ArcFlash_StopShieldsRepairingFX )

		RegisterSignal( "ArcFlash_EndShieldsRepairing" )
		RegisterSignal( "Conduit_MoveToPodium" )
		RegisterSignal( "Stop_ConduitPassiveNonPlayerRui_Thread" )

		AddCallback_GameStateEnter( eGameState.Resolution, Conduit_OnGameState_Podium )

}

float function GetArcFlashMaxRange( entity player )
{
	float result = tuning.maxRange

	return result
}

float function GetArcFlashDuration( entity player, int state )
{
	float result = 1

	switch ( state )
	{
		case eArcFlashState.CHARGE:
			result = tuning.regenDuration
			if( PlayerHasPassive( player, ePassives.PAS_CONDUIT ) && PlayerHasPassive( player, ePassives.PAS_TAC_UPGRADE_TWO ) ) 
			{
				result = tuning.upgradeInstantRegenDuration
			}
			break
		case eArcFlashState.ACTIVE:
			result = tuning.tempShieldDuration
			break
	}

	return result
}

int function GetArcFlashTempShieldMaxAmount( entity player )
{





	return tuning.tempShieldMaxAmount
}

bool function WasRecentlyDamaged( entity target, float startTime )
{
	float timeSinceStart = Time() - startTime
	float timeSinceDamage = Time() - target.GetLastTimeDamaged()

	return timeSinceDamage < timeSinceStart && timeSinceDamage < GetArcFlashRegenDamageDelay( target )
}

float function GetArcFlashRegenShieldPerFrame( entity target, float startTime, bool hasEnduringUpgrade )
{





	bool damaged = WasRecentlyDamaged(target, startTime)
	if( damaged )
	{
		return tuning.regenShieldPerFrame * GetDamagedRegenShieldMult( hasEnduringUpgrade )
	}

	return tuning.regenShieldPerFrame
}

float function GetArcFlashRegenDamageDelay( entity player )
{





	return tuning.regenDamageDelay
}

float function GetDamagedRegenShieldMult( bool hasEnduringUpgrade )
{
	float damageShieldMult = tuning.damagedRegenShieldMult
	if ( hasEnduringUpgrade )
	{
		damageShieldMult = tuning.upgradeEnduringRegenShieldMult
	}
	return damageShieldMult
}

int function GetArcFlashTempShieldDecayRate( entity player )
{





	return tuning.tempShieldDecayRate
}

int function ArcFlash_GetShieldHealth( entity player )
{







	return player.GetShieldHealth()
}

int function ArcFlash_GetShieldHealthMax( entity player )
{







	return player.GetShieldHealthMax()
}

void function OnWeaponOwnerChanged_Internal( entity weapon, WeaponOwnerChangedParams changeParams, string stopSignal )
{
	array<entity> allyList
	file.trackedAllys[ weapon.GetOwner() ] <- allyList
	if ( IsValid( changeParams.oldOwner ) )
	{
		 changeParams.oldOwner.Signal( stopSignal )
	}

	if ( IsValid( changeParams.newOwner ) && changeParams.newOwner.IsPlayer() )
	{
		




		thread TargetingHUD_Thread( changeParams.newOwner, stopSignal )

	}
}

void function OnWeaponOwnerChanged_ability_conduit_arc_flash( entity weapon, WeaponOwnerChangedParams changeParams )
{

	if ( weapon.GetOwner() == GetLocalClientPlayer() )

	{
		OnWeaponOwnerChanged_Internal( weapon, changeParams, "TargetingStop" )
	}
}





















bool function OnWeaponAttemptOffhandSwitch_ability_conduit_arc_flash( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return false

	return true
}

void function OnWeaponActivate_ability_conduit_arc_flash( entity weapon )
{









}

void function OnWeaponDeactivate_ability_conduit_arc_flash( entity weapon )
{



















}

void function OnWeaponReadyToFire_ability_conduit_arc_flash( entity weapon )
{











}















































































var function OnWeaponPrimaryAttack_ability_conduit_arc_flash( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	return true 
}


var function OnWeaponPrimaryAttackAnimEvent_ability_conduit_arc_flash( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity weaponOwner = weapon.GetWeaponOwner()


	if ( weaponOwner != GetLocalClientPlayer() )
		return


	string muzzleAttach





		muzzleAttach = MUZZLE_ATTACH

	weapon.PlayWeaponEffect( FX_TAC_MUZZLE_FLASH, FX_TAC_MUZZLE_FLASH, muzzleAttach )

	if ( weaponOwner.IsPlayer() )
	{
		PlayerUsedOffhand( weaponOwner, weapon )
	}
















	return weapon.GetAmmoPerShot()
}
































































bool function ConduitRevNerfOn()
{
	return GetCurrentPlaylistVarBool( "conduit_rev_nerf", true )
}

int function IsValidTacTarget( entity user, entity target, bool ignoreAngleWhenClose )
{
	if ( !IsValid( user ) )
		return eLockResult.FAILED_GENERIC

	if ( !IsValid( target ) )
		return eLockResult.FAILED_GENERIC













	if ( !IsFriendlyTeam( user.GetTeam(), target.GetTeam() ) )
		return eLockResult.FAILED_GENERIC

	if ( Bleedout_IsBleedingOut( target ) )
		return eLockResult.FAILED_GENERIC

	if ( target.IsPhaseShifted() )
		return eLockResult.FAILED_GENERIC

	if ( ConduitRevNerfOn() )
	{
		if ( IsInForgedShadows( target ) )
			return eLockResult.FAILED_GENERIC
	}






	if ( GetRespawnStatus( target ) != eRespawnStatus.NONE )
		return eLockResult.FAILED_GENERIC

	float distanceSqr = DistanceSqr( user.GetOrigin(), target.GetOrigin() )
	if ( ignoreAngleWhenClose && distanceSqr < ( tuning.minRange * tuning.minRange ) )
		return eLockResult.SUCCESS

	float effectiveRange = GetArcFlashMaxRange( user )
	float effectiveRangeSqr = effectiveRange * effectiveRange
	if ( distanceSqr > effectiveRangeSqr )
		return eLockResult.FAILED_OUT_OF_RANGE

	
	float minDot = tuning.targetingConeDot
	float dot = DotProduct( Normalize( target.GetWorldSpaceCenter() - user.CameraPosition() ), user.GetViewVector() )
	if ( dot < minDot )
		return eLockResult.FAILED_NOT_FACING_ALLY


	return eLockResult.SUCCESS
}

float function ScoreTarget( entity player, entity target )
{
	float score = 0.0
	if ( !IsValid( target ) )
		return score

	
	bool isValidTacTarget = IsValidTacTarget( player, target, true ) == eLockResult.SUCCESS
	if ( !isValidTacTarget )
		return score

	string scoreDebugString = ""











	float shieldFrac = 1.0
	if( target.GetShieldHealthMax() > 0 )
		shieldFrac = GetShieldHealthFrac( target )








	float shieldScore = GraphCapped( shieldFrac, 0.0, 1.0, tuning.weight_shield_frac, 0 )
	score += shieldScore
	scoreDebugString += "-shieldScore: " + shieldScore + "\n"

	
	if ( tuning.weight_dist > 0)
	{
		float distanceSqr = DistanceSqr( target.GetOrigin(), player.GetOrigin() )
		float maxRange = GetArcFlashMaxRange( player )
		float distanceScore = GraphCapped( distanceSqr, ( tuning.minRange * tuning.minRange ), ( maxRange * maxRange ), tuning.weight_dist, 0 )
		score += distanceScore
		scoreDebugString += "-distanceScore: " + distanceScore + "\n"
	}

	
	float dot = DotProduct( Normalize( target.GetWorldSpaceCenter() - player.CameraPosition() ), player.GetViewVector() )
	float coneScore = GraphCapped( dot, tuning.targetingConeDot, DOT_5DEGREE, 0, tuning.weight_angle )
	score += coneScore
	scoreDebugString += "-coneScore: " + coneScore + "\n"

	int overshieldAmt = target.GetTempshieldHealth()

	scoreDebugString = "Total: " + score + "\n" + scoreDebugString + "\nOvershield: " + overshieldAmt

	if( tuning.debugTargeting )
	{
		DebugDrawText( target.GetWorldSpaceCenter(), scoreDebugString ,false, 0.1 )
	}

	return score
}

























































































































































































































































































































































































































































































































































































































































































































int function GetArcFlashState( entity player )
{
	float severity = StatusEffect_GetSeverity( player, eStatusEffect.shields_repairing )

	
	int state = eArcFlashState.NONE
	if ( severity >= tuning.regenSeverity )
		state = eArcFlashState.CHARGE
	else if ( severity > tuning.tempShieldDecaySeverity )
		state = eArcFlashState.ACTIVE
	else if ( severity > 0 )
		state = eArcFlashState.DECAY

	return state
}















asset function GetRealShieldIcon( int shieldState )
{
	asset shieldIcon = $""

	switch ( shieldState )
	{
		case eShieldState.FULL:
			shieldIcon = $"rui/hud/character_abilities/conduit_tactical_spotting_1"
			break
		case eShieldState.HIGH:
			shieldIcon = $"rui/hud/character_abilities/conduit_tactical_spotting_4"
			break
		case eShieldState.LOW:
			shieldIcon = $"rui/hud/character_abilities/conduit_tactical_spotting_2"
			break
		case eShieldState.CRITICAL:
			shieldIcon = $"rui/hud/character_abilities/conduit_tactical_spotting_3"
			break
	}

	return shieldIcon
}

void function TargetingHUD_Thread( entity player, string stopSignal )
{
	EndSignal( player, "OnDeath" )
	EndSignal( player, "OnDestroy" )
	EndSignal( player, stopSignal )

	bool useOptimization = GetCurrentPlaylistVarBool( "conduit_passive_targeting_optimization", true )
	if( useOptimization )
	{
		if ( GetCurrentPlaylistVarBool( "conduit_passive_boxes_beacons", true ) )
		{
			thread ConduitPassiveNonPlayerRui_Thread( player, stopSignal )
		}
	}

	while ( true )
	{
		array<entity> allyArray = GetArrayOfPossibleAlliesForPlayer( player )

		if( !useOptimization )
		{
			if ( GetCurrentPlaylistVarBool( "conduit_passive_boxes_beacons", true ) )
			{
				PassiveConduit_ExtendPassiveObjectArray( player, allyArray )
			}
		}

		foreach ( ally in allyArray )
		{
			if ( !file.trackedAllys[player].contains(ally) )
			{
				thread ConduitPassiveTacticalPlayerRui_Thread( player, ally, stopSignal )
			}
		}
		WaitFrame()
	}
}

void function ConduitPassiveNonPlayerRui_Thread(  entity player, string stopSignal )
{
	if ( GetGameState() >= eGameState.Resolution )
		return

	Signal( player, "Stop_ConduitPassiveNonPlayerRui_Thread" )
	EndSignal( player, "Stop_ConduitPassiveNonPlayerRui_Thread" )

	EndSignal( player, stopSignal )
	EndSignal( player, "OnDestroy" )
	EndSignal( player, "OnDeath" )
	EndSignal( clGlobal.signalDummy, "Conduit_MoveToPodium" )

	var rui = RuiCreate( $"ui/conduit_simplified_ally_ui.rpak", clGlobal.topoFullScreen, RUI_DRAW_HUD, 0 )
	InitHUDRui( rui )
	RuiKeepSortKeyUpdated( rui, true, "pos" )

	RuiSetBool( rui, "isVisible", false )
	RuiSetBool( rui, "isBestTarget", false )
	RuiSetBool( rui, "showPassive", true )

	OnThreadEnd(
		function() : ( rui )
		{
			RuiDestroyIfAlive( rui )
		}
	)

	entity oldTarget = null
	while ( true )
	{
		
		entity target = player.GetPlayerNetEnt( CONDUIT_PASSIVE_BEST_TARGET_NETVAR )
		bool isVisible       = IsValid( target ) && !target.IsPlayer() && IsPlayerInValidTacState( player )
		RuiSetBool( rui, "isVisible", isVisible )

		if ( isVisible )
		{
			if( target != oldTarget )
			{
				int attachmentID = PassiveConduit_GetAttachmentIDForObject( target )
				if ( attachmentID == ATTACHMENTID_INVALID )
				{
					attachmentID = target.LookupAttachment( "REF" )
				}

				RuiTrackFloat3( rui, "pos", target, RUI_TRACK_POINT_FOLLOW, attachmentID  )
				oldTarget = target
			}

			RuiSetBool( rui, "enemyObstructing", CheckIfEnemyIsObstructing( player, target ) )

			
			const float MIN_TIME_TO_TRIGGER = 2.0
			float chargeEndTime       = player.GetPlayerNetTime( CONDUIT_PASSIVE_CHARGE_END_NETVAR )
			float chargeTimeRemaining = chargeEndTime != -1 ? max( chargeEndTime - Time(), 0.0 ) : MIN_TIME_TO_TRIGGER
			RuiSetFloat( rui, "passiveFill", 1.0 - chargeTimeRemaining / MIN_TIME_TO_TRIGGER )
		}

		WaitFrame()
	}
}

void function ConduitPassiveTacticalPlayerRui_Thread(  entity player, entity target, string stopSignal )
{
	if ( !IsValid( target ) )
		return

	if ( GetGameState() >= eGameState.Resolution )
		return

	EndSignal( target, "OnDestroy", "OnDeath" )
	EndSignal( target, "OnModelChanged" )
	EndSignal( player, stopSignal )
	EndSignal( player, "OnDestroy" )
	EndSignal( clGlobal.signalDummy, "Conduit_MoveToPodium" )

	file.trackedAllys[player].append(target)

	var rui = RuiCreate( $"ui/conduit_simplified_ally_ui.rpak", clGlobal.topoFullScreen, RUI_DRAW_HUD, RuiCalculateDistanceSortKey( player.EyePosition(), target.GetOrigin() ) )
	InitHUDRui( rui )

	RuiSetBool( rui, "isVisible", false )

	RuiKeepSortKeyUpdated( rui, true, "pos" )

	int attachmentID = target.LookupAttachment( "REF" )
	if ( target.IsPlayer() )
	{
		attachmentID = target.LookupAttachment( "CHESTFOCUS" )
	}	
	else
	{
		int objAtchID = PassiveConduit_GetAttachmentIDForObject( target )
		if ( objAtchID != ATTACHMENTID_INVALID )
			attachmentID = objAtchID
	}

	RuiTrackFloat3( rui, "pos", target, RUI_TRACK_POINT_FOLLOW, attachmentID  )


	entity tacticalWeapon       = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
	RuiTrackFloat( rui, "tacAmmoFrac", tacticalWeapon, RUI_TRACK_WEAPON_CLIP_AMMO_FRACTION )

	RuiTrackFloat( rui, "healTimeRemaining", target, RUI_TRACK_STATUS_EFFECT_TIME_REMAINING, eStatusEffect.shields_repairing )

	int teamMemberIndex = int( max( target.GetTeamMemberIndex(), 0 ) )
	vector teamMemberColor = GetKeyColor( COLORID_MEMBER_COLOR0, teamMemberIndex )
	RuiSetFloat3( rui, "teamMemberColor", SrgbToLinear( teamMemberColor / 255.0 ) )

	target.DoModelChangeScriptCallback( true )
	OnThreadEnd(
		function() : ( rui, target, player)
		{
			RuiDestroyIfAlive( rui )
			if ( IsValid(player) )
				file.trackedAllys[player].removebyvalue(target)

			if ( IsValid( target ) && target.IsPlayer() )
			{
				target.DoModelChangeScriptCallback( false )
				target.SetTargetInfoStatusIcon( $"" )
			}
		}
	)

	float shieldFracLast = -1.0
	while ( true )
	{
		
		entity passiveTarget = player.GetPlayerNetEnt( CONDUIT_PASSIVE_BEST_TARGET_NETVAR )
		bool isPassiveTarget = IsValid( passiveTarget ) && target == passiveTarget

		int tacTargetResult = IsValidTacTarget( player, target, false )
		bool isValidTacTarget = tacTargetResult == eLockResult.SUCCESS

		bool isVisible = ( isValidTacTarget || isPassiveTarget ) && IsPlayerInValidTacState( player )
		RuiSetBool( rui, "isVisible", isVisible )












		if( isVisible )
		{




			bool isOutOfRange = tacTargetResult == eLockResult.FAILED_OUT_OF_RANGE
			RuiSetBool( rui, "enemyObstructing", CheckIfEnemyIsObstructing( player, target ) )

			
			entity bestTarget = player.GetPlayerNetEnt( CONDUIT_ARC_FLASH_BEST_TARGET_NETVAR )
			bool isBestTarget = IsValid( bestTarget ) && target == bestTarget
			RuiSetBool( rui, "isBestTarget", isBestTarget )

			
			RuiSetBool( rui, "showPassive", isPassiveTarget )
			if ( isPassiveTarget )
			{
				const float MIN_TIME_TO_TRIGGER = 2.0
				float chargeEndTime       = player.GetPlayerNetTime( CONDUIT_PASSIVE_CHARGE_END_NETVAR )
				float chargeTimeRemaining = chargeEndTime != -1 ? max( chargeEndTime - Time(), 0.0 ) : MIN_TIME_TO_TRIGGER
				RuiSetFloat( rui, "passiveFill", 1.0 - chargeTimeRemaining / MIN_TIME_TO_TRIGGER )
			}

			
			if ( target.IsPlayer() )
			{
				float shieldFrac = GetShieldHealthFrac( target )
				int shieldState  = eShieldState.INVALID

				if ( shieldFracLast != shieldFrac )
				{
					shieldFracLast = shieldFrac

					const float SHIELD_FRAC_CRITICAL = 0.2
					const float SHIELD_FRAC_SAFE = 0.6

					if ( shieldFrac <= SHIELD_FRAC_CRITICAL )
						shieldState = eShieldState.CRITICAL
					else if ( shieldFrac <= SHIELD_FRAC_SAFE )
						shieldState = eShieldState.LOW
					else if ( shieldFrac < 1.0 )
						shieldState = eShieldState.HIGH
					else
						shieldState = eShieldState.FULL

					RuiSetAsset( rui, "shieldIcon", GetRealShieldIcon( shieldState ) )
				}

				
				if ( target.GetPlayerNetBool( TEMPSHIELD_ACTIVE_NETVAR ) )
				{
					
					int state = GetArcFlashState( target )
					if ( state != eArcFlashState.NONE )
					{
						RuiSetInt( rui, "activeState", state )
						RuiSetFloat( rui, "healTimeDuration", GetArcFlashDuration( player, state ) )
					}

					SetUnitFrameOvershieldChargingState( target, state == eArcFlashState.CHARGE )

					if ( !isOutOfRange )
						target.SetTargetInfoStatusIcon( $"rui/hud/character_abilities/conduit_tactical_enemy_shielded" )
					else
						target.SetTargetInfoStatusIcon( $"" )
				}
				else
				{
					RuiSetInt( rui, "activeState", eArcFlashState.NONE )

					SetUnitFrameOvershieldChargingState( target, false )

					if ( !isOutOfRange )
						target.SetTargetInfoStatusIcon( GetRealShieldIcon( shieldState ) )
					else
						target.SetTargetInfoStatusIcon( $"" )
				}
			}
		}
		else
		{
			shieldFracLast = -1.0
		}

		WaitFrame()
	}
}

bool function IsPlayerInValidTacState( entity player )
{
	if ( Bleedout_IsBleedingOut(player) )
		return false

	if ( player.Player_IsSkydiving() )
		return false

	if ( player.IsDrivingVehicle() )
		return false

	return true
}




void function ArcFlash_StartShieldsRepairing( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	entity viewPlayer = GetLocalViewPlayer()

	thread ArcFlash_ShieldsRepairingThread( viewPlayer )
}

void function ArcFlash_StopShieldsRepairing( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	ent.Signal( "ArcFlash_EndShieldsRepairing" )
}

void function ArcFlash_StartShieldsRepairingFX( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	entity player = GetLocalClientPlayer()

	int fxID = GetParticleSystemIndex( FX_TEMPSHIELD_1P )
	entity cockpit = ent.GetCockpit()
	if ( !IsValid(cockpit) )
		return
	file.fxHandle = StartParticleEffectOnEntity( cockpit, fxID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( file.fxHandle, true )
	EffectSetControlPointVector( file.fxHandle, 1, TEMPSHIELD_COLOR )

	if( PlayerHasPassive( player, ePassives.PAS_CONDUIT ) && PlayerHasPassive( player, ePassives.PAS_TAC_UPGRADE_TWO ) )
	{
		int instantFxID = GetParticleSystemIndex( FX_TEMPSHIELD_1P_UPG_INSTANT )
		file.instantFxHandle = StartParticleEffectOnEntity( cockpit, instantFxID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
		EffectSetIsWithCockpit( file.instantFxHandle, true )
		EffectSetControlPointVector( file.instantFxHandle, 1, TEMPSHIELD_COLOR )
	}
}

void function ArcFlash_StopShieldsRepairingFX( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	if ( EffectDoesExist( file.fxHandle ) )
		EffectStop( file.fxHandle, false, true )

	if ( EffectDoesExist( file.instantFxHandle ) )
		EffectStop( file.instantFxHandle, false, true )
}

var function GetConduitShieldRui()
{
	return file.shieldsRepairingRui
}

void function ArcFlash_ShieldsRepairingThread( entity player )
{
	player.EndSignal( "ArcFlash_EndShieldsRepairing" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )

	int state = GetArcFlashState( player )
	if ( state == eArcFlashState.NONE )
		return

	
	if ( file.shieldsRepairingRui == null )
	{
		file.shieldsRepairingRui = CreateCockpitPostFXRui( $"ui/shields_repairing_indicator.rpak", HUD_Z_BASE )
	}

	RuiTrackFloat( file.shieldsRepairingRui, "timeRemaining", player, RUI_TRACK_STATUS_EFFECT_TIME_REMAINING, eStatusEffect.shields_repairing )

	
	OnThreadEnd(
		function() : (player, state )
	{
		if ( IsValid( player ) )
		{
			SetCustomPlayerInfoOvershieldChargingState( player, false )
		}

		RuiDestroyIfAlive( file.shieldsRepairingRui )
		file.shieldsRepairingRui = null

		if ( state == eArcFlashState.DECAY && !player.GetPlayerNetBool( TEMPSHIELD_ACTIVE_NETVAR ) )
			AddPlayerHint( 4.0, 0.5, $"", "#HINT_CONDUIT_SHIELDS_DEPLETED" )
	}
	)

	
	while ( true )
	{
		RuiSetInt( file.shieldsRepairingRui, "state", state )
		RuiSetFloat( file.shieldsRepairingRui, "timeTotal", GetArcFlashDuration( player, state ) )

		SetCustomPlayerInfoOvershieldChargingState( player, state == eArcFlashState.CHARGE )

		WaitFrame()
		state = GetArcFlashState( player )
	}
}

void function Conduit_OnGameState_Podium()
{
	Signal( clGlobal.signalDummy, "Conduit_MoveToPodium" )
}


#if DEV
void function DebugScreenInfo( entity player, array<entity> allyList, entity bestTarget )
{
	
	
	vector color = <0, 100, 200>
	string text  = "Conduit:"

	
	text += "\n# Allys: " + allyList.len()

	text += "\nBestTarget:" + bestTarget

	DebugDrawScreenTextWithColor( 0.7, 0.8, text, color )
}

void function DebugDrawLockOns( entity player, array<entity> allyList, entity bestTarget )
{
	if ( !IsValid(player) )
		return


	foreach( target in allyList )
	{
		if( IsValid(target) )
		{
			DebugDrawSphere( target.GetWorldSpaceCenter(), 15, COLOR_CYAN, true, 0.1 )
			float thisLockScore = ScoreTarget( player, target )
			if ( target == bestTarget )
			{
				DebugDrawText( target.EyePosition(), "BEST", false, 0.1 )
			}
		}
	}
}
#endif
