untyped

global function ClMainHud_Init

global function InitChatHUD
global function UpdateChatHUDVisibility
global function UpdateChatHUDPosition
global function SetChatHUDPosition

global function MainHud_TurnOff_RUI

global function MainHud_AddClient
global function SetCrosshairPriorityState
global function ClearCrosshairPriority
global function UpdateMainHudVisibility
global function UpdateMainHudFromCEFlags
global function UpdateCoreFX
global function InitCrosshair
global function GetHudStatus
global function DEV_DebugHudStatusThread
global function ClMainHud_PermanentRUIHidden








global function ServerCallback_SetTacticalHudVis
global function ServerCallback_SetUltimateHudVis
global function ServerCallback_SetDpadMenuVis

#if DEV
global function Dev_SetDefaultHUD
global function DEV_GetPermanentHudVisibility
global function DEV_ShowPermanentHud
global function DEV_HidePermanentHud
#endif

global function IsWatchingReplay
global function SetHudOverrides

global const MAX_ACTIVE_TRAPS_DISPLAYED = 5
global const VGUI_CLOSED = 0
global const VGUI_CLOSING = 1
global const VGUI_OPEN = 2
global const VGUI_OPENING = 3

global const TEAM_ICON_IMC = $"ui/scoreboard_imc_logo"
global const TEAM_ICON_MILITIA = $"ui/scoreboard_mcorp_logo"

const float OFFHAND_ALERT_ICON_ANIMRATE = 0.35
const float OFFHAND_ALERT_ICON_SCALE = 4.5

const bool ALWAYS_SHOW_BOOST_MOBILITY_BAR = true

global const int DEFAULT_TEXTCHAT_VERTICAL_OFFSET = -512

#if SUPPORTS_COMPACT_UI
global function SetChatHUDPositionCompactUi
global const int DEFAULT_TEXTCHAT_Y_OFFSET_COMPACT_UI = -452
#endif


global function EmpScreenFXRefreshAndMangage_Thread


global const asset ORIGINAL_EMP_SCREEN_FX_MATERIAL = $"vgui/HUD/pilot_flashbang_overlay"
global const string STOP_EMP_SCREEN_FX_THREAD_SIGNAL = "ForceStopEmpScreenFXThread"

enum eHudOnlyShowOption
{
	HUD_ONLY_SHOW_DISABLED,
	HUD_ONLY_SHOW_MINIMAP,
	HUD_ONLY_SHOW_KILLFEED
}

global struct HudVisibilityStatus
{
	bool mainHud
	bool permanentHud
	bool targetInfoHud
}

struct
{
	table      crosshairPriorityLevel
	array<int> crosshairPriorityOrder

	int iconIdx = 0

#if RODEO
		var  rodeoRUI 
#endif

	bool trackingDoF = false
	int onlyShowOption = eHudOnlyShowOption.HUD_ONLY_SHOW_DISABLED
	bool minimapHiddenByOnlyShowOption = false

	bool hasInitChatHud = false
	int chatVerticalOffset = DEFAULT_TEXTCHAT_VERTICAL_OFFSET

#if SUPPORTS_COMPACT_UI
	int chatVerticalOffsetCompactUi = DEFAULT_TEXTCHAT_Y_OFFSET_COMPACT_UI
#endif

#if DEV
		bool devHidePermanentHud = false
#endif
} file

global struct HudOverrideSettings
{
	
	bool isVisible = true

	
	bool ornull pilotVisible = null
	bool ornull weaponVisible = null
	bool ornull dpadMenuVisible = null
	bool ornull customGadgetVisible = null
	bool ornull tacticalVisible = null
	bool ornull ultimateVisible = null
	bool ornull slingPassiveVisible = null
	bool ornull cryptoTacVisible = null
	bool ornull vantageTacVisible = null
	bool ornull octaneTacVisible = null
	bool ornull evoWeaponXpMeterVisible = null
	bool ornull compassVisible = null
	bool ornull minimapVisible = null  
	bool ornull unitFramesVisible = null 
	bool ornull netgrpahVisible = null


	
	bool weapon = true
	bool dpadMenu = true
	bool slingPassive = true
	bool shouldCollapseTac = false
	bool showButtonHints = true
	float alphaOverride = 1.0
	float ordnanceAlphaOverride = 1.0
	float gadgetAlphaOverride = 1.0
	float gadgetHintAlpha = 1.0
	float healthUIAlphaOverride = 1.0
	float evoWeaponXpMeterAlphaOverride = 1.0
}

void function ClMainHud_Init()
{
	if ( IsMenuLevel() )
		return

	PrecacheHUDMaterial( TEAM_ICON_IMC )
	PrecacheHUDMaterial( TEAM_ICON_MILITIA )

	PrecacheHUDMaterial( ORIGINAL_EMP_SCREEN_FX_MATERIAL )


	RegisterSignal( "MainHud_TurnOn" )
	RegisterSignal( "MainHud_TurnOff" )
	RegisterSignal( "UpdateWeapons" )
	RegisterSignal( "ResetWeapons" )
	RegisterSignal( "UpdateShieldBar" )
	RegisterSignal( "PlayerUsedAbility" )
	RegisterSignal( "UpdateTitanBuildBar" )
	RegisterSignal( "ControllerModeChanged" )
	RegisterSignal( "ActivateTitanCore" )
	RegisterSignal( "AttritionPoints" )
	RegisterSignal( "AttritionPopup" )
	RegisterSignal( "UpdateLastTitanStanding" )
	RegisterSignal( "UpdateMobilityBarVisibility" )
	RegisterSignal( "UpdateFriendlyRodeoTitanShieldHealth" )
	RegisterSignal( "DisableShieldBar" )
	RegisterSignal( "MonitorGrappleMobilityBarState" )
	RegisterSignal( "StopBossIntro" )
	RegisterSignal( "ClearDoF" )
	RegisterSignal( STOP_EMP_SCREEN_FX_THREAD_SIGNAL )

	AddCreateCallback( "titan_cockpit", HudInit )

	AddCallback_OnGameStateChanged( UpdateMainHudFromGameState )
	AddCallback_OnPlayerLifeStateChanged( UpdateMainHudFromLifeState )

	AddOnSpectatorUiStateChanged( OnSpectatorUiStateChanged )

	AddCinematicEventFlagChangedCallback( CE_FLAG_EMBARK, CinematicEventUpdateDoF )
	AddCinematicEventFlagChangedCallback( CE_FLAG_EXECUTION, CinematicEventUpdateDoF )

	StatusEffect_RegisterEnabledCallback( eStatusEffect.titan_damage_amp, DamageAmpEnabled )
	StatusEffect_RegisterDisabledCallback( eStatusEffect.titan_damage_amp, DamageAmpDisabled )

	StatusEffect_RegisterEnabledCallback( eStatusEffect.damageAmpFXOnly, DamageAmpEnabled )
	StatusEffect_RegisterDisabledCallback( eStatusEffect.damageAmpFXOnly, DamageAmpDisabled )

	StatusEffect_RegisterEnabledCallback( eStatusEffect.emp, ScreenEmpEnabled )
	StatusEffect_RegisterDisabledCallback( eStatusEffect.emp, ScreenEmpDisabled )

	AddCallback_OnSettingsUpdated( UpdateShowButtonHintsConvarCache )
	AddCallback_OnSettingsUpdated( UpdateAccessibilityChatHintEnabledCache )
	UpdateShowButtonHintsConvarCache()
	UpdateAccessibilityChatHintEnabledCache()

	AddCallback_OnControllerModeChanged( MainHud_OnControllerModeChanged )
    AddClientCallback_OnResolutionChanged( UpdateChatHUDPosition )

#if SUPPORTS_COMPACT_UI
    AddClientCallback_UiLayoutModeChanged( UpdateChatHUDPosition )
#endif

	if ( !GetConVarBool( "toggle_on_jump_to_deactivate_changed" ) )
	{
		SetConVarBool( "toggle_on_jump_to_deactivate", IsControllerModeActive() ? true : false )
		SetConVarBool( "toggle_on_jump_to_deactivate_changed", false )
	}
}


