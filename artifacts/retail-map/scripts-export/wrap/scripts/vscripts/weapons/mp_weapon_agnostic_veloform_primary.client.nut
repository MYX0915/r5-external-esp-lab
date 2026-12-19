global function MpWeaponVeloformPrimary_Init

global function OnWeaponActivate_weapon_agnostic_veloform_primary
global function OnWeaponDeactivate_weapon_agnostic_veloform_primary




const int AGNOSTIC_VELOFORM_WEAPON_GUID = 801929125

const string FX_ALIAS_BLADE_LONG_1P = "P_veloform_blade_long_1p"
const string FX_ALIAS_FIN_LONG_1P = "P_veloform_fin_long_1p"
const string FX_ALIAS_FIN2_LONG_1P = "P_veloform_fin2_long_1p"
const string FX_ALIAS_BLADE_SHORT_1P = "P_veloform_blade_short_1p"
const string FX_ALIAS_FIN_SHORT_1P = "P_veloform_fin_short_1p"
const string FX_ALIAS_BLADE_LONG_3P = "P_veloform_blade_long_3p"
const string FX_ALIAS_BLADE_SHORT_3P = "P_veloform_blade_short_3p"
const string FX_ALIAS_BRAKELIGHT_LONG_1P = "P_veloform_brakelight_long_1p"
const string FX_ALIAS_BRAKELIGHT_SHORT_1P = "P_veloform_brakelight_short_1p"

const string AGNOSTIC_VELOFORM_ACTIVATED_SIGNAL_NAME = "agnostic_veloform_activated"
const string AGNOSTIC_VELOFORM_DEACTIVATED_SIGNAL_NAME = "agnostic_veloform_deactivated"






const array<asset> AGNOSTIC_VELOFORM_FX_ASSETS_REFERENCES = [
	$"P_veloform_blade_long_1p",
	$"P_veloform_blade_short_1p",
	$"P_veloform_blade_long_3p",
	$"P_veloform_blade_short_3p",
	$"P_veloform_fin_long_1p",
	$"P_veloform_fin2_long_1p",
	$"P_veloform_fin_short_1p",
	$"P_veloform_brakelight_long_1p",
	$"P_veloform_brakelight_short_1p",
	$"P_veloform_swipe_1P",
	$"P_veloform_swipe_3P",
	$"P_veloform_brakelight_long_1p",
	$"P_veloform_brakelight_short_1p",
	$"P_veloform_swipe_3P_short",

	$"P_veloform_blade_long_rt1_1p",
	$"P_veloform_blade_short_rt1_1p",
	$"P_veloform_blade_long_rt1_3p",
	$"P_veloform_blade_short_rt1_3p",
	$"P_veloform_fin_long_rt1_1p",
	$"P_veloform_fin2_long_rt1_1p",
	$"P_veloform_fin_short_rt1_1p",
	$"P_veloform_brakelight_long_rt1_1p",
	$"P_veloform_brakelight_short_rt1_1p",
	$"P_veloform_swipe_rt1_1P",
	$"P_veloform_swipe_rt1_3P",
	$"P_veloform_brakelight_long_rt1_1p",
	$"P_veloform_brakelight_short_rt1_1p",
	$"P_veloform_swipe_rt1_3P_short",

	$"P_veloform_blade_long_rt2_1p",
	$"P_veloform_blade_short_rt2_1p",
	$"P_veloform_blade_long_rt2_3p",
	$"P_veloform_blade_short_rt2_3p",
	$"P_veloform_fin_long_rt2_1p",
	$"P_veloform_fin2_long_rt2_1p",
	$"P_veloform_fin_short_rt2_1p",
	$"P_veloform_brakelight_long_rt2_1p",
	$"P_veloform_brakelight_short_rt2_1p",
	$"P_veloform_swipe_rt2_1P",
	$"P_veloform_swipe_rt2_3P",
	$"P_veloform_brakelight_long_rt2_1p",
	$"P_veloform_brakelight_short_rt2_1p",
	$"P_veloform_swipe_rt2_3P_short",

	$"P_veloform_blade_long_rt3_1p",
	$"P_veloform_blade_short_rt3_1p",
	$"P_veloform_blade_long_rt3_3p",
	$"P_veloform_blade_short_rt3_3p",
	$"P_veloform_fin_long_rt3_1p",
	$"P_veloform_fin2_long_rt3_1p",
	$"P_veloform_fin_short_rt3_1p",
	$"P_veloform_brakelight_long_rt3_1p",
	$"P_veloform_brakelight_short_rt3_1p",
	$"P_veloform_swipe_rt3_1P",
	$"P_veloform_swipe_rt3_3P",
	$"P_veloform_brakelight_long_rt3_1p",
	$"P_veloform_brakelight_short_rt3_1p",
	$"P_veloform_swipe_rt3_3P_short",
]

