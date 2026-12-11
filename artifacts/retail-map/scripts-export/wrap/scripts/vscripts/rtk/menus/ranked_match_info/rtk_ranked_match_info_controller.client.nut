

global function RTKRankedMatchInfoPanel_UpdateClientData













global struct RTKRankedLobbyData
{
	bool hide

	string squadTierTitle
	string lobbyTierTitle

	asset matchTypeIcon
	string matchTypeTitle
	string matchTypeDescription

	array<int> pipTotals
	array<string> pipLabels
	array<vector> pipColors
	int totalPlayers
	bool showPlayersInRank
	int barWidth
	array<float> teamSkillIndicatorFracs
	array<bool> pipIsHighlighted
}

global struct RTKRankedGoalEntryData
{
	string progressLabel
	string goalName
	string demotionProtectionLabel
	vector progressLabelAltColor

	bool isCompleted
}

global struct RTKRankedGoalsData
{
	array<RTKRankedGoalEntryData> matchGoals
	array<RTKRankedGoalEntryData> divisionGoals
}

const string RTK_RANKED_MATCH_INFO_PANEL_MODEL_NAME = "rankedMatchInfoPanel"
const string RTK_RANKED_MATCH_INFO_PANEL_DESTROYED_SIGNAL = "RTKRankedMatchInfoPanelDestroyed"
const vector CRITICAL_GOAL_ALT_COLOR = <255,78,29>
const vector GOAL_ALT_COLOR = <173,173,173>

































































































































































































































































































RTKRankedLobbyData function RTKRankedMatchInfoPanel_GetRankedLobbyData()
{
	RTKRankedLobbyData data
	if ( !Ranked_EntryCostAdjustmentEnabled() )
	{	
		data.hide = true
		return data
	}

	int maxPlayers = GetCurrentPlaylistVarInt( "max_players", 60 )
	int maxTeams = GetCurrentPlaylistVarInt( "max_teams", 20 )
	int squadSize = maxPlayers / maxTeams
	array<SharedRankedTierData> tiers = Ranked_GetTiers()

	data.totalPlayers = GetCurrentPlaylistVarBool( "prematch_overview_squad", false ) ? maxTeams : maxPlayers
	data.barWidth = data.totalPlayers == maxPlayers ? 16 : 36
	data.showPlayersInRank = GetCurrentPlaylistVarBool( "show_prematch_overview_numbers", true )

	array<int> rankTotals = RTKRankedMatchInfoPanel_GetRankTotals( tiers, maxPlayers, maxTeams, squadSize )
	RTKRankedMatchInfoPanel_SetPipData( data, rankTotals, tiers )


		RTKRankedMatchInfoPanel_SetFairScoringData( data, tiers )


	return data
}

array<int> function RTKRankedMatchInfoPanel_GetRankTotals( array<SharedRankedTierData> tiers, int maxPlayers, int maxTeams, int squadSize )
{
	array<int> rankTotals

	foreach ( SharedRankedTierData tier in tiers )
	{
		rankTotals.append( 0 )
	}

	rankTotals.append( 0 )

	if ( !GetCurrentPlaylistVarBool( "prematch_overview_squad", false ) )
	{
		foreach ( entity player in GetPlayerArray() )
		{
			if ( !IsValid( player ) )
				continue

			int team = player.GetTeam()
			if ( team == TEAM_UNASSIGNED || team == TEAM_SPECTATOR )
				continue

			int currentScore = GetPlayerRankScore( player )
			int ladderPosition = Ranked_GetLadderPosition( player )
			SharedRankedDivisionData currentRank = GetCurrentRankedDivisionFromScoreAndLadderPosition( currentScore, ladderPosition )

			if ( ladderPosition > 0 && ladderPosition <= Ranked_GetNumPlayersOnLadder() )
			{
				rankTotals[ rankTotals.len() - 1 ]++
			}
			else if ( currentScore >= 0 && currentRank.tier.index >= 0 && currentRank.tier.index < tiers.len() )
			{
				rankTotals[ currentRank.tier.index ]++
			}
		}
	}
	else
	{
		int minSquadSize = GetCurrentPlaylistVarBool( "prematch_overview_show_partial_squads", true ) ? 1 : squadSize

		foreach ( int team in GetAllTeams() )
		{
			array<entity> squad = GetPlayerArrayOfTeam( team )
			if ( squad.len() < minSquadSize || team == TEAM_UNASSIGNED || team == TEAM_SPECTATOR )
				continue


				int squadTierScore = int( Ranked_GetSquadTierScore_ForTeam( team ) )
				if ( squadTierScore >= 0 && squadTierScore < rankTotals.len() )
					rankTotals[ squadTierScore ]++

























		}
	}

	return rankTotals
}

string function RTKRankedMatchInfoPanel_GetRankLabel( SharedRankedTierData tier )
{
	return Localize( "`1%$" + tier.iconSimple + "%" )
}

