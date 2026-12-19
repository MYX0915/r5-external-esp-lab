global function SnapbackFighterPrematchSelect_Init
global function SnapbackFighterPrematchSelect_IsEnabled
global function SnapbackFighterPrematchSelect_GetDuration
global function SnapbackFighterPrematchSelect_GetAutoSelectDuration


global function SnapbackFighterPrematchSelect_IsScreenActive










global function ServerToClient_SnapbackFighterPrematchSelect_Open
global function ServerToClient_SnapbackFighterPrematchSelect_Close
global function ServerToClient_SnapbackFighterPrematchSelect_TeammateHover
global function ServerToClient_SnapbackFighterPrematchSelect_TeammatePicked
global function UIToClient_SnapbackFighterPrematchSelect_LocalPicked
global function UIToClient_SnapbackFighterPrematchSelect_LocalHover






global function ClientToServer_SnapbackFighterPrematchSelect_OnPicked
global function ClientToServer_SnapbackFighterPrematchSelect_OnHover

const string PVAR_SNAPBACK_FIGHTER_PREMATCH_SELECT_ENABLED        = "snapback_fighter_prematch_select_enabled"
const string PVAR_SNAPBACK_FIGHTER_PREMATCH_SELECT_DURATION       = "snapback_fighter_prematch_select_duration"
const string PVAR_SNAPBACK_FIGHTER_PREMATCH_AUTOSELECT_DURATION   = "snapback_fighter_prematch_autoselect_duration"

const string SIG_SNAPBACK_PREMATCH_SELECT_TIMEOUT = "SnapbackPrematchSelectTimeout"
const string NETVAR_SNAPBACK_FIGHTER_SELECT_END_TIME = "snapbackFighterSelectEndTime"


global const int FIGHTER_GEAR_REF_COUNT_MAX = 4


const float PREMATCH_SCREEN_COVER_TOTAL_DURATION = 1.6  
const float PREMATCH_SCREEN_COVER_FADE_IN_WAIT   = 0.8  
const float PREMATCH_CHAR_SELECT_TRANSITION_IN   = 2.0  
const float PREMATCH_DEFERRED_BG_WAIT            = PREMATCH_CHAR_SELECT_TRANSITION_IN + 0.5  

struct
{






		array<var> playerBarRuis
		array<var> fighterIconRuis
		array<entity> playerBarPlayers
		table< int, int > playerSlotToRuiIndex
		array<string> cachedValidRefs
		var timerBarRui = null
		float selectEndTime = -1.0
		bool isActive = false
		entity backgroundCamera
		entity backgroundModelGeo
		entity backgroundModelSmoke

} file


void function SnapbackFighterPrematchSelect_Init()
{
	RegisterSignal( SIG_SNAPBACK_PREMATCH_SELECT_TIMEOUT )
	RegisterNetworkedVariable( NETVAR_SNAPBACK_FIGHTER_SELECT_END_TIME, SNDC_GLOBAL, SNVT_TIME, -1 )
	Remote_RegisterUIFunction( "SnapbackFighterSelectMenu_Open", "float", -1.0, FLT_MAX, 32 )
	Remote_RegisterUIFunction( "SnapbackFighterSelectMenu_Close" )
	Remote_RegisterUIFunction( "SnapbackFighterSelectMenu_AutoSelect", "int", 0, FIGHTER_GEAR_REF_COUNT_MAX )
	Remote_RegisterUIFunction( "SnapbackFighterSelectMenu_TeammateHover", "int", 0, MAX_TEAM_PLAYERS, "int", -1, FIGHTER_GEAR_REF_COUNT_MAX )
	Remote_RegisterUIFunction( "SnapbackFighterSelectMenu_TeammatePicked", "int", 0, MAX_TEAM_PLAYERS, "int", 0, FIGHTER_GEAR_REF_COUNT_MAX )
	Remote_RegisterUIFunction( "SnapbackFighterSelectMenu_SetLocalPlayerSlot", "int", 0, MAX_TEAM_PLAYERS )
	Remote_RegisterUIFunction( "SnapbackFighterSelectMenu_SetSquadMuteState", "int", 0, 1 )
	Remote_RegisterServerFunction( "ClientToServer_SnapbackFighterPrematchSelect_OnPicked", "int", 0, FIGHTER_GEAR_REF_COUNT_MAX )
	Remote_RegisterServerFunction( "ClientToServer_SnapbackFighterPrematchSelect_OnHover", "int", -1, FIGHTER_GEAR_REF_COUNT_MAX )
	Remote_RegisterClientFunction( "ServerToClient_SnapbackFighterPrematchSelect_TeammateHover", "int", 0, MAX_TEAM_PLAYERS, "int", -1, FIGHTER_GEAR_REF_COUNT_MAX )
	Remote_RegisterClientFunction( "ServerToClient_SnapbackFighterPrematchSelect_TeammatePicked", "int", 0, MAX_TEAM_PLAYERS, "int", 0, FIGHTER_GEAR_REF_COUNT_MAX )
	Remote_RegisterClientFunction( "ServerToClient_SnapbackFighterPrematchSelect_Close" )









		AddCallback_OnCharacterSelectMenuClosed( SnapbackFighterPrematchSelect_OnCharSelectClosed )
		AddCallback_GameStateEnter( eGameState.Prematch, SnapbackFighterPrematchSelect_OnGameStateExit )
		AddCallback_GameStateEnter( eGameState.Playing, SnapbackFighterPrematchSelect_OnGameStateExit )
		AddCallback_GameStateEnter( eGameState.WaitingForPlayers, SnapbackFighterPrematchSelect_OnGameStateExit )

}

