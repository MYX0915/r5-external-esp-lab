
























global function CLUI_Ranked_Init
global function PopulateRuiWithRankedBadgeDetails
global function PopulateRuiWithPreviousSeasonRankedBadgeDetails
global function CreateNestedRankedRui
global function SharedRanked_FillInRuiEmblemText
global function Ranked_PartyMeetsRankedDifferenceRequirements
global function Ranked_GetPartyHighestRankedTier
global function Ranked_GetCurrentRankedPlaylistName
global function Ranked_PartyMeetsRankedSquadRankRequirements
global function Ranked_PartyAboveSoloQueueRankThreshold
global function Ranked_HasSoloQueueRankScoreThreshold

global function Ranked_GetFairScoringMatchTypeName
global function Ranked_GetFairScoringMatchTypeShortName
global function Ranked_GetFairScoringMatchTypeDescription
global function Ranked_GetFairScoringMatchTypeAnnouncementSubtext
global function Ranked_GetFairScoringMatchTypeIcon
global function Ranked_GetFairScoringMatchTypeFromAdjustment




global function ShRanked_RegisterNetworkFunctions
global function ServerToClient_Ranked_UpdatePlayerPrevRankedScore
global function ServerToClient_Ranked_UpdatePlayerPrevLadderPos

global function ServerToClient_Ranked_PlacementUpdated_UpdateRP
global function Ranked_TryDisplayPlacementRPUpdateForPlayerDeath





const string RANKED_IN_MATCH_SCORE_PROGRESS_SOUND = "UI_InGame_Ranked_Milestone_RP_Positive"

struct PlacementUpdateData
{
	int placementUpdate = 0
	int kpChange = 0
}





















struct
{
	bool skipScoreProgressSFX = false
}
tuning

struct
{













		table<int, PlacementUpdateData> eliminatedTeamObitUpdateMap
		bool rankedInMatchScoreProgressInitialized = false
		bool rankedInMatchScoreProgressSoundPlayed = false

		float oldSquadTierScore = 0


} file

void function CLUI_Ranked_Init()
{

		if ( !GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_RANKED ) )
			return

		AddCallback_OnScoreboardCreated( OnScoreboardCreated )
		AddCallback_OnGameStateChanged( OnGameStateChanged )

		Obituary_SetHorizontalOffset( -25 ) 
		AddOnSpectatorTargetChangedCallback( Ranked_OnSpectateTargetChanged )


	RegisterTuningStruct( "tuning", "clui_ranked_" )
}


void function ShRanked_RegisterNetworkFunctions()
{
	if ( !GetConVarBool( RANKED_ENABLE_NON_RANKED_SCORE_POSITION ) && !GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_RANKED ) )
		return

	
	RegisterNetVarIntChangeCallback( "nv_currentRankedScore", OnRankedScoreChanged )
	RegisterNetVarIntChangeCallback( "nv_currentRankedLadderPosition", OnRankedLadderPositionChanged )








	if ( !GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_RANKED ) )
		return

	

	RegisterNetVarIntChangeCallback( "inMatchRankScoreProgress", OnRankedInMatchScoreProgressChanged )
	if ( Ranked_EntryCostAdjustmentEnabled() )
	{
		RegisterNetVarIntChangeCallback( "fairScoringLobbyTier", OnRankedLobbyTierChanged )
		RegisterNetVarFloatChangeCallback( "rankedSquadTierScore", OnRankedSquadTierChanged )
	}

}


void function OnRankedInMatchScoreProgressChanged( entity player, int newScore )
{
	if ( IsLobby() || player != GetLocalViewPlayer() )
		return

	if ( !file.rankedInMatchScoreProgressInitialized )
	{
		file.rankedInMatchScoreProgressInitialized = true
		return
	}

	if ( newScore < 0 || file.rankedInMatchScoreProgressSoundPlayed || tuning.skipScoreProgressSFX )
		return

	file.rankedInMatchScoreProgressSoundPlayed = true
	EmitUISound( RANKED_IN_MATCH_SCORE_PROGRESS_SOUND )
}


