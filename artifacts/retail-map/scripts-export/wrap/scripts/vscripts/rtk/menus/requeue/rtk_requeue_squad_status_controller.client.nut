






global function UICallback_RequeueSquadStatus_UpdateSquadMembers


global struct RTKRequeueSquadStatus_Properties
{
	rtk_panel squadMembers
}


global struct RTKRequeueSquadMember
{
	string name
	int platformID
	vector color
	bool isPartyLeader
	bool isDisabled
	bool hasOptIn
	bool isBot
}

global struct RTKRequeueSquadStatusModel
{
	bool isRequeueWithSquadEnabled
	bool showSquadMembers
	bool showPartyMembers
	bool showUpNext
	array<RTKRequeueSquadMember> squad
	array<RTKRequeueSquadMember> party
	string mapModeText
	string matchmakingText
	string timerText
}



























































RTKRequeueSquadMember function RTKRequeueSquadStatus_GetSquadMemberData( int index, entity player, RequeueData requeueData, bool isPartyData = false )
{
	PlayerInfo playerData = CL_Squad_GetPlayerInfo( player )
	bool isPartyMatchmaking = IsMyPartyMatchmaking()
	bool isSquadOptIn = requeueData.squadState[ index ] == eRequeueOptInChoice.SQUAD
	bool isPartyOptIn = Requeue_AmIOptedInParty() ? requeueData.squadState[ index ] == eRequeueOptInChoice.PARTY && IsInMyParty( player.GetUserID() ) : requeueData.squadState[ index ] == eRequeueOptInChoice.PARTY

	RTKRequeueSquadMember squadMemberModel
	squadMemberModel.name = GetDisplayablePlayerNameFromEHI( playerData.ehi )
	squadMemberModel.platformID = EHI_GetPlatformID( playerData.ehi )
	squadMemberModel.isBot = playerData.isBot
	squadMemberModel.isPartyLeader = GetPartySize() > 1 ? player.IsPartyLeader() : false
	squadMemberModel.color = GetPlayerInfoColor( player ) / 255.0

	
	if ( isPartyData )
	{
		squadMemberModel.hasOptIn = isPartyOptIn
		squadMemberModel.isDisabled = ( isPartyMatchmaking && !isPartyOptIn )
	}
	else
	{
		squadMemberModel.hasOptIn = isSquadOptIn
		squadMemberModel.isDisabled = ( isPartyMatchmaking && !isSquadOptIn ) || isPartyOptIn || Requeue_IsPlayerAboveSoloRequiredTier( player )
	}

	return squadMemberModel
}

void function UICallback_RequeueSquadStatus_UpdateSquadMembers( string path )
{
	RequeueData requeueData = Requeue_GetData()
	bool isPartyMatchmaking = IsMyPartyMatchmaking()
	bool amIOptedInParty = Requeue_AmIOptedInParty()
	bool amIOptedInSquad = Requeue_AmIOptedInSquad()

	rtk_struct requeueModel = RTKDataModel_GetStruct( path )
	rtk_array squad = RTKStruct_GetArray( requeueModel, "squad" )
	rtk_array party = RTKStruct_GetArray( requeueModel, "party" )

	RTKArray_Clear( squad )
	RTKArray_Clear( party )

	array<entity> squadEnts = Requeue_GetPlayerTeam( GetLocalClientPlayer() )
	squadEnts.sort( SortByTeamMemberIndex )
	foreach ( index, player in squadEnts )
	{
		if ( IsValid( player ) && index < 4 && index < requeueData.squadState.len() )
		{
			rtk_struct squadMemberStruct = RTKArray_PushNewStruct( squad )
			RTKStruct_SetValue( squadMemberStruct, RTKRequeueSquadStatus_GetSquadMemberData( index, player, requeueData ) )

			rtk_struct partyMemberStruct = RTKArray_PushNewStruct( party )
			RTKStruct_SetValue( partyMemberStruct, RTKRequeueSquadStatus_GetSquadMemberData( index, player, requeueData, true ) )
		}
	}

	RTKStruct_SetString( requeueModel, "mapModeText",  Localize( "#VAR_DASH_VAR", Requeue_GetUpcomingMode(), Requeue_GetUpcomingMapName() ) )
	RTKStruct_SetString( requeueModel, "matchmakingText", Requeue_GetMatchmakingStatus() )

	if ( amIOptedInSquad )
	{
		string timerText = isPartyMatchmaking ? Localize( "#REQUEUE_NEW_PARTY" ) : Localize( "#DIALOG_REQUEUED_WITH_SQUAD_WAITING_TIMER", string( Requeue_GetRemainingSeconds() ) )
		RTKStruct_SetString( requeueModel, "timerText", timerText )
	}

	RTKStruct_SetBool( requeueModel, "showUpNext", Requeue_GetUpcomingMode().len() > 0 && Requeue_GetUpcomingMapName().len() > 0 )

	if ( Requeue_SquadOptInEnabled() )
	{
		if ( amIOptedInParty )
		{
			RTKStruct_SetBool( requeueModel, "showPartyMembers", true )
			RTKStruct_SetBool( requeueModel, "showSquadMembers", false )
		}
		else
		{
			RTKStruct_SetBool( requeueModel, "showPartyMembers", false )
			RTKStruct_SetBool( requeueModel, "showSquadMembers", true )
		}
	}
}

