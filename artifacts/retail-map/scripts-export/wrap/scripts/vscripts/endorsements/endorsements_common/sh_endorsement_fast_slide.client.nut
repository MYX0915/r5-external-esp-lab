global function Endorsement_FastSlide_Init

const float SPEED_BOOST_DURATION = 5.0
const float SPEED_BOOST_INCREASE = 0.2






const asset SLIDE_BOOST_SCREEN_FX = $"P_screen_buff_speedboost_CP"











struct
{
	bool initialized = false




	int playerSlideEffectHandle

} file

struct
{
	float speedBoostDuration = SPEED_BOOST_DURATION
	float speedBoostIncrease = SPEED_BOOST_INCREASE
} tuning

void function Endorsement_FastSlide_Init()
{
	if ( file.initialized )
		return

	RegisterTuningStruct( "tuning", "endorsement_fast_slide_" )




	PrecacheParticleSystem( SLIDE_BOOST_SCREEN_FX )
	StatusEffect_RegisterEnabledCallback( eStatusEffect.endorsement_fast_slide, Endorsement_FastSlide_StartEffects )
	StatusEffect_RegisterDisabledCallback( eStatusEffect.endorsement_fast_slide, Endorsement_FastSlide_StopEffects )


	file.initialized = true
}























































































void function Endorsement_FastSlide_StartEffects( entity player, int statusEffect, bool actuallyChanged )
{
	if ( !IsValid( player ) )
		return

	if ( player != GetLocalViewPlayer() )
		return

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	if ( EffectDoesExist( file.playerSlideEffectHandle ) )
	{
		EffectStop( file.playerSlideEffectHandle, false, true )
		file.playerSlideEffectHandle = 0
	}

	int slide1pFxId = GetParticleSystemIndex( SLIDE_BOOST_SCREEN_FX )
	if ( slide1pFxId == 0 )
		return

	file.playerSlideEffectHandle = StartParticleEffectOnEntity( cockpit, slide1pFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( file.playerSlideEffectHandle, true )

	string soundName = "Unhinged_Wildcard_SlipNSlide_Activate_1p"

		if ( MatchModifiers_IsModifierActive( "MATCHMOD_COMBO_ADRENALINE_RUSH" ) )
		{
			soundName = "Wildcard_Juiced_AdrenalineRush_SlideBoost_1p"
		}

	EmitSoundOnEntity( player, soundName )
}

void function Endorsement_FastSlide_StopEffects( entity player, int statusEffect, bool actuallyChanged )
{
	if ( !IsValid( player ) )
		return

	if ( player != GetLocalViewPlayer() )
		return

	if ( EffectDoesExist( file.playerSlideEffectHandle ) )
	{
		EffectStop( file.playerSlideEffectHandle, false, true )
		file.playerSlideEffectHandle = 0
	}

	StopSoundOnEntity( player, "Unhinged_Wildcard_SlipNSlide_Activate_1p" )
	StopSoundOnEntity( player, "Wildcard_Juiced_AdrenalineRush_SlideBoost_1p" )
}

