global function Mp_ability_shield_mines_line_init
global function OnProjectileCollision_ability_shield_mines_line








global function GenerateMineLocations
global function GetMineRadius
global function GetMineMinSeparation
global function GetMaxNumDeployables
global function ShieldMineLocationCrossesBarrier


global const string SHIELD_MINE_PROP_SCRIPTNAME = "conduit_shield_mine"

global const string SHIELD_MINE_BOMBARDMENT_WEAPON = "mp_ability_conduit_shield_mines_line"
const string SHIELD_MINES_LINE_CLASS_NAME = "mp_ability_conduit_shield_mines_line"


const asset SHIELD_MINE_MODEL = $"mdl/props/conduit/conduit_shield_jammer.rmdl"


const string SHIELD_MINE_IMPACT_SOUND = "Conduit_Ult_Impact_Default_3p"
const string SHIELD_MINE_LOOP_SOUND = "Conduit_Ult_Active_3p"
const string SHIELD_MINE_ARMING_SOUND = "Conduit_Ult_Arming_3p"
const string SHIELD_MINE_DEPLOY_SOUND = "Conduit_Ult_Jammers_Deploy_3p"

const string SHIELD_MINE_PLAYER_DMG_SOUND = "Conduit_Ult_Player_Damage_3p"
const string SHIELD_MINE_PLAYER_DMG_1P_SOUND = "Conduit_Ult_Player_Damage_1p"

const string SHIELD_MINE_DAMAGE_SPARK_SOUND = "Conduit_Ult_Jammers_Damage_3p"
const string SHIELD_MINE_DESTROY_SOUND = "Conduit_Ult_Jammers_Destroy_3p"
const string SHIELD_MINE_DESTROY_SELF_SOUND = "Conduit_Ult_Jammers_SelfDestroy_3p"


const string SHIELD_MINE_PLAYER_DMG_UPG_SOUND = "Conduit_Ult_LVL2_Player_Damage_LP_3p"
const string SHIELD_MINE_PLAYER_DMG_1P_UPG_SOUND = "Conduit_Ult_LVL2_Player_Damage_LP_1p"



const asset SHIELD_MINE_PLAYER_DMG_1P_FX = $"P_con_ult_hitfx_1p"
const asset SHIELD_MINE_PLAYER_DMG_3P_FX = $"P_emp_body_human"
const asset SHIELD_MINE_PLAYER_DMG_ROPE_FX = $"P_con_ult_damageRope"

const asset SHIELD_MINES_AIR_DEPLOY_FX = $"P_con_ult_jmr_deploy"
const asset SHIELD_MINES_RADIUS_FX = $"P_con_ult_mine"
const asset SHIELD_MINES_RADIUS_ENEMY_FX = $"P_con_ult_mine_enemy"
const asset SHIELD_MINES_CONNECTION_FX = $"P_con_ult_linkRope"

const asset SHIELD_MINE_DAMAGE_SPARK_FX = $"P_tesla_trap_dmg"
const asset SHIELD_MINE_DESTROY_FX = $"P_con_ult_jmr_death"
const asset SHIELD_MINE_DESTROY_ENEMY_FX = $"P_con_ult_jmr_death_enm"
const asset SHIELD_MINE_FAIL_FX = $"P_con_ult_jmr_fail"
const string SHIELD_MINE_FX_ATTACH = "fx_center"

const asset SHIELD_MINE_CHARGE_FX = $"P_con_ult_mine_chargeUp"
const asset SHIELD_MINE_CHARGE_ENEMY_FX = $"P_con_ult_mine_chargeUp_enm"


const asset SHIELD_MINE_JAMMED_UP_JAMMER_FX = $"P_con_ult_jmr_JammedUp"
global const asset JAMMED_UP_SCREEN_MATERIAL = $"vgui/HUD/screen_glitch_conduit"
global const string STOP_JAMMED_UP_SCREEN_FX_THREAD_SIGNAL = "ForceStopJammedUpScreenFX"
const string MINIMAP_JAMMED_ENDSIGNAL = "EndMinimapJammedEffect"
const string SHIELD_MINE_JAMMED_FX_SIGNAL = "ConduitShieldMineJammedFX"



