
global function Utility_Weapon_Mods_Init

global function DoesModExist
global function DoesModExistFromWeaponClassName
global function IsModActive
global function GetValidLootModsInstalled
global function GetNonInstallableWeaponMods
global function GetNonInstallableTrackableWeaponMods
global function GetWeaponMods
global function WeaponHasSameMods
























global function EnergyChoke_OnWeaponModCommandCheckMods


global function AddCallback_OnPlayerAddedWeaponMod
global function AddCallback_OnPlayerRemovedWeaponMod
global function AddCallback_OnPlayerAddedToggleWeaponMod
global function AddCallback_OnPlayerRemovedToggleWeaponMod

global function CodeCallback_OnPlayerAddedWeaponMod
global function CodeCallback_OnPlayerRemovedWeaponMod
global function CodeCallback_OnPlayerAddedToggleWeaponMod
global function CodeCallback_OnPlayerRemovedToggleWeaponMod

global function CodeCallback_GetIsModOptic















global function ServerCallback_KineticLoaderReloadedThroughSlide
global function ServerCallback_KineticLoaderReloadedThroughSlideEnd
global function ServerToClient_Activate_Smart_Reload

global function ApplyKineticLoaderFunctionality


global const string MOD_MARKSMANS_TEMPO = "hopup_marksmans_tempo"
global const string MOD_MARKSMANS_TEMPO_ACTIVE = "marksmans_tempo_active"
global const string MOD_MARKSMANS_TEMPO_BUILDUP = "marksmans_tempo_buildup"
global const string MARKSMANS_TEMPO_REQUIRED_SHOTS_SETTING = "marksmans_tempo_required_shots"
global const string MARKSMANS_TEMPO_GRACE_TIME_SETTING = "marksmans_tempo_grace_time"
global const string MARKSMANS_TEMPO_GRACE_TIME_IN_TEMPO_SETTING = "marksmans_tempo_grace_time_in_tempo"
global const string MARKSMANS_TEMPO_FADEOFF_MATCH_GRACE_TIME = "marksmans_tempo_fadeoff_match_grace_time"
global const string MARKSMANS_TEMPO_FADEOFF_ON_PERFECT_MOMENT_SETTING = "marksmans_tempo_fadeoff_on_perfect_moment"	
global const string MARKSMANS_TEMPO_FADEOFF_ON_FIRE_SETTING = "marksmans_tempo_fadeoff_on_fire"
global const string MARKSMANS_TEMPO_FADEOFF_THREAD_ABORT = "marksmans_tempo_fadeoff_abort"


global function MarksmansTempo_Validate
global function MarksmansTempo_OnActivate
global function MarksmansTempo_OnDeactivate
global function MarksmansTempo_AbortFadeoff
global function MarksmansTempo_SetPerfectTempoMoment
global function MarksmansTempo_OnFire
global function MarksmansTempo_RemoveTempo
global function MarksmansTempo_ClearTempo


const array<string> EXTRA_WEAPON_MODS_MUST_BE_ON_PLAYER = [ 
	"rampart_gunner"
	, "sparrow_supplied"
]

global enum eShatterRoundsTypes
{
	STANDARD,
	SHATTER_TRI,

	_count
}
global const string SHATTER_ROUNDS_HOPUP_MOD = "hopup_shatter_rounds"
global const string SHATTER_ROUNDS_ALTFIRE_MOD = "altfire_shatter"
global const string SHATTER_ROUNDS_HIPFIRE_MOD = "shatter_rounds_hipfire"
global const string SHATTER_ROUNDS_THINK_END_SIGNAL = "shatter_rounds_think_end"
global const string SHATTER_ROUNDS_ADS_THINK_THREAD_ABORT_SIGNAL = "shatter_rounds_ads_think_end"
global function ShatterRounds_UpdateShatterRoundsThink





global const string ENERGIZED_MOD = "energized"

global const string SMART_RELOAD_HOPUP = "hopup_smart_reload"
global const string LMG_FAST_RELOAD_MOD = "fast_reload_mod"
global const string LMG_OVERLOADED_AMMO_MOD = "overloaded_ammo"
global const string END_SMART_RELOAD = "end_smart_reload_functionality"
global const string ULTIMATE_ACTIVE_MOD_STRING = "ultimate_active"

const vector LOWAMMO_UI_COLOR = <0, 255, 0> / 255.0
const vector OVERLOADAMMO_UI_COLOR = <0, 200, 200> / 255.0
const vector OUTOFAMMO_UI_COLOR = <255, 65, 65> / 255.0
const vector NORMALAMMO_UI_COLOR = ZERO_VECTOR

global const string OVERLOAD_AMMO_SETTING = "smart_reload_overload_ammo_required"
global const string LOW_AMMO_FAC_SETTING = "low_ammo_fraction"
global const string SMART_RELOAD_LOW_AMMO_FRAC_SETTING = "smart_reload_low_ammo_fraction"

global struct SmartReloadSettings
{
	int OverloadedAmmo
	float LowAmmoFrac
}

const int MIN_AMMO_REQUIRED = -1
const int MAX_AMMO_REQUIRED = 11

