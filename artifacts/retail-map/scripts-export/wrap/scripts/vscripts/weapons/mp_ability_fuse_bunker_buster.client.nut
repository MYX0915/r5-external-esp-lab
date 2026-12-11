global function MpAbilityBunkerBuster_Init
global function OnProjectileCollision_ability_BunkerBuster
global function OnWeaponActivate_ability_BunkerBuster
global function OnWeaponDeactivate_ability_BunkerBuster
global function OnWeaponPrimaryAttack_ability_BunkerBuster
global function OnWeaponAttemptOffhandSwitch_ability_BunkerBuster
global function OnWeaponReadyToFire_ability_BunkerBuster


global function BunkerBuster_ShouldHighlight
global function BunkerBuster_OnBreachModeChanged
global function OnCreateClientPreviewFX_ability_BunkerBuster
global function OnUpdateClientPreviewFX_ability_BunkerBuster
global function OnDestroyClientPreviewFX_ability_BunkerBuster



const asset BUNKER_BUSTER_STUCK_MODEL_UP = $"mdl/props/single_joint_props/fuse_ultimate_bomb_02_up.rmdl"
const asset BUNKER_BUSTER_STUCK_MODEL_DOWN = $"mdl/props/single_joint_props/fuse_ultimate_bomb_02_down.rmdl"
const asset EXPLOSIVE_PROJECTILE_MODEL = $"mdl/weapons/grenades/w_fuse_minibomb_projectile.rmdl"
const asset BUNKER_BUSTER_AR_SPRAY = $"pSquad_MDL_arrow_btm"
const asset  BUNKER_BUSTER_AR_SPRAY_EXIT = $"P_alter_tac_portal_preview_exit"
const asset  BUNKER_BUSTER_AR_SPRAY_EXIT_TOFLOOR = $"P_alter_tac_rope_preview_exit"
const asset  BUNKER_BUSTER_BREACH_DECAL_FX = $"P_fuse_ult_v2_hole"
const asset  BUNKER_BUSTER_DANCING_FLAME_FX = $"P_fuse_ult_v2_fpatch"
const asset  BUNKER_BUSTER_CLUSTER_TRAIL_FX = $"P_ult_v2_cluster_trail"
const asset  BUNKER_BUSTER_CLUSTER_GROUP_LAUNCHED_FX = $"P_fuse_ult_v2_deploy"
global const string BUNKER_BUSTER_ALT_FIRE_MOD = "using_alt_fire"
const string BUNKER_BUSTER_MISSILE_EXPLOSION = "exp_fuse_ult_v2"
const string BUNKER_BUSTER_CLUSTER_EXPLOSION = "exp_fuse_ult_v2_cluster"
const string BUNKER_BUSTER_MISSILE_BREACH_EXIT_EXPLOSION = "exp_fuse_ult_v2_breach_exit"
const string BUNKER_BUSTER_CLUSTER_BREACH_EXPLOSION = "exp_fuse_ult_v2_cluster_breach"

const string BUNKER_BUSTER_FIRE_START_SFX = "Fuse_Ultimate_Upgraded_Fireworks_Flame_Start"
const string BUNKER_BUSTER_FIRE_LOOP_SFX = "Fuse_Ultimate_Upgraded_Fireworks_Flame_Burn_Loop"
const string BUNKER_BUSTER_FIRE_BREACH_START_SFX = "Fuse_Ultimate_BreachMode_Upgraded_Fireworks_Flame_Start"
const string BUNKER_BUSTER_FIRE_BREACH_LOOP_SFX = "Fuse_Ultimate_BreachMode_Upgraded_Fireworks_Flame_Burn_Loop"
const string BUNKER_BUSTER_FIRE_1P_SOUND = "Fuse_Mortar_Fire_1p"
const string BUNKER_BUSTER_FIRE_3P_SOUND = "Fuse_Mortar_Fire_3p"
const string BUNKER_BUSTER_FIRE_BREACH_1P_SOUND = "Fuse_Ultimate_BreachMode_Mortar_Fire_1p"
const string BUNKER_BUSTER_FIRE_BREACH_3P_SOUND = "Fuse_Ultimate_BreachMode_Mortar_Fire_3p"
const string INFERNO_ACTIVATE_1P_SOUND = "Fuse_Mortar_Deploy_1p"
const string INFERNO_ACTIVATE_3P_SOUND = "Fuse_Mortar_Deploy_3p"
const string INFERNO_DEACTIVATE_1P_SOUND = "Fuse_Ultimate_Away_1p"
const string INFERNO_DEACTIVATE_3P_SOUND = "Fuse_Ultimate_Away_3p"
const string BUNKER_BUSTER_MORTAR_TRAIL_SOUND = "Fuse_Ultimate_BreachMode_Mortar_Projectile_Trail"
const string BUNKER_BUSTER_MINIBOMB_TRAIL_SOUND = "Fuse_Ultimate_BreachMode_Firebomb_Trails"

