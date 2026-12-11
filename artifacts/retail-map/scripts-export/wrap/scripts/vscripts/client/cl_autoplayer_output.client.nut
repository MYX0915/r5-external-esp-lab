
enum eOutPutType
{
	OVERALL = 0,
	ACTIONBLOCK = 1,
	PROPERTYBAG = 2,
	_COUNT,
}

struct
{
	var outPutPanel = null

	int outPutType = eOutPutType.OVERALL
	int autoPlayerId = -1

	bool outPutPanelCreated = false
	bool outPutPanelHidden  = true
} file

global function CL_AutoPlayer_Output_Init

global function DEV_ShowAutoPlayer_Output

global function ClientCodeCallback_AutoPlayer_Output

void function CL_AutoPlayer_Output_Init()
{
	AddCallback_GameStateEnter( eGameState.Playing, OnAutoPlayerOutputStarted )
	AddCallback_GameStateEnter( eGameState.Postmatch, OnAutoPlayerOutputEnded )
}

void function DEV_ShowAutoPlayer_Output( int autoplayerId = -1 )
{
	printt( "[AutoPlayerOutput] DEV_ShowAutoPlayer_Output autoplayerId : " + autoplayerId )

	file.autoPlayerId = autoplayerId

	CreateAutoPlayerOutputPanel()
}

void function CreateAutoPlayerOutputPanel()
{
	if ( GetCurrentPlaylistVarBool( "dev_ap_output_debug_panel_disable", false ) )
		return



















}

void function OnAutoPlayerOutputStarted()
{
	printt( "[AutoPlayerOutput] Started" )

	entity localClientPlayer = GetLocalClientPlayer()
	if ( localClientPlayer.HasMatchAdminRole() && localClientPlayer.IsObserver() && localClientPlayer.GetTeam() == TEAM_SPECTATOR )
	{
		CreateAutoPlayerOutputPanel()
	}
}

void function OnAutoPlayerOutputEnded()
{
	printt( "[AutoPlayerOutput] Ended" )

	if ( file.outPutPanel != null )
	{
		RuiDestroyIfAlive( file.outPutPanel )
		file.outPutPanel = null

		file.outPutPanelCreated = false

		DeregisterButtonPressedCallback( KEY_X,		OnToggleButtonOutputVisibility )
		DeregisterButtonPressedCallback( KEY_UP,	OnUpButtonOutputType )
		DeregisterButtonPressedCallback( KEY_DOWN,	OnDownButtonOutputType )
	}
}

void function RequestOutputUpdate_Thread()
{
	while( true )
	{
		if ( !file.outPutPanelHidden )
		{
			entity clientPlayer = GetLocalClientPlayer()
			if ( IsValid( clientPlayer ) )
			{
				entity currentObserverTarget = clientPlayer.GetObserverTarget()
				if ( IsValid( currentObserverTarget ) && currentObserverTarget.IsBot() )
				{
					file.autoPlayerId = currentObserverTarget.GetEntIndex()
				}
			}

			if( file.autoPlayerId != -1 )
			{
				AutoPlayer_RequestOutput( file.outPutType, file.autoPlayerId )
			}
		}

		if ( file.outPutPanel == null )
			return

		wait 0.5
	}
}

void function OnUpButtonOutputType( var button )
{
	file.outPutType--

	if ( file.outPutType < eOutPutType.OVERALL )
	{
		file.outPutType = eOutPutType.PROPERTYBAG
	}
}

void function OnDownButtonOutputType( var button )
{
	file.outPutType++

	if ( file.outPutType > eOutPutType.PROPERTYBAG )
	{
		file.outPutType = eOutPutType.OVERALL
	}
}

void function OnToggleButtonOutputVisibility( var button )
{
	printt( "[AutoPlayerOutput] OnToggleButtonOutputVisibility outPutPanelHidden: ", file.outPutPanelHidden )

	if( file.outPutPanel )
	{
		RuiSetBool( file.outPutPanel, "isOpen", file.outPutPanelHidden )
	}

	file.outPutPanelHidden = !file.outPutPanelHidden
}

void function ClientCodeCallback_AutoPlayer_Output( string output )
{
	if( file.outPutPanel && !file.outPutPanelHidden )
	{
		switch ( file.outPutType )
		{
			case eOutPutType.OVERALL:
				RuiSetString( file.outPutPanel, "outPutType", "Type: Overall" )
				break
			case eOutPutType.ACTIONBLOCK:
				RuiSetString( file.outPutPanel, "outPutType", "Type: ActionBlock" )
				break
			case eOutPutType.PROPERTYBAG:
				RuiSetString( file.outPutPanel, "outPutType", "Type: PropertyBag" )
				break
			default:
				return
		}

		RuiSetString( file.outPutPanel, "outPutContent", output )
	}
}