void function ServerToClient_Ranked_UpdatePlayerPrevRankedScore ( entity player, int score )
{
	if ( IsLobby() )
		return

	if ( score == SHARED_RANKED_INVALID_RANK_SCORE )
		return

	if ( !IsValid( player ) )
		return

	EHI playerEHI = ToEHI( player )
	Ranked_UpdateEHIRankScorePrevSeason( playerEHI, score )
}

void function ServerToClient_Ranked_UpdatePlayerPrevLadderPos ( entity player, int pos )
{
	if ( IsLobby() )
		return

	if ( pos == SHARED_RANKED_INVALID_LADDER_POSITION )
		return

	if ( !IsValid( player ) )
		return

	EHI playerEHI = ToEHI( player )
	Ranked_UpdateEHIRankedLadderPositionPrevSeason( playerEHI, pos )
}


void function ServerToClient_Ranked_PlacementUpdated_UpdateRP( int eliminatedTeam, int placementUpdate, int kpChange )
{
	if ( !Ranked_ShowObitFeedRP() )
		return

	if ( eliminatedTeam in file.eliminatedTeamObitUpdateMap )
	{
		DisplayPlacementRPUpdate( placementUpdate, kpChange )
		delete file.eliminatedTeamObitUpdateMap[eliminatedTeam]
	}
	else
	{
		PlacementUpdateData updateData
		updateData.placementUpdate = placementUpdate
		updateData.kpChange = kpChange
		file.eliminatedTeamObitUpdateMap[ eliminatedTeam ] <- updateData
	}
}

void function Ranked_TryDisplayPlacementRPUpdateForPlayerDeath( entity player )
{
	if ( !IsValidPlayer( player ) )
		return

	int team = player.GetTeam()

	if ( GetPlayerArrayOfTeam_Alive( team ).len() != 0 )
		return

	if ( team in file.eliminatedTeamObitUpdateMap )
	{
		PlacementUpdateData updateData = file.eliminatedTeamObitUpdateMap[team]
		DisplayPlacementRPUpdate( updateData.placementUpdate, updateData.kpChange )
		delete file.eliminatedTeamObitUpdateMap[team]
	}
	else
	{
		PlacementUpdateData updateData
		file.eliminatedTeamObitUpdateMap[team] <- updateData
	}
}

void function DisplayPlacementRPUpdate( int placementUpdate, int kpChange )
{
	if ( placementUpdate == 0 )
	{
		Obituary_Print_Localized( Localize( "#PLACEMENT_UPDATED_NO_RP" ), <25, 255, 25>, COLOR_OBITUARY_DEFAULT, COLOR_OBITUARY_DEFAULT, COLOR_OBITUARY_DEFAULT, 0, false, OBIT_FLAG_SQUAD_WIPE )
	}
	else
	{
		Obituary_Print_Localized( Localize( "#PLACEMENT_UPDATED_WITH_RP", placementUpdate ), <25, 255, 25>, COLOR_OBITUARY_DEFAULT, COLOR_OBITUARY_DEFAULT, COLOR_OBITUARY_DEFAULT, 0, false, OBIT_FLAG_SQUAD_WIPE )
	}

	if ( kpChange > 0 )
	{
		Obituary_Print_Localized( Localize( "#KILL_POINTS_UPGRADED", kpChange ), <25, 255, 25>, COLOR_OBITUARY_DEFAULT, COLOR_OBITUARY_DEFAULT, COLOR_OBITUARY_DEFAULT, 0, false, OBIT_FLAG_SQUAD_WIPE  )
	}
}


void function OnRankedScoreChanged( entity player, int new )
{
	if ( IsLobby() )
		return

	if ( new == SHARED_RANKED_INVALID_RANK_SCORE )
		return

	EHI playerEHI = ToEHI( player )
	Ranked_UpdateEHIRankScore( playerEHI, new )
	RunUIScript( "Ranked_UpdateEHIRankScore", playerEHI, new )





	if ( player != GetLocalViewPlayer() )
		return

	if ( GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_RANKED ) )
	{



		SetRankedIcon( new, Ranked_GetLadderPosition( player ) )

	}
}





