bool function SnapbackFighterPrematchSelect_IsEnabled()
{
	if ( !GetCurrentPlaylistVarBool( "ability_snapback_fighters_gear_is_enabled", false ) )
		return false

	return GetCurrentPlaylistVarBool( PVAR_SNAPBACK_FIGHTER_PREMATCH_SELECT_ENABLED, true )
}

float function SnapbackFighterPrematchSelect_GetDuration()
{
	return GetCurrentPlaylistVarFloat( PVAR_SNAPBACK_FIGHTER_PREMATCH_SELECT_DURATION, 10 )
}

float function SnapbackFighterPrematchSelect_GetAutoSelectDuration()
{
	return GetCurrentPlaylistVarFloat( PVAR_SNAPBACK_FIGHTER_PREMATCH_AUTOSELECT_DURATION, 3.0 )
}












































































































































































































































































































































































void function ServerToClient_SnapbackFighterPrematchSelect_Open( float selectEndTime )
{
	if ( selectEndTime < Time() )
		return

	file.selectEndTime = selectEndTime

	if ( !file.isActive )
		SnapbackFighterPrematchSelect_CreatePlayerBars()

	
	if ( !IsValid( file.backgroundCamera ) )
	{
		SnapbackFighterPrematchSelect_CreateBackground()

		entity localPlayer = GetLocalClientPlayer()
		if ( IsValid( file.backgroundCamera ) && IsValid( localPlayer ) )
		{
			SetMapSetting_FogEnabled( false )
			localPlayer.SetMenuCameraEntityWithAudio( file.backgroundCamera )
			file.backgroundCamera.SetTargetFOV( 35.5, true, EASING_CUBIC_INOUT, 0.0 )
		}
	}

	
	EmitSoundOnEntity( GetLocalClientPlayer(), "diag_ap_aiNotifyHype_charSelectComplete" )

	RunUIScript( "SnapbackFighterSelectMenu_Open", selectEndTime )
}

void function SnapbackFighterPrematchSelect_OnCharSelectClosed()
{
	if ( GetGameState() > eGameState.PickLoadout )
		return

	float endTime = GetGlobalNetTime( NETVAR_SNAPBACK_FIGHTER_SELECT_END_TIME )

	if ( endTime <= 0 )
		return

	if ( endTime < Time() )
		return

	file.selectEndTime = endTime
	SnapbackFighterPrematchSelect_CreatePlayerBars()
	RunUIScript( "SnapbackFighterSelectMenu_Open", endTime )

	
	
	
	thread SnapbackFighterPrematchSelect_DeferredBackgroundSetup_Thread()
}

void function SnapbackFighterPrematchSelect_OnGameStateExit()
{
	if ( file.isActive )
	{
		SnapbackFighterPrematchSelect_DestroyPlayerBars()
	}

	SnapbackFighterPrematchSelect_DestroyBackground()

	
	RunUIScript( "SnapbackFighterSelectMenu_Close" )
}

void function ServerToClient_SnapbackFighterPrematchSelect_TeammateHover( int playerSlotIndex, int fighterIndex )
{
	SnapbackFighterPrematchSelect_EnsureTeammatePortrait( playerSlotIndex )
	SnapbackFighterPrematchSelect_UpdateFighterIcon( playerSlotIndex, fighterIndex, true )
	RunUIScript( "SnapbackFighterSelectMenu_TeammateHover", playerSlotIndex, fighterIndex )
}

