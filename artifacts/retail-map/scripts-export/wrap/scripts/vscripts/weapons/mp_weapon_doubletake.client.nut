global function OnWeaponPrimaryAttack_weapon_doubletake
global function OnWeaponChargeLevelIncreased_weapon_doubletake
global function OnWeaponChargeEnd_weapon_doubletake
global function OnProjectileCollision_weapon_doubletake
global function OnWeaponActivate_weapon_doubletake
global function OnWeaponDeactivate_weapon_doubletake
global function OnWeaponReload_weapon_doubletake





global function OnWeaponStartZoomIn_doubletake
global function OnWeaponStartZoomOut_doubletake

const string TRIPLETAKE_CLASS_NAME = "mp_weapon_doubletake"

const string ADS_THINK_THREAD_ABORT_SIGNAL = "ads_think_abort"
const float ADS_MOD_ZOOM_FRAC_REQUIRED = 0.5
const string HIPFIRE_MOD = "in_hipfire"


struct
{
	EnergyChargeWeaponData chargeWeaponData
} file

void function OnWeaponActivate_weapon_doubletake( entity weapon )
{

		if ( weapon.HasMod( KINETIC_LOADER_HOPUP ) )
		{




			OnWeaponActivate_Kinetic_Loader( weapon )
		}
























	GoldenHorseGreen_OnWeaponActivate( weapon )

	if ( weapon.HasMod( "hopup_smart_reload" ) )
	{
		SmartReloadSettings settings
		settings.OverloadedAmmo				 = GetWeaponInfoFileKeyField_GlobalInt( TRIPLETAKE_CLASS_NAME, OVERLOAD_AMMO_SETTING )
		settings.LowAmmoFrac				 = GetWeaponInfoFileKeyField_GlobalFloat( TRIPLETAKE_CLASS_NAME, SMART_RELOAD_LOW_AMMO_FRAC_SETTING )

		OnWeaponActivate_Smart_Reload ( weapon, settings )
	}
	else
	{




	}








	HopupGunshield_OnWeaponActivate( weapon )

}






































void function OnWeaponDeactivate_weapon_doubletake( entity weapon )
{







	OnWeaponDeactivate_Kinetic_Loader( weapon )
	OnWeaponDeactivate_Smart_Reload ( weapon )
	GoldenHorseGreen_OnWeaponDeactivate( weapon )
	HopupGunshield_OnWeaponDeactivate( weapon )
}

var function OnWeaponPrimaryAttack_weapon_doubletake( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	bool playerFired = true
	return Fire_DoubleTake( weapon, attackParams, playerFired)
}









int function Fire_DoubleTake( entity weapon, WeaponPrimaryAttackParams attackParams, bool playerFired )
{
	float patternScale = 1.0

	if ( playerFired )
	{
		float spreadAngle = weapon.GetAttackSpreadAngle()
		
		patternScale += spreadAngle
	}
	else
	{
		patternScale = weapon.GetWeaponSettingFloat( eWeaponVar.blast_pattern_npc_scale )
	}

	bool ignoreSpread = false
	return Fire_EnergyChargeWeapon( weapon, attackParams, file.chargeWeaponData, playerFired, patternScale, ignoreSpread )
}

bool function OnWeaponChargeLevelIncreased_weapon_doubletake( entity weapon )
{
	return EnergyChargeWeapon_OnWeaponChargeLevelIncreased( weapon, file.chargeWeaponData )
}

void function OnWeaponChargeEnd_weapon_doubletake( entity weapon )
{
	EnergyChargeWeapon_OnWeaponChargeEnd( weapon, file.chargeWeaponData )
}

void function OnProjectileCollision_weapon_doubletake( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical, bool isPassthrough )
{











}


void function OnWeaponReload_weapon_doubletake ( entity weapon, int milestoneIndex )
{
	OnWeaponReload_Smart_Reload ( weapon, milestoneIndex )




}

void function OnWeaponStartZoomIn_doubletake( entity weapon )
{
	HopupGunshield_OnWeaponStartZoomIn( weapon )
}

void function OnWeaponStartZoomOut_doubletake( entity weapon )
{
	HopupGunshield_OnWeaponStartZoomOut( weapon )
}