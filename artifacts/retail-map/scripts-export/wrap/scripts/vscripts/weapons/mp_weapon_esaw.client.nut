global function OnWeaponActivate_weapon_esaw
global function OnWeaponDeactivate_weapon_esaw
global function OnWeaponStartZoomIn_weapon_esaw
global function OnWeaponStartZoomOut_weapon_esaw
global function OnWeaponOwnerChanged_weapon_esaw
global function MpWeaponEsaw_Init





global function ServerCallback_Exodia_VFX
global const string EXODIA_HOPUP = "hopup_exodia"
const asset FX_WEAPON_EVO_UPGRADE_FP = $"P_wpn_evo_upgrade_FP"

void function MpWeaponEsaw_Init()
{
	Remote_RegisterClientFunction( "ServerCallback_Exodia_VFX", "entity", "entity" )
	PrecacheParticleSystem( FX_WEAPON_EVO_UPGRADE_FP )




}

void function OnWeaponActivate_weapon_esaw( entity weapon )
{






	HopupGunshield_OnWeaponActivate( weapon )



}

void function OnWeaponDeactivate_weapon_esaw( entity weapon )
{






	HopupGunshield_OnWeaponDeactivate( weapon )
}

void function OnWeaponStartZoomIn_weapon_esaw( entity weapon )
{
	HopupGunshield_OnWeaponStartZoomIn( weapon )
}

void function OnWeaponStartZoomOut_weapon_esaw( entity weapon )
{
	HopupGunshield_OnWeaponStartZoomOut( weapon )
}

void function OnWeaponOwnerChanged_weapon_esaw( entity weapon, WeaponOwnerChangedParams changeParams )
{

}

































































void function ServerCallback_Exodia_VFX ( entity player, entity weapon )
{

		if ( !IsLocalViewPlayer( player ) )
			return

		
		AnnouncementMessageRight( player,  Localize( "#WPN_ESAW_EXODIA_ANNOUNCEMENT" )  , "", <0,255,42>, $"", 3.0 )
		EmitUISound( CONTROL_SFX_WEAPON_EVO_LVL_4 )

		int activeWeaponSlot = SURVIVAL_GetActiveWeaponSlot( player )
		entity activePrimaryWeapon = player.GetNormalWeapon( activeWeaponSlot )

		if ( !IsValid( activePrimaryWeapon ) )
			return

		
		if ( weapon == activePrimaryWeapon )
		 {
			 vector tierColor = GetFXRarityColorForTier( 4 )
			 int attachmentID = activePrimaryWeapon.LookupAttachment( "hcog" )

			 if ( attachmentID != 0 )
			 {
				 PassByReferenceInt fpFXHandleMain
				 fpFXHandleMain.value = activePrimaryWeapon.PlayWeaponEffectReturnViewEffectHandle( FX_WEAPON_EVO_UPGRADE_FP, $"", "hcog", true )
				 EffectSetControlPointVector( fpFXHandleMain.value, 1, tierColor )
			 }
		 }

}