const bool SHIELD_MINES_DEBUG = false

struct
{







} file

struct
{
	float lifetime = 45.0
	float damageDebounceTime = 1.0
	float damage = 10
	float health = 200
	float radius = 200
	float connectionFxRangeScalar = 2.25

	float armingTime = 0.5
	float airTravelTime = 0.75
	float minSeparationScalar = 0.7
	float shieldMineModelZOffset = 55
	float shieldMineModelZOffsetArming = 20
	float radiusScalar = 1.7













	int defaultLineCount = 7

	int concurrencyLineCount = 5


	

	float upgJamDuration = 10.0
	float minmapJamDuration = 8.8
	float upgMineRadiusScalar = 1.25
	float upgMineRadiusScalarConcur = 0.7
	float upgRadiusScalar = 1.2



} tuning

void function Mp_ability_shield_mines_line_init()
{
	RegisterTuningStruct( "tuning", "conduit_shield_mine_line_" )

	PrecacheParticleSystem( SHIELD_MINE_PLAYER_DMG_1P_FX )
	PrecacheParticleSystem( SHIELD_MINE_PLAYER_DMG_3P_FX )
	PrecacheParticleSystem( SHIELD_MINE_CHARGE_FX )
	PrecacheParticleSystem( SHIELD_MINE_CHARGE_ENEMY_FX )

	PrecacheParticleSystem( SHIELD_MINES_AIR_DEPLOY_FX )
	PrecacheParticleSystem( SHIELD_MINES_RADIUS_FX )
	PrecacheParticleSystem( SHIELD_MINES_RADIUS_ENEMY_FX )
	PrecacheParticleSystem( SHIELD_MINE_PLAYER_DMG_ROPE_FX )
	PrecacheParticleSystem( SHIELD_MINES_CONNECTION_FX )

	PrecacheParticleSystem( SHIELD_MINE_DAMAGE_SPARK_FX )
	PrecacheParticleSystem( SHIELD_MINE_DESTROY_FX )
	PrecacheParticleSystem( SHIELD_MINE_DESTROY_ENEMY_FX )
	PrecacheParticleSystem( SHIELD_MINE_FAIL_FX )


	PrecacheParticleSystem( SHIELD_MINE_JAMMED_UP_JAMMER_FX )


	PrecacheScriptString( SHIELD_MINE_PROP_SCRIPTNAME )

	PrecacheModel( SHIELD_MINE_MODEL )

	PrecacheWeapon( SHIELD_MINE_BOMBARDMENT_WEAPON )


	INVALID_GRAVITY_CANNON_PLACEABLES.append( SHIELD_MINES_LINE_CLASS_NAME )











		RegisterSignal( "PatternTargetingUI_Signal" )
		AddScriptNameCreateCallback( SHIELD_MINE_PROP_SCRIPTNAME, AddThreatIndicator )

		RegisterSignal( STOP_JAMMED_UP_SCREEN_FX_THREAD_SIGNAL )
		RegisterSignal( MINIMAP_JAMMED_ENDSIGNAL )
		PrecacheHUDMaterial( JAMMED_UP_SCREEN_MATERIAL )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.jammed_up, ScreenJamUpEnabled )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.jammed_up, ScreenJamUpDisabled )



}





















































float function GetMineRadius( entity owner )
{
	float result = tuning.radius

	if( PlayerHasPassive( owner, ePassives.PAS_ULT_UPGRADE_TWO ) ) 
	{
		result *= tuning.upgMineRadiusScalar
	}

	if( PlayerHasPassive( owner, ePassives.PAS_ULT_UPGRADE_ONE ) ) 
	{
		result *= tuning.upgMineRadiusScalarConcur
	}


	return result
}

float function GetMineMinSeparation()
{
	return tuning.radius * tuning.minSeparationScalar
}

