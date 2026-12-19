global function MpWeaponPhaseTunnel_Init
global function OnWeaponActivate_weapon_phase_tunnel
global function OnWeaponDeactivate_weapon_phase_tunnel
global function OnWeaponAttemptOffhandSwitch_weapon_phase_tunnel

global function OnWeaponChargeBegin_weapon_phase_tunnel
global function OnWeaponChargeEnd_weapon_phase_tunnel

global function OnWeaponPrimaryAttack_ability_phase_tunnel


































global function PhaseTunnel_IsPortalExitPointValid


global function AddCallback_OnPhaseTunnelStartClient
global function RemoveCallback_OnPhaseTunnelStartClient
global function HasCallback_OnPhaseTunnelStartClient

global function AddCallback_OnPhaseTunnelEndClient
global function RemoveCallback_OnPhaseTunnelEndClient
global function HasCallback_OnPhaseTunnelEndClient


global const float PHASE_TUNNEL_CROUCH_HEIGHT = 48

const string SOUND_ACTIVATE_1P = "Wraith_PhaseGate_FirstGate_DeviceActivate_1p" 
const string SOUND_ACTIVATE_3P = "Wraith_PhaseGate_FirstGate_DeviceActivate_3p" 
const string SOUND_SUCCESS_1P = "Wraith_PhaseGate_FirstGate_Place_1p" 
const string SOUND_SUCCESS_3P = "Wraith_PhaseGate_FirstGate_Place_3p" 
const string SOUND_PREPORTAL_LOOP = "Wraith_PhaseGate_PrePortal_Loop" 
const string SOUND_PORTAL_OPEN = "Wraith_PhaseGate_Portal_Open" 
const string SOUND_PORTAL_LOOP = "Wraith_PhaseGate_Portal_Loop" 
const string SOUND_PORTAL_CLOSE = "Wraith_PhaseGate_Portal_Expire" 
const string SOUND_PORTAL_TRAVEL_1P = "Wraith_phasegate_Travel_1p"
const string SOUND_PORTAL_TRAVEL_3P = "Wraith_phasegate_Travel_3p"
const string SOUND_PORTAL_TRAVEL_1P_BREACH = "Ash_PhaseBreach_Travel_1p"
const string SOUND_PORTAL_TRAVEL_3P_BREACH = "Ash_PhaseBreach_Travel_3p"
const string SOUND_PORTAL_TRAVEL_1P_TRANSPORT = "Alter_Ult_Teleport_VoidEnter_1p"
const string SOUND_PORTAL_TRAVEL_3P_TRANSPORT = "Alter_Ult_Teleport_VoidEnter_3p"





global const string PHASETUNNEL_BLOCKER_SCRIPTNAME = "phase_tunnel_blocker"
global const string PHASETUNNEL_PRE_BLOCKER_SCRIPTNAME = "pre_phase_tunnel_blocker"
const string PHASETUNNEL_MOVER_SCRIPTNAME = "phase_tunnel_mover"

const float FRAME_TIME = 0.1

const asset PHASE_TUNNEL_3P_FX = $"P_ps_gauntlet_arm_3P"
const asset PHASE_TUNNEL_PREPLACE_FX = $"P_phasegate_pre_portal"
const asset PHASE_TUNNEL_FX = $"P_phasegate_portal"
const asset PHASE_TUNNEL_CROUCH_FX = $"P_phasegate_portal_rnd"
const asset PHASE_TUNNEL_ABILITY_ACTIVE_FX = $"P_phase_dash_start"
const asset PHASE_TUNNEL_1P_FX = $"P_phase_tunnel_player"

const asset PHASE_DOME_FX = $"P_phasegate_big_ball_portal"
const asset PHASE_DOME_AR_FX = $"P_wraith_upgrades_center_AR"
const asset PHASE_DOME_ICON = $"rui/hud/legend_upgrades/upgrade_wraith_ult_phase_dome"
const asset PHASE_DOME_MODEL = $"mdl/fx/ice_dome.rmdl"
const string WRAITH_DOME_COUNT_PLAYER_COUNT_NETVAR = "domeCountPlayerCount"
const string WRAITH_IS_ENEMY_IN_DOME_NETVAR = "isEnemyInDome"
const float WARNING_TIMER = 2.0
global const string PHASE_DOME_SCRIPTNAME = "phase_dome_blocker"

