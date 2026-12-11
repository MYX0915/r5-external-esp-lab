



global function MatchModifier_Register_FeatherSerum


const string SFX_MATCH_MODIFIER_LOWGRAV_FASTFALL_3P = "Wildcard_Juiced_FeatherSerum_Airborne_Crouch_3p"
const string SFX_MATCH_MODIFIER_LOWGRAV_FASTFALL_1P = "Wildcard_Juiced_FeatherSerum_Airborne_Crouch_1p"

const string MATCH_MODIFIER_FEATHER_SERUM_MOD = "matchmod_feather"

const string SIG_MATCH_MODIFIER_LOWGRAV_HINT = "MatchModifiers_LowGravity_Hint"


struct
{
	bool showHints = true
	bool showHoverHint = false
	bool showFastFallHint = true
	bool showDoubleJumpHint = true
} tuning

void function MatchModifier_Register_FeatherSerum()
{
	RegisterTuningStruct( "tuning", "match_modifier_feather_serum_" )

	MatchModifiers_RegisterSettings( eMatchModifier.FEATHER_SERUM, MatchModifier_GetSettings_FeatherSerum() )


		RegisterSignal( SIG_MATCH_MODIFIER_LOWGRAV_HINT )

}

MatchModifierSettings function MatchModifier_GetSettings_FeatherSerum()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_FeatherSerum








		settings.viewOnActivated = MatchModifier_FeatherSerum_View_OnActivated
		settings.viewOnDeactivated = MatchModifier_FeatherSerum_View_OnDeactivated

	return settings
}

void function MatchModifier_Init_FeatherSerum( MatchModifierData data )
{
	printt( "Feather Serum Modifier Initialized" )
}
























































































void function MatchModifier_FeatherSerum_OnPlayerFastFall( entity player )
{
	if( !IsValidPlayer( player ) )
		return




		EmitSoundOnEntity( player, SFX_MATCH_MODIFIER_LOWGRAV_FASTFALL_1P )


}



void function MatchModifier_FeatherSerum_RegisterCallbacks()
{
	entity localViewPlayer = GetLocalViewPlayer()
	if ( !IsValidPlayer( localViewPlayer ) )
		return

	if ( !HasPlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.LEAVE_GROUND, MatchModifier_FeatherSerum_OnPlayerLeaveGround ) )
	{
		AddPlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.LEAVE_GROUND, MatchModifier_FeatherSerum_OnPlayerLeaveGround )
	}

	if ( !HasPlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.TOUCH_GROUND, MatchModifier_FeatherSerum_OnPlayerTouchGround ) )
	{
		AddPlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.TOUCH_GROUND, MatchModifier_FeatherSerum_OnPlayerTouchGround )
	}

	if ( !HasPlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.FAST_FALL, MatchModifier_FeatherSerum_OnPlayerFastFall ) )
	{
		AddPlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.FAST_FALL, MatchModifier_FeatherSerum_OnPlayerFastFall )
	}
}

void function MatchModifier_FeatherSerum_OnLocalClientPlayerSpawned( entity player )
{
	MatchModifier_FeatherSerum_RegisterCallbacks()
}

void function MatchModifier_FeatherSerum_View_OnActivated( MatchModifierData data )
{
	if ( !tuning.showHints )
		return

	AddCallback_LocalClientPlayerSpawned( MatchModifier_FeatherSerum_OnLocalClientPlayerSpawned )

	MatchModifier_FeatherSerum_RegisterCallbacks()
}

