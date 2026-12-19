global function Mp_ability_shield_mines_init
global function OnProjectileCollision_ability_shield_mines
global function OnWeaponPrimaryAttack_ability_shield_mines
global function OnWeaponActivate_ability_shield_mines
global function OnWeaponDeactivate_ability_shield_mines
global function OnWeaponOwnerChanged_ability_shield_mines

global function OnWeaponAttemptOffhandSwitch_ability_shield_mines

global function ShieldMines_GetAirburstHeight

#if DEV
global function DEV_ShieldMineLaunchDebug

const bool SHIELD_MINES_POSE_PARAM_DEBUG = false

#endif

enum eDebugStage
{
	INITIAL_TARGET_AIR_POS,
	SIMULATED_ARC_END_POS,
	DRAW_GENERATED_MINE_LOCS,
	OFF
}
int SHIELD_MINES_AIRBURST_DEBUG = eDebugStage.OFF

global const string SHIELD_MINES_WEAPON_NAME = "mp_ability_conduit_shield_mines"

const string FLIP_MOD_NAME = "flip_mod"
const string CONCURRENCY_MOD_NAME = "concurrency_mod"
const string ULT_CONDUIT_UPG_CONCURRENCY_TIMER_END_SIGNAL = "ConduitUltUpgConcurrencyTimerThreadEnd"
const int CONCURRENCY_HUD_SEGMENT_COUNT = 2
const float CONCURRENCY_STOW_BURST_MAX_WAIT = 1.0



const string SHIELD_MINE_IMPACT_SOUND = "Conduit_Ult_Impact_Default_3p"



const asset FX_SHIELD_MINE_PREVIEW = $"P_ar_ping_squad_CP_alpha"
const asset FX_SHIELD_MINE_PREVIEW_CHEAP = $"P_ar_ping_squad_cheap_CP_alpha"
const asset FX_SHIELD_MINE_PREVIEW_BROKEN = $"P_ar_ping_squad_CP_broken"
const asset FX_SHIELD_MINE_PREVIEW_CHEAP_BROKEN = $"P_ar_ping_squad_cheap_CP_broken"




const asset FX_SHIELD_MINE_RING_PREVIEW = $"P_ar_target_fuse_instant"
const asset FX_SHIELD_MINE_PROJ = $"P_con_ult_proj"

struct
{








		bool concurrencyHudActive = false


	table< entity, vector > cachedImpactPos
} file

struct
{
	
	float airburstHeight = 4 * METERS_TO_INCHES
	float ledgeCheckBack = 1 * METERS_TO_INCHES

	
	float aimPitchAngleMin = -25.0
	float aimPitchAngleMax = 50.0
	float aimPitchParamMin = 0.0
	float aimPitchParamMax = 80.0
	float aimPitchDiffSnapValue = 1.0
	float aimPitchDiffCheckMin = -90.0
	float aimPitchDiffCheckMax = 90.0
	float aimPitchIncrementMin = -7
	float aimPitchIncrementMax = 7

	
	float upgradeMaxRangeScalar = 1.15


	bool canFlipPlacement = true
	float upgConcurrencyResetDuration = 10.0

} tuning

struct MarkerHandles
{
	int fxHandle
	int redFxHandle
}

struct MarkerData
{
	MarkerHandles handles
	vector pos

	bool isRed = false

}

void function Mp_ability_shield_mines_init()
{
	RegisterTuningStruct( "tuning", "conduit_shield_mines_" )

	PrecacheParticleSystem( FX_SHIELD_MINE_PREVIEW )
	PrecacheParticleSystem( FX_SHIELD_MINE_PREVIEW_CHEAP )

	PrecacheParticleSystem( FX_SHIELD_MINE_PREVIEW_BROKEN )
	PrecacheParticleSystem( FX_SHIELD_MINE_PREVIEW_CHEAP_BROKEN )

	PrecacheParticleSystem( FX_SHIELD_MINE_RING_PREVIEW )
	PrecacheParticleSystem( FX_SHIELD_MINE_PROJ )


		RegisterSignal( "ShieldMines_ArcPreviewStop" )

		AddCallback_OnWeaponStatusUpdate( ShieldMines_UltimateStatusUpdate )




		RegisterSignal( ULT_CONDUIT_UPG_CONCURRENCY_TIMER_END_SIGNAL )

}

