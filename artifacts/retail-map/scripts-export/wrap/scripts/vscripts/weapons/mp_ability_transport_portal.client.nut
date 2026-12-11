global function OnWeaponActivate_ability_transport_portal
global function OnWeaponDeactivate_ability_transport_portal
global function OnWeaponTossPrep_ability_transport_portal
global function OnWeaponTossReleaseAnimEvent_ability_transport_portal
global function MpAbilityTransportPortal_Init

global function TransportPortal_IsPlayerCurrentlyChanneling
global function TransportPortal_GetReceiverPlayerIsLookingAt

global function TransportPortalGetSummonAllyChannelTime











global function ServerToClient_TransportPortal_UltDurationChanged
global function IsPlayersBeingWarnedAboutNexus
global function TransportPortal_SetChannelUseTime
global function TransportPortal_SetChannelCompletedTime


const float TRANSPORT_PORTAL_ROTATE_SPEED_SLOW = 360.0 * 0.1
const float TRANSPORT_PORTAL_ROTATE_SPEED_FAST = 360.0 * 1.75
const float TRANSPORT_PORTAL_ROTATE_SPEED_ENDING = 360.0 * 0.75
const int TRANSPORT_PORTAL_TRIGGER_RADIUS = 20

const vector CHASE_PORTAL_OFFSET = <0,0,50>
const vector TRANSPORT_PORTAL_MOVED_EXIT_OFFSET = <0,0,9>
const vector TRANSPORT_PORTAL_RECEIVER_INTERSECTION_MINS = <-10,-10,0>
const vector TRANSPORT_PORTAL_RECEIVER_INTERSECTION_MAXS = <10,10,65>

global const float TRANSPORT_PORTAL_TRANSLOCATOR_PORTAL_OFFSET = 90.0

const vector ALTER_PURPLE_COLOR = <147,112,219>







const string TRANSPORT_PORTAL_HINT_THREAD = "alter_ult_hint_thread"
const string TRANSPORT_PORTAL_SPECTATOR_CHANGED = "alter_ult_spectator_changed"
const string TRANSPORT_PORTAL_PREVIEW_END = "alter_ult_preview_end"
const string TRANSPORT_PORTAL_LONG_HOLD_END = "alter_ult_long_hold_end"
const string TRANSPORT_PORTAL_RUI_DESTROYED = "alter_ult_rui_destroyed"



global const string TRANSPORT_PORTAL_ROOT_SCRIPTNAME = "alter_ult_root"
global const string TRANSPORT_PORTAL_RECEIVER_SCRIPTNAME = "alter_ult_receiver"
const string TRANSPORT_PORTAL_TRANSLOCATOR_SCRIPTNAME = "alter_ult_translocator"
global const string TRANSPORT_PORTAL_TRANSLOCATOR_TRACE_BLOCKER_SCRIPTNAME = "alter_ult_translocator_trace_blocker"
const string TRANSPORT_PORTAL_WARNING_TRIGGER_SCRIPTNAME = "alter_ult_warning_trigger"
global const string TRANSPORT_PORTAL_ALLY_PORTAL_SCRIPTNAME = "alter_ult_ally_portal"
global const string TRANSPORT_PORTAL_ALLY_PORTAL_TRACE_BLOCKER_SCRIPTNAME = "alter_ult_ally_trace_blocker"
global const string TRANSPORT_PORTAL_WEAPON_NAME = "mp_ability_transport_portal"


const string TRANSPORT_PORTAL_SERVER_TO_CLIENT_ULT_DURATION_CHANGED = "ServerToClient_TransportPortal_UltDurationChanged"

const string TRANSPORT_PORTAL_CLIENT_TO_SERVER_TRY_CHANNEL = "ClientToServer_TransportPortal_TryChannel"


const string TRANSPORT_PORTAL_EXPIRE_TIME_NETVAR = "TransportPortal_ExpireTime"

global const string TRANSPORT_PORTAL_ENTITY_CHANNELING_NETVAR = "alterDeathboxOrNexus"
global const string TRANSPORT_PORTAL_SUMMON_END_TIME_NETVAR = "TransportPortal_SummonTime"




const asset PORTAL_RECIEVER_MODEL = $"mdl/props/alter_teleporter/alter_teleporter.rmdl"
const asset PORTAL_TRANSLOCATOR_MODEL = $"mdl/props/alter_teleporter/alter_teleporter_portal.rmdl"


const asset TRANSPORT_PORTAL_AR_EDGE_FX = $"P_alter_ulti_ar_edge"
const asset TRANSPORT_PORTAL_ENTER_EXIT_FX = $"P_alter_ulti_portal_announce"
const asset TRANSPORT_PORTAL_ONEWAY_START = $"P_alter_ulti_portal_in"
const asset TRANSPORT_PORTAL_WARNING_FRIENDLY = $"P_alter_ulti_portal_warning_friendly"
const asset TRANSPORT_PORTAL_WARNING_ENEMY = $"P_alter_ulti_portal_warning_enemy"
const asset TRANSPORT_PORTAL_RECIEVER_IDLE = $"P_alter_ulti_prop_idle"
const asset TRANSPORT_PORTAL_RECIEVER_ACTIVE = $"P_alter_ulti_prop_activate"
const asset TRANSPORT_PORTAL_TRANSLOCATOR_IDLE = $"P_alter_ulti_prop_idle_top"
const asset TRANSPORT_PORTAL_TRANSLOCATOR_ACTIVE = $"P_alter_ulti_prop_activate_top"
const asset TRANSPORT_PORTAL_CHASE_INACTIVE = $"P_alter_ulti_portal_inactive"
const asset TRANSPORT_PORTAL_CHASE_PRE_ACTIVE = $"P_alter_ulti_portal_inactive_refrac"
const asset TRANSPORT_PORTAL_CHASE_ACTIVE = $"P_alter_ulti_portal_init"
const asset TRANSPORT_PORTAL_DESTROYED = $"P_alter_ulti_portal_prop_exp"


const string TRANSPORT_PORTAL_PLACED_SOUND = "Alter_Ult_Base_Activate_3p"
const string TRANSPORT_PORTAL_END_SOUND = "Alter_Ult_Base_Bottom_Dissolve_3p"
const string TRANSPORT_PORTAL_CLOSE_SOUND = "Alter_Ult_Base_Expire_3p"
const string TRANSPORT_PORTAL_CHASE_PORTAL_WARMUP_SOUND = "Alter_Ult_ChasePortal_Channeling_3p"
const string TRANSPORT_PORTAL_CHASE_PORTAL_ACTIVE_SOUND = "Alter_Ult_ChasePortal_Active_3p"
const string TRANSPORT_PORTAL_CHASE_PORTAL_ENDING_SOUND = "Alter_Ult_ChasePortal_Ending_3p"
const string TRANSPORT_PORTAL_AMBIENT_IDLE_HUM_SOUND = "Alter_Ult_Base_Idle_Inactive_3p"
const string TRANSPORT_PORTAL_AMBIENT_ACTIVE_HUM_SOUND = "Alter_Ult_Base_Idle_Active_3p"
const string TRANSPORT_PORTAL_DESTROYED_SOUND = "Alter_Ult_Base_Destroyed_3p"
const string TRANSPORT_PORTAL_ARRIVAL_WARNING_SOUND_FRIENDLY_3P = "Alter_Ult_Base_Alert_ArrivalWarning_Friendly_3p"
const string TRANSPORT_PORTAL_ARRIVAL_WARNING_SOUND_ENEMY_3P = "Alter_Ult_Base_Alert_ArrivalWarning_Enemy_3p"


global const asset TRANSPORT_PORTAL_IN_WORLD_HUD_OBJECT = $"ui/in_world_alter_recall_icon.rpak"
const asset TRANSPORT_PORTAL_RECEIVER_IMAGE = $"rui/hud/ultimate_icons/ultimate_alter"
const asset TRANSPORT_PORTAL_PORTAL_ICON = $"rui/hud/ping/icon_ping_phase_tunnel"

const bool TRANSPORT_PORTAL_DATAPAD_DEBUG = false
#if DEV
global const bool TRANSPORT_PORTAL_NAVMESH_PATH_DEBUG = false
#endif














struct AllyPortalData
{





}

global enum eTransportPortalDestructionReason
{
	NONE,
	ENEMY,
	WORLDSPAWN,
	TIMEOUT,
	CANCELLED,

	_COUNT
}

enum eKnockedAlliesStatus
{
	None,
	OutOfRange,
	Unavailable,
	KnockedAlliesClose,
	Unknown
}