void function MainHud_AddClient( entity player )
{
	clGlobal.empScreenEffect = Hud.HudElement( "EMPScreenFX" )

	thread ClientHudInit( player )
}


void function HudInit( entity cockpit )
{
	entity player = GetLocalViewPlayer()





		{
			thread MainHUD( cockpit, player )
			cockpit.SetCaptureScreenBeforeViewmodels( true )
		}











}


void function MainHUD( entity cockpit, entity player )
{
	thread MainHud_TurnOff_RUI( cockpit, true )

	HideFriendlyIndicatorAndCrosshairNames()

	cockpit.s.coreFXHandle <- null
	cockpit.s.pilotDamageAmpFXHandle <- null










	UpdateMainHudVisibility( player )

	if ( player == GetLocalClientPlayer() )
	{
		delaythread( 1.0 ) AnnouncementProcessQueue( player )
	}

	foreach ( callbackFunc in clGlobal.pilotHudCallbacks )
	{
		callbackFunc( cockpit, player )
	}

	cockpit.WaitSignal( "OnDestroy" )

	
}














































































void function DamageAmpEnabled( entity ent, int statusEffect, bool actuallyChanged )
{





			UpdatePilotDamageAmpFX( ent )
}


void function DamageAmpDisabled( entity ent, int statusEffect, bool actuallyChanged )
{





			UpdatePilotDamageAmpFX( ent )
}


void function UpdatePilotDamageAmpFX( entity player )
{
	if ( !IsValid( player ) )
		return

	if ( player != GetLocalViewPlayer() )
		return

	entity cockpit = player.GetCockpit()
	if ( !cockpit )
		return

	if ( !("pilotDamageAmpFXHandle" in cockpit.s) )
		return

	if ( cockpit.s.pilotDamageAmpFXHandle && EffectDoesExist( cockpit.s.pilotDamageAmpFXHandle ) )
	{
		EffectStop( cockpit.s.pilotDamageAmpFXHandle, false, true ) 
	}

	if ( StatusEffect_HasSeverity( player, eStatusEffect.damageAmpFXOnly ) )
	{
		cockpit.s.pilotDamageAmpFXHandle = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( $"P_core_DMG_boost_screen" ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	}
}






























void function ScreenEmpEnabled( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	thread Chroma_EMPEffect()


	Hud_SetImage( clGlobal.empScreenEffect, ORIGINAL_EMP_SCREEN_FX_MATERIAL )

	if( StatusEffect_HasSeverity( player, eStatusEffect.jammed_up ) )
	{
		player.Signal( STOP_JAMMED_UP_SCREEN_FX_THREAD_SIGNAL )
	}

	int secondaryStatusEffect = eStatusEffect.jammed_up




	thread EmpScreenFXRefreshAndMangage_Thread( player, eStatusEffect.emp, secondaryStatusEffect, ORIGINAL_EMP_SCREEN_FX_MATERIAL, STOP_EMP_SCREEN_FX_THREAD_SIGNAL )
}


void function ScreenEmpDisabled( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return


	if( StatusEffect_HasSeverity( player, eStatusEffect.jammed_up ) )
	{
		thread EmpScreenFXRefreshAndMangage_Thread( player, eStatusEffect.jammed_up, eStatusEffect.emp, JAMMED_UP_SCREEN_MATERIAL, STOP_JAMMED_UP_SCREEN_FX_THREAD_SIGNAL )
		return
	}


	clGlobal.empScreenEffect.Hide()
}

void function EmpScreenFXRefreshAndMangage_Thread( entity player, int drivingStatusEffect, int secondaryStatusEffect, asset imageToUse, string signalToForceEnd )
{
	player.EndSignal( "OnDeath", signalToForceEnd )

	Hud_SetImage( clGlobal.empScreenEffect, imageToUse )
	clGlobal.empScreenEffect.Show()

	string thradEndCatchSignal = signalToForceEnd
	int threadEndSecondaryStatusEffect = secondaryStatusEffect
	OnThreadEnd(
		function( string signalID, var owner ) : ( player, thradEndCatchSignal, threadEndSecondaryStatusEffect )
		{

			if( signalID != thradEndCatchSignal && threadEndSecondaryStatusEffect > -1 && !StatusEffect_HasSeverity( player, threadEndSecondaryStatusEffect ) )

				clGlobal.empScreenEffect.Hide()
		}
	)

	float effectFrac = StatusEffect_GetSeverity( player, drivingStatusEffect )
	while ( effectFrac > 0 )
	{
		if ( GetLocalClientPlayer().GetTeam() == TEAM_SPECTATOR )
			effectFrac *= GetCurrentPlaylistVarFloat( "observer_empScreenEffect_strengthMultiplier", 0.25 )

		clGlobal.empScreenEffect.SetAlpha( effectFrac * 255 )

		WaitFrame()

		effectFrac = StatusEffect_GetSeverity( player, drivingStatusEffect )
	}
}

void function UpdateCoreFX( entity player )
{
	if ( player != GetLocalViewPlayer() )
		return

	entity cockpit = player.GetCockpit()
	if ( !cockpit )
		return

	if ( cockpit.s.coreFXHandle && EffectDoesExist( cockpit.s.coreFXHandle ) )
	{
		EffectStop( cockpit.s.coreFXHandle, false, true ) 
	}

	if ( PlayerShouldHaveCoreScreenFX( player ) )
	{
		cockpit.s.coreFXHandle = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( $"P_core_DMG_boost_screen" ), FX_PATTACH_ABSORIGIN_FOLLOW, -1 )
	}
}