void function OnRankedLobbyTierChanged( entity player, int lobbyTier )
{
	
	player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return

	if ( GetGameState() != eGameState.WaitingForPlayers )
		return

	float squadTierScore = Ranked_GetSquadTierScore_ForPlayer( player )
	if ( squadTierScore < 0 )
		return

	Survival_UpdatePrematchOverviewFairScore_Ranked( squadTierScore, lobbyTier )
}

void function OnRankedSquadTierChanged( entity player, float squadTierScore )
{
	if ( !IsValid( player ) || player != GetLocalClientPlayer() )
		return

	squadTierScore = Ranked_RemoveReplayDelayFromSquadTierScore( squadTierScore )

	if ( GetGameState() == eGameState.WaitingForPlayers )
	{
		int lobbyTier = Ranked_GetLobbyTier()
		if ( lobbyTier >= 0 )
		{
			Survival_UpdatePrematchOverviewFairScore_Ranked( squadTierScore, lobbyTier )
		}
	}
	else if ( GetGameState() >= eGameState.Prematch && file.oldSquadTierScore != squadTierScore && squadTierScore > 0 )
	{
		
		thread DisplayTeammateFailedToConnect_Thread( file.oldSquadTierScore, squadTierScore )
	}

	if ( squadTierScore != -1 )
	{
		file.oldSquadTierScore = squadTierScore
	}
}

void function DisplayTeammateFailedToConnect_Thread( float oldSquadTierScore, float newSquadTierScore )
{
	AssertIsNewThread()
	wait 3.0 

	int oldFairScoringMatchType = Ranked_GetFairScoringMatchType( oldSquadTierScore, Ranked_GetLobbyTier() )
	int newFairScoringMatchType = Ranked_GetFairScoringMatchType( newSquadTierScore, Ranked_GetLobbyTier() )

	if ( oldFairScoringMatchType != newFairScoringMatchType )
	{
		string newSquadTierName = Localize( Ranked_GetTierName( int(newSquadTierScore) ) )
		string locStringToUse = newFairScoringMatchType == eFairScoringMatchType.CHALLENGER ? "#RANKED_DOWN_A_TEAMMATE_SET_CHALLENGER" : "#RANKED_DOWN_A_TEAMMATE_REMOVE_GOLIATH"
		Obituary_Print_Localized( Localize( locStringToUse, newSquadTierName ) )
	}
	else if ( int(oldSquadTierScore) > int(newSquadTierScore) )
	{
		string newSquadTierName = Localize( Ranked_GetTierName( int(newSquadTierScore) ) )
		Obituary_Print_Localized( Localize( "#RANKED_DOWN_A_TEAMMATE_UPDATE_SQUAD_TIER", newSquadTierName ) )
	}
	else
	{	
		Obituary_Print_Localized( Localize( "#RANKED_DOWN_A_TEAMMATE" ) )
	}

	wait 2.0 

	entity localPlayer = GetLocalViewPlayer()
	bool includeLossForgiveness = GetRankedGameData( localPlayer, "lastGameRankedForgiveness" ) == 1
	bool includePotentialLossForgiveness = !SharedRanked_DidPlayerEverHaveAFullTeam( localPlayer )

	if ( includeLossForgiveness )
	{
		Obituary_Print_Localized( Localize( "#RANKED_MESSAGE_KEEP_RP" ), <255,255,255>, <255,255,255>, <255,255,255>, <255,255,255>, 0.0, false, OBIT_FLAG_NONE )
	}
	else if ( includePotentialLossForgiveness )
	{
		Obituary_Print_Localized( Localize( "#RANKED_MESSAGE_MAYBE_KEEP_RP" ), <255,255,0>, <255,255,0>, <255,255,0>, <255,255,0>, 0.0, true, OBIT_FLAG_NONE )
	}
}




void function OnScoreboardCreated()
{
	if ( GetLocalViewPlayer() == null )
		return

	int score     = GetPlayerRankScore( GetLocalViewPlayer() )
	int ladderPos = Ranked_GetLadderPosition( GetLocalViewPlayer() )




	SetRankedIcon( score, ladderPos )

}




