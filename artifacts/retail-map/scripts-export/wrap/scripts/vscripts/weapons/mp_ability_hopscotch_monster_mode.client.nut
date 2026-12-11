


global function Ability_HopScotch_Monster_Mode_Shared_Init
global function Ability_HopScotch_Monster_Mode_IsEnabled
global function Ability_HopScotch_Monster_Mode_IsActive
global function Ability_HopScotch_Monster_Mode_IsValidRef
global function Ability_HopScotch_Monster_Mode_PlayerAtMaxMeter
global function Ability_HopScotch_Monster_Mode_TryActivate
global function Ability_HopScotch_Monster_Mode_GetFortifiedDamageScale
global function Ability_HopScotch_Monster_Mode_GetMeterCooldownTotal
















global function ServerToClient_Ability_HopScotch_Monster_Mode_Deny
global function ServerToClient_HopScotch_Monster_Mode_ToggleColorCorrection


global const string ABILITY_HOPSCOTCH_MONSTER_MODE_ABILITY_NAME = "mp_ability_hopscotch_monster_mode"
const string MOD_HOPSCOTCH_MONSTER_MODE_NAME = "hopscotch_monster_mode"
const string MOD_HOPSCOTCH_MONSTER_MODE_MELEE_NAME = "pas_hopscotch_monster_mode_melee"
const string WEAPON_HOPSCOTCH_MONSTER_MODE_NAME = "mp_weapon_esaw_hopscotch"
const string HOPSCOTCH_MONSTER_MODE_METER_NETVAR = "HopscotchMonsterMode_Meter"
const string HOPSCOTCH_MONSTER_MODE_TRANSFORMATION_NETVAR = "HopscotchMonsterMode_Transformation"
const string HOPSCOTCH_MONSTER_MODE_COLOR_CORRECTION = "materials/correction/hopscotch_monster_mode.raw_hdr"


const string HOPSCOTCH_MONSTER_RAGE_ENTER_1P_SFX = "Hopscotch_MonsterRage_Enter_1p"
const string HOPSCOTCH_MONSTER_RAGE_ENTER_3P_SFX = "Hopscotch_MonsterRage_Enter_3p"
const string HOPSCOTCH_MONSTER_RAGE_EXIT_1P_SFX = "Hopscotch_MonsterRage_Exit_1p"
const string HOPSCOTCH_MONSTER_RAGE_EXIT_3P_SFX = "Hopscotch_MonsterRage_Exit_3p"
const string HOPSCOTCH_UI_MONSTER_RAGE_NOT_READY_1P_SFX = "Hopscotch_UI_MonsterRage_NotReady_1p"
const string HOPSCOTCH_UI_MONSTER_RAGE_READY_1P_SFX = "Hopscotch_UI_MonsterRage_Ready_1p"


const asset HOPSCOTCH_MONSTER_RAGE_TRANSFORMATION_IN_FX = $"P_snapback_india_powerup_start"
const asset HOPSCOTCH_MONSTER_RAGE_PASSIVE_AURA_FX = $"P_Bshadow_body"
const asset HOPSCOTCH_MONSTER_RAGE_TRANSFORMATION_OUT_FX = $"P_snapback_india_powerdown"


const string HOPSCOTCH_MONSTER_MODE_START_SIGNAL = "HopscotchMonsterMode_Start"






const string SIGNAL_HOPSCOTCH_MONSTER_MODE_AMMO_TRACKING_START = "HoopscotchMonsterMode_AmmoTracking_Start"
const asset HOPSCOTCH_MONSTER_MODE_ACTIVATION_SCREEN_FX = $"P_hunt_screen"












struct
{
	int monsterModeEnabled = eCachedBool.NOT_CACHED









		float nextJumpDisabledHintTime = 0.0
		float nextSprintDisabledHintTime = 0.0
		float nextConsumableDisabledHintTime = 0.0
		float nextOrdnanceDisabledHintTime = 0.0
		int monsterModeColorCorrection = -1
		int monsterModeActivationScreenFxHandle = -1

} file

struct
{
	bool grantEnlarge = false
	bool grantFortified = false
	bool grantDamageSlowImmunity = false
	bool grantStrongerMelee = true
	bool grantCustomWeapon = true
	bool customWeaponInfiniteAmmo = true
	bool removeOffhandWeapons = false
	bool disableConsumableUse = false
	bool disableOrdnanceUse = false
	bool disableZiplineUse = false

		bool grantMonsterBlastUltimate = false