global const string BUNKER_BUSTER_ABILITY_NAME = "mp_ability_fuse_bunker_buster"
global const string BUNKER_BUSTER_EXPLOSIVES_SCRIPT_NAME = "bb_bomb"
const string BUNKER_BUSTER_FIRE_SCRIPT_NAME = "bb_df"


#if DEV
const bool BUNKER_BUSTER_DEBUG = false
const bool BUNKER_BUSTER_BREACH_DEBUG = false
#endif

enum eStuckType
{
	SURFACE_NORMAL,
	WORLD_UP
}

enum eBreachType
{
	EXIT_SURFACE_NORMAL,
	PROJECTILE_INPUT_DIRECTION,
	FIRE_PROJECTILE
}

enum eExplosionType
{
	MISSILE,
	MISSILE_BREACH_EXIT,
	CLUSTER,
	CLUSTER_BREACH
}

struct ExplosiveFiringData
{
	vector localThrowDirection
	float  throwSpeed
	int    group
}

struct
{















	var depthRui
	int aimExitVFX
	int ropeExitVFX
	int aimEndpointVFX
	bool aimPreviousWasSuccess

} file

struct
{
	float plantDotCheck					= DOT_45DEGREE
	bool  explosivesAvailableToAll		= true
	float breachThickness				= 512.0
	bool  breachAvailableToAll			= true
	bool  breachAttachesToDrone			= true
	bool  fireAvailableToAll			= false































































} tuning

void function MpAbilityBunkerBuster_Init()
{
	RegisterTuningStruct( "tuning", "fuse_bunker_buster_" )

	PrecacheWeapon( BUNKER_BUSTER_ABILITY_NAME )
	PrecacheModel( BUNKER_BUSTER_STUCK_MODEL_UP )
	PrecacheModel( BUNKER_BUSTER_STUCK_MODEL_DOWN )
	PrecacheModel( EXPLOSIVE_PROJECTILE_MODEL )
	PrecacheParticleSystem( BUNKER_BUSTER_AR_SPRAY )
	PrecacheParticleSystem( BUNKER_BUSTER_DANCING_FLAME_FX )
	PrecacheParticleSystem( BUNKER_BUSTER_BREACH_DECAL_FX )
	PrecacheParticleSystem( BUNKER_BUSTER_CLUSTER_TRAIL_FX )
	PrecacheParticleSystem( BUNKER_BUSTER_CLUSTER_GROUP_LAUNCHED_FX )
	PrecacheImpactEffectTable( BUNKER_BUSTER_MISSILE_EXPLOSION )
	PrecacheImpactEffectTable( BUNKER_BUSTER_CLUSTER_EXPLOSION )
	PrecacheImpactEffectTable( BUNKER_BUSTER_MISSILE_BREACH_EXIT_EXPLOSION )
	PrecacheImpactEffectTable( BUNKER_BUSTER_CLUSTER_BREACH_EXPLOSION )
	RegisterSignal( "BunkerBuster_Activate" )
	RegisterSignal( "BunkerBuster_Deactivate" )

	Remote_RegisterClientFunction( "BunkerBuster_OnBreachModeChanged", "bool", "bool" )








		StatusEffect_RegisterEnabledCallback( eStatusEffect.bunker_buster_highlight, BunkerBuster_HighlightEnabled )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.bunker_buster_highlight, BunkerBuster_HighlightDisabled )
		AddLocalPlayerTookDamageTypeCallback( eDamageSourceId.mp_ability_fuse_bunker_buster_fire, BunkerBuster_OnLocalPlayerTookFireDamage )

}

