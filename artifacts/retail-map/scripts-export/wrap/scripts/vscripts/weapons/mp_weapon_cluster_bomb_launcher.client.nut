global function MpWeaponClusterBombLauncher_Init
global function OnProjectileCollision_weapon_cluster_bomb_launcher
global function OnWeaponOwnerChanged_weapon_cluster_bomb_launcher






global function ServerToClient_ShowClusterBombJumpRadiusToOwner

global function ServerToClient_StopClusterBombJumpWindow

global function OnCreateClientPreviewFX_Cluster_Bomb_Launcher
global function OnDestroyClientPreviewFX_Cluster_Bomb_Launcher



const asset CLUSTER_BOMB_MODEL = $"mdl/weapons_r5/misc_fuse_tactical_grenade/w_fuse_tactical_grenade_projectile.rmdl"
const asset CLUSTER_BOMB_FIRST_EXPLOSION_FX = $"P_fuse_tac_exp_air"
const asset CLUSTER_BOMB_SECONDARY_EXPLOSION_FX = $"P_fuse_tac_exp_air"
const asset CLUSTER_BOMB_LAUNCHER_IMPACT_FX = $"P_fuse_tac_impact"
const asset CLUSTER_BOMB_LAUNCHER_LIGHT_FX = $"P_fuse_tac_light"
const asset CLUSTER_BOMB_JUMPER_FOLLOW_FX = $"P_fuse_tacLeap_launch"
const asset CLUSTER_BOMB_JUMPER_GROUND_FX = $"P_fuse_tacLeap_shockwave"
const asset CLUSTER_BOMB_JUMP_INDICATOR_FX = $"P_ar_target_fuse_instant_jump"
const vector CLUSTER_BOMB_JUMP_INDICATOR_FX_COLOR = < 110, 110, 170 >
const float CLUSTER_BOMB_JUMP_INDICATOR_FX_RADIUS = 95.0		
const float CLUSTER_BOMB_JUMP_INDICATOR_FX_RADIUS_SCALE = 20.0	
const string CLUSTER_BOMB_JUMPER_MOD_NAME = "upgrade_fuse_tac_jump"
const string CLUSTER_BOMB_INITIAL_IMPACT_TABLE = "exp_fuse_tac_bomb"
const string CLUSTER_BOMB_FIRST_EXPLOSION_IMPACT_TABLE = "exp_fuse_tac_bomb_first_explo"
const string CLUSTER_BOMB_SECONDARY_EXPLOSION_IMPACT_TABLE = "exp_fuse_tac_bomb_secondary_explo"
const string CLUSTER_BOMB_TIMER_SFX = "Fuse_Tactical_Timer_3p"
const string CLUSTER_BOMB_TIMER_UPGRADED_SFX = "Fuse_Tactical_Timer_Upgraded_3p"
const string CLUSTER_BOMB_JUMPER_SFX_1P = "Fuse_Tactical_KnuckleJumper_Jump_1p"
const string CLUSTER_BOMB_JUMPER_SFX_3P = "Fuse_Tactical_KnuckleJumper_Jump_3p"
const string CLUSTER_BOMB_JUMPER_FOLLOW_SFX_ENEMIES = "Fuse_Tactical_KnuckleJumper_AirborneMvmt_3p"
const string CLUSTER_BOMB_JUMPER_FOLLOW_SFX_TEAM = "Fuse_Tactical_KnuckleJumper_AirborneMvmt_3p_Enemy"

const string SIGNAL_LAST_BOMB_LAUNCHED = "ClusterBomb_LastBombLaunched"
const string SIGNAL_STOP_CLUSTER_BOMB_JUMP_WINDOW = "StopClusterBombJumpWindow"
const string SIGNAL_CLUSTER_BOMB_JUMP_WINDOW_CLOSED = "ClusterBombJumpWindowClosed"
const string CLUSTER_BOMB_STICKY_BOMB_MOD_NAME = "upgrade_sticky_bomb"
const string CLUSTER_BOMB_STICKY_BOMB_HIT_1P_VS_3P = "Fuse_Tac_Bomb_LVL3_Impact_Player_1p_vs_3p" 
const string CLUSTER_BOMB_STICKY_BOMB_HIT_3P_VS_1P = "Fuse_Tac_Bomb_LVL3_Impact_Player_3p_vs_1p" 
const string CLUSTER_BOMB_STICKY_BOMB_HIT_3P_VS_3P = "Fuse_Tac_Bomb_LVL3_Impact_Player_3p_vs_3p" 



