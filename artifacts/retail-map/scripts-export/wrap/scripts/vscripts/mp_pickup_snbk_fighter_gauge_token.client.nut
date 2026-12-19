
global function SNBK_Fighter_Gauge_Token_Init


global function FighterGaugeToken_PickupAnnoucement


#if DEV



#endif


global const string SNBK_FIGHTER_GAUGE_TOKEN_SCRIPT_REF = "mp_pickup_snbk_fighter_gauge_token"
global const string SNBK_FIGHTER_GAUGE_TOKEN_REF = "snapback_fighter_gauge_token"
const float TOKEN_DISSOLVE_WAIT_TIME = 0.5
const float WAIT_FOR_NEXT_TOKEN_SPAWN = 0.5
const vector LOOTBIN_TOKEN_SPAWN_OFFSET = <0, 0, 40>


const asset SNBK_FIGHTER_GAUGE_DEFAULT_TOKEN_MODEL = $"mdl/props/fighter_gear_coin_01/fighter_gear_coin_01.rmdl"


const asset FIGHTER_GAUGE_TOKEN_SPAWN_FX = $"P_snapback_coin_appear_3p" 
const asset FIGHTER_GAUGE_TOKEN_DISSOLVE_FX = $"P_snapback_coin_dissolve"
const asset TOKEN_PICKUP_WORLD_FX = $"P_snapback_coin_pickup_3p" 
const vector TOKEN_FX_COLOR = <220, 200, 15>


const asset RUI_DRIVE_GAUGE_NOTIFICATION = $"ui/drivegauge_notification.rpak"
const asset RUI_NOTIFICATION_TOKEN_IMAGE = $"rui/hud/wildcard_huds/snapback/loot_coin_notification_snapback"
const float DRIVE_GAUGE_NOTIFICATION_DURATION = 2.1



const string SFX_FIGHTER_GAUGE_TOKEN_DROP = "RespawnToken_Spawn"
const string SFX_FIGHTER_GAUGE_TOKEN_LOOP = "RespawnToken_Loop"
const string SFX_FIGHTER_GAUGE_TOKEN_DESPAWN = "RespawnToken_Despawn"
const string SFX_FIGHTER_GAUGE_TOKEN_PICKUP = "Snbk_UI_TokenCollected_1p"

struct
{
	bool dropTokenOnPlayerDeath = true
	bool destroyTokensAfterLifetime = true
	float playerToTokenDespawnDistance = 400.0
	float tokenDespawnCheckInterval = 5.0
	float waitBeforeDestroy = 0.5
	float autoDestroyAfterTime = 180.0

	int segmentsToFill = 1

	bool spawnInLootbins = true
	float tokenSpawnWaitTime = 1.1
	float waitNextTokenTime = 0.5
	float basicBinTokenSpawnChance = 0.33
	float goldBinTokenSpawnChance = 0.66
	float mythicBinTokenSpawnChance = 1.0
	int tokensSpawnedFromBasicBin = 1
	int tokensSpawnedFromGoldBin = 2
	int tokensSpawnedFromMythicBin = 3

	vector tokenSpawnFXOffset = < 0, 0, 5 >
	vector tokenPickupFXOffset = < 0, 0, -10 >
}
tuning

struct
{

		var notificationRui
		int tokenPickupCount = 0

} file

void function SNBK_Fighter_Gauge_Token_Init()
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( SNBK_FIGHTER_GAUGE_TOKEN_REF )
		return
	}

	RegisterTuningStruct( "tuning", "snapback_fighter_gauge_token_" )

	RegisterCustomItemPickupAction( SNBK_FIGHTER_GAUGE_TOKEN_REF, FighterGaugeToken_ItemPickup )








	PrecacheModel( SNBK_FIGHTER_GAUGE_DEFAULT_TOKEN_MODEL)


		AddCreateCallback( "prop_survival", FighterGaugeToken_OnTokenCreated )
		RegisterSignal( "FighterGaugeToken_NotificationRestart" )


	PrecacheParticleSystem( FIGHTER_GAUGE_TOKEN_SPAWN_FX )
	PrecacheParticleSystem( FIGHTER_GAUGE_TOKEN_DISSOLVE_FX )
	PrecacheParticleSystem( TOKEN_PICKUP_WORLD_FX )

	Remote_RegisterClientFunction( "FighterGaugeToken_PickupAnnoucement", "entity", "vector", -FLT_MAX, FLT_MAX, 32 )
}

bool function FighterGaugeToken_IsValidRef( string ref )
{
	return ref == SNBK_FIGHTER_GAUGE_TOKEN_REF
}

bool function FighterGaugeToken_ItemPickup( entity pickup, entity player, int pickupFlags, entity deathBox, int ornull desiredCount, LootData data )
{
	if ( !IsValidPlayer( player ) || !FighterGaugeToken_IsValidRef( data.ref ) )
		return false









	return true
}




































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif
















































































































