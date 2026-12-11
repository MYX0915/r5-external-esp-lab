global function SniperUlt_Init
global function SniperUlt_OnWeaponActivate
global function SniperUlt_OnWeaponDeactivate
global function SniperUlt_OnWeaponPrimaryAttack
global function SniperUlt_OnWeaponAttemptOffhandSwitch
global function SniperUlt_OnProjectileCollision
global function SniperUlt_OnWeaponStartZoomIn
global function SniperUlt_OnWeaponStartZoomOut
global function SniperUlt_OnWeaponZoomFOVToggle
global function SniperUlt_OnWeaponEnergizedStart
global function SniperUlt_OnWeaponOwnerChanged

global function SniperUlt_OnClientAnimEvent






global function SniperUlt_GetMarkedDuration
global function SniperUlt_GetBaseSniperUltMarkedDuration
global function SniperUlt_GetUpgradedSniperUltMarkedDurationScalar
global function SniperUlt_GetPlayerSniperUltLaserEnabled
global function SniperUlt_GetPlayerSniperUltLaserEnabledTotalTime

global function SniperUlt_GetPlayerSniperUltLastShotTime


global const string SNIPERULT_WEAPON_NAME 		= "mp_ability_sniper_ult"
const string SNIPER_ULT_TOGGLE_ZOOMIN_1P		= "weapon_vantageUlt_zoomin_1p"
const string SNIPER_ULT_TOGGLE_ZOOMOUT_1P 		= "weapon_vantageUlt_zoomout_1p"

const float SNIPERULT_WHIZ_BY_SCAN_DURATION 	= 1
const float SNIPERULT_VANTAGE_DMG_SCALE 		= 2.5
const float SONAR_ROUND_BASE_SEVERITY			= 0.5
const float SONAR_ROUND_UPGRADED_SEVERITY		= 1.0

const string SNIPERULT_MARK_STOP				= "sniper_ult_mark_stop"
const string SNIPERULT_LASER_STOP				= "sniper_ult_laser_stop"


const asset FX_SNIPER_ULT_MARK 					= $"P_van_sniper_mark"
const asset FX_SNIPER_ULT_IMPROVED_MARK 		= $"P_van_sniper_mark_noproxyCP"
const asset FX_SNIPER_ULT_MARK_WHIZ_BY 			= $"P_van_sniper_mark_wizby"
const asset FX_SNUPER_ULT_MUZZLE_FLASH_1P 		= $"P_van_sniper_muzzleflash_FP"
const asset FX_SNUPER_ULT_MUZZLE_FLASH_3P 		= $"P_van_sniper_muzzleflash_3P"


const string SNIPERULT_MARKED_SOUND 			= "Vantage_Ult_TargetLock_1p"
const string SNIPERULT_MARKED_END_SOUND 		= "Vantage_Ult_TargetUnlock_1p"
const string SNIPERULT_MARKED_SOUND_TEAM 		= "Vantage_Ult_TargetLock_Squad_1p"
const string SNIPERULT_MARKED_END_SOUND_TEAM 	= "Vantage_Ult_TargetUnlock_Squad_1p"
const string SNIPERULT_MARKED_SOUND_VICTIM		= "Vantage_Ult_TargetLock_Victim_1p"
const string SNIPERULT_MARKED_END_SOUND_VICTIM 	= "Vantage_Ult_TargetUnlock_Victim_1p"
const string SNIPERULT_ZOOM_IN 					= "weapon_vantageUlt_ads_in"
const string SNIPERULT_ZOOM_OUT 				= "weapon_vantageUlt_ads_out"


const asset ENERGIZE_UI_CONSUMABLE_ICON 		= $"rui/hud/loot/loot_health_ultimate"


const bool SNIPERULT_DEBUG_SONAR				= false


const string SNIPER_ULT_FIREMODE_TOGGLE 		= "sniper_ult_toggle_fire"

const string SNIPERULT_STOP_CANTED_HINT			= "sniper_ult_stop_canted_hint"



struct VantageMark
{
	entity player
	int statusEffectID
}

struct
{
	float laserDuration							= 10.0
	float upgradeHighlightDuration 				= 3.0
	float markDuration 							= 10.0
	float upgradedMarkDuration					= 1.0
	float teamDamageScale						= 1.15
	float vantageDamageScale					= 2.5
} tuning

struct
{




		float timeLastUltHint = 0
		table<entity, float> lastShotTime


	array<entity> playersThatShouldShowSniperLaser
}file

const bool SNIPERULT_DEBUG_DRAW = false