void function OnGameStateChanged( int newVal )
{
	if ( IsLobby() )
		return

	Assert( GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_RANKED ) )

	var rui       = ClGameState_GetRui()
	int gameState = newVal

	if ( gameState == eGameState.Prematch )
	{
		file.rankedInMatchScoreProgressInitialized = false
		file.rankedInMatchScoreProgressSoundPlayed = false
	}

	if ( gameState >= eGameState.Prematch )
	{
		RuiSetBool( rui, "isRankedRumble", false )
		RuiSetBool( rui, "showRanked", true )
		OnScoreboardCreated()
	}




}




void function OnRankedLadderPositionChanged( entity player, int new )
{
	if ( IsLobby() )
		return

	if ( new == SHARED_RANKED_INVALID_LADDER_POSITION ) 
		return

	EHI playerEHI = ToEHI( player )
	Ranked_UpdateEHIRankedLadderPosition( playerEHI, new )
	RunUIScript( "Ranked_UpdateEHIRankedLadderPosition", playerEHI, new )

	if ( player != GetLocalViewPlayer() )
		return

	if ( GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_RANKED ) )
	{



		SetRankedIcon( GetPlayerRankScore( player ), new )

	}
}







void function SetRankedIcon( int score, int ladderPos )

{
	var rui = ClGameState_GetRui()
	if ( rui == null )
		return

	if ( score < 0 )
		return




	PopulateRuiWithRankedBadgeDetails( rui, score, ladderPos )


	if ( GetLocalViewPlayer() != null )
		RuiTrackInt( rui, "inMatchRankScoreProgress", GetLocalViewPlayer(), RUI_TRACK_SCRIPT_NETWORK_VAR_INT, GetNetworkedVariableIndex( "inMatchRankScoreProgress" ) )
}




void function Ranked_OnSpectateTargetChanged( entity spectatingPlayer, entity prevSpectatorTarget, entity newSpectatorTarget )
{
	
	if ( IsValid( newSpectatorTarget ) && newSpectatorTarget.IsPlayer() )
	{



		SetRankedIcon( GetPlayerRankScore( newSpectatorTarget ), Ranked_GetLadderPosition( newSpectatorTarget ) )

	}
}








































































































































































































































































































































































































































































































































































































































































































































void function PopulateRuiWithRankedProvisionalBadgeDetails( var rui, int numMatchesCompleted, int rankScore, int ladderPosition, bool isNested = false, int maxPips = 10, bool useDynamicPips = false, bool isPromotional = false )
{
	
	RuiSetInt( rui, "startPip", 0 )
	RuiSetInt( rui, "maxPips", maxPips )
	RuiSetBool( rui, "useDynamicPips", useDynamicPips )
	RuiSetBool( rui, "isPromotional", isPromotional )

	RuiSetInt( rui, "placementProgress", numMatchesCompleted )
	for ( int i = 0; i < numMatchesCompleted; i++ )
		RuiSetBool( rui, format("wonGame%d", i ) , true )

	SharedRankedDivisionData playerRank = GetCurrentRankedDivisionFromScoreAndLadderPosition( rankScore, ladderPosition )
	RuiSetImage( rui, "rankedIcon", playerRank.tier.icon )
	RuiSetInt( rui, "emblemDisplayMode", playerRank.emblemDisplayMode )

	switch( playerRank.emblemDisplayMode )
	{
		case emblemDisplayMode.DISPLAY_DIVISION:
		{
			RuiSetString( rui, "emblemText", playerRank.emblemText )
			break
		}

		case emblemDisplayMode.DISPLAY_RP:
		{
			string rankScoreShortened = FormatAndLocalizeNumber( "1", float( rankScore ), IsTenThousandOrMore( rankScore ) )
			RuiSetString( rui, "emblemText", Localize( "#RANKED_POINTS", rankScoreShortened ) )
			break
		}

		case emblemDisplayMode.DISPLAY_LADDER_POSITION:
		{
			string ladderPosShortened
			if ( ladderPosition == SHARED_RANKED_INVALID_LADDER_POSITION )
				ladderPosShortened = ""
			else
				ladderPosShortened = Localize( "#RANKED_LADDER_POSITION_DISPLAY", FormatAndLocalizeNumber( "1", float( ladderPosition ), IsTenThousandOrMore( ladderPosition ) ) )

			RuiSetString( rui, "emblemText", ladderPosShortened )
			break
		}

		case emblemDisplayMode.NONE:
		default:
		{
			RuiSetString( rui, "emblemText", "" )
			break
		}
	}

	RuiSetString( rui, "emblemText", "" )
	RuiSetImage( rui, "rankedIcon", $"" )

	if ( !isNested )
	{
		SharedRankedDivisionData currentRank = GetCurrentRankedDivisionFromScoreAndLadderPosition( SHARED_RANKED_ROOKIE_FLOOR_VALUE, SHARED_RANKED_INVALID_LADDER_POSITION )
		RuiDestroyNestedIfAlive( rui, "rankedBadgeHandle" )



		CreateNestedRankedRui( rui, currentRank.tier, "rankedBadgeHandle", SHARED_RANKED_ROOKIE_FLOOR_VALUE, SHARED_RANKED_INVALID_LADDER_POSITION )

	}
}