void function FighterGaugeToken_PickupAnnoucement( entity player, vector pickupLocation )
{
	
	if (player == GetLocalViewPlayer())
	{
		
		int fxIndex = GetParticleSystemIndex( TOKEN_PICKUP_WORLD_FX )
		int fxHandle = StartParticleEffectInWorldWithHandle( fxIndex, pickupLocation + tuning.tokenPickupFXOffset, ZERO_VECTOR )
		EffectSetControlPointVector( fxHandle, 1, TOKEN_FX_COLOR )

		
		thread FighterGaugeToken_ShowNotification( player )
	}
}



void function FighterGaugeToken_ShowNotification( entity player )
{
	file.tokenPickupCount++

	
	if ( file.notificationRui != null )
	{
		RuiSetString( file.notificationRui, "tokenCountText", Localize( "#PLUS_N", string( file.tokenPickupCount ) ) )
		RuiSetGameTime( file.notificationRui, "updateTime", Time() )
		Signal( player, "FighterGaugeToken_NotificationRestart" )
		return
	}

	EndSignal( player, "OnDeath", "OnDestroy" )

	file.notificationRui = CreateCockpitPostFXRui( RUI_DRIVE_GAUGE_NOTIFICATION, HUD_Z_BASE )
	RuiSetBool( file.notificationRui, "isVisible", true )
	RuiSetAsset( file.notificationRui, "tokenImage", RUI_NOTIFICATION_TOKEN_IMAGE )
	RuiSetString( file.notificationRui, "tokenCountText", Localize( "#PLUS_N", string( file.tokenPickupCount ) ) )
	RuiSetGameTime( file.notificationRui, "startTime", Time() )

	OnThreadEnd(
		function() : ()
		{
			if ( file.notificationRui != null )
			{
				RuiDestroyIfAlive( file.notificationRui )
				file.notificationRui = null
			}
			file.tokenPickupCount = 0
		}
	)

	
	while ( true )
	{
		table ornull result = WaitSignalTimeout( player, DRIVE_GAUGE_NOTIFICATION_DURATION, "FighterGaugeToken_NotificationRestart" )
		if ( result == null )
			break
	}
}





















































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____TOKEN_MANAGEMENT___________________________(){}
#endif


void function FighterGaugeToken_OnTokenCreated( entity ent )
{
	LootData data = SURVIVAL_Loot_GetLootDataByIndex( ent.GetSurvivalInt() )
	if ( !FighterGaugeToken_IsValidRef( data.ref ) )
		return

	thread OnTokenCreated_Thread( ent )
}



void function OnTokenCreated_Thread( entity ent )
{
	AssertIsNewThread()

	ent.StartFloatAndSpin()

	EndSignal( ent, "OnDestroy" )

	int spawnFXID = GetParticleSystemIndex( FIGHTER_GAUGE_TOKEN_SPAWN_FX )
	int spawnFXHandle = StartParticleEffectOnEntityWithPos( ent, spawnFXID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, tuning.tokenSpawnFXOffset, ZERO_VECTOR )
	EffectSetControlPointVector( spawnFXHandle, 1, TOKEN_FX_COLOR )

	OnThreadEnd(
		function() : ( spawnFXHandle, ent )
		{
			if ( EffectDoesExist( spawnFXHandle ) )
			{
				EffectStop( spawnFXHandle, false, true )
			}

			if ( IsValid( ent ) && ent.IsDissolving() )
			{
				int fxIndex = GetParticleSystemIndex( FIGHTER_GAUGE_TOKEN_DISSOLVE_FX )
				StartParticleEffectOnEntityWithPos( ent, fxIndex, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, tuning.tokenSpawnFXOffset, ZERO_VECTOR )
			}
		}
	)

	int currentSkin = 0
	while ( !ent.IsDissolving() )
	{
		string ref = Snapback_FightersGear_GetEquippedFighterGearLootRef( GetLocalViewPlayer() )
		if ( ref != "")
		{
			int newSkin = GetSkinIndexForFighterGear( ref )

			if ( currentSkin != newSkin)
			{
				currentSkin = newSkin

				if ( currentSkin == 0 )
				{
					ent.ClearClientSkinOverride()
				}
				else
				{
					ent.SetClientSkinOverride( currentSkin )
				}
			}
		}
		WaitFrame()
	}
}



int function GetSkinIndexForFighterGear( string fighterGearRef )
{
	switch ( fighterGearRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return 1
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return 2
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return 0
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return 3
	}

	Assert( false, "unhandled fighter")

	return 0
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____DEV_FUNCTIONS___________________________(){}
#endif

#if DEV











#endif
