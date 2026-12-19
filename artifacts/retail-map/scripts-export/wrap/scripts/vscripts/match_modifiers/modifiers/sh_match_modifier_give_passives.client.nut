





global function MatchModifier_Register_GivePassives

const string MATCH_MODIFIER_PARAMS_FORMAT = "passiveA, passiveB, ... from ePassives"

void function MatchModifier_Register_GivePassives()
{
	MatchModifiers_RegisterSettings( eMatchModifier.GIVE_PASSIVES, MatchModifier_GetSettings_GivePassives() )
}

MatchModifierSettings function MatchModifier_GetSettings_GivePassives()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_GivePassives







	return settings
}

void function MatchModifier_Init_GivePassives( MatchModifierData data )
{

}
















































































































      