struct{






























	float tossTimeout = 10
	float receiverLifespan = 120




	bool receiverLastsForeverByDefault = true

	bool canRemoteUseWhenKnocked = false
	bool showKnockedDenyString = true
	bool canUseWithCharacterActionWhenKnocked = false

	float incomingWarningRadius = 15.0 * METERS_TO_INCHES

	float maxUseDistance = 250 * METERS_TO_INCHES





	float portalWarmupTime = 1.0

	float useTime = 0.3

	bool useIsCooldownBased = true
	float cooldownTime = 60.0

	bool summonAlliesWhenClose = true
	bool canMoveWhileSummoningAllies = false
	float summonAlliesUseTime = 4.0
}tuning

struct
{
	table<entity, AllyPortalData > allyPortalToDataMap







	table< int, array<entity> > teamToReceiversMap

	table< entity, array<entity> > playerToTeammatesBeingSummoned


	float useStartTime = -1
	entity entityBeingUsed = null
	array< entity > allReceivers
	array< entity > warningTriggers
	table< entity, var > receiverToRuiMap
	entity currentChannelReceiver
	entity ultPendingRuiDurationUpdate = null

	bool currentlySummoning = false

	float channelStartTime = -1
	float channelTime = 0
	float channelTimeElapsed = 0

	float channelCompletedTime = 0

}file

void function MpAbilityTransportPortal_Init()
{
	SetupTuning()

	PrecacheScriptString( TRANSPORT_PORTAL_ROOT_SCRIPTNAME )
	PrecacheScriptString( TRANSPORT_PORTAL_RECEIVER_SCRIPTNAME )
	PrecacheScriptString( TRANSPORT_PORTAL_TRANSLOCATOR_SCRIPTNAME )
	PrecacheScriptString( TRANSPORT_PORTAL_TRANSLOCATOR_TRACE_BLOCKER_SCRIPTNAME )
	PrecacheScriptString( TRANSPORT_PORTAL_WARNING_TRIGGER_SCRIPTNAME )
	PrecacheScriptString( TRANSPORT_PORTAL_ALLY_PORTAL_SCRIPTNAME )
	PrecacheScriptString( TRANSPORT_PORTAL_ALLY_PORTAL_TRACE_BLOCKER_SCRIPTNAME )

	PrecacheModel( PORTAL_RECIEVER_MODEL )
	PrecacheModel( PORTAL_TRANSLOCATOR_MODEL )

	PrecacheParticleSystem( TRANSPORT_PORTAL_AR_EDGE_FX )
	PrecacheParticleSystem( TRANSPORT_PORTAL_ENTER_EXIT_FX )
	PrecacheParticleSystem( TRANSPORT_PORTAL_ONEWAY_START )
	PrecacheParticleSystem( TRANSPORT_PORTAL_WARNING_FRIENDLY )
	PrecacheParticleSystem( TRANSPORT_PORTAL_WARNING_ENEMY )
	PrecacheParticleSystem( TRANSPORT_PORTAL_RECIEVER_IDLE )
	PrecacheParticleSystem( TRANSPORT_PORTAL_RECIEVER_ACTIVE )
	PrecacheParticleSystem( TRANSPORT_PORTAL_TRANSLOCATOR_IDLE )
	PrecacheParticleSystem( TRANSPORT_PORTAL_TRANSLOCATOR_ACTIVE )
	PrecacheParticleSystem( TRANSPORT_PORTAL_CHASE_INACTIVE )
	PrecacheParticleSystem( TRANSPORT_PORTAL_CHASE_PRE_ACTIVE )
	PrecacheParticleSystem( TRANSPORT_PORTAL_CHASE_ACTIVE )
	PrecacheParticleSystem( TRANSPORT_PORTAL_DESTROYED )






	RegisterSignal( TRANSPORT_PORTAL_HINT_THREAD )
	RegisterSignal( TRANSPORT_PORTAL_SPECTATOR_CHANGED )
	RegisterSignal( TRANSPORT_PORTAL_PREVIEW_END )
	RegisterSignal( TRANSPORT_PORTAL_LONG_HOLD_END )
	RegisterSignal( TRANSPORT_PORTAL_RUI_DESTROYED )


	if ( tuning.canUseWithCharacterActionWhenKnocked )
	{
		Remote_RegisterServerFunction( TRANSPORT_PORTAL_CLIENT_TO_SERVER_TRY_CHANNEL )
	}


	AddGetExtendedRangeUseEntityCallback( GetExtendedRangeUseEntityCallbackForPlayer )

	
	if ( !tuning.receiverLastsForeverByDefault )
	{
		RegisterNetworkedVariable( TRANSPORT_PORTAL_EXPIRE_TIME_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_TIME, 0.0 )
		Remote_RegisterClientFunction( TRANSPORT_PORTAL_SERVER_TO_CLIENT_ULT_DURATION_CHANGED, "entity" )
	}
	if ( tuning.summonAlliesWhenClose )
	{
		RegisterNetworkedVariable( TRANSPORT_PORTAL_SUMMON_END_TIME_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_TIME, 0.0 )
	}






















	AddCreateCallback( "prop_script", OnPropScriptCreated )
	AddCreateCallback( "trigger_cylinder_networked", OnPropScriptCreated )

	RegisterConCommandTriggeredCallback( "+scriptCommand5", TransportPortal_OnCharacterButtonPressed )

	AddCallback_OnBleedoutStarted( OnBleedoutStarted )
	AddCallback_OnYouRespawned( OnYouRespawned )
	AddOnSpectatorTargetChangedCallback( OnSpectatorTargetChanged )

	RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.TRANSPORT_PORTAL_TRANSLOCATOR,
		MINIMAP_OBJECT_RUI, SetupMapRuiTranslocator, FULLMAP_OBJECT_RUI, SetupMapRuiTranslocator )

	RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.TRANSPORT_PORTAL_RECEIVER,
		MINIMAP_OBJ_AREA_RUI, void function( entity ent, var rui ) {
			SetupMapRuiReceiver( ent, rui, false )
		},
		FULLMAP_OBJECTIVE_AREA_RUI, void function( entity ent, var rui ) {
			SetupMapRuiReceiver( ent, rui, true )
		}
	)

	RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.TRANSPORT_PORTAL_RECEIVER_PREVIEW,
		MINIMAP_OBJ_AREA_RUI, void function( entity ent, var rui ) {
			SetupMapRuiReceiverPreview( ent, rui, false )
		},
		FULLMAP_OBJECTIVE_AREA_RUI, void function( entity ent, var rui ) {
			SetupMapRuiReceiverPreview( ent, rui, true )
		}
	)

	RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.TRANSPORT_PORTAL_CHASE_PORTAL,
		MINIMAP_OBJECT_RUI, SetupMapRuiChasePortal, FULLMAP_OBJECT_RUI, SetupMapRuiChasePortal )


}

void function SetupTuning()
{
	RegisterTuningStruct( "tuning", "alter_ult_" )

	Assert ( (tuning.useIsCooldownBased && !tuning.receiverLastsForeverByDefault) == false, "Alter Ult - Settings useIsCooldownBased = true and receiverLastsForeverByDefault = false are incompatable" )
}







































entity function GetTransportPortalWeaponFromOwner( entity owner )
{
	entity ultWeapon = owner.GetOffhandWeapon( eOffhandInv.ULTIMATE )
	if ( IsValid( ultWeapon ) && ultWeapon.GetWeaponBaseClassName() == TRANSPORT_PORTAL_WEAPON_NAME )
	{
		return ultWeapon
	}
	return null
}

float function TransportPortalGetSummonAllyChannelTime()
{
	return tuning.summonAlliesUseTime
}

void function OnWeaponActivate_ability_transport_portal( entity weapon )
{


	entity owner = weapon.GetWeaponOwner()
	if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
	{
		TwoStepUltData data
		data.cancelType = eTwoStepCancelType.SCROLL
		TwoStepUlt_CreateRui( data )
	}


}


void function OnWeaponDeactivate_ability_transport_portal( entity weapon )
{

	weapon.Signal( TRANSPORT_PORTAL_PREVIEW_END )

	entity owner = weapon.GetWeaponOwner()
	if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
	{
		thread TwoStepUlt_DestroyRui()
	}


}

void function OnWeaponTossPrep_ability_transport_portal( entity weapon, WeaponTossPrepParams prepParams )
{

	thread PreviewMinimapLocation_Thread( weapon )

}