void function OnWeaponActivate_ability_shield_mines( entity weapon )
{
	entity weaponOwner = weapon.GetWeaponOwner()
	if ( !IsValid(weaponOwner) )
		return















			if ( weaponOwner != GetLocalViewPlayer() )
				return


			thread WeaponArcPreviewThread_Client( weaponOwner, weapon )

}


void function OnWeaponDeactivate_ability_shield_mines( entity weapon )
{

	entity owner = weapon.GetOwner()
	if ( IsValid(owner) )
		owner.Signal( "ShieldMines_ArcPreviewStop" )




























}

void function OnWeaponOwnerChanged_ability_shield_mines( entity weapon, WeaponOwnerChangedParams changeParams )
{









}

bool function OnWeaponAttemptOffhandSwitch_ability_shield_mines( entity weapon )
{
	bool hasFullAmmo = weapon.GetWeaponPrimaryClipCount() >= weapon.GetWeaponPrimaryClipCountMax()


	if( !hasFullAmmo )
	{
		entity player = weapon.GetOwner()
		if ( IsValid( player ) )
			EmitSoundOnEntity( player, "Survival_UI_Ability_NotReady" )
	}


	return hasFullAmmo
}


var function OnWeaponPrimaryAttack_ability_shield_mines( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity weaponOwner            = weapon.GetWeaponOwner()
	if ( !IsValid( weaponOwner ) )
		return


	if ( !weapon.ShouldPredictProjectiles() )
		return

	weaponOwner.Signal( "ShieldMines_ArcPreviewStop" )


	bool projectilePredicted      = PROJECTILE_PREDICTED
	bool projectileLagCompensated = PROJECTILE_LAG_COMPENSATED









	
	vector impactPos
	if ( attackParams.burstIndex == 0 )
	{
		impactPos = GetFinalImpactPos( weapon, weaponOwner )
		file.cachedImpactPos[weaponOwner] <- impactPos
	}
	else if ( attackParams.burstIndex == 1 )
	{
		if ( weaponOwner in file.cachedImpactPos )
			impactPos = file.cachedImpactPos[weaponOwner]
		else
		{
			ReportNonFatalErrorMsg( "Conduit Ult - somehow firing the second projectile without a cached impact position from the first one." )
			impactPos = GetFinalImpactPos( weapon, weaponOwner )
		}
	}

	vector finalTargetPos = GetAirburstPos( impactPos, weaponOwner )
	vector savedDeployPos = finalTargetPos

	
	vector fireDirection = FlattenNormalizeVec( attackParams.dir )
	vector fireAngles = VectorToAngles( fireDirection )
	vector fireRightDir = AnglesToRight( fireAngles )
	vector offset = -fireRightDir*30
	if ( attackParams.burstIndex == 0 )
		offset *= -1

	finalTargetPos += offset
	
	




















	
	float launchSpeed = weapon.GetWeaponSettingFloat( eWeaponVar.projectile_launch_speed )
	ArcSolution as = SolveBallisticArc( weapon.GetAttackPosition(), launchSpeed*1.05, finalTargetPos, GetConVarFloat( "sv_gravity" ) )
	
	

	entity grenade = Grenade_Launch( weapon, attackParams.pos, as.fire_velocity/launchSpeed, projectilePredicted, projectileLagCompensated, weapon.GetWeaponDamageFlags(), ZERO_VECTOR )

	PlayerUsedOffhand( weaponOwner, weapon )

	if ( !IsValid( grenade ) )
		return -1















	thread BombFlightThread( grenade, weapon, weaponOwner, finalTargetPos)


		entity owner = weapon.GetOwner()
		if ( IsValid(owner) )
			weaponOwner.Signal( "ShieldMines_ArcPreviewStop" )



	int ammoUsed = weapon.GetAmmoPerShot()
	bool hasFullAmmo = weapon.GetWeaponPrimaryClipCount() >= weapon.GetWeaponPrimaryClipCountMax()

	if( PlayerHasPassive( weaponOwner, ePassives.PAS_ULT_UPGRADE_ONE ) && !hasFullAmmo )
	{
		if( !StatusEffect_HasSeverity( weaponOwner, eStatusEffect.concurrency ) )
		{
			thread StartConcurrencyTimerThread( weapon, weaponOwner )
		}
		else
		{
			weaponOwner.Signal( ULT_CONDUIT_UPG_CONCURRENCY_TIMER_END_SIGNAL )
		}
	}


	return ammoUsed
}