int function GetMaxNumDeployables( entity player )
{

	return PlayerHasPassive( player, ePassives.PAS_ULT_UPGRADE_ONE ) ? tuning.concurrencyLineCount : tuning.defaultLineCount



}

bool function ShieldMineLocationCrossesBarrier( vector mineLocation, vector barrierPosition, vector barrierNormal )
{
	if ( barrierNormal == ZERO_VECTOR || DotProduct( barrierNormal, UP_VECTOR ) >= DOT_45DEGREE )
		return false

	vector armedMineLocation = mineLocation + UP_VECTOR * ( tuning.shieldMineModelZOffset + tuning.shieldMineModelZOffsetArming )
	return DotProduct( armedMineLocation - barrierPosition, barrierNormal ) < 0.0
}

array<vector> function GenerateMineLocations( entity weapon, vector airBurstLocation, vector directionRight, bool DEBUG_DRAW, int projectileID = -1, bool simulateCollisions = true )
{
	array<vector> mineLocations
	array<float> radiusMultiple
	entity owner = weapon.GetOwner()

	if( !IsValid( owner ) )
		return mineLocations

	int maxNumDeployablesEachSide = GetMaxNumDeployables(owner ) / 2

	if( projectileID != 1 )
	{
		for( int i = -maxNumDeployablesEachSide; i < 0; i++ )
		{
			radiusMultiple.append( float( i ) )
		}
	}

	if( projectileID != 0 )
	{
		for( int i = maxNumDeployablesEachSide; i >= 0; i-- )
		{
			radiusMultiple.append( float( i ) )
		}
	}



	float radiusScalar = PlayerHasPassive( owner, ePassives.PAS_ULT_UPGRADE_ONE ) ? tuning.upgRadiusScalar : tuning.radiusScalar 




	for( int i = 0; i < radiusMultiple.len(); i++ )
	{
		
		float offsetDistance = radiusMultiple[i] * radiusScalar * tuning.radius
		vector idealMinePos  = airBurstLocation + offsetDistance * directionRight - UP_VECTOR * ShieldMines_GetAirburstHeight()
		vector launchVel     = CalcProjectileTrajectory( airBurstLocation, idealMinePos, tuning.airTravelTime, false )

		vector minePos = idealMinePos
		if ( simulateCollisions )
		{
			minePos = weapon.SimulateGrenadeImpactPos( airBurstLocation, launchVel , -1, 3 )
		}

#if DEV
		const float DRAW_TIME = 0.1
		if ( DEBUG_DRAW )
		{
			DebugDrawSphere( airBurstLocation, 6, COLOR_GREEN, false, DRAW_TIME )
			DebugDrawSphere( idealMinePos, 6, COLOR_YELLOW, false, DRAW_TIME )
			DebugDrawSphere( minePos, 5, COLOR_GREEN, false, DRAW_TIME )
			DebugDrawText( minePos, (" Mine: " + radiusMultiple[i]), false, DRAW_TIME)
			DebugDrawArrow( airBurstLocation, minePos, 3, COLOR_LIGHT_GREEN, false, DRAW_TIME )

			vector lineEnd = airBurstLocation+ Normalize(launchVel)*30
			DebugDrawText( lineEnd, ("Proj: " + projectileID + " Mine: " + radiusMultiple[i]), false, DRAW_TIME)
			DebugDrawArrow(airBurstLocation, lineEnd, 5, COLOR_LIGHT_RED, false, DRAW_TIME)
			DebugDrawText( minePos + <0, 0, 100>, ("Index " + i ), false, DRAW_TIME)

			
			if( mineLocations.len() > 0 && projectileID == -1 )
			{
				vector prevMinePos = mineLocations.top()

				vector dirToNew    = Normalize( minePos - prevMinePos )
				float distance     = Distance( prevMinePos, minePos )
				DebugDrawText( prevMinePos + (dirToNew*distance/2), ("D: " + distance ), false, DRAW_TIME)
				DebugDrawLine(prevMinePos, minePos, COLOR_YELLOW, false, DRAW_TIME)
			}
		}
#endif
		mineLocations.append( minePos )
	}

	return mineLocations
}