const float PHASE_TUNNEL_WEAPON_DRAW_DELAY = 0.75
global const float PHASE_TUNNEL_TRIGGER_RADIUS = 16.0
global const float PHASE_TUNNEL_TRIGGER_HEIGHT = 32.0
global const float PHASE_TUNNEL_TRIGGER_HEIGHT_CROUCH = 16.0
const float PHASE_TUNNEL_TRIGGER_RADIUS_PROJECTILE = 42.0
const float PHASE_TUNNEL_TRIGGER_RADIUS_PROJECTILE_CROUCH = 24.0


const float PHASE_TUNNEL_PLACEMENT_HEIGHT_STANDING = 45.0
const float PHASE_TUNNEL_PLACEMENT_HEIGHT_CROUCHING = 20


const float PHASE_TUNNEL_LIFETIME = 45.0 
const float PHASE_TUNNEL_MAX_DISTANCE = 6000.0
const float PHASE_TUNNEL_LONG_DISTANCE = 3000.0
const float PHASE_TUNNEL_SPEED_INCREMENT_MAX	= 0.5
const float PHASE_TUNNEL_SPEED_INCREMENT_AMOUNT = 0.065
const float PHASE_TUNNEL_SPEED_INCREMENT_PERCENT = 5
const float PHASE_TUNNEL_VALIDITY_TEST_TIME = 0.25
const float PHASE_TUNNEL_TELEPORT_TRAVEL_TIME_MIN = 0.3
const float PHASE_TUNNEL_TELEPORT_TRAVEL_TIME_LONG = 2.0
const float PHASE_TUNNEL_TELEPORT_TRAVEL_TIME_MAX = 3.5
const float PHASE_TUNNEL_TELEPORT_DBOUNCE = 0.5
const float PHASE_TUNNEL_TELEPORT_DBOUNCE_PROJECTILE = 1.0
const float PHASE_TUNNEL_USE_COOLDOWN_TIME = 0.25

const float PHASE_TUNNEL_MIN_PORTAL_DIST_SQR = 128.0 * 128.0
const float PHASE_TUNNEL_MIN_GEO_REVERSE_DIST = 48.0

const bool PHASE_TUNNEL_DEBUG_DRAW_PROJECTILE_TELEPORT = false
const bool PHASE_TUNNEL_DEBUG_DRAW_CREATE_TUNNEL = false
const bool PHASE_TUNNEL_DEBUG_DRAW_PLAYER_TRAVEL = false

const bool PHASE_TUNNEL_SPEED_INCREMENT_DEBUG = false
global struct PhaseTunnelPathNodeData
{
	vector origin
	vector angles
	vector velocity
	bool   wasInContextAction
	bool   wasCrouched
	bool   validExit
	float  time
}

global struct PhaseTunnelPathEndData
{
	PhaseTunnelPathNodeData nodeData
	vector safeRelativeOrigin
}

global struct PhaseTunnelTravelState
{
	bool                                                      completed
	bool                                                      thirdPersonShoulderModeWasOn
	bool                                                      holsterWeapons = true
	bool 													  useViewAngles = false
	float                                                     holsterRemoveDelay
	float                                                     controlRestoreDelay
	int                                                       shiftStyle
	bool                                                      doEndSeekCheck = true
	int functionref( entity, array<PhaseTunnelPathNodeData>, int, int ) endSeekCheckOverrideFunc
	bool                                                      checkFinalPathNodeWithEndSeekOverride = false
	bool                                                      hasFinalPathNodeOriginOverride = false
	vector                                                    finalPathNodeOriginOverride
	vector                                                    finalPathNodeSafeStartPos
	bool							  ignoreStuckCrouchCheck = false
}

global struct PhaseTunnelPathData
{
	float                            pathDistance = 0
	float                            pathTime = 0
	array< PhaseTunnelPathNodeData > pathNodes

	array< int >					 frameSteps
	float							 phaseTime
}

global struct PhaseTunnelPortalData
{
	vector               startOrigin
	vector               startAngles
	entity               portalFX
	vector               endOrigin
	vector               endAngles
	bool                 crouchPortal
	PhaseTunnelPathData& pathData
}