void function RTKRankedMatchInfoPanel_SetPipData( RTKRankedLobbyData data, array<int> rankTotals, array<SharedRankedTierData> tiers )
{
	foreach ( int index, int total in rankTotals )
	{
		data.pipTotals.append( total )
		string pipLabel = ""
		if ( total > 0 )
		{
			pipLabel = index == tiers.len() ? Localize( "`1%$rui/menu/ranked/rank_icon_pred%" ) : RTKRankedMatchInfoPanel_GetRankLabel( tiers[ index ] )
		}
		data.pipLabels.append( pipLabel )
		data.pipColors.append( GetKeyColor( COLORID_RANKED_BORDER_COLOR_ROOKIE, index ) / 255.0 )
		data.teamSkillIndicatorFracs.append( -1.0 )
		data.pipIsHighlighted.append( false )
	}
}

float function RTKRankedMatchInfoPanel_GetTeamSkillIndicatorFrac( float squadTierScore )
{
	float lowestSquadTierScore = squadTierScore
	float highestSquadTierScore = squadTierScore
	foreach ( int team in GetAllTeams() )
	{
		float teamScore = Ranked_GetSquadTierScore_ForTeam( team )
		if ( teamScore < 0.0 || int( floor( teamScore ) ) != int( floor( squadTierScore ) ) )
			continue

		lowestSquadTierScore = min( lowestSquadTierScore, teamScore )
		highestSquadTierScore = max( highestSquadTierScore, teamScore )
	}

	return highestSquadTierScore > lowestSquadTierScore ? ( squadTierScore - lowestSquadTierScore ) / ( highestSquadTierScore - lowestSquadTierScore ) : 0.5
}

void function RTKRankedMatchInfoPanel_SetFairScoringData( RTKRankedLobbyData data, array<SharedRankedTierData> tiers )
{
	entity localPlayer = GetLocalClientPlayer()

	float squadTierScore = Ranked_GetSquadTierScore_ForPlayer( localPlayer )
	int lobbyTier = Ranked_GetLobbyTier()

	if ( squadTierScore >= 0.0 && int( squadTierScore ) <= tiers.len() )
	{
		data.squadTierTitle = int( squadTierScore ) == eRankedTierIndex.PREDATOR_RANK_IDX ? "#RANKED_TIER_APEX_PREDATOR" : tiers[ int( squadTierScore ) ].name
		data.teamSkillIndicatorFracs[ int( squadTierScore ) ] = RTKRankedMatchInfoPanel_GetTeamSkillIndicatorFrac( squadTierScore )
	}

	if ( lobbyTier < 0.0 || lobbyTier > eRankedTierIndex.PREDATOR_RANK_IDX )
		return

	data.lobbyTierTitle = Ranked_GetTierName( lobbyTier )
	int matchType = Ranked_GetFairScoringMatchType( squadTierScore, lobbyTier )
	int entryCostAdjustmentPercent = Ranked_GetFairScoringPercentAdjustmentForMatchType( matchType )
	data.matchTypeTitle = Ranked_GetFairScoringMatchTypeName( matchType )
	data.matchTypeDescription = Ranked_GetFairScoringMatchTypeDescription( matchType, entryCostAdjustmentPercent )
	data.matchTypeIcon = Ranked_GetFairScoringMatchTypeIcon( matchType )
	data.pipIsHighlighted[ lobbyTier ] = true
}

array<RTKRankedGoalEntryData> function RTKRankedMatchInfoPanel_GetMatchGoalsData( int grossGainedRP, int entryCost )
{
	array<RTKRankedGoalEntryData> goalsData

	RTKRankedGoalEntryData entryCostGoal
	entryCostGoal.goalName = Localize( "#RANKED_ENTRY_COST_GOAL" )
	entryCostGoal.progressLabel = Localize( "#N_SLASH_N", grossGainedRP, entryCost )
	entryCostGoal.isCompleted = grossGainedRP >= entryCost
	entryCostGoal.progressLabelAltColor = SrgbToLinear( CRITICAL_GOAL_ALT_COLOR / 255.0 )

	goalsData.append( entryCostGoal )

	return goalsData
}

