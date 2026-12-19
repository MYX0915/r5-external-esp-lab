global function MpWeaponSonarDart_Init

global function OnWeaponActivate_SonarDart
global function OnWeaponDeactivate_SonarDart
global function OnWeaponTossCancel_weapon_SonarDart
global function OnWeaponTossReleaseAnimEvent_weapon_SonarDart
global function OnProjectileCollision_weapon_SonarDart

#if DEV
global function SetSparrowDebugEnabled
global function GetSparrowDebugEnabled
#endif








global function OnClientAnimEvent_SoanrDart
global function SonarDart_GetFullScanDuration



const asset SONAR_TRAP_MODEL		 			= $"mdl/props/sparrow_ult_arrow/w_sparrow_tact.rmdl"
global const string SONAR_DART_SCRIPT_NAME = "sonar_dart"


const asset PREVIEW_SCAN_RADIUS_FX = $"P_sprw_tac_goober_edge"        		
const asset BLINKING_LIGHT = $"p_sprw_tact_dart_glow" 				
const asset BLINKING_LIGHT_FRIENDLY = $"p_sprw_tact_dart_glow_friendly"		
const string SPARROW_TRAP_LOOP_SFX = "Sparrow_Tac_Scanner_Armed_Idle_Loop"

const asset SONAR_TRAP_DESTROY_FX = $"P_sprw_tac_goober_exp"						
const asset BLACK_MARKET_WARP_BEAM_FX = $"P_sprw_tact_target_MDL"				
const asset SCAN_MARKER_AR_FX = $"P_sprw_tact_target_MDL_spawn"
const asset SCAN_EFFECT = $"P_sprw_tac_nme_trail"							
const asset AREA_SCAN_FX = $"P_sprw_tac_trap_activate"						
const asset IMPACT_TELL_EFFECT = $"P_sprw_tac_trap_init"					
const asset IMPACT_ARCO_TAC = $"P_sprw_tac_impact"
const asset ARROW_ZONE_PREVIEW_FX = $"P_sprw_tactical_AR_Radius"
const asset ARROW_ZONE_PREARM_FX = $"P_sprw_tactical_arming_UI"
const asset ARROW_ZONE_BEACON_FX = $"P_sprw_tactical_scan"						
const asset SCANNED_TARGET_RETICLE = $"P_sprw_tact_target_reticle"
const asset ON_SCREEN_SCAN_INDICATOR_FX = $"P_sprw_tact_indicator_cp10" 
const asset ON_SCREEN_BRACKET_FX = $"P_sprw_tact_indicator_MDL_FP" 
const asset HUNT_MODE_ACTIVATION_SCREEN_FX =  $"P_foa_disrupt_screen_CP"


const string SONAR_DART_FIRE_SCREEN_SHAKE = "sparrow_tact_screen_shake"
const asset HIT_BY_TRAP_TRIGGERED_ICON = $"rui/hud/tactical_icons/tactical_sparrow"
const asset TRAP_DESTROYED_ICON = $"rui/hud/tactical_icons/tactical_sparrow_destroyed"
const float SHAKE_AMPLITUDE = 2.0
const float SHAKE_FREQUENCY = 10.0
const float SHAKE_DURATION = 0.2
const vector SHAKE_DIRECTION = < 0.0, 0.0, 1.0 >

const vector SCAN_START_EFFECT_COLOR = <155, 0, 0>
const float SCAN_START_EFFECT_SIZE = 768.0

const vector SPARROW_FRIENDLY_COLOR = < 48, 180, 255 >
const vector SPARROW_ENEMY_COLOR = < 155, 0, 0 >

global const string SONAR_DART_ACTIVE_TRAP_NETVAR = "sonar_dart_active_trap"

struct
{
	float sonarDartRadius = 650
	int sonarDartMaxInWorld = 5
	float sonarDartArmTime = 2.0
	int sonarDartHealth = 10
	float sonarDartTimeToFullScan = 3.0
	float sonarDartFullScanDuration = 12.0
	float beaconScanRadius = 300
	int sonarDartMaxInWorldModifier = 1
} tuning

