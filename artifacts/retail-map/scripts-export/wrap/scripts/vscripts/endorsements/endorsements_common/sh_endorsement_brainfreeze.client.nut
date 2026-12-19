global function Endorsement_BrainFreeze_Init
global function Endorsement_BrainFreeze_GetDuration
global function Endorsement_BrainFreeze_GetIcon

const string SFX_BRAINFREEZE_1P = "Unhinged_Wildcard_BrainFreeze_Damage_1p"
const string SFX_BRAINFREEZE_3P = "Unhinged_Wildcard_BrainFreeze_Damage_3p"

const asset FX_FREEZE_BODY_HUMAN			= $"P_wildcard_brainfreeze_impact_body"
const asset FX_FREEZE_HEAD_HUMAN			= $"P_wildcard_brainfreeze_impact_head"
const asset FX_FREEZE_L_LEG_HUMAN			= $"P_wildcard_brainfreeze_impact_leg_l"
const asset FX_FREEZE_R_LEG_HUMAN			= $"P_wildcard_brainfreeze_impact_leg_r"

const asset FX_FREEZE_1P					= $"P_flashFreeze_silenced_screen"
#if DEV
global function DEV_CreateClientFreezeEffect
#endif

const string SIGNAL_BRAINFREEZE = "SIGNAL_BRAINFREEZE"

struct {
	float slowEffectLength = 2.0
	float slowScale = 0.1
} tuning

void function Endorsement_BrainFreeze_Init()
{
	RegisterTuningStruct( "tuning", "endorsement_brainfreeze_" )

	PrecacheParticleSystem( FX_FREEZE_BODY_HUMAN )
	PrecacheParticleSystem( FX_FREEZE_HEAD_HUMAN )
	PrecacheParticleSystem( FX_FREEZE_L_LEG_HUMAN )
	PrecacheParticleSystem( FX_FREEZE_R_LEG_HUMAN )

	PrecacheParticleSystem( FX_FREEZE_1P )
	StatusEffect_RegisterEnabledCallback( eStatusEffect.endorsement_brainfreeze, Endorsement_BrainFreeze_CreateClientFreezeEffect )
	StatusEffect_RegisterDisabledCallback( eStatusEffect.endorsement_brainfreeze, Endorsement_BrainFreeze_StopClientFreezeEffect )






	RegisterSignal( SIGNAL_BRAINFREEZE )
}

float function Endorsement_BrainFreeze_GetDuration()
{
	return tuning.slowEffectLength
}

asset function Endorsement_BrainFreeze_GetIcon()
{
	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( "brainfreeze" )
	return endorsementDefinition.endorsementIcon
}



































































void function Endorsement_BrainFreeze_CreateClientFreezeEffect( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	thread Endorsement_BrainFreeze_CreateClientFreezeEffect_Thread( ent )
}

void function Endorsement_BrainFreeze_StopClientFreezeEffect( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	ent.Signal( SIGNAL_BRAINFREEZE )
}

void function Endorsement_BrainFreeze_CreateClientFreezeEffect_Thread( entity player )
{
	AssertIsNewThread()

	player.Signal( SIGNAL_BRAINFREEZE )
	player.EndSignal( "OnDestroy", "OnDeath", SIGNAL_BRAINFREEZE )

	int screenFxId = GetParticleSystemIndex( FX_FREEZE_1P )
	int fxHandle = StartParticleEffectOnEntityWithPos( player, screenFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, player.EyePosition(), <0,0,0> )
	EffectSetIsWithCockpit( fxHandle, true )

	OnThreadEnd(
		function() : ( fxHandle )
		{
			if ( EffectDoesExist( fxHandle ) )
			{
				EffectStop( fxHandle, false, true )
			}
		}
	)

	wait tuning.slowEffectLength
}

#if DEV
void function DEV_CreateClientFreezeEffect()
{
	entity player = GetLocalViewPlayer()
	thread Endorsement_BrainFreeze_CreateClientFreezeEffect_Thread( player )
}
#endif