void function PreviewMinimapLocation_Thread( entity weapon )
{
	EndSignal( weapon, TRANSPORT_PORTAL_PREVIEW_END, "OnDestroy" )

	wait 0.2

	entity proxy = CreateClientSidePropDynamic( <0, 0, 0>, <0, 90, 0>, $"mdl/dev/empty_model.rmdl" )
	EndSignal( proxy, "OnDestroy" )

	proxy.e.clientEntMinimapClassName = "prop_script"
	proxy.e.clientEntMinimapCustomState = eMinimapObject_prop_script.TRANSPORT_PORTAL_RECEIVER_PREVIEW
	proxy.e.clientEntMinimapFlags = MINIMAP_FLAG_VISIBILITY_SHOW



	proxy.e.clientEntMinimapScale = tuning.maxUseDistance / 16384.0

	proxy.e.clientEntMinimapZOrder = MINIMAP_Z_OBJECT
	thread MinimapObjectThread( proxy )

	int fxId = GetParticleSystemIndex( TRANSPORT_PORTAL_AR_EDGE_FX )
	int pulseVFX  = StartParticleEffectOnEntity( proxy, fxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )



	EffectSetControlPointVector( pulseVFX, 1, <tuning.maxUseDistance, 0, 0> )


	var overlayRui

	if ( !TwoStepUltUI_IsEnabled() )
	{
		overlayRui = CreateCockpitPostFXRui( $"ui/ult_deployment.rpak", HUD_Z_BASE )
		RuiSetVisible( overlayRui, true )
	}





	OnThreadEnd(
		function() : ( proxy, overlayRui )
		{
			if ( IsValid( proxy ) )
				proxy.Destroy()


			if ( !TwoStepUltUI_IsEnabled() )
			{
				RuiDestroyIfAlive( overlayRui )
			}



		}
	)

	while( true )
	{
		vector dropPosition = weapon.GetMostRecentGrenadeImpactPos()
		proxy.SetOrigin( dropPosition )
		WaitFrame()
	}
}


var function OnWeaponTossReleaseAnimEvent_ability_transport_portal( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()


		weapon.Signal( TRANSPORT_PORTAL_PREVIEW_END )


	weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )

	entity deployable = ThrowDeployable( weapon, attackParams, 1.0, OnTransportPortalPlanted, null, <0, 0, 200>, tuning.tossTimeout )
	if ( deployable )
	{
		PlayerUsedOffhand( player, weapon, true, deployable )













	}

	return weapon.GetAmmoPerShot()
}


void function OnPropScriptCreated( entity ent )
{
	entity player = GetLocalViewPlayer()
	if ( ent.GetScriptName() == TRANSPORT_PORTAL_RECEIVER_SCRIPTNAME )
	{
		file.allReceivers.append( ent )
		if ( ent.GetTeam() == player.GetTeam() )
		{
			thread ManageReceiverLifetime_Thread( ent )
			SetCallback_CanUseEntityCallback( ent, Receiver_CanUseCallback )
			SetCallback_ShouldUseBlockReloadCallback( ent, SimpleShouldNotBlockReloadCallback )
			AddEntityCallback_GetUseEntOverrideText( ent, Receiver_TextOverride )

			AddCallback_OnUseEntity_ClientServer( ent, OnUse_Receiver )

			entity rootEnt = ent.GetOwner()
			if ( IsValid( rootEnt ) )
			{
				thread ManageLookAtRui_Thread( ent, player )

				bool canUseUlt = false
				if ( tuning.useIsCooldownBased )
				{
					if ( GetCooldownForPlayerFromRootEnt( player, rootEnt ) < Time() )
					{
						canUseUlt = true
					}
				}
				else
				{
					if ( !rootEnt.GetUseStateByIndex( player.GetPlayerIndex() ) )
					{
						canUseUlt = true
					}
				}

				if ( canUseUlt && !(tuning.canUseWithCharacterActionWhenKnocked && Bleedout_IsBleedingOut( player ) ) )
				{
					thread TransportPortalCreatedHint_Thread( ent, player, 3 )
				}
			}
		}
	}
	else if ( ent.GetScriptName() == TRANSPORT_PORTAL_ALLY_PORTAL_SCRIPTNAME )
	{
		thread ChasePortalLifetime_Client_Thread( ent )
	}
	else if ( ent.GetScriptName() == TRANSPORT_PORTAL_WARNING_TRIGGER_SCRIPTNAME )
	{
		file.warningTriggers.append( ent )
		thread CleanupWarningTriggerOnDestroy_Thread( ent )
	}
}














float function GetRangeForUltRecall( entity player )
{







	return tuning.maxUseDistance
}

entity function GetReceiverForTryChannel( entity player, bool validatePlayerState )
{
	if ( !tuning.canUseWithCharacterActionWhenKnocked )
		return null

	if ( !IsAlive( player ) )
		return null

	if ( validatePlayerState )
	{
		if ( !Bleedout_IsBleedingOut( player ) )
			return null

		if ( player.p.isInExtendedUse )
			return null

		entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if ( IsValid( activeWeapon ) && activeWeapon.GetWeaponClassName() == TRANSPORT_PORTAL_DATAPAD_WEAPON_NAME )
			return null
	}

	int team = player.GetTeam()
	if ( !(team in file.teamToReceiversMap) )
		return null

	array<entity> potentialReceivers
	foreach ( entity receiver in file.teamToReceiversMap[team] )
	{
		if ( !InRangeOfReceiver( player, receiver ) )
			continue

		if ( !Receiver_CanUseStandardChecks( player, receiver ) )
			continue

		potentialReceivers.append( receiver )
	}

	if ( potentialReceivers.len() == 0 )
		return null

	if ( potentialReceivers.len() == 1 )
		return potentialReceivers[0]

	entity bestReceiver = null
	bool bestIsInRing = false
	float bestAllyScore = INT_MIN
	float bestEnemyScore = INT_MIN
	foreach ( entity receiver in potentialReceivers )
	{



		bool inRing = Cl_SURVIVAL_PosInsideRing( receiver.GetOrigin() )


		if ( bestIsInRing && !inRing )
			continue

		array<entity> nearbyPlayers = GetEntitiesFromArrayNearPos( GetPlayerArray_Alive(), receiver.GetOrigin(), 20 * METERS_TO_INCHES )

		float allyScore = 0
		float enemyScore = 0
		foreach ( nearbyPlayer in nearbyPlayers )
		{
			if ( !IsValid( nearbyPlayer ) )
				continue

			if ( nearbyPlayer == player )
				continue

			if ( IsFriendlyTeam( nearbyPlayer.GetTeam(), team ) )
			{
				if ( nearbyPlayer.GetTeam() == team )
				{
					
					entity activeWeapon = nearbyPlayer.GetActiveWeapon( eActiveInventorySlot.mainHand )
					if ( IsValid( activeWeapon ) && activeWeapon.GetWeaponClassName() == TRANSPORT_PORTAL_DATAPAD_WEAPON_NAME )
						continue
				}
				if ( !Bleedout_IsBleedingOut( nearbyPlayer ) )
				{
					allyScore += 2
				}
				else
				{
					allyScore += 0.5
				}
			}
			else
			{
				enemyScore += -1
			}
		}

		foreach( teammate in GetPlayerArrayOfTeam( team ))
		{
			if ( teammate == player )
				continue

			if ( !IsAlive( teammate ) )
				continue

			entity activeWeapon = teammate.GetActiveWeapon( eActiveInventorySlot.mainHand )
			if ( !IsValid( activeWeapon ) || activeWeapon.GetWeaponClassName() != TRANSPORT_PORTAL_DATAPAD_WEAPON_NAME )
				continue

			entity otherReceiver = null



			entity teammateRootEnt = teammate.GetPlayerNetEnt( TRANSPORT_PORTAL_ENTITY_CHANNELING_NETVAR )
			if ( IsValid( teammateRootEnt ) && teammateRootEnt.GetScriptName() == TRANSPORT_PORTAL_ROOT_SCRIPTNAME )
			{
				foreach ( entity rootEntChild in teammateRootEnt.GetChildren())
				{
					if ( IsValid( rootEntChild ) && rootEntChild.GetScriptName() == TRANSPORT_PORTAL_RECEIVER_SCRIPTNAME )
					{
						otherReceiver = rootEntChild
						break
					}
				}
			}


			if ( otherReceiver == receiver )
			{
				allyScore += 2
			}
		}

		bool thisIsTheBestReceiver = false
		if ( !bestIsInRing && inRing )
		{
			thisIsTheBestReceiver = true
		}
		else if ( bestAllyScore < allyScore )
		{
			thisIsTheBestReceiver = true
		}
		else if ( bestEnemyScore < enemyScore )
		{
			thisIsTheBestReceiver = true
		}

		if ( thisIsTheBestReceiver )
		{
			bestReceiver = receiver
			bestIsInRing = inRing
			bestAllyScore = allyScore
			bestEnemyScore = enemyScore
		}

	}

	return bestReceiver
}