struct
{
#if DEV
		bool debugEnabled = false
#endif




}file

void function MpWeaponSonarDart_Init()
{
	PrecacheParticleSystem( PREVIEW_SCAN_RADIUS_FX )
	PrecacheParticleSystem( SONAR_TRAP_DESTROY_FX )
	PrecacheParticleSystem( AREA_SCAN_FX )
	PrecacheParticleSystem( BLACK_MARKET_WARP_BEAM_FX )
	PrecacheParticleSystem( HUNT_MODE_ACTIVATION_SCREEN_FX )
	PrecacheParticleSystem( SCAN_EFFECT )
	PrecacheParticleSystem( BLINKING_LIGHT )
	PrecacheParticleSystem( BLINKING_LIGHT_FRIENDLY )
	PrecacheParticleSystem( IMPACT_TELL_EFFECT )
	PrecacheParticleSystem( ARROW_ZONE_PREVIEW_FX )
	PrecacheParticleSystem( ARROW_ZONE_PREARM_FX )
	PrecacheParticleSystem( ON_SCREEN_SCAN_INDICATOR_FX )
	PrecacheParticleSystem( SCANNED_TARGET_RETICLE )
	PrecacheParticleSystem( SCAN_MARKER_AR_FX )
	PrecacheParticleSystem( ON_SCREEN_BRACKET_FX )
	PrecacheParticleSystem( ARROW_ZONE_BEACON_FX )

	PrecacheScriptString( SONAR_DART_SCRIPT_NAME )

	PrecacheModel( SONAR_TRAP_MODEL )

	RegisterTuningStruct( "tuning", "sparrow_sonar_dart_" )

	RegisterNetworkedVariable( SONAR_DART_ACTIVE_TRAP_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_ENTITY )

	RegisterSignal( "DestroySonarDart" )
	RegisterSignal( "StopScan" )
	RegisterSignal( "StopTracking" )
	RegisterSignal( "StopTrackingClient" )
	RegisterSignal( "SonarDart_EndPreview" )
	RegisterSignal( "SonarDartPreScan" )
	RegisterSignal( "EndEffects" )


	RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.SONAR_DART, MINIMAP_OBJECT_RUI, MinimapPackage_SonarDart, FULLMAP_OBJECT_RUI, MinimapPackage_SonarDart )
	AddScriptNameCreateCallback( SONAR_DART_SCRIPT_NAME, AddBowUltThreatIndicator )





}

#if DEV
void function SetSparrowDebugEnabled( bool enable = false )
{
	if( enable )
		file.debugEnabled = true
	else
		file.debugEnabled = false
}

bool function GetSparrowDebugEnabled()
{
	if( file.debugEnabled )
		return true

	return false
}
#endif





var function OnWeaponTossCancel_weapon_SonarDart( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetOwner()

	return 0
}

var function OnWeaponTossReleaseAnimEvent_weapon_SonarDart( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetOwner()

	var result = SonarDart_FireProjectile( weapon, attackParams )





	return result
}

int function SonarDart_FireProjectile( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )
	bool projectilePredicted      = PROJECTILE_PREDICTED
	bool projectileLagCompensated = PROJECTILE_LAG_COMPENSATED







	entity grenade     = Grenade_Launch( weapon, attackParams.pos, (attackParams.dir), projectilePredicted, projectileLagCompensated, weapon.GetWeaponDamageFlags(), ZERO_VECTOR )
	entity weaponOwner = weapon.GetWeaponOwner()
	weaponOwner.Signal( "ThrowGrenade" )

	PlayerUsedOffhand( weaponOwner, weapon, true, grenade )

	if ( IsValid( grenade ) )
	{
		grenade.proj.savedDir = weaponOwner.GetViewForward()
		grenade.proj.savedOrigin = grenade.GetOrigin()
	}








	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function OnWeaponActivate_SonarDart( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	bool serverOrPredicted = IsServer() || (InPrediction() && IsFirstTimePredicted())
	if( serverOrPredicted )
	{
		entity ultimateWeapon = ownerPlayer.GetOffhandWeapon( eOffhandInv.ULTIMATE )
		ultimateWeapon.Holster()
	}


		thread ShowRadiusPreview( weapon )

}
void function OnWeaponDeactivate_SonarDart( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )


		weapon.Signal( "SonarDart_EndPreview" )

		if ( !InPrediction() ) 
			return





}