void function OnWeaponActivate_ability_BunkerBuster(entity weapon)
{
	entity owner = weapon.GetWeaponOwner()
	Assert( owner.IsPlayer() )







		if ( owner != GetLocalViewPlayer() )
			return

		EmitSoundOnEntity( owner, INFERNO_ACTIVATE_1P_SOUND )


		if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
		{
			TwoStepUltData data
			TwoStepUlt_CreateRui( data )
		}


}

void function OnWeaponDeactivate_ability_BunkerBuster(entity weapon)
{
	entity owner = weapon.GetWeaponOwner()
	Assert( owner.IsPlayer() )





		if ( owner != GetLocalViewPlayer() )
			return

		EmitSoundOnEntity(owner, INFERNO_DEACTIVATE_1P_SOUND)


		if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
		{
			thread TwoStepUlt_DestroyRui()
		}




	owner.Signal( "BunkerBuster_Deactivate" )
}

bool function OnWeaponAttemptOffhandSwitch_ability_BunkerBuster( entity weapon )
{
	return true
}

void function OnWeaponReadyToFire_ability_BunkerBuster( entity weapon )
{
}

var function OnWeaponPrimaryAttack_ability_BunkerBuster( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()
	var ammo = weapon.GetWeaponSettingInt( eWeaponVar.ammo_min_to_fire )


		owner.Signal( "BunkerBuster_Deactivate" )
		HidePlayerHint( "#FUSE_BUNKER_BUSTER_BREACH_ENTER" )
		HidePlayerHint( "#FUSE_BUNKER_BUSTER_BREACH_EXIT" )

	LaunchBomb( owner, weapon )


















	

	return ammo
}

void function TravelingSoundLoop_Thread(entity nade)
{
	while(IsValid(nade))
	{
		EmitSoundOnEntity( nade, BUNKER_BUSTER_MORTAR_TRAIL_SOUND )
		wait 2
	}
}

void function LaunchBomb(entity player, entity weapon)
{
	if( !IsValid( weapon ) )
		return


	if ( !weapon.ShouldPredictProjectiles() )
		return









		string soundString1P = weapon.HasMod( BUNKER_BUSTER_ALT_FIRE_MOD ) ? BUNKER_BUSTER_FIRE_BREACH_1P_SOUND : BUNKER_BUSTER_FIRE_1P_SOUND
		EmitSoundOnEntity( player, soundString1P )

}

void function OnProjectileCollision_ability_BunkerBuster( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical, bool isPassthrough )
{
	projectile.proj.projectileBounceCount++

	DeployableCollisionParams collisionParams
	collisionParams.pos = pos
	collisionParams.normal = normal
	collisionParams.hitEnt = hitEnt
	collisionParams.hitBox = hitbox
	collisionParams.isCritical = isCritical
	collisionParams.highDetailTrace = true

	if ( projectile.GetScriptName() == BUNKER_BUSTER_EXPLOSIVES_SCRIPT_NAME )
	{
		if ( DotProduct( normal, <0, 0, 1> ) > tuning.plantDotCheck || projectile.proj.projectileBounceCount > 5 )
			PlantStickyEntity( projectile, collisionParams )

		return
	}

	RiotDrillPlacementInfo breachResult
	breachResult.placementResult = BREACH_TRACE_RESULT_FAILURE
	if ( projectile.HasWeaponMod( BUNKER_BUSTER_ALT_FIRE_MOD ) )
	{
		TryBreach( projectile, breachResult, collisionParams )
	}

	
	if ( !projectile.HasWeaponMod( BUNKER_BUSTER_ALT_FIRE_MOD ) || breachResult.placementResult != BREACH_TRACE_RESULT_SUCCESS )
	{
		if ( DotProduct( normal, <0, 0, 1> ) < tuning.plantDotCheck && projectile.proj.projectileBounceCount < 5 )
			return
	}








	if ( hitEnt.GetScriptName() == ARMORED_LEAP_SHIELD_ANCHOR_SCRIPTNAME && projectile.proj.projectileBounceCount < 5 )
		return

	bool stickResult = PlantStickyEntity( projectile, collisionParams )

	if ( !stickResult )
	{
		if ( projectile.IsAtRest() )
			projectile.SetAngles( VectorToAngles( normal ) )
		else if ( projectile.proj.projectileBounceCount < 5 )
			return
	}

	entity breachGlassParent
	if ( IsValid( hitEnt ) && IsBreachableGlass( hitEnt ) )
		breachGlassParent = hitEnt

	DetonateBunkerBuster( breachResult, projectile, breachGlassParent )
}

