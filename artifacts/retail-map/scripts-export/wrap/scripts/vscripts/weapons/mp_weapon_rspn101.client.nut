global function OnWeaponActivate_R101
global function OnWeaponDeactivate_R101
global function OnWeaponPrimaryAttack_R101
global function OnWeaponStartZoomIn_R101
global function OnWeaponStartZoomOut_R101






const FX_KILLSHOT_VOID = $"P_imp_myth_Void_knock"
global const MYTHIC_301_LOBBY_POSE_PARAM = "isLobby" 

global const R301_WEAPON_FLAVOR_GUID = 48783537

void function OnWeaponActivate_R101( entity weapon )
{
	OnWeaponActivate_weapon_basic_bolt( weapon )
	OnWeaponActivate_RUIColorSchemeOverrides( weapon )

















	HopupGunshield_OnWeaponActivate( weapon )
}

void function OnWeaponDeactivate_R101( entity weapon )
{






	HopupGunshield_OnWeaponDeactivate( weapon )
}

var function OnWeaponPrimaryAttack_R101( entity weapon, WeaponPrimaryAttackParams attackParams )
{





	GoldenHorsePurple_OnWeaponPrimaryAttack( weapon, attackParams )
	weapon.FireWeapon_Default( attackParams.pos, attackParams.dir, 1.0, 1.0, false )
	GoldenHorsePurple_PostFire( weapon )

	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function OnWeaponStartZoomIn_R101( entity weapon )
{
	HopupGunshield_OnWeaponStartZoomIn( weapon )
}

void function OnWeaponStartZoomOut_R101( entity weapon )
{
	HopupGunshield_OnWeaponStartZoomOut( weapon )
}