void function ServerToClient_SnapbackFighterPrematchSelect_TeammatePicked( int playerSlotIndex, int fighterIndex )
{
	SnapbackFighterPrematchSelect_EnsureTeammatePortrait( playerSlotIndex )
	SnapbackFighterPrematchSelect_UpdateFighterIcon( playerSlotIndex, fighterIndex, false )
	RunUIScript( "SnapbackFighterSelectMenu_TeammatePicked", playerSlotIndex, fighterIndex )
}

void function ServerToClient_SnapbackFighterPrematchSelect_Close()
{
	SnapbackFighterPrematchSelect_DestroyPlayerBars()
	SnapbackFighterPrematchSelect_DestroyBackground()
	RunUIScript( "SnapbackFighterSelectMenu_Close" )
}

void function UIToClient_SnapbackFighterPrematchSelect_LocalPicked( int fighterIndex )
{
	entity localPlayer = GetLocalClientPlayer()
	if ( !IsValid( localPlayer ) )
		return

	int playerSlot = localPlayer.GetTeamMemberIndex()
	SnapbackFighterPrematchSelect_UpdateFighterIcon( playerSlot, fighterIndex, false )
}

void function UIToClient_SnapbackFighterPrematchSelect_LocalHover( int fighterIndex )
{
	entity localPlayer = GetLocalClientPlayer()
	if ( !IsValid( localPlayer ) )
		return

	int playerSlot = localPlayer.GetTeamMemberIndex()
	SnapbackFighterPrematchSelect_UpdateFighterIcon( playerSlot, fighterIndex, true )
}





asset function SnapbackFighterPrematchSelect_GetLockedPortrait( entity player )
{
	EHI playerEHI = ToEHI( player )
	LoadoutEntry characterSlot = Loadout_Character()
	if ( !LoadoutSlot_IsReady( playerEHI, characterSlot ) )
		return $""

	ItemFlavor character = LoadoutSlot_GetItemFlavor( playerEHI, characterSlot )
	asset lockedPortrait = CharacterClass_GetGalleryPortrait( character )
	if ( lockedPortrait == $"" )
		lockedPortrait = CharacterClass_GetCharacterLockedPortrait( character )
	if ( lockedPortrait == $"" )
		lockedPortrait = CharacterClass_GetCharacterSelectPortrait( character )
	return lockedPortrait
}

void function SnapbackFighterPrematchSelect_CreateBackground()
{
	SnapbackFighterPrematchSelect_DestroyBackground()

	array<entity> cameraEnts = GetEntArrayByScriptName( CHARACTER_SELECT_CAMERA_ENT_NAME )
	if ( cameraEnts.len() == 0 )
		return

	entity targetCamera = cameraEnts[0]
	vector cameraOrigin = targetCamera.GetOrigin()
	vector cameraAngles = targetCamera.GetAngles() + CharacterSelect_GetExtraCameraAngles()

	file.backgroundCamera = CreateClientSidePointCamera( cameraOrigin, cameraAngles, 35.5 )

	array<entity> backgroundEnts = GetEntArrayByScriptName( CHARACTER_SELECT_BACKGROUND_ENT_NAME )
	if ( backgroundEnts.len() > 0 )
	{
		entity targetBackground = backgroundEnts[0]
		vector bgOrigin = targetBackground.GetOrigin() + CharacterSelect_GetBackgroundOffset()
		vector bgAngles = targetBackground.GetAngles() + CharacterSelect_GetExtraCameraAngles()

		file.backgroundModelGeo = CharacterSelect_CreateBackgroundModelGeo( bgOrigin, bgAngles )
		file.backgroundModelSmoke = CharacterSelect_CreateBackgroundModelSmoke( bgOrigin, bgAngles )
		file.backgroundModelGeo.SetSkin( 5 )
		file.backgroundModelSmoke.SetSkin( file.backgroundModelSmoke.GetSkinIndexByName("revenant_event_skin") )
	}
}

void function SnapbackFighterPrematchSelect_DeferredBackgroundSetup_Thread()
{
	AssertIsNewThread()
	entity localPlayer = GetLocalClientPlayer()
	EndSignal( localPlayer, "OnDestroy" )

	wait PREMATCH_DEFERRED_BG_WAIT

	if ( !file.isActive )
		return

	SnapbackFighterPrematchSelect_CreateBackground()

	if ( !IsValid( file.backgroundCamera ) )
		return

	if ( !IsValid( localPlayer ) )
		return

	SetMapSetting_FogEnabled( false )
	localPlayer.SetMenuCameraEntityWithAudio( file.backgroundCamera )
	file.backgroundCamera.SetTargetFOV( 35.5, true, EASING_CUBIC_INOUT, 0.0 )
}