void function SniperUlt_Init()
{
	RegisterTuningStruct( "tuning", "vantage_ult_" )

	
	PrecacheParticleSystem( FX_SNIPER_ULT_MARK )
	PrecacheParticleSystem( FX_SNIPER_ULT_IMPROVED_MARK )
	PrecacheParticleSystem( FX_SNIPER_ULT_MARK_WHIZ_BY )
	PrecacheParticleSystem( FX_SNUPER_ULT_MUZZLE_FLASH_1P )
	PrecacheParticleSystem( FX_SNUPER_ULT_MUZZLE_FLASH_3P )







	
	SetConVarBool( "rope_visibility_fx_enable", true )

	RegisterSignal( SNIPERULT_MARK_STOP )

	
	StatusEffect_RegisterEnabledCallback( eStatusEffect.sonar_round_embedded, SniperUlt_MarkClientStart )
	StatusEffect_RegisterDisabledCallback( eStatusEffect.sonar_round_embedded, SniperUlt_MarkClientStop )



	if( SniperUlt_IsCantedSightsEnabled() )
	{
		AddCallback_OnPlayerAddedToggleWeaponMod( SniperUlt_AddedToggleWeaponMod )
		AddCallback_OnPlayerRemovedToggleWeaponMod( SniperUlt_RemovedToggleWeaponMod )
	}

	RegisterSignal( SNIPERULT_STOP_CANTED_HINT )



	RegisterSignal( SNIPERULT_LASER_STOP )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________WeaponCallbacks___________________________(){}
#endif
bool function SniperUlt_OnWeaponAttemptOffhandSwitch( entity weapon )
{
	return true
}

void function SniperUlt_OnWeaponActivate( entity weapon )
{
	bool serverOrPredicted = IsServer() || ( InPrediction() && IsFirstTimePredicted() )

	entity weaponOwner = weapon.GetOwner()
	if ( IsValid( weaponOwner ) )
	{
		if ( serverOrPredicted )
		{
			weapon.SetTargetingLaserEnabled( false )
		}

		if( PlayerHasPassive( weaponOwner, ePassives.PAS_ULT_UPGRADE_THREE ) )
		{
			HopupGunshield_OnWeaponActivate( weapon )
		}







			if ( !Unhinged_IsModeActive() )

			{
				thread UpdateWeaponEnergizeRui( weaponOwner, weapon, ENERGIZE_UI_CONSUMABLE_ICON )
			}

	}



	if( SniperUlt_IsCantedSightsEnabled() && ( GetLocalClientPlayer() == weaponOwner ) )
	{
		thread SniperUlt_CantedHintThread( weaponOwner, weapon )
	}









}

void function SniperUlt_OnWeaponDeactivate( entity weapon )
{

	if ( IsValid(weapon) )
	{
		entity weaponOwner = weapon.GetOwner()
		if ( IsValid(weaponOwner) )
		{
			Signal( weaponOwner, WEAPON_CHARGED_RUI_ABORT_SIGNAL )
		}
	}






	entity weaponOwner = weapon.GetOwner()
	if( IsValid( weaponOwner ) )
	{
		if ( PlayerHasPassive( weaponOwner, ePassives.PAS_ULT_UPGRADE_THREE ) )
		{
			HopupGunshield_OnWeaponDeactivate( weapon )
		}
	}
}

void function SniperUlt_OnWeaponOwnerChanged( entity weapon, WeaponOwnerChangedParams changeParams )
{













}

void function SniperUlt_OnWeaponStartZoomIn( entity weapon )
{
	entity weaponOwner = weapon.GetWeaponOwner()

	if ( !IsValid( weaponOwner ) )
		return

	if( PlayerHasPassive( weaponOwner, ePassives.PAS_ULT_UPGRADE_THREE ) )
	{
		HopupGunshield_OnWeaponStartZoomIn( weapon )
	}

	bool serverOrPredicted = IsServer() || ( InPrediction() && IsFirstTimePredicted() )
	if ( serverOrPredicted )
	{

		if ( weaponOwner == GetLocalViewPlayer() )
		{
			StopSoundOnEntity( weapon, SNIPERULT_ZOOM_OUT )
		}


		if( !IsVantageBuffsEnabled() || file.playersThatShouldShowSniperLaser.contains( weaponOwner ) )
			weapon.SetTargetingLaserEnabled( true )
	}



	Signal( weaponOwner, SNIPERULT_STOP_CANTED_HINT )


}

void function SniperUlt_OnWeaponStartZoomOut( entity weapon )
{
	entity weaponOwner = weapon.GetWeaponOwner()
	if ( !IsValid( weaponOwner ) )
		return

	if( PlayerHasPassive( weaponOwner, ePassives.PAS_ULT_UPGRADE_THREE ) )
	{
		HopupGunshield_OnWeaponStartZoomOut( weapon )
	}

	bool serverOrPredicted = IsServer() || ( InPrediction() && IsFirstTimePredicted() )
	if ( serverOrPredicted )
	{

		if ( weaponOwner == GetLocalViewPlayer() )
		{
			StopSoundOnEntity( weapon, SNIPERULT_ZOOM_IN )
			StopSoundOnEntity( weaponOwner, SNIPER_RECON_UI_START_SOUND )
		}


		weapon.SetTargetingLaserEnabled( false )
	}
}

void function SniperUlt_OnWeaponZoomFOVToggle( entity weapon, float targetFOV )
{

	if ( weapon.GetOwner() != GetLocalViewPlayer() )
		return

	if ( targetFOV == weapon.GetWeaponSettingFloat( eWeaponVar.zoom_fov ) ) 
	{
		EmitSoundOnEntity( weapon, SNIPER_ULT_TOGGLE_ZOOMOUT_1P )
		StopSoundOnEntity( weapon, SNIPER_ULT_TOGGLE_ZOOMIN_1P )
	}
	else 
	{
		EmitSoundOnEntity( weapon, SNIPER_ULT_TOGGLE_ZOOMIN_1P )
		StopSoundOnEntity( weapon, SNIPER_ULT_TOGGLE_ZOOMOUT_1P )
	}

}

void function SniperUlt_OnWeaponEnergizedStart( entity weapon, entity player, bool costConsumable )
{
	OnWeaponEnergizedStart( weapon, player, costConsumable )

	



}

var function SniperUlt_OnWeaponPrimaryAttack( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player  = weapon.GetOwner()
	if ( !IsValid( player ) )
		return 0

	int ammoUsed = weapon.GetAmmoPerShot()

	PlayerUsedOffhand( player, weapon )

	bool shouldCreateProjectile = false
	if ( IsServer() || weapon.ShouldPredictProjectiles() )
		shouldCreateProjectile = true

	if ( shouldCreateProjectile )
	{
		entity projectile = FireBallisticRoundWithDrop( weapon, attackParams.pos, attackParams.dir, true, false, 0, false )
		if( !IsValid( projectile ) )
			return 0

		projectile.proj.savedOrigin = attackParams.pos
		projectile.proj.savedDir    = attackParams.dir
		weapon.EmitWeaponNpcSound( LOUD_WEAPON_AI_SOUND_RADIUS_MP, 0.1 )
		weapon.PlayWeaponEffect( FX_SNUPER_ULT_MUZZLE_FLASH_1P, FX_SNUPER_ULT_MUZZLE_FLASH_3P, "muzzle_flash" )
	}




	if( IsVantageBuffsEnabled() )
	{
		if( weapon.IsWeaponInAds() )
			weapon.SetTargetingLaserEnabled( true )


		file.lastShotTime[player] <- ClientTime()


		thread SniperUlt_TargetingLaserUpdateThread( weapon, player )
	}

	return ammoUsed
}


void function SniperUlt_OnClientAnimEvent( entity weapon, string name )
{
	GlobalClientEventHandler( weapon, name )
}


void function SniperUlt_OnProjectileCollision( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical, bool isPassthrough )
{
	
	if ( !IsValid( hitEnt ) )
		return

	entity projectileOwner = projectile.GetOwner()
	if ( !IsValid( projectileOwner ) )
		return























}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________TargetingLaser___________________________(){}
#endif
void function SniperUlt_TargetingLaserUpdateThread( entity weapon, entity player )
{
	if( !IsValid( weapon ) || !IsValid( player ) )
		return

	Signal( player, SNIPERULT_LASER_STOP )
	EndSignal( player, "OnDestroy", "OnDeath", SNIPERULT_LASER_STOP )

	if( !file.playersThatShouldShowSniperLaser.contains( player ) )
		file.playersThatShouldShowSniperLaser.append( player )

	OnThreadEnd(
		function() : ( player )
		{
			if( file.playersThatShouldShowSniperLaser.contains( player ) )
				file.playersThatShouldShowSniperLaser.fastremovebyvalue( player )
		}
	)

	wait tuning.laserDuration

	bool serverOrPredicted = IsServer() || ( InPrediction() && IsFirstTimePredicted() )
	if ( serverOrPredicted )
	{
		if ( IsValid( weapon ) )
			weapon.SetTargetingLaserEnabled( false )
	}
}

bool function SniperUlt_GetPlayerSniperUltLaserEnabled( entity player )
{
	entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if( !IsValid( activeWeapon ) )
		return false

	return activeWeapon.GetTargetingLaserEnabled()
}

float function SniperUlt_GetPlayerSniperUltLaserEnabledTotalTime( )
{
	return tuning.laserDuration
}


float function SniperUlt_GetPlayerSniperUltLastShotTime( entity player )
{
	if ( player in file.lastShotTime )
		return file.lastShotTime[player]
	return -1.0
}



#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CantedSights___________________________(){}
#endif

bool function SniperUlt_IsCantedSightsEnabled()
{
	return GetCurrentPlaylistVarBool( "vantage_sniper_ult_canted_sights_enabled", true )
}

void function SniperUlt_ToggleCantedSights( entity player )
{

	if ( !InPrediction() )
		return


	if( !IsValid( player ) )
		return

	entity ult = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )
	entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if( !IsValid( weapon ) || ( weapon != ult ) )
		return

	if( weapon.HasMod( "optic_cq_hcog_bruiser" ) )
	{
		weapon.RemoveMod( "optic_cq_hcog_bruiser" )
	}
	else
	{
		weapon.AddModOnAttackEnd( "optic_cq_hcog_bruiser" )
	}
}

