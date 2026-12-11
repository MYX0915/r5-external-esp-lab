global function MpWeaponPhaseBreach_Init
global function OnWeaponActivate_weapon_phase_breach
global function OnWeaponDeactivate_weapon_phase_breach
global function OnWeaponPrimaryAttack_ability_phase_breach
global function OnWeaponPrimaryAttackAnimEvent_ability_phase_breach
global function OnWeaponAttemptOffhandSwitch_weapon_phase_breach

global function OnCreateClientPreviewFX_phase_breach
global function OnUpdateClientPreviewFX_phase_breach
global function OnDestroyClientPreviewFX_phase_breach





global function ServerToClient_PhaseBreachPortalCancelled
#if DEV
global function DEV_ClearTargetingData
global function DEV_ToggleAshValidation
#endif



const vector BREACH_OFFSET = <0, 0, 42>
const vector BREACH_HULLCHECK_MINS   = <-5.0, -5.0, 36.0 - 5.0>
const vector BREACH_HULLCHECK_MAXS   = < 5.0,  5.0, 36.0 + 5.0>
const float MIN_VIEW_DOT = DOT_15DEGREE
const float TRACE_HEIGHT_SIN = DOT_75DEGREE
const float DOWN_TRACE_DISTANCE = 1000.0
const float BACK_TRACE_STEP_DIST = 200.0
const float TUNNEL_STEP_DIST = 16.0
const float MIN_DIST_FROM_PLAYER = 200.0


const string PLACEMENT_FAILED_HINT = "#PHASE_BREACH_CANT_PLACE"
const string PHASE_BREACH_WEAPON_NAME = "mp_weapon_phase_breach"
global const string PHASE_BREACH_BLOCKER_SCRIPTNAME = "phase_breach_blocker"
global const string PHASE_BREACH_PORTAL_MARKER_SCRIPTNAME = "portal_marker"


const string SOUND_PORTAL_ENTRANCE_OPEN_1P = "Ash_PhaseBreach_Activate_1p"
const string SOUND_PORTAL_ENTRANCE_OPEN_3P = "Ash_PhaseBreach_Activate_3p"
const string SOUND_PORTAL_EXIT_OPEN = "Ash_PhaseBreach_PortalOpen_Exit_3p"
const string SOUND_PORTAL_LOOP = "Ash_PhaseBreach_Portal_Loop" 
const string SOUND_PORTAL_CLOSE = "Ash_PhaseBreach_Portal_Expire" 




const string FUNCNAME_ENEMY_BREACHED_NEARBY = "PhaseBreach_EnemyBreachedNearby"
const string FUNC_BREACH_FAILED = "ServerToClient_PhaseBreachPortalCancelled"

const string ABILITY_USED_MOD = "ability_used_mod"


const asset BREACH_TARGET_FX = $"P_ar_ping_squad_CP_altZ"
const asset BREACH_STARTPOINT_FX = $"P_ash_breach_start"
const asset BREACH_ENDPOINT_FX = $"P_ash_breach_end"
const asset BREACH_AIM_FX = $"P_wrp_trl_end"

const asset BREACH_FX_AR_DIR = $"P_ar_ping_wall_dir_CP"
const asset BREACH_FX_AR_INVALID = $"P_mm_breach_arc_end_fail"
const asset BREACH_RANGE_FX = $"P_ash_breach_range"



const bool DEBUG_DRAW_TARGETING 		= false
const bool DEBUG_DRAW_PLACEMENT_TRACES 	= false
const bool DEBUG_DRAW_ENDING_SCORES    	= false
const bool DEBUG_DRAW_PUSHER_MOVEMENT  	= false
const bool DEBUG_DRAW_OLD_VERSION  		= false

bool DEV_DO_VALIDATION = false
const bool LOG_VALIDATION_DATA = false
const bool DEBUG_DRAW_VALIDATION = false


const int BREACH_VERSION = 2


global enum PhaseBreach_DebugStep
{
	All = -1,
	None = 0,
	InitialPosCheck,
	EyeTrace,
	WallUp,
	FindGround,
	CheckSpace,
	CheckLos,
	ScorePoints
}

struct PhaseBreachTargetInfo
{
	array<vector> posList
	vector        finalPos
	float         pathDistance

	vector        startPos
	bool 		  startCrouched
	bool 		  startBlocked

	vector		eyeTracePos
	vector		eyeTraceNormal

	vector		eyeDir
	vector		debugStartPos

	float         portalQuality = -1
}

struct PhaseBreachTraceResults
{
	TraceResults& results
	vector        adjustedEndPos
	bool          foundValidEnd
}

struct
{





	float baseDist = 75 * METERS_TO_INCHES
	float upgradedDist = 100 * METERS_TO_INCHES




	float travelTimeMax = 2.5
	float travelTimeMin = 0.5
	float speed = 1200.0
	float maxAngleForFullDist = 45.0
	float maxEndingMoverSpeedSqr = 12.0 
	bool  allowStartOnMovers = true
	bool  allowEndOnMovers = true

	bool breachPersistsWhenAshDies = true

	bool useContinueGroundDetection = true

} tuning

struct
{
	table<entity, PhaseTunnelPortalData>          triggerStartpoint
	table<entity, PhaseBreachTargetInfo>          portalTargetTable
	table<entity, PhaseTunnelData>                tunnelData




		int		targetingFxHandle
		int    	targetingFxHandleDir
		int    	targetingInvalidFxHandle
		int 	rangeFxHandle
		string targetingHint
		entity previewFxParent
		entity wallPreviewFxParent


	array<string> invalidTriggerEndingTypes = ["trigger_slip", "trigger_out_of_bounds", "trigger_networked_out_of_bounds"]

#if DEV
		int numTargetingRuns
		int newTargetingHits
		int oldTargetingHits

