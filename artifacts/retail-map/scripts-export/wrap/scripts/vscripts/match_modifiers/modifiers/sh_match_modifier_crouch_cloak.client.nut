




global function MatchModifier_Register_CrouchCloak
global function MatchModifier_CrouchCloak_ShouldActivateCloak

global function ServerToClient_MatchModifier_CrouchCloakFlicker_Activate
global function ServerToClient_MatchModifier_ActivateCrouchCloak
global function ServerToClient_MatchModifier_DeactivateCrouchCloak



const string SIG_MM_CROUCHCLOAK_START = "mm_crouchcloak_start"
const string SIG_MM_CROUCHCLOAK_END = "mm_crouchcloak_end"
const string SIG_MM_CROUCHCLOAK_INTERRUPTED = "mm_crouchcloak_interrupted"

const string SIG_MM_CROUCHCLOAK_UI_END = "mm_crouchcloak_ui_end"



const string SFX_MATCH_MODIFIER_CLOAK_INCOMING_1P 				= "Wildcard_Juiced_Invisibility_Incoming_1p"
const string SFX_MATCH_MODIFIER_CLOAK_INCOMING_3P 				= "Wildcard_Juiced_Invisibility_Incoming_3p"
global const string SFX_MATCH_MODIFIER_CLOAK_ENDING_SOON_1P 	= "Wildcard_Juiced_Invisibility_Draining_1p"
global const string SFX_MATCH_MODIFIER_CLOAK_ENDING_SOON_3P 	= "Wildcard_Juiced_Invisibility_Draining_3p"
global const string SFX_MATCH_MODIFIER_CLOAK_ACTIVATE_1P 		= "Wildcard_Juiced_Invisibility_Active_LP_1p"
global const string SFX_MATCH_MODIFIER_CLOAK_ACTIVATE_3P 		= "Wildcard_Juiced_Invisibility_Active_LP_3p"
global const string SFX_MATCH_MODIFIER_CLOAK_DEACTIVATE_1P 		= "Wildcard_Juiced_Invisibility_Deactivate_1p"
global const string SFX_MATCH_MODIFIER_CLOAK_DEACTIVATE_3P 		= "Wildcard_Juiced_Invisibility_Deactivate_3p"


const asset VFX_MATCH_MODIFIER_CLOAK_SHIMMER_3P 	= $"P_crypto_flicker"
const asset VFX_MATCH_MODIFIER_CLOAK_ONBODY_FX 		= $"P_mrg_onbody_refract"

const asset VFX_MATCH_MODIFIER_CLOAK_ACTIVATE_1P 	= $"P_wpn_unh_invis"
const asset VFX_MATCH_MODIFIER_CLOAK_DEACTIVATE_1P 	= $"P_wpn_unh_invis_end"
const asset VFX_MATCH_MODIFIER_CLOAK_BROKEN_1P 		= $"P_wpn_unh_invis_end_break"


struct
{





	int   playerCloakedEffectHandle = 0
	float stateChangeTime = -1.0
	float stateDuration = -1.0

} file

struct
{
	bool hasIntermittentShimmerEffect = true
	float cloakCooldown = 3.0
	float shimmerDistance = 20.0
	float shimmerDelay = 2.0
} tuning

void function MatchModifier_Register_CrouchCloak()
{
	RegisterTuningStruct( "tuning", "match_modifier_crouch_cloak_" )

	MatchModifiers_RegisterSettings( eMatchModifier.CROUCH_CLOAK, MatchModifier_GetSettings_CrouchCloak() )

	RegisterSignal( SIG_MM_CROUCHCLOAK_START )
	RegisterSignal( SIG_MM_CROUCHCLOAK_END )
	RegisterSignal( SIG_MM_CROUCHCLOAK_INTERRUPTED )

		RegisterSignal( SIG_MM_CROUCHCLOAK_UI_END )


	Remote_RegisterClientFunction( "ServerToClient_MatchModifier_CrouchCloakFlicker_Activate", "entity" )
	Remote_RegisterClientFunction( "ServerToClient_MatchModifier_ActivateCrouchCloak" )
	Remote_RegisterClientFunction( "ServerToClient_MatchModifier_DeactivateCrouchCloak", "bool" )

	PrecacheParticleSystem( VFX_MATCH_MODIFIER_CLOAK_ONBODY_FX )
	if ( tuning.hasIntermittentShimmerEffect )
	{
		PrecacheParticleSystem( VFX_MATCH_MODIFIER_CLOAK_SHIMMER_3P )
	}

		PrecacheParticleSystem( VFX_MATCH_MODIFIER_CLOAK_ACTIVATE_1P )
		PrecacheParticleSystem( VFX_MATCH_MODIFIER_CLOAK_DEACTIVATE_1P )
		PrecacheParticleSystem( VFX_MATCH_MODIFIER_CLOAK_BROKEN_1P )

}