void function TryBreach( entity projectile, RiotDrillPlacementInfo breachResult, DeployableCollisionParams collisionParams )
{
	entity owner = projectile.GetOwner()
	if ( !IsValid( owner ) )
		return

	if ( IsValid( collisionParams.hitEnt ) )
	{
		if ( collisionParams.hitEnt.GetScriptName() == CRYPTO_DRONE_SCRIPTNAME && !tuning.breachAttachesToDrone )
		{
			return
		}

		entity testHitEnt = collisionParams.hitEnt
		if ( IsValid( testHitEnt.GetParent() ) )
		{
			testHitEnt = testHitEnt.GetParent()
		}

		if ( testHitEnt.IsPlayer() || testHitEnt.IsNPC() )
		{
			return
		}
	}





	vector vel = projectile.GetVelocity()

	array<entity> ignoreArray = GetPlayerArray()
	ignoreArray.extend( GetPlayerDecoyArray() )
	ignoreArray.append( projectile )

	
	

	
	const float traceStartOffset = 5.0
	const float tracingHullScale = 2.5
	const float velScaleForEndPoint = 0.1
	vector traceStart = projectile.GetOrigin() - ( collisionParams.normal * traceStartOffset )
	vector traceEnd	= traceStart + velScaleForEndPoint * vel

	vector traceHullMins = tracingHullScale * projectile.GetBoundingMins()
	vector traceHullMaxs = tracingHullScale * projectile.GetBoundingMaxs()

	TraceResults traceResults = TraceHull( traceStart, traceEnd, traceHullMins, traceHullMaxs, ignoreArray, TRACE_MASK_SHOT, TRACE_COLLISION_GROUP_NONE )

	bool hitReviveShield = IsValid( collisionParams.hitEnt ) && collisionParams.hitEnt.GetScriptName() == REVIVE_SHIELD_SCRIPTNAME
	if ( hitReviveShield && traceResults.fraction == 1.0 && !traceResults.startSolid )
	{
		traceStart   = projectile.GetOrigin() + ( collisionParams.normal * traceStartOffset )
		traceEnd     = traceStart + velScaleForEndPoint * vel
		traceResults = TraceHullHighDetail( traceStart, traceEnd, traceHullMins, traceHullMaxs, ignoreArray, TRACE_MASK_SHOT, TRACE_COLLISION_GROUP_NONE, <0, 0, 1>, projectile )
	}

#if DEV
		if( BUNKER_BUSTER_BREACH_DEBUG )
		{
			DebugDrawBox( traceStart, projectile.GetBoundingMins(), projectile.GetBoundingMaxs(), COLOR_CYAN, 20, 7 )
			DebugDrawBox( traceStart, traceHullMins, traceHullMaxs, COLOR_CYAN, 20, 7 )
			DebugDrawBox( traceEnd, traceHullMins, traceHullMaxs, COLOR_YELLOW, 20, 7 )
			DebugDrawBox( traceResults.endPos, traceHullMins * 0.5, traceHullMaxs * 0.5, COLOR_RED, 20, 7 )
			DebugDrawLine( traceStart, traceEnd, COLOR_GREEN, true, 5.0 )
			if ( traceResults.startSolid )
				DebugDrawText( traceStart + <0, 0, 10>, "start solid", false, 7 )
			DebugDrawText( traceStart + <0, 0, 20>, "frac " + traceResults.fraction, false, 7 )
			DebugDrawLine( projectile.GetOrigin(), projectile.GetOrigin() + 0.1 * vel, COLOR_RED, true, 5.0 )
		}
#endif

	if ( traceResults.fraction <  1.0 || traceResults.startSolid )
	{
		breachResult.startSurfaceNormal = traceResults.surfaceNormal
		breachResult.startOrigin        = traceResults.startSolid ? traceStart : traceResults.endPos
		breachResult.startAngles        = VectorToAngles( vel )
		breachResult.rightVector        = projectile.GetRightVector()
		breachResult.placementResult    = BREACH_TRACE_RESULT_SUCCESS
		breachResult.hitEnt             = traceResults.hitEnt
		breachResult.weapon             = projectile.GetWeaponSource()
		FindOutputLocation( owner, breachResult )
	}




	return
}