global function OnWeaponActivate_Smart_Reload
global function OnWeaponDeactivate_Smart_Reload
global function OnWeaponReload_Smart_Reload


global struct KineticLoaderSettings
{
	float  loadDelay
	float  additiveDelay
	float  maxDelay
	int    ammoToLoad
	string kineticLoaderSFX
}

global function OnWeaponActivate_Kinetic_Loader
global function OnWeaponDeactivate_Kinetic_Loader

global const string END_KINETIC_LOADER = "end_kinetic_loader_functionality"
global const string KINETIC_LOADER_HOPUP = "hopup_kinetic_loader"
global const string END_KINETIC_LOADER_CHOKE = "end_kinetic_loader_choke_functionality"

global const string KINETIC_LOAD_DELAY_SETTING = "kinetic_load_delay"
global const string KINETIC_LOAD_ADDITIVE_DELAY_SETTING = "kinetic_load_additive_delay"
global const string KINETIC_LOAD_MAX_DELAY_SETTING = "kinetic_load_max_delay"
global const string KINETIC_AMMO_TO_LOAD_SETTING = "kinetic_ammo_to_load"
global const string KINETIC_LOAD_SFX_SETTING = "kinetic_load_sfx"

global const string END_KINETIC_LOADER_RUI = "end_kinetic_loader_functionality"












global const string EXECUTIONER_MOD = "hopup_executioner"






struct
{

	array<void functionref( entity, entity, string )> playerAddedWeaponModCallbacks
	array<void functionref( entity, entity, string )> playerRemovedWeaponModCallbacks
	array<void functionref( entity, entity, string )> playerAddedToggleWeaponModCallbacks
	array<void functionref( entity, entity, string )> playerRemovedToggleWeaponModCallbacks


		table < entity, bool > weaponReloadedThroughSlideTable
		table < entity, int > weaponAmmoToLoadTotalTable





	array<string>				 nonInstalledModsTracked
} file


void function Utility_Weapon_Mods_Init()
{
	RegisterSignal( MARKSMANS_TEMPO_FADEOFF_THREAD_ABORT )

	RegisterSignal ( END_SMART_RELOAD )

	RegisterSignal ( END_KINETIC_LOADER )
	RegisterSignal ( END_KINETIC_LOADER_CHOKE )
	RegisterSignal( SHATTER_ROUNDS_THINK_END_SIGNAL )




		RegisterSignal ( END_KINETIC_LOADER_RUI )


	Remote_RegisterClientFunction( "ServerCallback_KineticLoaderReloadedThroughSlide", "entity", "int", 0, 32 )
	Remote_RegisterClientFunction( "ServerCallback_KineticLoaderReloadedThroughSlideEnd", "entity" )
	Remote_RegisterClientFunction( "ApplyKineticLoaderFunctionality", "entity" , "entity" )
	Remote_RegisterClientFunction( "ServerToClient_Activate_Smart_Reload", "entity" , "int", 0, 64, "float", 0.0, 1.0, 32 )




















	AddCallback_OnPlayerAddedToggleWeaponMod( ShatterRounds_OnPlayerAddedWeaponMod )

	AddCallback_OnPlayerRemovedToggleWeaponMod( ShatterRounds_OnPlayerRemovedWeaponMod )

	file.nonInstalledModsTracked = [ DRAGON_LMG_ENERGIZED_MOD, "altfire", "altfire_selectfire", "alt_ammo", "alt_ammo_crate", "altfire_double_tap", "akimbo_active", "akimbo_offhand", "akimbo_disable" ]







}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CoreFunctions___________________________(){}
#endif

bool function DoesModExist( entity weapon, string modName )
{
	array<string> mods = GetWeaponMods_Global( weapon.GetWeaponClassName() )
	return mods.contains( modName )
}

bool function DoesModExistFromWeaponClassName( string weaponName, string modName )
{
	array<string> mods = GetWeaponMods_Global( weaponName )
	return mods.contains( modName )
}


bool function IsModActive( entity weapon, string modName )
{
	array<string> activeMods = weapon.GetMods()
	return activeMods.contains( modName )
}

array<string> function GetWeaponMods( entity weaponOrProp )
{
	array<string> mods
	if ( weaponOrProp.GetNetworkedClassName() == "prop_survival" )
		mods = weaponOrProp.GetWeaponMods()
	else
		mods = weaponOrProp.GetMods()

	return mods
}

bool function WeaponHasSameMods( entity weapon, array<string> mods = [] )
{
	array hasMods = clone mods
	foreach ( mod in weapon.GetMods() )
	{
		hasMods.removebyvalue( mod )
	}

	
	return hasMods.len() == 0
}