	bool hasColorCorrection = true
	bool grantMonsterVisionPassive = true
	bool grantArmor = true
	string armorRef = "armor_pickup_lv5_evolving"

	int initialChargeMeterAmount = 0
	int chargeMeterMax = 20
	int chargeMeterDrainPerSecond = 1
	int chargeMeterRechargePerSecond = 0
	float fortifiedDamageScale = 0.2
	float healthRegenPerSec = 20.0
	float shieldRegenPerSec = 10.0
	float regenStartDelay = 1.0
	float transformationDuration = 0.0
	float enlargeDelay = 0.5
	float transformFxDuration = 1.0
} tuning


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INIT__________________(){}
#endif

void function Ability_HopScotch_Monster_Mode_Shared_Init()
{
	if ( !Ability_HopScotch_Monster_Mode_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( ABILITY_HOPSCOTCH_MONSTER_MODE_ABILITY_NAME )
		return
	}

	RegisterTuningStruct( "tuning", "hopscotch_monster_mode_" )

	
	if ( !Endorsements_IsActive() && tuning.grantMonsterVisionPassive )
	{
		Endorsement_SpeedScan_Init()
	}

	
	PrecacheWeapon( WEAPON_HOPSCOTCH_MONSTER_MODE_NAME )
	PrecacheParticleSystem( HOPSCOTCH_MONSTER_RAGE_TRANSFORMATION_IN_FX )
	PrecacheParticleSystem( HOPSCOTCH_MONSTER_RAGE_PASSIVE_AURA_FX )
	PrecacheParticleSystem( HOPSCOTCH_MONSTER_RAGE_TRANSFORMATION_OUT_FX )

	
	Remote_RegisterClientFunction( string( ServerToClient_Ability_HopScotch_Monster_Mode_Deny ) )
	Remote_RegisterClientFunction( string( ServerToClient_HopScotch_Monster_Mode_ToggleColorCorrection ), "entity", "bool" )
	RegisterNetworkedVariable( HOPSCOTCH_MONSTER_MODE_METER_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_INT, tuning.chargeMeterMax )
	RegisterNetworkedVariable( HOPSCOTCH_MONSTER_MODE_TRANSFORMATION_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_BOOL, false )

	
	AddCallback_PlayerCanUseZipline( Ability_HopScotch_Monster_Mode_CanUseZipline )

	RegisterSignal( HOPSCOTCH_MONSTER_MODE_START_SIGNAL )









		file.monsterModeColorCorrection = ColorCorrection_Register( HOPSCOTCH_MONSTER_MODE_COLOR_CORRECTION )
		ColorCorrection_SetWeight( file.monsterModeColorCorrection, 0.0 )
		ColorCorrection_SetExclusive( file.monsterModeColorCorrection, false )
		PrecacheParticleSystem( HOPSCOTCH_MONSTER_MODE_ACTIVATION_SCREEN_FX )

		RegisterSignal( SIGNAL_HOPSCOTCH_MONSTER_MODE_AMMO_TRACKING_START )

		AddCallback_LocalClientPlayerSpawned( Ability_HopScotch_Monster_Mode_OnLocalClientPlayerSpawned )
		RegisterConCommandTriggeredCallback( "+jump", Ability_HopScotch_Monster_Mode_OnJumpPressed_Client )
		RegisterConCommandTriggeredCallback( "+speed", Ability_HopScotch_Monster_Mode_OnSprintPressed_Client )
		RegisterConCommandTriggeredCallback( "+scriptCommand2", Ability_HopScotch_Monster_Mode_OnConsumablePressed_Client )
		RegisterConCommandTriggeredCallback( "+scriptCommand4", Ability_HopScotch_Monster_Mode_OnConsumablePressed_Client )
		RegisterConCommandTriggeredCallback( "weaponSelectOrdnance", Ability_HopScotch_Monster_Mode_OnOrdnancePressed_Client )







}

bool function Ability_HopScotch_Monster_Mode_IsEnabled()
{
	if ( file.monsterModeEnabled == eCachedBool.NOT_CACHED )
	{
		bool monsterModeEnabled = false
		if ( GetCurrentPlaylistVarBool( "hopscotch_monster_mode_enabled", false ) )
		{
			monsterModeEnabled = true
		}

		file.monsterModeEnabled = monsterModeEnabled ? eCachedBool.TRUE : eCachedBool.FALSE
	}

	return bool(file.monsterModeEnabled)
}