void function OnProjectileCollision_ability_shield_mines_line( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{
	entity player = projectile.GetOwner()
	if ( hitEnt == player )
		return

	DeployableCollisionParams cp
	cp.pos        = pos
	cp.normal     = normal
	cp.hitEnt     = hitEnt
	cp.hitBox     = hitBox
	cp.isCritical = isCritical

		cp.deployableFlags = eDeployableFlags.VEHICLES_NO_STICK






	bool result = PlantStickyEntityThatBouncesOffWalls( projectile, cp, DOT_45DEGREE )

	if ( !result )
	{





















		return
	}





































	projectile.Destroy()
}










































































































































































































































































































































































































































































































































































































































































































































































































































void function AddThreatIndicator( entity grenade )
{
	SetAllowForKillreplayProjectileCam( grenade )
	SetCustomKillreplayChaseCamFromWeaponClass( grenade, SHIELD_MINE_BOMBARDMENT_WEAPON )

	
	entity player         = GetLocalViewPlayer()
	entity grenadeOwner = grenade.GetOwner()
	ShowGrenadeArrow( player, grenade, GetMineRadius( grenadeOwner )*1.4, 0.0, false, eThreatIndicatorVisibility.INDICATOR_SHOW_TO_ENEMIES, <0, 0, tuning.shieldMineModelZOffset> )
}


void function ScreenJamUpEnabled( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	thread Chroma_EMPEffect()

	if( StatusEffect_HasSeverity( player, eStatusEffect.emp ) )
	{
		player.Signal( STOP_EMP_SCREEN_FX_THREAD_SIGNAL )
	}

	thread EmpScreenFXRefreshAndMangage_Thread( player, eStatusEffect.jammed_up, eStatusEffect.emp, JAMMED_UP_SCREEN_MATERIAL, STOP_JAMMED_UP_SCREEN_FX_THREAD_SIGNAL )
	thread JamMiniMap_Thread( player )
}

void function JamMiniMap_Thread( entity player )
{
	player.EndSignal( "OnDeath", "OnDestroy", MINIMAP_JAMMED_ENDSIGNAL )
	MinimapJammed_Enabled_Global( player, -1 )

	PassByReferenceBool needsMinimapJamCleaup
	needsMinimapJamCleaup.value = true

	OnThreadEnd(
		function() : ( player, needsMinimapJamCleaup )
		{
			if( IsValid( player ) && needsMinimapJamCleaup.value )
				MinimapJammed_Disabled_Global( player )
		}
	)

	float jammedupDurationTimeDiff = tuning.upgJamDuration - tuning.minmapJamDuration
	float curMinimapJamAlpha = 1.0
	float startTime = Time()
	while( StatusEffect_GetTimeRemaining( player, eStatusEffect.jammed_up ) > jammedupDurationTimeDiff )
	{
		WaitFrame()
	}

	needsMinimapJamCleaup.value = false
	MinimapJammed_Disabled_Global( player )

	while( StatusEffect_HasSeverity( player, eStatusEffect.jammed_up ) )
	{
		if( StatusEffect_GetTimeRemaining( player, eStatusEffect.jammed_up ) > jammedupDurationTimeDiff )
		{
			thread JamMiniMap_Thread( player )
			return 
		}
		WaitFrame()
	}
}

void function ScreenJamUpDisabled( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	player.Signal( MINIMAP_JAMMED_ENDSIGNAL )

	if( StatusEffect_HasSeverity( player, eStatusEffect.emp ) )
	{
		thread EmpScreenFXRefreshAndMangage_Thread( player, eStatusEffect.emp, eStatusEffect.jammed_up, ORIGINAL_EMP_SCREEN_FX_MATERIAL, STOP_EMP_SCREEN_FX_THREAD_SIGNAL )
		return
	}

	Hud_Hide( clGlobal.empScreenEffect )
}