bool function PlayerShouldHaveCoreScreenFX( entity player )
{







		return false

}






































































































































































































































































































































entity function Create_Hud( string cockpitType, entity cockpit, entity player )
{
	string attachment = "CAMERA_BASE"
	int attachId      = cockpit.LookupAttachment( attachment )

	vector origin = <0, 0, 0>
	vector angles = <0, 0, 0>

	origin += AnglesToForward( angles ) * COCKPIT_UI_XOFFSET
	table warpSettings = {
		xWarp = 42.0
		xScale = 1.22
		yWarp = 30.0
		yScale = 0.96
		viewDist = 1.0
	}

	origin += AnglesToRight( angles ) * (-COCKPIT_UI_WIDTH / 2)
	origin += AnglesToUp( angles ) * (-COCKPIT_UI_HEIGHT / 2)

	angles = AnglesCompose( angles, <0, -90, 90> )

	entity vgui = CreateClientsideVGuiScreen( cockpitType, VGUI_SCREEN_PASS_COCKPIT, origin, angles, COCKPIT_UI_WIDTH, COCKPIT_UI_HEIGHT )
	vgui.s.panel <- vgui.GetPanel()
	vgui.s.baseOrigin <- origin
	vgui.s.warpSettings <- warpSettings

	vgui.SetParent( cockpit, attachment )
	vgui.SetAttachOffsetOrigin( origin )
	vgui.SetAttachOffsetAngles( angles )

	return vgui
}


void function UpdateMinimapVisibility()
{
	entity player = GetLocalClientPlayer()

	if ( IsWatchingReplay() )
	{
		return
	}
	Minimap_UpdateMinimapVisibility( GetLocalViewPlayer() )
}


void function OnSpectatorUiStateChanged( int newState )
{
	if ( GetLocalClientPlayer().GetTeam() == TEAM_SPECTATOR )
	{
		switch ( newState )
		{
			case SPEC_UI_STATE_SHOW_ONLY_MINIMAP:
				HideAllHudExceptMinimap()
				break
			case SPEC_UI_STATE_SHOW_ONLY_KILLFEED:
				HideAllHudExceptKillfeed()
				break
			default:
				UnhideAllHud()
				break
		}
	}
}


bool function ShouldOnlyShowMinimap()
{
	return file.onlyShowOption == eHudOnlyShowOption.HUD_ONLY_SHOW_MINIMAP
}

bool function ShouldOnlyShowKillfeed()
{
	return file.onlyShowOption == eHudOnlyShowOption.HUD_ONLY_SHOW_KILLFEED
}

bool function ClMainHud_PermanentRUIHidden()
{
	return file.onlyShowOption != eHudOnlyShowOption.HUD_ONLY_SHOW_DISABLED
}

void function UpdateMainHudFromCEFlags( entity player )
{
	UpdateMainHudVisibility( player )
}


void function UpdateMainHudFromGameState( int newVal )
{
	entity player = GetLocalViewPlayer()

	if ( IsValid( player ) )
		UpdateMainHudVisibility( player, 1.0 )
}


void function UpdateMainHudFromLifeState( entity player, int oldLifeState, int newLifeState )
{
	if ( player != GetLocalClientPlayer() && player != GetLocalViewPlayer() )
		return

	UpdateMainHudVisibility( player, 1.0 )

	if ( IsSpectating() && !IsAlive( player ) || IsAlive( player ) ) 
	{
		
		RefreshUnitframesForPlayer( player )
	}
}


void function UpdateMainHudVisibility( entity player, float duration = 0.0 )
{
	int ceFlags = player.GetCinematicEventFlags()

	HudVisibilityStatus hudStatus  = GetHudStatus( player )
	bool shouldBeVisible           = hudStatus.mainHud
	bool shouldBeVisiblePermanent  = hudStatus.permanentHud
	bool shouldBeVisibleTargetInfo = hudStatus.targetInfoHud

	if ( shouldBeVisiblePermanent )
		ShowPermanentHudTopo()
	else
		HidePermanentHudTopo()

	if ( shouldBeVisible )
		ShowFriendlyIndicatorAndCrosshairNames()
	else
		HideFriendlyIndicatorAndCrosshairNames()

	if ( ShouldOnlyShowMinimap() )
	{
		HideAllHudExceptMinimap()
		return
	}

	if ( ShouldOnlyShowKillfeed() )
	{
		HideAllHudExceptKillfeed()
		return
	}

	entity cockpit = player.GetCockpit()
	if ( !cockpit )
		return

	






	bool isVisible        = cockpit.e.hudVisible
	bool hideHudInstantly = true 

	if ( !shouldBeVisible )
		thread MainHud_TurnOff_RUI( cockpit, hideHudInstantly )
	else
		thread MainHud_TurnOn_RUI( cockpit )

	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	

	if ( shouldBeVisibleTargetInfo )
		ShowTargetInfoHudTopo()
	else
		HideTargetInfoHudTopo()
}


void function MainHud_TurnOn( entity vgui, float duration, float xWarp, float xScale, float yWarp, float yScale, float viewDist )
{
	vgui.EndSignal( "OnDestroy" )

	vgui.Signal( "MainHud_TurnOn" )
	vgui.EndSignal( "MainHud_TurnOn" )
	vgui.EndSignal( "MainHud_TurnOff" )

	if ( vgui.s.enabledState == VGUI_OPEN || vgui.s.enabledState == VGUI_OPENING )
		return

	vgui.s.enabledState = VGUI_OPENING

	

	if ( !IsWatchingReplay() )
	{
		vgui.s.panel.WarpGlobalSettings( xWarp, 0, yWarp, 0, viewDist )
		

		float xTimeScale = 0
		float yTimeScale = 0
		float startTime  = Time()

		while ( yTimeScale < 1.0 )
		{
			xTimeScale = expect float( Anim_EaseIn( GraphCapped( Time() - startTime, 0.0, duration / 2, 0.0, 1.0 ) ) )
			yTimeScale = expect float( Anim_EaseIn( GraphCapped( Time() - startTime, duration / 4, duration, 0.01, 1.0 ) ) )

			
			
			
			vgui.s.panel.WarpGlobalSettings( xWarp, xScale * xTimeScale, yWarp, yScale * yTimeScale, viewDist )
			WaitFrame()
		}
	}

	
	vgui.s.panel.WarpGlobalSettings( xWarp, xScale, yWarp, yScale, viewDist )
	vgui.s.enabledState = VGUI_OPEN
}


