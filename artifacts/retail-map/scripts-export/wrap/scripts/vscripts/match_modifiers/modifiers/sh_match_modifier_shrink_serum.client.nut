





global function MatchModifier_Register_ShrinkSerum
global function MatchModifiers_ShrinkSerum_PreventPlacables

const string MATCH_MODIFIER_PARAMS_FORMAT = "0 = shrink, 1 = enlarge, 2 = both"

const string MATCH_MODIFIER_CHECK_SAFE_SPOT_END_SIGNAL = "MatchModifier_CheckSafeSpot_End"
const string MATCH_MODIFIER_SHRINK_END_SIGNAL = "MatchModifier_Shrink_End"
const float MATCH_MODIFIER_CHECK_SAFE_SPOT_WAIT_TIME = 0.1

enum eMatchModifierShrinkState
{
	SHRINK,
	ENLARGE,
	BOTH
}

struct
{
	bool preventPlacables = false
} tuning

void function MatchModifier_Register_ShrinkSerum()
{
	RegisterTuningStruct( "tuning", "match_modifier_shrink_serum_" )
	MatchModifiers_RegisterSettings( eMatchModifier.SHRINK_SERUM, MatchModifier_GetSettings_ShrinkSerum() )
	RegisterSignal( MATCH_MODIFIER_CHECK_SAFE_SPOT_END_SIGNAL )
	RegisterSignal( MATCH_MODIFIER_SHRINK_END_SIGNAL )
}

bool function MatchModifiers_ShrinkSerum_PreventPlacables()
{
	return MatchModifiers_IsModifierOfTypeActive( eMatchModifier.SHRINK_SERUM ) && tuning.preventPlacables
}

MatchModifierSettings function MatchModifier_GetSettings_ShrinkSerum()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_ShrinkSerum







	return settings
}

void function MatchModifier_Init_ShrinkSerum( MatchModifierData data )
{
	printt( "ShrinkSerum Modifier Initialized" )

	AddCallback_OnVictoryCharacterModelSpawned( MatchModifier_ShrinkSerum_OnVictoryCharacterModelSpawned )

}























































































































































































































































void function MatchModifier_ShrinkSerum_OnVictoryCharacterModelSpawned( entity characterModel, ItemFlavor character, int eHandle )
{
	if ( !IsValid( characterModel ) )
		return

	if ( !MatchModifiers_IsModifierOfTypeActive( eMatchModifier.SHRINK_SERUM ) )
		return

	
	characterModel.SetModelScale( 0.5 )
}



