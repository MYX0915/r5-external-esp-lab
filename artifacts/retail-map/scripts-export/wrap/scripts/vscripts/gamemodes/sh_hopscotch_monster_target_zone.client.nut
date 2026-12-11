




global function Hopscotch_Monster_Target_Zone_Init
global function Hopscotch_Monster_Target_Zone_IsEnabled
global function Hopscotch_Monster_Target_Zone_GetRadius

global function Hopscotch_Monster_Heatray_Announcement
global function Hopscotch_Monster_Heatray_Announcement_Dismiss
global function Hopscotch_Monster_Heatray_UpdatePhase








global const string SIGNAL_HOPSCOTCH_MONSTER_TARGET_ZONE_START = "HopscotchMonsterTargetZone_Start"
global const string SIGNAL_HOPSCOTCH_MONSTER_TARGET_ZONE_STOP = "HopscotchMonsterTargetZone_Stop"
global const string SCRIPT_NAME_HOPSCOTCH_MONSTER_TARGET_ZONE_TRIGGER = "Hopscotch_Monster_Target_Zone_Trigger"











const string SFX_HOPSCOTCH_TARGET_ZONE_PREFIRE_BANNER = "hopscotch_banner_preparingToFireHeatray_1p"
const string SFX_HOPSCOTCH_TARGET_ZONE_FIRING_BANNER = "hopscotch_banner_firingHeatRay_1p"

const string WPOBJECTIVE_SCRIPTNAME_HOPSCOTCH_TARGET_ZONE_CONFIRMED = "Hopscotch_Monster_Target_Zone_Confirmed"
global const string SCRIPT_NAME_HOPSCOTCH_MONSTER_TARGET_ZONE_CONFIRMED_TRIGGER = "Hopscotch_Monster_Target_Zone_Confirmed_Trigger"
const asset HOPSCOTCH_TARGET_ZONE_CONFIRMED_ICON = $""

const asset HOPSCOTCH_MAP_BUBBLE_BLUE = $"rui/hud/minimap/hopscotch_map_bubble"
const asset HOPSCOTCH_MAP_BUBBLE_ORANGE = $"rui/hud/minimap/hopscotch_map_bubble_orange"
const asset HOPSCOTCH_MAP_BUBBLE_RED = $"rui/hud/minimap/hopscotch_map_bubble_red"













struct {
	int targetZoneEnabled = eCachedBool.NOT_CACHED





		array<var> targetZoneMinimapRuis
		array<var> targetZoneFullmapRuis
		table<entity, bool> announcedZones
		HudNotificationQueueItem ornull heatrayAnnouncementItem = null
		vector heatrayPulseColorA = <0, 0, 0>
		vector heatrayPulseColorB = <0, 0, 0>
		vector heatrayIconColor = <1, 1, 1>
		string heatrayText = ""
		bool heatrayOverlayLoop = false

} file

struct {

	float radius 			 = 2000.0

	float iconDistance = 20000
	float iconMinAlphaDistance = 15000
	float iconMaxAlphaDistance = 20000













		float minimapIconScale = 1.25

} tuning

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INIT__________________(){}
#endif

