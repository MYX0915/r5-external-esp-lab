global function UpgradeSelectionMenu_Init


global function UpgradeSelectionMenu_IsActive







global function UpgradeSelectionMenu_Open
global function UpgradeSelectionMenu_HandleKeyInput
global function UpgradeSelectionMenu_HandleViewInput
global function UpgradeSelectionMenu_MockSelection
global function UpgradeSelectionMenu_UpdateChoices
global function UpgradeSelectionMenu_TryClose
global function UpgradeSelectionMenu_ListenForDamageThread


global function WildcardEndorsementPicker_Open






global function FightersGearPicker_Open
global function FightersGearPicker_ApplyNagSkin
global function FightersGearPicker_ResetSelection



void function UpgradeSelectionMenu_Init()
{

		RegisterSignal( "UpgradeSelectionMenuClose" )
		AddOnSpectatorTargetChangedCallback( UpgradeSelectionMenu_OnSpectatorChanged )
		AddLocalPlayerTookDamageCallback( TryCloseUpgradeSelectionMenuFromDamage )

}














bool function UpgradeSelectionMenu_IsActive()
{

	return file.upgradesSelectionMenu != null




}



struct {
	var upgradesSelectionMenu


	bool isEndorsementMenu = false





	bool isFightersGearMenu = false
	bool fightersGearSelectionMade = false
	int fightersGearOptionCount = 4

}file



struct FightersGearOptionData
{
	string ref
	string title
	string desc
	asset icon
}

int s_currentChoice = -1
int s_latestValidChoice = -1
float s_latestValidChoiceTime = -1000.0
float s_latestViewInputResetTime = -1000.0

const string WHEEL_SOUND_ON_FOCUS = "menu_focus"
const string WHEEL_SOUND_ON_CLOSE = "menu_back"
const float MOCK_UPGRADE_SELECTION_WAIT_TIME = .5

const int CHOICE_PIN_LEFT = 1
const int CHOICE_PIN_CENTER = 2
const int CHOICE_PIN_RIGHT = 3

void function ResetViewInput()
{
	s_currentChoice = -1
	s_latestValidChoice = -1
	s_latestValidChoiceTime = -1000.0
	s_latestViewInputResetTime = Time()

	ResetMouseInput()
}

vector s_mousePad
void function ResetMouseInput()
{
	s_mousePad = <0, 0, 0>
}
vector function ProcessMouseInput( float deltaX, float deltaY )
{
	float MAX_BOUNDS = 200.0

	s_mousePad = <s_mousePad.x + deltaX, s_mousePad.y + deltaY, 0.0>

	
	{
		float lenRaw = Length( s_mousePad )
		if ( lenRaw > MAX_BOUNDS )
			s_mousePad = (s_mousePad / lenRaw * MAX_BOUNDS)
	}

	float lenNow = Length( s_mousePad )
	if ( lenNow < 25.0 )
	{
		
		return <0, 0, 0>
	}

	vector result = (s_mousePad / Length( s_mousePad ))
	
	return result
}

void function UpgradeSelectionMenu_UpdateChoices(entity player)
{
	if (!file.upgradesSelectionMenu || !IsValid( player ) || player != GetLocalViewPlayer())
		return

	array<int> upgradeChoices = UpgradeCore_GetCurrentLevelChoices( player )
	array<string> numberStrArr = ["first", "second"]
	for( int i=0; i < upgradeChoices.len() && i < numberStrArr.len();i++ )
	{
		UpgradeChoice choice =  UpgradeCore_GetUpgradeChoiceStructByIndex( player, upgradeChoices[i] )
		string numberStr = numberStrArr[i]
		RuiSetString( file.upgradesSelectionMenu, numberStr + "ChoiceTitle", choice.title )
		RuiSetString( file.upgradesSelectionMenu, numberStr + "ChoiceDesc", choice.shortDesc )
		RuiSetImage( file.upgradesSelectionMenu, numberStr + "ChoiceImage", choice.icon )
	}

	if( upgradeChoices.len() > 0 )
	{
		int tier = upgradeChoices[0] / 2 + 2
		RuiSetInt( file.upgradesSelectionMenu, "upgradeTier", tier )
	}

	UpgradeCore_UpdateMeterRuiVisibility( player )
}