void function DetonateBunkerBuster( RiotDrillPlacementInfo breachPlacement, entity projectile, entity breachGlassParent )
{

		projectile.SetVelocity( <0, 0, 0> )
		projectile.StopPhysics()































































































































}

int function FindOutputLocation( entity player, RiotDrillPlacementInfo placementInfo )
{
	const vector HULL_TRACE_MIN = <-4, -4, 0>
	const vector HULL_TRACE_MAX = <4, 4, 8>

	vector pos                             = placementInfo.startOrigin
	vector forward                         = AnglesToForward( placementInfo.startAngles )

	BreachTraceResults breachTraceResults
	breachTraceResults = BreachTrace( pos, forward, placementInfo.rightVector, HULL_TRACE_MIN, HULL_TRACE_MAX, tuning.breachThickness, HIT_ENTITY_CHECK_DYNAMIC_WORLD_ENTS, player, PHASE_ENTITY_OTHER )
	
	

	if ( breachTraceResults.result == BREACH_TRACE_RESULT_SUCCESS )
	{
		placementInfo.endAngles        = placementInfo.startAngles
		placementInfo.endOrigin        = breachTraceResults.endPos
		placementInfo.endSurfaceNormal = breachTraceResults.surfaceNormal
		
		
		
	}
	placementInfo.placementResult = breachTraceResults.result
	return placementInfo.placementResult
}









































































































































































































































































































































































































































































































































































































































































































































































































































bool function BunkerBuster_ShouldHighlight( entity viewPlayer, entity ent )
{
	if ( !IsValid( viewPlayer ) || !IsValid( ent ) )
		return false

	if ( !IsAlive( viewPlayer ) )
		return false

	if ( !viewPlayer.IsPlayer() || !PlayerHasPassive( viewPlayer, ePassives.PAS_FUSE ) )
		return false

	return StatusEffect_GetSeverity( ent, eStatusEffect.bunker_buster_highlight ) > 0.0
}

void function BunkerBuster_HighlightEnabled( entity ent, int statusEffect, bool actuallyChanged )
{
	ManageHighlightEntity( ent )
}

void function BunkerBuster_HighlightDisabled( entity ent, int statusEffect, bool actuallyChanged )
{
	ManageHighlightEntity( ent )
}

void function BunkerBuster_OnLocalPlayerTookFireDamage( float damage, vector damageOrigin, int damageType, int damageSourceId, entity attacker )
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	EmitSoundOnEntity( player, "flesh_fire_damage_1p" )
}

