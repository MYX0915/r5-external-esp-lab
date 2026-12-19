
global function MpWeaponBreachbeamsaberPrimary_Init

global function OnWeaponActivate_weapon_agnostic_breachbeamsaber_primary
global function OnWeaponDeactivate_weapon_agnostic_breachbeamsaber_primary
global function OnWeaponOwnerChanged_weapon_agnostic_breachbeamsaber_primary

const int AGNOSTIC_BREACHBEAMSABER_WEAPON_GUID = 1285763307

const string AGNOSTIC_BREACHBEAMSABER_ACTIVATED_SIGNAL_NAME = "agnostic_breachbeamsaber_activated"
const string AGNOSTIC_BREACHBEAMSABER_DEACTIVATED_SIGNAL_NAME = "agnostic_breachbeamsaber_deactivated"
const string AGNOSTIC_BREACHBEAMSABER_STOP_PERSISTENT_FX_SCRIPT_ANIM_WINDOW_CALLBACK_NAME = "agnostic_breachbeamsaber_stop_persistent_fx"

const string SABER_FX_BASE_IDLE_FP = $"P_beamsaber_core"
const string SABER_FX_BASE_IDLE_3P = $"P_beamsaber_3p"
const string SABER_FX_BASE_IDLE_LOBBY = $"P_beamsaber_core_lobby"

const int BODY_GROUP_INVALID = -1
const int DISABLED_BLADE_BODY_GROUP = 1
const float DEFAULT_FX_FADE_TIME_SECONDS = 2.0







const array<asset> AGNOSTIC_BREACHBEAMSABER_FX_ASSETS_REFERENCES = [
	$"P_beamsaber_core",
	$"P_beamsaber_core_rc01",
	$"P_beamsaber_core_rc02",
	$"P_beamsaber_core_rc03",
	$"P_beamsaber_core_lobby",
	$"P_beamsaber_core_lobby_rc01",
	$"P_beamsaber_core_lobby_rc02",
	$"P_beamsaber_core_lobby_rc03",
	$"P_beamsaber_3p",
	$"P_beamsaber_3p_rc01",
	$"P_beamsaber_3p_rc02",
	$"P_beamsaber_3p_rc03",
	$"P_beamsaber_headSlice_Sparks",
	$"P_beamsaber_headSlice_Sparks_rc01",
	$"P_beamsaber_headSlice_Sparks_rc02",
	$"P_beamsaber_headSlice_Sparks_rc03",
	$"P_beamsaber_activate",
	$"P_beamsaber_activate_rc01",
	$"P_beamsaber_activate_rc02",
	$"P_beamsaber_activate_rc03",
	$"P_beamsaber_deactivate",
	$"P_beamsaber_deactivate_rc01",
	$"P_beamsaber_deactivate_rc02",
	$"P_beamsaber_deactivate_rc03",
	$"P_beamsaber_headSlice_end",
	$"P_beamsaber_headSlice_end_rc01",
	$"P_beamsaber_headSlice_end_rc02",
	$"P_beamsaber_headSlice_end_rc03",
	$"P_beamsaber_swipe_1p",
	$"P_beamsaber_swipe_1p_rc01",
	$"P_beamsaber_swipe_1p_rc02",
	$"P_beamsaber_swipe_1p_rc03",
	$"P_beamsaber_swipe_3p",
	$"P_beamsaber_swipe_3p_rc01",
	$"P_beamsaber_swipe_3p_rc02",
	$"P_beamsaber_swipe_3p_rc03",

]

void function MpWeaponBreachbeamsaberPrimary_Init()
{

		
		
		AddCallback_OnItemFlavorRegistered( eItemType.melee_skin, void function( ItemFlavor skin ) {
			ItemFlavor weapon = ItemFlavor_GetParentFlavorOFType( skin, eItemType.melee_weapon )
			if ( ItemFlavor_GetGUID( weapon ) == AGNOSTIC_BREACHBEAMSABER_WEAPON_GUID )
			{
				PrecacheAllParticleSystemsOfMeleeSkinVfxAliases( skin )
			}
		} )


	RegisterScriptAnimWindowCallbacks(
		AGNOSTIC_BREACHBEAMSABER_STOP_PERSISTENT_FX_SCRIPT_ANIM_WINDOW_CALLBACK_NAME,
		OnStopPersistentFxScriptAnimWindowStart,
		OnStopPersistentFxScriptAnimWindowStop )

	RegisterSignal( AGNOSTIC_BREACHBEAMSABER_ACTIVATED_SIGNAL_NAME )
	RegisterSignal( AGNOSTIC_BREACHBEAMSABER_DEACTIVATED_SIGNAL_NAME )
}

void function OnWeaponActivate_weapon_agnostic_breachbeamsaber_primary( entity weapon )
{
	
	
	weapon.Signal( AGNOSTIC_BREACHBEAMSABER_ACTIVATED_SIGNAL_NAME )

	StartPersistentFx_1P( weapon )
	StartPersistentFx_3P( weapon )
	SetSaberBodyGroupVisible( weapon, true )
}