void function UpgradeSelectionMenu_Open()
{
	if ( UpgradeCore_AreUpgradesLocked() )
		return

	if ( UpgradeSelectionMenu_IsActive() )
		return

	if ( !LegendUpgrades_ShowHudUpgradeSelection() )
		return

	entity player = GetLocalViewPlayer()
	if( IsValid( player ) && ( player.ContextAction_IsMeleeExecution() || player.ContextAction_IsMeleeExecutionTarget() || player.Player_IsSkydiving() || !UpgradeCore_AppliesTo( player ) ) )
		return

	Announcements_SetVisible(false)

	RunUIScript( "ClientToUi_SetUpgradeSelectionOpen", true )

	file.upgradesSelectionMenu = CreateCockpitPostFXRui( $"ui/upgrade_core_selection_menu.rpak", RUI_SORT_SCREENFADE + 2 )





	file.isFightersGearMenu = false


	ResetViewInput()

	HudInputContext inputContext
	inputContext.keyInputCallback = UpgradeSelectionMenu_HandleKeyInput
	inputContext.viewInputCallback = UpgradeSelectionMenu_HandleViewInput
	inputContext.hudInputFlags = (HIF_BLOCK_WAYPOINT_FOCUS)
	HudInput_PushContext( inputContext )

	thread UpgradeSelectionMenu_ListenForDamageThread( player )
	UpgradeSelectionMenu_UpdateChoices( player )
}

void function UpgradeSelectionMenu_ListenForDamageThread( entity player )
{
	player.EndSignal( "OnDestroy" )
	player.EndSignal( "OnDeath" )
	player.EndSignal( "UpgradeSelectionMenuClose" )
	player.EndSignal( "FreefallStarted" )

	entity drone = CryptoDrone_GetPlayerDrone( player )
	if ( IsValid( drone ) )
		drone.EndSignal( "CameraViewStart" )

	OnThreadEnd(
		function() : ()
		{
			thread UpgradeSelectionMenu_Shutdown()
		}
	)

	WaitForever()
}

float s_pageSwitchTime = 0.0
const float BUTTON_PAIR_ACTIVITION_TIME = 0.25
bool function UpgradeSelectionMenu_HandleKeyInput( int key )
{
	if ( GetLocalClientPlayer() != GetLocalViewPlayer() )
		return false

	bool shouldExecute    = false
	bool shouldCancelMenu = false
	bool shouldConsumeInput = false
	int choice            = -1

	{
		switch ( key )
		{
			case KEY_1:
				choice = 0
				break

			case KEY_2:
				choice = 1
				break

			case KEY_3:
				choice = 2
				break

			case KEY_4:
				choice = 3
				break

			case KEY_5:
				choice = 4
				break

			case KEY_6:
				choice = 5
				break

			case KEY_7:
				choice = 6
				break

			case KEY_8:
				choice = 7
				break

			case BUTTON_A:
			case MOUSE_LEFT:
				shouldExecute = true
				shouldConsumeInput = true
				break
			case BUTTON_B:
			case KEY_ESCAPE:
			case MOUSE_RIGHT:
				shouldCancelMenu = true
				shouldConsumeInput = true
				break
		}
	}

	if ( ButtonIsBoundToPing( key ) )
	{
		shouldCancelMenu = true
		shouldConsumeInput = true
	}
	else if( ButtonIsBoundToAction( key, "+melee" ) )
	{
		shouldCancelMenu = true
	}
	else if( ButtonIsBoundToAction( key, "+weaponcycle" ) )
	{
		shouldCancelMenu = true
	}
	else if( ButtonIsBoundToAction( key, "+offhand1" ) )
	{
		shouldCancelMenu = true
	}
	else if( ButtonIsBoundToAction( key, "+offhand4" ) )
	{
		shouldCancelMenu = true
	}
	else if( ButtonIsBoundToAction( key, "+use" ) )
	{
		shouldCancelMenu = true
	}

	if ( shouldExecute )
	{
		if ( s_currentChoice >= 0 )
		{

			if ( file.isEndorsementMenu )
			{
				UpgradeSelectionMenu_ApplyEndorsement( s_currentChoice )
			}
			else


			if ( file.isFightersGearMenu )
			{
				FightersGearPicker_SelectFighter( s_currentChoice )
			}
			else











			{
				UpgradeSelectionMenu_ApplyUpgrade( s_currentChoice )
			}
		}

		shouldCancelMenu = true
	}

	if ( shouldCancelMenu )
	{
		UpgradeSelectionMenu_Shutdown()
		entity player = GetLocalViewPlayer()
		if ( IsValid( player ) )
			EmitSoundOnEntity( player, WHEEL_SOUND_ON_CLOSE )

	}

	return shouldConsumeInput
}