void function OnProjectileCollision_weapon_SonarDart( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{
	bool isBounceTarget = ( hitEnt.IsPlayer() || hitEnt.IsNPC() )
	entity hitEntParent = hitEnt.GetParent()
	if ( IsValid( hitEntParent ) )
		isBounceTarget = isBounceTarget || hitEntParent.IsPlayer() || hitEntParent.IsNPC()





















































	projectile.SetVelocity( <0, 0, 0> )
	projectile.StopPhysics()

}


































































































float function SonarDart_UpgradedRadiusScaler()
{
	return GetCurrentPlaylistVarFloat( "passive_upgrade_arco_tact_radius_scaler", 1.3 )
}

float function SonarDart_GetRadius( entity player )
{
	float result = tuning.sonarDartRadius

	if( PlayerHasPassive( player, ePassives.PAS_TAC_UPGRADE_ONE ) )
	{
		result *= SonarDart_UpgradedRadiusScaler()
	}

	return result
}









































































































































































































































































































































































































































































































































































































































































void function MinimapPackage_SonarDart( entity ent, var rui )
{
	RuiSetImage( rui, "defaultIcon", $"rui/hud/tactical_icons/tactical_sparrow" )
	RuiSetImage( rui, "clampedDefaultIcon", $"rui/hud/tactical_icons/tactical_sparrow" )
	RuiSetBool( rui, "useTeamColor", false )
	RuiSetFloat( rui, "iconBlend", 0.0 )
}

void function ShowRadiusPreview( entity weapon )
{
	EndSignal( weapon, "SonarDart_EndPreview" )
	EndSignal( weapon, "OnDestroy" )

	entity localClientPlayer = GetLocalClientPlayer()

	entity player = weapon.GetOwner()

	if( player != localClientPlayer )
		return

	wait 0.2

	int radiusFxHandle, beaconFxHandle
	entity effectProp
	if ( IsValid( weapon ) )
	{
		effectProp = CreateClientSidePropDynamic( weapon.GetOrigin(), <0,0,90>, $"mdl/dev/empty_model.rmdl" )

		radiusFxHandle = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( ARROW_ZONE_PREVIEW_FX ), <0, 0, 0>, <0, 0, 0> )
		beaconFxHandle = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( ARROW_ZONE_BEACON_FX ), <0, 0, 0>, <0, 0, 0> )

		EffectSetControlPointVector( radiusFxHandle, 3, < SonarDart_GetRadius(player), 0,0> )
		EffectSetControlPointVector( beaconFxHandle, 0, weapon.GetOrigin() )
		EffectSetControlPointVector( beaconFxHandle, 1, weapon.GetOrigin() )
	}

	OnThreadEnd(
		function() : ( radiusFxHandle, beaconFxHandle )
		{
			if ( radiusFxHandle != -1 )
				EffectStop( radiusFxHandle, false, true )

			if ( beaconFxHandle != -1 )
				EffectStop( beaconFxHandle, false, true )
		}
	)

	while( IsValid( radiusFxHandle ) )
	{
		vector dropPosition = weapon.GetMostRecentGrenadeImpactPos()
		EffectSetControlPointVector( radiusFxHandle, 0, dropPosition )
		EffectSetControlPointVector( beaconFxHandle, 1, dropPosition )

		entity ornull nearestBeacon = BeaconScanEnemy_GetNearestBeaconWithinRange( dropPosition, ( tuning.beaconScanRadius - 5 ), player )	
		if ( nearestBeacon )
		{
			expect entity( nearestBeacon )
			EffectSetControlPointVector( beaconFxHandle, 0, nearestBeacon.GetOrigin() + <0, 0, 55> )
		}
		else
		{
			EffectSetControlPointVector( beaconFxHandle, 0, dropPosition  )	
		}

		WaitFrame()
	}
}

