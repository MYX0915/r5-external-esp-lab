global function Vinson_Init
global function OnWeaponActivate_Vinson
global function OnWeaponDeactivate_Vinson
global function OnWeaponPrimaryAttack_Vinson
global function OnWeaponReload_Vinson
global function OnProjectileCollision_Vinson

const string VINSON_DEACTIVATED_SIGNAL_NAME = "vinson_deactivated"

global const FLATLINE_WEAPON_FLAVOR_GUID = 1870377113

void function Vinson_Init()
{

	RegisterSignal( VINSON_DEACTIVATED_SIGNAL_NAME )

}

void function OnWeaponActivate_Vinson( entity weapon )
{
	OnWeaponActivate_weapon_basic_bolt( weapon )
	OnWeaponActivate_AmmoScriptPose( weapon )






















		VinsonMythicS26_OnWeaponActivate( weapon )



}

void function OnWeaponDeactivate_Vinson( entity weapon )
{
	OnWeaponDeactivate_AmmoScriptPose( weapon )



		VinsonMythicS26_OnWeaponDeactivate( weapon )


}

var function OnWeaponPrimaryAttack_Vinson( entity weapon, WeaponPrimaryAttackParams attackParams )
{





	GoldenHorsePurple_OnWeaponPrimaryAttack( weapon, attackParams )

	weapon.FireWeapon_Default( attackParams.pos, attackParams.dir, 1.0, 1.0, false )

	GoldenHorsePurple_PostFire( weapon )



		VinsonMythicS26_OnWeaponFirePost( weapon )



	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function OnWeaponReload_Vinson( entity weapon, int milestoneIndex )
{


		VinsonMythicS26_OnWeaponReload( weapon )


}

void function OnProjectileCollision_Vinson( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{


		if ( !isPassthrough )
		{
			VinsonMythicS26_OnProjectileCollision( projectile, pos )
		}


}