void function UpgradeSelectionMenu_MockSelection( int upgradeIndex )
{
	entity player = GetLocalViewPlayer()
	if( !IsValid( player ) )
		return

	UpgradeSelectionMenu_Open()
	if( file.upgradesSelectionMenu == null )
		return

	player.EndSignal( "UpgradeSelectionMenuClose" )
	int choice = upgradeIndex % 2
	wait( MOCK_UPGRADE_SELECTION_WAIT_TIME )
	SetCurrentChoice( choice )
	EmitSoundOnEntity( player, WHEEL_SOUND_ON_FOCUS )
	wait( MOCK_UPGRADE_SELECTION_WAIT_TIME )
	EmitSoundOnEntity( player, UPGRADE_SELECTED_SOUND )
	thread 	UpgradeSelectionMenu_Shutdown()
}

void function UpgradeSelectionMenu_OnSpectatorChanged( entity spectatingPlayer, entity oldSpectatorTarget, entity newSpectatorTarget )
{
	if( UpgradeSelectionMenu_IsActive() )
	{
		thread UpgradeSelectionMenu_Shutdown()
	}
}

void function UpgradeSelectionMenu_ApplyUpgrade( int choice )
{
	entity player = GetLocalViewPlayer()
	array<int> upgradeChoices = UpgradeCore_GetCurrentLevelChoices( player )
	if( choice < upgradeChoices.len() )
		UpgradeCore_SelectOption( upgradeChoices[choice], true )
}

void function TryCloseUpgradeSelectionMenuFromDamage( float damage, vector damageOrigin, int damageType, int damageSourceId, entity attacker )
{
	if ( damageSourceId != eDamageSourceId.deathField )
	{
		UpgradeSelectionMenu_TryClose()
	}
}

void function UpgradeSelectionMenu_TryClose()
{
	if( UpgradeSelectionMenu_IsActive() )
		UpgradeSelectionMenu_Shutdown()
}

void function UpgradeSelectionMenu_Shutdown()
{
	Announcements_SetVisible(true)
	entity player = GetLocalViewPlayer()
	if( player )
	{
		player.Signal( "UpgradeSelectionMenuClose" )
	}
	RunUIScript( "ClientToUi_SetUpgradeSelectionOpen", false )
	if( file.upgradesSelectionMenu != null )
	{
		RuiDestroyIfAlive( file.upgradesSelectionMenu )
		file.upgradesSelectionMenu = null

		file.isFightersGearMenu = false

		UpgradeCore_UpdateMeterRuiVisibility( player )
		HudInput_PopContext()
	}
}

