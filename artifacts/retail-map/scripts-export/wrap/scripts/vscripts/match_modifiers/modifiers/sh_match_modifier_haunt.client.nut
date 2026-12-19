global function MatchModifier_Register_Haunt







global function ServerToClient_MatchModifier_Haunt_SetHighlightDistance
global function ServerToClient_MatchModifier_Haunt_RestoreHighlightDistance
global function ServerToClient_MatchModifier_Haunt_StartFog
global function ServerToClient_MatchModifier_Haunt_StartFog_Skydive
global function ServerToClient_MatchModifier_Haunt_EndFog








const string SIG_HAUNT_END = "mm_haunt_end"
const string SIG_HAUNT_UPDATE = "mm_haunt_update"

const string SFX_HAUNT_FOG_START = "Unhinged_Wildcard_Halloween_Fog_1P"
const string SFX_HAUNT_FOG_END = "Unhinged_Wildcard_Halloween_Fog_Rollout_1P"

enum eFogState
{
	INVALID = -1,

	CLEAR,
	STARTING,
	ACTIVE,
	ENDING,
}

struct
{







		float cachedEnemyAssistFarFadeDistance = -1.0

} file

struct
{
	float timeActiveMin = 40.0
	float timeActiveMax = 100.0
	float timeInactiveMin = 70.0
	float timeInactiveMax = 90.0

	float timeHauntTransition = 5.0
	float timeFogToStart = 4.0
	float timeSkydiveFogToStart = 1.0
	float timeLandToFullStart = 1.5

	float highlightFarFadeDistance = 12.0 * METERS_TO_INCHES

	float damageMultiplier = 1.0
} tuning


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INIT__________________(){}
#endif

void function MatchModifier_Register_Haunt()
{
	RegisterTuningStruct( "tuning", "match_modifier_haunt_" )

	MatchModifiers_RegisterSettings( eMatchModifier.HAUNT, MatchModifier_GetSettings_Haunt() )










	Remote_RegisterClientFunction( "ServerToClient_MatchModifier_Haunt_SetHighlightDistance", "float", 0.0, 100000.0, 32 )
	Remote_RegisterClientFunction( "ServerToClient_MatchModifier_Haunt_RestoreHighlightDistance" )
	Remote_RegisterClientFunction( "ServerToClient_MatchModifier_Haunt_StartFog", "float", 0.0, FLT_MAX, 32, "float", 0.0, FLT_MAX, 32 )
	Remote_RegisterClientFunction( "ServerToClient_MatchModifier_Haunt_StartFog_Skydive", "float", 0.0, FLT_MAX, 32, "float", 0.0, FLT_MAX, 32 )
	Remote_RegisterClientFunction( "ServerToClient_MatchModifier_Haunt_EndFog" )
}

MatchModifierSettings function MatchModifier_GetSettings_Haunt()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_Haunt







	return settings
}

void function MatchModifier_Init_Haunt( MatchModifierData data )
{
	printt( "Haunt Modifier Initialized" )
}

































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CALLBACKS__________________(){}
#endif


































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________STATE_TRACKING__________________(){}
#endif



















































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________FOG__________________(){}
#endif
















































void function ServerToClient_MatchModifier_Haunt_StartFog( float startTime, float fadeTime )
{
	
	ClientFog_SetWorldFogOverrideParams(
		"fog_mid", 
		250.0, 
		25000.0, 
		0.0, 
		0.99, 
		< 44.0, 62.0, 90.0 >,
		2.0,
		true,
		fadeTime,
		startTime
	)

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	EmitSoundOnEntity( player, SFX_HAUNT_FOG_START )
}

void function ServerToClient_MatchModifier_Haunt_StartFog_Skydive( float startTime, float fadeTime )
{
	
	ClientFog_SetWorldFogOverrideParams(
		"fog_mid", 
		250.0, 
		25000.0, 
		0.0, 
		0.8, 
		< 44.0, 62.0, 90.0 >,
		2.0,
		true,
		fadeTime,
		startTime
	)
}

void function ServerToClient_MatchModifier_Haunt_EndFog()
{
	ClientFog_ClearWorldFogOverrideParams()

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	EmitSoundOnEntity( player, SFX_HAUNT_FOG_END )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________HIGHLIGHT__________________(){}
#endif




































void function ServerToClient_MatchModifier_Haunt_SetHighlightDistance( float distance )
{
	MatchModifier_Haunt_SetEnemyAssistHighlightDistance( distance )
}

void function ServerToClient_MatchModifier_Haunt_RestoreHighlightDistance()
{
	MatchModifier_Haunt_RestoreEnemyAssistHighlightDistance()
}

void function MatchModifier_Haunt_SetEnemyAssistHighlightDistance( float distance )
{

		if ( file.cachedEnemyAssistFarFadeDistance == -1.0 )
		{
			file.cachedEnemyAssistFarFadeDistance = GetEnemyAssistHighlightFarFadeDistance()
		}

		SetEnemyAssistHighlightFarFadeDistance( distance )

		MatchModifier_Haunt_RefreshEnemyAssistHighlight()

}

void function MatchModifier_Haunt_RestoreEnemyAssistHighlightDistance()
{

		if ( file.cachedEnemyAssistFarFadeDistance == -1.0 )
			return

		SetEnemyAssistHighlightFarFadeDistance( file.cachedEnemyAssistFarFadeDistance )
		file.cachedEnemyAssistFarFadeDistance = -1.0

		MatchModifier_Haunt_RefreshEnemyAssistHighlight()

}

void function MatchModifier_Haunt_RefreshEnemyAssistHighlight()
{

		if ( !IsEnemyAssistHighlightEnabled() )
			return

		SetEnemyHighLightOnOff( "On" )

}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________DAMAGE__________________(){}
#endif





















#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________DEV_HELPERS__________________(){}
#endif