void function TransportPortal_OnCharacterButtonPressed( entity player )
{
	if ( tuning.canUseWithCharacterActionWhenKnocked )
	{
		if ( IsValid( GetReceiverForTryChannel( player, true ) ) )
		{
			Remote_ServerCallFunction( TRANSPORT_PORTAL_CLIENT_TO_SERVER_TRY_CHANNEL )
		}
	}
}










































void function OnTransportPortalPlanted( entity projectile, DeployableCollisionParams collisionParams )
{





















































}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CreateTransportPortal___________________________(){}
#endif
































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ReceiverLifetime___________________________(){}
#endif
void function ManageReceiverLifetime_Thread( entity receiver )
{
	Assert ( IsNewThread(), "Must be started as new thread" )

	int team = receiver.GetTeam()

	if ( !(team in file.teamToReceiversMap) )
	{
		file.teamToReceiversMap[team] <- []
	}
	file.teamToReceiversMap[team].append( receiver )










	receiver.EndSignal( "OnDestroy", "OnBeginDissolve" )

	OnThreadEnd(
		function() : ( receiver, team )
		{













			file.teamToReceiversMap[team].fastremovebyvalue( receiver )
			if ( file.teamToReceiversMap[team].len() == 0 )
			{
				delete file.teamToReceiversMap[team]
			}
		}
	)



















































































		WaitForever()

}



























































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ManageCooldown___________________________(){}
#endif

float function GetCooldownForPlayerFromRootEnt( entity player, entity rootEnt )
{
	Assert( tuning.useIsCooldownBased )

	int index = player.GetTeamMemberIndex()

	if ( index < 0 )
	{
		Warning("Player " + player + "doesn't have a valid team member index. this is likely due to changing teams while connecting to a match." )

		return FLT_MAX
	}

	
	const int PROP_MAX_SQUAD_SIZE = 6
	if ( index >= PROP_MAX_SQUAD_SIZE )
	{
		Warning("More than max allowed players on a squad, Alter's ultimate won't work for them")

		return FLT_MAX
	}

	return rootEnt.GetCooldownTimeByIndex( index )
}





















#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ReceiverUse___________________________(){}
#endif

bool function TransportPortal_IsPlayerCurrentlyChanneling( entity player, entity rootEnt = null )
{
	entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( IsValid( activeWeapon ) && activeWeapon.GetWeaponClassName() == TRANSPORT_PORTAL_DATAPAD_WEAPON_NAME )
	{
		if ( rootEnt == null || player.GetPlayerNetEnt( TRANSPORT_PORTAL_ENTITY_CHANNELING_NETVAR ) == rootEnt )
		{
			return true
		}
	}

	return false
}

void function GetExtendedRangeUseEntityCallbackForPlayer( entity player, array<entity> outEnts )
{
	int team = player.GetTeam()
	if ( team in file.teamToReceiversMap )
	{
		outEnts.extend( file.teamToReceiversMap[team] )
	}
}

bool function Receiver_CanUseCallback( entity player, entity receiver, int useFlags )
{




	if ( AreAbilitiesSilenced( player ) )
		return false

	if ( tuning.summonAlliesWhenClose )
	{
		if ( !Bleedout_IsBleedingOut( player ) )
		{
			if ( IsPlayerWithinStandardDeathBoxUseDistance( player, receiver ) )
			{
				array<entity> knockedTeammates
				int summoningStatus = GetKnockedTeammates( player, receiver, knockedTeammates )
				
				if ( knockedTeammates.len() > 0 )
				{
					return true
				}
				else if ( summoningStatus == eKnockedAlliesStatus.KnockedAlliesClose )
				{
					return false
				}

				return true
			}
		}
	}

	if ( !Receiver_CanUseStandardChecks( player, receiver ) )
		return false

	if ( player.p.isInExtendedUse )
		return false

	entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( IsValid( activeWeapon ) && activeWeapon.GetWeaponClassName() == TRANSPORT_PORTAL_DATAPAD_WEAPON_NAME )
		return false








	return true
}

bool function Receiver_CanUseStandardChecks( entity player, entity receiver, bool isSummoning = false )
{
	if ( !IsValid( player ) || !IsValid( receiver ) )
		return false

	if ( !IsAlive( player ) )
		return false

	if ( AreAbilitiesSilenced( player ) )
		return false

	if ( receiver.GetTeam() != player.GetTeam() )
		return false

	if ( StatusEffect_HasSeverity( player, eStatusEffect.placing_phase_tunnel ) )
		return false

	if ( player.Player_IsSkywardLaunching() )
		return false

	if ( player.Player_IsSkywardFollowing() )
		return false

	if ( player.Player_IsSkydiving() )
		return false

	if ( player.ContextAction_IsActive() )
		return false

	if ( PlayerDrone_IsPlayerInDroneView( player ) )
		return false

	if ( player.IsPlayerInAnyVehicle() )
		return false

	if ( player.IsPhaseShifted() )
		return false


		if ( player.IsPilotModeActive() )
			return false


	if ( receiver.IsDissolving() )
		return false

	entity rootEnt = receiver.GetOwner()
	if ( !IsValid( rootEnt ) )
		return false

	if ( IsBitFlagSet( player.GetWeaponDisableFlags(), WEAPON_DISABLE_FLAGS_MAIN) )
		return false

	if ( !isSummoning )
	{
		if ( tuning.useIsCooldownBased)
		{
			if ( GetCooldownForPlayerFromRootEnt( player, rootEnt ) > Time() )
				return false
		}
		else
		{
			if ( rootEnt.GetUseStateByIndex( player.GetPlayerIndex() ) )
				return false
		}
	}

	entity weapon = player.GetOffhandWeapon( eOffhandInv.EQUIPMENT )
	if ( IsValid( weapon ) )
	{
		if ( weapon.GetWeaponClassName() == TRANSPORT_PORTAL_DATAPAD_WEAPON_NAME )
		{
			return false
		}
	}

	return true
}

void function OnUse_Receiver( entity receiver, entity player, int useInputFlags )
{
	if ( !IsBitFlagSet( useInputFlags, USE_INPUT_LONG ) )
		return

	if ( IsBitFlagSet( useInputFlags, USE_INPUT_ALT ) )
		return

	if( player.p.isInExtendedUse )
		return

	if ( tuning.summonAlliesWhenClose && IsPlayerWithinStandardDeathBoxUseDistance( player, receiver ) )
	{
		if ( !AnyKnockedTeammates( player, receiver ) )
			return
	}

	if ( !tuning.canRemoteUseWhenKnocked && Bleedout_IsBleedingOut( player ) )
		return


		CustomUsePrompt_SetLastUsedTime( Time() )


	ExtendedUseSettings settings
	settings.additional_EndSignals_Player = [ "Interrupted" ]

	if ( tuning.summonAlliesWhenClose && IsPlayerWithinStandardDeathBoxUseDistance( player, receiver ) )
	{
		settings.duration = tuning.summonAlliesUseTime
		settings.endFunc = OnReceiverUseSummonAllies_End
		settings.usableFromExtendedRangeFunc = ReceiverSummonAlliesIsUsableFromExtendedRange
		settings.movementDisable = true


		settings.loopSound = "survival_titan_linking_loop"
		settings.displayRuiType = eExtendedUseRuiDisplayType.NONE
		settings.hint = Localize( "#TRANSPORT_PORTAL_CHASE_PORTAL_CONFIRM_PROMPT" )
		file.useStartTime = Time()
		file.entityBeingUsed = receiver

		file.currentlySummoning = true










		thread SetUseStartTime_Thread( player )


		thread ExtendedUse( receiver, player, settings )
	}
	else
	{
		settings.duration = tuning.useTime


		settings.loopSound = "survival_titan_linking_loop"
		settings.displayRuiType = eExtendedUseRuiDisplayType.NONE
		settings.hint = Localize( "#TRANSPORT_PORTAL_CHASE_PORTAL_CONFIRM_PROMPT" )
		file.useStartTime = Time()
		file.entityBeingUsed = receiver

		settings.endFunc = OnReceiverUse_End





		thread SetUseStartTime_Thread( player )


		thread ExtendedUse( receiver, player, settings )
	}
}


