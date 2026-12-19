
global function SNBK_Fighter_Select_Token_Init
global function FighterSelectToken_IsEnabled


global function FighterSelectToken_PickupAnnoucement
global function ServerToClient_FighterSelectToken_OnTokenDissolve


#if DEV



#endif


global const string SNBK_FIGHTER_SELECT_TOKEN_SCRIPT_REF = "mp_pickup_snbk_fighter_select_token"
global const string SNBK_FIGHTER_SELECT_TOKEN_REF = "snapback_fighter_select_token"
global const string SIG_FIGHTER_SELECT_TOKEN_STOP_EFFECTS = "FighterSelectToken_StopEffects"
const float TOKEN_DISSOLVE_WAIT_TIME = 0.5


const asset SNBK_FIGHTER_SELECT_TOKEN_MODEL = $"mdl/props/fighter_coins_common/fighter_coins_common.rmdl" 

const asset FIGHTER_SELECT_TOKEN_SPAWN_FX = $"P_snapback_coin_appear_3p" 
const asset FIGHTER_SELECT_TOKEN_DISSOLVE_FX = $"P_snapback_coin_dissolve"
const asset TOKEN_PICKUP_WORLD_FX = $"P_snapback_coin_pickup_3p" 
const vector TOKEN_FX_COLOR = <255, 56, 56>


const string SFX_FIGHTER_SELECT_TOKEN_DROP = "RespawnToken_Spawn"
const string SFX_FIGHTER_SELECT_TOKEN_LOOP = "RespawnToken_Loop"
const string SFX_FIGHTER_SELECT_TOKEN_DESPAWN = "RespawnToken_Despawn"
const string SFX_FIGHTER_SELECT_TOKEN_PICKUP = "Snbk_UI_TokenCollected_1p"

struct
{
	bool destroyTokensAfterLifetime = true
	float playerToTokenDespawnDistance = 400.0
	float tokenDespawnCheckInterval = 5.0
	float dissolveDistanceRadius = 250.0
	float waitBeforeDestroy = 0.5
	float tokenLifetime = 60.0

	float timeToWaitBeforeBob = 0.5
	float timeToFallForDestroy = 10.0

	vector tokenSpawnFXOffset = < 0, 0, 5 >
	vector tokenPickupFXOffset = < 0, 0, -10 >
}
tuning

void function SNBK_Fighter_Select_Token_Init()
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() || !FighterSelectToken_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( SNBK_FIGHTER_SELECT_TOKEN_REF )
		return
	}

	RegisterTuningStruct( "tuning", "snapback_fighter_select_token_" )

	RegisterCustomItemPickupAction( SNBK_FIGHTER_SELECT_TOKEN_REF, FighterSelectToken_ItemPickup )







		AddCreateCallback( "prop_survival", FighterSelectToken_OnTokenCreated )
		RegisterSignal( SIG_FIGHTER_SELECT_TOKEN_STOP_EFFECTS )


	PrecacheParticleSystem( FIGHTER_SELECT_TOKEN_SPAWN_FX )
	PrecacheParticleSystem( FIGHTER_SELECT_TOKEN_DISSOLVE_FX )
	PrecacheParticleSystem( TOKEN_PICKUP_WORLD_FX )

	Remote_RegisterClientFunction( "FighterSelectToken_PickupAnnoucement", "entity", "vector", -FLT_MAX, FLT_MAX, 32 )
	Remote_RegisterClientFunction( "ServerToClient_FighterSelectToken_OnTokenDissolve", "entity" )
}

bool function FighterSelectToken_IsValidRef( string ref )
{
	return ref == SNBK_FIGHTER_SELECT_TOKEN_REF
}

bool function FighterSelectToken_IsEnabled()
{
	return GetCurrentPlaylistVarBool( "snapback_fighter_select_token_enabled", false )
}

bool function FighterSelectToken_ItemPickup( entity pickup, entity player, int pickupFlags, entity deathBox, int ornull desiredCount, LootData data )
{










	return true
}

bool function IsFiringRangeMap()
{
	return GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_FIRING_RANGE )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif

void function FighterSelectToken_OnLootSpawn( entity ent, LootData data, int count )
{
	if ( !IsValid( ent ) )
		return

	if ( !FighterSelectToken_IsValidRef( data.ref ) )
		return

	ent.SetScriptName( SNBK_FIGHTER_SELECT_TOKEN_REF )



























}










































































void function FighterSelectToken_PickupAnnoucement( entity player, vector pickupLocation )
{
	
	if (player == GetLocalViewPlayer())
	{
		
		int fxIndex = GetParticleSystemIndex( TOKEN_PICKUP_WORLD_FX )
		int fxHandle = StartParticleEffectInWorldWithHandle( fxIndex, pickupLocation + tuning.tokenPickupFXOffset, ZERO_VECTOR )
		EffectSetControlPointVector( fxHandle, 1, TOKEN_FX_COLOR )
	}
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____TOKEN_MANAGEMENT___________________________(){}
#endif


void function FighterSelectToken_OnTokenCreated( entity ent )
{
	LootData data = SURVIVAL_Loot_GetLootDataByIndex( ent.GetSurvivalInt() )
	if ( !FighterSelectToken_IsValidRef( data.ref ) )
		return

	thread FighterSelectToken_ClientTokenEffects_Thread( ent )
}



void function FighterSelectToken_ClientTokenEffects_Thread( entity ent )
{
	if ( !IsValid( ent ) )
		return

	ent.StartFloatAndSpin()

	EndSignal( ent, "OnDestroy", SIG_FIGHTER_SELECT_TOKEN_STOP_EFFECTS )
	entity fxSpawnEntity = ent
	entity parentEnt = ent.GetParent()
	if ( IsValid( parentEnt ) )
	{
		fxSpawnEntity = parentEnt
	}

	int spawnFXID = GetParticleSystemIndex( FIGHTER_SELECT_TOKEN_SPAWN_FX )
	int spawnFXHandle = StartParticleEffectOnEntityWithPos( fxSpawnEntity, spawnFXID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, tuning.tokenSpawnFXOffset, ZERO_VECTOR )
	EffectSetControlPointVector( spawnFXHandle, 1, TOKEN_FX_COLOR )

	OnThreadEnd(
		function() : ( spawnFXHandle )
		{
			CleanupFXHandle( spawnFXHandle, false, true )
		})

	WaitForever()
}



void function ServerToClient_FighterSelectToken_OnTokenDissolve( entity ent )
{
	if ( IsValid( ent ) )
	{
		ent.Signal( SIG_FIGHTER_SELECT_TOKEN_STOP_EFFECTS )

		int fxIndex = GetParticleSystemIndex( FIGHTER_SELECT_TOKEN_DISSOLVE_FX )
		StartParticleEffectOnEntityWithPos( ent, fxIndex, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, tuning.tokenSpawnFXOffset, ZERO_VECTOR )
	}
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____DEV_FUNCTIONS___________________________(){}
#endif

#if DEV

















#endif