void function MainHud_TurnOn_RUI( entity cockpit, bool instant = false )
{
	clGlobal.levelEnt.Signal( "MainHud_TurnOn" )
	clGlobal.levelEnt.EndSignal( "MainHud_TurnOn" )
	clGlobal.levelEnt.EndSignal( "MainHud_TurnOff" )

	UpdateFullscreenTopology( clGlobal.topoFullscreenHud, true )

	cockpit.e.hudVisible = true
}


void function MainHud_TurnOff( entity vgui, float duration, float xWarp, float xScale, float yWarp, float yScale, float viewDist )
{
	vgui.EndSignal( "OnDestroy" )

	vgui.Signal( "MainHud_TurnOff" )
	vgui.EndSignal( "MainHud_TurnOff" )
	vgui.EndSignal( "MainHud_TurnOn" )

	if ( vgui.s.enabledState == VGUI_CLOSED || vgui.s.enabledState == VGUI_CLOSING )
		return

	vgui.s.enabledState = VGUI_CLOSING

	vgui.s.panel.WarpGlobalSettings( xWarp, xScale, yWarp, yScale, viewDist )
	

	float xTimeScale = 1.0
	float yTimeScale = 1.0
	float startTime  = Time()

	while ( xTimeScale > 0.0 )
	{
		xTimeScale = expect float( Anim_EaseOut( GraphCapped( Time() - startTime, duration * 0.1, duration, 1.0, 0.0 ) ) )
		yTimeScale = expect float( Anim_EaseOut( GraphCapped( Time() - startTime, 0.0, duration * 0.5, 1.0, 0.01 ) ) )

		
		vgui.s.panel.WarpGlobalSettings( xWarp, xScale * xTimeScale, yWarp, yScale * yTimeScale, viewDist )
		WaitFrame()
	}

	
	vgui.s.panel.WarpGlobalSettings( xWarp, 0, yWarp, 0, viewDist )

	vgui.s.enabledState = VGUI_CLOSED
}


void function MainHud_TurnOff_RUI( entity cockpit, bool instant = false )
{
	clGlobal.levelEnt.Signal( "MainHud_TurnOff" )
	clGlobal.levelEnt.EndSignal( "MainHud_TurnOff" )
	clGlobal.levelEnt.EndSignal( "MainHud_TurnOn" )

	UISize screenSize              = GetScreenSize()
	UISize scaledVirtualScreenSize = GetScaledVirtualScreenSize( GetCurrentVirtualScreenSize( true ), GetScreenSize() )

	
	

	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	

	cockpit.e.hudVisible = false
	RuiTopology_UpdatePos( clGlobal.topoFullscreenHud, <0, 0, 0>, <0, 0, 0>, <0, 0, 0> )
}


void function HidePermanentHudTopo()
{
	RuiTopology_UpdatePos( clGlobal.topoFullscreenHudPermanent, <0, 0, 0>, <0, 0, 0>, <0, 0, 0> )

	HUD_TogglePermanentHudsVisibility( false )
}


void function ShowPermanentHudTopo()
{
	UpdateFullscreenTopology( clGlobal.topoFullscreenHudPermanent, true )

	HUD_TogglePermanentHudsVisibility( true )
}


void function HUD_TogglePermanentHudsVisibility( bool isVisible )
{
	var ultimateRui = GetUltimateRui()
	var pilotRui = GetPilotRui()
	var dpadMenuRui = GetDpadMenuRui()
	var weaponRui = GetWeaponRui()
	var tacticalRui = GetTacticalRui()
	var compassRui = GetCompassRui()
	var gamestateRui = ClGameState_GetRui()
	var customGadgetRui = GetCustomGadgetRui()





	if ( ultimateRui != null )
		RuiSetBool( ultimateRui, "isVisible", isVisible )

	if ( pilotRui != null )
		RuiSetBool( pilotRui, "isVisible", isVisible )

	if ( dpadMenuRui != null )
		RuiSetBool( dpadMenuRui, "isVisible", isVisible )

	if ( customGadgetRui != null )
		RuiSetBoolIfExists( customGadgetRui, "isVisible", isVisible )

	if ( weaponRui != null )
		RuiSetBool( weaponRui, "isVisible", isVisible )

	if ( tacticalRui != null )
		RuiSetBool( tacticalRui, "isVisible", isVisible )

	if ( compassRui != null )
		RuiSetBool( compassRui, "isVisible", isVisible )

	if ( gamestateRui != null )
		RuiSetBool( gamestateRui, "isVisible", isVisible )






	foreach ( unitFrame in GetTeamUnitFrames() )
	{
		RuiSetBool( unitFrame.rui, "isVisible", isVisible )
	}
}

void function HideTargetInfoHudTopo()
{
	RuiTopology_UpdatePos( clGlobal.topFullscreenTargetInfo, <0, 0, 0>, <0, 0, 0>, <0, 0, 0> )
}


void function ShowTargetInfoHudTopo()
{
	UpdateFullscreenTopology( clGlobal.topFullscreenTargetInfo, true )
}


void function InitCrosshair()
{
	
	
	file.crosshairPriorityOrder.append( crosshairPriorityLevel.ROUND_WINNING_KILL_REPLAY )
	file.crosshairPriorityOrder.append( crosshairPriorityLevel.MENU )
	file.crosshairPriorityOrder.append( crosshairPriorityLevel.PREMATCH )
	file.crosshairPriorityOrder.append( crosshairPriorityLevel.TITANHUD )
	file.crosshairPriorityOrder.append( crosshairPriorityLevel.POSTMATCH )
	file.crosshairPriorityOrder.append( crosshairPriorityLevel.DEFAULT )

	foreach ( priority in file.crosshairPriorityOrder )
		file.crosshairPriorityLevel[priority] <- null

	
	file.crosshairPriorityLevel[crosshairPriorityLevel.DEFAULT] = CROSSHAIR_STATE_SHOW_ALL
	UpdateCrosshairState()
}