void function Hopscotch_Monster_Target_Zone_Init()
{
	if ( !Hopscotch_Monster_Target_Zone_IsEnabled() )
		return

	RegisterTuningStruct("tuning", "hopscotch_monster_target_zone_")

	Hopscotch_Monster_Target_Zone_RegisterWPObjective()
	Hopscotch_Monster_Target_Zone_RegisterWPObjective_Confirmed()

	
	RegisterSignal( SIGNAL_HOPSCOTCH_MONSTER_TARGET_ZONE_START )
	RegisterSignal( SIGNAL_HOPSCOTCH_MONSTER_TARGET_ZONE_STOP )

	PrecacheScriptString( SCRIPT_NAME_HOPSCOTCH_MONSTER_TARGET_ZONE_TRIGGER )
	PrecacheScriptString( SCRIPT_NAME_HOPSCOTCH_MONSTER_TARGET_ZONE_CONFIRMED_TRIGGER )

	





	




		int idleDurationSeconds = int( Hopscotch_GetIdleDuration() )
		SetMapFeatureItem( 400, Localize( "#HOPSCOTCH_MONSTER_TARGET_ZONE_NAME" ), Localize( "#HOPSCOTCH_MONSTER_TARGET_ZONE_DESC", string( idleDurationSeconds ) ), $"rui/hud/minimap/hopscotch_map_bubble" )

		RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.HOPSCOTCH_MONSTER_TARGET_ZONE,
			MINIMAP_OBJ_AREA_RUI, void function( entity ent, var rui )
				{
					CL_SetupMapRui_Destination_Circle( ent, rui, false, HOPSCOTCH_MAP_BUBBLE_BLUE )
					file.targetZoneMinimapRuis.append( rui )
				},
				FULLMAP_OBJECTIVE_AREA_RUI, void function( entity ent, var rui )
				{
					CL_SetupMapRui_Destination_Circle( ent, rui, true, HOPSCOTCH_MAP_BUBBLE_BLUE )
					file.targetZoneFullmapRuis.append( rui )
				}
			)

		RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.HOPSCOTCH_MONSTER_TARGET_ZONE_CONFIRMED,
			MINIMAP_OBJ_AREA_RUI, void function( entity ent, var rui )
				{
					CL_SetupMapRui_Destination_Circle( ent, rui, false, HOPSCOTCH_MAP_BUBBLE_RED )
				},
				FULLMAP_OBJECTIVE_AREA_RUI, void function( entity ent, var rui )
				{
					CL_SetupMapRui_Destination_Circle( ent, rui, true, HOPSCOTCH_MAP_BUBBLE_RED )
				}
			)

}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________SHARED__________________(){}
#endif

bool function Hopscotch_Monster_Target_Zone_IsEnabled()
{
	if ( file.targetZoneEnabled == eCachedBool.NOT_CACHED )
	{
		bool targetZoneEnabled = false
		if ( GetCurrentPlaylistVarBool( "hopscotch_monster_target_zone_enabled", false ) )
			targetZoneEnabled = true

		file.targetZoneEnabled = targetZoneEnabled ? eCachedBool.TRUE : eCachedBool.FALSE
	}

	return bool( file.targetZoneEnabled )
}

float function Hopscotch_Monster_Target_Zone_GetRadius()
{
	return tuning.radius
}


void function Hopscotch_Monster_Target_Zone_OnGameStateWinnerDetermined()
{



}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________SERVER__________________(){}
#endif







































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________WP_Objective___________________________(){}
#endif

void function Hopscotch_Monster_Target_Zone_RegisterWPObjective()
{
	WPObjective_Settings settings
	settings.scriptName = SCRIPT_NAME_HOPSCOTCH_MONSTER_TARGET_ZONE_TRIGGER

	settings.enumWaypoint = eWaypoint.HOPSCOTCH_TARGET_ZONE
	settings.enumPingType = ePingType.HOPSCOTCH_TARGET_ZONE
	settings.enumCommsAction = eCommsAction.PING_HOPSCOTCH_MONSTER_TARGET_ZONE
	settings.enumMinimapObject_prop_script = eMinimapObject_prop_script.HOPSCOTCH_MONSTER_TARGET_ZONE

	settings.iconInWorld = $""
	settings.iconMap = $""

	settings.worldIconPingDistance 		= tuning.iconDistance
	settings.worldIconMinAlphaDistance 	= tuning.iconMinAlphaDistance
	settings.worldIconMaxAlphaDistance 	= tuning.iconMaxAlphaDistance

	settings.pingText = "#HOPSCOTCH_MONSTER_TARGET_ZONE_NAME"

	WPObjective_Register( settings )
}

