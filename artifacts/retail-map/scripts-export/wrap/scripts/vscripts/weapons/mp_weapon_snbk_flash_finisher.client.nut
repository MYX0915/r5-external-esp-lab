






global function MpWeaponFlashFinisher_Init
global function FlashFinisher_IsEnabled
global function FlashFinisher_GetAbilityname
global function OnWeaponActivate_ability_flash_finisher
global function OnWeaponDeactivate_ability_flash_finisher
global function OnWeaponPrimaryAttack_ability_flash_finisher
global function OnWeaponAttemptOffhandSwitch_ability_flash_finisher









global function OnCreateClientOnlyModel_ability_flash_finisher
global function OnCreateClientPreviewFX_ability_flash_finisher
global function OnUpdateClientPreviewFX_ability_flash_finisher
global function OnDestroyClientPreviewFX_ability_flash_finisher
global function ServerToClient_FlashFinisher_StartClientFX
global function ServerToClient_FlashFinisher_ClearClientFX



const string FLASHFINISHER_ABILITY_NAME = "mp_weapon_snbk_flash_finisher"
const string DISABLE_JUMP_AND_GRAV_PLAYER_MOD = "disable_jump_and_gravity"
const string FLASHFINISHER_SKIN_NAME = "EventSkin"
const float STEP_HEIGHT = 24.1
const float MAX_DROP_DIST = 128.0


const asset VFX_FLASH_FINISHER_BODY_GLIDE_3P = $"P_snapback_powerup_body" 
const asset VFX_FLASH_FINISHER_BODY_FINISHER_3P = $"P_snapback_powerup_body_ult"
const asset FLASHFINISHER_GROUND_TARGET_FX = $"P_japan_demon_ult_preview" 
const asset FLASHFINISHER_PREFIRE_ON_BODY_FX = $"P_snapback_japan_demon_ult_init" 
const asset GLIDE_PATH_PREVIEW_FX = $"mdl/fx/abilities/fx_ability_overdrive_ult_previewarrow_w.rmdl"

const asset FLASH_FINISHER_SCREEN_SPACE_EFFECT = $"P_snapback_demon_Ult_SS"
const string FLASH_FINISHER_COLOR_CORRECTION = "materials/correction/snapback.raw_hdr"



const string SIG_FLASH_FINISHER_FLASHFORWARD_GLIDE_FINISH = "SNBKFlashFinisherGlideFinish"
const string SIG_FLASH_FINISHER_TARGET_FOUND = "SNBKFlashFinisherTargetFound"

const string SIG_DESTROY_CLIENT_FX = "FlashFinisher_DestroyClientPreviewFX"



const string SFX_FLASH_FINISHER_DASH_1P = "Snbk_JapanDemon_Ult_Flash_Dash_1p"
const string SFX_FLASH_FINISHER_DASH_3P = "Snbk_JapanDemon_Ult_Flash_Dash_3p"
const string SFX_FLASH_FINISHER_START_1P = "Snbk_JapanDemon_Ult_Flash_Activate_1p"
const string SFX_FLASH_FINISHER_START_3P = "Snbk_JapanDemon_Ult_Flash_Activate_3p"


const bool FLASH_FINISHER_DEBUG = true

const array<string> EXECUTION_FIGHTER_ABILITY_END_SIGNALS = [ "RisingFistAttackEnd", "EnergySphereAttackEnd", "MortarFireballDeactivate" ]

struct
{
	float glideSpeed = 500.0
	float glideAirSpeed = 400.0
	float glideDuration = 0.75
	int proxyPreviewCount = 7
	float proxyLength = 60.0
	float hitboxRange = 100.0
	float hitboxSearchDist = 30.0
	bool horizontalOnly = true
	float screenSpaceFadeInDuration = 0.25

	bool showScreenspaceFX = true
	float abilityMissRefundAmount = 0.8

	bool meleeIsCancelable = false