void function PopulateRuiWithRankedBadgeDetails( var rui, int rankScore, int ladderPosition, bool isNested = false )

{
	
	SharedRankedDivisionData currentRank = GetCurrentRankedDivisionFromScoreAndLadderPosition( rankScore, ladderPosition )
	
	SharedRankedTierData currentTier     = currentRank.tier
	RuiSetImage( rui, "rankedIcon", currentTier.icon )














	if ( currentTier.isLadderOnlyTier ) 
	{
		SharedRankedTierData tierByScore = GetCurrentRankedDivisionFromScore( rankScore ).tier
		RuiSetInt( rui, "rankedIconState", tierByScore.index + 1 )
	}
	else
	{
		RuiSetInt( rui, "rankedIconState", currentTier.index )
	}

	SharedRanked_FillInRuiEmblemText( rui, currentRank, rankScore, ladderPosition )

	if ( !isNested )
	{
		RuiDestroyNestedIfAlive( rui, "rankedBadgeHandle" )



		CreateNestedRankedRui( rui, currentRank.tier, "rankedBadgeHandle", rankScore, ladderPosition )

	}
}

void function PopulateRuiWithPreviousSeasonRankedBadgeDetails( var rui, int rankScore, int ladderPosition, bool isNested = false )
{
	SharedRankedDivisionData currentRank = GetCurrentRankedDivisionFromScoreAndLadderPosition( rankScore, ladderPosition )
	
	SharedRankedTierData currentTier     = currentRank.tier
	RuiSetImage( rui, "rankedIconPrev", currentTier.icon )
	if ( currentTier.isLadderOnlyTier ) 
	{
		SharedRankedTierData tierByScore = GetCurrentRankedDivisionFromScore( rankScore ).tier
		RuiSetInt( rui, "rankedIconStatePrev", tierByScore.index + 1 )
	}
	else
	{
		RuiSetInt( rui, "rankedIconStatePrev", currentTier.index )
	}

	SharedRanked_FillInRuiEmblemText( rui, currentRank, rankScore, ladderPosition, "Prev" )

	if ( !isNested )
	{
		RuiDestroyNestedIfAlive( rui, "rankedBadgeHandlePrev" )
		CreateNestedRankedRui( rui, currentRank.tier, "rankedBadgeHandlePrev", rankScore, ladderPosition )
	}
}


