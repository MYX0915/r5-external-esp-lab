global function Endorsement_SilenceOnShieldBreak_Init
global function Endorsement_SilenceOnShieldBreak_GetSilenceDuration
global function Endorsement_SilenceOnShieldBreak_GetIcon

const float SILENCE_ON_SHIELD_BREAK_DEFAULT_DURATION = 5.0


const asset VFX_SILENCE_ON_SHIELD_BREAK_1P										= $"P_flashFreeze_silenced_screen"
const asset VFX_SILENCE_ON_SHIELD_BREAK_3P										= $"P_bSilent_body"


const string SFX_SILENCE_ON_SHIELD_BREAK_1P										= "Unhinged_Wildcard_Frostbyte_Silence_1p"
const string SFX_SILENCE_ON_SHIELD_BREAK_3P										= "Unhinged_Wildcard_Frostbyte_Silence_3p"

struct
{
} file

void function Endorsement_SilenceOnShieldBreak_Init()
{
	PrecacheParticleSystem( VFX_SILENCE_ON_SHIELD_BREAK_1P )
	PrecacheParticleSystem( VFX_SILENCE_ON_SHIELD_BREAK_3P )






		StatusEffect_RegisterEnabledCallback( eStatusEffect.endorsement_silence_on_shield_break, Endorsement_SilenceOnShieldBreak_OnEnabled )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.endorsement_silence_on_shield_break, Endorsement_SilenceOnShieldBreak_OnDisabled )

}

float function Endorsement_SilenceOnShieldBreak_GetSilenceDuration()
{
	return GetCurrentPlaylistVarFloat( "endorsement_silenceonshieldbreak_silence_duration", SILENCE_ON_SHIELD_BREAK_DEFAULT_DURATION )
}

asset function Endorsement_SilenceOnShieldBreak_GetIcon()
{
	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( "silenceonshieldbreak" )
	return endorsementDefinition.endorsementIcon
}





































void function Endorsement_SilenceOnShieldBreak_OnEnabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	entity viewPlayer = ent
	SilenceSettings silenceSettings
	silenceSettings.effectDuration = Endorsement_SilenceOnShieldBreak_GetSilenceDuration()
	silenceSettings.visualsStatusEffect = statusEffect
	silenceSettings.vfx1p = VFX_SILENCE_ON_SHIELD_BREAK_1P
	silenceSettings.sfx1p = SFX_SILENCE_ON_SHIELD_BREAK_1P

	Silence_StartVisualEffects( viewPlayer, silenceSettings )
}



void function Endorsement_SilenceOnShieldBreak_OnDisabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	if ( IsAlive( ent ) )
	{
		EmitSoundOnEntity( ent, "Survival_UI_Ability_Ready_SilenceEnded" )
	}

	ent.Signal( "AbilitySilence_StopColorCorrection" )
}

