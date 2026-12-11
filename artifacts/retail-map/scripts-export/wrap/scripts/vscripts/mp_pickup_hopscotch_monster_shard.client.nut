global function Hopscotch_Monster_Shard_Init


global function Hopscotch_MonsterShard_PickupAnnouncement
global function ServerToClient_Hopscotch_MonsterShard_OnTokenDissolve
global function ServerToClient_Hopscotch_MonsterShard_OnMoverCreated








const string SIGNAL_HOPSCOTCH_MONSTER_SHARD_STOP_EFFECTS = "Hopscotch_MonsterShard_StopEffects"
const string SIGNAL_HOPSCOTCH_MONSTER_SHARD_NOTIF_RESTART = "Hopscotch_MonsterShard_NotifRestart"
const asset RUI_HOPSCOTCH_SHARD_NOTIFICATION = $"ui/hopscotch_shard_notification.rpak"
const asset RUI_HOPSCOTCH_SHARD_NOTIFICATION_IMAGE = $"rui/hud/wildcard_huds/snapback/loot_token_notification_hopscotch"
const float HOPSCOTCH_SHARD_NOTIFICATION_DURATION = 2.1



global const string HOPSCOTCH_MONSTER_SHARD_SCRIPT_REF = "mp_pickup_hopscotch_monster_shard"
global const string HOPSCOTCH_MONSTER_SHARD_REF = "hopscotch_monster_shard"
const float TOKEN_DISSOLVE_WAIT_TIME = 0.5
const float WAIT_TO_START_TOKEN_SPAWN = 1.5
const float WAIT_FOR_NEXT_TOKEN_SPAWN = 0.5
const vector LOOTBIN_TOKEN_SPAWN_OFFSET = <0, 0, 40>
const string PVAR_HOPSCOTCH_MONSTER_SHARD_IS_ENABLED = "hopscotch_monster_shard_is_enabled"

const asset HOPSCOTCH_MONSTER_SHARD_DEFAULT_MODEL = $"mdl/props/uh/hopscotch/uh_hopscotch_monster_shard_01.rmdl"


const asset HOPSCOTCH_MONSTER_SHARD_DISSOLVE_FX = $"P_rtoken_dissolve"

const asset HOPSCOTCH_MONSTER_SHARD_SPAWN_FX = $"P_rtoken_appear"
const vector CLIENT_SCREEN_FX_COLOR = <255, 208, 56>
const asset TOKEN_PICKUP_SCREEN_FX = $"P_candy_boost_1p"
const asset TOKEN_PICKUP_WORLD_FX = $"P_candy_pickup_3p"



const string SFX_HOPSCOTCH_MONSTER_SHARD_DROP = "hopscotch_monstershard_spawn_3p"
const string SFX_HOPSCOTCH_MONSTER_SHARD_PICKUP = "hopscotch_monstershard_pickup_3p"
const string SFX_HOPSCOTCH_MONSTER_SHARD_LOOP = "hopscotch_monstershard_loop_3p"
const string SFX_HOPSCOTCH_MONSTER_SHARD_DESPAWN = "hopscotch_monstershard_despawn_3p"

struct
{
	bool useMover = true
	vector rotationAxis = < 0, 0, 1 >
	float moveToTime = 0.5
	float easeIn = 0.1
	float easeOut = 0.1
	float waitBetweenBobs = 1.0
	float rotationSpeed = 75
	vector moverStartOffset = < 0, 0, 20 >
	float frequency = 1.2
	float amplitude = 4.0
} moverSettings

struct
{




		rui_object ornull notificationRui = null
		bool isNotificationShowing = false
		int shardPickupCount = 0

} file

struct
{
























} tuning