void function PopulateRuiWithHistoricalRankedBadgeDetails( var rui, int rankScore, int ladderPosition, string rankedSeasonGUID, bool isNested = false )
{
	SharedRankedDivisionData historicalRank = Ranked_GetHistoricalRankedDivisionFromScoreAndLadderPosition( rankScore, ladderPosition, rankedSeasonGUID )
	SharedRankedTierData historicalTier     = historicalRank.tier
	RuiSetImage( rui, "rankedIcon", historicalTier.icon )
	

	if ( historicalTier.isLadderOnlyTier ) 
	{
		SharedRankedTierData tierByScore = Ranked_GetHistoricalRankedDivisionFromScore( rankScore, rankedSeasonGUID ).tier
		RuiSetInt( rui, "rankedIconState", tierByScore.index + 1 )
	}
	else
	{
		RuiSetInt( rui, "rankedIconState", historicalTier.index )
	}

	SharedRanked_FillInRuiEmblemText( rui, historicalRank, rankScore, ladderPosition )

	if ( !isNested )
	{
		RuiDestroyNestedIfAlive( rui, "rankedBadgeHandle" )
		CreateNestedHistoricalRankedRui( rui, historicalRank.tier, rankedSeasonGUID, "rankedBadgeHandle", rankScore, ladderPosition )
	}
}





var function CreateNestedRankedRui( var pRui, SharedRankedTierData tier, string varName, int score, int ladderPosition )

{
	
	entity uiPlayer = GetLocalClientPlayer()
	if ( !Ranked_HasCompletedProvisionalMatches( uiPlayer ) )
	{
		var rui = RuiCreateNested( pRui, varName, RANKED_PLACEMENT_BADGE )
		int numMatchesCompleted = Ranked_GetNumProvisionalMatchesCompleted( uiPlayer )
		PopulateRuiWithRankedProvisionalBadgeDetails( rui, numMatchesCompleted, score, ladderPosition, true )
		return rui
	}
	else if ( RankedTrials_PlayerHasIncompleteTrial( uiPlayer ) )
	{
		var rui = RuiCreateNested( pRui, varName, RANKED_PLACEMENT_BADGE )

		ItemFlavor currentTrial = RankedTrials_GetAssignedTrial( uiPlayer )
		int numMatchesCompleted = RankedTrials_GetGamesPlayedInTrialsState( uiPlayer )
		int maxMatches = RankedTrials_GetGamesAllowedInTrialsState( uiPlayer, currentTrial )

		PopulateRuiWithRankedProvisionalBadgeDetails( rui, numMatchesCompleted, score, ladderPosition, true, maxMatches, true, true )
		return rui
	}
	else
	{
		var rui = RuiCreateNested( pRui, varName, tier.iconRuiAsset )



		PopulateRuiWithRankedBadgeDetails( rui, score, ladderPosition, true )

		return rui
	}

	unreachable
}


var function CreateNestedHistoricalRankedRui( var pRui, SharedRankedTierData tier, string rankedSeasonGUID, string varName, int score, int ladderPosition )
{
	var rui = RuiCreateNested( pRui, varName, tier.iconRuiAsset )

	PopulateRuiWithHistoricalRankedBadgeDetails( rui, score, ladderPosition, rankedSeasonGUID, true )

	return rui
}


void function SharedRanked_FillInRuiEmblemText( var rui, SharedRankedDivisionData divData, int rankScore, int ladderPosition, string ruiArgumentPostFix = "" )
{
	
	entity uiPlayer = GetLocalClientPlayer()
	bool useProvisionalFix = !Ranked_HasCompletedProvisionalMatches( uiPlayer ) || RankedTrials_PlayerHasIncompleteTrial( uiPlayer )

	if ( useProvisionalFix )
	{
		RuiSetInt( rui, "emblemDisplayMode" + ruiArgumentPostFix, emblemDisplayMode.NONE )
		RuiSetString( rui, "emblemText" + ruiArgumentPostFix, "" )
		return
	}

	RuiSetInt( rui, "emblemDisplayMode" + ruiArgumentPostFix, divData.emblemDisplayMode )
	switch( divData.emblemDisplayMode )
	{
		case emblemDisplayMode.DISPLAY_DIVISION:
		{
			RuiSetString( rui, "emblemText" + ruiArgumentPostFix, divData.emblemText )
			break
		}

		case emblemDisplayMode.DISPLAY_RP:
		{
			string rankScoreShortened = FormatAndLocalizeNumber( "1", float( rankScore ), IsTenThousandOrMore( rankScore ) )
			RuiSetString( rui, "emblemText" + ruiArgumentPostFix, Localize( "#RANKED_POINTS", rankScoreShortened ) )
			break
		}

		case emblemDisplayMode.DISPLAY_LADDER_POSITION:
		{
			string ladderPosShortened
			if ( ladderPosition == SHARED_RANKED_INVALID_LADDER_POSITION )
				ladderPosShortened = ""
			else
				ladderPosShortened = Localize( "#RANKED_LADDER_POSITION_DISPLAY", FormatAndLocalizeNumber( "1", float( ladderPosition ), IsTenThousandOrMore( ladderPosition ) ) )

			RuiSetString( rui, "emblemText" + ruiArgumentPostFix, ladderPosShortened )
			break
		}

		case emblemDisplayMode.NONE:
		default:
		{
			RuiSetString( rui, "emblemText" + ruiArgumentPostFix, "" )
			break
		}
	}







}

