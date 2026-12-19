global function MpWeaponRivnationPrimary_Init

global function OnWeaponActivate_weapon_agnostic_rivnation_primary
global function OnWeaponDeactivate_weapon_agnostic_rivnation_primary

const int AGNOSTIC_RIVNATION_WEAPON_GUID = 186735569

const string BAT_FX_ALIAS_BASE_THRUSTER_L_1P = "P_bat_base_thruster"
const string BAT_FX_ALIAS_BASE_THRUSTER_R_1P = "P_bat_base_thruster"
const string BAT_FX_ALIAS_BASE_THRUSTER_L_3P = "P_bat_base_thruster_3P"
const string BAT_FX_ALIAS_BASE_THRUSTER_R_3P = "P_bat_base_thruster_3P"
const string BAT_FX_ALIAS_BASE_THRUSTER_COVER_L_1P = "P_bat_base_thruster_shell_l"
const string BAT_FX_ALIAS_BASE_THRUSTER_COVER_R_1P = "P_bat_base_thruster_shell_r"
const string BAT_FX_ALIAS_BASE_THRUSTER_COVER_L_3P = "P_bat_base_3P"
const string BAT_FX_ALIAS_BASE_THRUSTER_COVER_R_3P = "P_bat_base_3P"


const asset BAT_FX_RT01_INSP_BBTR_THRUSTER_BRN_FP = $"P_bat_rt01_insp_bttr_thruster_burn"
const asset BAT_FX_RT01_INSP_BTTR_THRUSTER_INIT_FP = $"P_bat_rt01_insp_bttr_thruster_init"
const asset BAT_FX_RT01_INSP_BTTR_PANELS_INIT_FP = $"P_bat_rt01_insp_bttr_panels_init"
const asset BAT_FX_RT01_INSP_DRN_THRUSTER_SWIPE_FP = $"P_bat_rt01_insp_drone_thruster_swipe"


const asset BAT_FX_RT02_INSP_BBTR_THRUSTER_BRN_FP = $"P_bat_rt02_insp_bttr_thruster_burn"
const asset BAT_FX_RT02_INSP_BTTR_THRUSTER_INIT_FP = $"P_bat_rt02_insp_bttr_thruster_init"
const asset BAT_FX_RT02_INSP_BTTR_PANELS_INIT_FP = $"P_bat_rt02_insp_bttr_panels_init"
const asset BAT_FX_RT02_INSP_DRN_THRUSTER_SWIPE_FP = $"P_bat_rt02_insp_drone_thruster_swipe"


const asset BAT_FX_RT03_INSP_BBTR_THRUSTER_BRN_FP = $"P_bat_rt03_insp_bttr_thruster_burn"
const asset BAT_FX_RT03_INSP_BTTR_THRUSTER_INIT_FP = $"P_bat_rt03_insp_bttr_thruster_init"
const asset BAT_FX_RT03_INSP_BTTR_PANELS_INIT_FP = $"P_bat_rt03_insp_bttr_panels_init"
const asset BAT_FX_RT03_INSP_DRN_THRUSTER_SWIPE_FP = $"P_bat_rt03_insp_drone_thruster_swipe"

const string BAT_STOP_THRUSTER_FX_SCRIPT_ANIM_WINDOW_CALLBACK_NAME = "agnostic_rivnation_stop_thruster_fx"

const string AGNOSTIC_RIVNATION_ACTIVATED_SIGNAL_NAME = "agnostic_rivnation_activated"
const string AGNOSTIC_RIVNATION_DEACTIVATED_SIGNAL_NAME = "agnostic_rivnation_deactivated"






const array<asset> BAT_FX_ASSETS_REFERENCES = [
	$"P_bat_base_thruster",
	$"P_bat_base_thruster_3P",
	$"P_bat_base_thruster_shell_l",
	$"P_bat_base_thruster_shell_r",
	$"P_bat_base_3P",

	
	$"P_bat_rt01_base_thruster",
	$"P_bat_rt01_base_thruster_3P",
	$"P_bat_rt01_base_thruster_shell_l",
	$"P_bat_rt01_base_thruster_shell_r",
	$"P_bat_rt01_base_3P",

	
	$"P_bat_rt02_base_thruster",
	$"P_bat_rt02_base_thruster_3P",
	$"P_bat_rt02_base_thruster_shell_l",
	$"P_bat_rt02_base_thruster_shell_r",
	$"P_bat_rt02_base_3P",

	
	$"P_bat_rt03_base_thruster",
	$"P_bat_rt03_base_thruster_3P",
	$"P_bat_rt03_base_thruster_shell_l",
	$"P_bat_rt03_base_thruster_shell_r",
	$"P_bat_rt03_base_3P",

	
	BAT_FX_RT01_INSP_BBTR_THRUSTER_BRN_FP,
	BAT_FX_RT01_INSP_BTTR_THRUSTER_INIT_FP,
	BAT_FX_RT01_INSP_BTTR_PANELS_INIT_FP,
	BAT_FX_RT01_INSP_DRN_THRUSTER_SWIPE_FP,

	
	BAT_FX_RT02_INSP_BBTR_THRUSTER_BRN_FP,
	BAT_FX_RT02_INSP_BTTR_THRUSTER_INIT_FP,
	BAT_FX_RT02_INSP_BTTR_PANELS_INIT_FP,
	BAT_FX_RT02_INSP_DRN_THRUSTER_SWIPE_FP,

	
	BAT_FX_RT03_INSP_BBTR_THRUSTER_BRN_FP,
	BAT_FX_RT03_INSP_BTTR_THRUSTER_INIT_FP,
	BAT_FX_RT03_INSP_BTTR_PANELS_INIT_FP,
	BAT_FX_RT03_INSP_DRN_THRUSTER_SWIPE_FP
]