void function SnapbackFighterPrematchSelect_DestroyBackground()
{
	if ( IsValid( file.backgroundCamera ) )
	{
		entity localPlayer = GetLocalClientPlayer()
		if ( IsValid( localPlayer ) )
			localPlayer.ClearMenuCameraEntity()
		file.backgroundCamera.Destroy()
		SetMapSetting_FogEnabled( true )
	}
	if ( IsValid( file.backgroundModelGeo ) )
	{
		file.backgroundModelGeo.Destroy()
	}
	if ( IsValid( file.backgroundModelSmoke ) )
	{
		file.backgroundModelSmoke.Destroy()
	}
}

void function SnapbackFighterPrematchSelect_CreatePlayerBars()
{
	SnapbackFighterPrematchSelect_DestroyPlayerBars()

	entity localPlayer = GetLocalClientPlayer()
	if ( !IsValid( localPlayer ) )
		return

	array<entity> teammates = GetPlayerArrayOfTeam( localPlayer.GetTeam() )
	teammates.sort( int function( entity a, entity b ) {
		return a.GetTeamMemberIndex() - b.GetTeamMemberIndex()
	} )

	UISize screenSize = GetScreenSize()
	float aspectRatio = float( screenSize.width ) / float( screenSize.height )
	int numPlayers = teammates.len()

	for ( int i = 0; i < numPlayers; i++ )
	{
		entity player = teammates[i]
		if ( !IsValid( player ) )
			continue

		var playerRui = CreateFullscreenRui( $"ui/character_select_player.rpak", 300 )
		RuiSetResolution( playerRui, 1080.0 * aspectRatio, 1080.0 )

		int teamColorIndex = player.GetTeamMemberIndex()

		RuiSetInt( playerRui, "playerIndex", i )
		RuiSetInt( playerRui, "playerTeamColorIndex", teamColorIndex )
		RuiSetBool( playerRui, "isLocalPlayer", player == localPlayer )
		RuiSetBool( playerRui, "lockedCharacter", true )
		RuiSetBool( playerRui, "isDisconnected", false )
		RuiSetBool( playerRui, "isJumpmaster", false )
		RuiSetString( playerRui, "playerName", player.GetPlayerName() )
		RuiSetFloat2( playerRui, "virtualRes", <1080.0 * aspectRatio, 1080.0, 0> )
		RuiTrackInt( playerRui, "micStatus", player, RUI_TRACK_MIC_STATUS )

		asset lockedPortrait = SnapbackFighterPrematchSelect_GetLockedPortrait( player )
		if ( lockedPortrait != $"" )
			RuiSetImage( playerRui, "lockedPortraitImage", lockedPortrait )

		RunUIScript( "SnapbackFighterSelectMenu_SetTeammatePortrait", teamColorIndex, lockedPortrait )

		file.playerBarRuis.append( playerRui )
		file.playerBarPlayers.append( player )

		var fighterRui = CreateFullscreenRui( $"ui/snapback_fighter_select_player.rpak", 300 )
		RuiSetResolution( fighterRui, 1080.0 * aspectRatio, 1080.0 )
		RuiSetInt( fighterRui, "playerIndex", i )
		RuiSetFloat2( fighterRui, "virtualRes", <1080.0 * aspectRatio, 1080.0, 0> )
		file.fighterIconRuis.append( fighterRui )
		file.playerSlotToRuiIndex[ teamColorIndex ] <- file.fighterIconRuis.len() - 1
	}

	file.cachedValidRefs = SnapBack_FightersGear_GetValidFighterGearRefs()

	int localSlot = localPlayer.GetTeamMemberIndex()
	RunUIScript( "SnapbackFighterSelectMenu_SetLocalPlayerSlot", localSlot )
	RunUIScript( "SnapbackFighterSelectMenu_SetSquadMuteState", IsSquadMuted() ? 1 : 0 )

	float selectDuration = SnapbackFighterPrematchSelect_GetDuration()
	float startTime = file.selectEndTime - selectDuration
	var timerBarRui = CreateFullscreenRui( $"ui/character_select_footer_bar.rpak", 300 )
	RuiSetResolution( timerBarRui, 1080.0 * aspectRatio, 1080.0 )
	RuiSetFloat2( timerBarRui, "virtualRes", <1080.0 * aspectRatio, 1080.0, 0> )
	RuiSetGameTime( timerBarRui, "selectingStartTime", startTime )
	RuiSetGameTime( timerBarRui, "selectingEndTime", file.selectEndTime )
	file.timerBarRui = timerBarRui

	file.isActive = true
	AddCallback_OnPlayerDisconnected( SnapbackFighterPrematchSelect_OnTeammateDisconnected )
}