string function Ranked_GetCurrentRankedPlaylistName()
{
	array< string > visiblePlaylists = GetVisiblePlaylistNames()
	for ( int i = 0; i < visiblePlaylists.len(); i++ )
	{
		string playlistName = visiblePlaylists[i]
		if ( GameModeVariant_IsActiveForPlaylist( playlistName, eGameModeVariants.SURVIVAL_RANKED ) )
			return playlistName
	}

	return ""
}

bool function Ranked_HasSoloQueueRankScoreThreshold( string playlistName )
{
	return Ranked_GetSoloQueueRankScoreThreshold( playlistName ) >= 0
}


string function Ranked_GetFairScoringMatchTypeName( int matchType )
{
	switch ( matchType )
	{
		case eFairScoringMatchType.STANDARD:
			return ""
		case eFairScoringMatchType.CHALLENGER:
			return "#RANKED_MATCH_TYPE_CHALLENGER"
		case eFairScoringMatchType.GOLIATH:
			return "#RANKED_MATCH_TYPE_GOLIATH"
	}

	return "#RANKED_MATCH_TYPE_LOADING"
}

string function Ranked_GetFairScoringMatchTypeShortName( int matchType )
{
	switch ( matchType )
	{
		case eFairScoringMatchType.STANDARD:
			return ""
		case eFairScoringMatchType.CHALLENGER:
			return "#RANKED_MATCH_TYPE_CHALLENGER_SHORT"
		case eFairScoringMatchType.GOLIATH:
			return "#RANKED_MATCH_TYPE_GOLIATH_SHORT"
	}

	return "#RANKED_MATCH_TYPE_LOADING_SHORT"
}

string function Ranked_GetFairScoringMatchTypeDescription( int matchType, int entryCostAdjustmentPercent )
{
	switch ( matchType )
	{
		case eFairScoringMatchType.CHALLENGER:
			return Localize( "#RANKED_MATCH_TYPE_CHALLENGER_DESC", entryCostAdjustmentPercent )
		case eFairScoringMatchType.GOLIATH:
			return Localize( "#RANKED_MATCH_TYPE_GOLIATH_DESC", entryCostAdjustmentPercent )
	}

	return ""
}

string function Ranked_GetFairScoringMatchTypeAnnouncementSubtext( int matchType )
{
	switch( matchType )
	{
		case eFairScoringMatchType.GOLIATH:
			return Localize( "#RANKED_MATCH_TYPE_ANNOUCEMENT_SUBTEXT_GOLIATH" )
		case eFairScoringMatchType.CHALLENGER:
			return Localize( "#RANKED_MATCH_TYPE_ANNOUCEMENT_SUBTEXT_CHALLENGER" )
	}

	return ""
}

asset function Ranked_GetFairScoringMatchTypeIcon( int matchType )
{
	switch ( matchType )
	{
		case eFairScoringMatchType.STANDARD:
			return $""
		case eFairScoringMatchType.CHALLENGER:
			return $"rui/menu/ranked/ranked_icon_challenger"
		case eFairScoringMatchType.GOLIATH:
			return $"rui/menu/ranked/ranked_icon_goliath"
	}

	return $""
}