void function SetUseStartTime_Thread( entity player )
{
	EndSignal( player, TRANSPORT_PORTAL_LONG_HOLD_END )

	OnThreadEnd(
		function() : ()
		{
			file.useStartTime = -1
		}
	)

	
	
	WaitEndFrame()
	file.useStartTime = Time()

	WaitForever()
}



void function OnReceiverUse_End( entity receiver, entity player, ExtendedUseSettings settings )
{
	player.Signal( TRANSPORT_PORTAL_LONG_HOLD_END )
}
















string function Receiver_TextOverride( entity ent )
{
	entity player = GetLocalViewPlayer()

	if ( tuning.summonAlliesWhenClose )
	{
		if ( !Bleedout_IsBleedingOut( player ) )
		{
			if ( IsPlayerWithinStandardDeathBoxUseDistance( player, ent ) )
			{
				if ( file.currentlySummoning )
					return ""

				array<entity> knockedTeammates
				int summoningStatus = GetKnockedTeammates( player, ent, knockedTeammates )

				if ( knockedTeammates.len() > 0 )
					return "#TRANSPORT_PORTAL_SUMMON_ALLY_USE_PROMPT"
				if ( summoningStatus == eKnockedAlliesStatus.OutOfRange )
					return "#TRANSPORT_PORTAL_ALTER_SUMMONING_OUT_OF_RANGE"
				if ( summoningStatus == eKnockedAlliesStatus.Unavailable )
					return "#TRANSPORT_PORTAL_ALTER_SUMMONING_FAIL"

				return "#TRANSPORT_PORTAL_TOO_CLOSE"
			}
		}
	}

	if ( !tuning.canRemoteUseWhenKnocked && Bleedout_IsBleedingOut( player ) )
	{
		if ( tuning.showKnockedDenyString )
		{
			return "#TRANSPORT_PORTAL_HINT_KNOCKED_DENY"
		}
		else
		{
			return ""
		}
	}

	return "#TRANSPORT_PORTAL_ALLY_RECALL_USE_PROMPT_LOOKING"
}












































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________Summoning___________________________(){}
#endif

void function OnReceiverUseSummonAllies_End( entity receiver, entity player, ExtendedUseSettings settings )
{







		file.currentlySummoning = false
		file.entityBeingUsed = null

}

bool function ReceiverSummonAlliesIsUsableFromExtendedRange( entity receiver, entity player, ExtendedUseSettings settings )
{
	return IsPlayerWithinStandardDeathBoxUseDistance( player, receiver )
}




































































bool function AnyKnockedTeammates( entity player, entity receiver )
{
	array<entity> knockedTeammates
	GetKnockedTeammates( player, receiver, knockedTeammates )
	return (knockedTeammates.len() > 0)
}

