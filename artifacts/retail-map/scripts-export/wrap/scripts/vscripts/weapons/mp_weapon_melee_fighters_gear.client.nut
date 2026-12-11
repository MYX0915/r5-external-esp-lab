global function MpWeaponMeleeFightersGear_Init

global function OnWeaponActivate_weapon_melee_fighters_gear
global function OnWeaponDeactivate_weapon_melee_fighters_gear
global function WeaponMeleeFightersGear_OnStartZoomIn
global function WeaponMeleeFightersGear_OnStartZoomOut
global function WeaponMeleeFightersGear_OnWeaponRegenEnd
global function FightersGear_WeaponIsFightersGear
global function FightersGear_TryMultiAttack
global function FightersGear_ScriptAnimEventCallback


global function ServerToClient_WeaponMeleeFightersGear_StopBlocking
global function ServerToClient_DisplayBlockHintMessaging
global function ServerToClient_FightersGear_BlockShieldFrac


#if DEV
global function FightersGear_SetupMeleeSettings
#endif

const string WEAPON_FIGHTERS_GEAR_REF = "mp_weapon_melee_fighters_gear"
const string FIGHTER_ATTACK_TYPE_CALLBACK_NAME = "FighterAttackType"

const string SIG_WEAPON_FIGHTERS_GEAR_ACTIVE_THREAD_START 				= "WeaponFightersGear_ActiveThread_Start"
const string SIG_WEAPON_FIGHTERS_GEAR_ACTIVE_THREAD_STOP 				= "WeaponFightersGear_ActiveThread_Stop"
const string SIG_WEAPON_FIGHTERS_GEAR_DEACTIVATE 						= "WeaponFightersGear_Deactivate"
const string SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_IN_THREAD_START 	= "WeaponFightersGear_ReturnToZoomInThread_Start"
const string SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_IN_THREAD_STOP 	= "WeaponFightersGear_ReturnToZoomInThread_Stop"
const string SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_OUT_THREAD_START 	= "WeaponFightersGear_ReturnToZoomOutThread_Start"
const string SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_OUT_THREAD_STOP 	= "WeaponFightersGear_ReturnToZoomOutThread_Stop"
const string SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_THREAD_START 			= "WeaponFightersGear_BlockingThread_Start"
const string SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_THREAD_STOP 				= "WeaponFightersGear_BlockingThread_Stop"
const string SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_FX_THREAD_START 			= "WeaponFightersGear_BlockingFXThread_Start"
const string SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_FX_THREAD_STOP			= "WeaponFightersGear_BlockingFXThread_Stop"
const string SIG_WEAPON_FIGHTERS_GEAR_DEFLECT_FX_THREAD_START 			= "WeaponFightersGear_BlockDeflectFXThread_Start"
const string SIG_WEAPON_FIGHTERS_GEAR_DEFLECT_FX_THREAD_STOP 			= "WeaponFightersGear_BlockDeflectFXThread_Stop"
const string SIG_WEAPON_FIGHTERS_GEAR_REGEN_END 						= "WeaponFightersGear_Regen_End"

const string MOD_BLOCK_ABILITY_DISABLED = "blocking_disabled"
const string MOD_BLOCK_USES_AMMO = "block_using_ammo"
const float BLOCK_SHIELD_FRAC_INVALID = -1.0


const asset VFX_FIGHTERS_GEAR_BLOCK_ACTIVE_1P = $"P_fighter_shield_1P"
const asset VFX_FIGHTERS_GEAR_BLOCK_ACTIVE_3P = $"P_fighter_shield_CP"
const asset VFX_FIGHTERS_GEAR_BLOCK_IMPACT_3P = $"P_fighter_impact_hitfx"
const asset VFX_FIGHTERS_GEAR_BLOCK_DEFLECT_3P = $"P_fighter_shield_hitfx"

const string SFX_FIGHTERS_GEAR_BLOCK_ACTIVE_1P = "Snbk_Player_Block_Activate_Sustain_1p"
const string SFX_FIGHTERS_GEAR_BLOCK_ACTIVE_3P = "Snbk_Player_Block_Activate_Sustain_3p"
const string SFX_FIGHTERS_GEAR_BLOCK_BREAK_3P = "Snbk_Player_Block_Breaks_3p"

const asset ICON_BLOCKED_DAMAGE = $"rui/hud/wildcard_huds/snapback/snapback_damage_blocked"