void function StartConcurrencyTimerThread( entity weapon, entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy", "BleedOut_OnStartDying", ULT_CONDUIT_UPG_CONCURRENCY_TIMER_END_SIGNAL, "PlayerChangedClass" )
	EndSignal( weapon, "OnDestroy" )

	int fxHandle = 0





	if( InPrediction() && IsFirstTimePredicted()  )

	{
		weapon.AddMod( CONCURRENCY_MOD_NAME )
	}

	PassByReferenceInt grantedAmmo

	OnThreadEnd(
		function() : ( weapon, player, fxHandle, grantedAmmo )
		{
			if ( !IsValid( player ) )
				return

			bool weaponStillOwned = IsValid( weapon ) && weapon.GetWeaponOwner() == player

			if( weaponStillOwned )
			{

				if( InPrediction() && IsFirstTimePredicted()  )

				{
					if( weapon.HasMod( CONCURRENCY_MOD_NAME ) )
						weapon.RemoveMod( CONCURRENCY_MOD_NAME )
				}

				weapon.SetWeaponPrimaryClipCount( max( 0, weapon.GetWeaponPrimaryClipCount() - grantedAmmo.value ) )








			}







		}
	)

	WaitEndFrame()

	int clipBeforeGrant = weapon.GetWeaponPrimaryClipCount()
	int concurrencyClip = int( min( weapon.GetAmmoPerShot() * 2, weapon.GetWeaponPrimaryClipCountMax() ) )
	weapon.SetWeaponPrimaryClipCount( concurrencyClip )
	grantedAmmo.value = int( max( 0, concurrencyClip - clipBeforeGrant ) )

	wait tuning.upgConcurrencyResetDuration
}





































void function ShieldMines_UltimateStatusUpdate( entity player, var rui, int slot )
{
	if ( slot != eOffhandInv.ULTIMATE )
		return

	entity weapon = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )
	if ( !IsValid( weapon ) || weapon.GetWeaponClassName() != SHIELD_MINES_WEAPON_NAME )
	{
		file.concurrencyHudActive = false
		return
	}

	if ( weapon.HasMod( CONCURRENCY_MOD_NAME ) )
	{
		float spentFrac = 1.0 / float( CONCURRENCY_HUD_SEGMENT_COUNT )

		RuiSetInt( rui, "segments", ClWeaponStatus_ShouldShowAmmoSegments( weapon ) ? CONCURRENCY_HUD_SEGMENT_COUNT : 0 )
		RuiSetFloat( rui, "minFireFrac", spentFrac )
		RuiSetFloat( rui, "chargeFrac", spentFrac )

		file.concurrencyHudActive = true
		return
	}

	if ( !file.concurrencyHudActive )
		return

	file.concurrencyHudActive = false

	ClWeaponStatus_UpdateAmmoSegmentsRui( rui, weapon )
	RuiTrackFloat( rui, "chargeFrac", weapon, RUI_TRACK_WEAPON_CLIP_AMMO_FRACTION )
}




























void function BombFlightThread( entity projectile, entity weapon, entity player, vector target )
{
	EndSignal( projectile, "OnDestroy" )
	EndSignal( player, "OnDestroy" )

	vector launchDirection = player.GetViewForward()








	vector projectileOriginStart = projectile.GetOrigin()
	float startDistance = Distance2D( projectileOriginStart, target )

	while ( true )
	{
		vector projectileOrigin = projectile.GetOrigin()
		vector projectileOriginXY = FlattenVec( projectileOrigin )
		vector projectileDir = Normalize( projectile.GetVelocity() )
		projectile.SetAngles( VectorToAngles( projectileDir ) )






























		WaitFrame()
	}
	unreachable
}


