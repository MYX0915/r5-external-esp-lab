





global function MatchModifier_Register_GivePlayerMods

const string MATCH_MODIFIER_PARAMS_FORMAT = "playerModA, playerModB, ..."

void function MatchModifier_Register_GivePlayerMods()
{
	MatchModifiers_RegisterSettings( eMatchModifier.GIVE_PLAYER_MODS, MatchModifier_GetSettings_GivePlayerMod() )
}

MatchModifierSettings function MatchModifier_GetSettings_GivePlayerMod()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_GivePlayerMods







	return settings
}

void function MatchModifier_Init_GivePlayerMods( MatchModifierData data )
{

}




























































      