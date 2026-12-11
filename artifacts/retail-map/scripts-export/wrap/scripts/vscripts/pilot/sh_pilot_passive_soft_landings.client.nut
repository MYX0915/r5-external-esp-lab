global function PassiveSoftLandings_Init











const string SOFTLANDING_SOUND_START 	= "Nova_Passive_SoftLanding_1P"




const asset SOFTLANDING_SCREEN_FX 		= $"P_soft_landing_1p"



const string SOFTLANDING_STOP_ABILITY_SIGNAL = "passive_softLandings_stop_ability"


const string SOFTLANDING_STOP_CC_SIGNAL = "PassiveSoftLandings_StopColorCorrection"
const string GLIDE_UPGRADE_STOP_SIGNAL = "SoftLandings_GlideStop"







global const string HORIZON_GLIDE_MOD = "horizon_glide"


const bool PASSIVE_SOFTLANDINGS_DEBUG = false








struct
{
	bool glideUpgradeOnlyFromLift = true












} tuning

struct
{







		int colorCorrection
		int ScreenFxId

} file


void function PassiveSoftLandings_Init()
{
	RegisterTuningStruct( "tuning", "softlanding_" )

	AddCallback_OnPassiveChanged( ePassives.PAS_PAS_UPGRADE_THREE, Upgrade_Glide_OnPassiveChanged )

	RegisterSignal( SOFTLANDING_STOP_ABILITY_SIGNAL )













		file.ScreenFxId = PrecacheParticleSystem( SOFTLANDING_SCREEN_FX )

		RegisterSignal( SOFTLANDING_STOP_CC_SIGNAL )
		RegisterSignal( GLIDE_UPGRADE_STOP_SIGNAL )

		file.colorCorrection = ColorCorrection_Register( "materials/correction/soft_landing_passive.raw_hdr" )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.softLandings_visuals, StartVisualEffect )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.softLandings_visuals, StopVisualEffect )

}
void function PassiveSoftLandings_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{
		player.Signal( SOFTLANDING_STOP_ABILITY_SIGNAL )







	}
	else
	{








	}
}


































void function Upgrade_Glide_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_NOVA ) )
		return

	if ( didHave )
	{
		if ( tuning.glideUpgradeOnlyFromLift )
		{

				Signal( player, GLIDE_UPGRADE_STOP_SIGNAL )





		}
		else
		{








		}
	}
	else
	{
		if ( tuning.glideUpgradeOnlyFromLift )
		{

				thread GlideTip_Thread( player )







		}
		else
		{








		}
	}
}



























































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ClientWork___________________________(){}
#endif


void function GlideTip_Thread( entity player )
{
	if ( player != GetLocalViewPlayer() )
		return

	EndSignal( player, "OnDeath", "OnDestroy", SOFTLANDING_STOP_ABILITY_SIGNAL, GLIDE_UPGRADE_STOP_SIGNAL )

	PassByReferenceBool showingHint
	showingHint.value = false

	OnThreadEnd(
		function() : ( player, showingHint )
		{
			if ( showingHint.value )
			{
				HidePlayerHint( "#MEDIC_DRONE_GLIDE_PROMPT" )
			}
		}
	)

	while( true )
	{
		if ( player.GetGlideMeter() <= 0.0 )
			return

		if ( HasPlayerSettingMod( player, HORIZON_GLIDE_MOD) && !StatusEffect_HasSeverity( player, eStatusEffect.in_space_elevator ) )
		{
			if ( !showingHint.value )
			{
				AddPlayerHint( 10.0, 0.25, $"", "#MEDIC_DRONE_GLIDE_PROMPT" )
				showingHint.value = true
			}
		}
		else
		{
			if ( showingHint.value )
			{
				HidePlayerHint( "#MEDIC_DRONE_GLIDE_PROMPT" )
				showingHint.value = false
			}
		}

		WaitFrame()
	}
}



void function StartVisualEffect( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	entity viewPlayer = ent

	if ( viewPlayer.HasPassive( ePassives.PAS_NOVA ) )
	{
		EmitSoundOnEntity( viewPlayer, SOFTLANDING_SOUND_START )
	}

	if ( viewPlayer.HasPassive( ePassives.PAS_PATHFINDER ) )
	{
		EmitSoundOnEntity( viewPlayer, SOFTLANDING_PATHFINDER_SOUND_START )
	}

	thread PassiveSoftLandings_UpdatePlayerScreenColorCorrection( viewPlayer )

	int fxHandle = StartParticleEffectOnEntityWithPos( viewPlayer, file.ScreenFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, viewPlayer.EyePosition(), <0, 0, 0> )
	EffectSetIsWithCockpit( fxHandle, true )

	CustomTutorialPopup( "passive_horizon_1" )

	thread PassiveAdreneline_ScreenEffectThread( viewPlayer, fxHandle, statusEffect )
}




void function StopVisualEffect( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( !actuallyChanged && GetLocalViewPlayer() == GetLocalClientPlayer() )
		return

	if ( ent != GetLocalViewPlayer() )
		return

	ent.Signal( SOFTLANDING_STOP_CC_SIGNAL )
}




void function PassiveSoftLandings_UpdatePlayerScreenColorCorrection( entity player )
{
	Assert ( IsNewThread(), "Must be threaded off." )
	Assert ( player == GetLocalViewPlayer() )

	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( SOFTLANDING_STOP_CC_SIGNAL )

	OnThreadEnd(
		function() : ( player )
		{
			ColorCorrection_SetWeight( file.colorCorrection, 0.0 )
			ColorCorrection_SetExclusive( file.colorCorrection, false )
		}
	)

	ColorCorrection_SetExclusive( file.colorCorrection, true )
	ColorCorrection_SetWeight( file.colorCorrection, 1.0 )

	const LERP_IN_TIME = 0.0125    
	float startTime = Time()

	while ( true )
	{
		
		float weight = StatusEffect_GetSeverity( player, eStatusEffect.softLandings_visuals )
		
		weight = GraphCapped( Time() - startTime, 0, LERP_IN_TIME, 0, weight )
		ColorCorrection_SetWeight( file.colorCorrection, weight )

		WaitFrame()
	}
}




void function PassiveAdreneline_ScreenEffectThread( entity viewPlayer, int fxHandle, int statusEffect )
{
	EndSignal( viewPlayer, "OnDeath", SOFTLANDING_STOP_CC_SIGNAL )

	OnThreadEnd(
		function() : ( fxHandle )
		{
			if ( !EffectDoesExist( fxHandle ) )
				return

			EffectStop( fxHandle, false, true )
		}
	)

	while( true )
	{
		float severity = StatusEffect_GetSeverity( viewPlayer, statusEffect )
		

		if ( !EffectDoesExist( fxHandle ) )
			break

		EffectSetControlPointVector( fxHandle, 1, <severity, 999, 0> )
		WaitFrame()
	}
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________DEV___________________________(){}
#endif








