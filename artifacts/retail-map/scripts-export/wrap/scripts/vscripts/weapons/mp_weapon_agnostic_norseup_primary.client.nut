
global function MpWeaponNorseupPrimary_Init

global function OnWeaponActivate_weapon_agnostic_norseup_primary
global function OnWeaponDeactivate_weapon_agnostic_norseup_primary

void function MpWeaponNorseupPrimary_Init()
{
	Init_weapon_agnostic_norseup_shared( eNorseupVersion.IP )
}

void function OnWeaponActivate_weapon_agnostic_norseup_primary( entity weapon )
{
	OnWeaponActivate_weapon_agnostic_norseup_shared( weapon, eNorseupVersion.IP )
}

void function OnWeaponDeactivate_weapon_agnostic_norseup_primary( entity weapon )
{
	OnWeaponDeactivate_weapon_agnostic_norseup_shared( weapon, eNorseupVersion.IP )
}