void function MatchModifier_FeatherSerum_View_OnDeactivated( MatchModifierData data )
{
	RemoveCallback_LocalClientPlayerSpawned( MatchModifier_FeatherSerum_OnLocalClientPlayerSpawned )

	if ( !tuning.showHints )
		return

	entity localViewPlayer = GetLocalViewPlayer()
	if ( !IsValidPlayer( localViewPlayer ) )
		return

	if ( HasPlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.LEAVE_GROUND, MatchModifier_FeatherSerum_OnPlayerLeaveGround ) )
	{
		RemovePlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.LEAVE_GROUND, MatchModifier_FeatherSerum_OnPlayerLeaveGround )
	}

	if ( HasPlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.TOUCH_GROUND, MatchModifier_FeatherSerum_OnPlayerTouchGround ) )
	{
		RemovePlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.TOUCH_GROUND, MatchModifier_FeatherSerum_OnPlayerTouchGround )
	}

	if ( HasPlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.FAST_FALL, MatchModifier_FeatherSerum_OnPlayerFastFall ) )
	{
		RemovePlayerMovementEventCallback( localViewPlayer, ePlayerMovementEvents.FAST_FALL, MatchModifier_FeatherSerum_OnPlayerFastFall )
	}

	localViewPlayer.Signal( SIG_MATCH_MODIFIER_LOWGRAV_HINT )
}

void function MatchModifier_FeatherSerum_OnPlayerLeaveGround( entity player )
{
	thread MatchModifier_FeatherSerum_Hint_Thread( player )
}

void function MatchModifier_FeatherSerum_OnPlayerTouchGround( entity player )
{
	player.Signal( SIG_MATCH_MODIFIER_LOWGRAV_HINT )
}

void function MatchModifier_FeatherSerum_Hint_Thread( entity player )
{
	AssertIsNewThread()

	if ( !IsValid( player ) )
		return

	if ( !IsLocalViewPlayer( player ) )
		return

	player.Signal( SIG_MATCH_MODIFIER_LOWGRAV_HINT )
	EndSignal( player, "BleedOut_OnStartDying" )
	EndSignal( player, "OnDeath" )
	EndSignal( player, "OnDestroy" )
	EndSignal( player, SIG_MATCH_MODIFIER_LOWGRAV_HINT )

	PassByReferenceString displayedHint
	displayedHint.value = ""

	OnThreadEnd(
		function() : ( displayedHint, player )
		{
			if ( displayedHint.value != "" )
			{
				HidePlayerHint( displayedHint.value )
			}
		}
	)

	bool hideHoverHint = false
	bool hideJumpHint = false
	bool hideFallHint = false
	while( true )
	{
		string hint = tuning.showFastFallHint ? Localize( "#UPGRADE_HORIZON_PAS_FAST_FALL_SHORT_DESC" ) : ""

		if ( !IsValid( player ) )
			return

		if ( !IsLocalViewPlayer( player ) )
			return

		if( GetGameState() != eGameState.Playing )
			return

		if ( player.Player_IsSkydiving() || player.Player_IsSkywardLaunching() || player.Player_IsSkywardFollowing() )
		{
			WaitFrame()
			continue
		}

		if ( tuning.showHoverHint )
		{
			if ( !player.IsHovering() && !hideHoverHint )
			{
				hint += "\n"
				hint += Localize( "#ENDORSEMENT_PILOT_HOVER_PLAYER_HINT" )
			}
			else if ( player.GetHoverMeter() <= 0.0 )
			{
				hideHoverHint = true
			}
		}

		if ( tuning.showDoubleJumpHint )
		{
			if ( !player.IsDoubleJumping() && !hideJumpHint )
			{
				hint += "\n"
				hint += Localize( "#JUMP_PAD_DOUBLE_JUMP_HINT" )
			}
			else
			{
				hideJumpHint = true
			}
		}

		if ( hint != displayedHint.value )
		{
			if ( displayedHint.value != "" )
			{
				HidePlayerHint( displayedHint.value )
			}
			if ( hint != "" )
			{
				vector leftOffset = <-0.35, -0.05, 0.0>
#if SUPPORTS_COMPACT_UI
					if ( IsUsingCompactUILayout() )
					{
						leftOffset = <-0.40, -0.05, 0.0>
					}
#endif
				AddPlayerHint( 60.0, 0.0, $"", hint, leftOffset )
			}
			displayedHint.value = hint
		}

		WaitFrame()
	}
}