const int CLUSTER_BOMB_WEAPON_SLOT = eOffhandInv.EQUIPMENT
const string CLUSTER_BOMB_WEAPON = "mp_weapon_cluster_bomb"
const string CLUSTER_BOMB_LAUNCHER_WEAPON = "mp_weapon_cluster_bomb_launcher"
const vector INVALID_CLUSTER_BOMB_SOURCE_ORIGIN = <0,0,0>
const float CLUSTER_BOMB_GROUND_SURFACE_MIN_DOT = DOT_45DEGREE


const array<float> CLUSTER_BOMB_BURST_1_YAW_OFFSETS = [ 90.0, 270.0 ]
const array<float> CLUSTER_BOMB_BURST_2_YAW_OFFSETS = [ 90.0, 270.0 ]
const array<float> CLUSTER_BOMB_BURST_3_YAW_OFFSETS = [ 45.0, 135.0, 225.0, 215.0 ]


const bool JUMP_LAUNCH_DEBUG = false
#if DEV
const bool CLUSTER_BOMB_EXPLOSION_DEBUG = false
#endif






















struct
{
	array< entity > activeClusterBombs	






} file

struct
{

		float jumpPushPower = 800.0




	float jumpPushDirZOffset = 40.0
	float jumpPushVelocityZOffset = 300.0
	float jumpPushVelocityInfluence = 2.0
	float jumpAreaRadius = 100.0
	float jumpAreaMaxBombHeightAboveOwner = 40.0



		bool showJumpRingVFX = true




		float jumpRadiusFXValidityCheckDelay = 0.1
		float nearbyJumpBombsCheckDelay = 0.05
		float jumpHintDuration = 4.5
		float adsHintDuration = 5.0






















































} tuning