void function SetCrosshairPriorityState( int priority, int state )
{
	Assert( priority != crosshairPriorityLevel.DEFAULT, "Default crosshair state priority level should never be changed." )

	file.crosshairPriorityLevel[priority] = state

	UpdateCrosshairState()
}


void function UpdateCrosshairState()
{
	foreach ( priority in file.crosshairPriorityOrder )
	{
		if ( priority in file.crosshairPriorityLevel && file.crosshairPriorityLevel[priority] != null )
		{
			Crosshair_SetState( file.crosshairPriorityLevel[priority] )
			return
		}
	}
}


void function ClearCrosshairPriority( int priority )
{
	Assert( priority != crosshairPriorityLevel.DEFAULT, "Default crosshair state priority level should never be cleared." )

	if ( priority in file.crosshairPriorityLevel )
		file.crosshairPriorityLevel[priority] = null

	UpdateCrosshairState()
}


void function MainHud_OnControllerModeChanged( bool isControllerMode )
{
	entity player = GetLocalClientPlayer()
	if ( !IsValid( player ) )
		return

	if ( PlayerHasPassive( player, ePassives.PAS_VALK ) || PlayerHasPassive( player, ePassives.PAS_DRONE_RIDER ) )
		UpdateAbilityToggleOrHoldBasedOnInput()
}


void function DrawAttentionToTestMap( var elem )
{
	for ( ; ; )
	{
		wait 120
		Hud_SetPos( elem, -1700, -1400 )
		Hud_ReturnToBasePosOverTime( elem, 4, 2 )
	}
}


void function ClientHudInit( entity player )
{
	Assert( player == GetLocalClientPlayer() )

	var rui = RuiCreate( $"ui/match_id.rpak", clGlobal.topoFullScreen, RUI_DRAW_HUD, 0 )
	bool hideObserverServerId = GetCurrentPlaylistVarBool( "observer_hide_server_id", false )
	bool shouldHideServerId = (player.GetTeam() == TEAM_SPECTATOR) && hideObserverServerId
	RuiSetString( rui, "serverIDNum", shouldHideServerId ? "" : ShortenServerDebugId( GetServerDebugId() ) )

#if DEV
		HudElement( "Dev_Info1" ).Hide()
		HudElement( "Dev_Info2" ).Hide()
		HudElement( "Dev_Info3" ).Hide()
		{
			if ( IsTestMap() && !IsPVEMode() )
			{
				var elem = HudElement( "Dev_Info3" )
				Hud_SetText( elem, "Test Map" )
				Hud_Show( elem )

				














			}
		}
#endif
}


void function CinematicEventUpdateDoF( entity player )
{
	if ( player != GetLocalClientPlayer() )
		return

	if ( ShouldHaveFarDoF( player ) )
	{
		
		if ( !file.trackingDoF )
			thread TrackDoF( player )
	}
	else
	{
		player.Signal( "ClearDoF" )
		
	}
}


void function TrackDoF( entity player )
{
	file.trackingDoF = true
	player.EndSignal( "OnDeath" )
	player.EndSignal( "ClearDoF" )

	OnThreadEnd(
		function() : ()
		{
			file.trackingDoF = false
			DoF_LerpNearDepthToDefault( 1.0 )
			DoF_LerpFarDepthToDefault( 1.0 )
		}
	)

	float tick = 0.25

	while ( true )
	{
		float playerDist    = Distance( player.CameraPosition(), player.GetOrigin() )
		float distToCamNear = playerDist
		float distToCamFar  = distToCamNear




			entity target = null


		if ( !IsValid( target ) && player.GetObserverMode() == OBS_MODE_CHASE )
		{
			target = player.GetObserverTarget()
		}

		if ( !IsValid( target ) && player.ContextAction_IsMeleeExecution() )
		{
			if( player.ContextAction_IsMeleeExecutionAttacker() )
			{
				target = player
			}
			else
			{
				entity targetParent = player.GetParent()
				if ( IsValid( targetParent ) )
					target = targetParent
			}
		}

		if ( IsValid( target ) && ( target != player || player.ContextAction_IsMeleeExecution() ) )
		{
			float targetDist = Distance( player.CameraPosition(), target.EyePosition() )
			distToCamFar  = max( playerDist, targetDist )
			distToCamNear = min( playerDist, targetDist )
		}

		float farDepthScalerA = 1
		float farDepthScalerB = 3

		if ( IsValid( target ) )
		{
			farDepthScalerA = 2
			farDepthScalerB = 10
		}

		float nearDepthStart = 0
		float nearDepthEnd   = clamp( min( 50, distToCamNear - 100 ), 0, 50 )
		DoF_LerpNearDepth( nearDepthStart, nearDepthEnd, tick )
		float farDepthStart = distToCamFar + distToCamFar * farDepthScalerA
		float farDepthEnd   = distToCamFar + distToCamFar * farDepthScalerB
		DoF_LerpFarDepth( farDepthStart, farDepthEnd, tick )

		wait tick
	}
}


bool function ShouldHaveFarDoF( entity player )
{
	int ceFlags = player.GetCinematicEventFlags()

	if ( IsBitFlagSet( ceFlags, CE_FLAG_EMBARK ) )
		return true

	if ( IsBitFlagSet( ceFlags, CE_FLAG_EXECUTION ) )
		return true

	return false
}



bool function ShouldScriptHideHudInKillreplay()
{
	return GetCurrentPlaylistVarBool( "killreplay_hide_hud", false )
}

bool function ShouldHideHudForDeadPlayer( entity player )
{
	if ( IsAlive( player ) )
		return false

	entity localPlayer = GetLocalClientPlayer()
	if ( localPlayer.GetTeam() == TEAM_SPECTATOR )
		return false

	if ( !localPlayer.IsObserver() )
		return true

	entity obsTarget = localPlayer.GetObserverTarget()
	if ( obsTarget == localPlayer )
		return true

	if ( IsWatchingKillReplay() )
	{
		if ( ShouldScriptHideHudInKillreplay() )
			return false
	}
	else
	{
		if ( obsTarget == null && !IsObserverModeValidWithoutObserverTarget( localPlayer ) )
			return true
	}

	
	return false
}