	bool preventEvoGainOnSuccess = true

	float droneExitDelay = 0.2

	
	float minPlayerFov = 70
	float maxPlayerFov = 110
	float camFollowDistanceAtMinFov = 100
	float camFollowDistanceAtMaxFov = 100
} tuning

struct ProxyLocationData
{
	vector pos
	int visibleCount = 0
}

struct PlayerVFX
{
	array<entity> bodyGlideFX
	entity bodyActiveFinisherFX

	int previewFX
	array<entity> minDistanceProxies
}

struct
{
	table< entity, PlayerVFX > playerVFX








		int colorCorrectionHandle = -1
		int screenSpaceEffectHandle = -1

} file

void function MpWeaponFlashFinisher_Init()
{
	if ( !FlashFinisher_IsEnabled() )
		return

	RegisterTuningStruct( "tuning", "snapback_flashfinisher_" )
	RegisterVariables()

	Remote_RegisterClientFunction( "ServerToClient_FlashFinisher_StartClientFX" )
	Remote_RegisterClientFunction( "ServerToClient_FlashFinisher_ClearClientFX" )
}

bool function FlashFinisher_IsEnabled()
{
	return GetCurrentPlaylistVarBool( "snbk_flashfinisher_is_enabled", false )
}

void function RegisterVariables()
{





		RegisterSignal( SIG_FLASH_FINISHER_FLASHFORWARD_GLIDE_FINISH )
		RegisterSignal( SIG_FLASH_FINISHER_TARGET_FOUND )

		PrecacheParticleSystem( VFX_FLASH_FINISHER_BODY_GLIDE_3P )
		PrecacheParticleSystem( VFX_FLASH_FINISHER_BODY_FINISHER_3P )
		PrecacheParticleSystem( FLASHFINISHER_GROUND_TARGET_FX )
		PrecacheParticleSystem( FLASHFINISHER_PREFIRE_ON_BODY_FX )

		PrecacheModel( GLIDE_PATH_PREVIEW_FX )
		PrecacheSkinName( FLASHFINISHER_SKIN_NAME )


		RegisterSignal( SIG_DESTROY_CLIENT_FX )
		PrecacheParticleSystem( FLASH_FINISHER_SCREEN_SPACE_EFFECT )
		file.colorCorrectionHandle = ColorCorrection_Register( FLASH_FINISHER_COLOR_CORRECTION )

}

string function FlashFinisher_GetAbilityname()
{
	return FLASHFINISHER_ABILITY_NAME
}














#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____WEAPON_FUNCTIONS___________________________(){}
#endif

void function OnWeaponActivate_ability_flash_finisher(entity weapon)
{
	entity owner = weapon.GetWeaponOwner()
	Assert( owner.IsPlayer() )

	if ( !( owner in file.playerVFX ) )
	{
		PlayerVFX vfx
		file.playerVFX[owner] <- vfx
	}








}

void function OnWeaponDeactivate_ability_flash_finisher(entity weapon)
{
	entity owner = weapon.GetWeaponOwner()
	Assert( owner.IsPlayer() )















		if ( owner != GetLocalViewPlayer() )
			return

		
		OnDestroyClientPreviewFX_ability_flash_finisher( weapon, owner )


}

bool function OnWeaponAttemptOffhandSwitch_ability_flash_finisher( entity weapon )
{
	if ( !FightersGear_CanPlayerPerformAbility( weapon.GetWeaponOwner(), weapon ) )
        return false

	return true
}