bool function UpgradeSelectionMenu_HandleViewInput( float x, float y )
{
	if ( GetLocalClientPlayer() != GetLocalViewPlayer() )
		return false

	
	{
		float lockoutTime            = IsControllerModeActive() ? 0.0 : 0.01
		float deltaSinceInputStarted = (Time() - s_latestViewInputResetTime)
		if ( deltaSinceInputStarted < lockoutTime )
			return false
	}

	int optionCount = 2

	if ( file.isFightersGearMenu )
		optionCount = file.fightersGearOptionCount

	int choice      = -1

	
	float lenCutoff = IsControllerModeActive() ? ((s_currentChoice < 0) ? 0.8 : 0.4) : ((s_currentChoice < 0) ? 0.8 : 0.4)

	RuiSetFloat2( file.upgradesSelectionMenu, "inputVec", <0, 0, 0> )
	vector inputVec = IsControllerModeActive() ? <x, y, 0.0> : ProcessMouseInput( x, y )
	float inputLen  = Length( inputVec )
	if ( optionCount <= 0 )
	{
		choice = -1
	}
	else if ( inputLen > lenCutoff )
	{

		if ( file.isFightersGearMenu && optionCount >= 3 )
		{
			
			
			float circle = 2.0 * PI
			float angle  = atan2( inputVec.x, inputVec.y )
			if ( angle < 0.0 )
				angle += circle

			float slotWidth = (circle / float( optionCount ))
			angle += slotWidth * 0.5

			choice = (int( (angle / circle) * optionCount ) % optionCount)

			RuiSetFloat2( file.upgradesSelectionMenu, "inputVec", Normalize( inputVec ) )
		}
		else

		{
			float circle = 2.0 * PI
			float angle  = atan2( inputVec.x, inputVec.y )        
			if ( angle < 0.0 )
				angle += circle

			float slotWidth = (circle / float( optionCount ))
			angle += slotWidth * 0.5

			choice = (int( ( ( angle + PI / 2 ) / circle) * optionCount ) % optionCount)

			

			vector ruiInputVec = IsControllerModeActive() ? Normalize( inputVec ) : inputVec
			RuiSetFloat2( file.upgradesSelectionMenu, "inputVec", Normalize( inputVec ) )
		}
	}
	else
	{
		if ( IsControllerModeActive() )
			choice = s_currentChoice 
		else
			choice = s_currentChoice
	}

	if ( (choice >= 0) && (choice != s_currentChoice) )
	{
		entity player = GetLocalViewPlayer()
		EmitSoundOnEntity( player, WHEEL_SOUND_ON_FOCUS )
	}

	SetCurrentChoice( choice )
	return true
}

void function SetCurrentChoice( int choice )
{
	s_currentChoice = choice
	RuiSetInt( file.upgradesSelectionMenu, "highlightedChoice", choice )
}


void function WildcardEndorsementPicker_Open()
{




	if ( !Endorsements_Delivery_RoundBased_EnabledForMode() )

	{
		return
	}

	if ( UpgradeSelectionMenu_IsActive() )
		return

	entity player = GetLocalViewPlayer()
	if( IsValid( player ) && ( player.ContextAction_IsMeleeExecution() || player.ContextAction_IsMeleeExecutionTarget() || player.Player_IsSkydiving() ) )
		return

	if ( Endorsements_Delivery_GetPlayerTicketCount( player ) == 0 )
		return

	Announcements_SetVisible(false)

	RunUIScript( "ClientToUi_SetUpgradeSelectionOpen", true )

	file.upgradesSelectionMenu = CreateCockpitPostFXRui( $"ui/upgrade_core_selection_menu.rpak", RUI_SORT_SCREENFADE + 2 )
	WildcardEndorsementPicker_ApplyRuiSkin( file.upgradesSelectionMenu )
	file.isEndorsementMenu = true

	ResetViewInput()

	HudInputContext inputContext
	inputContext.keyInputCallback = UpgradeSelectionMenu_HandleKeyInput
	inputContext.viewInputCallback = UpgradeSelectionMenu_HandleViewInput
	inputContext.hudInputFlags = (HIF_BLOCK_WAYPOINT_FOCUS)
	HudInput_PushContext( inputContext )

	thread UpgradeSelectionMenu_ListenForDamageThread( player )
	thread WildcardEndorsementPicker_ListenForInvalidState( player )
	WildcardEndorsementPicker_UpdateChoices( player )
}

void function WildcardEndorsementPicker_ListenForInvalidState( entity player )
{
	AssertIsNewThread()
	EndSignal( player, "OnDeath", "OnDestroy" )
	EndSignal( player, "UpgradeSelectionMenuClose" )
	EndSignal( player, "FreefallStarted" )

	while ( true )
	{
		if ( Endorsements_Delivery_GetPlayerTicketCount( player ) == 0 )
		{
			UpgradeSelectionMenu_Shutdown()
			break
		}

		if ( !SURVIVAL_PlayerCanSwitchGadget( player ) || clGlobal.isAnnouncementActive || CenterAnnouncements_IsActivelyDisplaying() )
		{
			UpgradeSelectionMenu_Shutdown()
			break
		}

		WaitFrame()
	}
}