global struct PhaseTunnelData
{
	int 					   shiftStyle
	entity                     tunnelEnt
	int                        activeUsers = 0
	array< entity >            entUsers
	table< entity, float >     entPhaseTime
	PhaseTunnelPortalData&     startPortal
	PhaseTunnelPortalData&     endPortal
	bool                       expired






}

struct
{
	float tunnelLifetime
	float maxPlacementDist
	float travelTimeMin
	float travelTimeLong
	float travelTimeMax
	float travelSpeed

	float placeTunnelSpeedInc
	float placeTunnelSpeedIncMax
	float placeTunnelSpeedIncPerc
















		var DomeCountRui

		array< void functionref( entity ) > callbacksOnTunnelStartClient
		array< void functionref( entity ) > callbacksOnTunnelEndClient

} file

struct
{
	float phase_dome_radius = 100
	float phase_dome_duration = 30
	float phase_dome_timeout_delay = 0.2
} tuning

void function MpWeaponPhaseTunnel_Init()
{
	RegisterTuningStruct( "tuning", "wraith_phase_dome_" )

	PrecacheParticleSystem( PHASE_TUNNEL_PREPLACE_FX )
	PrecacheParticleSystem( PHASE_TUNNEL_FX )
	PrecacheParticleSystem( PHASE_TUNNEL_CROUCH_FX )
	PrecacheParticleSystem( PHASE_TUNNEL_ABILITY_ACTIVE_FX )
	PrecacheParticleSystem( PHASE_TUNNEL_1P_FX )
	PrecacheParticleSystem( PHASE_TUNNEL_3P_FX )
	PrecacheParticleSystem( PHASE_DOME_FX )
	PrecacheParticleSystem( PHASE_DOME_AR_FX )
	PrecacheModel( PHASE_DOME_MODEL )
	RegisterNetworkedVariable( WRAITH_DOME_COUNT_PLAYER_COUNT_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_INT, 0 )
	RegisterNetworkedVariable( WRAITH_IS_ENEMY_IN_DOME_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_BOOL, false  )
	PrecacheScriptString( "portal_marker" )

	AddCallback_PlayerCanUseZipline( PhaseTunnel_CanUseZipline )

	PrecacheScriptString( PHASETUNNEL_MOVER_SCRIPTNAME )
	PrecacheScriptString( PHASETUNNEL_BLOCKER_SCRIPTNAME )
	PrecacheScriptString( PHASETUNNEL_PRE_BLOCKER_SCRIPTNAME )


















		RegisterSignal( "EndTunnelVisual" )

		AddCreateCallback( "prop_script", PhaseTunnel_OnPropScriptCreated )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.placing_phase_tunnel, PhaseTunnel_OnBeginPlacement )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.placing_phase_tunnel, PhaseTunnel_OnEndPlacement )

		StatusEffect_RegisterEnabledCallback( eStatusEffect.phase_tunnel_visual, TunnelVisualsEnabled )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.phase_tunnel_visual, TunnelVisualsDisabled )

		AddCreateCallback( PLAYER_WAYPOINT_CLASSNAME, PlayerWaypoint_CreateCallback )


	
	
	
	file.tunnelLifetime   = GetCurrentPlaylistVarFloat( "wraith_portal_lifeline", PHASE_TUNNEL_LIFETIME )
	file.maxPlacementDist = GetCurrentPlaylistVarFloat( "wraith_portal_max_distance", PHASE_TUNNEL_MAX_DISTANCE )
	file.travelTimeMin    = GetCurrentPlaylistVarFloat( "wraith_portal_min_travel_time", PHASE_TUNNEL_TELEPORT_TRAVEL_TIME_MIN )
	file.travelTimeLong	  = GetCurrentPlaylistVarFloat( "wraith_portal_long_travel_time", PHASE_TUNNEL_TELEPORT_TRAVEL_TIME_LONG )
	file.travelTimeMax    = GetCurrentPlaylistVarFloat( "wraith_portal_max_travel_time", PHASE_TUNNEL_TELEPORT_TRAVEL_TIME_MAX )
	file.travelSpeed      = GetCurrentPlaylistVarFloat( "wraith_portal_max_travel_speed", 1024.0 )

	file.placeTunnelSpeedInc		= GetCurrentPlaylistVarFloat( "wraith_portal_place_tunnel_speed_inc", PHASE_TUNNEL_SPEED_INCREMENT_AMOUNT )
	file.placeTunnelSpeedIncMax		= GetCurrentPlaylistVarFloat( "wraith_portal_place_tunnel_speed_inc_max", PHASE_TUNNEL_SPEED_INCREMENT_MAX )
	file.placeTunnelSpeedIncPerc	= GetCurrentPlaylistVarFloat( "wraith_portal_place_tunnel_speed_inc_perc", PHASE_TUNNEL_SPEED_INCREMENT_PERCENT )


		
		

		StatusEffect_RegisterEnabledCallback( eStatusEffect.in_wraith_phase_dome, CreateDomeCountRui )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.in_wraith_phase_dome, DestroyDomeCountRui )

		StatusEffect_RegisterEnabledCallback( eStatusEffect.wraith_channeling_phase_dome, CreateDomeForWraithCountRui )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.wraith_channeling_phase_dome, DestroyDomeForWraithCountRui )

		RegisterSignal( "EndPhaseDomeUI" )








	PrecacheScriptString( PHASE_DOME_SCRIPTNAME )
}














