void function SnapbackFighterPrematchSelect_DestroyPlayerBars()
{
	if ( file.isActive )
	{
		RemoveCallback_OnPlayerDisconnected( SnapbackFighterPrematchSelect_OnTeammateDisconnected )
		file.isActive = false
	}

	foreach ( var rui in file.playerBarRuis )
		RuiDestroy( rui )
	file.playerBarRuis.clear()

	foreach ( var rui in file.fighterIconRuis )
		RuiDestroy( rui )
	file.fighterIconRuis.clear()

	file.playerBarPlayers.clear()
	file.playerSlotToRuiIndex.clear()
	file.cachedValidRefs.clear()

	if ( file.timerBarRui != null )
	{
		RuiDestroy( file.timerBarRui )
		file.timerBarRui = null
	}
}

void function SnapbackFighterPrematchSelect_OnTeammateDisconnected( entity player )
{
	if ( !file.isActive )
		return

	for ( int i = 0; i < file.playerBarPlayers.len(); i++ )
	{
		if ( file.playerBarPlayers[i] != player )
			continue

		if ( i < file.playerBarRuis.len() )
		{
			var playerRui = file.playerBarRuis[i]
			RuiSetBool( playerRui, "isDisconnected", true )
		}
		break
	}
}

void function SnapbackFighterPrematchSelect_EnsureTeammatePortrait( int playerSlotIndex )
{
	entity localPlayer = GetLocalClientPlayer()
	if ( !IsValid( localPlayer ) )
		return

	for ( int i = 0; i < file.playerBarPlayers.len(); i++ )
	{
		if ( IsValid( file.playerBarPlayers[i] ) && file.playerBarPlayers[i].GetTeamMemberIndex() == playerSlotIndex )
			return
	}

	array<entity> teammates = GetPlayerArrayOfTeam( localPlayer.GetTeam() )
	foreach ( entity teammate in teammates )
	{
		if ( !IsValid( teammate ) )
			continue
		if ( teammate.GetTeamMemberIndex() != playerSlotIndex )
			continue

		asset portrait = SnapbackFighterPrematchSelect_GetLockedPortrait( teammate )
		if ( portrait != $"" )
		{
			RunUIScript( "SnapbackFighterSelectMenu_SetTeammatePortrait", playerSlotIndex, portrait )
		}
		break
	}
}

void function SnapbackFighterPrematchSelect_UpdateFighterIcon( int playerSlotIndex, int fighterIndex, bool isHovering )
{
	if ( !( playerSlotIndex in file.playerSlotToRuiIndex ) )
		return

	int ruiIndex = file.playerSlotToRuiIndex[playerSlotIndex]
	if ( ruiIndex >= file.fighterIconRuis.len() )
		return

	var fighterRui = file.fighterIconRuis[ruiIndex]

	if ( fighterIndex < 0 )
	{
		RuiSetBool( fighterRui, "isHoveringFighter", false )
		RuiSetBool( fighterRui, "isSelected", false )
		return
	}

	if ( fighterIndex < file.cachedValidRefs.len() )
	{
		string ref = file.cachedValidRefs[fighterIndex]

		vector frameColor = SrgbToLinear( FightersGear_GetFighterColor( ref ) )
		vector iconColor = SrgbToLinear( FightersGear_GetFighterIconColor( ref ) )
		vector bgColor = SrgbToLinear( FightersGear_GetFighterBaseColor( ref ) )

		RuiSetFloat3( fighterRui, "fighterColor", frameColor )
		RuiSetFloat3( fighterRui, "fighterIconColor", iconColor )
		RuiSetFloat3( fighterRui, "frameBgColor", bgColor )
		RuiSetImage( fighterRui, "fighterImage", FightersGear_GetFighterPortraitImage( ref ) )
		RuiSetString( fighterRui, "fighterName", FightersGear_GetFighterName( ref ) )
		RuiSetBool( fighterRui, "isHoveringFighter", isHovering )
		RuiSetBool( fighterRui, "isSelected", !isHovering )
	}
}


bool function SnapbackFighterPrematchSelect_IsScreenActive()
{
	return file.isActive
}







void function ClientToServer_SnapbackFighterPrematchSelect_OnPicked( entity player, int fighterIndex )
{






























}

void function ClientToServer_SnapbackFighterPrematchSelect_OnHover( entity player, int fighterIndex )
{


































}
