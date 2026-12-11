
global function Unhinged_MatchModifiers_Init

const asset UNHINGED_MATCH_MODIFIERS = $"datatable/match_modifiers/match_modifiers.rpak"
const asset UNHINGED_MATCH_MODIFIER_GROUPS = $"datatable/match_modifiers/match_modifiers_groups_default.rpak"
const asset UNHINGED_MATCH_MODIFIER_SCHEDULE = $"datatable/match_modifiers/match_modifiers_schedule_default.rpak"

const string SFX_UNHINGED_MATCH_MODIFIERS_DUCK = "Duck_For_WildcardJuiced"

void function Unhinged_MatchModifiers_Init()
{
	if ( !MatchModifiers_Enabled() )
		return

	MatchModifiers_RegisterModifierData( UNHINGED_MATCH_MODIFIERS )
	MatchModifiers_RegisterGroupData( UNHINGED_MATCH_MODIFIER_GROUPS )
	MatchModifiers_RegisterScheduleData( UNHINGED_MATCH_MODIFIER_SCHEDULE )






		
		if ( MatchModifiers_Schedule_Enabled() )
		{
			Survival_SetCustomRingAnnouncementCallback( Unhinged_MatchModifiers_HackyDelayRoundStartAnnouncement )
		}

		AddCallback_GameStateEnter( eGameState.Playing, Unhinged_MatchModifiers_OnGameStatePlaying )
		AddCallback_GameStateEnter( eGameState.Epilogue, Unhinged_MatchModifiers_OnGameStateEpilogue )
		AddCallback_ClientOnPlayerConnectionStateChanged( Unhinged_MatchModifiers_OnPlayerConnectionStateChanged )

}



void function Unhinged_MatchModifiers_OnGameStatePlaying()
{
	entity player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return

	EmitSoundOnEntity( player, SFX_UNHINGED_MATCH_MODIFIERS_DUCK )
}

void function Unhinged_MatchModifiers_OnGameStateEpilogue()
{
	entity player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return

	StopSoundOnEntity( player, SFX_UNHINGED_MATCH_MODIFIERS_DUCK )
}

void function Unhinged_MatchModifiers_OnPlayerConnectionStateChanged( entity player )
{
	if ( IsValid( player ) && player == GetLocalClientPlayer() )
	{
		StopSoundOnEntity( player, SFX_UNHINGED_MATCH_MODIFIERS_DUCK )
		
		if ( player.IsConnectionActive() )
		{
			EmitSoundOnEntity( player, SFX_UNHINGED_MATCH_MODIFIERS_DUCK )
		}
	}
}



void function Unhinged_MatchModifiers_HackyDelayRoundStartAnnouncement( int roundNumber, float circleStartTime )
{
	thread Unhinged_MatchModifiers_RoundStartAnnouncement( roundNumber, circleStartTime )
}



void function Unhinged_MatchModifiers_RoundStartAnnouncement( int roundNumber, float circleStartTime )
{
	if ( !GetCurrentPlaylistVarBool( "deathfield_starts_after_ship_flyout", true ) && !GetCurrentPlaylistVarBool( "sur_circle_start_paused", false ) && SURVIVAL_GetCurrentDeathFieldStage() == 0 )
		return 

	entity player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return

	if ( !IsValid( clGlobal.levelEnt ) )
		return

	clGlobal.levelEnt.EndSignal( "OnDestroy" )
	clGlobal.levelEnt.EndSignal( "LocalClientPlayerRespawned" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	wait 0.5

	player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return

	AnnouncementData announcement
	announcement = Announcement_Create( "" )
	string subText = GetAnnouncementSubtextString( roundNumber )
	Announcement_SetSubText( announcement, subText )
	Announcement_SetHeaderText( announcement, "#SURVIVAL_CIRCLE_WARNING" )
	Announcement_SetDisplayEndTime( announcement, circleStartTime )
	Announcement_SetStyle( announcement, ANNOUNCEMENT_STYLE_CIRCLE_WARNING )
	Announcement_SetSoundAlias( announcement, "UI_InGame_RingMoveWarning" )
	Announcement_SetPurge( announcement, true )
	Announcement_SetPriority( announcement, eHudNotificationQueuePriority.LOW )
	Announcement_SetDuration( announcement, 5.0 )

	AnnouncementFromClass( player, announcement )
}