const array<int> SNAPBACK_FIGHTER_DAMAGE_SOURCES = [
	eDamageSourceId.mp_ability_snbk_wave_motion_fist, 
	eDamageSourceId.mp_ability_snbk_tactical_china, 
	eDamageSourceId.mp_ability_snbk_teleport, 
	eDamageSourceId.mp_ability_snbk_tactical_japan_demon, 
	eDamageSourceId.mp_ability_snbk_rising_fist, 
	eDamageSourceId.mp_ability_snbk_energy_sphere, 
	eDamageSourceId.mp_ability_snbk_mortar_fireball 
]

enum eBlockMessaging
{
	START_BLOCK,
	NOT_ENOUGH_GAUGE,
	GAUGE_EMPTY,

	_count
}

struct MeleeSettings
{
	float veticalAngle = 30
	float horizonalAngle = 90
	float attackRange = 125
	int damage = 20
}

struct
{
	bool hasInfiniteBlock = true
	bool blockConsumesFighterGauge = true
	float blockShieldHealth = 5.0 
	float deflectWindowWait = 0.5

	float indiaFighterExtraRangeMultiplier = 1.5
	bool doAirAttackLunge = true

	bool canBlockMeleeAttacks = true
	float deflectMeleeKnockbackForce = 400.0
	float knockbackZVelocity = 100.0

	float deflectTime = 1.0
	float deflectFighterGaugeFill = 10.0

	bool pauseHealthRegenWhileBlocking = false

	float gaugeFillOnBlockedModifier = 0.5
} tuning

struct
{

		bool isTrackingHUDActive = false
		var blockShieldIndicatorRui = null


	table < entity, string > lastMeleeAttackType
	table < string, MeleeSettings > meleeSettings
} file

void function MpWeaponMeleeFightersGear_Init()
{	
	if ( !Ability_SnapBack_FightersGear_IsEnabled() || !GamemodeVariant_UH_SnapBack_IsSnapBackEnabled() )
	{

		SetConVarToDefault("cl_misprediction_request_full_update_time")

		return
	}


		SetConVarFloat("cl_misprediction_request_full_update_time", -1)


	RegisterTuningStruct( "tuning", "snapback_meleefightergear_" )

	if ( MeleeFightersGear_IsBlockAbilityEnabled() )
	{
		RegisterBlockAbility()
	}

	FightersGear_SetupMeleeSettings()

	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_ACTIVE_THREAD_START )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_ACTIVE_THREAD_STOP )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_DEACTIVATE )
}

void function RegisterBlockAbility()
{
	
	WeaponBlockInterface weaponBlockInterface














	weaponBlockInterface.callback_OnBlockStart = WeaponMeleeFightersGear_OnBlock_Start
	weaponBlockInterface.callback_OnBlockEnd = WeaponMeleeFightersGear_OnBlock_End
	weaponBlockInterface.GetDeflectTime = WeaponMeleeFightersGear_GetDeflectTime
	WeaponUtilityBlock_RegisterBlockInterface( WEAPON_FIGHTERS_GEAR_REF, weaponBlockInterface )





	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_IN_THREAD_START )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_IN_THREAD_STOP )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_OUT_THREAD_START )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_OUT_THREAD_STOP )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_THREAD_START )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_THREAD_STOP )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_FX_THREAD_START )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_FX_THREAD_STOP )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_DEFLECT_FX_THREAD_START )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_DEFLECT_FX_THREAD_STOP )
	RegisterSignal( SIG_WEAPON_FIGHTERS_GEAR_REGEN_END )

	PrecacheParticleSystem( VFX_FIGHTERS_GEAR_BLOCK_ACTIVE_1P )
	PrecacheParticleSystem( VFX_FIGHTERS_GEAR_BLOCK_ACTIVE_3P )
	PrecacheParticleSystem( VFX_FIGHTERS_GEAR_BLOCK_IMPACT_3P )
	PrecacheParticleSystem( VFX_FIGHTERS_GEAR_BLOCK_DEFLECT_3P )

	Remote_RegisterClientFunction( string( ServerToClient_WeaponMeleeFightersGear_StopBlocking ) )
	Remote_RegisterClientFunction( string( ServerToClient_DisplayBlockHintMessaging ), "int", 0, eBlockMessaging._count )
	Remote_RegisterClientFunction( string( ServerToClient_FightersGear_BlockShieldFrac ), "entity", "float", -1.0, 1.0, 8 )
}

bool function MeleeFightersGear_IsBlockAbilityEnabled()
{
	return GetCurrentPlaylistVarBool( "snbk_meleefightergear_blockability_enabled", true )
}