array<RTKRankedGoalEntryData> function RTKRankedMatchInfoPanel_GetDivisionGoalsData( int netRPChange, int matchStartRP )
{
	array<RTKRankedGoalEntryData> goalsData

	entity localPlayer = GetLocalClientPlayer()

	SharedRankedDivisionData currentDivision = GetCurrentRankedDivisionFromScore( matchStartRP )
	SharedRankedDivisionData ornull nextDivision = GetNextRankedDivisionFromScore( matchStartRP )

	int currentRP = matchStartRP + netRPChange
	bool isInDemotionProtectionRange = matchStartRP <= currentDivision.tier.demotionProtectionThreshold
	bool isDemotionProtection = isInDemotionProtectionRange && currentDivision.tier.allowsDemotion

	if ( isDemotionProtection )
	{
		int demotionThresholdRange = currentDivision.tier.demotionProtectionThreshold - currentDivision.tier.scoreMin

		RTKRankedGoalEntryData demotionGoal
		demotionGoal.goalName = Localize( "#RANKED_EXIT_PROTECTION_GOAL" )
		demotionGoal.progressLabel = Localize( "#N_SLASH_N", netRPChange, demotionThresholdRange )
		demotionGoal.demotionProtectionLabel = Localize( "#N_SLASH_N", GetDemotionProtectionBuffer( localPlayer ), DEMOTION_BUFFER_MAX )
		demotionGoal.progressLabelAltColor = SrgbToLinear( CRITICAL_GOAL_ALT_COLOR / 255.0 )

		demotionGoal.isCompleted = currentRP >= currentDivision.tier.demotionProtectionThreshold
		goalsData.append( demotionGoal )
	}

	if ( nextDivision != null )
	{
		expect SharedRankedDivisionData( nextDivision )
		int promotionGoalProgress = (matchStartRP - currentDivision.scoreMin) + netRPChange
		int divisionScoreRange = nextDivision.scoreMin - currentDivision.scoreMin

		RTKRankedGoalEntryData promoteGoal
		promoteGoal.goalName = Localize( "#RANKED_PROMOTE_TO_NEXT_RANK_GOAL", Localize( nextDivision.divisionName ) )
		promoteGoal.progressLabel = Localize( "#N_SLASH_N", promotionGoalProgress, divisionScoreRange )
		promoteGoal.progressLabelAltColor = SrgbToLinear( GOAL_ALT_COLOR / 255.0 )

		promoteGoal.isCompleted = promotionGoalProgress >= divisionScoreRange
		goalsData.append( promoteGoal )
	}

	return goalsData
}

void function RTKRankedMatchInfoPanel_UpdateClientData()
{
	entity localPlayer = GetLocalClientPlayer()

	rtk_struct dataStruct = RTKDataModelType_GetOrCreateStruct( RTK_MODELTYPE_MENUS, RTK_RANKED_MATCH_INFO_PANEL_MODEL_NAME, "RTKRankedMatchInfoData" )
	rtk_struct ornull lobbyData = RTKStruct_GetStruct( dataStruct, "lobbyData" )

	if ( lobbyData == null )
	{
		lobbyData = RTKStruct_AddStructProperty( dataStruct, "lobbyData", "RTKRankedLobbyData" )
	}
	expect rtk_struct( lobbyData )
	RTKStruct_SetValue( lobbyData, RTKRankedMatchInfoPanel_GetRankedLobbyData() )

	rtk_struct ornull goalsData = RTKStruct_GetStruct( dataStruct, "goalsData" )
	if ( goalsData == null )
	{
		goalsData = RTKStruct_AddStructProperty( dataStruct, "goalsData", "RTKRankedGoalsData" )
	}
	expect rtk_struct( goalsData )


	int playerRankScore 
	int netRPChange

	
	if ( Ranked_IsMatchOverForPlayer( localPlayer ) )
	{
    	netRPChange = GetRankedGameData( localPlayer, "lastGameScoreDiff" )
		playerRankScore = GetRankedGameData( localPlayer, "lastGameStartingScore" )
	}
	else
    {
		netRPChange = localPlayer.GetPlayerNetInt( "inMatchRankScoreProgress" )
		playerRankScore = GetPlayerRankScore( localPlayer )
	}

	int entryCost = Ranked_GetEntryCostForPlayerFromScore( localPlayer, playerRankScore )
	int grossRPEarned = netRPChange + entryCost

	RTKRankedGoalsData goalsDataValue
	goalsDataValue.matchGoals = RTKRankedMatchInfoPanel_GetMatchGoalsData( grossRPEarned, entryCost )
	goalsDataValue.divisionGoals = RTKRankedMatchInfoPanel_GetDivisionGoalsData( netRPChange, playerRankScore )

	RTKStruct_SetValue( goalsData, goalsDataValue )


	int ladderGrossRP = RTKRankedMatchInfoPanel_GetLadderGrossRP( grossRPEarned, localPlayer )
	RunUIScript( "RTKRankedMatchInfoPanel_SetLadderGoal", ladderGrossRP )
}

int function RTKRankedMatchInfoPanel_GetLadderGrossRP( int grossRPEarned, entity localPlayer )
{	
	if ( Ranked_IsMatchOverForPlayer( localPlayer ) )
	{
		int lossProtectionAdjustment     = GetRankedGameData ( localPlayer, "lastGameLossProtectionAdjustment"  )
		int demotionProtectionAdjustment = GetRankedGameData ( localPlayer, "lastGameTierDerankingProtectionAdjustment" )
		int promotionBonus               = GetRankedGameData( localPlayer, "lastGameBonus[5]" )
		int startingLP                   = GetRankedGameData( localPlayer, "lastGameStartingScore" )
		int netLP                        = GetRankedGameData( localPlayer, "lastGameScoreDiff" )
		int finalLP                      = startingLP + netLP
		int demotionPenalty              = Ranked_GetDemotionPenaltyForScoreChange( startingLP, finalLP )

		
		grossRPEarned -= lossProtectionAdjustment
		grossRPEarned -= demotionProtectionAdjustment
		grossRPEarned -= promotionBonus
		grossRPEarned += demotionPenalty
	}

	return grossRPEarned
}

