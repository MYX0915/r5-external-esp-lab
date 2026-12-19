
global function MpWeaponNorseupapexPrimary_Init

global function OnWeaponActivate_weapon_agnostic_norseupapex_primary
global function OnWeaponDeactivate_weapon_agnostic_norseupapex_primary

void function MpWeaponNorseupapexPrimary_Init()
{
	Init_weapon_agnostic_norseup_shared( eNorseupVersion.APEX )
}

void function OnWeaponActivate_weapon_agnostic_norseupapex_primary( entity weapon )
{
	OnWeaponActivate_weapon_agnostic_norseup_shared( weapon, eNorseupVersion.APEX )
}

void function OnWeaponDeactivate_weapon_agnostic_norseupapex_primary( entity weapon )
{
	OnWeaponDeactivate_weapon_agnostic_norseup_shared( weapon, eNorseupVersion.APEX )
}