bool function FightersGear_WeaponIsFightersGear( entity weapon )
{
	return IsValid( weapon ) && (weapon.GetWeaponClassName() == WEAPON_FIGHTERS_GEAR_REF || weapon.GetWeaponClassName() == WEAPON_FIGHTERS_GEAR_MELEE_REF )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____WEAPON_FUNCTIONS___________________________(){}
#endif

void function OnWeaponActivate_weapon_melee_fighters_gear( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return

	if ( !tuning.hasInfiniteBlock  )
	{
		if ( !weapon.HasMod( MOD_BLOCK_USES_AMMO ) )
		{
			weapon.AddMod( MOD_BLOCK_USES_AMMO )
		}
	}
	else
	{
		if ( weapon.HasMod( MOD_BLOCK_USES_AMMO ) )
		{
			weapon.RemoveMod( MOD_BLOCK_USES_AMMO )
		}
	}

	thread WeaponMeleeFightersGear_WeaponActiveThread( weapon )

	if ( MeleeFightersGear_IsBlockAbilityEnabled() && SnapBack_IsPlayerInFightersGear( player ) )
	{

			thread MeleeFightersGear_BlockAmmoTracking_Thread( player )

	}

	if ( !MeleeFightersGear_IsBlockAbilityEnabled() )
	{

		if ( InPrediction() && IsFirstTimePredicted() )

		{
			if ( !weapon.HasMod( MOD_BLOCK_ABILITY_DISABLED ) )
			{
				weapon.AddMod( MOD_BLOCK_ABILITY_DISABLED )
			}
		}
	}
}

void function OnWeaponDeactivate_weapon_melee_fighters_gear( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return

	if ( !MeleeFightersGear_IsBlockAbilityEnabled() )
	{

		if ( InPrediction() && IsFirstTimePredicted() )

		{
			if ( weapon.HasMod( MOD_BLOCK_ABILITY_DISABLED ) )
			{
				weapon.RemoveMod( MOD_BLOCK_ABILITY_DISABLED )
			}
		}
	}

	Signal( player, SIG_WEAPON_FIGHTERS_GEAR_ACTIVE_THREAD_STOP )
}

void function WeaponMeleeFightersGear_OnStartZoomIn( entity weapon )
{
	if ( !MeleeFightersGear_IsBlockAbilityEnabled() )
		return

	if ( !IsValid( weapon ) || !IsValid( weapon.GetWeaponOwner() ) )
		return

	entity player = weapon.GetWeaponOwner()
	Signal( player, SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_IN_THREAD_STOP )

	if ( MeleeFightersGear_IsBlockAbilityEnabled() && SnapBack_IsPlayerInFightersGear( player ) )
	{
		WeaponMeleeFightersGear_StartBlocking( player, weapon )
	}
}

void function WeaponMeleeFightersGear_OnStartZoomOut( entity weapon )
{
	if ( !MeleeFightersGear_IsBlockAbilityEnabled() )
		return

	if ( !IsValid( weapon ) || !IsValid( weapon.GetWeaponOwner() ) )
		return

	entity player = weapon.GetWeaponOwner()
	Signal( player, SIG_WEAPON_FIGHTERS_GEAR_RETURN_TO_ZOOM_OUT_THREAD_STOP )

	if ( MeleeFightersGear_IsBlockAbilityEnabled() && SnapBack_IsPlayerInFightersGear( player ) )
	{
		WeaponMeleeFightersGear_StopBlocking( player, weapon )
	}
}

void function WeaponMeleeFightersGear_OnWeaponRegenEnd( entity weapon )
{
	if ( !IsValid( weapon ) || !IsValid( weapon.GetWeaponOwner() ) )
		return

	Signal( weapon, SIG_WEAPON_FIGHTERS_GEAR_REGEN_END )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____BLOCK_FUNCTIONS___________________________(){}
#endif































































































































































































































































void function WeaponMeleeFightersGear_OnBlock_Start( entity player, entity weapon )
{
	thread WeaponMeleeFightersGear_BlockingFXThread( player, weapon )








}

void function WeaponMeleeFightersGear_BlockingFXThread( entity player, entity weapon )
{
	AssertIsNewThread()

	Signal( player, SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_FX_THREAD_START )
	EndSignal( player, SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_FX_THREAD_START )
	EndSignal( player, SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_FX_THREAD_STOP )





























	{


		{
			entity cockpit = player.GetCockpit()
			if ( !IsValid( cockpit ) )
				return

			int fxID = GetParticleSystemIndex( VFX_FIGHTERS_GEAR_BLOCK_ACTIVE_1P )
			int shieldFx = StartParticleEffectOnEntity( cockpit, fxID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
			EffectSetIsWithCockpit( shieldFx, true )
			EffectSetControlPointVector( shieldFx, 1, TEAM_COLOR_FRIENDLY )

			OnThreadEnd(
				function() : ( player, shieldFx )
				{
					if ( EffectDoesExist( shieldFx ) )
					{
						EffectStop( shieldFx, true, true )
					}

					if ( IsValid( player ) )
					{
						StopSoundOnEntity( player, SFX_FIGHTERS_GEAR_BLOCK_ACTIVE_1P )
					}
				}
			)

			EmitSoundOnEntity( player, SFX_FIGHTERS_GEAR_BLOCK_ACTIVE_1P )

			while ( IsValid( weapon ) && IsValid( player ) )
			{
				float frac = 1.0
				if ( !tuning.hasInfiniteBlock )
				{
					int clipCount = weapon.GetWeaponPrimaryClipCount()
					int clipCountMax = weapon.GetWeaponPrimaryClipCountMax()
					frac = float(clipCount) / float(clipCountMax)
				}
				vector colorVec = GetTriLerpColor( frac, COLOR_WHITE, LerpVector( TEAM_COLOR_FRIENDLY, <255, 255, 255>, 0.5 ), TEAM_COLOR_FRIENDLY, 0.6, 0.3 )

				if ( EffectDoesExist( shieldFx ) )
				{
					EffectSetControlPointVector( shieldFx, 1, colorVec )
				}

				WaitFrame()
			}
		}


	}
}

void function WeaponMeleeFightersGear_OnBlock_End( entity player, entity weapon )
{
	Signal( player, SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_FX_THREAD_STOP )
	Signal( player, SIG_WEAPON_FIGHTERS_GEAR_DEFLECT_FX_THREAD_STOP )









}

float function WeaponMeleeFightersGear_GetDeflectTime()
{
	return tuning.deflectTime
}

void function WeaponMeleeFightersGear_StartBlocking( entity player, entity weapon )
{
	if ( !tuning.hasInfiniteBlock && weapon.GetWeaponPrimaryClipCount() <= 0 )
		return

	if ( WeaponUtilityBlock_IsPlayerBlocking( player ) )
		return

	if ( FightersGear_GetPlayerFighterGaugeFill( player ) <= 0 )
	{



		return
	}

	thread WeaponMeleeFightersGear_BlockingThread( player, weapon )
	WeaponUtilityBlock_StartBlocking( weapon )
}

void function WeaponMeleeFightersGear_StopBlocking( entity player, entity weapon )
{
	Signal( player, SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_THREAD_STOP )
}

void function WeaponMeleeFightersGear_BlockingThread( entity player, entity weapon )
{
	AssertIsNewThread()

	Signal( player, SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_THREAD_START )
	EndSignal( player, SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_THREAD_START )
	EndSignal( player, SIG_WEAPON_FIGHTERS_GEAR_BLOCKING_THREAD_STOP )
	EndSignal( player, SIG_FIGHTERS_GEAR_GAUGE_EMPTY )

	OnThreadEnd(
		function ( string signalID ) : ( player, weapon )
		{
			if ( !IsValid( weapon ) )
				return








			WeaponUtilityBlock_StopBlocking( weapon )
		}
	)

	WaitForever()
}

void function WeaponMeleeFightersGear_WeaponActiveThread( entity weapon )
{
	AssertIsNewThread()

	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return

	Signal( player, SIG_WEAPON_FIGHTERS_GEAR_ACTIVE_THREAD_START )
	EndSignal( player, SIG_WEAPON_FIGHTERS_GEAR_ACTIVE_THREAD_START )
	EndSignal( player, SIG_WEAPON_FIGHTERS_GEAR_ACTIVE_THREAD_STOP )
	EndSignal( player, "OnDeath", "OnDestroy" )
	EndSignal( weapon, "OnDestroy" )

	OnThreadEnd(
		void function() : ( player, weapon )
		{
			if ( IsValid( player ) )
			{
				Signal( player, SIG_WEAPON_FIGHTERS_GEAR_DEACTIVATE )
			}
		}
	)

	WaitForever()
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ___AMMO_RUI____________________________(){}
#endif


void function MeleeFightersGear_BlockAmmoTracking_Thread( entity player )
{
	AssertIsNewThread()

	if ( player != GetLocalViewPlayer() )
		return

	EndSignal( player, "OnDeath", "OnDestroy", SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_STOP )

	file.isTrackingHUDActive = true

	OnThreadEnd(
		function() : ()
		{
			file.isTrackingHUDActive = false
		}
	)

	entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 )

	if ( !IsValid( weapon ) || (weapon.GetWeaponClassName() != WEAPON_FIGHTERS_GEAR_REF) )
		return

	while ( IsValid( player ) )
	{
		if ( tuning.hasInfiniteBlock )
		{
			WaitForever()
		}
		else
		{
			int currentAmmo = weapon.GetWeaponPrimaryClipCount()
			int maxAmmo = weapon.GetWeaponPrimaryClipCountMax()
			vector fontColor = <1,1,1>
			if ( WeaponUtilityBlock_IsPlayerBlocking( player ) )
			{
				if ( currentAmmo < maxAmmo * 0.2 )
				{
					fontColor = < 1,0,0>
				}
			}
			else
			{
				
				if ( currentAmmo != maxAmmo )
				{
					fontColor = <0,0.5,0>
				}
			}






			WaitFrame()
		}
	}

}



#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif















































void function ServerToClient_WeaponMeleeFightersGear_StopBlocking()
{

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( weapon ) || (weapon.GetWeaponClassName() != WEAPON_FIGHTERS_GEAR_REF) )
		return

	WeaponMeleeFightersGear_StopBlocking( player, weapon )
	HidePlayerHint( "#FIGHTER_GEAR_MELEE_BLOCK_NOT_ENOUGH_GAUGE" )

}

void function ServerToClient_FightersGear_BlockShieldFrac( entity defender, float shieldFrac )
{

	if ( file.blockShieldIndicatorRui == null )
	{
		file.blockShieldIndicatorRui = RuiCreate( $"ui/fighters_gear_block_shield_indicator.rpak", clGlobal.topoFullScreen, RUI_DRAW_HUD, 0 )
		RuiSetResolutionToScreenSize( file.blockShieldIndicatorRui )
	}

	var rui = file.blockShieldIndicatorRui
	RuiSetGameTime( rui, "startTime", Time() )
	RuiSetFloat( rui, "shieldFrac", shieldFrac )
	RuiSetInt( rui, "numSegments", FightersGear_GetFightersGaugeSegmentCount() )

	if ( IsValid( defender ) )
	{
		string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( defender )
		RuiSetAsset( rui, "fighterIcon", GetTokenCoinImageFromGearRef( fighterRef ) )
	}

}

void function ServerToClient_DisplayBlockHintMessaging( int hintIndex )
{

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	if ( WeaponUtilityBlock_IsPlayerBlocking( player ) )
		return

	string hintText = ""
	asset icon = $""
	string soundToPlay = ""

	switch( hintIndex )
	{
		case eBlockMessaging.START_BLOCK:
			hintText = "#FIGHTERS_GEAR_MELEE_START_BLOCK_HINT"
			icon = ICON_BLOCKED_DAMAGE
			break
		case eBlockMessaging.NOT_ENOUGH_GAUGE:
			HidePlayerHint( "#FIGHTERS_GEAR_MELEE_START_BLOCK_HINT" )
			hintText = "#FIGHTER_GEAR_MELEE_BLOCK_NOT_ENOUGH_GAUGE"
			break
		case eBlockMessaging.GAUGE_EMPTY:
			hintText = "#FIGHTER_GEAR_MELEE_BLOCK_GAUGE_EMPTY"
			break
		default:
			hintText = "INVALID HINT INDEX!!!!"
			break
	}

	AddPlayerHint( 2.0, 0.25, icon, hintText )
	if ( soundToPlay != "" )
	{
		EmitSoundOnEntity( player, soundToPlay )
	}

}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____VFX___________________________(){}
#endif








































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____MELEE___________________________(){}
#endif

void function FightersGear_SetupMeleeSettings()
{
	{
		MeleeSettings settings = { veticalAngle = 30, 	horizonalAngle = 70,	attackRange = 100, 	damage = 30 }
		file.meleeSettings["standing_punch"] <- settings
	}
	{
		MeleeSettings settings = { veticalAngle = 30, 	horizonalAngle = 70,	attackRange = 100, 	damage = 30 }
		file.meleeSettings["standing_kick"] <- settings
	}
	{
		MeleeSettings settings = { veticalAngle = 30, 	horizonalAngle = 180,	attackRange = 120, 	damage = 30 }
		file.meleeSettings["sprint_spin"] <- settings
	}
	{
		MeleeSettings settings = { veticalAngle = 30, 	horizonalAngle = 30,	attackRange = 150, 	damage = 30 }
		file.meleeSettings["sprint_knee"] <- settings
	}
	{
		MeleeSettings settings = { veticalAngle = 30, 	horizonalAngle = 30,	attackRange = 120, 	damage = 30 }
		file.meleeSettings["sprint_punch"] <- settings
	}
	{
		MeleeSettings settings = { veticalAngle = 30, 	horizonalAngle = 30,	attackRange = 150, 	damage = 30 }
		file.meleeSettings["slide_kick"] <- settings
	}
	{
		MeleeSettings settings = { veticalAngle = 50, 	horizonalAngle = 30,	attackRange = 150, 	damage = 30 }
		file.meleeSettings["slide_punch"] <- settings
	}
	{
		MeleeSettings settings = { veticalAngle = 30, 	horizonalAngle = 30,	attackRange = 150, 	damage = 30 }
		file.meleeSettings["slide_dive"] <- settings
	}
	{
		MeleeSettings settings = { veticalAngle = 45, 	horizonalAngle = 30,	attackRange = 150, 	damage = 30 }
		file.meleeSettings["jump_attack"] <- settings
	}
	{
		MeleeSettings settings = { veticalAngle = 45, 	horizonalAngle = 30,	attackRange = 150, 	damage = 40 }
		file.meleeSettings["jump_jackhammer"] <- settings
	}
}

MeleeSettings function GetMeleeSettingsForAttack( entity attacker, entity weapon )
{
	MeleeSettings meleeSettings
	if ( attacker in file.lastMeleeAttackType )
	{
		string settings = file.lastMeleeAttackType[attacker]
		if ( settings in file.meleeSettings )
		{
			meleeSettings = clone( file.meleeSettings[ settings ] )
		}
	}

	meleeSettings.attackRange = weapon.GetWeaponSettingFloat( eWeaponVar.melee_range )
	meleeSettings.veticalAngle = weapon.GetWeaponSettingFloat( eWeaponVar.melee_lunge_target_angle )
	meleeSettings.horizonalAngle = weapon.GetWeaponSettingFloat( eWeaponVar.melee_lunge_target_angle )

	return meleeSettings
}


bool function FightersGear_TryMultiAttack( entity attacker, entity weapon, int impactTableOverride )
{
	if ( !FightersGear_WeaponIsFightersGear( weapon ) )
		return false

	MeleeSettings settings = GetMeleeSettingsForAttack( attacker, weapon )

	array<entity> hitList = PlayerMelee_MultiAttackTrace( attacker, settings.attackRange, settings.horizonalAngle, settings.veticalAngle,
				(int function( entity blockingEntity ) {
			return TitanSword_CanGoThroughBlockingEntity( blockingEntity ) 
		}),
				(bool function( entity attacker, entity target ) : ( weapon ) {
			return IsValidMeleeAttackTarget( attacker, null, weapon, target ) 
		}),
				(void function( entity attacker, table attackInfo ) : ( weapon, impactTableOverride ) {
			FightersGear_OnMultiAttackHit( attacker, attackInfo, weapon, impactTableOverride ) 
		}) )

	bool attackerWhiffed = true
	foreach ( target in hitList )
	{
		if ( IsValid( target ) && !IsFriendlyTeam( target.GetTeam(), attacker.GetTeam() ) )
		{
			attackerWhiffed = false
			thread FightersGear_IncreaseMeleeCombo_Thread( attacker )
			break
		}
	}

	if ( attackerWhiffed )
	{
		FightersGear_ResetMeleeCombo( attacker )
	}

	return hitList.len() > 0
}


void function FightersGear_OnMultiAttackHit( entity attacker, table attackInfo, entity meleeAttackWeapon, int impactTableOverride )
{
	Melee_Attack( attacker, meleeAttackWeapon, impactTableOverride, attackInfo ) 
}

void function FightersGear_ScriptAnimEventCallback( entity ent, string parameter )
{
	entity weapon = TryResolveScriptAnimWindowWeapon( ent )

	if ( !IsValid( weapon ) || weapon.GetWeaponClassName() != WEAPON_FIGHTERS_GEAR_MELEE_REF )
		return

	file.lastMeleeAttackType[ent] <- parameter

}