void function AddBowUltThreatIndicator( entity prop )
{
	entity player = GetLocalViewPlayer()
	if( prop.GetTeam() == player.GetTeam() )
		return

	thread TetherDirectionalEffect_Thread( player, prop )
}

void function TetherDirectionalEffect_Thread( entity player, entity prop )
{
	prop.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath", "OnDestroy" )

	PassByReferenceInt tetherFx
	tetherFx.value = -1
	int tetherFxId = GetParticleSystemIndex( ON_SCREEN_SCAN_INDICATOR_FX )
	float radiusSqr = SonarDart_GetRadius( player ) * SonarDart_GetRadius( player )


	PassByReferenceInt onScreenBracketsFx
	onScreenBracketsFx.value = -1
	int onScreenBracketFxId = GetParticleSystemIndex( ON_SCREEN_BRACKET_FX )

	OnThreadEnd(
		function() : ( tetherFx, onScreenBracketsFx )
		{
			if( tetherFx.value > -1 )
			{
				EffectStop( tetherFx.value, true, true )
			}

			if( onScreenBracketsFx.value > -1 )
			{
				EffectStop( onScreenBracketsFx.value, false, true )
			}
		}
	)

	float i = 0
	while ( true )
	{
		entity activeTrap 	= player.GetPlayerNetEnt( SONAR_DART_ACTIVE_TRAP_NETVAR )

		bool shouldShowIndicator = DistanceSqr( player.GetOrigin(), prop.GetOrigin() ) < radiusSqr && SparrowAbility_HasLOSToPlayer( prop, player, "BOX_POINT", tuning.sonarDartRadius ) && StatusEffect_HasSeverity( player, eStatusEffect.hit_by_sonar_dart ) && activeTrap == prop
		if( shouldShowIndicator )
		{
			if( tetherFx.value == -1 )
			{
				tetherFx.value = StartParticleEffectOnEntity( player, tetherFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
			}

			if( onScreenBracketsFx.value == -1 )
			{
				onScreenBracketsFx.value = StartParticleEffectOnEntity( player, onScreenBracketFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
				EffectSetControlPointVector( onScreenBracketsFx.value, 1, SPARROW_ENEMY_COLOR )
			}

			vector playerToTether = prop.GetOrigin() - player.GetOrigin()
			vector playerToTetherAngles = VectorToAngles( FlattenVec( playerToTether ) )
			playerToTetherAngles -= <0, 180.0, 0>

			vector eyeAngles = player.EyeAngles()
			eyeAngles = FlattenAngles( eyeAngles )

			vector fxAngle = playerToTetherAngles - eyeAngles + <0, 90, 0>
			fxAngle.y = AngleNormalize( fxAngle.y )
			if ( fabs( fxAngle.y + 90.0 ) < 70.0 )
				fxAngle.y = fxAngle.y > -90.0 ? -20.0 : -160.0

			EffectSetControlPointAngles( tetherFx.value, 10, fxAngle )
			EffectSetControlPointVector( tetherFx.value, 4, prop.GetOrigin() )
			EffectSetControlPointVector( tetherFx.value, 1, <255,0,0> )
		}
		else if( tetherFx.value != -1 )
		{
			EffectStop( tetherFx.value, true, true )
			tetherFx.value = -1
		}
		else if( onScreenBracketsFx.value != -1 )
		{
			EffectStop( onScreenBracketsFx.value, false, true )
			onScreenBracketsFx.value = -1
		}
		WaitFrame()
	}
}

void function OnClientAnimEvent_SoanrDart( entity weapon, string name )
{
	if ( !IsValid( weapon ) )
		return

	if ( name == SONAR_DART_FIRE_SCREEN_SHAKE )
		ClientScreenShake( SHAKE_AMPLITUDE, SHAKE_FREQUENCY, SHAKE_DURATION, SHAKE_DIRECTION )
}

float function SonarDart_GetFullScanDuration()
{
	return tuning.sonarDartFullScanDuration
}