		table<int, string> newTargetingWins
		table<int, string> oldTargetingWins
		table<int, string> oldTargetingBetter

		float newAvgScore
		float oldAvgScore
#endif
} file

void function MpWeaponPhaseBreach_Init()
{
	RegisterTuningStruct( "tuning", "ash_phase_breach_" )
	tuning.maxEndingMoverSpeedSqr = pow( tuning.maxEndingMoverSpeedSqr, 2.0 )

	PrecacheParticleSystem( BREACH_ENDPOINT_FX )
	PrecacheParticleSystem( BREACH_TARGET_FX )
	PrecacheParticleSystem( BREACH_AIM_FX )
	PrecacheParticleSystem( BREACH_STARTPOINT_FX )
	PrecacheParticleSystem( BREACH_FX_AR_DIR )
	PrecacheParticleSystem( BREACH_FX_AR_INVALID )
	PrecacheParticleSystem( BREACH_RANGE_FX )

	PrecacheScriptString( PHASE_BREACH_PORTAL_MARKER_SCRIPTNAME )
	PrecacheScriptString( PHASE_BREACH_BLOCKER_SCRIPTNAME )

	Remote_RegisterClientFunction( FUNC_BREACH_FAILED )

	









}

float function GetPhaseBreachDistanceForPlayer( entity player )
{












	if ( IsValid( player ) && PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_THREE ) )
	{
		return tuning.upgradedDist
	}
	return tuning.baseDist
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________WeaponFuncs___________________________(){}
#endif
void function OnWeaponActivate_weapon_phase_breach( entity weapon )
{
	bool serverOrPredicted = IsServer() || (InPrediction() && IsFirstTimePredicted())
	if ( serverOrPredicted )
	{
		weapon.RemoveMod( ABILITY_USED_MOD )
	}



	entity owner = weapon.GetWeaponOwner()
	if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
	{
		TwoStepUltData data
		TwoStepUlt_CreateRui( data )
	}


}


void function OnWeaponDeactivate_weapon_phase_breach( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( player in file.portalTargetTable )
		delete file.portalTargetTable[player]













	entity owner = weapon.GetWeaponOwner()
	if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
	{
		thread TwoStepUlt_DestroyRui()
	}


}


bool function OnWeaponAttemptOffhandSwitch_weapon_phase_breach( entity weapon )
{
	return true
}


var function OnWeaponPrimaryAttack_ability_phase_breach( entity weapon, WeaponPrimaryAttackParams params )
{
	entity player = weapon.GetWeaponOwner()

	if ( !IsValid( player ) || player.IsPhaseShifted() )
		return 0

	PhaseBreachTargetInfo info = GetPhaseBreachTargetInfo( player )

	if ( info.portalQuality <= 0 )
		return 0

	file.portalTargetTable[player] <- info

	StatusEffect_AddTimed( player, eStatusEffect.move_slow, 0.5, 0.5, 0.0 )






	return weapon.GetAmmoPerShot()
}


var function OnWeaponPrimaryAttackAnimEvent_ability_phase_breach( entity weapon, WeaponPrimaryAttackParams params )
{
	entity player = weapon.GetWeaponOwner()

	if ( !IsValid( player ) || !(player in file.portalTargetTable) )
		return 0

	if ( player.IsPhaseShifted() )
	{
		delete file.portalTargetTable[player]
		return 0
	}

	bool serverOrPredicted = IsServer() || (InPrediction() && IsFirstTimePredicted())
	if ( serverOrPredicted )
	{
		weapon.AddMod( ABILITY_USED_MOD )
	}

	PhaseBreachTargetInfo info = file.portalTargetTable[player]

	PlayerUsedOffhand( player, weapon, false )




































	return 0
}