int function GetKnockedTeammates( entity player, entity receiver, array<entity> knockedTeammates )
{
	int team = player.GetTeam()

	bool addedAlly = false
	bool knockedAllyClose = false
	int errorType = eKnockedAlliesStatus.Unknown
	foreach ( teammate in GetPlayerArrayOfTeam_Alive( team ))
	{
		if ( teammate == player )
			continue

		if ( BleedoutState_GetPlayerBleedoutState( teammate ) != BS_BLEEDING_OUT )
			continue

		bool outOfRange = false



			outOfRange = ( Distance( receiver.GetOrigin(), teammate.GetOrigin() ) > tuning.maxUseDistance )

		if ( outOfRange )
		{
			errorType = eKnockedAlliesStatus.OutOfRange
			continue
		}

		if ( !Bleedout_PlayerCanBeRessed( teammate ) || !Receiver_CanUseStandardChecks( teammate, receiver, true ) )
		{
			errorType = eKnockedAlliesStatus.Unavailable
			continue
		}

		if ( IsPlayerWithinStandardDeathBoxUseDistance( receiver, teammate ) )
		{
			knockedAllyClose = true
			continue
		}

		knockedTeammates.append( teammate )
		addedAlly = false
	}

	return addedAlly ? 0 : (knockedAllyClose ? eKnockedAlliesStatus.KnockedAlliesClose : errorType )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________Receiver_UI___________________________(){}
#endif

bool function InRangeOfReceiver( entity player, entity receiver )
{
	bool outOfRange = false



		outOfRange = ( Distance( receiver.GetOrigin(), player.GetOrigin() ) > tuning.maxUseDistance )

	if ( outOfRange )
		return false

	return true
}


void function TransportPortalCreatedHint_Thread( entity receiver, entity player, float hintDuration )
{
	Assert ( IsNewThread(), "Must be started as new thread" )

	Assert ( IsValid( receiver ) && IsValid( player ), "calling TransportPortalCreatedHint_Thread with invalid ents!" )

	receiver.Signal( TRANSPORT_PORTAL_HINT_THREAD )
	player.EndSignal( "OnDeath", "OnDestroy" )
	receiver.EndSignal( "OnDestroy", "OnBeginDissolve", TRANSPORT_PORTAL_HINT_THREAD )

	float removeHintTime = Time() + hintDuration

	AddPlayerHint( hintDuration, 0, TRANSPORT_PORTAL_RECEIVER_IMAGE, Localize( "#TRANSPORT_PORTAL_ALLY_RECALL_HINT" ) )

	OnThreadEnd(
		function() : ()
		{
			HidePlayerHint( Localize( "#TRANSPORT_PORTAL_ALLY_RECALL_HINT" ) )
		}
	)

	while ( Time() < removeHintTime )
	{
		if ( player.GetUseEntity() == receiver )
			return

		WaitFrame()
	}
}

void function TransportPortal_SetChannelCompletedTime( )
{
	file.channelCompletedTime = Time()
}

void function TransportPortalCreatedHintKnocked_Thread( entity player )
{
	Assert ( IsNewThread(), "Must be started as new thread" )

	Assert ( IsValid( player ), "calling TransportPortalCreatedHint_Thread with invalid ents!" )

	player.EndSignal( "OnDeath", "OnDestroy" )

	const float hintDuration = 100
	const float hintDelayAfterTravel = 15

	int team = player.GetTeam()

	PassByReferenceString currentHint
	currentHint.value = ""

	string knockedHint = Localize( "#TRANSPORT_PORTAL_ALLY_RECALL_HINT_KNOCKED" )
	string outOfRangeHint = Localize( "#TRANSPORT_PORTAL_ALLY_RECALL_USE_PROMPT_NOT_LOOKING_OUT_OF_RANGE" )

	OnThreadEnd(
		function() : ( currentHint )
		{
			if ( currentHint.value != "" )
			{
				HidePlayerHint( currentHint.value )
			}

			foreach ( receiver, rui in file.receiverToRuiMap )
			{
				if ( rui != null && RuiIsAlive( rui ) )
				{
					RuiSetBool( rui, "isHighlighted", false )
				}
			}
		}
	)

	while ( Bleedout_IsBleedingOut( player ) )
	{
		WaitFrame()

		entity playerUseEnt = player.GetUseEntity()
		if ( IsValid( playerUseEnt ) && playerUseEnt.GetScriptName() == TRANSPORT_PORTAL_RECEIVER_SCRIPTNAME )
		{
			if ( currentHint.value != "" )
			{
				HidePlayerHint( currentHint.value )
				currentHint.value = ""
			}
			continue
		}

		if ( ( file.channelCompletedTime + hintDelayAfterTravel) > Time() )
		{
			if ( currentHint.value != "" )
			{
				HidePlayerHint( currentHint.value )
				currentHint.value = ""
			}
			continue
		}

		if ( !( team in file.teamToReceiversMap ) )
			continue

		Assert( file.teamToReceiversMap[team].len() > 0, "No receivers in the map!" )

		bool outOfRangeOfAllReceivers = true
		foreach ( entity receiver in file.teamToReceiversMap[team] )
		{
			if ( !IsValid( receiver ) )
				continue

			entity rootEnt = receiver.GetOwner()
			if ( !IsValid( rootEnt ) )
				continue

			if ( InRangeOfReceiver( player, receiver ) )
			{
				outOfRangeOfAllReceivers = false
			}

			if ( !tuning.useIsCooldownBased )
			{
				if ( rootEnt.GetUseStateByIndex( player.GetPlayerIndex() ) )
					continue
			}
		}

		entity receiverForChannel = GetReceiverForTryChannel( player, true )
		if ( outOfRangeOfAllReceivers )
		{
			if ( currentHint.value != outOfRangeHint )
			{
				HidePlayerHint( currentHint.value )
				currentHint.value = outOfRangeHint
				AddPlayerHint( hintDuration, 0, TRANSPORT_PORTAL_RECEIVER_IMAGE, currentHint.value )
			}
		}
		else if ( IsValid( receiverForChannel ) )
		{
			if ( currentHint.value != knockedHint )
			{
				HidePlayerHint( currentHint.value )
				currentHint.value = knockedHint
				AddPlayerHint( hintDuration, 0, TRANSPORT_PORTAL_RECEIVER_IMAGE, currentHint.value )
			}
		}
		else
		{
			if ( currentHint.value != "" )
			{
				HidePlayerHint( currentHint.value )
				currentHint.value = ""
			}
		}

		
		if ( file.currentChannelReceiver != receiverForChannel )
		{
			foreach ( receiver, rui in file.receiverToRuiMap )
			{
				if ( rui != null && RuiIsAlive( rui ) )
				{
					if ( receiver == receiverForChannel )
						RuiSetBool( rui, "isHighlighted", true )
					else
						RuiSetBool( rui, "isHighlighted", false )
				}
			}
			file.currentChannelReceiver = receiverForChannel
		}

	}
}



void function OnBleedoutStarted( entity victim, float endTime )
{
	if ( victim != GetLocalViewPlayer() )
		return

	DelayUltHintThreadOnKnock( victim )
}

void function DelayUltHintThreadOnKnock( entity victim )
{
	if ( !tuning.canRemoteUseWhenKnocked )
		return

	if ( tuning.canUseWithCharacterActionWhenKnocked )
	{
		thread TransportPortalCreatedHintKnocked_Thread( victim )
	}
	else
	{
		int team = victim.GetTeam()
		if ( !( team in file.teamToReceiversMap ) )
			return

		thread function(  ) : ( victim )
		{
			EndSignal( victim, "OnDeath", "OnDestroy" )

			wait 1.5
			int team = victim.GetTeam()
			if ( !( team in file.teamToReceiversMap ) )
				return

			Assert( file.teamToReceiversMap[team].len() > 0, "No receivers in the map!" )

			foreach ( entity receiver in file.teamToReceiversMap[team] )
			{
				if ( !IsValid( receiver ) )
					continue

				entity rootEnt = receiver.GetOwner()
				if ( !IsValid( rootEnt ) )
					continue

				if ( tuning.useIsCooldownBased )
				{
					if ( GetCooldownForPlayerFromRootEnt( victim, rootEnt ) >= Time() )
						continue
				}
				else
				{
					if ( rootEnt.GetUseStateByIndex( victim.GetPlayerIndex() ) )
						continue
				}

				thread TransportPortalCreatedHint_Thread( receiver, victim, 10 )
				break
			}
		}()
	}
}




void function OnYouRespawned()
{
	ArrayRemoveInvalid( file.allReceivers )
	TransportPortal_RemoveInvalidReceiverRuis()

	int team = GetLocalViewPlayer().GetTeam()
	foreach( entity receiver in file.allReceivers )
	{
		if ( receiver.GetTeam() == team )
		{
			thread ManageLookAtRui_Thread( receiver, GetLocalViewPlayer() )
		}
	}
}



void function OnSpectatorTargetChanged( entity player, entity prevTarget, entity newTarget )
{
	if ( IsValid(prevTarget) )
	{
		prevTarget.Signal( TRANSPORT_PORTAL_SPECTATOR_CHANGED )
	}

	if ( !IsValid(newTarget) )
		return

	ArrayRemoveInvalid( file.allReceivers )
	TransportPortal_RemoveInvalidReceiverRuis()

	int team = newTarget.GetTeam()
	foreach( entity receiver in file.allReceivers )
	{
		if ( receiver.GetTeam() == team )
		{
			thread ManageLookAtRui_Thread( receiver, GetLocalViewPlayer() )
		}
	}
}



void function ManageLookAtRui_Thread( entity receiver, entity player )
{
	Assert ( IsNewThread(), "Must be started as new thread" )

	if ( !IsValid( player ) || !IsValid( receiver ) )
		return

	player.EndSignal( "OnDeath", "OnDestroy", TRANSPORT_PORTAL_SPECTATOR_CHANGED )
	receiver.EndSignal( "OnDestroy", "OnBeginDissolve" )

	entity rootEnt = receiver.GetOwner()

	if ( !IsValid( rootEnt )  )
		return

	rootEnt.EndSignal( "OnDestroy" )

	file.ultPendingRuiDurationUpdate = null

	vector pos             = receiver.GetOrigin()

	var iconRui            = CreateCockpitPostFXRui( TRANSPORT_PORTAL_IN_WORLD_HUD_OBJECT, RuiCalculateDistanceSortKey( player.EyePosition(), pos ) )
	var regroupInfoRui	   = CreateCockpitPostFXRui( $"ui/alter_ult_hint_display.rpak", RuiCalculateDistanceSortKey( player.EyePosition(), pos ) )

	TransportPortal_AddReceiverRui( receiver, iconRui )

	
	receiver.EndSignal( TRANSPORT_PORTAL_RUI_DESTROYED )

	RuiTrackFloat3( iconRui, "pos", receiver, RUI_TRACK_ABSORIGIN_FOLLOW  )
	RuiTrackFloat3( iconRui, "playerAngles", player, RUI_TRACK_CAMANGLES_FOLLOW )
	RuiKeepSortKeyUpdated( iconRui, true, "pos" )

	RuiSetBool( iconRui, "hideDestroyText", true  )

	OnThreadEnd(
		function() : ( receiver, iconRui, regroupInfoRui )
		{
			
			TransportPortal_RemoveReceiverRui( receiver )

			if ( regroupInfoRui != null )
			{
				RuiDestroyIfAlive( regroupInfoRui )
			}
		}
	)

	RuiTrackFloat3( regroupInfoRui, "pos", receiver, RUI_TRACK_ABSORIGIN_FOLLOW  )

	float endTime = 0

	if ( tuning.useIsCooldownBased )
	{
		endTime = GetCooldownForPlayerFromRootEnt( player, rootEnt )

		if ( endTime >= Time() )
		{
			RuiSetGameTime( regroupInfoRui, "endTime", endTime  )
			RuiSetGameTime( iconRui, "endTime", endTime )
		}
		else
		{
			RuiSetBool( regroupInfoRui, "isEndless", true  )
			RuiSetBool( iconRui, "isEndless", true )
		}
	}
	else
	{
		if ( !tuning.receiverLastsForeverByDefault )
		{
			endTime = player.GetPlayerNetTime( TRANSPORT_PORTAL_EXPIRE_TIME_NETVAR )
		}

		if ( endTime == 0 )
		{
			RuiSetBool( regroupInfoRui, "isEndless", true  )
			RuiSetBool( iconRui, "isEndless", true )
		}
		else
		{
			RuiSetGameTime( regroupInfoRui, "endTime", endTime  )
			RuiSetGameTime( iconRui, "endTime", endTime )
		}
	}

	float channelStartTime = -1
	while ( true )
	{
		if ( !RuiIsAlive( iconRui ) || !RuiIsAlive( regroupInfoRui ) )
		{
			Assert( false, "Alter ult rui is dead, but thread is still running!" )
			return
		}

		bool inRange = InRangeOfReceiver( player, receiver)

		bool hasPlayerUsedRecal = false
		if ( tuning.useIsCooldownBased )
		{
			hasPlayerUsedRecal = ( GetCooldownForPlayerFromRootEnt( player, rootEnt ) >= Time() )
		}
		else
		{
			hasPlayerUsedRecal = rootEnt.GetUseStateByIndex( player.GetPlayerIndex() )
		}

		RuiSetBool( iconRui, "isInRange", inRange )
		RuiSetBool( regroupInfoRui, "isInRange", inRange )

		RuiSetBool( regroupInfoRui, "playerHasUsedRecall", !Receiver_CanUseStandardChecks( player, receiver ) )

		if ( tuning.useIsCooldownBased || file.ultPendingRuiDurationUpdate == receiver )
		{

			if ( tuning.useIsCooldownBased )
			{
				endTime = GetCooldownForPlayerFromRootEnt( player, rootEnt )

				if ( endTime >= Time() )
				{
					RuiSetGameTime( regroupInfoRui, "endTime", endTime  )
					RuiSetGameTime( iconRui, "endTime", endTime )

					RuiSetBool( regroupInfoRui, "isEndless", false  )
					RuiSetBool( iconRui, "isEndless", false )
				}
				else
				{
					RuiSetBool( regroupInfoRui, "isEndless", true  )
					RuiSetBool( iconRui, "isEndless", true )
				}
			}
			else
			{
				if ( !tuning.receiverLastsForeverByDefault )
				{
					endTime = player.GetPlayerNetTime( TRANSPORT_PORTAL_EXPIRE_TIME_NETVAR )
				}

				file.ultPendingRuiDurationUpdate = null
				if ( endTime == 0 )
				{
					RuiSetBool( regroupInfoRui, "isEndless", true  )
					RuiSetBool( iconRui, "isEndless", true )
				}
				else
				{
					RuiSetGameTime( regroupInfoRui, "endTime", endTime  )
					RuiSetGameTime( iconRui, "endTime", endTime )
				}
			}
		}

		bool isBeingSummoned = false
		entity summoningReceiver = null
		if ( tuning.summonAlliesWhenClose )
		{
			if ( TransportPortal_IsBeingSummoned() )
			{
				entity summoningRootEnt = player.GetPlayerNetEnt( TRANSPORT_PORTAL_ENTITY_CHANNELING_NETVAR )
				if ( IsValid( summoningRootEnt ) )
				{
					foreach ( entity rootEntChild in summoningRootEnt.GetChildren() )
					{
						if ( IsValid( rootEntChild ) && rootEntChild.GetScriptName() == TRANSPORT_PORTAL_RECEIVER_SCRIPTNAME )
						{
							summoningReceiver = rootEntChild
							isBeingSummoned   = true
							break
						}
					}
				}
			}
		}

		bool ownedByPlayer = rootEnt.GetOwner() == player
		bool isChanneling = !isBeingSummoned && TransportPortal_IsPlayerCurrentlyChanneling( player, rootEnt )
		bool showText = false

		if ( !tuning.useIsCooldownBased && hasPlayerUsedRecal )
		{
			showText = ownedByPlayer
		}
		else if ( isChanneling )
		{
			showText = true
		}
		else if ( player.p.isInExtendedUse )
		{
			if ( player.p.lastExtededUseEnt == receiver )
				showText = true
		}
		else
		{
			entity useEnt = player.GetUseEntity()
			if ( useEnt == receiver )
			{
				showText = true
			}
			else if ( !inRange && useEnt == null )
			{
				showText = true
			}
		}

		bool isSummoning = false
		if ( tuning.summonAlliesWhenClose )
		{
			if ( isBeingSummoned && receiver == summoningReceiver )
			{
				RuiSetBool( regroupInfoRui, "isSummoning",  false )
				RuiSetBool( regroupInfoRui, "isBeingSummoned",  true )

				RuiSetBool( regroupInfoRui, "isVisible", true )
				RuiSetBool( iconRui, "isVisible",  inRange && !hasPlayerUsedRecal )

				RuiSetBool( regroupInfoRui, "isChanneling", true )
				RuiSetBool( iconRui, "isChanneling", true )
			}
			else if ( file.currentlySummoning && file.entityBeingUsed == receiver )
			{
				isSummoning = true

				RuiSetBool( regroupInfoRui, "isSummoning", true )
				RuiSetBool( regroupInfoRui, "isBeingSummoned", false )

				RuiSetBool( regroupInfoRui, "isVisible", true )
				RuiSetBool( iconRui, "isVisible",  inRange && !hasPlayerUsedRecal )

				RuiSetBool( regroupInfoRui, "isChanneling", true )
				RuiSetBool( iconRui, "isChanneling", true )
			}
			else
			{
				RuiSetBool( regroupInfoRui, "isSummoning", false )
				RuiSetBool( regroupInfoRui, "isBeingSummoned", false )

				RuiSetBool( regroupInfoRui, "isVisible", showText )
				RuiSetBool( iconRui, "isVisible",  inRange && !hasPlayerUsedRecal )

				RuiSetBool( regroupInfoRui, "isChanneling", isChanneling )
				RuiSetBool( iconRui, "isChanneling", isChanneling )
			}
		}
		else
		{
			RuiSetBool( regroupInfoRui, "isVisible", showText )
			RuiSetBool( iconRui, "isVisible",  inRange && !hasPlayerUsedRecal )

			RuiSetBool( regroupInfoRui, "isChanneling", isChanneling )
			RuiSetBool( iconRui, "isChanneling", isChanneling )
		}

		
		int team                   = player.GetTeam()
		int squadUses			   = 0 

		array<entity> playerSquad = GetPlayerArrayOfTeam( team )
		ArrayRemoveInvalid( playerSquad )

		RuiSetInt( regroupInfoRui, "squadSize", playerSquad.len() )
		RuiSetInt( iconRui, "squadSize", playerSquad.len() )

		bool showDetails = ownedByPlayer
		if ( tuning.useIsCooldownBased )
		{
			showDetails = false
		}

		RuiSetBool( iconRui, "isOwner", showDetails )
		RuiSetBool( regroupInfoRui, "isOwner", showDetails )

		if ( ownedByPlayer )
		{
			int index = 0
			foreach( entity squadMate in playerSquad )
			{
				bool teammateHasUsed = false
				if ( tuning.useIsCooldownBased )
				{
					teammateHasUsed = ( GetCooldownForPlayerFromRootEnt( player, rootEnt ) >= Time() )
				}
				else
				{
					teammateHasUsed = rootEnt.GetUseStateByIndex( squadMate.GetPlayerIndex() )
				}

				if ( teammateHasUsed )
					squadUses++

				if ( squadMate == player )
					continue

				index++

				if( index > 3 )
					break

				Assert( index > 0 && index <=3, "Trying to set an invalid index on the rui, this will crash" )
				ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( squadMate ), Loadout_Character() )
				RuiSetImage( iconRui, "teammatePortrait" + index, CharacterClass_GetGalleryPortrait(character) )
				RuiSetBool( iconRui, "teammateHasUsed" + index, teammateHasUsed )

			}
		}

		RuiSetInt( iconRui, "squadUses", squadUses )

		float fillAmount = 0
		if ( file.useStartTime > 0 && receiver == file.entityBeingUsed )
		{
			fillAmount = clamp((Time() - file.useStartTime) / tuning.useTime, 0, 1)
		}

		if ( (isChanneling || isSummoning) && channelStartTime == -1 )
		{
			channelStartTime = Time()
		}

		if ( !isChanneling && !isSummoning )
		{
			channelStartTime = -1
		}

		if ( isChanneling )
		{
			if ( channelStartTime > 0 && file.channelTime > 0 )
			{
				fillAmount = clamp((Time() - (channelStartTime - file.channelTimeElapsed)) / file.channelTime, 0, 1)
			}
		}
		if ( isSummoning && receiver == file.entityBeingUsed )
		{
			fillAmount = clamp((Time() - (channelStartTime)) / tuning.summonAlliesUseTime, 0, 1)
		}
		if ( isBeingSummoned && receiver == summoningReceiver )
		{
			fillAmount = clamp((tuning.summonAlliesUseTime - (TransportPortal_GetSummonEndTime() - Time())) / tuning.summonAlliesUseTime, 0, 1)
		}


		RuiSetFloat( iconRui, "arcFill", fillAmount )
		RuiSetFloat( regroupInfoRui, "arcFill", fillAmount )

		WaitFrame()
	}
}