bool function ShouldMainHudBeVisible( entity player )
{
	int ceFlags = player.GetCinematicEventFlags()

	if ( IsWatchingKillReplay() && ShouldScriptHideHudInKillreplay() )
		return false

	if ( IsBitFlagSet( ceFlags, CE_FLAG_EMBARK ) )
		return false

	if ( IsBitFlagSet( ceFlags, CE_FLAG_DISEMBARK ) )
		return false

	if ( IsBitFlagSet( ceFlags, CE_FLAG_INTRO ) )
		return false

	if ( IsBitFlagSet( ceFlags, CE_FLAG_CLASSIC_MP_SPAWNING ) )
		return false

	if ( IsBitFlagSet( ceFlags, CE_FLAG_HIDE_MAIN_HUD ) )
		return false

	if ( IsBitFlagSet( ceFlags, CE_FLAG_HIDE_MAIN_HUD_INSTANT ) )
		return false

	if ( IsBitFlagSet( ceFlags, CE_FLAG_EOG_STAT_DISPLAY ) )
		return false

	if ( IsBitFlagSet( ceFlags, CE_FLAG_TITAN_3P_CAM ) && !IsSpectating() )
		return false

	if ( clGlobal.isSoloDialogMenuOpen )
		return false

	entity viewEntity = GetViewEntity()
	if ( IsValid( viewEntity ) && viewEntity.IsNPC() )
		return false

	if ( ShouldHideHudForDeadPlayer( player ) )
		return false

	if ( IsViewingSquadSummary() || IsViewingDeathRecap() )
		return false

	if ( Scoreboard_IsVisible() )
		return false

	int gameState = GetGameState()
	switch( gameState )
	{
		case eGameState.WaitingForCustomStart:
		case eGameState.WaitingForPlayers:
			break


		case eGameState.LegendBan:
			return false


		case eGameState.PickLoadout:
			return false

		case eGameState.Prematch:
			if ( !GetCurrentPlaylistVarBool( "show_hud_in_prematch", false ) )
				return false
			else
				break

		case eGameState.Playing:
		case eGameState.SuddenDeath:
		case eGameState.SwitchingSides:
		case eGameState.Epilogue:
			break

		case eGameState.WinnerDetermined:
		case eGameState.Resolution:
		case eGameState.Postmatch:
			return IsWatchingKillReplay() && IsReplayRoundWinning() && !ShouldScriptHideHudInKillreplay()
			return false
	}

#if DEV
		if ( IsModelViewerActive() )
			return false
#if !HEADLESS_PROG
		if ( OutsourceViewer_IsActive() )
			return false
#endif
#endif

	return true
}


HudVisibilityStatus function GetHudStatus( entity player )
{
	bool showMainHud      = ShouldMainHudBeVisible( player )
	bool showPermanentHud = ShouldPermanentHudBeVisible( player )

	HudVisibilityStatus hudStatus
	hudStatus.mainHud       = showMainHud
	hudStatus.targetInfoHud = showPermanentHud
	hudStatus.permanentHud  = showPermanentHud

	return hudStatus
}


void function DEV_DebugHudStatusThread()
{
	RegisterSignal( "DEV_DebugHudStatusThread" )
	Signal( clGlobal.signalDummy, "DEV_DebugHudStatusThread" )
	EndSignal( clGlobal.signalDummy, "DEV_DebugHudStatusThread" )

	while ( true )
	{
		HudVisibilityStatus hudStatus = GetHudStatus( GetLocalViewPlayer() )

		DebugDrawScreenText( 0.90, 0.5, format( "mainHud: %s", hudStatus.mainHud ? "ON" : "OFF" ) )
		DebugDrawScreenText( 0.90, 0.512, format( "permanentHud: %s", hudStatus.permanentHud ? "ON" : "OFF" ) )

		WaitFrame()
	}
}

#if DEV
bool function DEV_GetPermanentHudVisibility()
{
	return !file.devHidePermanentHud
}

void function DEV_ShowPermanentHud()
{
	entity player = GetLocalViewPlayer()
	if ( IsValidPlayer( player ) )
	{
		file.devHidePermanentHud = false
		UpdateMainHudVisibility( player )
	}
}

void function DEV_HidePermanentHud()
{
	entity player = GetLocalViewPlayer()
	if ( IsValidPlayer( player ) )
	{
		file.devHidePermanentHud = true
		UpdateMainHudVisibility( player )
	}
}
#endif


bool function ShouldPermanentHudBeVisible( entity player )
{
	if ( IsViewingSquadSummary() || IsViewingDeathRecap() )
		return false

	if ( IsWatchingKillReplay() && ShouldScriptHideHudInKillreplay() )
		return false

	
	int gameState = GetGameState()
	switch( gameState )
	{
		case eGameState.WaitingForCustomStart:
		case eGameState.WaitingForPlayers:
			break


		case eGameState.LegendBan:
			return false


		case eGameState.PickLoadout:
			return false

		case eGameState.Prematch:
			if ( !GetCurrentPlaylistVarBool( "show_hud_in_prematch", false ) )
				return false
			else
				break

		case eGameState.Playing:
		case eGameState.SuddenDeath:
		case eGameState.SwitchingSides:
		case eGameState.Epilogue:
			break

		case eGameState.WinnerDetermined:
		case eGameState.Resolution:
		case eGameState.Postmatch:
			return IsWatchingKillReplay() && IsReplayRoundWinning() && !ShouldScriptHideHudInKillreplay()
	}

	if ( Scoreboard_IsVisible() )
		return false

	{
		int ceFlags = player.GetCinematicEventFlags()

		
		if ( IsBitFlagSet( ceFlags, CE_FLAG_TITAN_3P_CAM ) && !IsSpectating() )
			return false

		if ( IsBitFlagSet( ceFlags, CE_FLAG_HIDE_PERMANENT_HUD ) )
			return false
	}

	bool inGameModeThatHidesPermanentHUD = !GameMode_IsActive( eGameModes.CONTROL )





	if ( inGameModeThatHidesPermanentHUD && ShouldHideHudForDeadPlayer( player ) )
		return false

#if DEV
		if ( IsModelViewerActive() )
			return false
#if !HEADLESS_PROG
		if ( OutsourceViewer_IsActive() )
			return false
#endif
		if ( file.devHidePermanentHud )
			return false
#endif

	return true
}


bool function IsObserverModeValidWithoutObserverTarget( entity player )
{
	switch( player.GetObserverMode() )
	{
		case OBS_MODE_STATIC:
		case OBS_MODE_STATIC_LOCKED:
			return true
	}

	return false
}