void function MpWeaponRivnationPrimary_Init()
{

		
		AddCallback_OnItemFlavorRegistered( eItemType.melee_skin, void function( ItemFlavor skin ) {
			ItemFlavor weapon = ItemFlavor_GetParentFlavorOFType( skin, eItemType.melee_weapon )
			if ( ItemFlavor_GetGUID( weapon ) == AGNOSTIC_RIVNATION_WEAPON_GUID )
			{
				PrecacheAllParticleSystemsOfMeleeSkinVfxAliases( skin )
			}
		} )


	RegisterScriptAnimWindowCallbacks(
		BAT_STOP_THRUSTER_FX_SCRIPT_ANIM_WINDOW_CALLBACK_NAME,
		OnBatStopThrusterFxScriptAnimWindowStart,
		OnBatStopThrusterFxScriptAnimWindowStop )

	RegisterSignal( AGNOSTIC_RIVNATION_ACTIVATED_SIGNAL_NAME )
	RegisterSignal( AGNOSTIC_RIVNATION_DEACTIVATED_SIGNAL_NAME )
}

void function OnWeaponActivate_weapon_agnostic_rivnation_primary( entity weapon )
{
	
	
	weapon.Signal( AGNOSTIC_RIVNATION_ACTIVATED_SIGNAL_NAME )

	StartThrusterEffects( weapon )
}

void function OnWeaponDeactivate_weapon_agnostic_rivnation_primary( entity weapon )
{
	weapon.Signal( AGNOSTIC_RIVNATION_DEACTIVATED_SIGNAL_NAME )

	
	
	
	
	if ( IsValid( weapon ) )
		thread WaitAndNotifyDeactivatedRecentlyThread( weapon )
}

void function WaitAndNotifyDeactivatedRecentlyThread( entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( AGNOSTIC_RIVNATION_ACTIVATED_SIGNAL_NAME  )
	weapon.EndSignal( AGNOSTIC_RIVNATION_DEACTIVATED_SIGNAL_NAME  )

	OnThreadEnd(
		function() : ( weapon )
		{
			if ( IsValid( weapon ) )
			{
				StopThrusterEffects( weapon )
			}
		}
	)

	wait 2.0
}

void function StartThrusterEffects( entity weapon )
{
	
	
	
	if ( weapon.GetItemFlavorGUID() != 0 )
	{
		weapon.e.activatedWeaponEffects = true

		weapon.PlayWeaponEffect(
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_L_1P ),
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_L_3P ),
			"fx_top_jet_l", true )
		weapon.PlayWeaponEffect(
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_R_1P ),
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_R_3P ),
			"fx_top_jet_r", true )
		weapon.PlayWeaponEffect(
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_COVER_L_1P ),
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_COVER_L_3P ),
			"fx_top_jet_cover_l", true )
		weapon.PlayWeaponEffect(
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_COVER_R_1P ),
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_COVER_R_3P ),
			"fx_top_jet_cover_r", true )
	}
}

void function StopThrusterEffects( entity weapon )
{
	if ( weapon.e.activatedWeaponEffects )
	{
		weapon.StopWeaponEffect(
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_L_1P ),
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_L_3P ) )
		weapon.StopWeaponEffect(
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_R_1P ),
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_R_3P ) )
		weapon.StopWeaponEffect(
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_COVER_L_1P ),
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_COVER_L_3P ) )
		weapon.StopWeaponEffect(
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_COVER_R_1P ),
			weapon.VfxGetRealFromAlias( BAT_FX_ALIAS_BASE_THRUSTER_COVER_R_3P ) )
	}
}

void function OnBatStopThrusterFxScriptAnimWindowStart( entity ent, string parameter )
{
	entity weapon = TryResolveScriptAnimWindowWeapon( ent )
	if ( IsValid( weapon ) )
	{
		StopThrusterEffects( weapon )
	}
}

void function OnBatStopThrusterFxScriptAnimWindowStop( entity ent, string parameter )
{
	entity weapon = TryResolveScriptAnimWindowWeapon( ent )
	if ( IsValid( weapon ) )
	{
		StartThrusterEffects( weapon )
	}
}