array<string> function GetValidLootModsInstalled( entity weapon )
{
	string weaponName = GetWeaponClassName( weapon )

	if ( !SURVIVAL_Loot_IsRefValid( weaponName ) )
		return []

	bool dropOpticForKittedWeapons = ShouldDropOpticForKittedWeapon()

	if ( !dropOpticForKittedWeapons )
	{
		if ( SURVIVAL_Weapon_IsAttachmentLocked( weaponName ) )
			return []
	}

	array<string> mods = GetWeaponMods( weapon )
	array<string> validMods
	foreach ( mod in mods )
	{
		if ( SURVIVAL_Loot_IsRefValid( mod ) )
		{
			if ( dropOpticForKittedWeapons )
			{
				string attachPoint = GetAttachPointForAttachmentOnWeapon( weaponName, mod )

				if ( !SURVIVAL_Weapon_IsAttachmentLocked( weaponName ) || attachPoint == "sight" )
					validMods.append( mod )

				if ( SURVIVAL_IsAttachmentPointLocked( weaponName, attachPoint, mods ) )
					validMods.fastremovebyvalue( mod )
			}
			else
			{
				validMods.append( mod )
			}
		}
	}

	return validMods
}

array<string> function GetNonInstallableWeaponMods( entity weapon )
{
	string weaponName = GetWeaponClassName( weapon )

	if ( weapon.GetNetworkedClassName() != "prop_survival" && !SURVIVAL_Loot_IsRefValid( weaponName ) )
		return weapon.GetMods()

	bool isAttachmentLocked = SURVIVAL_Weapon_IsAttachmentLocked( weaponName )

	array<string> mods = GetWeaponMods( weapon )
	array<string> foundMods
	array<string> installedMods

	foreach ( mod in mods )
	{
		bool isAttachmentPointLocked = false
		if ( SURVIVAL_Loot_IsRefValid( mod ) )
		{
			string attachPoint = GetAttachPointForAttachmentOnWeapon( weaponName, mod )
			isAttachmentPointLocked = SURVIVAL_IsAttachmentPointLocked( weaponName, attachPoint, mods )
		}


		if ( ShouldDropOpticForKittedWeapon() )
		{
			if ( !CanAttachToWeapon( mod, weaponName ) || isAttachmentPointLocked )
				foundMods.append( mod )
			else
				installedMods.append( mod )
		}
		else
		{
			if ( !CanAttachToWeapon( mod, weaponName ) || isAttachmentPointLocked || isAttachmentLocked )
				foundMods.append( mod )
			else
				installedMods.append( mod )
		}
	}

	VerifyToggleMods( foundMods )

	return foundMods
}


entity function GetPlayerOwnerForPickup( entity pickup )
{
	entity parentEnt = pickup.GetParent()

	if ( !IsValid( parentEnt ) )
		return null

	if ( parentEnt.IsPlayer() )
		return parentEnt

	entity ownerEnt = parentEnt.GetOwner()

	if ( !IsValid( ownerEnt ) )
		return null

	if ( !ownerEnt.IsPlayer() )
		return null

	return ownerEnt
}
array<string> function GetNonInstallableTrackableWeaponMods( entity weapon )
{
	string weaponName = GetWeaponClassName( weapon )

	if ( weapon.GetNetworkedClassName() != "prop_survival" && !SURVIVAL_Loot_IsRefValid( weaponName ) )
		return weapon.GetMods()

	bool isAttachmentLocked = SURVIVAL_Weapon_IsAttachmentLocked( weaponName )

	array<string> mods = GetWeaponMods( weapon )
	array<string> trackedMods





	foreach ( mod in mods )
	{
		if ( ( !CanAttachToWeapon( mod, weaponName ) || isAttachmentLocked ) && file.nonInstalledModsTracked.contains( mod ) )
			trackedMods.append( mod )

		if ( SURVIVAL_Loot_IsRefValid( mod ) && SURVIVAL_Loot_GetLootDataByRef( mod ).lootTags.contains( "LockedHopup" ) )
			trackedMods.append( mod )
	}

	return trackedMods
}































































































































































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ExtraWeaponMods___________________________(){}
#endif

























































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CodeCallbacks___________________________(){}
#endif

void function AddCallback_OnPlayerAddedWeaponMod( void functionref( entity, entity, string ) callbackFunc )
{
	
	file.playerAddedWeaponModCallbacks.append( callbackFunc )
}

void function AddCallback_OnPlayerRemovedWeaponMod( void functionref( entity, entity, string ) callbackFunc )
{
	
	file.playerRemovedWeaponModCallbacks.append( callbackFunc )
}

void function AddCallback_OnPlayerAddedToggleWeaponMod( void functionref( entity, entity, string ) callbackFunc )
{
	
	file.playerAddedToggleWeaponModCallbacks.append( callbackFunc )
}

void function AddCallback_OnPlayerRemovedToggleWeaponMod( void functionref( entity, entity, string ) callbackFunc )
{
	
	file.playerRemovedToggleWeaponModCallbacks.append( callbackFunc )
}

void function CodeCallback_OnPlayerAddedWeaponMod( entity player, entity weapon, string mod )
{
	if ( !IsValid( player ) )
		return

	if ( !IsValid( weapon ) )
		return

	foreach ( callback in file.playerAddedWeaponModCallbacks )
	{
		callback( player, weapon, mod )
	}





}


void function CodeCallback_OnPlayerRemovedWeaponMod( entity player, entity weapon, string mod )
{
	if ( !IsValid( player ) )
		return

	if ( !IsValid( weapon ) )
		return

	foreach ( callback in file.playerRemovedWeaponModCallbacks )
	{
		callback( player, weapon, mod )
	}





}