void function WildcardEndorsementPicker_UpdateChoices( entity player )
{
	if (!file.upgradesSelectionMenu || !IsValid( player ) || player != GetLocalViewPlayer())
		return

	EndorsementChoiceData data = Endorsements_Crafting_GetChoiceData( player )

	array<string> numberStrArr = ["first", "second"]
	for( int i=0; i < data.endorsementOptions.len() && i < numberStrArr.len();i++ )
	{
		EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( data.endorsementOptions[i].endorsementRef )

		string numberStr = numberStrArr[i]
		RuiSetString( file.upgradesSelectionMenu, numberStr + "ChoiceTitle", Localize(endorsementDefinition.displayName) )
		RuiSetString( file.upgradesSelectionMenu, numberStr + "ChoiceDesc", Localize(endorsementDefinition.displayDescription) )
		RuiSetImage( file.upgradesSelectionMenu, numberStr + "ChoiceImage", endorsementDefinition.endorsementIcon )
	}
}

void function WildcardEndorsementPicker_ApplyRuiSkin( var rui )
{
	if ( !IsValid( rui ) || !RuiIsAlive( rui ) )
		return

	RuiSetImage( rui, "centerIcon", $"rui/events/unhinged/brand_icon_wildcard" )
	RuiSetFloat2( rui, "centerIconSize", <100.0, 100.0, 0.0> )
	RuiSetFloat( rui, "centerIconPos", 0.2 )
	RuiSetColorAlpha( rui, "centerIconColorOverride" , SrgbToLinear( COLOR_WHITE_UI )  , 1.0 )

	RuiSetString( rui, "centerTextOverride", " " )

	RuiSetColorAlpha( rui, "colorOverride", SrgbToLinear( UNHINGED_COLOR_UI ) , 1.0 )
}

void function UpgradeSelectionMenu_ApplyEndorsement( int choice )
{
	entity player = GetLocalViewPlayer()
	EndorsementChoiceData data = Endorsements_Crafting_GetChoiceData( player )

	if( choice < data.endorsementOptions.len() )
	{
		EndorsementOptionData selectedEndorsementOption = data.endorsementOptions[choice]
		EndorsementDefinition selectedEndorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( data.endorsementOptions[choice].endorsementRef )





		Remote_ServerCallFunction( string( ClientToServer_Endorsements_RoundBased_SelectionEndorsement ), selectedEndorsementDefinition.endorsementID, selectedEndorsementOption.endorsementSponsorEnum )

	}
}























































































































































void function FightersGearPicker_Open()
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() )
		return

	if ( !FightersGear_SelectionMenu_IsEnabled() && !GetCurrentPlaylistVarBool( "snapback_fighter_prematch_select_enabled", false ) )
		return

	if ( UpgradeSelectionMenu_IsActive() )
		return

	if ( file.fightersGearSelectionMade )
		return

	entity player = GetLocalViewPlayer()
	if ( IsValid( player ) && (player.ContextAction_IsMeleeExecution() || player.ContextAction_IsMeleeExecutionTarget() || player.Player_IsSkydiving()) )
		return

	if ( SnapBack_IsPlayerInFightersGear( player ) )
		return

	Announcements_SetVisible( false )

	RunUIScript( "ClientToUi_SetUpgradeSelectionOpen", true )

	file.upgradesSelectionMenu = CreateCockpitPostFXRui( $"ui/upgrade_core_selection_menu.rpak", RUI_SORT_SCREENFADE + 2 )
	file.isFightersGearMenu = true

	array<string> validRefs = SnapBack_FightersGear_GetValidFighterGearRefs()
	file.fightersGearOptionCount = validRefs.len()

	RuiSetInt( file.upgradesSelectionMenu, "optionCount", file.fightersGearOptionCount )
	FightersGearPicker_ApplyRuiSkin( file.upgradesSelectionMenu )

	ResetViewInput()

	HudInputContext inputContext
	inputContext.keyInputCallback = UpgradeSelectionMenu_HandleKeyInput
	inputContext.viewInputCallback = UpgradeSelectionMenu_HandleViewInput
	inputContext.hudInputFlags = (HIF_BLOCK_WAYPOINT_FOCUS)
	HudInput_PushContext( inputContext )

	thread UpgradeSelectionMenu_ListenForDamageThread( player )
	FightersGearPicker_UpdateChoices( player )
}