void function MpWeaponClusterBombLauncher_Init()
{
	PrecacheModel( CLUSTER_BOMB_MODEL )
	PrecacheWeapon( CLUSTER_BOMB_WEAPON )
	PrecacheParticleSystem( CLUSTER_BOMB_LAUNCHER_IMPACT_FX )
	PrecacheParticleSystem( CLUSTER_BOMB_LAUNCHER_LIGHT_FX )
	PrecacheParticleSystem( CLUSTER_BOMB_FIRST_EXPLOSION_FX )
	PrecacheParticleSystem( CLUSTER_BOMB_SECONDARY_EXPLOSION_FX )
	PrecacheParticleSystem( CLUSTER_BOMB_JUMPER_FOLLOW_FX )
	PrecacheParticleSystem( CLUSTER_BOMB_JUMPER_GROUND_FX )
	PrecacheParticleSystem( CLUSTER_BOMB_JUMP_INDICATOR_FX )
	PrecacheImpactEffectTable( CLUSTER_BOMB_INITIAL_IMPACT_TABLE )
	PrecacheImpactEffectTable( CLUSTER_BOMB_FIRST_EXPLOSION_IMPACT_TABLE )
	PrecacheImpactEffectTable( CLUSTER_BOMB_SECONDARY_EXPLOSION_IMPACT_TABLE )

	Remote_RegisterClientFunction( "ServerToClient_ShowClusterBombJumpRadiusToOwner", "entity" )

	Remote_RegisterClientFunction( "ServerToClient_StopClusterBombJumpWindow", "entity" )
	Remote_RegisterServerFunction( "ClientCallback_ClusterBombJumpWindowClosed", "int", INT_MIN, INT_MAX )
	RegisterSignal( SIGNAL_STOP_CLUSTER_BOMB_JUMP_WINDOW )
	RegisterSignal( SIGNAL_CLUSTER_BOMB_JUMP_WINDOW_CLOSED )










	AddCallback_OnPassiveChanged( ePassives.PAS_FUSE, ClusterBomb_JumpUpgradeChanged )	
	AddCallback_OnPassiveChanged( ePassives.PAS_TAC_UPGRADE_ONE, ClusterBomb_StickyBombUpgradeChanged )




	RegisterTuningStruct( "tuning", "fuse_tac_" )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _______________SharedWeaponCallbacks_________________________(){}
#endif

void function OnWeaponOwnerChanged_weapon_cluster_bomb_launcher( entity weapon, WeaponOwnerChangedParams changeParams )
{





}

void function OnProjectileCollision_weapon_cluster_bomb_launcher( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical, bool isPassthrough )
{
	if ( !IsValid( hitEnt ) )
		return

	entity projectileOwner = projectile.GetOwner()
	if ( IsValid( projectileOwner ) && hitEnt == projectile.GetOwner() )
		return

	if ( hitEnt.IsPlayer() && IsFriendlyTeam( hitEnt.GetTeam(), projectile.GetTeam() ) )
		return

	if ( hitEnt.IsPlayerVehicle() && IsFriendlyTeam( hitEnt.GetTeam(), projectile.GetTeam() ) )
		return







	DeployableCollisionParams collisionParams
	collisionParams.pos = pos
	collisionParams.normal = ( LengthSqr( normal ) > FLT_EPSILON) ? normal : UP_VECTOR
	collisionParams.hitEnt = hitEnt
	collisionParams.hitBox = hitbox
	collisionParams.isCritical = isCritical
	collisionParams.highDetailTrace = true
	collisionParams.ignoreHullSize = true

	if ( hitEnt.IsPlayer() && StatusEffect_GetTimeRemaining(hitEnt, eStatusEffect.death_totem_recall) > 0.0 )
	{
		projectile.SetVelocity( <0,0,0> )
		projectile.ClearParent()
		projectile.SetPhysics( MOVETYPE_FLYGRAVITY )
	}
	else
	{
		PlantStickyEntity( projectile, collisionParams, ZERO_VECTOR, false, ( hitEnt.IsPlayer() || hitEnt.IsNPC() ) ? true : false )
	}




























}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _________________ServerScript____________________(){}
#endif




























































































































































































































































































































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _______________SharedScript_________________________(){}
#endif

void function ClusterBomb_JumpUpgradeChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{






		if( InPrediction() )

		{
			entity weapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
			if ( IsValid( weapon ) && weapon.HasMod( CLUSTER_BOMB_JUMPER_MOD_NAME ) )
			{
				weapon.RemoveMod( CLUSTER_BOMB_JUMPER_MOD_NAME )
			}
		}
	}

	if ( nowHas )
	{





		if( InPrediction() )

		{
			entity weapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
			if ( IsValid( weapon ) )
			{
				weapon.AddMod( CLUSTER_BOMB_JUMPER_MOD_NAME )
			}
		}
	}
}


void function ClusterBomb_StickyBombUpgradeChanged( entity player, int passive, bool didHave, bool nowHas )
{

		if( !InPrediction() )
			return


	if( !PlayerHasPassive( player, ePassives.PAS_FUSE ) )
		return

	entity clusterBombWeapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )

	if( !IsValid( clusterBombWeapon ) || clusterBombWeapon.GetWeaponClassName() != CLUSTER_BOMB_LAUNCHER_WEAPON )
		return

	if ( didHave )
	{
		if ( clusterBombWeapon.HasMod( CLUSTER_BOMB_STICKY_BOMB_MOD_NAME ) )
		{
			clusterBombWeapon.RemoveMod( CLUSTER_BOMB_STICKY_BOMB_MOD_NAME )
		}
	}

	if ( nowHas )
	{
		if ( !clusterBombWeapon.HasMod( CLUSTER_BOMB_STICKY_BOMB_MOD_NAME ) )
		{
			clusterBombWeapon.AddMod( CLUSTER_BOMB_STICKY_BOMB_MOD_NAME )
		}
	}
}


