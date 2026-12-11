





global function MatchModifier_Register_GiveWeaponMods

const string MATCH_MODIFIER_PARAMS_FORMAT = "weaponModA, weaponModB, ..."

void function MatchModifier_Register_GiveWeaponMods()
{
	MatchModifiers_RegisterSettings( eMatchModifier.GIVE_WEAPON_MODS, MatchModifier_GetSettings_GivePlayerWeaponMods() )
}

MatchModifierSettings function MatchModifier_GetSettings_GivePlayerWeaponMods()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_GiveWeaponMods







	return settings
}

void function MatchModifier_Init_GiveWeaponMods( MatchModifierData data )
{

}

































































      