RiotDrillPlacementInfo function GetBunkerBusterPlacementInfo( entity player, entity weapon )
{
	int placementResult = eBreachPlacementResult.SUCCESS

	GrenadeIndicatorData endpointData = weapon.GetMostRecentGrenadeIndicatorData()
	vector breachDir = Normalize( endpointData.hitVelocity )

	entity testHitEnt = endpointData.hitEnt
	if ( IsValid( testHitEnt ) )
	{
		if ( IsValid( testHitEnt.GetParent() ) )
			testHitEnt = testHitEnt.GetParent()
	}

	if ( !IsValid( testHitEnt ) )
		placementResult = eBreachPlacementResult.FAILED_OUT_OF_RANGE
	else if ( testHitEnt.IsPlayer() || testHitEnt.IsNPC() )
		placementResult = eBreachPlacementResult.FAILED_SAFETY_CATCH
	RiotDrillPlacementInfo placementInfo
	placementInfo.startOrigin = endpointData.hitPos
	placementInfo.startAngles = VectorToAngles( breachDir )
	placementInfo.rightVector = player.GetRightVector()
	placementInfo.startSurfaceNormal = endpointData.hitNormal
	placementInfo.placementResult = placementResult
	placementInfo.hitEnt = endpointData.hitEnt

	if ( placementInfo.placementResult == eBreachPlacementResult.SUCCESS)
		placementInfo.placementResult = FindOutputLocation( player, placementInfo )

	return placementInfo
}

void function OnCreateClientPreviewFX_ability_BunkerBuster( entity weapon, entity player )
{
	if( BunkerBuster_IsBreachAvailableToPlayer( player ) )
	{
		AddPlayerHint( 4.5, 0.25, $"", "#FUSE_BUNKER_BUSTER_BREACH_ENTER" )
	}

	file.aimPreviousWasSuccess = true
}

void function OnUpdateClientPreviewFX_ability_BunkerBuster( entity weapon, entity player )
{
	const vector COLOR_FAILURE		= <255, 122, 0>
	const vector COLOR_DEPTH_MID 	= <255, 210, 73>
	const vector COLOR_SUCCESS 		= <255, 255, 255>

	if ( !IsValid( weapon ) )
		return

	GrenadeIndicatorData endpointData = weapon.GetMostRecentGrenadeIndicatorData()

	if ( !weapon.HasMod( BUNKER_BUSTER_ALT_FIRE_MOD ) )
	{
		if ( file.depthRui )
		{
			RuiDestroyIfAlive( file.depthRui )
			file.depthRui = null
		}

		if ( EffectDoesExist( file.aimExitVFX ) )
		{
			EffectStop( file.aimExitVFX, true, false )
		}

		if ( EffectDoesExist( file.ropeExitVFX ) )
		{
			EffectStop( file.ropeExitVFX, true, false )
		}

		if ( tuning.plantDotCheck == 0.0 )
		{
			if ( !EffectDoesExist( file.aimEndpointVFX ) )
			{
				file.aimEndpointVFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( $"P_arc_red" ), endpointData.hitPos, VectorToAngles( endpointData.hitNormal ) )
			}
			EffectSetControlPointVector( file.aimEndpointVFX, 0, endpointData.hitPos )
			EffectSetControlPointAngles( file.aimEndpointVFX, 0, VectorToAngles( endpointData.hitNormal ) )
			EffectSetControlPointVector( file.aimEndpointVFX, 1, endpointData.hitNormal * 400.0 )
			EffectSetControlPointVector( file.aimEndpointVFX, 3, <250, 250, 250> )			
			EffectSetControlPointAngles( file.aimEndpointVFX, 3, VectorToAngles( endpointData.hitNormal ) )
			EffectSetControlPointVector( file.aimEndpointVFX, 5, <250, 250, 250> )		
			EffectSetControlPointVector( file.aimEndpointVFX, 6, <1.5, 1.5, 1.5> )		
			EffectSetControlPointVector( file.aimEndpointVFX, 7, endpointData.hitNormal * 400.0 )
		}

		
		{









}
	}
	else
	{
		if ( EffectDoesExist( file.aimEndpointVFX ) )
			EffectStop( file.aimEndpointVFX, false, true )

		
		if ( file.depthRui == null )
		{
			file.depthRui = CreateFullscreenRui( $"ui/fuse_bunkerbuster.rpak" )
		}

		RiotDrillPlacementInfo placementInfo = GetBunkerBusterPlacementInfo( player, weapon )

		float distance = -1.0
		vector color = COLOR_FAILURE

		bool resultWasSuccess = true
		switch ( placementInfo.placementResult )
		{
			case eBreachPlacementResult.FAILED_GENERIC:
			case eBreachPlacementResult.FAILED_OUT_OF_RANGE:
			case eBreachPlacementResult.FAILED_WALL_TOO_THICK:
			case eBreachPlacementResult.FAILED_SAFETY_CATCH:
				resultWasSuccess = false
				break
			default:
				distance = Distance( placementInfo.startOrigin, placementInfo.endOrigin )
				float distanceFrac = distance / tuning.breachThickness
				color = GetTriLerpColor( distanceFrac, COLOR_SUCCESS, COLOR_DEPTH_MID, COLOR_FAILURE, 0.6, 0.3 )
				resultWasSuccess = true
		}

		if ( resultWasSuccess != file.aimPreviousWasSuccess )
		{
			file.aimPreviousWasSuccess = resultWasSuccess
			weapon.SetGrenadeIndicatorEffectUseBlockedFX( !resultWasSuccess )
		}

		RuiSetFloat( file.depthRui, "depth", distance )
		RuiSetFloat3( file.depthRui, "infoTextColorRGB", ( color / 255.0 ) )
		RuiSetBool( file.depthRui, "breachSuccess", resultWasSuccess )

		
		{
			if ( resultWasSuccess )
			{
				
				if ( !EffectDoesExist( file.aimExitVFX ) )
				{
					
				}
				else
				{
					vector exitVector = placementInfo.endSurfaceNormal
					EffectSetControlPointVector( file.aimExitVFX, 0, placementInfo.endOrigin )
					EffectSetControlPointAngles( file.aimExitVFX, 0 , VectorToAngles( exitVector ) + <90, 0, 0> )
				}

				

























			}
			else
			{
				if ( EffectDoesExist( file.aimExitVFX ) )
				{
					EffectStop( file.aimExitVFX, true, false )
				}

				if ( EffectDoesExist( file.ropeExitVFX ) )
				{
					EffectStop( file.ropeExitVFX, true, false )
				}
			}
		}
	}
}