void function Hopscotch_Monster_Shard_Init()
{
	if ( !Ability_HopScotch_Monster_Mode_IsEnabled() || !Hopscotch_MonsterShard_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( HOPSCOTCH_MONSTER_SHARD_REF )
		return
	}

	RegisterTuningStruct( "tuning", "hopscotch_monster_shard_" )

	
	RegisterCustomItemPickupAction( HOPSCOTCH_MONSTER_SHARD_REF, Hopscotch_MonsterShard_ItemPickup )









		AddCreateCallback( "prop_survival", Hopscotch_MonsterShard_OnTokenCreated )
		RegisterSignal( SIGNAL_HOPSCOTCH_MONSTER_SHARD_STOP_EFFECTS )
		RegisterSignal( SIGNAL_HOPSCOTCH_MONSTER_SHARD_NOTIF_RESTART )


	
	PrecacheModel( HOPSCOTCH_MONSTER_SHARD_DEFAULT_MODEL )
	PrecacheParticleSystem( HOPSCOTCH_MONSTER_SHARD_DISSOLVE_FX )

		PrecacheParticleSystem( HOPSCOTCH_MONSTER_SHARD_SPAWN_FX )
		PrecacheParticleSystem( TOKEN_PICKUP_SCREEN_FX )
		PrecacheParticleSystem( TOKEN_PICKUP_WORLD_FX )


	
	Remote_RegisterClientFunction( "Hopscotch_MonsterShard_PickupAnnouncement", "entity", "vector", -FLT_MAX, FLT_MAX, 32 )
	Remote_RegisterClientFunction( "ServerToClient_Hopscotch_MonsterShard_OnTokenDissolve", "entity" )
	Remote_RegisterClientFunction( "ServerToClient_Hopscotch_MonsterShard_OnMoverCreated", "entity" )
}

bool function Hopscotch_MonsterShard_IsEnabled()
{
	return GetCurrentPlaylistVarBool( PVAR_HOPSCOTCH_MONSTER_SHARD_IS_ENABLED, false )
}

bool function Hopscotch_MonsterShard_IsValidRef( string ref )
{
	return ref == HOPSCOTCH_MONSTER_SHARD_REF
}

bool function Hopscotch_MonsterShard_ItemPickup( entity pickup, entity player, int pickupFlags, entity deathBox, int ornull desiredCount, LootData data )
{
	if ( !IsValidPlayer( player ) || !Hopscotch_MonsterShard_IsValidRef( data.ref ) )
		return false







	return true
}






























































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif

void function Hopscotch_MonsterShard_OnLootSpawn( entity ent, LootData data, int count )
{
	if ( !IsValid( ent ) )
		return

	if ( !Hopscotch_MonsterShard_IsValidRef( data.ref ) )
		return

	ent.SetScriptName( HOPSCOTCH_MONSTER_SHARD_SCRIPT_REF )







}














































































void function Hopscotch_MonsterShard_PickupAnnouncement( entity player, vector pickupLocation )
{
	if ( player == GetLocalViewPlayer() )
	{
		int fxIndex = GetParticleSystemIndex( TOKEN_PICKUP_WORLD_FX )
		StartParticleEffectInWorld( fxIndex, pickupLocation, ZERO_VECTOR )

		thread Hopscotch_MonsterShard_ShowNotification( player )
	}

	thread Hopscotch_MonsterShard_ScreenFx( player )
}



void function Hopscotch_MonsterShard_ShowNotification( entity player )
{
	file.shardPickupCount++

	
	if ( !IsValid( file.notificationRui ) )
	{
		file.notificationRui = CreateFullscreenPostFXRuiObject( RUI_HOPSCOTCH_SHARD_NOTIFICATION, HUD_Z_BASE )
		RuiSetAsset( file.notificationRui, "tokenImage", RUI_HOPSCOTCH_SHARD_NOTIFICATION_IMAGE )
	}

	rui_object rui = expect rui_object( file.notificationRui )

	
	if ( file.isNotificationShowing )
	{
		RuiSetString( rui, "tokenCountText", Localize( "#PLUS_N", string( file.shardPickupCount ) ) )
		RuiSetGameTime( rui, "updateTime", Time() )
		Signal( player, SIGNAL_HOPSCOTCH_MONSTER_SHARD_NOTIF_RESTART )
		return
	}

	EndSignal( player, "OnDeath", "OnDestroy" )

	file.isNotificationShowing = true
	RuiSetBool( rui, "isVisible", true )
	RuiSetString( rui, "tokenCountText", Localize( "#PLUS_N", string( file.shardPickupCount ) ) )
	RuiSetGameTime( rui, "startTime", Time() )

	OnThreadEnd(
		function() : ( rui )
		{
			RuiSetBool( rui, "isVisible", false )
			file.isNotificationShowing = false
			file.shardPickupCount = 0
		}
	)

	
	while ( true )
	{
		table ornull result = WaitSignalTimeout( player, HOPSCOTCH_SHARD_NOTIFICATION_DURATION, SIGNAL_HOPSCOTCH_MONSTER_SHARD_NOTIF_RESTART )
		if ( result == null )
			break
	}
}



