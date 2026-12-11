global function MpWeaponSemipistol_Init
global function OnWeaponActivate_weapon_semipistol
global function OnWeaponDeactivate_weapon_semipistol
global function OnWeaponReload_weapon_semipistol
global function OnProjectileCollision_weapon_semipistol


global function OnWeaponAkimboStateChanged_weapon_semipistol

void function MpWeaponSemipistol_Init()
{

}

void function OnWeaponActivate_weapon_semipistol( entity weapon )
{
	OnWeaponActivate_Kinetic_Loader( weapon )













}

void function OnWeaponDeactivate_weapon_semipistol( entity weapon )
{
	OnWeaponDeactivate_Kinetic_Loader( weapon )




}

void function OnWeaponReload_weapon_semipistol ( entity weapon, int milestoneIndex )
{



}


void function OnProjectileCollision_weapon_semipistol( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{



}

void function OnWeaponAkimboStateChanged_weapon_semipistol( entity weapon, entity player, int currentAkimboState )
{

		if ( player != GetLocalViewPlayer() || weapon.IsAkimboAlthand() )
			return

		PrimaryWeapon_UpdateFireSelectHUD( weapon )

		var weaponRui = GetWeaponRui()
		OnPrimaryWeaponStatusUpdate_Akimbo( weapon, weaponRui )

}









































































































