void function OnDestroyClientPreviewFX_ability_BunkerBuster( entity weapon, entity player )
{
	if ( EffectDoesExist( file.aimEndpointVFX ) )
		EffectStop( file.aimEndpointVFX, false, true )

	if ( EffectDoesExist( file.aimExitVFX ) )
		EffectStop( file.aimExitVFX, false, true )

	if ( EffectDoesExist( file.ropeExitVFX ) )
		EffectStop( file.ropeExitVFX, false, true )

	if ( file.depthRui != null )
	{
		RuiDestroyIfAlive( file.depthRui )
		file.depthRui = null
	}

	weapon.SetGrenadeIndicatorEffectUseBlockedFX( false ) 

	HidePlayerHint( "#FUSE_BUNKER_BUSTER_BREACH_ENTER" )
}

void function BunkerBuster_OnBreachModeChanged( bool nowActive, bool wasToggleADS )
{
	if ( nowActive )
	{
		HidePlayerHint( "#FUSE_BUNKER_BUSTER_BREACH_ENTER" )
		if ( wasToggleADS )
		{
			AddPlayerHint( 4.5, 0.25, $"", "#FUSE_BUNKER_BUSTER_BREACH_EXIT" )
		}
	}
	else
	{
		HidePlayerHint( "#FUSE_BUNKER_BUSTER_BREACH_EXIT" )
		AddPlayerHint( 4.5, 0.25, $"", "#FUSE_BUNKER_BUSTER_BREACH_ENTER" )
	}
}


bool function BunkerBuster_AreExplosivesAvailableToPlayer( entity player )
{
	if ( tuning.explosivesAvailableToAll )
		return true
	else
		return IsValid( player ) && PlayerHasPassive( player, ePassives.PAS_FUSE ) && PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_THREE )

	unreachable
}

bool function BunkerBuster_IsBreachAvailableToPlayer( entity player )
{
	if ( tuning.breachAvailableToAll )
		return true
	else
		return false

	unreachable
}

bool function BunkerBuster_IsDancingFlameAvailableToPlayer( entity player )
{
	if ( tuning.fireAvailableToAll )
		return true
	else
		return IsValid( player ) && PlayerHasPassive( player, ePassives.PAS_FUSE ) && PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_THREE )

	unreachable
}