void function AddCallback_OnPhaseTunnelStartClient( void functionref( entity ) callback )
{
	Assert( !HasCallback_OnPhaseTunnelStartClient( callback ), "Callback already registered for tunnel start on client" )
	file.callbacksOnTunnelStartClient.append( callback )
}

void function AddCallback_OnPhaseTunnelEndClient( void functionref( entity ) callback )
{
	Assert( !HasCallback_OnPhaseTunnelEndClient( callback ), "Callback already registered for tunnel end on client" )
	file.callbacksOnTunnelEndClient.append( callback )
}

void function RemoveCallback_OnPhaseTunnelStartClient( void functionref( entity ) callback )
{
	Assert( HasCallback_OnPhaseTunnelStartClient( callback ), "Callback not registered for tunnel start on client" )
	file.callbacksOnTunnelStartClient.removebyvalue( callback )
}

void function RemoveCallback_OnPhaseTunnelEndClient( void functionref( entity ) callback )
{
	Assert( HasCallback_OnPhaseTunnelEndClient( callback ), "Callback not registered for tunnel end on client" )
	file.callbacksOnTunnelEndClient.removebyvalue( callback )
}

bool function HasCallback_OnPhaseTunnelStartClient( void functionref( entity ) callback )
{
	return file.callbacksOnTunnelStartClient.find( callback ) != -1
}

bool function HasCallback_OnPhaseTunnelEndClient( void functionref( entity ) callback )
{
	return file.callbacksOnTunnelEndClient.find( callback ) != -1
}









void function OnWeaponActivate_weapon_phase_tunnel( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	float raise_time = weapon.GetWeaponSettingFloat( eWeaponVar.raise_time )















		if ( !InPrediction() ) 
			return

		EmitSoundOnEntity( ownerPlayer, SOUND_ACTIVATE_1P )
		


	StatusEffect_AddTimed( ownerPlayer, eStatusEffect.move_slow, 0.8, raise_time, raise_time )
}


void function OnWeaponDeactivate_weapon_phase_tunnel( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

		if ( !InPrediction() ) 
			return

		





}


bool function OnWeaponAttemptOffhandSwitch_weapon_phase_tunnel( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	if ( !IsValid(ownerPlayer) )
		return false

	
	
	
	
	if( ownerPlayer.IsPhaseShifted() )
		return false

	return true
}


bool function OnWeaponChargeBegin_weapon_phase_tunnel( entity weapon )
{
	entity player   = weapon.GetWeaponOwner()
	float shiftTime = PHASE_TUNNEL_PLACEMENT_DURATION

	

	if ( IsAlive( player ) )
	{
		if ( player.IsPlayer() )
		{
			PlayerUsedOffhand( player, weapon, false )
			int attachIndex = player.LookupAttachment( "R_FOREARM" )

			Assert( attachIndex > 0 )
			if ( attachIndex == 0 )
			{
				return false
			}
























				AddPlayerHint( PHASE_TUNNEL_PLACEMENT_DURATION, 0, $"", "#WPN_PHASE_TUNNEL_PLAYER_DEPLOY_STOP_HINT" )
				HidePlayerHint( "#WPN_PHASE_TUNNEL_PLAYER_DEPLOY_START_HINT" )

		}
		
	}
	return true
}