void function OnProjectileCollision_ability_shield_mines( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{





















}


MarkerData function CreateShieldMineSideMarker( vector initialPos )
{
	MarkerData data

	int sideMarkerFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( FX_SHIELD_MINE_PREVIEW_CHEAP ), ZERO_VECTOR, ZERO_VECTOR )
	data.handles.fxHandle = sideMarkerFX

	EffectSetControlPointVector( sideMarkerFX, 0, initialPos )
	EffectSetControlPointVector( sideMarkerFX, 1, FRIENDLY_COLOR_FX )


	int redSideMarkerFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( FX_SHIELD_MINE_PREVIEW_CHEAP_BROKEN ), ZERO_VECTOR, ZERO_VECTOR )
	data.handles.redFxHandle = redSideMarkerFX

	EffectSetControlPointVector( redSideMarkerFX, 0, initialPos )
	EffectSetControlPointVector( redSideMarkerFX, 1, ENEMY_COLOR_FX )


	return data
}

void function WeaponArcPreviewThread_Client( entity owner, entity weapon )
{
	owner.EndSignal( "ShieldMines_ArcPreviewStop" )
	owner.EndSignal( "OnDestroy" )
	weapon.EndSignal( "OnDestroy" )

	while ( !IsValid( owner.GetOffhandWeapon( eOffhandInv.BOMBARDMENT ) ) )
		WaitFrame()

	const vector DEFAULT_COLOR = < 50, 200, 255>
	const float MORTAR_RING_RADIUS_FX_DIVISOR = 20.0

	vector initialImpactPos = weapon.GetMostRecentGrenadeImpactPos()

	int ringFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( FX_SHIELD_MINE_RING_PREVIEW ), ZERO_VECTOR, ZERO_VECTOR )
	EffectSetControlPointVector( ringFX, 0, initialImpactPos )
	EffectSetControlPointVector( ringFX, 1, DEFAULT_COLOR )
	EffectSetControlPointVector( ringFX, 2, <GetMineRadius( owner ) / MORTAR_RING_RADIUS_FX_DIVISOR, 0, 0> )

	MarkerHandles centerMarkerHandles
	int centerMarkerFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( FX_SHIELD_MINE_PREVIEW ), ZERO_VECTOR, ZERO_VECTOR )
	EffectSetControlPointVector( centerMarkerFX, 0, initialImpactPos )
	EffectSetControlPointVector( centerMarkerFX, 1, FRIENDLY_COLOR_FX )
	centerMarkerHandles.fxHandle = centerMarkerFX


	int redCenterMarkerFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( FX_SHIELD_MINE_PREVIEW_BROKEN ), ZERO_VECTOR, ZERO_VECTOR )
	EffectSetControlPointVector( redCenterMarkerFX, 0, initialImpactPos )
	EffectSetControlPointVector( redCenterMarkerFX, 1, ENEMY_COLOR_FX )
	centerMarkerHandles.redFxHandle = redCenterMarkerFX


	array<MarkerData> leftMarkers
	array<MarkerData> rightMarkers

	int maxMarkers = GetMaxNumDeployables( owner ) - 1

	int endLeft = maxMarkers / 2
	for ( int i = 0 ; i < maxMarkers; ++i )
	{
		MarkerData data = CreateShieldMineSideMarker( initialImpactPos )

		if( i < endLeft )
			leftMarkers.append( data )
		else
			rightMarkers.append( data )
	}


	var overlayRui = CreateCockpitPostFXRui( $"ui/ult_deployment_conduit.rpak", HUD_Z_BASE )
	RuiSetInt( overlayRui, "numDeployables", maxMarkers + 1 )



	RuiSetVisible( overlayRui, true )


	OnThreadEnd(
		function() : ( owner, ringFX, centerMarkerHandles, weapon, leftMarkers, rightMarkers, overlayRui )
		{
			if( EffectDoesExist( ringFX ) )
				EffectStop( ringFX, true, false )

			if( EffectDoesExist( centerMarkerHandles.fxHandle ) )
				EffectStop( centerMarkerHandles.fxHandle, true, false )


			if( EffectDoesExist( centerMarkerHandles.redFxHandle ) )
				EffectStop( centerMarkerHandles.redFxHandle, true, false )


			if( IsValid( weapon ) )
				weapon.ClearIndicatorEffectOverrides()

			foreach( marker in leftMarkers )
			{
				if( EffectDoesExist( marker.handles.fxHandle ) )
					EffectStop( marker.handles.fxHandle, true, false )


				if( EffectDoesExist( marker.handles.redFxHandle ) )
					EffectStop( marker.handles.redFxHandle, true, false )

			}
			foreach( marker in rightMarkers )
			{
				if ( EffectDoesExist( marker.handles.fxHandle ) )
					EffectStop( marker.handles.fxHandle, true, false )


				if( EffectDoesExist( marker.handles.redFxHandle ) )
					EffectStop( marker.handles.redFxHandle, true, false )

			}

			RuiDestroyIfAlive( overlayRui )
		}
	)

	while( true )
	{

		maxMarkers = GetMaxNumDeployables( owner ) - 1
		Assert( maxMarkers % 2 == 0, "Conduit Ult must have an equal amount of deployables per-side" )

		RuiSetInt( overlayRui, "numDeployables", maxMarkers + 1 )
		endLeft = maxMarkers / 2

		int arrayLenDiff = (leftMarkers.len() + rightMarkers.len()) - maxMarkers

		if( arrayLenDiff != 0 )
		{
			while( arrayLenDiff > 0 && leftMarkers.len() > 0 )
			{
				MarkerData marker = leftMarkers.pop()
				if( EffectDoesExist( marker.handles.fxHandle ) )
					EffectStop( marker.handles.fxHandle, true, false )

				if( EffectDoesExist( marker.handles.redFxHandle ) )
					EffectStop( marker.handles.redFxHandle, true, false )

				marker = rightMarkers.pop()
				if( EffectDoesExist( marker.handles.fxHandle ) )
					EffectStop( marker.handles.fxHandle, true, false )

				if( EffectDoesExist( marker.handles.redFxHandle ) )
					EffectStop( marker.handles.redFxHandle, true, false )

				arrayLenDiff -= 2
			}

			while( arrayLenDiff < 0 )
			{
				leftMarkers.append( CreateShieldMineSideMarker( initialImpactPos ) )
				rightMarkers.append( CreateShieldMineSideMarker( initialImpactPos ) )

				arrayLenDiff += 2
			}
		}

		EffectSetControlPointVector( ringFX, 2, <GetMineRadius( owner ) / MORTAR_RING_RADIUS_FX_DIVISOR, 0, 0> )


		entity shieldMineLineWeapon = owner.GetOffhandWeapon( eOffhandInv.BOMBARDMENT )
		if ( !IsValid( shieldMineLineWeapon ) )
		{
			WaitFrame()
			continue
		}

		vector impactPos = GetFinalImpactPos( weapon, owner, SHIELD_MINES_AIRBURST_DEBUG == eDebugStage.INITIAL_TARGET_AIR_POS )
		vector finalTargetPos = GetAirburstPos( impactPos, owner )

#if DEV
			if ( SHIELD_MINES_AIRBURST_DEBUG == eDebugStage.INITIAL_TARGET_AIR_POS )
			{
				DebugDrawSphere( impactPos, 5, COLOR_RED, false, 0.1 )
				DebugDrawLine( impactPos, finalTargetPos, COLOR_RED, false, 0.1 )
				DebugDrawSphere( finalTargetPos, 10, COLOR_RED, false, 0.1 )
			}
#endif

		vector arcEndPos = finalTargetPos
		vector arcEndNormal = ZERO_VECTOR

		vector flattenedAttackDir = FlattenNormalizeVec(weapon.GetAttackDirection())
		vector fwdAngles = VectorToAngles( flattenedAttackDir )
		vector directionRight = AnglesToRight( fwdAngles )


			bool doFlipped = weapon.HasMod( FLIP_MOD_NAME )
			if ( doFlipped )
			{
				directionRight = AnglesToForward( fwdAngles )
			}


		
		
		

		vector centerMinePos = impactPos
		float launchSpeed  = weapon.GetWeaponSettingFloat( eWeaponVar.projectile_launch_speed )
		ArcSolution as = SolveBallisticArc( weapon.GetAttackPosition(), launchSpeed*1.05, finalTargetPos, GetConVarFloat( "sv_gravity" ) )

		if ( !as.valid )
		{
			WaitFrame()
			continue
		}

		weapon.SetIndicatorEffectVelocityOverride( as.fire_velocity )
		weapon.SetIndicatorEffectDurationOverride( as.duration )
		GrenadeImpactTrajectoryResult carrierTrajectory = weapon.SimulateGrenadeImpactTrajectory( ZERO_VECTOR, as.fire_velocity, as.duration, -1 )
		arcEndPos = carrierTrajectory.trajectoryPoints.top()
		arcEndNormal = carrierTrajectory.impactNormal

#if DEV
			if ( SHIELD_MINES_AIRBURST_DEBUG == eDebugStage.SIMULATED_ARC_END_POS )
			{
				DebugDrawSphere( arcEndPos, 8, COLOR_GREEN, false, 0.1 )
				DebugDrawArrow( arcEndPos, arcEndPos + arcEndNormal*60,6, COLOR_GREEN,false, 0.1)
			}
#endif

		
		
		vector aimDirection = VectorRotateAxis( owner.GetViewForward(),owner.GetViewRight(), 15)
		float dot = DotProduct( aimDirection , Normalize( as.fire_velocity ) )
		float angle = DotToAngle( dot )

		vector fireVelAngles = VectorToAngles( Normalize( as.fire_velocity ) )
		vector fireUp = AnglesToUp( fireVelAngles )
		float dotUp = DotProduct( fireUp, aimDirection )

		angle *= dotUp > 0.0 ? -1.0 : 1.0

		float desiredAimPitch = GraphCapped( angle, tuning.aimPitchAngleMin, tuning.aimPitchAngleMax, tuning.aimPitchParamMin, tuning.aimPitchParamMax  )

		vector start = owner.CameraPosition() + (owner.GetViewForward() * 10) + (owner.GetViewRight() * -5)

#if DEV
		if ( SHIELD_MINES_POSE_PARAM_DEBUG )
		{
			DebugDrawArrow( start, start + (aimDirection * 20), 2, COLOR_GREEN, false, 0.1 )

			DebugDrawArrow( start, start + (Normalize( as.fire_velocity ) * 20), 2, COLOR_YELLOW, false, 0.1 )
			DebugDrawLine( start, start + (fireUp * 20), COLOR_YELLOW, false, 0.1 )

			DebugDrawLine( start, start + (FlattenNormalizeVec( owner.GetViewForward() ) * 20), COLOR_RED, false, 0.1 )
			DebugDrawLine( start, start + (UP_VECTOR * 20), COLOR_RED, false, 0.1 )

			printt( "dot " + dot + " angle " + angle + " desiredAimPitch " + desiredAimPitch )
		}
#endif

		DoPoseParamLerp( weapon, desiredAimPitch, false )
		

		array<vector> sideMarkerPositions = GenerateMineLocations( shieldMineLineWeapon, arcEndPos, directionRight, SHIELD_MINES_AIRBURST_DEBUG == eDebugStage.DRAW_GENERATED_MINE_LOCS )
		centerMinePos = sideMarkerPositions.top()

		if( EffectDoesExist( ringFX ) )
		{
			EffectSetControlPointVector( ringFX, 0, centerMinePos )
		}

		if( EffectDoesExist( centerMarkerFX ) )
		{
			EffectSetControlPointVector( centerMarkerFX, 0, centerMinePos )
		}


		if( EffectDoesExist( redCenterMarkerFX ) )
		{
			EffectSetControlPointVector( redCenterMarkerFX, 0, centerMinePos )
		}


		int startLeft = 0
		int startRight = endLeft
		int endRight = maxMarkers - 1

		for( int i = startLeft; i <= endRight; i++ )
		{
			MarkerData marker
			if ( i < endLeft )
				marker = leftMarkers[i]
			else
				marker = rightMarkers[i - startRight]

			int markerHandle = marker.handles.fxHandle

			if( !EffectDoesExist( markerHandle ) )
				continue

			vector minePos = sideMarkerPositions[i]
			EffectSetControlPointVector( markerHandle, 0, minePos )

			marker.pos = minePos


			markerHandle = marker.handles.redFxHandle
			EffectSetControlPointVector( markerHandle, 0, minePos )

			marker.isRed = ShieldMineLocationCrossesBarrier( minePos, arcEndPos, arcEndNormal )

		}


		leftMarkers.sort( int function( MarkerData a, MarkerData b ) : ( centerMinePos ) {
			return SortLowestFloat( Distance2DSqr( centerMinePos, a.pos ), Distance2DSqr( centerMinePos, b.pos ) )
		} )

		rightMarkers.sort( int function( MarkerData a, MarkerData b ) : ( centerMinePos ) {
			return SortLowestFloat( Distance2DSqr( centerMinePos, a.pos ), Distance2DSqr( centerMinePos, b.pos ) )
		} )

		float mineMinSeparation = GetMineMinSeparation()
		array<entity> deployedMines
		foreach( mine in GetEntArrayByScriptName( SHIELD_MINE_PROP_SCRIPTNAME ) )
		{
			entity mineOwner = mine.GetOwner()
			if( !IsValid( mineOwner ) || mineOwner == owner )
				deployedMines.append( mine )
		}

		int numRedMarkers = 0
		for( int i = 0; i < endLeft; i++ )
		{
			MarkerData currentMarker = leftMarkers[i]

			if ( currentMarker.isRed )
			{
				numRedMarkers++
			}
			else foreach( mine in deployedMines )
			{
				float distSqr = DistanceSqr( currentMarker.pos, mine.GetOrigin() )
				if ( distSqr <= ( mineMinSeparation * mineMinSeparation ) )
				{
					numRedMarkers++
					currentMarker.isRed = true
					break
				}
			}

			if( i != 0 && !currentMarker.isRed )
			{
				foreach( marker in leftMarkers )
				{
					if( marker.handles.fxHandle == currentMarker.handles.fxHandle || marker.isRed )
						continue

					float distSqr = DistanceSqr( currentMarker.pos, marker.pos )
					if ( distSqr <= ( mineMinSeparation * mineMinSeparation ) )
					{
						numRedMarkers++
						currentMarker.isRed = true
						break
					}
				}

			}

			currentMarker = rightMarkers[i]

			if ( currentMarker.isRed )
			{
				numRedMarkers++
			}
			else foreach( mine in deployedMines )
			{
				float distSqr = DistanceSqr( currentMarker.pos, mine.GetOrigin() )
				if ( distSqr <= ( mineMinSeparation * mineMinSeparation ) )
				{
					numRedMarkers++
					currentMarker.isRed = true
					break
				}
			}

			if( i != 0 && !currentMarker.isRed )
			{
				foreach( marker in rightMarkers )
				{
					if( marker.handles.fxHandle == currentMarker.handles.fxHandle || marker.isRed )
						continue

					float distSqr = DistanceSqr( currentMarker.pos, marker.pos )
					if ( distSqr <= ( mineMinSeparation * mineMinSeparation ) )
					{
						numRedMarkers++
						currentMarker.isRed = true
						break
					}
				}
			}
		}

		bool centerMarkerRed = ShieldMineLocationCrossesBarrier( centerMinePos, arcEndPos, arcEndNormal )
		if ( centerMarkerRed )
		{
			numRedMarkers++
		}
		else foreach( mine in deployedMines )
		{
			float distSqr = DistanceSqr( centerMinePos, mine.GetOrigin() )
			if ( distSqr <= ( mineMinSeparation * mineMinSeparation ) )
			{
				numRedMarkers++
				centerMarkerRed = true
				break
			}
		}

		if( !centerMarkerRed )
		{
			for( int i = 0; i < endLeft; i++ )
			{
				MarkerData leftMarker = leftMarkers[i]
				MarkerData rightMarker = rightMarkers[i]

				float distSqr = DistanceSqr( leftMarker.pos, centerMinePos )
				if ( distSqr <= ( mineMinSeparation * mineMinSeparation ) )
				{
					centerMarkerRed = true
					numRedMarkers++
					break
				}

				distSqr = DistanceSqr( rightMarker.pos, centerMinePos )
				if ( distSqr <= ( mineMinSeparation * mineMinSeparation ) )
				{
					centerMarkerRed = true
					numRedMarkers++
					break
				}
			}
		}

		vector blueCenterVisibilty = centerMarkerRed ? <0,0,0> : <1,1,1>
		vector redCenterVisibilty = centerMarkerRed ? <1,1,1> : <0,0,0>

		EffectSetControlPointVector( centerMarkerFX, 3, blueCenterVisibilty )
		EffectSetControlPointVector( redCenterMarkerFX, 3, redCenterVisibilty )

		for( int i = startLeft; i <= endRight; i++ )
		{
			MarkerData marker
			if ( i < endLeft )
				marker = leftMarkers[i]
			else
				marker = rightMarkers[i - startRight]

			vector blueVisibilty = marker.isRed ? <0,0,0> : <1,1,1>
			vector redVisibilty = marker.isRed ? <1,1,1> : <0,0,0>

			EffectSetControlPointVector( marker.handles.fxHandle, 3, blueVisibilty )
			EffectSetControlPointVector( marker.handles.redFxHandle, 3, redVisibilty )
		}

		for( int i = maxMarkers; i >= 0; i-- )
		{
			string segmentSuccess = "segment" + i + "Success"
			bool showBlue = numRedMarkers <= 0
			RuiSetBool( overlayRui, segmentSuccess,showBlue )

			numRedMarkers--
		}


		WaitFrame()
	}
}