vector ornull function ClusterBomb_GetPlayerLaunchVelocity( entity player, entity clusterBomb )
{
	if ( !IsValid( clusterBomb ) )
		return null

	if ( clusterBomb.GetOwner() != player )
		return null

	if ( !ClusterBomb_IsPlayerWithinJumpArea( player, clusterBomb ) )
		return null

	
	
	vector dir = Normalize( player.GetOrigin() + <0, 0, tuning.jumpPushDirZOffset> - clusterBomb.GetOrigin() )
	vector vel = Normalize( player.GetVelocity() + <0, 0, tuning.jumpPushVelocityZOffset> )
	vector pushVelocity = Normalize( dir + tuning.jumpPushVelocityInfluence * vel ) * tuning.jumpPushPower
	if ( LengthSqr( pushVelocity ) > 0.0 )
	{
		return pushVelocity
	}

	return null
}

bool function ClusterBomb_IsBombStuckToCharacter( entity clusterBomb )
{
	entity bombParent = clusterBomb.GetParent()
	return IsValid( bombParent ) && ( bombParent.IsPlayer() || bombParent.IsNPC() )
}

bool function ClusterBomb_IsBombOnGround( entity clusterBomb )
{
	return clusterBomb.GetForwardVector().Dot( UP_VECTOR ) >= CLUSTER_BOMB_GROUND_SURFACE_MIN_DOT
}

bool function ClusterBomb_IsPlayerWithinJumpArea( entity player, entity clusterBomb )
{
	if ( ClusterBomb_IsBombStuckToCharacter( clusterBomb ) )
		return false

	if ( clusterBomb.GetOrigin().z > player.GetOrigin().z + tuning.jumpAreaMaxBombHeightAboveOwner )
		return false

	if ( DistanceSqr( player.GetOrigin(), clusterBomb.GetOrigin() ) > tuning.jumpAreaRadius * tuning.jumpAreaRadius )
		return false

	TraceResults results = TraceLine( clusterBomb.GetOrigin(), player.GetWorldSpaceCenter(), [ clusterBomb, player ], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_BLOCK_WEAPONS, clusterBomb )
	if ( results.fraction < 1.0 )
		return false

	return true
}

void function ClusterBomb_OnPlayerJump( entity player )
{
	if( player.IsPhaseShifted() )
		return

	foreach ( clusterBomb in file.activeClusterBombs )
	{
		vector ornull launchVelocity = ClusterBomb_GetPlayerLaunchVelocity( player, clusterBomb )
		if ( launchVelocity == null )
			continue

		expect vector( launchVelocity )
		player.PlayerLaunch( launchVelocity, false )

























		return
	}
}


bool function DoesPlayerHaveStickyBombUgprade( entity player )
{
	return PlayerHasPassive( player, ePassives.PAS_TAC_UPGRADE_ONE )
}