void function InitChatHUD()
{
	UpdateChatHUDVisibility()

	if ( IsLobby() )
		return

	UISize screenSize   = GetScreenSize()
	float resMultiplier = screenSize.height / 1080.0
	int width           = 630
	int height          = 200

	var chat = HudElement( "IngameTextChat" )
	Hud_SetSize( chat, width * resMultiplier, height * resMultiplier )

	file.hasInitChatHud = true

	
	if ( Hud_GetY( chat ) != file.chatVerticalOffset )
		SetChatHUDPosition( file.chatVerticalOffset )
}


void function UpdateChatHUDVisibility()
{
	var chat = HudElement( "IngameTextChat" )

	Hud_SetAboveBlur( chat, true )

	if ( IsLobby() || clGlobal.isMenuOpen )
		Hud_Hide( chat )
	else
		Hud_Show( chat )

	var hint = HudElement( "AccessibilityHint" )

	int gamestate = GetGameState()

	if ( IsLobby() || clGlobal.isMenuOpen || !IsAccessibilityChatHintEnabled() || GetPlayerArrayOfTeam( GetLocalClientPlayer().GetTeam() ).len() < 2 || IsCommsRestricted() || gamestate == eGameState.PickLoadout )
		Hud_Hide( hint )
	else
		Hud_Show( hint )
}

void function SetChatHUDPosition( int yPosition )
{
	if ( IsLobby() || clGlobal.isMenuOpen )
		return

	file.chatVerticalOffset = yPosition
    UpdateChatHUDPosition()
}


bool function IsWatchingReplay()
{
	if ( IsWatchingKillReplay() )
		return true

	if ( IsWatchingSpecReplay() )
		return true

	return false
}


void function HideAllHudExceptMinimap()
{
	file.onlyShowOption = eHudOnlyShowOption.HUD_ONLY_SHOW_MINIMAP

	SetOnlyShowOption_Internal( true, false, false, false )
}

void function HideAllHudExceptKillfeed()
{
	file.onlyShowOption = eHudOnlyShowOption.HUD_ONLY_SHOW_KILLFEED

	SetOnlyShowOption_Internal( false, true, false, false )
}

void function UnhideAllHud()
{
	file.onlyShowOption = eHudOnlyShowOption.HUD_ONLY_SHOW_DISABLED

	SetOnlyShowOption_Internal( true, true, true, true )
}

void function SetOnlyShowOption_Internal( bool showMinimap, bool showObituary, bool showPermanentHuds, bool showConsumableProgress )
{
	HUD_TogglePermanentHudsVisibility( showPermanentHuds )

	Obituary_SetEnabled( showObituary )
	if ( !showObituary )
	{
		Obituary_ClearObituary()
	}

	if ( showMinimap && file.minimapHiddenByOnlyShowOption )
	{
		Minimap_ForceEnableDraw()
	}
	else if ( !showMinimap && !file.minimapHiddenByOnlyShowOption )
	{
		Minimap_ForceDisableDraw()
	}

	if ( !showConsumableProgress )
	{
		Consumable_DisableDraw()
	}
	else
	{
		Consumable_EnableDraw()
	}
	file.minimapHiddenByOnlyShowOption = !showMinimap
}

#if DEV

void function Dev_SetDefaultHUD( bool toggle )
{
	HUD_TogglePermanentHudsVisibility( toggle )
}
#endif

void function ServerCallback_SetTacticalHudVis( bool toggle )
{
	
	if ( !IsEventFinale() )
		return

	RuiSetBool( GetTacticalRui(), "isVisible", toggle )
}

void function ServerCallback_SetUltimateHudVis( bool toggle )
{
	
	if ( !IsEventFinale() )
		return

	RuiSetBool( GetUltimateRui(), "isVisible", toggle )
}

void function ServerCallback_SetDpadMenuVis( int flags )
{
	
	if ( !IsEventFinale() )
		return

	RuiSetBool( GetDpadMenuRui(), "isVisible", (flags != 0) ) 
	RuiSetBool( GetDpadMenuRui(), "healthUIEnabled", IsBitFlagSet(flags,1) ) 
	RuiSetBool( GetDpadMenuRui(), "ordinanceUIEnabled", IsBitFlagSet(flags, 2) ) 
	RuiSetBool( GetDpadMenuRui(), "gadgetUIEnabled", IsBitFlagSet(flags, 4) ) 
}