void function OnWeaponChargeEnd_weapon_phase_tunnel( entity weapon )
{
	entity player = weapon.GetWeaponOwner()

	


		HidePlayerHint( "#WPN_PHASE_TUNNEL_PLAYER_DEPLOY_STOP_HINT" )















}


bool function PhaseTunnel_CanUseZipline( entity player, entity zipline, vector ziplineClosestPoint )
{
	if ( StatusEffect_HasSeverity( player, eStatusEffect.placing_phase_tunnel ) )
		return false

	return true
}

















var function OnWeaponPrimaryAttack_ability_phase_tunnel( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	
	entity player = weapon.GetWeaponOwner()

	float shiftTime = PHASE_TUNNEL_PLACEMENT_DURATION

	if ( IsAlive( player ) )
	{



	}

	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}




















































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































entity function GetDoorForHitEnt( entity hitEnt )
{
	if ( IsDoor( hitEnt ) )
		return hitEnt

	entity parentEnt = hitEnt.GetParent()
	if ( IsValid( parentEnt ) && IsDoor( parentEnt ) )
		return parentEnt

	return null
}

bool function IsValidWorldExitPos( TraceResults results )
{
	if ( !IsValid( results.hitEnt ) )
		return true

	if ( results.hitEnt.GetNetworkedClassName() == "prop_death_box" )
		return true

	if ( results.hitEnt.IsPlayerVehicle() )
		return true

	entity hitDoor = GetDoorForHitEnt( results.hitEnt )
	if ( IsValid( hitDoor ) )
		return true

	if ( results.hitEnt.GetScriptName() == BASE_WALL_SCRIPT_NAME )
		return true

	if ( results.hitEnt.GetScriptName() == MOUNTED_TURRET_PLACEABLE_SCRIPT_NAME )
		return true

	if ( results.hitEnt.GetScriptName() == GONDOLA_SCRIPTNAME )
		return true

	return false
}

bool function PhaseTunnel_IsPortalExitPointValid( entity player, vector testOrg, entity ignoreEnt = null, bool onlyCheckWorld = false, bool isCrouched = false, bool DEBUG_DRAW = false )
{
	int solidMask            = onlyCheckWorld ? TRACE_MASK_PLAYERSOLID_BRUSHONLY : TRACE_MASK_PLAYERSOLID
	vector mins
	vector maxs
	int collisionGroup       = TRACE_COLLISION_GROUP_PLAYER
	array<entity> ignoreEnts = [ player ]

	if ( IsValid( ignoreEnt ) )
		ignoreEnts.append( ignoreEnt )

		entity vehicle = HoverVehicle_GetVehicleOccupiedByPlayer( player )
		if ( IsValid( vehicle ) )
			ignoreEnts.append( vehicle )


	TraceResults result

	mins = player.GetPlayerStandingMins()
	maxs = player.GetPlayerStandingMaxs()

	if ( isCrouched )
		maxs = < maxs.x, maxs.y, PHASE_TUNNEL_CROUCH_HEIGHT >

	result = TraceHull( testOrg, testOrg + <0, 0, 1>, mins, maxs, ignoreEnts, solidMask, collisionGroup )
	

	if ( result.startSolid || result.fraction < 1 || result.surfaceNormal != <0, 0, 0> )
	{
		if ( DEBUG_DRAW )
		{
			if ( result.startSolid )
				DebugDrawBox( testOrg, mins, maxs, COLOR_RED, 1, 0.1 )

			DebugDrawBox( result.endPos, mins, maxs, COLOR_RED, 1, 0.1 )
		}

		if ( !onlyCheckWorld )
			return false

		if ( !IsValidWorldExitPos( result ) )
			return false
	}

	if ( DEBUG_DRAW )
		DebugDrawBox( result.endPos, mins, maxs, COLOR_GREEN, 1, 0.1 )

	return true
}



















