bool function DoesPlayerHaveBigBangUpgrade( entity player )
{
	return PlayerHasPassive( player, ePassives.PAS_TAC_UPGRADE_TWO )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _______________ClientScript_________________________(){}
#endif



void function ServerToClient_StopClusterBombJumpWindow( entity clusterBomb )
{
	if ( IsValid( clusterBomb ) )
		Signal( clusterBomb, SIGNAL_STOP_CLUSTER_BOMB_JUMP_WINDOW )
}


void function ServerToClient_ShowClusterBombJumpRadiusToOwner( entity projectile )
{
	if ( !IsValid( projectile ) )
		return

	thread ManageJumpRadiusFX( projectile )
}

void function ManageJumpRadiusFX( entity clusterBomb )
{

	EndSignal( clusterBomb, SIGNAL_STOP_CLUSTER_BOMB_JUMP_WINDOW )


	
	int ringFX


	if( ( JUMP_LAUNCH_DEBUG || tuning.showJumpRingVFX ) && !ClusterBomb_IsBombStuckToCharacter( clusterBomb ) && ClusterBomb_IsBombOnGround( clusterBomb ) )



	{
		 ringFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( $"P_ar_target_fuse_instant_jump" ), clusterBomb.GetOrigin(), clusterBomb.GetAngles() )
		 EffectSetControlPointVector( ringFX, 1, CLUSTER_BOMB_JUMP_INDICATOR_FX_COLOR )
		 EffectSetControlPointVector( ringFX, 2, <CLUSTER_BOMB_JUMP_INDICATOR_FX_RADIUS / CLUSTER_BOMB_JUMP_INDICATOR_FX_RADIUS_SCALE, 0, 0> )
	}

	entity bombOwner = clusterBomb.GetOwner()
	if ( !HasPlayerMovementEventCallback( bombOwner, ePlayerMovementEvents.JUMP, ClusterBomb_OnPlayerJump ) )
		AddPlayerMovementEventCallback( bombOwner, ePlayerMovementEvents.JUMP, ClusterBomb_OnPlayerJump )

	file.activeClusterBombs.append( clusterBomb )

	if ( file.activeClusterBombs.len() == 1 )
		thread CheckForNearbyJumpBombs( bombOwner )

	OnThreadEnd(
		function( string signalID, var owner ) : ( ringFX, bombOwner, clusterBomb )
		{
			file.activeClusterBombs.fastremovebyvalue( clusterBomb )


			if ( IsValid( bombOwner ) && file.activeClusterBombs.len() < 1 )
			{
				if ( HasPlayerMovementEventCallback( bombOwner, ePlayerMovementEvents.JUMP, ClusterBomb_OnPlayerJump ) )
					RemovePlayerMovementEventCallback( bombOwner, ePlayerMovementEvents.JUMP, ClusterBomb_OnPlayerJump )

				HidePlayerHint( "#FUSE_CLUSTER_JUMP_HINT" )
			}







			if( EffectDoesExist( ringFX ) )
			{
				EffectStop( ringFX, true, false )
			}


			if ( IsValid( bombOwner ) && IsValid( clusterBomb ) )
				Remote_ServerCallFunction( "ClientCallback_ClusterBombJumpWindowClosed", clusterBomb.GetEncodedEHandle() )

		}
	)

	while ( IsValid( clusterBomb ) )	
	{
		wait tuning.jumpRadiusFXValidityCheckDelay
	}
}

void function CheckForNearbyJumpBombs( entity bombOwner )
{
	EndSignal( bombOwner, "OnDestroy", "OnDeath", "BleedOut_OnStartDying" )

	OnThreadEnd(
		function() : ()
		{
			HidePlayerHint( "#FUSE_CLUSTER_JUMP_HINT" )
		}
	)


	bool showingHint = false
	while ( file.activeClusterBombs.len() > 0 )
	{
		int nearbyUsableBombs
		foreach ( activeClusterBomb in file.activeClusterBombs )
		{
			if ( !IsValid( activeClusterBomb ) || !IsValid( bombOwner ) )
				continue

			if ( ClusterBomb_IsPlayerWithinJumpArea( bombOwner, activeClusterBomb ) )
			{
				nearbyUsableBombs++
			}
		}

		if ( showingHint && ( nearbyUsableBombs == 0 || bombOwner.IsPhaseShifted() ) )
		{
			HidePlayerHint( "#FUSE_CLUSTER_JUMP_HINT" )
			showingHint = false
		}
		else if ( !showingHint && nearbyUsableBombs > 0 && !bombOwner.IsPhaseShifted() )
		{
			AddPlayerHint( tuning.jumpHintDuration, 0.0, $"", "#FUSE_CLUSTER_JUMP_HINT" )
			showingHint = true
		}

		wait tuning.nearbyJumpBombsCheckDelay
	}
}

void function OnCreateClientPreviewFX_Cluster_Bomb_Launcher( entity weapon, entity player )
{
	AddPlayerHint( tuning.adsHintDuration, 0.25, $"", "#FUSE_TAC_ADS_HINT" )
}

void function OnDestroyClientPreviewFX_Cluster_Bomb_Launcher( entity weapon, entity player )
{
	HidePlayerHint( "#FUSE_TAC_ADS_HINT" )
}