void function SetHudOverrides( HudOverrideSettings ornull settings )
{
	if ( settings == null )
	{
		HudOverrideSettings defaultSettings
		settings = defaultSettings
	}

	expect HudOverrideSettings( settings )

	
	var pilotRui = GetPilotRui()
	if ( pilotRui != null )
	{
		bool pilotVis = ResolveVisibility( settings.pilotVisible, settings.isVisible )
		RuiSetBool( pilotRui, "isVisible", pilotVis  )
	}

	
	bool unitFramesVis = ResolveVisibility( settings.unitFramesVisible, settings.isVisible )
	foreach ( unitFrame in GetTeamUnitFrames() )
	{
		if ( unitFrame.rui != null )
		{
			RuiSetBool( unitFrame.rui, "isVisible", unitFramesVis )
		}
	}

	
	var weaponRui = GetWeaponRui()
	if ( weaponRui != null )
	{
		bool weaponVis = ResolveVisibility( settings.weaponVisible, settings.isVisible ) && settings.weapon
		RuiSetBool( weaponRui, "isVisible", weaponVis )
	}

	
	var dpadMenuRui = GetDpadMenuRui()
	if ( dpadMenuRui != null )
	{
		bool dpadVis = ResolveVisibility( settings.dpadMenuVisible, settings.isVisible )
		RuiSetBool( dpadMenuRui, "ordinanceUIEnabled", settings.dpadMenu )
		RuiSetBool( dpadMenuRui, "showButtonHints", settings.showButtonHints )
		RuiSetFloat( dpadMenuRui, "ordnanceAlphaOverride", settings.ordnanceAlphaOverride )
		RuiSetFloat( dpadMenuRui, "gadgetAlphaOverride", settings.gadgetAlphaOverride )
		RuiSetFloat( dpadMenuRui, "gadgetHintAlpha", settings.gadgetHintAlpha )
		RuiSetFloat( dpadMenuRui, "healthUIAlphaOverride", settings.healthUIAlphaOverride )
		RuiSetBool( dpadMenuRui, "isVisible", dpadVis )
	}

	
	var customGadgetRui = GetCustomGadgetRui()
	if ( customGadgetRui != null )
	{
		bool gadgetVis = ResolveVisibility( settings.customGadgetVisible, settings.isVisible ) && settings.dpadMenu
		RuiSetBoolIfExists( customGadgetRui, "isVisible", gadgetVis )
		RuiSetFloatIfExists( customGadgetRui, "gadgetAlphaOverride", settings.gadgetAlphaOverride )
		RuiSetFloatIfExists( customGadgetRui, "gadgetHintAlpha", settings.gadgetHintAlpha )
	}

	
	var tacticalRui = GetTacticalRui()
	if ( tacticalRui != null )
	{
		bool tacVis = ResolveVisibility( settings.tacticalVisible, settings.isVisible )
		RuiSetFloat( tacticalRui, "tacticalAlphaOverride", settings.alphaOverride )
		RuiSetBool( tacticalRui, "isVisible", tacVis )
	}

	
	var ultimateRui = GetUltimateRui()
	if ( ultimateRui != null )
	{
		bool ultVis = ResolveVisibility( settings.ultimateVisible, settings.isVisible )
		RuiSetFloat( ultimateRui, "ultimateAlphaOverride", settings.alphaOverride )
		RuiSetBool( ultimateRui, "isVisible", ultVis )
	}

	
	var slingPassiveRui = GetSlingPassiveRui()
	if ( slingPassiveRui != null )
	{
		bool slingVis = ResolveVisibility( settings.slingPassiveVisible, settings.isVisible ) && settings.slingPassive
		RuiSetBool( slingPassiveRui, "isVisible", slingVis )
	}

	
	var cryptoTacRui = GetCryptoAnimatedTacticalRui()
	if ( cryptoTacRui != null )
	{
		bool cryptoVis = ResolveVisibility( settings.cryptoTacVisible, settings.isVisible )
		RuiSetFloat( cryptoTacRui, "alphaOverride", settings.alphaOverride )
		RuiSetBool( cryptoTacRui, "shouldCollapse", settings.shouldCollapseTac )
		RuiSetBool( cryptoTacRui, "showButtonHints", settings.showButtonHints )
		RuiSetBool( cryptoTacRui, "isVisible", cryptoVis )
	}

	
	var vantageTacRui = GetVantageTacticalRui()
	if ( vantageTacRui != null )
	{
		bool vantageVis = ResolveVisibility( settings.vantageTacVisible, settings.isVisible )
		RuiSetFloat( vantageTacRui, "alphaOverride", settings.alphaOverride )
		RuiSetBool( vantageTacRui, "shouldCollapse", settings.shouldCollapseTac )
		RuiSetBool( vantageTacRui, "showButtonHints", settings.showButtonHints )
		RuiSetBool( vantageTacRui, "isVisible", vantageVis )
	}

	
	var octaneTacRui = GetOctaneStimSurgeTacticalRui()
	if ( octaneTacRui != null )
	{
		bool octaneVis = ResolveVisibility( settings.octaneTacVisible, settings.isVisible )
		RuiSetFloat( octaneTacRui, "alphaOverride", settings.alphaOverride )
		RuiSetBool( octaneTacRui, "shouldCollapse", settings.shouldCollapseTac )
		RuiSetBool( octaneTacRui, "showButtonHints", settings.showButtonHints )
		RuiSetBool( octaneTacRui, "isVisible", octaneVis )
	}


	
	if ( EvoWeapons_IsEnabled() )
	{
		var evoWeaponXpMeter = EvoWeapons_GetHudEvoWeaponXPMeter()
		if ( evoWeaponXpMeter != null )
		{
			bool canShowEvoWeaponXpMeter = EvoWeapons_CanShowEvoWeaponXPMeter()
			bool evoVis = ResolveVisibility( settings.evoWeaponXpMeterVisible, settings.isVisible )
			RuiSetFloat( evoWeaponXpMeter, "alphaMultiplier", settings.evoWeaponXpMeterAlphaOverride )
			RuiSetBoolIfExists( evoWeaponXpMeter, "shouldDisplayExpUI", evoVis && canShowEvoWeaponXpMeter )
		}
	}


	
	var compassRui = GetCompassRui()
	if ( compassRui != null )
	{
		bool compassVis = ResolveVisibility( settings.compassVisible, settings.isVisible )
		RuiSetBool( compassRui, "isVisible", compassVis )
	}

	
	bool minimapVis = ResolveVisibility( settings.minimapVisible, settings.isVisible )

	var minimapFrameRui = GetMinimapFrameRui()
	if ( minimapFrameRui != null )
	{
		RuiSetBool( minimapFrameRui, "isVisible", minimapVis )
	}

	var minimapYouRui = GetMinimapYouRui()
	if ( minimapYouRui != null )
	{
		RuiSetBool( minimapYouRui, "isVisible", minimapVis )
	}

	var minimapCoordsRui = GetMinimapCoordsRui()
	if ( minimapCoordsRui != null )
	{
		RuiSetBool( minimapCoordsRui, "isVisible", minimapVis )
	}

	var minimapBaseRui = GetMinimapBaseRui()
	if ( minimapBaseRui != null )
	{
		RuiSetBool( minimapBaseRui, "isVisible", minimapVis )
	}

	var netGraphRui = CLGameState_GetNetGraphRui()
	bool netgraphVis = ResolveVisibility( settings.netgrpahVisible, settings.isVisible )
	if (netGraphRui != null)
	{
		RuiSetBool( netGraphRui , "isVisible", netgraphVis )
	}

	
	HudTheming_Reapply()
}

bool function ResolveVisibility( bool ornull override, bool defaultValue )
{
	if ( override != null )
		return expect bool( override )
	return defaultValue
}

void function UpdateChatHUDPosition()
{
	if ( !file.hasInitChatHud )
		return

    int yPosition = file.chatVerticalOffset

#if SUPPORTS_COMPACT_UI
        if ( IsUsingCompactUILayout() )
            yPosition = file.chatVerticalOffsetCompactUi
#endif

    var chat = HudElement( "IngameTextChat" )
    float yScale = float( GetScreenSize().height ) / 1080.0
    Hud_SetY( chat, yPosition * yScale )
}

#if SUPPORTS_COMPACT_UI
void function SetChatHUDPositionCompactUi( int yPosition )
{
	if ( IsLobby() || clGlobal.isMenuOpen )
		return

	file.chatVerticalOffsetCompactUi = yPosition
    UpdateChatHUDPosition()
}
#endif