void function PlayerWaypoint_CreateCallback( entity wp )
{
	int pingType = Waypoint_GetPingTypeForWaypoint( wp )

	int wpType = wp.GetWaypointType()

	if ( WaypointOwnerIsMuted( wp ) )
		return

	if ( ( pingType == ePingType.ABILITY_WORMHOLE || pingType == ePingType.ABILITY_PHASE_DOME ) && wpType == eWaypoint.PING_LOCATION)
	{
		thread TrackIsVisible( wp )
	}
}










void function TrackIsVisible( entity wp )
{
	entity viewPlayer = GetLocalViewPlayer()

	if ( !IsValid( viewPlayer ) )
		return

	viewPlayer.EndSignal( "OnDeath" )

	while( IsValid( wp ) )
	{
		if ( wp.wp.ruiHud != null )
		{
			RuiSetBool( wp.wp.ruiHud, "hideIcon", PlayerCanSeePos( viewPlayer, wp.GetOrigin(), true, 25.0 ) )
		}

		WaitFrame()
	}
}

void function PhaseTunnel_OnPropScriptCreated( entity ent )
{
	switch ( ent.GetScriptName() )
	{
		case "portal_marker":
			
			break
	}
}

void function PhaseTunnel_CreateHUDMarker( entity portalMarker )
{
	

	entity localClientPlayer = GetLocalClientPlayer()

	portalMarker.EndSignal( "OnDestroy" )

	if ( !PhaseTunnel_ShouldShowIcon( localClientPlayer, portalMarker ) )
		return

	vector pos   = portalMarker.GetOrigin()
	var topology = CreateRUITopology_Worldspace( portalMarker.GetOrigin(), portalMarker.GetAngles(), 24, 24 )
	var ruiPlane = RuiCreate( $"ui/phase_tunnel_timer.rpak", topology, RUI_DRAW_WORLD, 0 )
	RuiSetGameTime( ruiPlane, "startTime", Time() )
	RuiSetFloat( ruiPlane, "lifeTime", file.tunnelLifetime )

	OnThreadEnd(
		function() : ( ruiPlane, topology )
		{
			RuiDestroy( ruiPlane )
			RuiTopology_Destroy( topology )
		}
	)

	WaitForever()
}

bool function PhaseTunnel_ShouldShowIcon( entity localPlayer, entity portalMarker )
{
	if ( !GamePlayingOrSuddenDeath() )
		return false

	
	

	
	

	return true
}

void function PhaseTunnel_OnBeginPlacement( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	foreach ( callback in file.callbacksOnTunnelStartClient )
	{
		callback( player )
	}
}

void function PhaseTunnel_OnEndPlacement( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	HidePlayerHint( "#WPN_PHASE_TUNNEL_PLAYER_DEPLOY_STOP_HINT" )

	foreach ( callback in file.callbacksOnTunnelEndClient )
	{
		callback( player )
	}
}

void function TunnelVisualsEnabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( ent != GetLocalViewPlayer() )
		return

	entity player = ent

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	int fxHandle = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( PHASE_TUNNEL_1P_FX ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	thread TunnelScreenFXThink( player, fxHandle, cockpit )
}

void function TunnelVisualsDisabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( ent != GetLocalViewPlayer() )
		return

	ent.Signal( "EndTunnelVisual" )
}

void function TunnelScreenFXThink( entity player, int fxHandle, entity cockpit )
{
	player.EndSignal( "EndTunnelVisual" )
	player.EndSignal( "OnDeath" )
	cockpit.EndSignal( "OnDestroy" )

	OnThreadEnd(
		function() : ( fxHandle )
		{
			if ( !EffectDoesExist( fxHandle ) )
				return

			EffectStop( fxHandle, false, true )
		}
	)

	for ( ; ; )
	{
		float velocityX = Length( player.GetVelocity() )

		if ( !EffectDoesExist( fxHandle ) )
			break

		velocityX = GraphCapped( velocityX, 0.0, 360, 5, 200 )
		EffectSetControlPointVector( fxHandle, 1, <velocityX, 999, 0> )
		WaitFrame()
	}
}



























