void function Hopscotch_Monster_Target_Zone_RegisterWPObjective_Confirmed()
{
	WPObjective_Settings settings
	settings.scriptName = WPOBJECTIVE_SCRIPTNAME_HOPSCOTCH_TARGET_ZONE_CONFIRMED

	settings.enumWaypoint = eWaypoint.HOPSCOTCH_TARGET_ZONE_CONFIRMED
	settings.enumPingType = ePingType.HOPSCOTCH_TARGET_ZONE_CONFIRMED
	settings.enumCommsAction = eCommsAction.PING_HOPSCOTCH_MONSTER_TARGET_ZONE_CONFIRMED
	settings.enumMinimapObject_prop_script = eMinimapObject_prop_script.HOPSCOTCH_MONSTER_TARGET_ZONE_CONFIRMED

	settings.iconInWorld = HOPSCOTCH_TARGET_ZONE_CONFIRMED_ICON
	settings.iconMap = HOPSCOTCH_TARGET_ZONE_CONFIRMED_ICON

	settings.worldIconPingDistance 		= tuning.iconDistance
	settings.worldIconMinAlphaDistance 	= tuning.iconMinAlphaDistance
	settings.worldIconMaxAlphaDistance 	= tuning.iconMaxAlphaDistance

	settings.pingText = "#HOPSCOTCH_MONSTER_TARGET_ZONE_NAME"

	WPObjective_Register( settings )
}













































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CLIENT__________________(){}
#endif


void function Hopscotch_Monster_Heatray_Announcement()
{
	if ( file.heatrayAnnouncementItem != null )
		return

	if ( Hopscotch_GetHeatrayPhase() < eHopscotchHeatrayPhase.PREFIRE )
		return

	if ( GetGlobalNetTime( "PlaneDoorsOpenTime" ) >= Time())
		return

	vector bannerColor = file.heatrayPulseColorA
	vector frameColor = file.heatrayPulseColorA
	CenterAnnouncementItem mainBanner = CenterAnnouncements_CreateNotchedStyle()
	mainBanner.mainText = file.heatrayText != "" ? file.heatrayText : Localize( "#HOPSCOTCH_MONSTER_HEATRAY_ANNOUNCE_PREFIRE" )

	mainBanner.announcementHeight = 72
	mainBanner.leftEndPadding = 40
	mainBanner.rightEndPadding = 40
	mainBanner.scalar = 1.0
	mainBanner.mainTextPixelHeight = 52.0
	mainBanner.backgroundAlpha = 1.0
	mainBanner.paddingTop = 120.0

	entity localPlayer = GetLocalViewPlayer()
	if ( IsValid( localPlayer ) && IsPlayerInPlane( localPlayer ) )
	{
		mainBanner.paddingTop = 60.0
	}

	
	mainBanner.leftCenterMask = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_center"
	mainBanner.rightCenterMask = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_center"
	mainBanner.leftCenterFrame = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_center_stroke"
	mainBanner.rightCenterFrame = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_center_stroke"


	
	mainBanner.rightEndMask = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_center_side"
	mainBanner.rightEndFrame = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_center_side_stroke"
	mainBanner.leftEndMask = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_center_side"
	mainBanner.leftEndFrame = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_center_side_stroke"
	mainBanner.rightTexture = $""
	mainBanner.leftTexture = $""

	
	mainBanner.leftIntensityTexture = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_side"
	mainBanner.leftIntensityTextureFlip = false
	mainBanner.leftIntensityTextureCount = 1
	mainBanner.rightIntensityTexture = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_side"
	mainBanner.rightIntensityTextureFlip = true
	mainBanner.rightIntensityTextureCount = 1

	
	mainBanner.leftIcon = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_icon"
	mainBanner.rightIcon = $"rui/hud/wildcard_huds/hopscotch/hopscotch_firing_banner_icon"
	mainBanner.horizontalImagePadding = 35
	mainBanner.rightIconColor = file.heatrayIconColor
	mainBanner.leftIconColor = file.heatrayIconColor
	mainBanner.frameColor = frameColor
	mainBanner.backgroundColor = bannerColor
	mainBanner.priority = eHudNotificationQueuePriority.HIGH

	
	mainBanner.overlayRuiAsset = $"ui/hopscotch_center_announcement_overlay.rpak"
	mainBanner.overlayRuiArgs = {
		["sweepDuration"] = HudNotificationQueue_CreateRuiArg( "fullSweepDuration", 0.75 ),
		["maskWidth"]     = HudNotificationQueue_CreateRuiArg( "maskWidth", 80.0 ),
		["fillFrac"]      = HudNotificationQueue_CreateRuiArg( "fillFrac", 1.0 ),
		["startDelay"]    = HudNotificationQueue_CreateRuiArg( "startDelay", 0.75 ),
	}

	AnnouncementBuilder builder = CenterAnnouncements_CreateBuilderFromAnnouncementItems( [ mainBanner ] )
	builder.priority = eHudNotificationQueuePriority.HIGH
	builder.duration = 999.0 
	builder.id = "hopscotch_heatray"

	builder.onIntro = void function( HudNotificationQueueItem item ) : ()
	{
		thread Hopscotch_Heatray_Announcement_PulseColor_Thread( item )
	}

	builder.soundAliases = [ (mainBanner.mainText == Localize( "#HOPSCOTCH_MONSTER_HEATRAY_ANNOUNCE_PREFIRE" )) ? SFX_HOPSCOTCH_TARGET_ZONE_PREFIRE_BANNER : SFX_HOPSCOTCH_TARGET_ZONE_FIRING_BANNER ]

	HudNotificationQueueItem item = CenterAnnouncements_QueueBuilder( builder, ePersistenceContext.PLAYER )
	file.heatrayAnnouncementItem = item
}