void function CodeCallback_OnPlayerAddedToggleWeaponMod( entity player, entity weapon, string mod )
{
	if ( !IsValid( player ) )
		return

	if ( !IsValid( weapon ) )
		return

	foreach ( callback in file.playerAddedToggleWeaponModCallbacks )
	{
		callback( player, weapon, mod )
	}





}


void function CodeCallback_OnPlayerRemovedToggleWeaponMod( entity player, entity weapon, string mod )
{
	if ( !IsValid( player ) )
		return

	if ( !IsValid( weapon ) )
		return

	foreach ( callback in file.playerRemovedToggleWeaponModCallbacks )
	{
		callback( player, weapon, mod )
	}





}


bool function EnergyChoke_OnWeaponModCommandCheckMods( entity player, entity weapon, string mod, bool isAdd )
{
	weapon.ForceChargeEndNoAttack()
	weapon.Signal( END_KINETIC_LOADER_CHOKE )
	weapon.RemoveMod( "kinetic_choke" )
	if ( isAdd && weapon.HasMod( KINETIC_LOADER_HOPUP ) && mod == "choke")
	{
		if( !weapon.HasMod( "hopup_kinetic_choke" ) )
		{
			weapon.AddMod( "hopup_kinetic_choke" )
			thread KineticLoaderChokeFunctionality_ServerThink( player, weapon )
		}
	}
	else if ( !isAdd && weapon.HasMod( KINETIC_LOADER_HOPUP ) && mod == "choke")
	{
		weapon.RemoveMod( "hopup_kinetic_choke" )
	}
	return true
}