bool function Ability_HopScotch_Monster_Mode_IsValidRef( string ref )
{
	return ref == ABILITY_HOPSCOTCH_MONSTER_MODE_ABILITY_NAME
}

bool function Ability_HopScotch_Monster_Mode_PlayerAtMaxMeter( entity player )
{
	if ( !IsValidPlayer( player ) )
		return false

	return player.GetPlayerNetInt( HOPSCOTCH_MONSTER_MODE_METER_NETVAR ) >= tuning.chargeMeterMax
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________SHARED__________________(){}
#endif

bool function Ability_HopScotch_Monster_Mode_TryActivate( entity player, entity gadget )
{
	if ( !Ability_HopScotch_Monster_Mode_IsEnabled() )
		return false

	if ( !IsValidPlayer( player ) )
		return false

	if ( player.IsPhaseShifted() )
		return false

	if ( player.Player_IsSkywardLaunching() || player.Player_IsSkywardFollowing() )
		return false

	if ( player.Player_IsSkydiving() || player.Player_IsSkydiveAnticipating() )
		return false

	if ( player.IsPlayerInAnyVehicle() )
		return false

	if ( Bleedout_IsBleedingOut( player ) )
		return false

	string gadgetRef = EquipmentSlot_GetLootRefForSlot( player, GADGET_SLOT )

	if ( !Ability_HopScotch_Monster_Mode_IsValidRef( gadgetRef ) )
		return false

	
	if ( player.GetPlayerNetBool( HOPSCOTCH_MONSTER_MODE_TRANSFORMATION_NETVAR ) )
		return false

	if ( Ability_HopScotch_Monster_Mode_IsActive( player ) )
	{
		Ability_HopScotch_Monster_Mode_Deactivate( player)



		return true
	}









	printt( format("HopScotch_Monster_Mode: Player %s activated monster mode.", player.GetPlayerName() ) )

	if ( tuning.grantEnlarge )
	{


















	}

	thread Ability_HopScotch_Monster_Mode_Activate_Thread( player )






	return true
}

void function Ability_HopScotch_Monster_Mode_Deactivate( entity player )
{
	if ( !IsValidPlayer( player ) )
		return

	if ( !Ability_HopScotch_Monster_Mode_IsActive( player ) )
		return

	if ( player.GetPlayerNetBool( HOPSCOTCH_MONSTER_MODE_TRANSFORMATION_NETVAR ) )
		return

	if ( player.IsPhaseShifted() )
		return

	if ( player.Player_IsSkywardLaunching() || player.Player_IsSkywardFollowing() )
		return

	if ( player.Player_IsSkydiving() || player.Player_IsSkydiveAnticipating() )
		return

	player.Signal( HOPSCOTCH_MONSTER_MODE_START_SIGNAL )






































	if ( tuning.grantEnlarge )
	{
		if ( HasPlayerSettingMod( player, MOD_HOPSCOTCH_MONSTER_MODE_NAME ) )
		{
			TakePlayerSettingsMods( player, [MOD_HOPSCOTCH_MONSTER_MODE_NAME] )
		}
	}

	if ( tuning.grantStrongerMelee )
	{
		entity meleeWeapon = GetPlayerMeleeOffhandWeapon( player )
		if ( IsValid( meleeWeapon ) && meleeWeapon.HasMod( MOD_HOPSCOTCH_MONSTER_MODE_MELEE_NAME ) )
		{
			meleeWeapon.RemoveMod( MOD_HOPSCOTCH_MONSTER_MODE_MELEE_NAME )
		}
	}

	
	if ( tuning.grantCustomWeapon )
	{















	}














	if ( tuning.grantMonsterBlastUltimate )
	{



	}


	if ( tuning.removeOffhandWeapons )
	{
































	}

	int weaponTypeFlags = 0
	if ( tuning.disableConsumableUse )
	{
		weaponTypeFlags = SetBitFlag( weaponTypeFlags, WPT_CONSUMABLE )
	}
	if ( tuning.disableOrdnanceUse )
	{
		weaponTypeFlags = SetBitFlag( weaponTypeFlags, WPT_GRENADE )
	}
	player.EnableWeaponTypes( weaponTypeFlags )

	StatusEffect_StopAllOfType( player, eStatusEffect.monster_mode )










	printt( format("HopScotch_Monster_Mode: Player %s de-activated monster mode.", player.GetPlayerName() ) )
}

void function Ability_HopScotch_Monster_Mode_Activate_Thread( entity player )
{
	AssertIsNewThread()

	player.Signal( HOPSCOTCH_MONSTER_MODE_START_SIGNAL )
	player.EndSignal( "OnDeath", "OnDestroy", "BleedOut_OnStartDying", HOPSCOTCH_MONSTER_MODE_START_SIGNAL )








	player.ClearOffhand( eActiveInventorySlot.altHand )
	BoostKit_ActivateOffhand( player )

	OnThreadEnd(
		function() : ( player )
		{
			if ( IsValidPlayer( player ) )
			{		
				



			}
		}
	)

	if ( tuning.grantEnlarge && tuning.transformationDuration > 0.0 )
	{		



		wait tuning.enlargeDelay



















		wait tuning.transformationDuration - tuning.enlargeDelay
	}

	StatusEffect_AddEndless( player, eStatusEffect.monster_mode, 1 )



















































































	if ( tuning.grantEnlarge )
	{
		if ( !HasPlayerSettingMod( player, MOD_HOPSCOTCH_MONSTER_MODE_NAME ) )
		{
			GivePlayerSettingsMods( player, [MOD_HOPSCOTCH_MONSTER_MODE_NAME] )
		}
	}

	if ( tuning.grantStrongerMelee )
	{
		entity meleeWeapon = GetPlayerMeleeOffhandWeapon( player )
		if ( IsValid( meleeWeapon ) && !meleeWeapon.HasMod( MOD_HOPSCOTCH_MONSTER_MODE_MELEE_NAME ) )
		{
			meleeWeapon.AddMod( MOD_HOPSCOTCH_MONSTER_MODE_MELEE_NAME )
		}
	}

	if ( tuning.removeOffhandWeapons )
	{





























	}


	if ( tuning.grantMonsterBlastUltimate )
	{



	}


	if ( tuning.grantCustomWeapon )
	{

























	}

	int weaponTypeFlags = 0
	if ( tuning.disableConsumableUse )
	{
		weaponTypeFlags = SetBitFlag( weaponTypeFlags, WPT_CONSUMABLE )
	}
	if ( tuning.disableOrdnanceUse )
	{
		weaponTypeFlags = SetBitFlag( weaponTypeFlags, WPT_GRENADE )
	}
	player.DisableWeaponTypes( weaponTypeFlags )
}

bool function Ability_HopScotch_Monster_Mode_IsActive( entity player )
{
	if ( !IsValidPlayer( player ) )
		return false

	return StatusEffect_HasSeverity( player, eStatusEffect.monster_mode )
}


const table<string, float> HOPSCOTCH_MONSTER_MODE_PENETRATION_WEAPONS = {
	[ "mp_weapon_esaw_hopscotch" ] = 2.0,
	[ "mp_weapon_sniper" ] = 2.0,
	[ "mp_weapon_epg" ] = 2.0,
	[ "mp_weapon_bow_crate" ] = 2.0,
	[ "mp_weapon_bow_frag_arrow" ] = 4.0,
	[ "mp_weapon_sentinel_crate" ] = 2.0,
	[ "mp_weapon_dragon_lmg_crate" ] = 2.0,
	[ "mp_weapon_defender_crate" ] = 2.0,
	[ "mp_weapon_auto_hemlok_breach_charge" ] = 4.0,
	[ "mp_weapon_grenade_emp" ] = 4.0,
	[ "mp_weapon_thermite_grenade" ] = 4.0,
	[ "mp_weapon_frag_grenade" ] = 4.0,




}

float function Ability_HopScotch_Monster_Mode_GetFortifiedDamageScale( entity player, var damageInfo )
{
	entity weapon = DamageInfo_GetWeapon( damageInfo )

	if ( IsValid( weapon ) )
	{
		if ( weapon.GetWeaponClassName() in HOPSCOTCH_MONSTER_MODE_PENETRATION_WEAPONS )
			return HOPSCOTCH_MONSTER_MODE_PENETRATION_WEAPONS[ weapon.GetWeaponClassName() ] * tuning.fortifiedDamageScale

		LootData data = SURVIVAL_GetLootDataFromWeapon( weapon )
		if ( SURVIVAL_Loot_IsRefValid( data.ref ) && data.ref in HOPSCOTCH_MONSTER_MODE_PENETRATION_WEAPONS )
			return HOPSCOTCH_MONSTER_MODE_PENETRATION_WEAPONS[ data.ref ] * tuning.fortifiedDamageScale
	}
	else
	{
		
		
		int damageSourceId = DamageInfo_GetDamageSourceIdentifier( damageInfo )
		string damageSourceName = DamageSourceIDToString( damageSourceId )
		if ( damageSourceName in HOPSCOTCH_MONSTER_MODE_PENETRATION_WEAPONS )
		{
			return HOPSCOTCH_MONSTER_MODE_PENETRATION_WEAPONS[ damageSourceName ] * tuning.fortifiedDamageScale
		}
	}

	return tuning.fortifiedDamageScale
}

float function Ability_HopScotch_Monster_Mode_GetMeterCooldownTotal( entity player )
{
	if ( !IsValidPlayer( player ) )
		return 0.0

	int meterCurrent = player.GetPlayerNetInt( HOPSCOTCH_MONSTER_MODE_METER_NETVAR )
	if ( Ability_HopScotch_Monster_Mode_IsActive( player ) )
	{
		if ( tuning.chargeMeterDrainPerSecond <= 0 )
			return 0.0

		return float( meterCurrent ) / float( tuning.chargeMeterDrainPerSecond )
	}

	int meterMissing = maxint( 0, tuning.chargeMeterMax - meterCurrent )
	if ( tuning.chargeMeterRechargePerSecond <= 0 )
		return 0.0

	return float( meterMissing ) / float( tuning.chargeMeterRechargePerSecond )
}

bool function Ability_HopScotch_Monster_Mode_CanUseZipline( entity player, entity zipline, vector ziplineClosestPoint )
{
	if ( !tuning.disableZiplineUse )
		return true

	return !Ability_HopScotch_Monster_Mode_IsActive( player )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________SERVER__________________(){}
#endif































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CLIENT__________________(){}
#endif


void function Ability_HopScotch_Monster_Mode_SetColorCorrectionEnabled( bool isEnabled )
{
	if ( file.monsterModeColorCorrection == -1 )
		return

	ColorCorrection_SetWeight( file.monsterModeColorCorrection, isEnabled ? 1.0 : 0.0 )
	ColorCorrection_SetExclusive( file.monsterModeColorCorrection, isEnabled )
}

void function Ability_HopScotch_Monster_Mode_StopActivationScreenFX()
{
	if ( file.monsterModeActivationScreenFxHandle == -1 )
		return

	if ( EffectDoesExist( file.monsterModeActivationScreenFxHandle ) )
	{
		EffectStop( file.monsterModeActivationScreenFxHandle, false, true )
	}

	file.monsterModeActivationScreenFxHandle = -1
}

void function Ability_HopScotch_Monster_Mode_StartActivationScreenFX( entity player )
{
	Ability_HopScotch_Monster_Mode_StopActivationScreenFX()

	int fxId = GetParticleSystemIndex( HOPSCOTCH_MONSTER_MODE_ACTIVATION_SCREEN_FX )
	file.monsterModeActivationScreenFxHandle = StartParticleEffectOnEntity( player, fxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( file.monsterModeActivationScreenFxHandle, true )
	Effects_SetParticleFlag( file.monsterModeActivationScreenFxHandle, PARTICLE_SCRIPT_FLAG_NO_DESATURATE, true )
}

void function Ability_HopScotch_Monster_Mode_AmmoTracking_Client_Thread( entity player )
{
	AssertIsNewThread()

	Signal( player, SIGNAL_HOPSCOTCH_MONSTER_MODE_AMMO_TRACKING_START )
	EndSignal( player, SIGNAL_HOPSCOTCH_MONSTER_MODE_AMMO_TRACKING_START )
	EndSignal( player, "OnDeath", "OnDestroy" )

	var dpadMenuRui = GetDpadMenuRui()

	while ( true )
	{
		if ( dpadMenuRui == null || Ability_HopScotch_Monster_Mode_IsActive( player ) )
		{
			WaitFrame()
			continue
		}

		int meterCurrent = minint( tuning.chargeMeterMax, player.GetPlayerNetInt( HOPSCOTCH_MONSTER_MODE_METER_NETVAR ) )
		float chargeFraction = float(meterCurrent) / tuning.chargeMeterMax
		int chargePercent = int(chargeFraction * 100)
		RuiSetInt( dpadMenuRui, "ammoMinToFire", tuning.chargeMeterMax )
		RuiSetFloat( dpadMenuRui, "ammoRefillRate", 0.0 )
		RuiSetInt( dpadMenuRui, "gadgetCount", 1 )
		RuiSetInt( dpadMenuRui, "maxGadgetCount", 1 )
		RuiSetBool( dpadMenuRui, "gadgetUIEnabled", true )
		RuiSetBool( dpadMenuRui, "gadgetChargeUIEnabled", true )
		RuiSetBool( dpadMenuRui, "isGadgetEmpty", false )
		RuiSetString( dpadMenuRui, "gadgetChargePercent", Localize( "#N_PERCENT", chargePercent ) )
		RuiSetFloat( dpadMenuRui, "gadgetChargeFrac", chargeFraction )

		WaitFrame()
	}
}



void function Ability_HopScotch_Monster_Mode_OnLocalClientPlayerSpawned( entity player )
{
	if ( !IsValid( player ) || !IsLocalViewPlayer( player ) )
		return

	Assert( tuning.chargeMeterMax > 0 )
	if ( tuning.chargeMeterMax <= 0 )
		return

	
	if ( tuning.chargeMeterRechargePerSecond > 0 )
		return

	thread Ability_HopScotch_Monster_Mode_AmmoTracking_Client_Thread( player )
}



void function Ability_HopScotch_Monster_Mode_OnJumpPressed_Client( entity player )
{
	if ( !tuning.grantEnlarge )
		return

	if ( player != GetLocalViewPlayer() )
		return

	if ( !Ability_HopScotch_Monster_Mode_IsActive( player ) )
		return

	if ( Time() < file.nextJumpDisabledHintTime )
		return

	file.nextJumpDisabledHintTime = Time() + 1.5
	AddPlayerHint( 3.0, 0.25, $"", "#HOPSCOTCH_MONSTER_MODE_HINT_JUMP_DISABLED" )
}

void function Ability_HopScotch_Monster_Mode_OnSprintPressed_Client( entity player )
{
	if ( !tuning.grantEnlarge )
		return

	if ( player != GetLocalViewPlayer() )
		return

	if ( !Ability_HopScotch_Monster_Mode_IsActive( player ) )
		return

	if ( Time() < file.nextSprintDisabledHintTime )
		return

	file.nextSprintDisabledHintTime = Time() + 1.5
	AddPlayerHint( 3.0, 0.25, $"", "#HOPSCOTCH_MONSTER_MODE_HINT_SPRINT_DISABLED" )
}

void function Ability_HopScotch_Monster_Mode_OnConsumablePressed_Client( entity player )
{
	if ( !tuning.disableConsumableUse )
		return

	if ( player != GetLocalViewPlayer() )
		return

	if ( !Ability_HopScotch_Monster_Mode_IsActive( player ) )
		return

	if ( Time() < file.nextConsumableDisabledHintTime )
		return

	file.nextConsumableDisabledHintTime = Time() + 1.5
	AddPlayerHint( 3.0, 0.25, $"", "#HOPSCOTCH_MONSTER_MODE_HINT_CONSUMABLE_DISABLED" )
}

void function Ability_HopScotch_Monster_Mode_OnOrdnancePressed_Client( entity player )
{
	if ( !tuning.disableOrdnanceUse )
		return

	if ( player != GetLocalViewPlayer() )
		return

	if ( !Ability_HopScotch_Monster_Mode_IsActive( player ) )
		return

	if ( Time() < file.nextOrdnanceDisabledHintTime )
		return

	file.nextOrdnanceDisabledHintTime = Time() + 1.5
	AddPlayerHint( 3.0, 0.25, $"", "#HOPSCOTCH_MONSTER_MODE_HINT_ORDNANCE_DISABLED" )
}




void function ServerToClient_Ability_HopScotch_Monster_Mode_Deny()
{
	if ( !tuning.grantEnlarge )
		return


		entity player = GetLocalViewPlayer()
		if ( !IsValid( player ) || !IsAlive( player ) )
			return

		AddPlayerHint( 5.0, 0.25, $"", "#HOPSCOTCH_MONSTER_MODE_HINT_REJECT_ACTIVATION_NO_ROOM" )	

}

void function ServerToClient_HopScotch_Monster_Mode_ToggleColorCorrection( entity player, bool shouldEnable )
{

		if ( !IsValid( player ) || player != GetLocalViewPlayer() )
			return

		Ability_HopScotch_Monster_Mode_SetColorCorrectionEnabled( shouldEnable )

		if ( shouldEnable )
		{
			Ability_HopScotch_Monster_Mode_StartActivationScreenFX( player )
		}
		else
		{
			Ability_HopScotch_Monster_Mode_StopActivationScreenFX()
		}

}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________DEV__________________(){}
#endif





































