void function Hopscotch_MonsterShard_ScreenFx( entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy" )

	int tokenScreenFxHandle

	if ( player != GetLocalViewPlayer() )
		return

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	int fxID = GetParticleSystemIndex( TOKEN_PICKUP_SCREEN_FX )
	tokenScreenFxHandle = StartParticleEffectOnEntity( cockpit, fxID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( tokenScreenFxHandle, true )
	EffectSetControlPointVector( tokenScreenFxHandle, 1, CLIENT_SCREEN_FX_COLOR )

	OnThreadEnd( function() : ( tokenScreenFxHandle )
	{
		if ( EffectDoesExist( tokenScreenFxHandle ) )
		{
			EffectStop( tokenScreenFxHandle, false, true )
		}
	} )

	wait TOKEN_DISSOLVE_WAIT_TIME
}



















































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____TOKEN_MANAGEMENT___________________________(){}
#endif


void function Hopscotch_MonsterShard_OnTokenCreated( entity ent )
{
	LootData data = SURVIVAL_Loot_GetLootDataByIndex( ent.GetSurvivalInt() )
	if ( !Hopscotch_MonsterShard_IsValidRef( data.ref ) )
		return
}






























































































































void function Hopscotch_MonsterShard_ClientTokenEffects_Thread( entity clientEnt, entity ent )
{
	if ( !IsValid( ent ) )
		return

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player) )
		return

	bool skipFX = false
	
	if ( Distance( ent.GetOrigin(), player.GetOrigin()) > (75 * METERS_TO_INCHES) )
	{
		skipFX = true
	}

	
	if ( DotProduct( AnglesToForward( player.EyeAngles() ), (ent.GetOrigin() - player.GetOrigin() ) ) < 0 )
	{
		skipFX = true
	}

	EndSignal( ent, "OnDestroy", SIGNAL_HOPSCOTCH_MONSTER_SHARD_STOP_EFFECTS )
	EndSignal( clientEnt, "OnDestroy" )

	int spawnFXHandle = -1
	if ( !skipFX )
	{
		int spawnFXID = GetParticleSystemIndex( HOPSCOTCH_MONSTER_SHARD_SPAWN_FX )
		spawnFXHandle = StartParticleEffectOnEntityWithPos( ent, spawnFXID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, ZERO_VECTOR, ZERO_VECTOR )

		if ( spawnFXHandle == -1 )
			Warning("Hopscotch_MonsterShard_ClientTokenEffects_Thread failed to spawn FX. We're going to leak!")
	}

	OnThreadEnd(
		function() : ( clientEnt, spawnFXHandle )
		{
			if ( EffectDoesExist( spawnFXHandle ) )
			{
				EffectStop( spawnFXHandle, false, true )
			}
			if ( IsValid( clientEnt ) )
			{
				clientEnt.Destroy()
			}
		}
	)

	WaitForever()
}



void function ServerToClient_Hopscotch_MonsterShard_OnTokenDissolve( entity ent )
{
	if ( IsValid( ent ) )
	{
		ent.Signal( SIGNAL_HOPSCOTCH_MONSTER_SHARD_STOP_EFFECTS )

		int fxIndex = GetParticleSystemIndex( HOPSCOTCH_MONSTER_SHARD_DISSOLVE_FX )
		StartParticleEffectOnEntityWithPos( ent, fxIndex, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, < 0, 0, 5 >, ZERO_VECTOR )
	}
}



void function ServerToClient_Hopscotch_MonsterShard_OnMoverCreated( entity mover )
{
	if ( !IsValid( mover ) )
		return

	entity clientModel = CreateClientSidePropDynamic( mover.GetOrigin(), mover.GetAngles(), HOPSCOTCH_MONSTER_SHARD_DEFAULT_MODEL )
	clientModel.EnableRenderAlways()
	clientModel.SetParent( mover )

	thread Hopscotch_MonsterShard_ClientTokenEffects_Thread( clientModel, mover )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____DEV_FUNCTIONS___________________________(){}
#endif