void function FightersGearPicker_UpdateChoices( entity player )
{
	if ( !file.upgradesSelectionMenu || !IsValid( player ) || player != GetLocalViewPlayer() )
		return

	array<FightersGearOptionData> options = FightersGearPicker_GetOptionData()

	array<string> numberStrArr = ["first", "second", "third", "fourth"]
	for ( int i = 0; i < options.len() && i < numberStrArr.len(); i++ )
	{
		string numberStr = numberStrArr[i]
		RuiSetString( file.upgradesSelectionMenu, numberStr + "ChoiceTitle", Localize( options[i].title ) )
		RuiSetString( file.upgradesSelectionMenu, numberStr + "ChoiceDesc", Localize( options[i].desc ) )
		RuiSetImage( file.upgradesSelectionMenu, numberStr + "ChoiceImage", options[i].icon )

		vector fighterColor = FightersGear_GetFighterColor( options[i].ref )
		vector fighterIconColor = FightersGear_GetFighterIconColor( options[i].ref )
		vector fighterBaseColor = FightersGear_GetFighterBaseColor( options[i].ref )
		RuiSetColorAlpha( file.upgradesSelectionMenu, numberStr + "ChoiceColor", SrgbToLinear( fighterColor ), 1.0 )
		RuiSetColorAlpha( file.upgradesSelectionMenu, numberStr + "ChoiceIconColor", SrgbToLinear( fighterIconColor ), 1.0 )
		RuiSetColorAlpha( file.upgradesSelectionMenu, numberStr + "ChoiceBaseColor", SrgbToLinear( fighterBaseColor ), 1.0 )
	}
}

array<FightersGearOptionData> function FightersGearPicker_GetOptionData()
{
	array<FightersGearOptionData> options
	array<string> validRefs = SnapBack_FightersGear_GetValidFighterGearRefs()

	foreach ( string ref in validRefs )
	{
		FightersGearOptionData option
		option.ref = ref
		option.title = FightersGear_GetFighterName( ref )
		option.desc = FightersGear_GetFighterAbilityDesc( ref )
		option.icon = FightersGear_GetFighterGearIconForRef( ref )
		options.append( option )
	}

	return options
}

void function FightersGearPicker_SelectFighter( int choice )
{
	array<string> validRefs = SnapBack_FightersGear_GetValidFighterGearRefs()

	if ( choice < 0 || choice >= validRefs.len() )
		return

	file.fightersGearSelectionMade = true
	FightersGear_OnPlayerSelectedFighter_ClearNag()
	Remote_ServerCallFunction( string( ClientToServer_FightersGear_SelectFighter ), choice )
	FightersGear_OnPlayerSelectedFighter_ShowAnnouncement( validRefs[choice] )
	thread SnapBack_FighterGauge_Rui_Thread( GetLocalViewPlayer() )
}

void function FightersGearPicker_ResetSelection()
{
	file.fightersGearSelectionMade = false
}