void function Hopscotch_Monster_Heatray_UpdatePhase( int phase )
{
	var bannerRui = null
	if ( file.heatrayAnnouncementItem != null )
	{
		HudNotificationQueueItem item = expect HudNotificationQueueItem( file.heatrayAnnouncementItem )
		if ( item.nestedRuiInstances.len() > 0)
		{
			bannerRui = item.nestedRuiInstances[0]
		}
	}

	
	if ( phase == eHopscotchHeatrayPhase.IDLE || phase == eHopscotchHeatrayPhase.FIRE )
	{
		Hopscotch_Monster_Heatray_Announcement_Dismiss()
	}

	vector baseLinear = SrgbToLinear( Hopscotch_GetHeatrayPhaseBaseColor( phase ) / 255.0 )
	vector highlightLinear = SrgbToLinear( Hopscotch_GetHeatrayPhaseHighlightColor( phase ) / 255.0 )

	file.heatrayPulseColorA = baseLinear
	file.heatrayPulseColorB = highlightLinear
	file.heatrayIconColor = highlightLinear
	file.heatrayOverlayLoop = false

	switch ( phase )
	{
		case eHopscotchHeatrayPhase.IDLE:
			file.heatrayText = ""
			if ( RuiIsAlive( bannerRui ) )
			{
				RuiSetString( bannerRui, "mainText", "" )
			}
			break

		case eHopscotchHeatrayPhase.PREFIRE:
			file.heatrayText = Localize( "#HOPSCOTCH_MONSTER_HEATRAY_ANNOUNCE_PREFIRE" )
			if ( RuiIsAlive( bannerRui ) )
			{
				RuiSetString( bannerRui, "mainText", "#HOPSCOTCH_MONSTER_HEATRAY_ANNOUNCE_PREFIRE" )
			}
			break

		case eHopscotchHeatrayPhase.FIRE:
			file.heatrayText = Localize( "#HOPSCOTCH_MONSTER_HEATRAY_ANNOUNCE_HEADER" )
			if ( RuiIsAlive( bannerRui ) )
			{
				RuiSetString( bannerRui, "mainText", "#HOPSCOTCH_MONSTER_HEATRAY_ANNOUNCE_HEADER" )
			}
			file.heatrayOverlayLoop = true
			break
	}

	
	for ( int i = file.targetZoneMinimapRuis.len() - 1; i >= 0; i-- )
	{
		if ( !RuiIsAlive( file.targetZoneMinimapRuis[i] ) )
		{
			file.targetZoneMinimapRuis.remove( i )
		}
	}
	for ( int i = file.targetZoneFullmapRuis.len() - 1; i >= 0; i-- )
	{
		if ( !RuiIsAlive( file.targetZoneFullmapRuis[i] ) )
		{
			file.targetZoneFullmapRuis.remove( i )
		}
	}

	
	asset bubbleImage = HOPSCOTCH_MAP_BUBBLE_BLUE
	if ( phase == eHopscotchHeatrayPhase.PREFIRE )
	{
		bubbleImage = HOPSCOTCH_MAP_BUBBLE_ORANGE
	}
	else if ( phase == eHopscotchHeatrayPhase.FIRE )
	{
		bubbleImage = HOPSCOTCH_MAP_BUBBLE_RED
	}

	foreach ( rui in file.targetZoneMinimapRuis )
	{
		RuiSetAsset( rui, "areaImage", bubbleImage )
	}
	foreach ( rui in file.targetZoneFullmapRuis )
	{
		RuiSetAsset( rui, "areaImage", bubbleImage )
	}
}