void function OnWeaponDeactivate_weapon_agnostic_breachbeamsaber_primary( entity weapon )
{
	weapon.Signal( AGNOSTIC_BREACHBEAMSABER_DEACTIVATED_SIGNAL_NAME )

	if ( IsValid( weapon ) )
		thread WaitAndNotifyDeactivatedRecentlyThread( weapon ) 

	
	StopPersistentFx_3P( weapon )
}

void function SetSaberBodyGroupVisible( entity weapon, bool isVisible )
{







}

void function OnWeaponOwnerChanged_weapon_agnostic_breachbeamsaber_primary( entity weapon, WeaponOwnerChangedParams changeParams )
{
	entity owner = changeParams.newOwner
	if ( !IsValid( owner ) )
		return

	EHI ownerEHI = ToEHI( owner )
	if ( !EHIHasValidScriptStruct( ownerEHI ) ) 
	{
		Warning( "%s : ownerEHI '%s' has no valid SS! OnWeaponOwnerChanged is being called before ShEHI_OnPlayerCreated?", FUNC_NAME(), string( ownerEHI ) )
		return
	}

	AddCallback_ItemFlavorLoadoutSlotDidChange_SpecificPlayer( ownerEHI, Loadout_Character(), OnCharacterChanged, false )
}

void function OnCharacterChanged( EHI playerEHI, ItemFlavor character )
{
	entity player = FromEHI( playerEHI )
	if ( !IsValid( player ) )
		return

	entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 )
	if ( !IsValid( weapon ) || weapon.GetWeaponClassName() != "mp_weapon_agnostic_breachbeamsaber_primary" )
		return

	
	weapon.StopWeaponEffect( $"P_beamsaber_core", $"P_beamsaber_3p" )
	weapon.StopWeaponEffect( $"P_beamsaber_core_rc01", $"P_beamsaber_3p_rc01" )
	weapon.StopWeaponEffect( $"P_beamsaber_core_rc02", $"P_beamsaber_3p_rc02" )
	weapon.StopWeaponEffect( $"P_beamsaber_core_rc03", $"P_beamsaber_3p_rc03" )

	OnWeaponActivate_weapon_agnostic_breachbeamsaber_primary( weapon )
}

void function WaitAndNotifyDeactivatedRecentlyThread( entity weapon )
{
	entity owner =  weapon.GetOwner()
	if ( !IsValid( owner ) )
		return

	owner.EndSignal( "OnDestroy" )
	owner.EndSignal( "OnDeath" )

	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( AGNOSTIC_BREACHBEAMSABER_ACTIVATED_SIGNAL_NAME  )
	weapon.EndSignal( AGNOSTIC_BREACHBEAMSABER_DEACTIVATED_SIGNAL_NAME  )

	OnThreadEnd(
		function( string signalID ) : ( weapon )
		{
			if ( IsValid( weapon ) )
			{
				StopPersistentFx_1P( weapon )
				SetSaberBodyGroupVisible( weapon, false )
			}
		}
	)

	int frameCount = 0
	float startTime = Time()
	while ( ! owner.IsMantling() && Time() - startTime < DEFAULT_FX_FADE_TIME_SECONDS )
		wait 0.25 
}

void function OnStopPersistentFxScriptAnimWindowStart( entity ent, string parameter )
{
	entity weapon = TryResolveScriptAnimWindowWeapon( ent )
	if ( IsValid( weapon ) )
	{
		StopPersistentFx_1P( weapon )
	}
}

void function OnStopPersistentFxScriptAnimWindowStop( entity ent, string parameter )
{
	entity weapon = TryResolveScriptAnimWindowWeapon( ent )
	if ( IsValid( weapon ) )
	{
		StartPersistentFx_1P( weapon )
	}
}

void function StartPersistentFx_1P( entity weapon )
{
	
	
	
	if ( weapon.GetItemFlavorGUID() != 0 )
	{
		weapon.e.activatedWeaponEffects = true

		weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( SABER_FX_BASE_IDLE_FP ), $"", "FX_blade_1", true )
	}
}

void function StartPersistentFx_3P( entity weapon )
{
	
	
	
	if ( weapon.GetItemFlavorGUID() != 0 )
	{
		weapon.PlayWeaponEffect( $"", weapon.VfxGetRealFromAlias( SABER_FX_BASE_IDLE_3P ), "FX_blade_1", true )
	}
}

void function StopPersistentFx_1P( entity weapon )
{
	if ( weapon.e.activatedWeaponEffects ) 
	{
		weapon.StopWeaponEffect( weapon.VfxGetRealFromAlias( SABER_FX_BASE_IDLE_FP ), $"" )
	}
}

void function StopPersistentFx_3P( entity weapon )
{
	weapon.StopWeaponEffect( $"", weapon.VfxGetRealFromAlias( SABER_FX_BASE_IDLE_3P ) )
}