var function OnWeaponPrimaryAttack_ability_flash_finisher( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	return FlashFinisher_BeginFlashForward( weapon, attackParams )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____FINISHER____________________________(){}
#endif

var function FlashFinisher_BeginFlashForward( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()
	Assert( owner.IsPlayer(), "SnapBack - Flash Finisher, weapon owner is not a player." )


























	int ammoReq = weapon.GetAmmoPerShot()
	return ammoReq
}


vector function FlashFinisher_CalculateLaunchVelocity( entity player, bool horizontalOnly )
{
	vector eyeAngles = player.EyeAngles()

	if ( horizontalOnly )
	{
		eyeAngles.x = 0.0
	}

	vector launchFwd = AnglesToForward( eyeAngles )

	if ( horizontalOnly )
	{
		launchFwd.z = 0.0
		launchFwd = Normalize( launchFwd )
	}

	float speed = player.IsOnGround() ? tuning.glideSpeed : tuning.glideAirSpeed

	vector launchVelocity = launchFwd * speed

	if ( horizontalOnly )
	{
		launchVelocity.z = 0.0
	}

	return launchVelocity
}





























































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ___FX___________________________(){}
#endif






































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CLIENT_PREVIEW___________________________(){}
#endif



entity function FlashFinisher_CreateClientProxy()
{
	entity proxy = CreateClientSidePropDynamic( ZERO_VECTOR, ZERO_VECTOR, GLIDE_PATH_PREVIEW_FX )
	proxy.Show()

	return proxy
}

bool function ShouldHideAllDeployFx( entity player )
{
	if( player.IsZiplining() )
		return true

	if( player.Player_IsSkydiving() )
		return true

	if( player.IsMantling() )
		return true

	if( player.IsWallRunning() )
		return true

	return false
}

void function HideAllDeployFx( vector playerOrigin )
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	if ( !( player in file.playerVFX ) )
		return

	PlayerVFX vfx = file.playerVFX[player]

	foreach ( entity arrow in vfx.minDistanceProxies )
	{
		if ( IsValid( arrow ) )
			arrow.Hide()
	}

	if ( EffectDoesExist( vfx.previewFX ) )
	{
		for ( int cp = 4; cp <= 11; cp++ )
		{
			EffectSetControlPointVector( vfx.previewFX, cp, playerOrigin )
		}

		EffectSetControlPointVector( vfx.previewFX, 1, ZERO_VECTOR )
		EffectSetControlPointVector( vfx.previewFX, 2, ZERO_VECTOR )
		EffectSetControlPointVector( vfx.previewFX, 3, ZERO_VECTOR )
	}
}

void function OnCreateClientOnlyModel_ability_flash_finisher( entity weapon, entity model, bool validHighlight )
{
	model.Hide()
}

void function OnCreateClientPreviewFX_ability_flash_finisher( entity weapon, entity player )
{
	Signal( player, SIG_DESTROY_CLIENT_FX )
	thread FlashFinisher_StartClientProxyEffects_Thread( weapon, player )
}