void function SniperUlt_AddedToggleWeaponMod( entity player, entity weapon, string mod )
{
	if ( !IsValid( weapon ) )
		return

	if ( !weapon.IsWeaponX() )
		return

	if( !IsValid( player ) )
		return

	if ( !PlayerHasPassive( player, ePassives.PAS_VANTAGE) )
		return

	SniperUlt_ToggleCantedSights( player )
}

void function SniperUlt_RemovedToggleWeaponMod( entity player, entity weapon, string mod )
{
	if ( !IsValid( weapon ) )
		return

	if ( !weapon.IsWeaponX() )
		return

	if( !IsValid( player ) )
		return

	if ( !PlayerHasPassive( player, ePassives.PAS_VANTAGE) )
		return

	SniperUlt_ToggleCantedSights( player )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________WeaponEffects___________________________(){}
#endif




























float function SniperUlt_GetUpgradedSniperUltMarkedDurationScalar()
{
	return tuning.upgradedMarkDuration
}

float function SniperUlt_GetBaseSniperUltMarkedDuration()
{
	return tuning.markDuration
}

float function SniperUlt_GetMarkedDuration( entity attacker )
{
	float duration = SniperUlt_GetBaseSniperUltMarkedDuration()

	if( PlayerHasPassive( attacker, ePassives.PAS_ULT_UPGRADE_TWO ) )
	{
		duration *= SniperUlt_GetUpgradedSniperUltMarkedDurationScalar()
	}

	return duration
}




































































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________MarkRui___________________________(){}
#endif

void function SniperUlt_MarkClientStart( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	entity viewPlayer = GetLocalViewPlayer()

	int fxHandle
	EmitSoundOnEntity( viewPlayer, SNIPERULT_MARKED_SOUND_VICTIM )


#if ( DEV && SNIPERULT_DEBUG_SONAR )
	printt("SonarRound Start")
#endif
	thread SniperUlt_MarkClientThread( viewPlayer, fxHandle )
}



void function SniperUlt_MarkClientThread( entity player, int fxHandle )
{
	EndSignal( player, "OnDeath", SNIPERULT_MARK_STOP )

	OnThreadEnd(
		function() : ( fxHandle, player )
		{
			if ( !EffectDoesExist( fxHandle ) )
				return

			EffectStop( fxHandle, false, true )
		}
	)

	while ( true )
	{
		WaitFrame()
	}
}



void function SniperUlt_MarkClientStop( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	if( ent != player )
		return

#if ( DEV && SNIPERULT_DEBUG_SONAR )
	printt("SonarRound Stop")
#endif

	EmitSoundOnEntity( player, SNIPERULT_MARKED_END_SOUND_VICTIM )
	Signal( player, SNIPERULT_MARK_STOP )
}



void function SniperUlt_CantedHintThread( entity player, entity weapon)
{
	EndSignal( player, "OnDestroy", "OnDeath", "BleedOut_OnStartDying" )
	EndSignal( player, SNIPERULT_STOP_CANTED_HINT )
	OnThreadEnd(
		function() : (  )
		{
			HidePlayerHint( "#SNIPER_ULT_CANTED_SIGHTS_HINT" )
		}
	)

	const float HINT_DURATION 	= 4.5
	const float HINT_FADE_TIME 	= 0.15
	AddPlayerHint( HINT_DURATION, HINT_FADE_TIME, $"", "#SNIPER_ULT_CANTED_SIGHTS_HINT" )

	Wait( HINT_DURATION )
}

      