int function Ranked_GetFairScoringMatchTypeFromAdjustment( int entryCostAdjustment )
{
	if ( entryCostAdjustment == 0 )
	{
		return eFairScoringMatchType.STANDARD
	}
	else if ( entryCostAdjustment < 0 )
	{
		return eFairScoringMatchType.CHALLENGER
	}
	else if ( entryCostAdjustment > 0 )
	{
		return eFairScoringMatchType.GOLIATH
	}

	unreachable
}


bool function Ranked_PartyAboveSoloQueueRankThreshold( string playlistName )
{
	if ( !Ranked_HasSoloQueueRankScoreThreshold( playlistName ) )
		return false

	if ( !IsFullyConnected() )
		return false

	Party party = GetParty()
	foreach ( member in party.members )
	{
		CommunityUserInfo ornull userInfoOrNull = GetUserInfo( member.hardware, member.uid )
		if ( userInfoOrNull != null )
		{
			CommunityUserInfo userInfo = expect CommunityUserInfo( userInfoOrNull )
			if ( userInfo.rankScore >= Ranked_GetSoloQueueRankScoreThreshold( playlistName ) )
				return true
		}
	}

	return false
}

bool function Ranked_PartyMeetsRankedSquadRankRequirements( string playlistName )
{
	if ( !IsFullyConnected() )
		return false

	if ( GetPartySize() <= 1 )
		return true

	return !Ranked_PartyAboveSoloQueueRankThreshold( playlistName )
}

bool function Ranked_PartyMeetsRankedDifferenceRequirements()
{
	if ( !IsFullyConnected() )
		return false

	if ( GetCurrentPlaylistVarBool( RANKED_DEV_PLAYTEST_PLAYLIST_VAR, false ) )
		return true

	if ( GetCurrentPlaylistVarBool( RANKED_IGNORE_MAX_TIER_DIFFERENTIAL_PLAYLIST_VAR, false ) )
		return true

	Party party = GetParty()
	if ( party.members.len() == 0 )
		return true




	string selectedRankedPlaylist = GetCurrentPlaylistName()


	if ( GetPartySize() >= GetMaxTeamSizeForPlaylist( selectedRankedPlaylist ) && GetPlaylistVarBool( selectedRankedPlaylist, RANKED_PARTY_IGNORE_MAX_TIER_DIFFERENTIAL_PLAYLIST_VAR, false ) )
		return true

	int partyMaxTier = 0
	int partyMinTier = INT_MAX
	foreach ( member in party.members )
	{
		CommunityUserInfo ornull userInfoOrNull = GetUserInfo( member.hardware, member.uid )
		if ( userInfoOrNull != null )
		{
			CommunityUserInfo userInfo = expect CommunityUserInfo( userInfoOrNull )
			SharedRankedTierData tierData = GetCurrentRankedDivisionFromScore( userInfo.rankScore ).tier
			if ( tierData.index < partyMinTier )
				partyMinTier = tierData.index

			if ( tierData.index > partyMaxTier )
				partyMaxTier = tierData.index
		}
	}

	if(partyMinTier >  partyMaxTier ) 
		return true

	return (partyMaxTier - partyMinTier) < Ranked_RankedPartyMaxTierDifferential()
}

string function Ranked_GetPartyHighestRankedTier()
{
	int partyMaxTier = -1
	Party party = GetParty()
	SharedRankedTierData higherTierData

	foreach ( member in party.members )
	{
		CommunityUserInfo ornull userInfoOrNull = GetUserInfo( member.hardware, member.uid )
		if ( userInfoOrNull != null )
		{
			CommunityUserInfo userInfo = expect CommunityUserInfo( userInfoOrNull )
			SharedRankedTierData tierData = GetCurrentRankedDivisionFromScoreAndLadderPosition( userInfo.rankScore, userInfo.rankedLadderPos ).tier

			if ( tierData.index > partyMaxTier )
			{
				partyMaxTier = tierData.index
				higherTierData = tierData
			}
		}
	}

	return Localize( higherTierData.name )
}









































