void function FightersGearPicker_ApplyRuiSkin( var rui )
{
	if ( !IsValid( rui ) || !RuiIsAlive( rui ) )
		return

	RuiSetImage( rui, "backgroundBlur", $"rui/hud/wildcard_huds/snapback/diamond_snapback_backer" )
	RuiSetImage( rui, "backgroundOutline", $"rui/hud/wildcard_huds/snapback/diamond_snapback_frame" )
	RuiSetFloat2( rui, "centerBoxSize", <182.0, 142.0, 0.0> )
	RuiSetFloat( rui, "centerBoxYPos", 3.0 )

	RuiSetImage( rui, "centerIcon", $"rui/hud/wildcard_huds/snapback/icon_snapback_logo" )
	RuiSetFloat2( rui, "centerIconSize", <90.0, 90.0, 0.0> )
	RuiSetFloat( rui, "centerIconPos", 0.05 )
	RuiSetColorAlpha( rui, "centerIconColorOverride", SrgbToLinear( <255, 255, 255> / 255.0 ), 1.0 )

	RuiSetFloat2( rui, "multiChoiceUpgradeChoicePos", <0.0, 0.30, 0.0> )
	RuiSetFloat( rui, "multiChoiceCenterTextYPos", -0.4 )
	RuiSetFloat( rui, "multiChoiceButtonTextYPos", -0.45 )
	RuiSetString( rui, "centerTextOverride", "#FIGHTERS_GEAR_SELECTION_TITLE" )

	RuiSetFloat( rui, "upgradeChoiceXPos", 0.077 )
	RuiSetFloat( rui, "iconAndTextXPos", 30.0 )

	RuiSetColorAlpha( rui, "hoveredColor", SrgbToLinear( <255, 221, 0> / 255.0 ), 1.0 )

	RuiSetImage( rui, "selectionGradientImage", $"" )
	RuiSetImage( rui, "selectionGradientImageInverted", $"" )

	RuiSetFloat( rui, "choiceWidthOverride", 450 )
	RuiSetFloat( rui, "choiceHeightOverride", 103 )

	RuiSetBool( rui, "usePerChoiceFrames", true )
	RuiSetImage( rui, "blurImageTop", $"rui/hud/wildcard_huds/snapback/frame_snapback_top_base" )
	RuiSetImage( rui, "outlineImageTop", $"rui/hud/wildcard_huds/snapback/frame_snapback_top_hover" )
	RuiSetImage( rui, "blurImageTopInverted", $"rui/hud/wildcard_huds/snapback/frame_snapback_top_base" )
	RuiSetImage( rui, "outlineImageTopInverted", $"rui/hud/wildcard_huds/snapback/frame_snapback_top_hover" )

	RuiSetImage( rui, "blurImageBottom", $"rui/hud/wildcard_huds/snapback/frame_snapback_bottom_base" )
	RuiSetImage( rui, "outlineImageBottom", $"rui/hud/wildcard_huds/snapback/frame_snapback_bottom_hover" )
	RuiSetImage( rui, "blurImageBottomInverted", $"rui/hud/wildcard_huds/snapback/frame_snapback_bottom_base" )
	RuiSetImage( rui, "outlineImageBottomInverted", $"rui/hud/wildcard_huds/snapback/frame_snapback_bottom_hover" )

	RuiSetFloat( rui, "choiceTopOffsetX", 15.0 )
	RuiSetFloat( rui, "choiceTopOffsetY", 20.0 )
	RuiSetFloat( rui, "choiceBottomOffsetX", -42.0 )
	RuiSetFloat( rui, "choiceBottomOffsetY", -20.0 )

	RuiSetFloat2( rui, "choiceIconSizeOverride", <140.0, 140.0, 0.0> )
	RuiSetFloat( rui, "choiceIconTopOffsetX", -30.0 )
	RuiSetFloat( rui, "choiceIconBottomOffsetX", -45.0 )

	RuiSetInt( rui, "choiceTitlePinPosition", CHOICE_PIN_RIGHT ) 
	RuiSetInt( rui, "choiceDescPinPosition", CHOICE_PIN_RIGHT )  

	RuiSetFloat( rui, "choiceTextFitToWidth", 450.0 )
	RuiSetFloat( rui, "choiceTextBoxWidth", 280.0 )
	RuiSetFloat( rui, "choiceTextInset", 100.0 )

	RuiSetBool( rui, "hideSideBlur", true )
}

void function FightersGearPicker_ApplyNagSkin( var rui )
{
	if ( !IsValid( rui ) || !RuiIsAlive( rui ) )
		return

	RuiSetFloat( rui, "animStartTime", Time() )
	RuiSetColorAlpha( rui, "frameColor", SrgbToLinear( SNAPBACK_COLOR_PURPLE_UI  ), 1.0 )
	RuiSetColorAlpha( rui, "pulseColor", SrgbToLinear( SNAPBACK_COLOR_PURPLE_UI  ), 1.0 )

	RuiSetString( rui, "pcNagText", "#FIGHTERS_GEAR_OPEN_MENU_NAG_PC" )
	RuiSetString( rui, "controllerNagText", "#FIGHTERS_GEAR_OPEN_MENU_NAG_CONTROLLER" )
}