void function OnCreateClientPreviewFX_phase_breach( entity weapon, entity player )
{
	int rangeId = GetParticleSystemIndex( BREACH_RANGE_FX )
	file.rangeFxHandle  = StartParticleEffectOnEntity( player, rangeId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetControlPointVector( file.rangeFxHandle, 1, <GetPhaseBreachDistanceForPlayer( player ), 0, 0> )
	file.previewFxParent = CreateClientSidePropDynamic( <0,0,0>, <0,0,0>, $"mdl/dev/empty_model.rmdl" )
	file.wallPreviewFxParent = CreateClientSidePropDynamic( <0,0,0>, <0,0,0>, $"mdl/dev/empty_model.rmdl" )
}

void function OnUpdateClientPreviewFX_phase_breach( entity weapon, entity player )
{
	int fxID		= GetParticleSystemIndex( BREACH_TARGET_FX )
	int wallDownFXID	= GetParticleSystemIndex(BREACH_FX_AR_DIR )

	PhaseBreachTargetInfo info
	if ( player in file.portalTargetTable )
		info = file.portalTargetTable[ player ]
	else
	{
		PerfStart( PerfIndexClient.PhaseBreach_GetPosition )
		info = GetPhaseBreachTargetInfo( player  )
		PerfEnd( PerfIndexClient.PhaseBreach_GetPosition )

#if DEV
			if( DEV_DO_VALIDATION )
				DEV_ValidateAgainstOldTargeting( player, info )
#endif
		
	}

	if ( info.portalQuality > 0 )
	{
		if ( !EffectDoesExist( file.targetingFxHandle ) )
		{
			file.targetingFxHandle = StartParticleEffectOnEntity( file.previewFxParent, fxID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
			EffectSetControlPointVector( file.targetingFxHandle, 1, TEAM_COLOR_FRIENDLY )
		}

		file.previewFxParent.SetOrigin( info.finalPos )

		if ( !EffectDoesExist( file.targetingFxHandleDir ) )
		{
			file.targetingFxHandleDir = StartParticleEffectOnEntity( file.wallPreviewFxParent, wallDownFXID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
		}

		const float VFX_Z_DIFF_THRESHOLD = 50
		float finalPosZDiff = info.finalPos.z - info.eyeTracePos.z

		float distSq = DistanceSqr( FlattenVec( info.finalPos ), FlattenVec( info.eyeTracePos ) )
		const float VFX_FLAT_Z_THRESHOLD = 100

		if ( distSq <= (VFX_FLAT_Z_THRESHOLD*VFX_FLAT_Z_THRESHOLD) && ( finalPosZDiff > VFX_Z_DIFF_THRESHOLD/3 || finalPosZDiff <= -VFX_Z_DIFF_THRESHOLD ) )
		{
			vector fxNormal = info.eyeTraceNormal
			if ( fxNormal == ZERO_VECTOR )
				fxNormal = -player.GetViewForward()

			vector endAngles = VectorToAngles( fxNormal )
			file.wallPreviewFxParent.SetOrigin( info.eyeTracePos )
			file.wallPreviewFxParent.SetAngles( endAngles )
			EffectSetControlPointVector( file.targetingFxHandleDir, 1, TEAM_COLOR_FRIENDLY )
			EffectSetControlPointVector( file.targetingFxHandleDir, 2, info.eyeTracePos )
		}
		else
		{
			EffectSetControlPointVector( file.targetingFxHandleDir, 1, ZERO_VECTOR )
		}

		if ( finalPosZDiff > 0 )
			EffectSetControlPointVector( file.targetingFxHandleDir, 3, <1,0,0> )
		else
			EffectSetControlPointVector( file.targetingFxHandleDir, 3, <0,0,0> )

		HidePlayerHint( file.targetingHint )
		file.targetingHint = ""
	}
	else
	{
		if ( EffectDoesExist( file.targetingFxHandle ) )
		{
			EffectStop( file.targetingFxHandle, true, false )
		}
		if ( EffectDoesExist( file.targetingFxHandleDir ) )
		{
			EffectStop( file.targetingFxHandleDir, true, false )
		}

		file.targetingHint = PLACEMENT_FAILED_HINT
		AddPlayerHint( 60.0, 0, $"", file.targetingHint )
	}
}
void function OnDestroyClientPreviewFX_phase_breach( entity weapon, entity player )
{
	if ( EffectDoesExist( file.targetingFxHandle ) )
		EffectStop( file.targetingFxHandle, true, true )
	if ( EffectDoesExist( file.targetingFxHandleDir ) )
		EffectStop( file.targetingFxHandleDir, true, true )
	if ( EffectDoesExist( file.targetingInvalidFxHandle ) )
		EffectStop( file.targetingInvalidFxHandle, true, true )

	if ( file.targetingHint != "'" )
		HidePlayerHint( file.targetingHint )

	if ( EffectDoesExist( file.rangeFxHandle ) )
		EffectStop( file.rangeFxHandle, false, true )

	if ( IsValid( file.previewFxParent ) )
		file.previewFxParent.Destroy()

	if ( IsValid( file.wallPreviewFxParent ) )
		file.wallPreviewFxParent.Destroy()
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________TunnelCreated_Server___________________________(){}
#endif



















































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________PlacementLogic___________________________(){}
#endif
PhaseBreachTargetInfo function GetPhaseBreachTargetInfo( entity player )
{
	vector playerPos = player.GetOrigin()
	vector eyePos = player.EyePosition()
	vector eyeDir = player.GetViewVector()
	eyeDir = Normalize( eyeDir )
	vector eyeAngles = player.EyeAngles()
	vector mins = player.GetPlayerMins()
	vector maxs = player.GetPlayerMaxs()

#if DEV
	s_desiredStep = GetConVarInt( "gwut_debug_step" )
	s_desiredSubstep = GetConVarInt( "gwut_debug_substep" )
	s_currentSubstep = -1
#endif

	return GetPhaseBreachTargetInfoFromPos( player, playerPos, eyePos, eyeDir, eyeAngles, mins, maxs )
}



PhaseBreachTargetInfo function GetPhaseBreachTargetInfoFromPos( entity player, vector playerPos, vector eyePos, vector eyeDir, vector eyeAngles, vector mins, vector maxs, bool skipInitialCheck = false )
{
	PhaseBreachTargetInfo info
	info.startPos   = playerPos
	info.finalPos   = playerPos
	info.startCrouched = player.IsCrouched()
	info.eyeTracePos = ZERO_VECTOR
	info.eyeTraceNormal = ZERO_VECTOR
	info.eyeDir = eyeDir
	info.debugStartPos = playerPos

	
	if ( !tuning.allowStartOnMovers )
	{
		entity groundEnt = player.GetGroundEntity()
		if ( GetPusherEnt( groundEnt ) )
			return info
	}

	
	if ( !skipInitialCheck )
	{
		
		
		if ( !PhaseTunnel_IsPortalExitPointValid( player, info.startPos, player, true, info.startCrouched, ShowDebugDisplay(PhaseBreach_DebugStep.InitialPosCheck) ) )
		{
			info.startBlocked = true
			return info
		}
	}

	float rangeNormal = GetPhaseBreachDistanceForPlayer( player )

	
	float pitchClamped   = clamp( eyeAngles.x, -tuning.maxAngleForFullDist, tuning.maxAngleForFullDist )
	float rangeEffective = rangeNormal / deg_cos( pitchClamped )

	array<entity> ignoredEnts = [ player ]

	
	
	PhaseBreachTraceResults eyeTrace = DoEyeTrace( player, eyePos, eyeDir, rangeEffective, ignoredEnts, mins, maxs )

#if DEV
	if ( ShowDebugDisplay( PhaseBreach_DebugStep.EyeTrace ) )
	{
		vector debugColor = eyeTrace.results.fraction < 1.0 ? COLOR_GREEN : COLOR_RED
		DebugDrawSphere(  eyeTrace.results.endPos, 10, debugColor, false, 0.1 )
	}

	if ( ShowDebugDisplay( PhaseBreach_DebugStep.EyeTrace ) )
	{
		vector adjustedColor = eyeTrace.foundValidEnd ? COLOR_GREEN : COLOR_ORANGE
		DebugDrawSphere(  eyeTrace.adjustedEndPos, 5, adjustedColor, false, 0.1 )
	}

	if ( ShowDebugDisplay( PhaseBreach_DebugStep.EyeTrace ) )
	{
		float distMeters = Distance( eyeTrace.results.endPos, info.startPos ) * INCHES_TO_METERS
		string text = "Ash Ult: " +
						"\nRange " + distMeters + "/" + (rangeNormal*INCHES_TO_METERS) +
						"\nEffective: " + (rangeEffective*INCHES_TO_METERS)
		DebugDrawScreenText( 0.1, 0.6, text )
	}
#endif

	info.eyeTracePos = eyeTrace.results.endPos
	info.eyeTraceNormal = eyeTrace.results.surfaceNormal
	
	if ( eyeTrace.foundValidEnd && IsBreachPositionValid( player, eyeTrace.adjustedEndPos, eyeTrace.results.hitEnt, eyePos, eyeDir, eyeTrace.results.surfaceNormal, mins, maxs, PhaseBreach_DebugStep.EyeTrace ) )
	{
		bool success = GenerateBreachPathInfo( player, info, eyeTrace.adjustedEndPos )

		if ( success )
		{
			info.portalQuality = FLT_MAX
			return info
		}
	}

	info.eyeTracePos = eyeTrace.results.endPos
	info.eyeTraceNormal = eyeTrace.results.surfaceNormal

	
	array<vector> possibleEndings

	if ( eyeTrace.results.fraction < 1.0 )
	{
		PerfStart( PerfIndexClient.PhaseBreach_WallToTop )
		bool surfaceIsWall = !IsNormalVertical( eyeTrace.results.surfaceNormal )

		if ( surfaceIsWall )
		{
			vector flattenedEyeDir = FlattenNormalizeVec( eyeDir )

			const float LEDGE_CHECK_UP = DOWN_TRACE_DISTANCE/2
			const float LEDGE_CHECK_BACK = 24
			float debugDrawTime = ShowDebugDisplay( PhaseBreach_DebugStep.WallUp ) ? 0.1 : 0.0

			vector wallTraceMaxs = <maxs.x,maxs.y,PHASE_TUNNEL_CROUCH_HEIGHT>
			vector wallToTopNormal = -flattenedEyeDir

			float eyeVsWallDot = DotProduct( eyeTrace.results.surfaceNormal, -flattenedEyeDir )
			if ( eyeVsWallDot < DOT_45DEGREE )
				wallToTopNormal = eyeTrace.results.surfaceNormal

			WallToTopResults results
			float checkUpDistance = LEDGE_CHECK_UP
			while( !results.found && checkUpDistance > 0)
			{
				results = TraceFromWallToTop( eyeTrace.results.endPos, wallToTopNormal, [ player ], LEDGE_CHECK_BACK, checkUpDistance, TRACE_MASK_PLAYERSOLID_BRUSHONLY, TRACE_COLLISION_GROUP_PLAYER, debugDrawTime, true, mins, wallTraceMaxs )
				checkUpDistance -= PHASE_TUNNEL_CROUCH_HEIGHT
			}

			if ( results.found && IsBreachPositionValid( player, results.pos, results.hitEnt, eyePos, eyeDir, results.normal, mins, maxs, PhaseBreach_DebugStep.WallUp ) )
			{
				possibleEndings.append( results.pos )
			}
#if DEV
			else
			{
				if ( results.found && ShowDebugDisplay( PhaseBreach_DebugStep.WallUp ) )
					DebugDrawText( results.pos, "Wall invalid", false, 0.1 )
			}
#endif
		}
		PerfEnd( PerfIndexClient.PhaseBreach_WallToTop )
	}

	
	{
		TraceResults downTrace = TraceHull( eyeTrace.adjustedEndPos, eyeTrace.adjustedEndPos - <0.0, 0.0, DOWN_TRACE_DISTANCE>, <-5,-5,-5>, <5,5,5>, ignoredEnts, TRACE_MASK_ABILITY_HULL, TRACE_COLLISION_GROUP_PLAYER, UP_VECTOR, player )

#if DEV
		if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
			DebugDrawSphere( downTrace.endPos, 5.0, COLOR_GREEN, false, 0.1 )
#endif

		if ( downTrace.fraction < 1.0 )
		{
			TraceResults hullTrace = DoHullTraceForExit( player, mins, maxs, downTrace.endPos )

			if ( !hullTrace.startSolid && IsBreachPositionValid( player, hullTrace.endPos, hullTrace.hitEnt != null ? hullTrace.hitEnt : downTrace.hitEnt, eyePos, eyeDir, downTrace.surfaceNormal, mins, maxs, PhaseBreach_DebugStep.FindGround ) )
			{
				possibleEndings.append( hullTrace.endPos )
			}
		}
	}

	
	if ( tuning.useContinueGroundDetection )
	{
		Assert( asin(MIN_VIEW_DOT) == acos(TRACE_HEIGHT_SIN), "Please update the two const to keep them aligned!")

		vector singleStepVec = eyeDir * BACK_TRACE_STEP_DIST
		vector currentAirPos = eyeTrace.adjustedEndPos - singleStepVec
		float distFromPlayer = Distance(eyeTrace.adjustedEndPos, eyePos) - BACK_TRACE_STEP_DIST
		bool eyeAngleAboveHorizon = DotProduct( eyeDir, UP_VECTOR ) > 0.0
		int i = 0

		vector findGroundTraceMins = <-0.01,-0.01,0>
		vector findGroundTraceMaxs = <0.01,0.01,BACK_TRACE_STEP_DIST>

		vector findImpactTraceMins = <-0.02,-0.02,-0.02>
		vector findImpactTraceMaxs = < 0.02, 0.02, 0.02>
		vector findImpactFudgeVec = eyeDir * 1.0

		const int TOTAL_TARGET_POSITION_COUNT = 5
		while ( possibleEndings.len() < TOTAL_TARGET_POSITION_COUNT && distFromPlayer > MIN_DIST_FROM_PLAYER && (DotProduct( eyeTrace.adjustedEndPos - eyePos, currentAirPos - eyePos ) > 0) )
		{
			
			float endZOffset = min (Distance(currentAirPos, eyePos) * TRACE_HEIGHT_SIN, DOWN_TRACE_DISTANCE)

			
			
			
			
			
			
			
			
			

			TraceResults airDownTrace = TraceHull( currentAirPos, currentAirPos - <0.0, 0.0, endZOffset>, findGroundTraceMins, findGroundTraceMaxs, ignoredEnts, TRACE_MASK_ABILITY_HULL, TRACE_COLLISION_GROUP_PLAYER, eyeDir, player )

#if DEV
			if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
				DebugDrawSphere( currentAirPos, 5.0, COLOR_CYAN, false, 0.1 )
			if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
				DebugDrawSphere( airDownTrace.endPos, 5.0, COLOR_MAGENTA, false, 0.1 )
#endif

			if ( airDownTrace.fraction < 1.0 )
			{
				
				vector impactPointTraceStart = eyeAngleAboveHorizon ? airDownTrace.endPos + singleStepVec + findImpactFudgeVec : airDownTrace.endPos - findImpactFudgeVec
				vector impactPointTraceEnd = eyeAngleAboveHorizon ? airDownTrace.endPos - findImpactFudgeVec : airDownTrace.endPos + singleStepVec + findImpactFudgeVec
				
				TraceResults impactPointTrace = TraceHull( impactPointTraceStart, impactPointTraceEnd, findImpactTraceMins, findImpactTraceMaxs, ignoredEnts, TRACE_MASK_ABILITY_HULL, TRACE_COLLISION_GROUP_PLAYER, eyeDir, player )

				vector impactPoint = impactPointTrace.endPos
				if ( impactPointTrace.startSolid )
				{
					impactPoint = impactPointTraceStart
				}

				TraceResults hullTrace = DoHullTraceForExit( player, mins, maxs, impactPointTrace.endPos, 12.0, 1.0 )

				if ( !hullTrace.startSolid && IsBreachPositionValid( player, hullTrace.endPos, hullTrace.hitEnt != null ? hullTrace.hitEnt : impactPointTrace.hitEnt, eyePos, eyeDir, hullTrace.fraction < 1.0 ? hullTrace.surfaceNormal : airDownTrace.surfaceNormal, mins, maxs, PhaseBreach_DebugStep.FindGround ) )
				{
					possibleEndings.append( hullTrace.endPos )
				}
#if DEV
				else if ( hullTrace.startSolid )
				{
					if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
						DebugDrawText( hullTrace.endPos, "" + i + " HT startSolid", false, 0.1 )
				}
				else
				{
					if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
						DebugDrawText( hullTrace.endPos, "" + i + " Invalid", false, 0.1 )
				}
#endif

			}
#if DEV
			else
			{
				if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
					DebugDrawText( airDownTrace.endPos, "" + i + " Missed", false, 0.1 )
			}
#endif

			i++
			distFromPlayer -= BACK_TRACE_STEP_DIST
			currentAirPos -= eyeDir * BACK_TRACE_STEP_DIST
		}
	}
	else
	{
		vector airPos = eyeTrace.adjustedEndPos - eyeDir * BACK_TRACE_STEP_DIST
		float distFromPlayer = Distance(eyeTrace.adjustedEndPos, eyePos) - BACK_TRACE_STEP_DIST
		int i = 0

		while ( possibleEndings.len() < 10 && distFromPlayer > MIN_DIST_FROM_PLAYER && (DotProduct( eyeTrace.adjustedEndPos - eyePos, airPos - eyePos ) > 0) )
		{
			Assert( asin(MIN_VIEW_DOT) == acos(TRACE_HEIGHT_SIN), "Please update the two const to keep them aligned!")
			
			float endZPos = min (Distance(airPos, eyePos) * TRACE_HEIGHT_SIN, DOWN_TRACE_DISTANCE)

			TraceResults airDownTrace = TraceHull( airPos, airPos - <0.0, 0.0, endZPos>, <-5,-5,-5>, <5,5,5>, ignoredEnts, TRACE_MASK_ABILITY_HULL, TRACE_COLLISION_GROUP_PLAYER, UP_VECTOR, player )

#if DEV
			if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
				DebugDrawSphere( airPos, 5.0, COLOR_CYAN, false, 0.1 )
			if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
				DebugDrawSphere( airDownTrace.endPos, 5.0, COLOR_MAGENTA, false, 0.1 )
#endif

			if ( airDownTrace.fraction < 1.0 )
			{
				TraceResults hullTrace = DoHullTraceForExit( player, mins, maxs, airDownTrace.endPos )

				if ( !hullTrace.startSolid && IsBreachPositionValid( player, hullTrace.endPos, hullTrace.hitEnt != null ? hullTrace.hitEnt : airDownTrace.hitEnt, eyePos, eyeDir, airDownTrace.surfaceNormal, mins, maxs, PhaseBreach_DebugStep.FindGround ) )
				{
					possibleEndings.append( hullTrace.endPos )
				}
#if DEV
				else if ( hullTrace.startSolid )
				{
					if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
						DebugDrawText( hullTrace.endPos, "" + i + " HT startSolid", false, 0.1 )
				}
				else
				{
					if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
						DebugDrawText( hullTrace.endPos, "" + i + " Invalid", false, 0.1 )
				}
#endif
			}
#if DEV
			else
			{
				if ( ShowDebugDisplay( PhaseBreach_DebugStep.FindGround ) )
					DebugDrawText( airDownTrace.endPos, "" + i + " Missed", false, 0.1 )
			}
#endif

			i++
			distFromPlayer -= BACK_TRACE_STEP_DIST
			airPos -= eyeDir * BACK_TRACE_STEP_DIST
		}
	}
	PerfStart( PerfIndexClient.PhaseBreach_ScorePos )
	PortalEndingSortStruct end = GetBestEnding( possibleEndings, player,eyeDir, eyePos, info )
	PerfEnd( PerfIndexClient.PhaseBreach_ScorePos )
	return info
}

PhaseBreachTraceResults function DoEyeTrace( entity realmEnt, vector eyePos, vector eyeDir, float effectiveRange, array<entity> ignoredEntities, vector mins, vector maxs )
{
	PhaseBreachTraceResults eyeTraceResults

	
	TraceResults initialTrace = TraceHull( eyePos, eyePos + (eyeDir * effectiveRange), <-5,-5,-5>, <5,5,5>, ignoredEntities, TRACE_MASK_ABILITY_HULL, TRACE_COLLISION_GROUP_PLAYER, UP_VECTOR, realmEnt )
	eyeTraceResults.adjustedEndPos = initialTrace.endPos
	eyeTraceResults.results        = initialTrace

#if DEV
	if ( ShowDebugDisplay( PhaseBreach_DebugStep.EyeTrace ) )
	{
		DebugDrawSphere( initialTrace.endPos, 11, COLOR_RED, false, 0.1 )
	}
#endif

	if ( initialTrace.fraction < 1.0 )
	{
		if ( IsNormalVertical( initialTrace.surfaceNormal ) )
			eyeTraceResults.foundValidEnd = true
		else
			eyeTraceResults.adjustedEndPos = initialTrace.endPos - eyeDir * 30.0
#if DEV
		if ( ShowDebugDisplay( PhaseBreach_DebugStep.EyeTrace ) )
		{
			DebugDrawSphere( eyeTraceResults.adjustedEndPos, 12, COLOR_DARK_RED, false, 0.1 )
		}
#endif
	}

	if ( eyeTraceResults.foundValidEnd )
	{
		TraceResults hullTrace = DoHullTraceForExit( realmEnt, mins, maxs, eyeTraceResults.adjustedEndPos )

		if ( hullTrace.startSolid )
			eyeTraceResults.foundValidEnd = false
		else
			eyeTraceResults.adjustedEndPos = hullTrace.endPos
	}

	return eyeTraceResults
}


bool function IsBreachPositionValid( entity player, vector position, entity traceHitEnt, vector eyePos, vector eyeDir, vector normal, vector mins, vector maxs, int debugStep )
{
	if ( IsValid( traceHitEnt ) && !traceHitEnt.IsWorld() ) 
	{
		if ( traceHitEnt.IsPlayer() || traceHitEnt.IsNPC() || IsDeathboxFlyer( traceHitEnt ) )
			return false

		if ( traceHitEnt.GetScriptName() == CRYPTO_DRONE_SCRIPTNAME  )
			return false

		if ( traceHitEnt.IsProjectile() )
			return false


		if ( DynamicDrops_Is_Vault( traceHitEnt ) && !DynamicDrops_Is_Vault_Landed( traceHitEnt ) )
			return false


		entity pusher = GetPusherEnt( traceHitEnt )
		if ( pusher )
		{
			if ( ! tuning.allowEndOnMovers )
				return false

#if DEV
			if ( DEBUG_DRAW_PUSHER_MOVEMENT && ShowDebugDisplay( debugStep ) )
			{
				vector pusherVelAtPoint = pusher.GetAbsVelocityAtPoint(position)
				DebugDrawScreenText( 0.1,0.6, "Pusher " + pusher + ", speed is " + Length(pusherVelAtPoint) + " , vel is " + pusherVelAtPoint )
			}
#endif

			if ( LengthSqr(pusher.GetAbsVelocityAtPoint(position)) > tuning.maxEndingMoverSpeedSqr )	
				return false
		}
	}

#if DEV
	vector debugTextPos = position + < 0,0,-10>
#endif

	if ( DotProduct( eyeDir, Normalize( position - eyePos ) ) < MIN_VIEW_DOT )
	{
#if DEV
		if ( ShowDebugDisplay( debugStep ) )
			DebugDrawText( debugTextPos, "Dot < MIN_VIEW_DOT", false, 0.1 )
#endif
		return false
	}

	if ( !IsNormalVertical( normal ) )
	{
#if DEV
		if ( ShowDebugDisplay( debugStep ) )
			DebugDrawText( debugTextPos, "Normal Not Vertical", false, 0.1 )
#endif
		return false
	}

	foreach ( entity trigger in GetTriggersByClassesInRealms_HullSize(
		file.invalidTriggerEndingTypes,
		position, position,
		player.GetRealms(), TRACE_MASK_PLAYERSOLID,
		mins, maxs ) )
	{
#if DEV
		if ( ShowDebugDisplay( debugStep ) )
			DebugDrawText( debugTextPos, "In Bad Trigger", false, 0.1 )
#endif
		return false
	}

	TraceResults eyeToDownTrace = TraceLine( eyePos, position + <0, 0, 48.0>, [player], TRACE_MASK_ABILITY, TRACE_COLLISION_GROUP_PLAYER, player )
	if ( eyeToDownTrace.fraction < 1.0 )
	{
#if DEV
		if ( ShowDebugDisplay( debugStep ) )
			DebugDrawText( debugTextPos, "Can't see", false, 0.1 )
#endif
		return false
	}

	return true
}


TraceResults function DoHullTraceForExit( entity realmEnt, vector mins, vector maxs, vector pos, float zClearance = 12.0, float zDownFudge = 0.0 )
{
	TraceResults hullTrace = TraceHull( pos + <0, 0, zClearance>, pos - <0, 0, zDownFudge>, mins, maxs, null, TRACE_MASK_PLAYERSOLID, TRACE_COLLISION_GROUP_NONE, UP_VECTOR, realmEnt )
	
	return hullTrace
}

struct PortalEndingSortStruct
{
	vector pos
	float  val = -1.0
}

PortalEndingSortStruct function GetBestEnding( array<vector> possibleEndings, entity player, vector eyeDir, vector eyePos, PhaseBreachTargetInfo info, bool isOldVersion = false )
{
	array<PortalEndingSortStruct> endings
	foreach ( vector pos in possibleEndings )
	{
		PortalEndingSortStruct end
		end.pos = pos

		end.val = ScoreEndPosition( pos, eyeDir, eyePos, GetPhaseBreachDistanceForPlayer( player ) , ShowDebugDisplay( PhaseBreach_DebugStep.ScorePoints ) && (!isOldVersion || DEBUG_DRAW_OLD_VERSION) )

		endings.append( end )
	}

	endings.sort( SortEndingStruct )



	foreach ( ending in endings )
	{
		bool success = GenerateBreachPathInfo( player, info, ending.pos )

		if ( success )
		{
			info.portalQuality = ending.val
			return ending
		}
		else
		{
#if DEV
			if ( ShowDebugDisplay( PhaseBreach_DebugStep.ScorePoints ) && (!isOldVersion || DEBUG_DRAW_OLD_VERSION) )
				DebugDrawText( ending.pos + <0,0,5>, "No path", false, 0.1 )
#endif
		}
	}

	PortalEndingSortStruct emptyEnding
	return emptyEnding
}

float function ScoreEndPosition( vector pos, vector eyeDir, vector eyePos, float maxDist, bool debugDraw = false )
{
	vector dirToPortal 	= pos - eyePos
	float distance = Length( dirToPortal )

	float dot = DotProduct( eyeDir, dirToPortal / distance )

	const float WEIGHT_DOT = 60
	const float WEIGHT_DIST = 80

	float dotScore = GraphCapped( dot, MIN_VIEW_DOT, 1.0, 0, WEIGHT_DOT )

	float distScore = GraphCapped( distance, 0, maxDist, 0, WEIGHT_DIST)

	float splScore = 0
	const float WEIGHT_SPL = 40
	const bool CHECK_SPL_SCORE = true
	if ( CHECK_SPL_SCORE )
	{
		vector nearestSafePosition = SPL_GetClosestPositionNoFallback( pos )

		const float MAX_SPL_Z_DIST = 10 * METERS_TO_INCHES

		float absZDist = fabs( pos.z - nearestSafePosition.z )
		splScore = GraphCapped( absZDist, 0, MAX_SPL_Z_DIST, WEIGHT_SPL, 0)
	}

	float totalScore = dotScore + distScore + splScore

	
	
	

#if DEV
	if ( debugDraw )
	{
		string scoreText = string( totalScore ) + "\nDotScore: " + dotScore + "\nDistScore: " + distScore + "\nSplScore: " + splScore

		DebugDrawText( pos + <0,0,-5>, scoreText, false, 0.1 )
	}
#endif

	return totalScore
}


int function SortEndingStruct( PortalEndingSortStruct a, PortalEndingSortStruct b )
{
	if ( a.val > b.val )
		return -1
	else if ( b.val > a.val )
		return 1

	return 0
}


bool function GenerateBreachPathInfo( entity player, PhaseBreachTargetInfo info, vector endPos )
{
	
	
	if ( !PhaseTunnel_IsPortalExitPointValid( player, endPos, player, true, false, ShowDebugDisplay(PhaseBreach_DebugStep.CheckLos) ) )
		return false

	PerfStart( PerfIndexClient.PhaseBreach_ScorePos_Generate )
	vector portalDir = Normalize( endPos - info.startPos )
	float distCheck  = Distance( info.startPos, endPos )

	if ( info.posList.len() > 0 )
		info.posList.clear()

	info.posList.append( info.startPos )

	while ( info.pathDistance < distCheck )
	{
		float step = min( TUNNEL_STEP_DIST, distCheck - info.pathDistance )

		vector newPos = info.startPos + (portalDir * step)
		info.pathDistance += step
		info.posList.append( newPos )
		info.startPos     = newPos
	}

	int posListCount = info.posList.len()
	info.posList[ posListCount - 1 ] = endPos
	info.finalPos   = endPos

	bool successful = (posListCount > 2) && info.pathDistance > MIN_DIST_FROM_PLAYER

	PerfEnd( PerfIndexClient.PhaseBreach_ScorePos_Generate )

#if DEV
	if ( successful )
	{
		if ( ShowDebugDisplay( PhaseBreach_DebugStep.CheckLos ) )
		{
			DebugDrawSphere( info.finalPos, 5.0, COLOR_BLUE, false, 0.1 )
		}
	}
#endif

	return successful
}


void function ServerToClient_PhaseBreachPortalCancelled()
{
	entity localPlayer = GetLocalViewPlayer()
	if ( !IsValid( localPlayer ) )
		return

	AddPlayerHint( 3.0, 0.5, $"", "Phase Breach Failed" )

	StopSoundOnEntity( localPlayer, "Ash_PhaseBreach_Enter_1p" )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________OldVersion_Validation___________________________(){}
#endif
#if DEV

void function DEV_ValidateAgainstOldTargeting( entity player, PhaseBreachTargetInfo info )
{
	
	return

	PerfStart( PerfIndexClient.PhaseBreach_GetPosition_OLD )
	PhaseBreachTargetInfo oldInfo = GetPhaseBreachTargetInfo( player )
	PerfEnd( PerfIndexClient.PhaseBreach_GetPosition_OLD )

	if ( LOG_VALIDATION_DATA )
	{
		file.numTargetingRuns++

		if ( info.portalQuality > 0 )
			file.newTargetingHits++

		if ( oldInfo.portalQuality > 0 )
			file.oldTargetingHits++

		
		if ( info.portalQuality == 0 && oldInfo.portalQuality > 0 )
		{
			if ( DEBUG_DRAW_VALIDATION )
			{
				Warning("Ash Ult: Old algorithm found a point and the new one failed to at all.")
				DebugDrawSphere( oldInfo.finalPos, 20, COLOR_RED, false, 0.1 )
			}
			if ( DEV_LogValidationCase( player, file.oldTargetingWins ) )
			{
				
			}
		}

		
		if ( info.portalQuality > 0 && oldInfo.portalQuality == 0 )
		{
			DEV_LogValidationCase( player, file.newTargetingWins, false )
		}

		
		if ( info.portalQuality > 0 && oldInfo.portalQuality > 0 )
		{
			vector eyePos = player.EyePosition()
			vector eyeDir = player.GetViewVector()
			float maxDist = GetPhaseBreachDistanceForPlayer( player )
			float newScore = ScoreEndPosition(info.finalPos, eyeDir, eyePos, maxDist )
			float oldScore = ScoreEndPosition(oldInfo.finalPos, eyeDir, eyePos, maxDist )

			float newOldDistance = Distance( info.finalPos, oldInfo.finalPos )

			vector eyeToNew = info.finalPos - eyePos
			vector eyeToOld = oldInfo.finalPos - eyePos

			float newOldDot = DotProduct( Normalize(eyeToNew), Normalize(eyeToOld) )
			if ( newOldDistance > 10 * METERS_TO_INCHES && newOldDot < DOT_4DEGREE)
			{
				
					


				if ( oldScore > newScore )
				{
					if ( DEBUG_DRAW_VALIDATION )
					{
						Warning( "Ash Ult: Old algorithm found a point which scored better than the new one. Distance between them is " + newOldDistance + ". Dot between " + newOldDot + ". newDotScore: " + newScore + " oldDotScore: " + oldScore )
						DebugDrawSphere( oldInfo.finalPos, 20, COLOR_RED, false, 0.1 )
					}
					DEV_LogValidationCase( player, file.oldTargetingBetter )
				}
			}

			file.newAvgScore = (file.newAvgScore * (file.numTargetingRuns-1)/file.numTargetingRuns) + (newScore/file.numTargetingRuns)
			file.oldAvgScore = (file.oldAvgScore * (file.numTargetingRuns-1)/file.numTargetingRuns) + (oldScore/file.numTargetingRuns)

		}

		if ( DEBUG_DRAW_VALIDATION )
		{
			float newSuccessRate = float(file.newTargetingHits) / float(file.numTargetingRuns) * 100.0
			float oldSuccessRate = float(file.oldTargetingHits) / float(file.numTargetingRuns) * 100.0

			string debugText = "Ash targeting accuracy:" +
			"\n New Success Rate " + newSuccessRate +
			"\n Old Success Rate " + oldSuccessRate +
			"\n New Avg Score " + file.newAvgScore +
			"\n Old Avg Score " + file.oldAvgScore +
			"\n New Wins " + file.newTargetingWins.len() +
			"\n Old Wins " + file.oldTargetingWins.len() +
			"\n Old better " + file.oldTargetingBetter.len()


			DebugDrawScreenText( 0.1, 0.3, debugText )
			DebugDrawScreenTextWithColor( 0.1, 0.28, "ASH VALIDATION ON", COLOR_LIGHT_RED )
		}
	}
}

bool function DEV_LogValidationCase( entity player, table<int,string> validationList, bool isBad = true )
{
	vector playerPos       = player.GetOrigin()
	vector playerEyeAngles = player.EyeAngles()

	string setPosString = "setpos " + playerPos.x + " " + playerPos.y + " " + playerPos.z + "; setang " + playerEyeAngles.x + " " + playerEyeAngles.y + " " + playerEyeAngles.z
	string setPosStringSimple = "setpos " + int(playerPos.x) + " " + int(playerPos.y) + " " + int(playerPos.z) + "; setang " + int(playerEyeAngles.x) + " " + int(playerEyeAngles.y) + " " + int(playerEyeAngles.z)

	int setPosHash = StringHash( setPosStringSimple )

	if ( !(setPosHash in validationList ) )
	{
		validationList[setPosHash] <- setPosString
		return true
	}
	if ( isBad )
		printt( setPosString )
	return false
}

void function DEV_ToggleAshValidation()
{
	DEV_DO_VALIDATION = !DEV_DO_VALIDATION
}
void function DEV_ClearTargetingData()
{
	file.numTargetingRuns = 0
	file.newTargetingHits = 0
	file.oldTargetingHits = 0

	file.newTargetingWins.clear()
	file.oldTargetingWins.clear()
	file.oldTargetingBetter.clear()

	file.newAvgScore = 0.0
	file.oldAvgScore = 0.0
}

#endif

int s_currentSubstep = 0
int s_desiredStep = 0
int s_desiredSubstep = -1
bool function ShowDebugDisplay( int debugStep )
{
#if DEV
	if ( s_desiredStep == 0 || (s_desiredStep > 0 && debugStep != s_desiredStep) )
		return false

	s_currentSubstep++
	if ( s_desiredSubstep >= 0 && s_currentSubstep != s_desiredSubstep )
		return false

	return true
#else
	return false
#endif
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________UnitTestLogic___________________________(){}
#endif















