void function ServerToClient_TransportPortal_UltDurationChanged( entity ult )
{
	file.ultPendingRuiDurationUpdate = ult
}


entity function TransportPortal_GetReceiverPlayerIsLookingAt( entity player )
{
	if ( !IsValid( player ) )
		return null

	int team = player.GetTeam()
	if ( !( team in file.teamToReceiversMap ) )
		return null

	vector eyeDir = player.GetViewVector()
	vector eyePos = player.EyePosition()
	const float MAX_DOT = cos( 3.0 * DEG_TO_RAD )

	entity bestReceiver = null
	float closestDist = FLOAT_INFINITY
	foreach( entity receiver in file.teamToReceiversMap[team] )
	{
		if ( !IsValid( receiver ) )
			continue

		vector playerToReceiver = (receiver.GetOrigin() - eyePos)
		float distToReceiver = Length( playerToReceiver )
		vector dirFromPlayerToReceiver = playerToReceiver / distToReceiver

		if ( DotProduct( eyeDir, dirFromPlayerToReceiver ) > MAX_DOT )
		{
			if ( distToReceiver < closestDist )
			{
				bestReceiver = receiver
			}
		}
	}

	return bestReceiver
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ChasePortal___________________________(){}
#endif






































































































































































void function ChasePortalLifetime_Client_Thread( entity allyPortalRootEnt )
{
	AllyPortalData data
	file.allyPortalToDataMap[allyPortalRootEnt] <- data

	EndSignal( allyPortalRootEnt, "OnDestroy" )

	OnThreadEnd(
		function() : ( allyPortalRootEnt )
		{
			delete file.allyPortalToDataMap[allyPortalRootEnt]
		}
	)

	WaitForever()
}





















































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________PathGeneration___________________________(){}
#endif



























































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________IncomingPlayerWarning___________________________(){}
#endif






















































































bool function IsPlayersBeingWarnedAboutNexus( entity player )
{
	array<entity> closeUlts = GetEntitiesFromArrayNearPos( file.warningTriggers, player.GetOrigin(), tuning.incomingWarningRadius )
	foreach ( entity trigger in closeUlts )
	{
		if ( IsEnemyTeam( player.GetTeam(), trigger.GetTeam() ) && trigger.GetOwner() != player )
		{
			return true
		}
	}
	return false
}

void function TransportPortal_SetChannelUseTime(float channelTime, float channelTimeElapsed)
{
	file.channelTime = channelTime
	file.channelTimeElapsed = channelTimeElapsed
}

void function CleanupWarningTriggerOnDestroy_Thread( entity trigger )
{
	EndSignal( trigger, "OnDestroy" )

	OnThreadEnd(
		function() : ( trigger )
		{
			file.warningTriggers.fastremovebyvalue( trigger )
		}
	)

	WaitForever()
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ChasePortalWaypoints___________________________(){}
#endif





































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________MiniMap___________________________(){}
#endif


const vector RING_COLOR = ALTER_PURPLE_COLOR/255
const float  RING_PLAYER_ALPHA = 1.0
const float  RING_SPECTATOR_ALPHA = 0.0

void function SetupMapRuiReceiverPreview( entity receiverProxy, var rui, bool isFullMap )
{
	RuiSetAsset( rui, "areaImage", $"rui/hud/character_abilities/transport_portal_map_circle" )
	RuiSetFloat( rui, "areaImageAlpha",
		GetLocalClientPlayer().GetTeam() == TEAM_SPECTATOR ? RING_SPECTATOR_ALPHA : RING_PLAYER_ALPHA )
	RuiSetImage( rui, "clampedImage", $"" )

	string areaColorArgName = "objColor"
	if ( !isFullMap )
	{
		RuiSetBool( rui, "useOverrideColor", true )
		areaColorArgName = "overrideColor"
	}
	RuiSetColorAlpha( rui, areaColorArgName, RING_COLOR, 1 )

	RuiSetImage( rui, "centerImage", TRANSPORT_PORTAL_RECEIVER_IMAGE )



	RuiSetFloat( rui, "objectRadius", tuning.maxUseDistance / 16384.0 )


	if ( IsValid( receiverProxy ) )
	{
		thread RecieverPreview_Thread( receiverProxy, rui, areaColorArgName )
	}
}

void function SetupMapRuiReceiver( entity receiver, var rui, bool isFullMap )
{
	RuiSetAsset( rui, "areaImage", $"rui/hud/character_abilities/transport_portal_map_circle" )
	RuiSetFloat( rui, "areaImageAlpha",
		GetLocalClientPlayer().GetTeam() == TEAM_SPECTATOR ? RING_SPECTATOR_ALPHA : RING_PLAYER_ALPHA )
	RuiSetImage( rui, "clampedImage", $"" )

	string areaColorArgName = "objColor"
	if ( !isFullMap )
	{
		RuiSetBool( rui, "useOverrideColor", true )
		areaColorArgName = "overrideColor"
	}
	RuiSetColorAlpha( rui, areaColorArgName, RING_COLOR, 1 )

	RuiSetImage( rui, "centerImage", $"" )



	RuiSetFloat( rui, "objectRadius", tuning.maxUseDistance / 16384.0 )


	if ( IsValid( receiver ) )
	{
		thread InRangeForMinimapRui_Thread( receiver, rui, areaColorArgName )
	}
}
void function SetupMapRuiTranslocator( entity ent, var rui )
{
	RuiSetImage( rui, "defaultIcon", TRANSPORT_PORTAL_RECEIVER_IMAGE )
	RuiSetImage( rui, "clampedDefaultIcon", TRANSPORT_PORTAL_RECEIVER_IMAGE )
	RuiSetBool( rui, "useTeamColor", false )
	RuiSetFloat( rui, "iconBlend", 0.0 )
}

void function SetupMapRuiChasePortal( entity ent, var rui )
{
	RuiSetImage( rui, "defaultIcon", TRANSPORT_PORTAL_PORTAL_ICON )
	RuiSetImage( rui, "clampedDefaultIcon", TRANSPORT_PORTAL_PORTAL_ICON )
	RuiSetBool( rui, "useTeamColor", false )
	RuiSetFloat( rui, "iconBlend", 0.0 )
}

void function InRangeForMinimapRui_Thread( entity receiver, var rui, string argName )
{
	EndSignal( receiver, "OnDestroy", "OnBeginDissolve" )

	while ( true )
	{
		entity player = GetLocalViewPlayer()
		bool playerInRing = false
		entity rootEnt = receiver.GetOwner()
		if ( IsValid( player ) && IsValid( rootEnt ) )
		{
			bool playerCanUse = false

			if ( tuning.useIsCooldownBased )
			{
				if ( (rootEnt.GetNetworkedClassName() == "prop_void_nexus") && GetCooldownForPlayerFromRootEnt( player, rootEnt ) < Time() )
				{
					playerCanUse = true
				}
			}
			else
			{
				if ( (rootEnt.GetNetworkedClassName() == "prop_material_harvester") && !rootEnt.GetUseStateByIndex( player.GetPlayerIndex() ) )
				{
					playerCanUse = true
				}
			}

			if ( playerCanUse )
			{



				playerInRing = Distance( player.GetOrigin(), receiver.GetOrigin() ) < tuning.maxUseDistance

			}
		}
		
		vector colour = playerInRing ? <1,1,1> : <0.1, 0.1, 0.1>
		float alpha = playerInRing ? 1.0 : 0.1
		RuiSetColorAlpha( rui, argName, colour, alpha )
		WaitFrame()
	}
}

void function RecieverPreview_Thread( entity receiverProxy, var rui, string argName )
{
	EndSignal( receiverProxy, "OnDestroy" )

	while ( true )
	{
		vector receieverPos = receiverProxy.GetOrigin()
		bool posInNextRing = Cl_SURVIVAL_PosInSafeZone( receieverPos )
		bool posOutsideRing = !Cl_SURVIVAL_PosInsideRing( receieverPos )
		float blinkRate = posOutsideRing ? 2.5 : !posInNextRing ? 1.3 : 0.5
		float v = 0.8 + 0.6 * sin( blinkRate * 2 * PI * Time() )
		RuiSetColorAlpha( rui, argName, <v, v, v>, v )
		WaitFrame()
	}
}

void function TransportPortal_AddReceiverRui( entity receiver, var rui )
{
	
	if ( receiver in file.receiverToRuiMap && file.receiverToRuiMap[ receiver ] != null )
	{
		RuiDestroyIfAlive( file.receiverToRuiMap[ receiver ] )

		if ( IsValid( receiver ) )
		{
			receiver.Signal( TRANSPORT_PORTAL_RUI_DESTROYED )
		}
	}

	
	file.receiverToRuiMap[ receiver ] <- rui
}

void function TransportPortal_RemoveReceiverRui( entity receiver )
{
	if ( receiver in file.receiverToRuiMap && file.receiverToRuiMap[ receiver ] != null )
	{
		RuiDestroyIfAlive( file.receiverToRuiMap[ receiver ] )
		delete file.receiverToRuiMap[ receiver ]
		if ( IsValid( receiver ) )
		{
			receiver.Signal( TRANSPORT_PORTAL_RUI_DESTROYED )
		}
	}
}

void function TransportPortal_RemoveInvalidReceiverRuis()
{
	foreach ( receiver, rui in file.receiverToRuiMap )
	{
		if ( !file.allReceivers.contains( receiver ) )
		{
			TransportPortal_RemoveReceiverRui( receiver )
		}
	}
}