void function MpWeaponVeloformPrimary_Init()
{

		AddCallback_OnItemFlavorRegistered( eItemType.melee_skin, void function( ItemFlavor skin ) {
			ItemFlavor weapon = ItemFlavor_GetParentFlavorOFType( skin, eItemType.melee_weapon )
			if ( ItemFlavor_GetGUID( weapon ) == AGNOSTIC_VELOFORM_WEAPON_GUID )
			{
				PrecacheAllParticleSystemsOfMeleeSkinVfxAliases( skin )
			}
		} )


	RegisterSignal( AGNOSTIC_VELOFORM_ACTIVATED_SIGNAL_NAME )
	RegisterSignal( AGNOSTIC_VELOFORM_DEACTIVATED_SIGNAL_NAME )
}

void function OnWeaponActivate_weapon_agnostic_veloform_primary( entity weapon )
{
	
	
	weapon.Signal( AGNOSTIC_VELOFORM_ACTIVATED_SIGNAL_NAME )

	StartPersistentEffects( weapon )

	thread PlayBrakeLightEffects_Thread( weapon )
}

void function OnWeaponDeactivate_weapon_agnostic_veloform_primary( entity weapon )
{
	weapon.Signal( AGNOSTIC_VELOFORM_DEACTIVATED_SIGNAL_NAME )

	
	
	
	
	if ( IsValid( weapon ) )
		thread WaitAndNotifyDeactivatedRecentlyThread( weapon )
}








void function PlayBrakeLightEffects_Thread( entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( AGNOSTIC_VELOFORM_ACTIVATED_SIGNAL_NAME  )
	weapon.EndSignal( AGNOSTIC_VELOFORM_DEACTIVATED_SIGNAL_NAME  )

	bool wasSprinting = false
	while ( true )
	{
		entity player = weapon.GetOwner()
		if ( IsValid( player ) )
		{
			if ( player.IsSprinting() )
			{
				if ( !wasSprinting )
				{
					wasSprinting = true
					weapon.StopWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_BRAKELIGHT_LONG_1P ), $"" )
					weapon.StopWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_BRAKELIGHT_SHORT_1P ), $"" )
				}
			}
			else
			{
				if ( wasSprinting )
				{
					wasSprinting = false
					weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_BRAKELIGHT_LONG_1P ), $"", "fx_base_long", false )
					weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_BRAKELIGHT_SHORT_1P ), $"", "fx_base_short", false )
					wait 1.0 
				}
			}
		}

		WaitFrame()
	}
}

void function WaitAndNotifyDeactivatedRecentlyThread( entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( AGNOSTIC_VELOFORM_ACTIVATED_SIGNAL_NAME  )
	weapon.EndSignal( AGNOSTIC_VELOFORM_DEACTIVATED_SIGNAL_NAME  )

	OnThreadEnd(
		function() : ( weapon )
		{
			if ( IsValid( weapon ) )
			{
				StopPersistentEffects( weapon )
			}
		}
	)

	wait 2.0
}

void function StartPersistentEffects( entity weapon )
{
	
	
	
	if ( weapon.GetItemFlavorGUID() != 0 )
	{
		weapon.e.activatedWeaponEffects = true

		weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_BLADE_LONG_1P ), $"", "fx_blade_long", true )
		weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_BLADE_SHORT_1P ), $"", "fx_blade_short", true )
		weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_FIN_LONG_1P ), $"", "fx_fin_long", true )
		weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_FIN2_LONG_1P ), $"", "fx_fin2_long", true )
		weapon.PlayWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_FIN_SHORT_1P ), $"", "fx_fin_short", true )

		weapon.PlayWeaponEffect( $"", weapon.VfxGetRealFromAlias( FX_ALIAS_BLADE_LONG_3P ), "fx_blade_long", true )
		
	}
}

void function StopPersistentEffects( entity weapon )
{
	if ( weapon.e.activatedWeaponEffects )
	{
		weapon.e.activatedWeaponEffects = false

		weapon.StopWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_BLADE_LONG_1P ), $"" )
		weapon.StopWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_BLADE_SHORT_1P ), $"" )
		weapon.StopWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_FIN_LONG_1P ), $"" )
		weapon.StopWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_FIN2_LONG_1P ), $"" )
		weapon.StopWeaponEffect( weapon.VfxGetRealFromAlias( FX_ALIAS_FIN_SHORT_1P ), $"" )

		weapon.StopWeaponEffect( $"", weapon.VfxGetRealFromAlias( FX_ALIAS_BLADE_LONG_3P ) )
		
	}
}