void function Hopscotch_Heatray_Announcement_PulseColor_Thread( HudNotificationQueueItem item )
{
	Assert( IsNewThread(), "Must be threaded" )

	if ( item.nestedRuiInstances.len() == 0 )
		return

	var bannerRui = item.nestedRuiInstances[0]
	var overlayRui = item.nestedRuiInstances.len() > 1 ? item.nestedRuiInstances[1] : null

	const float PULSE_SPEED_NORMAL = 2.0 
	const float PULSE_SPEED_FIRE = 4.0
	const float OVERLAY_LOOP_SWEEP_DURATION = 0.4
	const float OVERLAY_LOOP_START_DELAY = 0.2
	const float OVERLAY_LOOP_CYCLE_TIME = OVERLAY_LOOP_START_DELAY + OVERLAY_LOOP_SWEEP_DURATION
	const int OVERLAY_LOOP_MAX_REPEATS = 3
	float overlayLastResetTime = Time()
	int overlayLoopCount = 0

	while ( RuiIsAlive( bannerRui ) )
	{
		
		if ( file.heatrayAnnouncementItem != item )
		{
			WaitFrame()
			continue
		}

		float pulseSpeed = file.heatrayOverlayLoop ? PULSE_SPEED_FIRE : PULSE_SPEED_NORMAL
		float t = sin( Time() * pulseSpeed * PI * 2.0 ) * 0.5 + 0.5
		vector color = file.heatrayPulseColorA + ( file.heatrayPulseColorB - file.heatrayPulseColorA ) * t
		RuiSetColorAlpha( bannerRui, "backgroundColor", color, 1.0 )
		RuiSetColorAlpha( bannerRui, "frameColor", color, 1.0 )
		RuiSetColorAlpha( bannerRui, "leftIconColor", file.heatrayIconColor, 1.0 )
		RuiSetColorAlpha( bannerRui, "rightIconColor", file.heatrayIconColor, 1.0 )

		if ( file.heatrayOverlayLoop && overlayRui != null && RuiIsAlive( overlayRui ) && overlayLoopCount < OVERLAY_LOOP_MAX_REPEATS )
		{
			if ( Time() - overlayLastResetTime >= OVERLAY_LOOP_CYCLE_TIME )
			{
				RuiSetGameTime( overlayRui, "startTime", Time() )
				RuiSetFloat( overlayRui, "fullSweepDuration", OVERLAY_LOOP_SWEEP_DURATION )
				RuiSetFloat( overlayRui, "startDelay", OVERLAY_LOOP_START_DELAY )
				overlayLastResetTime = Time()
				overlayLoopCount++
			}
		}

		WaitFrame()
	}
}

void function Hopscotch_Monster_Heatray_Announcement_Dismiss()
{
	if ( file.heatrayAnnouncementItem != null )
	{
		HudNotificationQueueItem item = expect HudNotificationQueueItem( file.heatrayAnnouncementItem )
		item.duration = 0.0 
		item.timeToStartOutro = Time()
		file.heatrayAnnouncementItem = null
	}
}

void function CL_SetupMapRui_Destination_Circle( entity ent, var rui, bool isFullMap, asset circleImage )
{
	RuiSetAsset( rui, "areaImage", circleImage )
	RuiSetImage( rui, "centerImage", $"" )
	RuiSetImage( rui, "clampedImage", EMPTY_ASSET )
	RuiSetFloat( rui, "areaImageAlpha", 1.0 )



	if ( !isFullMap )
	{
		RuiSetBool( rui, "useOverrideColor", true )
		RuiSetColorAlpha( rui, "overrideColor", COLOR_WHITE / 255, 1.0)
	}
	else
	{
		RuiSetColorAlpha( rui, "objColor",  COLOR_WHITE / 255, 1.0 )
	}

	RuiSetFloat( rui, "objectRadius", (tuning.radius / RUI_RADIUS_SCALE) * tuning.minimapIconScale )
}