void function FlashFinisher_StartClientProxyEffects_Thread( entity weapon, entity player )
{
	AssertIsNewThread()

	EndSignal( player, "OnDestroy", "OnDeath", "BleedOut_OnStartDying", SIG_DESTROY_CLIENT_FX )
	if ( IsValid( weapon ) )
	{
		EndSignal( weapon, "OnDestroy" )
	}

	int equippedSkin = player.GetSkin()
	int eventSkinIdx = player.GetSkinIndexByName( FLASHFINISHER_SKIN_NAME )

	while ( equippedSkin != eventSkinIdx ) 
	{
		wait 0.1
		equippedSkin = player.GetSkin()
	}

	if ( !( player in file.playerVFX ) )
	{
		PlayerVFX vfx
		file.playerVFX[player] <- vfx
	}

	if ( file.playerVFX[player].minDistanceProxies.len() > 0 )
	{
		foreach ( entity proxy in file.playerVFX[player].minDistanceProxies )
		{
			if ( IsValid( proxy ) )
				proxy.Destroy()
		}
		file.playerVFX[player].minDistanceProxies.clear()
	}

	for ( int i = 0; i < tuning.proxyPreviewCount; i++ )
	{
		entity proxy = FlashFinisher_CreateClientProxy()
		file.playerVFX[player].minDistanceProxies.append( proxy )
	}

	int pathFXID = GetParticleSystemIndex( FLASHFINISHER_GROUND_TARGET_FX )
	file.playerVFX[player].previewFX = StartParticleEffectOnEntity( player, pathFXID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetUpdateControlPointsImmediate( file.playerVFX[player].previewFX, true )
}

void function OnUpdateClientPreviewFX_ability_flash_finisher( entity weapon, entity player )
{
	if ( !IsValid( player ) )
		return

	if ( !IsValid( weapon ) )
		return

	if( ShouldHideAllDeployFx( player ) )
	{
		HideAllDeployFx( player.GetOrigin() )
		return
	}

	UpdateClientPreviewFX( player, weapon )
}

void function OnDestroyClientPreviewFX_ability_flash_finisher( entity weapon, entity player )
{
	if ( IsValid( player ) )
	{
		Signal( player, SIG_DESTROY_CLIENT_FX )
	}

	if ( !( player in file.playerVFX ) )
		return

	if ( EffectDoesExist( file.playerVFX[player].previewFX ) )
	{
		EffectStop( file.playerVFX[player].previewFX, false, true )
	}

	foreach ( entity proxy in file.playerVFX[player].minDistanceProxies )
	{
		if ( IsValid( proxy ) )
			proxy.Destroy()
	}

	file.playerVFX[player].minDistanceProxies.clear()
}

int function FlashFinisher_GetProxyCount()
{
	return tuning.proxyPreviewCount
}

void function UpdateClientPreviewFX( entity player, entity weapon )
{
	if ( !( player in file.playerVFX ) )
		return

	PlayerVFX vfx = file.playerVFX[player]

	if ( !EffectDoesExist( vfx.previewFX ) )
		return

	vector dir = FlattenNormalizeVec( weapon.GetAttackDirection() )
	if ( Length2D( dir ) <= 0.01 )
		dir = FlattenNormalizeVec( player.GetForwardVector() )

	array<entity> ignoreArray = [ player ]
	ProxyLocationData previewData = CreatePreview( vfx.minDistanceProxies, ignoreArray, player.GetOrigin(), dir )

	table<int, int> cpVisibilities
	for ( int cp = 4; cp <= 11; cp++ )
	{
		int indexMain = (cp - 4)
		if ( indexMain < previewData.visibleCount )
		{
			EffectSetControlPointVector( vfx.previewFX, cp, vfx.minDistanceProxies[indexMain].GetOrigin() )
			cpVisibilities[cp] <- 1
		}
		else
		{
			EffectSetControlPointVector( vfx.previewFX, cp, previewData.pos )
			cpVisibilities[cp] <- 0
		}
	}

	vector cp1_3Visibility = <cpVisibilities[4], cpVisibilities[5], cpVisibilities[6]>
	vector cp4_6Visibility = <cpVisibilities[7], cpVisibilities[8], cpVisibilities[9]>
	vector cp7_8Visibility = <cpVisibilities[10], cpVisibilities[11], 0>

	EffectSetControlPointVector( vfx.previewFX, 1, cp1_3Visibility )
	EffectSetControlPointVector( vfx.previewFX, 2, cp4_6Visibility )
	EffectSetControlPointVector( vfx.previewFX, 3, cp7_8Visibility )
}

ProxyLocationData function CreatePreview( array< entity > proxies, array< entity > ignoreArray, vector pos, vector dir )
{
	ProxyLocationData previewData

	dir = FlattenNormalizeVec( dir )

	int proxiesToShow = FlashFinisher_GetProxyCount()
	int previewStepCount = proxiesToShow > 0 ? proxiesToShow : 1

	vector currentPos = pos

	TraceResults initGroundTrace = TraceLine( pos + <0, 0, STEP_HEIGHT>, pos - <0, 0, MAX_DROP_DIST>, ignoreArray, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_PLAYER_MOVEMENT )
	if ( initGroundTrace.fraction < 1.0 )
		currentPos = initGroundTrace.endPos

	previewData.pos = currentPos + dir * ( tuning.proxyLength * float( previewStepCount ) )

	bool blocked = false

	for ( int i = 0; i < proxies.len(); i++ )
	{
		if ( i >= proxiesToShow || blocked )
		{
			proxies[i].Hide()
			continue
		}

		vector horizontalTarget = currentPos + dir * tuning.proxyLength

		vector lineStartElevated = currentPos + <0, 0, STEP_HEIGHT>
		vector targetElevated = horizontalTarget + <0, 0, STEP_HEIGHT>

		TraceResults wallTrace = TraceLine( lineStartElevated, targetElevated, ignoreArray, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_PLAYER_MOVEMENT )

		if ( wallTrace.fraction < 1.0 )
		{
			blocked = true
			previewData.pos = wallTrace.endPos
			proxies[i].Hide()
			continue
		}

		TraceResults groundTrace = TraceLine( targetElevated, horizontalTarget - <0, 0, MAX_DROP_DIST>, ignoreArray, TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_PLAYER_MOVEMENT )

		vector nextPos = horizontalTarget
		if ( groundTrace.fraction < 1.0 )
		{
			nextPos = groundTrace.endPos
		}

		if ( nextPos.z < pos.z )
		{
			nextPos.z = pos.z
		}

		vector proxyPos = ( currentPos + nextPos ) * 0.5
		vector segmentDir = Normalize( nextPos - currentPos )
		if ( Length2D( segmentDir ) <= FLT_EPSILON )
			segmentDir = dir

		vector angles = VectorToAngles( segmentDir )
		angles = RotateAnglesAboutAxis( angles, UP_VECTOR, 90 )

		proxies[i].SetOrigin( proxyPos )
		proxies[i].SetAngles( angles )
		proxies[i].SetModel( proxies[i].e.baseModel )
		proxies[i].Show()

		previewData.visibleCount++
		previewData.pos = nextPos
		currentPos = nextPos
	}

	return previewData
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CLIENT_FINISHER_FX___________________________(){}
#endif


void function ServerToClient_FlashFinisher_StartClientFX()
{
	entity player = GetLocalViewPlayer()

	if ( !IsValid( player ) || IsSpectating() )
		return

	entity cockpit = player.GetCockpit()

	if ( IsValid( cockpit ) )
	{
		if ( !EffectDoesExist( file.screenSpaceEffectHandle ) )
		{
			file.screenSpaceEffectHandle = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( FLASH_FINISHER_SCREEN_SPACE_EFFECT ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
			EffectSetIsWithCockpit( file.screenSpaceEffectHandle, true )
			ColorCorrection_SetExclusive( file.colorCorrectionHandle, true )
			thread Client_LerpColorCorrection_Thread()
		}
	}
}



void function ServerToClient_FlashFinisher_ClearClientFX()
{
	entity player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return

	if ( EffectDoesExist( file.screenSpaceEffectHandle ) )
	{
		EffectStop( file.screenSpaceEffectHandle, true, false )
	}

	file.screenSpaceEffectHandle = -1

	ColorCorrection_SetExclusive( file.colorCorrectionHandle, false )
	ColorCorrection_SetWeight( file.colorCorrectionHandle, 0.0 )
}



void function Client_LerpColorCorrection_Thread()
{
	AssertIsNewThread()

	float startTime = Time()
	float endTime = startTime + tuning.screenSpaceFadeInDuration

	while ( Time() <= endTime )
	{
		WaitFrame()
		float weight = GraphCapped( Time(), startTime, endTime, 0.0, 1.0 )
		ColorCorrection_SetWeight( file.colorCorrectionHandle, weight )
	}

	ColorCorrection_SetWeight( file.colorCorrectionHandle, 1.0 )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif



























































