void function DoPoseParamLerp( entity weapon, float target, bool immediate )
{
	if( !immediate )
	{
		float currentAimPitch = weapon.GetScriptPoseParam0()

		float diff = target - currentAimPitch
		float aimPitchIncrement = GraphCapped( diff, tuning.aimPitchDiffCheckMin, tuning.aimPitchDiffCheckMax, tuning.aimPitchIncrementMin, tuning.aimPitchIncrementMax )
		float aimPitch = 0
		if( fabs( diff ) < tuning.aimPitchDiffSnapValue )
			aimPitch = target
		else
			aimPitch = currentAimPitch + aimPitchIncrement

		weapon.SetScriptPoseParam0( aimPitch )
	}
	else
	{
		weapon.SetScriptPoseParam0( target )
	}
}



vector function GetAirburstPos( vector impactPos, entity player )
{
	TraceResults trUp = TraceLine( impactPos, impactPos + <0,0,tuning.airburstHeight>, [ player ], TRACE_MASK_GRENADE, TRACE_COLLISION_GROUP_PROJECTILE )
	return trUp.endPos
}

vector function GetFinalImpactPos( entity weapon, entity player, bool DEBUG_DRAW = false )
{
	vector impactPos = weapon.SimulateGrenadeImpactPos( ZERO_VECTOR, ZERO_VECTOR, -1, -1 )
	vector flattenedAttackDir = FlattenNormalizeVec( weapon.GetAttackDirection() )

	TraceResults trImpact = TraceLine( impactPos, impactPos + flattenedAttackDir*1 * METERS_TO_INCHES, [player],TRACE_MASK_SHOT_BRUSHONLY, TRACE_COLLISION_GROUP_NONE )
	if ( DEBUG_DRAW )
	{
		DebugDrawLine( impactPos, trImpact.endPos, trImpact.fraction < 1.0 ? COLOR_RED : COLOR_GREEN, false, 0.1 )
		if ( trImpact.fraction < 1.0 )
		{
			DebugDrawArrow( trImpact.endPos, trImpact.endPos +(trImpact.surfaceNormal*10), 5, COLOR_LIGHT_RED, false, 0.1)
			float upDot = DotProduct( trImpact.surfaceNormal, UP_VECTOR )
			float upDotAbs  = fabs( upDot )
			bool normalIsFlat = upDotAbs < DOT_45DEGREE
			DebugDrawText( trImpact.endPos, normalIsFlat ? "Wall" : "Ground", false, 0.1 )
		}
	}
	if ( trImpact.fraction < 1.0 )
	{
		float upDot        = DotProduct( trImpact.surfaceNormal, UP_VECTOR )
		float upDotAbs     = fabs( upDot )
		bool surfaceIsWall = upDotAbs < DOT_45DEGREE
		if ( surfaceIsWall )
		{
			float debugDrawTime      = DEBUG_DRAW ? 0.1 : 0.0
			WallToTopResults results = TraceFromWallToTop( impactPos, -flattenedAttackDir, [ player ], tuning.ledgeCheckBack, ShieldMines_GetAirburstHeight(), TRACE_MASK_SHOT_BRUSHONLY, TRACE_COLLISION_GROUP_NONE, debugDrawTime )
			if ( results.found )
			{
				impactPos = results.pos
			}
		}
	}

	return impactPos
}

float function ShieldMines_GetAirburstHeight()
{
	return tuning.airburstHeight
}

#if DEV
void function DEV_ShieldMineLaunchDebug( int stage = -1 )
{
	int desiredStage = (SHIELD_MINES_AIRBURST_DEBUG + 1)
	if ( stage >= 0 )
		desiredStage = stage


	SHIELD_MINES_AIRBURST_DEBUG = desiredStage % (eDebugStage.OFF + 1 )
	printt( "Conduit ShieldMine Debug state " + SHIELD_MINES_AIRBURST_DEBUG )
}
#endif