void function CreateDomeCountRui( entity player, int statusEffect, bool actuallyChanged )
{
	if ( file.DomeCountRui != null )
		return

	entity viewPlayer = GetLocalViewPlayer()
	if ( player != viewPlayer )
		return

	file.DomeCountRui = CreateCockpitPostFXRui( $"ui/dome_guest_count.rpak", FULLMAP_Z_BASE )
	RuiSetResolutionToScreenSize( file.DomeCountRui )

	thread TrackDomeCountState( viewPlayer )
}

void function DestroyDomeCountRui( entity player, int statusEffect, bool actuallyChanged )
{
	entity viewPlayer = GetLocalViewPlayer()
	if ( player != viewPlayer )
		return

	if( IsValid( viewPlayer ) )
	{
		viewPlayer.Signal( "EndPhaseDomeUI" )
	}

	if ( file.DomeCountRui != null )
	{
		RuiDestroyIfAlive( file.DomeCountRui )
		file.DomeCountRui = null
	}
}

void function TrackDomeCountState( entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy", "EndPhaseDomeUI" )

	while( true )
	{
		if( file.DomeCountRui != null )
		{
			int playerCount = player.GetPlayerNetInt( WRAITH_DOME_COUNT_PLAYER_COUNT_NETVAR )
			float timeRemaingFrac = StatusEffect_GetTimeRemaining( player, eStatusEffect.in_wraith_phase_dome ) / tuning.phase_dome_duration

			if ( StatusEffect_HasSeverity( player, eStatusEffect.in_wraith_phase_dome ) )
			{
				RuiSetBool( file.DomeCountRui, "isVisible", true )
				RuiSetInt( file.DomeCountRui, "playerCount", playerCount )
				RuiSetFloat( file.DomeCountRui, "progressFrac", timeRemaingFrac )

				bool isEnemey = player.GetPlayerNetBool( WRAITH_IS_ENEMY_IN_DOME_NETVAR )
				if( isEnemey )
				{
					RuiSetBool( file.DomeCountRui, "isEnemy", isEnemey )
				}
			}
			else
			{
				RuiSetBool( file.DomeCountRui, "isVisible", false )
			}
		}

		WaitFrame()
	}
}

void function CreateDomeForWraithCountRui( entity player, int statusEffect, bool actuallyChanged )
{
	if ( file.DomeCountRui != null )
		return

	entity viewPlayer = GetLocalViewPlayer()
	if ( player != viewPlayer )
		return

	file.DomeCountRui = CreateCockpitPostFXRui( $"ui/dome_count.rpak", FULLMAP_Z_BASE )
	RuiSetResolutionToScreenSize( file.DomeCountRui )

	thread TrackDomeForWraithCountState( viewPlayer )
}

void function DestroyDomeForWraithCountRui( entity player, int statusEffect, bool actuallyChanged )
{
	entity viewPlayer = GetLocalViewPlayer()
	if ( player != viewPlayer )
		return

	if( IsValid( viewPlayer ) )
	{
		viewPlayer.Signal( "EndPhaseDomeUI" )
	}

	if ( file.DomeCountRui != null )
	{
		RuiDestroyIfAlive( file.DomeCountRui )
		file.DomeCountRui = null
	}
}

void function TrackDomeForWraithCountState( entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy", "EndPhaseDomeUI" )

	while( true )
	{
		if( file.DomeCountRui != null )
		{
			int playerCount = player.GetPlayerNetInt( WRAITH_DOME_COUNT_PLAYER_COUNT_NETVAR )
			float timeRemaingFrac = StatusEffect_GetTimeRemaining( player, eStatusEffect.wraith_channeling_phase_dome ) / tuning.phase_dome_duration

			if ( StatusEffect_HasSeverity( player, eStatusEffect.wraith_channeling_phase_dome ) )
			{
				RuiSetBool( file.DomeCountRui, "isVisible", true )
				RuiSetInt( file.DomeCountRui, "playerCount", playerCount )
				RuiSetFloat( file.DomeCountRui, "progressFrac", timeRemaingFrac )
			}
			else
			{
				RuiSetBool( file.DomeCountRui, "isVisible", false )
			}
		}

		WaitFrame()
	}
}

