





global function MatchModifier_Register_Combo

const string MATCH_MODIFIER_PARAMS_FORMAT = "modifierRefA, modifierRefB, ..."

void function MatchModifier_Register_Combo()
{
	MatchModifiers_RegisterSettings( eMatchModifier.COMBO, MatchModifier_GetSettings_Combo() )
}

MatchModifierSettings function MatchModifier_GetSettings_Combo()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_Combo







	return settings
}

void function MatchModifier_Init_Combo( MatchModifierData actionData )
{

}




































      