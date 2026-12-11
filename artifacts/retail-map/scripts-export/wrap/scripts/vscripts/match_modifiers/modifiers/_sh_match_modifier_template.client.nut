




global function MatchModifier_Register_Template

void function MatchModifier_Register_Template()
{
	MatchModifiers_RegisterSettings( eMatchModifier.NONE, MatchModifier_GetSettings_Template() )
}

MatchModifierSettings function MatchModifier_GetSettings_Template()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_Template







	
	return settings
}

void function MatchModifier_Init_Template( MatchModifierData data )
{
	printt( "Template Modifier Initialized" )
}





