bool function CodeCallback_GetIsModOptic( entity weapon, string modName )
{
	return SURVIVAL_Loot_IsRefValid( weapon.GetWeaponClassName() ) && SURVIVAL_Loot_IsRefValid( modName ) && GetAttachPointForAttachmentOnWeapon( weapon.GetWeaponClassName(), modName ) == "sight"
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________MarksmanTempo___________________________(){}
#endif









bool function MarksmansTempo_Validate( entity weapon, MarksmansTempoSettings settings )
{
	bool hasMarksmansTempo = weapon.HasMod( MOD_MARKSMANS_TEMPO )


		if ( !InPrediction() )
			return hasMarksmansTempo


	if ( !hasMarksmansTempo )
	{
		MarksmansTempo_RemoveTempo( weapon, settings )
		return false
	}

	return true
}

void function MarksmansTempo_OnActivate( entity weapon, MarksmansTempoSettings settings )
{
	AssertIsNewThread()
	weapon.EndSignal( "OnDestroy" )


		if ( !InPrediction() )
			return









	WaitFrame()	

	bool valid = MarksmansTempo_Validate( weapon, settings )








}

void function MarksmansTempo_OnDeactivate( entity weapon, MarksmansTempoSettings settings )
{

	if ( !InPrediction() )
		return


	if ( MarksmansTempo_Validate( weapon, settings ) )
		MarksmansTempo_ClearTempo( weapon, settings )
}

void function MarksmansTempo_AbortFadeoff( entity weapon, MarksmansTempoSettings settings )
{
	weapon.Signal( MARKSMANS_TEMPO_FADEOFF_THREAD_ABORT )
}

void function MarksmansTempo_SetPerfectTempoMoment( entity weapon, MarksmansTempoSettings settings, entity player, float time, bool useOnPerfectMomentFadeoff )
{

		if ( !InPrediction() )
			return


	bool hasMarksmansTempo = weapon.HasMod( MOD_MARKSMANS_TEMPO )

	if ( hasMarksmansTempo && (!IsClient() || InPrediction()) )
	{
		weapon.SetScriptTime1( time )

		if ( useOnPerfectMomentFadeoff )
		{
			weapon.Signal( MARKSMANS_TEMPO_FADEOFF_THREAD_ABORT )
			float fadeoffDelay = time - Time()
			float fadeoffTime
			if ( settings.fadeoffMatchGraceTime > 0 )
				fadeoffTime = weapon.HasMod( MOD_MARKSMANS_TEMPO_ACTIVE ) ? settings.graceTimeInTempo : settings.graceTimeBuildup
			else
				fadeoffTime = settings.fadeoffOnPerfectMomentHit
			thread MarksmansTempo_Fadeoff( weapon, settings, fadeoffTime + fadeoffDelay )
		}
	}
}

void function MarksmansTempo_Fadeoff( entity weapon, MarksmansTempoSettings settings, float fadeTime )
{
	AssertIsNewThread()
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( settings.weaponDeactivateSignal )
	weapon.EndSignal( MARKSMANS_TEMPO_FADEOFF_THREAD_ABORT )

	wait fadeTime
	MarksmansTempo_ClearTempo( weapon, settings )
}

void function MarksmansTempo_OnFire( entity weapon, MarksmansTempoSettings settings, bool useOnFireFadeoff )
{

		if ( !InPrediction() )
			return


	weapon.RemoveMod( MOD_MARKSMANS_TEMPO_BUILDUP )
	weapon.Signal( MARKSMANS_TEMPO_FADEOFF_THREAD_ABORT )
	if ( MarksmansTempo_Validate( weapon, settings ) )
	{
		float graceTime = weapon.HasMod( MOD_MARKSMANS_TEMPO_ACTIVE ) ? settings.graceTimeInTempo : settings.graceTimeBuildup
		if ( Time() <= weapon.GetScriptTime1() + graceTime  )
		{
			int newShotCount = minint( weapon.GetScriptInt1() + 1, settings.requiredShots )
			weapon.SetScriptInt1( newShotCount )
			if ( newShotCount >= settings.requiredShots )
			{
				weapon.AddMod( MOD_MARKSMANS_TEMPO_ACTIVE )
			}

			if ( !weapon.HasMod( MOD_MARKSMANS_TEMPO_ACTIVE ) )
			{
				weapon.AddMod( MOD_MARKSMANS_TEMPO_BUILDUP )
			}

			if ( useOnFireFadeoff )
				thread MarksmansTempo_Fadeoff( weapon, settings, settings.fadeoffOnFire )
		}
		else
		{
			MarksmansTempo_ClearTempo( weapon, settings )
		}
	}
}

void function MarksmansTempo_ClearTempo( entity weapon, MarksmansTempoSettings settings )
{

		if ( !InPrediction() )
			return


	weapon.SetScriptInt1( 0 )
	MarksmansTempo_ClearMods( weapon )
}

void function MarksmansTempo_RemoveTempo( entity weapon, MarksmansTempoSettings settings )
{

		if ( !InPrediction() )
			return


	weapon.SetScriptInt1( -1 ) 
	MarksmansTempo_ClearMods( weapon )
}

void function MarksmansTempo_ClearMods( entity weapon )
{
	weapon.RemoveMod( MOD_MARKSMANS_TEMPO_ACTIVE )
	weapon.RemoveMod( MOD_MARKSMANS_TEMPO_BUILDUP )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ShatterRounds___________________________(){}
#endif









void function ShatterRounds_OnPlayerAddedWeaponMod( entity player, entity weapon, string mod )
{
	if ( mod != SHATTER_ROUNDS_ALTFIRE_MOD )
		return

	if ( !IsValid( weapon ) )
		return

	ShatterRounds_AddShatterRounds( weapon )



}


void function ShatterRounds_OnPlayerRemovedWeaponMod( entity player, entity weapon, string mod )
{
	if ( mod != SHATTER_ROUNDS_ALTFIRE_MOD )
		return

	if ( !IsValid( weapon ) )
		return

	ShatterRounds_RemoveShatterRounds( weapon )
}


void function ShatterRounds_UpdateShatterRoundsThink( entity weapon )
{
	AssertIsNewThread()
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return

	player.EndSignal( "OnDeath" )
	weapon.EndSignal( SHATTER_ROUNDS_THINK_END_SIGNAL )
	weapon.EndSignal( "OnDestroy" )

	Assert( eShatterRoundsTypes._count == 2 )

	WaitFrame()		

	int curState = -1
	while ( true )
	{
		if ( !IsValid( player ) || !IsValid( weapon ) )
			return

		if ( weapon.HasMod( SHATTER_ROUNDS_HIPFIRE_MOD ) && curState != 0 )
		{
			ShatterRounds_AddShatterRounds( weapon )
			curState = 0
		}
		else if ( !weapon.HasMod( SHATTER_ROUNDS_HIPFIRE_MOD ) && curState != 1 )
		{
			ShatterRounds_RemoveShatterRounds( weapon )
			curState = 1
		}

		WaitFrame()
	}
}

void function ShatterRounds_AddShatterRounds( entity weapon )
{





		
		


}

void function ShatterRounds_RemoveShatterRounds( entity weapon )
{





		
		

}






































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________AnvilReceiver___________________________(){}
#endif





























#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________SmartReload___________________________(){}
#endif

void function ServerToClient_Activate_Smart_Reload( entity weapon, int overloadAmmo, float lowAmmoFrac )
{
	SmartReloadSettings settings
	settings.OverloadedAmmo = overloadAmmo
	settings.LowAmmoFrac = lowAmmoFrac

	OnWeaponActivate_Smart_Reload( weapon, settings )
}




void function OnWeaponActivate_Smart_Reload( entity weapon, SmartReloadSettings settings )
{
	if ( !IsValid( weapon ) )
		return

	entity player = weapon.GetWeaponOwner()

	if ( IsValid( player ) )
	{

		int slot = GetSlotForWeapon( player, weapon )
		if ( slot >= 0 )
			weapon.w.activeOptic = SURVIVAL_GetWeaponAttachmentForPoint( player, slot, "sight" )
		else
			weapon.w.activeOptic = ""

		ApplySmartReloadFunctionality ( player, weapon, settings )
	}
}

void function ApplySmartReloadFunctionality( entity player, entity weapon, SmartReloadSettings settings )
{




	thread ApplySmartReloadFunctionality_ClientThink ( player, weapon, settings )

}

void function OnWeaponReload_Smart_Reload( entity weapon, int milestoneIndex )
{
	LootData weaponLootData = SURVIVAL_Loot_GetLootDataByRef( weapon.GetWeaponClassName() )

	SmartReloadSettings settings
	settings.OverloadedAmmo				 = GetWeaponInfoFileKeyField_GlobalInt( weaponLootData.baseWeapon, OVERLOAD_AMMO_SETTING )

	entity player = weapon.GetWeaponOwner()
	int clipCount = weapon.GetWeaponPrimaryClipCount()
	int maxClipCount = weapon.GetWeaponPrimaryClipCountMax ()
	int maxClipWithoutOverloadedAmmo = maxClipCount - settings.OverloadedAmmo
	int overFlowAmmo = clipCount - maxClipWithoutOverloadedAmmo
	string ammoType = AmmoType_GetRefFromIndex( weapon.GetWeaponAmmoPoolType() )
	int ammoPoolType = eAmmoPoolType[ ammoType ]


	if ( !weapon.HasMod( SMART_RELOAD_HOPUP ) )
	{
		weapon.RemoveMod( LMG_OVERLOADED_AMMO_MOD )
		weapon.RemoveMod( LMG_FAST_RELOAD_MOD )
	}

	if ( weapon.HasMod( LMG_FAST_RELOAD_MOD ) )
	{

		if ( !IsValid( player ) || !IsLocalViewPlayer( player ) )
			return

		EmitSoundOnEntity( player, "UI_InGame_BoostedLoader_Reload" )

	}
	else
	{






































		weapon.RemoveMod( LMG_OVERLOADED_AMMO_MOD )
	}
}























void function OnWeaponDeactivate_Smart_Reload ( entity weapon )
{
	weapon.Signal ( END_SMART_RELOAD )
	entity player = weapon.GetWeaponOwner()

	if( !IsValid( weapon ) || !IsValidPlayer( player ) )
		return













}

void function ApplySmartReloadFunctionality_ClientThink ( entity player, entity weapon, SmartReloadSettings settings )
{

		AssertIsNewThread()
		weapon.EndSignal( "OnDestroy" )
		weapon.EndSignal( END_SMART_RELOAD )

		if ( !IsValid( player ) || !IsLocalViewPlayer( player ) )
			return
		player.EndSignal( "OnDeath" )

		vector lowAmmoColor      = SrgbToLinear( LOWAMMO_UI_COLOR )
		vector normalAmmoColor   = SrgbToLinear( NORMALAMMO_UI_COLOR )
		vector overloadAmmoColor = SrgbToLinear( OVERLOADAMMO_UI_COLOR )
		vector outofAmmoColor    = SrgbToLinear( OUTOFAMMO_UI_COLOR )

		int clipCount
		int maxClipCount
		int overloadClipCount
		int maxAmmoRequiredCount
		float clipCountFrac = 1.0
		float offset = 0.05
		var rui = ClWeaponStatus_GetWeaponHudRui( player )
		var reloadRui = GetAmmoStatusHintRui()
		var crosshairRui = CreateCockpitPostFXRui( $"ui/ammo_status_hint.rpak", HUD_Z_BASE )
		var chargeBarRui = CreateCockpitPostFXRui( $"ui/crosshair_reload_hopup_bar.rpak" )

		OnThreadEnd(
			function() : ( player, weapon, rui, reloadRui, crosshairRui, chargeBarRui )
			{
				RuiDestroy( crosshairRui )
				RuiDestroy( chargeBarRui )
				RuiSetBool( reloadRui, "showHopupReloadIcon", false )
			}
		)

		while ( true )
		{
			clipCount = weapon.GetWeaponPrimaryClipCount()
			maxClipCount = weapon.GetWeaponPrimaryClipCountMax()
			overloadClipCount = maxClipCount - settings.OverloadedAmmo
			maxAmmoRequiredCount = int( maxClipCount * settings.LowAmmoFrac)
			clipCountFrac = float( clipCount) / float( maxClipCount )

			if ( weapon.HasMod( LMG_FAST_RELOAD_MOD ) && weapon.IsReloading() )
			{
				RuiSetFloat3( chargeBarRui, "bracketColor", normalAmmoColor )
				RuiSetBool( crosshairRui, "showFastReloadText", true )
				RuiSetBool( crosshairRui, "showHopupReloadBG", true )
				RuiSetBool( reloadRui, "showHopupReloadIcon", false )
			}
			else if ( weapon.HasMod( SMART_RELOAD_HOPUP ) && weapon.HasMod( LMG_OVERLOADED_AMMO_MOD ) && clipCount > overloadClipCount )
			{
				RuiSetFloat3( rui, "ammoGlowColor", overloadAmmoColor )
				RuiSetFloat3( chargeBarRui, "bracketColor", overloadAmmoColor )
				RuiSetBool( crosshairRui, "showFastReloadText", false )
				RuiSetBool( crosshairRui, "showHopupReloadBG", false )
				RuiSetBool( reloadRui, "showHopupReloadIcon", false )
				RuiSetBool( chargeBarRui, "showExtraAmmo", true )
			}
			else if ( weapon.HasMod( SMART_RELOAD_HOPUP ) && clipCount > MIN_AMMO_REQUIRED && clipCount <= maxAmmoRequiredCount )
			{
				RuiSetFloat3( rui, "ammoGlowColor", lowAmmoColor )
				RuiSetFloat3( chargeBarRui, "bracketColor", lowAmmoColor )
				RuiSetBool( reloadRui, "showHopupReloadIcon", true )
				RuiSetBool( crosshairRui, "showFastReloadText", false )
				RuiSetBool( crosshairRui, "showHopupReloadBG", false )
			}
			else if ( weapon.HasMod( SMART_RELOAD_HOPUP ) && clipCount == 0 )
			{
				RuiSetFloat3( chargeBarRui, "bracketColor", outofAmmoColor )
				RuiSetBool( crosshairRui, "showFastReloadText", false )
				RuiSetBool( reloadRui, "showHopupReloadIcon", false )
				RuiSetBool( crosshairRui, "showHopupReloadBG", false )
				RuiSetBool( chargeBarRui, "showExtraAmmo", false )
			}
			else
			{
				RuiSetFloat3( chargeBarRui, "bracketColor", normalAmmoColor )
				RuiSetFloat3( rui, "ammoGlowColor", normalAmmoColor )
				RuiSetBool( crosshairRui, "showFastReloadText", false )
				RuiSetBool( reloadRui, "showHopupReloadIcon", false )
				RuiSetBool( crosshairRui, "showHopupReloadBG", false )
				RuiSetBool( chargeBarRui, "showExtraAmmo", false )
			}

			if ( weapon.HasMod( SMART_RELOAD_HOPUP ) )
			{
				RuiSetBool( chargeBarRui, "isActive", true )
				RuiSetFloat( chargeBarRui, "energizeFrac", clipCountFrac )
				RuiSetFloat( chargeBarRui, "adsFrac", player.GetZoomFrac() )

				switch ( weapon.w.activeOptic )
				{
					case "":	
					offset = 0.05
					break
					case "optic_cq_hcog_classic":
						offset = 0.08
						break
					case "optic_cq_holosight":
						offset = 0.11
						break
					case "optic_cq_hcog_bruiser":
						offset = 0.09
						break
					case "optic_cq_holosight_variable":
						offset = 0.09
						break
					case "optic_ranged_hcog":
						offset = 0.11
						break
					case "optic_ranged_aog_variable":
						offset = 0.14
						break
					case "optic_cq_threat":
						offset = 0.07
						break
				}

				if ( weapon.HasMod( ENERGIZED_MOD ) && offset < 0.06 )
					offset = 0.06

				RuiSetFloat( chargeBarRui, "offset", offset )
			}
			WaitFrame()
		}

}

void function ApplySmartReloadFunctionality_ServerThink ( entity player, entity weapon, SmartReloadSettings settings )
{


























}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________KineticLoader___________________________(){}
#endif

void function OnWeaponActivate_Kinetic_Loader( entity weapon)
{
	if ( !IsValid( weapon ) )
		return

	if( !weapon.IsWeaponX() )
		return

	entity player = weapon.GetWeaponOwner()

	if ( IsValid( player ) )
	{
		if ( weapon.HasMod ( KINETIC_LOADER_HOPUP ) )
		{

			if ( InPrediction() )

			{
				
				if ( weapon.HasMod( "hopup_kinetic_choke" ) && weapon.HasMod( "kinetic_choke" ) )
				{
						weapon.RemoveMod( "kinetic_choke" )
				}
			}

			ApplyKineticLoaderFunctionality( player, weapon )
		}

	}
}

void function OnWeaponDeactivate_Kinetic_Loader( entity weapon )
{
	if ( !IsValid( weapon ) )
		return

	if( !weapon.IsWeaponX() )
		return

	weapon.Signal( END_KINETIC_LOADER )
	weapon.Signal( END_KINETIC_LOADER_CHOKE )


	weapon.Signal( END_KINETIC_LOADER_RUI )

}

void function ApplyKineticLoaderFunctionality( entity player, entity weapon )
{
	if ( !IsValid( weapon ) )
		return

	if( !weapon.IsWeaponX() )
		return

	if ( weapon.IsAkimboAlthand() )
		return

	if ( !IsValid( player ) )
		return

	weapon.Signal( END_KINETIC_LOADER )
	weapon.Signal( END_KINETIC_LOADER_CHOKE )







		weapon.Signal( END_KINETIC_LOADER_RUI )
		thread ApplyKineticLoader_ClientThink( player, weapon )

}

void function KineticLoaderChokeFunctionality_ServerThink( entity player, entity weapon )
{


























































}
void function KineticLoaderFunctionality_ServerThink( entity player, entity weapon )
{






































































































}
void function KineticLoaderChokeGraceWindow_ServerThink( entity player, entity weapon )
{
































































}











































void function ServerCallback_KineticLoaderReloadedThroughSlide( entity weapon, int ammoToLoadTotal )
{
	if ( !IsValid( weapon ) )
		return

	file.weaponReloadedThroughSlideTable[weapon] <- true
	file.weaponAmmoToLoadTotalTable[weapon] <- ammoToLoadTotal
}
void function ServerCallback_KineticLoaderReloadedThroughSlideEnd( entity weapon )
{
	if ( !IsValid( weapon ) )
		return

	if( weapon in file.weaponReloadedThroughSlideTable )
		delete file.weaponReloadedThroughSlideTable[ weapon ]

	if( weapon in file.weaponAmmoToLoadTotalTable )
		delete file.weaponAmmoToLoadTotalTable[ weapon ]
}


void function ApplyKineticLoader_ClientThink( entity player, entity weapon )
{

		AssertIsNewThread()
		weapon.EndSignal( "OnDestroy" )
		weapon.EndSignal( END_KINETIC_LOADER_RUI )

		if ( !IsValid( player ) || !IsLocalViewPlayer( player ) )
			return

		player.EndSignal( "OnDeath" )

		vector lowAmmoColor      = SrgbToLinear( OVERLOADAMMO_UI_COLOR )
		vector normalAmmoColor   = SrgbToLinear( NORMALAMMO_UI_COLOR )

		var rui = ClWeaponStatus_GetWeaponHudRui( player )
		var crosshairRui = CreateCockpitPostFXRui( $"ui/ammo_status_hint.rpak", HUD_Z_BASE )

		OnThreadEnd(
			function() : ( player, weapon, crosshairRui )
			{
				RuiDestroy( crosshairRui )
				if( weapon in file.weaponReloadedThroughSlideTable )
					delete file.weaponReloadedThroughSlideTable[ weapon ]

				if( weapon in file.weaponAmmoToLoadTotalTable )
					delete file.weaponAmmoToLoadTotalTable[ weapon ]
			}
		)

		if (!IsValid( weapon ) || !IsValid( player ) )
			return


		string ammoTypeRef = AmmoType_GetRefFromIndex( weapon.GetWeaponAmmoPoolType() )
		asset ammoIcon = $""
		if ( SURVIVAL_Loot_IsRefValid( ammoTypeRef ) )
		{
			LootData ammoData = SURVIVAL_Loot_GetLootDataByRef( ammoTypeRef )
			ammoIcon = ammoData.hudIcon
		}

		
		string mod = GetInstalledWeaponAttachmentForPoint( weapon, "mag" )
		int magTier = 4
		asset magIcon = $""
		LootData weaponData = SURVIVAL_GetLootDataFromWeapon( weapon )

		if ( SURVIVAL_Loot_IsRefValid ( mod ) ) 
		{
			LootData magData = SURVIVAL_Loot_GetLootDataByRef( mod )
			magTier = magData.tier
			magIcon = magData.hudIcon
		}

		float UiStartTime = -1

		while ( IsValid( weapon ) && IsValid( player ))
		{
			int ammoToLoadTotal = 0
			bool reloadedThroughSlide = false

			if( weapon in file.weaponAmmoToLoadTotalTable )
				ammoToLoadTotal = file.weaponAmmoToLoadTotalTable[ weapon ]

			if( weapon in file.weaponReloadedThroughSlideTable )
				reloadedThroughSlide = file.weaponReloadedThroughSlideTable[ weapon ]

			if ( reloadedThroughSlide )
			{
				if( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) == weapon  )
				{
					if( UiStartTime != -1 )
					{
						RuiSetFloat( rui, "passiveHoldTime", 0 )
					}

					string ammoToLoadSting = Localize( "#WPN_HOPUP_KINETIC_LOADER_RELOAD_HINT", ammoToLoadTotal )
					RuiSetString( crosshairRui, "ammoToLoadString", ammoToLoadSting )
					RuiSetFloat3( rui, "ammoGlowColor", lowAmmoColor )
					RuiSetBool( crosshairRui, "showKineticReloadText", true )
					RuiSetBool( crosshairRui, "showHopupKineticReloadBG", true )

				}
				else
				{
					if( UiStartTime == -1 )
					{
						UiStartTime = Time()
						RuiSetFloat3( rui, "ammoGlowColor", normalAmmoColor )
						RuiSetBool( crosshairRui, "showKineticReloadText", false )
						RuiSetBool( crosshairRui, "showHopupKineticReloadBG", false )
					}

					if ( !GetCurrentPlaylistVarBool( "hud_hide_infopopup", false ) )
					{

						PopupData data
						data.popupType = ePopupType.PASSIVE
						data.popupSlot = eHopupPopupSlot.PASSIVE
						data.slotKey = "passive"
						data.passiveTier = magTier
						data.passiveAltTier = weaponData.tier
						data.passiveWeaponIcon = weapon.GetWeaponSettingAsset( eWeaponVar.hud_icon )
						data.passiveDesc = Localize( "#WPN_HOPUP_KINETIC_LOADER_RELOAD_HINT", ammoToLoadTotal )
						data.passiveMagIcon = magIcon
						data.passiveAmmoIcon = ammoIcon
						data.displayMagDetails = true

						
						float timeDiff = Time() - UiStartTime
						data.holdTime = max( timeDiff, HOPUP_POPUP_HOLD_TIME )

						HopupPopupQueue_ShowPopup( data )
					}
				}
			}
			else
			{
				UiStartTime = -1

				RuiSetFloat3( rui, "ammoGlowColor", normalAmmoColor )
				RuiSetBool( crosshairRui, "showKineticReloadText", false )
				RuiSetBool( crosshairRui, "showHopupKineticReloadBG", false )
			}

			WaitFrame()
		}

}



























































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________HammerPoints___________________________(){}
#endif








#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________Executioner___________________________(){}
#endif











































