MatchModifierSettings function MatchModifier_GetSettings_CrouchCloak()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_CrouchCloak








		settings.viewOnActivated = MatchModifier_CrouchCloak_View_OnActivated
		settings.viewOnDeactivated = MatchModifier_CrouchCloak_View_OnDeactivated


	return settings
}

void function MatchModifier_Init_CrouchCloak( MatchModifierData data )
{
	printt( "Crouch Cloak Modifier Initialized" )
}









































bool function MatchModifier_CrouchCloak_ShouldActivateCloak( entity player )
{
	return MatchModifiers_IsModifierOfTypeActive( eMatchModifier.CROUCH_CLOAK )
			&& (player.IsCrouched() || player.IsSliding())
			&& player.IsOnGround()
			&& !Bleedout_IsBleedingOut( player )
			&& !(player.ContextAction_IsMeleeExecution() || player.ContextAction_IsMeleeExecutionTarget())
}














































































































































































void function ServerToClient_MatchModifier_ActivateCrouchCloak()
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	if ( file.playerCloakedEffectHandle != 0 )
		return

	int cloak1pFxId = GetParticleSystemIndex( VFX_MATCH_MODIFIER_CLOAK_ACTIVATE_1P )
	if ( cloak1pFxId == 0 )
		return

	file.playerCloakedEffectHandle = StartParticleEffectOnEntity( cockpit, cloak1pFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( file.playerCloakedEffectHandle, true )

	file.stateChangeTime = -1
	file.stateDuration = -1
}

void function ServerToClient_MatchModifier_DeactivateCrouchCloak( bool wasForced )
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	
	if ( file.playerCloakedEffectHandle == 0 )
		return

	if ( EffectDoesExist( file.playerCloakedEffectHandle ) )
	{
		EffectStop( file.playerCloakedEffectHandle, false, true )
		file.playerCloakedEffectHandle = 0
	}

	
	int cloak1pFxId = 0
	if ( wasForced )
	{
		cloak1pFxId = GetParticleSystemIndex( VFX_MATCH_MODIFIER_CLOAK_BROKEN_1P )
	}
	else
	{
		
		if ( !player.IsCloaked( true ) )
			return

		cloak1pFxId = GetParticleSystemIndex( VFX_MATCH_MODIFIER_CLOAK_DEACTIVATE_1P )
	}

	if ( cloak1pFxId == 0 )
		return

	int cloakFx = StartParticleEffectOnEntity( cockpit, cloak1pFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( cloakFx, true )

	file.stateChangeTime = Time() + tuning.cloakCooldown
	file.stateDuration = tuning.cloakCooldown
}

void function ServerToClient_MatchModifier_CrouchCloakFlicker_Activate ( entity player )
{
	if( !IsValid( player ) )
		return

	int cloakFX = StartParticleEffectOnEntity( player, GetParticleSystemIndex( VFX_MATCH_MODIFIER_CLOAK_SHIMMER_3P ), FX_PATTACH_POINT_FOLLOW, player.LookupAttachment( "CHESTFOCUS" ) )
}



void function MatchModifier_CrouchCloak_Display_Thread( int modifierIndex )
{
	AssertIsNewThread()

	Signal( clGlobal.signalDummy, SIG_MM_CROUCHCLOAK_UI_END )
	EndSignal( clGlobal.signalDummy, SIG_MM_CROUCHCLOAK_UI_END )

	while( true )
	{
		entity localViewPlayer = GetLocalViewPlayer()
		bool localPlayerCloaked = IsValidPlayer( localViewPlayer ) && localViewPlayer.IsCloakedIgnoreFlicker( true )
		bool drawDim = (!localPlayerCloaked)
		float fillFrac = 0.0

		if ( file.stateChangeTime >= 0 && file.stateDuration > 0.0 )
		{
			float elapsedFrac = GraphCapped( Time(), file.stateChangeTime - file.stateDuration, file.stateChangeTime, 0.001, 1.0 )
			fillFrac = drawDim ? ( 1.0 - elapsedFrac ) : elapsedFrac
		}

		MatchModifiers_View_SetPersistentHudVisualOverride( modifierIndex, false, 0.0, localPlayerCloaked || fillFrac > 0.0, localPlayerCloaked ? 1.0 : fillFrac )

		WaitFrame()
	}
}

void function MatchModifier_CrouchCloak_View_OnActivated( MatchModifierData data )
{
	thread MatchModifier_CrouchCloak_Display_Thread( data.index )
}

void function MatchModifier_CrouchCloak_View_OnDeactivated( MatchModifierData data )
{
	Signal( clGlobal.signalDummy, SIG_MM_CROUCHCLOAK_UI_END )
}

