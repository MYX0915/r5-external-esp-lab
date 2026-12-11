global function ServerCallback_OVUpdateModelBounds
global function ServerCallback_OVToggle

global function ClientCodeCallback_ResetCamera
global function ClientCodeCallback_ResetModel
global function ClientCodeCallback_SwitchOutsourceEnv
global function ClientCodeCallback_UpdateOutsourceModel
global function ClientCodeCallback_SetAxisLockedFlags
global function ClientCodeCallback_UpdateMousePos
global function ClientCodeCallback_InputMouseScrolled
global function ClientCodeCallback_ToggleModelInShadow
global function ClientCodeCallback_ToggleOutsourceCubemapSpheres
global function ClientCodeCallback_ToggleCharacterSelectMenu
global function ClientCodeCallback_ToggleOutsourceGladCard
global function ClientCodeCallback_LockCameraToBone
global function ClientCodeCallback_UpdateOutsourceKitModel
global function ClientCodeCallback_ToggleOutsourceHideLegendSkin
global function ClientCodeCallback_OVAddModel
global function ClientCodeCallback_OVRemoveModel
global function ClientCodeCallback_OVSetActiveModel
global function ClientCodeCallback_OVSetModelSelected
global function ClientCodeCallback_OVSetModelVisible
global function ClientCodeCallback_OVSetModelTransform
global function ClientCodeCallback_OVSetModelScale
global function ClientCodeCallback_OVSetGladCardStance

#if ( DEV && !HEADLESS_PROG )
enum eArtViewerMouseMode
{
	NONE,
	MOVE,
	ROTATE,
	ZOOM,
}

global function OutsourceViewer_IsActive

global function DEV_OutsourceViewer_GetCameraEntity
global function DEV_OutsourceViewer_GetCameraSerializationString
global function DEV_OutsourceViewer_SetCameraData
global function DEV_OutsourceViewer_SetAsset

const string OUTSOURCE_VIEWER_NODES_SCRIPT_NAME = "Outsource_Viewer_Node"
const string OUTSOURCE_INFO_TARGET_CLASS_NAME = "info_target_clientside"

const int AXIS_LOCKED_X	= ( 1 << 0 )
const int AXIS_LOCKED_Y	= ( 1 << 1 )

const float SUN_PITCH = 30.0

const vector WEAPON_FOCUS_OFFSET = < 0.0, 0.0, 3.0 >
const vector CHARACTER_FOCUS_OFFSET = < 0, 0, 20.0 >

const vector WEAPON_ROTATION_OFFSET = < 0.0, -90.0, 0.0 >
const vector CHARM_ROTATION_OFFSET = < 0.0, -90.0, 0.0 >

const float VIEWER_CHARM_SIZE = 10.0

const float STICK_DEADZONE = 0.1
const float STICK_ROTATE_SPEED = 2.0
const float STICK_MOVE_SPEED = 13.5

const float MOUSE_MOVE_SPEED = 0.1
const float MOUSE_ZOOM_SPEED = 0.04

const float MAX_TURN_SPEED = 270.0

const float BOUNDING_BOX_HEIGHT = 140
const float BOUNDING_BOX_RADIUS = 19600

const float MAX_DIST_FROM_FOCUS = 1200.0

const float CHARACTER_BASE_ZOOM = 120
const float WEAPON_BASE_ZOOM = 60
const float CHARM_BASE_ZOOM = 42

const float MODEL_FADE_DIST = 9999999

const float halfPi = PI / 2.0


const int RUI_NAME_PLATE_WIDTH = 262
const int RUI_NAME_PLATE_HEIGHT = 110

const asset BACKGROUND_GEO_MODEL = $"mdl/levels_terrain/mp_lobby/mp_character_select_geo.rmdl" 
const asset BACKGROUND_SMOKE_MODEL = $"mdl/levels_terrain/mp_lobby/mp_character_select_smoke.rmdl" 
const asset LIGHT_RIG_MDL = $"mdl/empty/lights/empty_lights.rmdl"
const asset CHARACTER_SELECT_VIGNETTE = $"rui/menu/common/menu_vignette"

const string CAMERA_ENT_NAME = "target_char_sel_camera_new"
const string CHARACTER_ENT_NAME = "target_char_sel_pilot_new"
const string BACKGROUND_ENT_NAME = "target_char_sel_bg_new"

const string LIGHT_KEY_NAME = "char_sel_light_key"
const string LIGHT_FILL_NAME = "char_sel_light_fill"
const string LIGHT_RIML_NAME = "char_sel_light_rim_l"
const string LIGHT_RIMR_NAME = "char_sel_light_rim_r"

const float CHARACTER_SELECT_CAMERA_FOV = 35.5

struct spawnNode
{
	vector pos
	vector ang
}

struct {
	bool characterSelectMenuInitialized

	entity backgroundModelGeo
	entity backgroundModelSmoke
	var backgroundRuiTopo
	var backgroundRui
	var scrollingBGRui
	var vignetteRui

	entity lightRigModel
	entity keyLight
	entity fillLight
	entity rimLightL
	entity rimLightR

	entity camera
	entity modelNode

	vector restoreViewModelPos
	vector restoreViewModelAng
	int restoreViewModelNode

	
	
	
	int focusedInstId = -1
} characterSelectMenu





struct ArtViewerModelInstance
{
	int id = -1
	bool isGeneric = false 

	bool visible = true

	entity viewerModel
	entity viewerCharmModel
	entity modelMover
	vector modelMoverRealOrigin

	
	
	entity kitModel
	asset currentKitModelAsset = $""
	
	
	string currentKitBodygroup = ""
	int currentKitBodygroupModel = 0

	
	
	bool hideLegendSkin = false

	bool useWorldModel = false
	int currentAssetType = eAssetType.ASSETTYPE_CHARACTER
	int currentAsset = 0
	int currentAssetSkin = 0
	int currentCharm = 0

	table<string, vector> modelBounds = { mins = <0, 0, 0>, maxs = <0, 0, 0> }
	bool hasCurrentModelBounds = false
	
	
	int boundsRequestToken = 0

	float[2] rotationDelta		= [0, 0]
	float[2] rotationVel		= [0, 0]
	float[2] movementDelta		= [0, 0]

	
	
	
	bool scaleEnabled = false
	float scale = 1.0
}

struct {
	bool outsourceViewerRunning = false

	
	
	
	
	array<ArtViewerModelInstance> models
	array<int> selectedIds
	int activeId = -1

	array<ItemFlavor> availableAssets
	array<ItemFlavor> availableAssetSkins
	array<ItemFlavor> availableCharms

	bool modelSelectionBoundsVisible = false

	int mouseMode = eArtViewerMouseMode.NONE
	int axisLockedFlags = 0

	float screenWidth = 1920 
	float screenHeight = 1080 
	float[2] previousMousePos	= [0, 0]
	float[2] mouseDelta			= [0, 0]

	array<spawnNode> spawnNodes
	int currentNode = 0
	int previousNode = 0

	bool shouldBeInShadow = false

	NestedGladiatorCardHandle& nestedGCHandle
	var gladCardRui

	
	
	
	
	int gladCardStanceSelection = 0
	ItemFlavor ornull gladCardStanceChar = null

	entity viewerCameraEntity
	float viewerCameraFOV
	entity cubemapSpheres

	
	
	
	
	bool cameraLockedToBone = false
	entity boneAnchorMover
	vector cameraLockRestoreOrigin
	vector cameraLockRestoreAngles

	float mouseWheelNewValue
	float mouseWheelLastValue

	bool showCharacterSelectMenu = false
	bool shouldResetCameraOnModelUpdate = true
	float maxZoomIncrement_Mouse = 60.0
	float maxZoomIncrement_Controller = 20.0
	float lastZoomVal = 0.0
	float maxZoomAmount
	vector zoomTrackStartPos
	vector zoomTrackEndPos
	vector zoomNormVec
} file

bool function OutsourceViewer_IsActive()
{
	return file.outsourceViewerRunning
}




ArtViewerModelInstance function OV_GetActiveInstance()
{
	foreach ( inst in file.models )
	{
		if ( inst.id == file.activeId )
			return inst
	}

	Assert( file.models.len() > 0, "OV_GetActiveInstance called with no model instances" )
	return file.models[0]
}



ArtViewerModelInstance ornull function OV_FindInstanceById( int id )
{
	foreach ( inst in file.models )
	{
		if ( inst.id == id )
			return inst
	}
	return null
}





ArtViewerModelInstance function OV_CreateInstance( int id )
{
	ArtViewerModelInstance inst
	inst.id = id
	file.models.append( inst )
	return inst
}

void function InitCharacterSelectMenu()
{
	if ( characterSelectMenu.characterSelectMenuInitialized )
		return

	entity cameraNode = GetEntByScriptName( CAMERA_ENT_NAME )
	vector cameraOrigin = cameraNode.GetOrigin()


	characterSelectMenu.camera = CreateClientSidePointCamera( cameraOrigin, cameraNode.GetAngles() + <0, 8.751, 0>, CHARACTER_SELECT_CAMERA_FOV )




	characterSelectMenu.modelNode = GetEntByScriptName( CHARACTER_ENT_NAME )

	if ( IsValid( characterSelectMenu.backgroundModelGeo ) )
		characterSelectMenu.backgroundModelGeo.Destroy()

	entity backgroundNode = GetEntByScriptName( BACKGROUND_ENT_NAME )
	vector backgroundNodeOffsetOrigin = backgroundNode.GetOrigin() -< 37.5, -7, 24>
	vector backgroundNodeOffsetAngles = backgroundNode.GetAngles()

	backgroundNodeOffsetAngles += <0, 8.751, 0>


	characterSelectMenu.backgroundModelGeo = CreateClientSidePropDynamic( backgroundNodeOffsetOrigin, backgroundNodeOffsetAngles, BACKGROUND_GEO_MODEL )
	characterSelectMenu.backgroundModelGeo.kv.solid = 0
	characterSelectMenu.backgroundModelGeo.kv.disableshadows = 1
	characterSelectMenu.backgroundModelGeo.kv.fadedist = -1
	characterSelectMenu.backgroundModelGeo.MakeSafeForUIScriptHack()

	if ( IsValid( characterSelectMenu.backgroundModelSmoke ) )
		characterSelectMenu.backgroundModelSmoke.Destroy()

	characterSelectMenu.backgroundModelSmoke = CreateClientSidePropDynamic( backgroundNodeOffsetOrigin, backgroundNodeOffsetAngles, BACKGROUND_SMOKE_MODEL )
	characterSelectMenu.backgroundModelSmoke.kv.solid = 0
	characterSelectMenu.backgroundModelSmoke.kv.disableshadows = 1
	characterSelectMenu.backgroundModelSmoke.kv.fadedist = -1
	characterSelectMenu.backgroundModelSmoke.MakeSafeForUIScriptHack()

	characterSelectMenu.lightRigModel = CreateClientSidePropDynamic( backgroundNode.GetOrigin(), backgroundNodeOffsetAngles, LIGHT_RIG_MDL )
	characterSelectMenu.lightRigModel.MakeSafeForUIScriptHack()
	characterSelectMenu.lightRigModel.SetParent( backgroundNode )
	characterSelectMenu.lightRigModel.Hide()

	characterSelectMenu.keyLight = GetEntByScriptName( LIGHT_KEY_NAME )
	characterSelectMenu.keyLight.SetTweakLightRealtimeShadows( true )
	characterSelectMenu.keyLight.SetTweakLightUpdateShadowsEveryFrame( true )

	characterSelectMenu.fillLight = GetEntByScriptName( LIGHT_FILL_NAME )
	characterSelectMenu.fillLight.SetTweakLightRealtimeShadows( true )
	characterSelectMenu.fillLight.SetTweakLightUpdateShadowsEveryFrame( true )

	characterSelectMenu.rimLightL = GetEntByScriptName( LIGHT_RIML_NAME )
	characterSelectMenu.rimLightL.SetTweakLightRealtimeShadows( true )
	characterSelectMenu.rimLightL.SetTweakLightUpdateShadowsEveryFrame( true )

	characterSelectMenu.rimLightR = GetEntByScriptName( LIGHT_RIMR_NAME )
	characterSelectMenu.rimLightR.SetTweakLightRealtimeShadows( true )
	characterSelectMenu.rimLightR.SetTweakLightUpdateShadowsEveryFrame( true )

	
	vector backgroundRuiOrigin = cameraOrigin + ( cameraNode.GetForwardVector() * 200 )

	vector backgroundRuiAngles = characterSelectMenu.modelNode.GetAngles() + <0, -8.751, 0>




	characterSelectMenu.backgroundRuiTopo = CreateRUITopology_Worldspace( backgroundRuiOrigin, backgroundRuiAngles * -1, RUI_NAME_PLATE_WIDTH, RUI_NAME_PLATE_HEIGHT )

	characterSelectMenu.scrollingBGRui = RuiCreate( $"ui/character_select_scrolling_bg.rpak", characterSelectMenu.backgroundRuiTopo, RUI_DRAW_WORLD, 0 )
	characterSelectMenu.backgroundRui = CreateFullscreenRui( $"ui/character_select_class_name_plate.rpak", 300 )




	characterSelectMenu.vignetteRui = RuiCreate( $"ui/basic_image.rpak", clGlobal.topoFullScreen, RUI_DRAW_HUD, MINIMAP_Z_BASE )
	RuiSetImage( characterSelectMenu.vignetteRui, "basicImage", CHARACTER_SELECT_VIGNETTE )
	RuiSetVisible( characterSelectMenu.vignetteRui, false )

	characterSelectMenu.characterSelectMenuInitialized = true
}

void function DestroyCharacterSelectMenu()
{
	if ( IsValid( characterSelectMenu.backgroundModelGeo ) )
		characterSelectMenu.backgroundModelGeo.Destroy()
	if ( IsValid( characterSelectMenu.backgroundModelSmoke ) )
		characterSelectMenu.backgroundModelSmoke.Destroy()
	if ( IsValid( characterSelectMenu.lightRigModel ) )
		characterSelectMenu.lightRigModel.Destroy()
	if ( IsValid( characterSelectMenu.camera ) )
		characterSelectMenu.camera.Destroy()

	if ( characterSelectMenu.backgroundRuiTopo != null )
	{
		RuiTopology_Destroy( characterSelectMenu.backgroundRuiTopo )
		characterSelectMenu.backgroundRuiTopo = null
	}
	if ( characterSelectMenu.backgroundRui != null )
	{
		RuiDestroyIfAlive( characterSelectMenu.backgroundRui )
		characterSelectMenu.backgroundRui = null
	}
	if ( characterSelectMenu.scrollingBGRui != null )
	{
		RuiDestroyIfAlive( characterSelectMenu.scrollingBGRui )
		characterSelectMenu.scrollingBGRui = null
	}
	if ( characterSelectMenu.vignetteRui != null )
	{
		RuiDestroyIfAlive( characterSelectMenu.vignetteRui )
		characterSelectMenu.vignetteRui = null
	}

	characterSelectMenu.characterSelectMenuInitialized = false
}

void function UpdateCharacterSelectLightingAndBackground( ItemFlavor characterSkin )
{
	ItemFlavor character = CharacterSkin_GetCharacterFlavor( characterSkin )

	
	int backgroundSkinIndex = CharacterClass_GetMenuBackgroundSkinIndex( character )
	if ( IsValid( characterSelectMenu.backgroundModelGeo ) )
		characterSelectMenu.backgroundModelGeo.SetSkin( backgroundSkinIndex )

	
	int smokeSkinIndex = CharacterClass_GetMenuSmokeSkinIndex( character )
	if ( IsValid( characterSelectMenu.backgroundModelSmoke ) )
		characterSelectMenu.backgroundModelSmoke.SetSkin( smokeSkinIndex )

	LightData lightData
	bool hasCustomLights = false
	if ( CharacterSkin_HasCustomCharacterSelect( characterSkin ) )
	{
		ItemFlavor characterSelect = CharacterSkin_GetCustomSelect( characterSkin )
		if ( CharacterSelect_HasMenuCustomLighting( characterSelect ) )
		{
			lightData = CharacterSelect_GetMenuCustomLightData( characterSelect )
			hasCustomLights = true
		}
	}

	if ( !hasCustomLights )
	{
		lightData = CharacterClass_GetMenuLightData( character )
	}

	characterSelectMenu.keyLight.SetTweakLightColor( lightData.key_color )
	characterSelectMenu.keyLight.SetTweakLightBrightness( lightData.key_brightness )
	characterSelectMenu.keyLight.SetTweakLightCone( lightData.key_cone )
	characterSelectMenu.keyLight.SetTweakLightInnerCone ( lightData.key_innercone )
	characterSelectMenu.keyLight.SetTweakLightDistance( lightData.key_distance )
	characterSelectMenu.keyLight.SetTweakLightHalfBrightFrac( lightData.key_halfbrightfrac )
	characterSelectMenu.keyLight.SetTweakLightSpecIntensity( lightData.key_specint )
	characterSelectMenu.keyLight.SetTweakLightPBRFalloff( lightData.key_pbrfalloff )
	characterSelectMenu.keyLight.SetTweakLightRealtimeShadows( lightData.key_castshadows )
	characterSelectMenu.fillLight.SetTweakLightColor( lightData.fill_color )
	characterSelectMenu.fillLight.SetTweakLightBrightness( lightData.fill_brightness )
	characterSelectMenu.fillLight.SetTweakLightCone( lightData.fill_cone )
	characterSelectMenu.fillLight.SetTweakLightInnerCone ( lightData.fill_innercone )
	characterSelectMenu.fillLight.SetTweakLightDistance( lightData.fill_distance )
	characterSelectMenu.fillLight.SetTweakLightHalfBrightFrac( lightData.fill_halfbrightfrac )
	characterSelectMenu.fillLight.SetTweakLightSpecIntensity( lightData.fill_specint )
	characterSelectMenu.fillLight.SetTweakLightPBRFalloff( lightData.fill_pbrfalloff )
	characterSelectMenu.fillLight.SetTweakLightRealtimeShadows( lightData.fill_castshadows )
	characterSelectMenu.rimLightL.SetTweakLightColor( lightData.rimL_color )
	characterSelectMenu.rimLightL.SetTweakLightBrightness( lightData.rimL_brightness )
	characterSelectMenu.rimLightL.SetTweakLightCone( lightData.rimL_cone )
	characterSelectMenu.rimLightL.SetTweakLightInnerCone ( lightData.rimL_innercone )
	characterSelectMenu.rimLightL.SetTweakLightDistance( lightData.rimL_distance )
	characterSelectMenu.rimLightL.SetTweakLightHalfBrightFrac( lightData.rimL_halfbrightfrac )
	characterSelectMenu.rimLightL.SetTweakLightSpecIntensity( lightData.rimL_specint )
	characterSelectMenu.rimLightL.SetTweakLightPBRFalloff( lightData.rimL_pbrfalloff )
	characterSelectMenu.rimLightL.SetTweakLightRealtimeShadows( lightData.rimL_castshadows )
	characterSelectMenu.rimLightR.SetTweakLightColor( lightData.rimR_color )
	characterSelectMenu.rimLightR.SetTweakLightBrightness( lightData.rimR_brightness )
	characterSelectMenu.rimLightR.SetTweakLightCone( lightData.rimR_cone )
	characterSelectMenu.rimLightR.SetTweakLightInnerCone ( lightData.rimR_innercone )
	characterSelectMenu.rimLightR.SetTweakLightDistance( lightData.rimR_distance )
	characterSelectMenu.rimLightR.SetTweakLightHalfBrightFrac( lightData.rimR_halfbrightfrac )
	characterSelectMenu.rimLightR.SetTweakLightSpecIntensity( lightData.rimR_specint )
	characterSelectMenu.rimLightR.SetTweakLightPBRFalloff( lightData.rimR_pbrfalloff )
	characterSelectMenu.rimLightR.SetTweakLightRealtimeShadows( lightData.rimR_castshadows )

	characterSelectMenu.lightRigModel.Anim_Play( lightData.animSeq )
	int attachIdx_fill = characterSelectMenu.lightRigModel.LookupAttachment( "LIGHT_1" )
	int attachIdx_rimL = characterSelectMenu.lightRigModel.LookupAttachment( "LIGHT_2" )
	int attachIdx_rimR = characterSelectMenu.lightRigModel.LookupAttachment( "LIGHT_3" )
	int attachIdx_key = characterSelectMenu.lightRigModel.LookupAttachment( "LIGHT_4" )

	characterSelectMenu.fillLight.SetTweakLightOrigin( characterSelectMenu.lightRigModel.GetAttachmentOrigin( attachIdx_fill ) )
	characterSelectMenu.fillLight.SetTweakLightAngles( characterSelectMenu.lightRigModel.GetAttachmentAngles( attachIdx_fill ) )

	characterSelectMenu.rimLightL.SetTweakLightOrigin( characterSelectMenu.lightRigModel.GetAttachmentOrigin( attachIdx_rimL ) )
	characterSelectMenu.rimLightL.SetTweakLightAngles( characterSelectMenu.lightRigModel.GetAttachmentAngles( attachIdx_rimL ) )

	characterSelectMenu.rimLightR.SetTweakLightOrigin( characterSelectMenu.lightRigModel.GetAttachmentOrigin( attachIdx_rimR ) )
	characterSelectMenu.rimLightR.SetTweakLightAngles( characterSelectMenu.lightRigModel.GetAttachmentAngles( attachIdx_rimR ) )

	characterSelectMenu.keyLight.SetTweakLightOrigin( characterSelectMenu.lightRigModel.GetAttachmentOrigin( attachIdx_key ) )
	characterSelectMenu.keyLight.SetTweakLightAngles( characterSelectMenu.lightRigModel.GetAttachmentAngles( attachIdx_key ) )

	Chroma_SetBaseLayer( CHROMALOOP_SMOKE, CHROMATRANS_VERTICAL, CharacterClass_GetChromaGradient( character ), 0.5 )


	RuiSetString( characterSelectMenu.scrollingBGRui, "nameString", Localize( ItemFlavor_GetLongName( character ) ) )
	RuiSetString( characterSelectMenu.scrollingBGRui, "footnoteString", Localize( ItemFlavor_GetShortDescription( character ) ) )




}

void function InitViewerGladiatorCard()
{
	file.gladCardRui = CreateFullscreenRui( $"ui/spectator_card.rpak", RUI_SORT_GLADCARD )
	file.nestedGCHandle = CreateNestedGladiatorCard( file.gladCardRui, "cardFrontFace", eGladCardDisplaySituation.GAME_INTRO_MY_SQUAD_ANIMATED, eGladCardPresentation.FULL_BOX )
	ChangeNestedGladiatorCardOwner( file.nestedGCHandle, LocalClientEHI() )
	RuiSetVisible( file.gladCardRui, false )
}

void function DestroyViewerGladiatorCard()
{
	
	
	DEV_GladiatorCards_ToggleForceMoving( false )

	CleanupNestedGladiatorCard( file.nestedGCHandle )
	RuiDestroyIfAlive( file.gladCardRui )
}

void function RefreshAssetItemFlavorsForType( int type )
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()

	file.availableAssets.clear()
	if ( IsValidItemFlavorType( type, eValidation.ASSERT ) )
		file.availableAssets = clone GetAllItemFlavorsOfType( type )

	
	
	
	
	
	
	
	
	
	bool pinFirst = ( type == eItemType.weapon_charm && file.availableAssets.len() > 0 )
	ItemFlavor ornull pinnedFirst = null
	if ( pinFirst )
	{
		pinnedFirst = file.availableAssets[0]
		file.availableAssets.remove( 0 )
	}

	file.availableAssets.sort( int function( ItemFlavor a, ItemFlavor b ) {
		string an = Localize( ItemFlavor_GetLongName( a ) ).tolower()
		string bn = Localize( ItemFlavor_GetLongName( b ) ).tolower()
		if ( an < bn )
			return -1
		if ( an > bn )
			return 1
		return 0
	} )

	if ( pinFirst )
		file.availableAssets.insert( 0, expect ItemFlavor( pinnedFirst ) )

	Assert( file.availableAssets.len() > 0 )
	if ( file.availableAssets.len() == 0 )
	{
		Warning( "Art Viewer - No item flavors found on refresh for type %i.", type )
		inst.currentAsset = 0
	}
	else if ( inst.currentAsset >= file.availableAssets.len() )
	{
		Warning( "Art Viewer - Current asset index out of bounds (current: %i, max: %i), setting to 0.", inst.currentAsset, file.availableAssets.len() )
		inst.currentAsset = 0
	}

	array< string > availableAssetNames
	foreach ( assetFlavor in file.availableAssets )
	{
		string assetName = Localize( ItemFlavor_GetLongName( assetFlavor ) )

		if ( type == eItemType.weapon_charm )
		{
			string grxRef = GetGlobalSettingsString( ItemFlavor_GetAsset( assetFlavor ), "grxRef" )
			availableAssetNames.append( assetName + " (" + grxRef + ")" )
		}
		else
		{
			availableAssetNames.append( assetName )
		}
	}

	UpdateOVAssetUI( ARTVIEWER_PROPERTIES_ASSET, availableAssetNames, inst.currentAsset )

	if ( inst.currentAssetType == eAssetType.ASSETTYPE_WEAPON )
		UpdateCurrentWeaponClassname();
}

void function RefreshSkinItemFlavorsForCurrentAsset()
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()

	file.availableAssetSkins.clear()
	if ( file.availableAssets.len() > 0 ) 
	{
		ItemFlavor currentAsset = file.availableAssets[ inst.currentAsset ]
		int type = ItemFlavor_GetType( currentAsset )
		if ( IsValidItemFlavorType( type, eValidation.ASSERT ) )
		{
			switch ( ItemFlavor_GetType( currentAsset ) )
			{
				case eItemType.character:
					file.availableAssetSkins = clone GetValidItemFlavorsForLoadoutSlot( Loadout_CharacterSkin( currentAsset ) )
					break
				case eItemType.loot_main_weapon:
					file.availableAssetSkins = clone GetValidItemFlavorsForLoadoutSlot( Loadout_WeaponSkin( currentAsset ) )
					break
				default:
					Warning( "Art Viewer - Unhandled flavor type" )
			}
		}

		if ( file.availableAssetSkins.len() > 0 )
		{
			if ( inst.currentAssetSkin >= file.availableAssetSkins.len() )
			{
				Warning( "Art Viewer - Current skin index out of bounds (current: %i, max: %i), setting to 0.", inst.currentAssetSkin, file.availableAssetSkins.len() )
				inst.currentAssetSkin = 0
			}
			file.availableAssetSkins.remove( 0 ) 
		}
		else
		{
			Warning( "Art Viewer - No skins found for %s on refresh.", ItemFlavor_GetLongName( currentAsset ) )
			inst.currentAssetSkin = 0
		}
	}

	array< OutsourceViewer_SkinDetails > currentAssetSkinNamesAndTiers
	foreach ( skinFlavor in file.availableAssetSkins )
	{
		OutsourceViewer_SkinDetails skinDetails
		skinDetails.skinName = Localize( ItemFlavor_GetLongName( skinFlavor ) )
		skinDetails.skinAssetName = ItemFlavor_GetAsset( skinFlavor )
		skinDetails.skinTier = ItemFlavor_GetQuality( skinFlavor, 0 )

		if ( skinDetails.skinName == "" )
			skinDetails.skinName = "\"" + GetGlobalSettingsString( skinDetails.skinAssetName, "skinName" ) + "\""

		if ( ItemFlavor_GetGRXMode( skinFlavor ) != eItemFlavorGRXMode.NONE )
			skinDetails.skinName += " (" + ItemFlavor_GetGRXAlias( skinFlavor ) + ")"

		currentAssetSkinNamesAndTiers.append( skinDetails )
	}

	UpdateOVAssetUI( ARTVIEWER_PROPERTIES_SKIN, currentAssetSkinNamesAndTiers, inst.currentAssetSkin )
}

void function RefreshCharmItemFlavors()
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()

	file.availableCharms.clear()
	file.availableCharms = clone GetAllItemFlavorsOfType( eItemType.weapon_charm )

	
	
	
	
	
	
	bool pinFirst = ( file.availableCharms.len() > 0 )
	ItemFlavor ornull pinnedFirst = null
	if ( pinFirst )
	{
		pinnedFirst = file.availableCharms[0]
		file.availableCharms.remove( 0 )
	}

	file.availableCharms.sort( int function( ItemFlavor a, ItemFlavor b ) {
		string an = Localize( ItemFlavor_GetLongName( a ) ).tolower()
		string bn = Localize( ItemFlavor_GetLongName( b ) ).tolower()
		if ( an < bn )
			return -1
		if ( an > bn )
			return 1
		return 0
	} )

	if ( pinFirst )
		file.availableCharms.insert( 0, expect ItemFlavor( pinnedFirst ) )

	Assert( file.availableCharms.len() > 0 )
	if ( file.availableCharms.len() == 0 )
	{
		Warning( "Art Viewer - No charms found on item flavor refresh." )
		inst.currentCharm = 0
	}
	else if ( inst.currentCharm >= file.availableCharms.len() )
	{
		Warning( "Art Viewer - Current charm index out of bounds (current: %i, max: %i), setting to 0.", inst.currentCharm, file.availableCharms.len() )
		inst.currentCharm = 0
	}

	array< string > availableCharmNames
	foreach ( charmFlavor in file.availableCharms )
	{
		string grxRef = GetGlobalSettingsString( ItemFlavor_GetAsset( charmFlavor ), "grxRef" )
		string charmName = Localize( ItemFlavor_GetLongName( charmFlavor ) )
		availableCharmNames.append( charmName + " (" + grxRef + ")" )
	}

	UpdateOVAssetUI( ARTVIEWER_PROPERTIES_CHARM, availableCharmNames, inst.currentCharm )
}

void function RefreshAssetItemFlavors()
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()

	switch ( inst.currentAssetType )
	{
		case eAssetType.ASSETTYPE_CHARACTER:
			RefreshAssetItemFlavorsForType( eItemType.character )
			RefreshSkinItemFlavorsForCurrentAsset()
			break
		case eAssetType.ASSETTYPE_WEAPON:
			RefreshAssetItemFlavorsForType( eItemType.loot_main_weapon )
			RefreshSkinItemFlavorsForCurrentAsset()
			RefreshCharmItemFlavors()
			break
		case eAssetType.ASSETTYPE_CHARM:
			inst.currentAsset = inst.currentCharm 
			RefreshAssetItemFlavorsForType( eItemType.weapon_charm )
			break
		default:
			Warning( "Art Viewer - Unknown asset type: ", inst.currentAssetType  )
			break
	}
}

void function ShowModelSectionBounds()
{
	while ( file.modelSelectionBoundsVisible )
	{
		ArtViewerModelInstance inst = OV_GetActiveInstance()

		vector mins = inst.modelBounds.mins
		vector maxs = inst.modelBounds.maxs

		int r = 160
		int g = 160
		int b = 0
		DrawAngledBox( inst.viewerModel.GetOrigin(), inst.viewerModel.GetAngles(), mins, maxs, <r, g, b>, true, 0.02 )

		vector originMin = < -0.1, -0.1, -0.1 >
		vector originMax = < 0.1, 0.1, 0.1 >
		DrawAngledBox( inst.viewerModel.GetOrigin(), inst.viewerModel.GetAngles(), originMin, originMax, COLOR_RED, true, 0.02 )

		DrawAngledBox( ArtViewer_GetEntityOrigin( inst ), inst.modelMover.GetAngles(), originMin, originMax, COLOR_GREEN, true, 0.02 )
		wait( 0.0 )
	}
}

void function ToggleModelSelectionBounds()
{
	file.modelSelectionBoundsVisible = !file.modelSelectionBoundsVisible
	if ( file.modelSelectionBoundsVisible )
		thread ShowModelSectionBounds()
}

void function SetupCamZoom( bool calcStartingZoom )
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()

	float baseZoom = 120
	vector focusOffset = < 0, 0, 0 >
	switch ( inst.currentAssetType )
	{
		case eAssetType.ASSETTYPE_WEAPON:
			focusOffset = WEAPON_FOCUS_OFFSET
			baseZoom = WEAPON_BASE_ZOOM
			break
		case eAssetType.ASSETTYPE_CHARACTER:
			focusOffset = CHARACTER_FOCUS_OFFSET
			baseZoom = CHARACTER_BASE_ZOOM
			break
		case eAssetType.ASSETTYPE_CHARM:
			baseZoom = CHARM_BASE_ZOOM
			break
	}

	
	
	
	
	if ( !OVIsAutomatedRenderingActive() )
		focusOffset = < 0, 0, 0 >

	spawnNode currentNode	= file.spawnNodes[ file.currentNode ]
	vector forward			= AnglesToForward( currentNode.ang )
	file.zoomTrackEndPos	= OffsetPointRelativeToVector( currentNode.pos, <0, -MAX_DIST_FROM_FOCUS, 0>, forward )
	file.zoomTrackStartPos	= currentNode.pos + focusOffset
	file.zoomNormVec		= Normalize( file.zoomTrackStartPos - file.zoomTrackEndPos )

	TraceResults traceResult = TraceLine( file.zoomTrackStartPos, file.zoomTrackEndPos, [], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
	float tracedZoomLimit	 = Distance( file.zoomTrackStartPos, traceResult.endPos )
	file.maxZoomAmount = Distance( file.zoomTrackStartPos, file.zoomTrackEndPos )
	file.maxZoomAmount = tracedZoomLimit < file.maxZoomAmount ? tracedZoomLimit : file.maxZoomAmount

	if ( calcStartingZoom )
	{
		float zoomAmount
		if ( inst.hasCurrentModelBounds )
		{
			float halfModelBoundsHeight = GetCurrentModelHeight() / 2.0
			float halfModelBoundsWidth = GetCurrentModelWidth() / 2.0

			float horizontalFOV = DegToRad( file.viewerCameraFOV )
			float hwRatio =  file.screenHeight / file.screenWidth

			float topPlanAng = atan( tan( horizontalFOV / 2.0 ) * hwRatio )
			float topPlanToModelBoundsAng = halfPi - topPlanAng
			float zoomDistFromBoundsHeight = ( ( halfModelBoundsHeight * sin( topPlanToModelBoundsAng ) ) / sin( topPlanAng ) )

			float leftPlanAng = ( horizontalFOV / 2.0 )
			float leftPlanToModelBoundsAng = halfPi - leftPlanAng
			float zoomDistFromBoundsWidth = ( ( halfModelBoundsWidth * sin( leftPlanToModelBoundsAng ) ) / sin( leftPlanAng ) )

			float zoomDistFromBounds = zoomDistFromBoundsHeight > zoomDistFromBoundsWidth ? zoomDistFromBoundsHeight : zoomDistFromBoundsWidth
			zoomAmount = zoomDistFromBounds + ( GetCurrentModelDepth() / 2 )
			zoomAmount += zoomDistFromBounds / 10.0 
		}
		else
		{
			zoomAmount = baseZoom
		}

		vector dest = file.zoomTrackStartPos - ( file.zoomNormVec * zoomAmount )
		file.viewerCameraEntity.SetOrigin( dest )
		file.lastZoomVal = zoomAmount
	}
	else
	{
		file.lastZoomVal = min( file.lastZoomVal, file.maxZoomAmount )

		vector dest = file.zoomTrackStartPos - ( file.zoomNormVec * file.lastZoomVal )
		file.viewerCameraEntity.SetOrigin( dest )
	}
}

void function ArtViewer_SetCameraZoomPos()
{
	float newIncrement = 0.0

	if ( IsControllerModeActive() )
	{
		float stickLTriggerRaw         = clamp( InputGetAxis( ANALOG_L_TRIGGER ), -1.0, 1.0 )
		float stickLTriggerRemappedAbs = ( fabs( stickLTriggerRaw ) < STICK_DEADZONE ) ? 0.0 : ( ( fabs( stickLTriggerRaw ) - STICK_DEADZONE ) / ( 1.0 - STICK_DEADZONE ) )
		float stickLTrigger            = EaseIn( stickLTriggerRemappedAbs ) * ( stickLTriggerRaw < 0.0 ? -1.0 : 1.0 )

		float stickRTriggerRaw         = clamp( InputGetAxis( ANALOG_R_TRIGGER ), -1.0, 1.0 )
		float stickRTriggerRemappedAbs = ( fabs( stickRTriggerRaw ) < STICK_DEADZONE ) ? 0.0 : ( ( fabs( stickRTriggerRaw ) - STICK_DEADZONE ) / ( 1.0 - STICK_DEADZONE ) )
		float stickRTrigger            = EaseIn( stickRTriggerRemappedAbs ) * ( stickRTriggerRaw < 0.0 ? -1.0 : 1.0 )

		float normalizedTriggerInput = 0.0
		if ( stickLTrigger > 0.0 )
			normalizedTriggerInput = stickLTrigger
		else if ( stickRTrigger > 0.0 )
			normalizedTriggerInput = -stickRTrigger
		else
			return

		float adjustedMaxIncrement = file.maxZoomIncrement_Controller * ( file.lastZoomVal / file.maxZoomAmount )
		newIncrement = normalizedTriggerInput * adjustedMaxIncrement
	}
	else
	{
		float delta = file.mouseWheelLastValue - file.mouseWheelNewValue
		if ( delta == 0.0 )
			return

		file.mouseWheelNewValue = Clamp( file.mouseWheelNewValue, -100.0, 100.0 )
		file.mouseWheelLastValue = file.mouseWheelNewValue

		float adjustedMaxIncrement = file.maxZoomIncrement_Mouse * ( file.lastZoomVal / file.maxZoomAmount )
		newIncrement = delta * adjustedMaxIncrement
	}

	float newZoomVal = Clamp( file.lastZoomVal + newIncrement, 0.0, file.maxZoomAmount )
	float distChange = fabs( newZoomVal + file.lastZoomVal )
	if ( distChange < 0.001 )
		return

	vector destination = file.zoomTrackStartPos - ( file.zoomNormVec * newZoomVal )
	file.viewerCameraEntity.SetOrigin( destination )
	file.lastZoomVal = newZoomVal
}





vector function ArtViewer_WorldToNodeRelativeOrigin( vector worldOrigin, spawnNode node )
{
	return RotateVector( worldOrigin - node.pos, < 0, -node.ang.y, 0 > )
}



vector function ArtViewer_NodeRelativeToWorldOrigin( vector relativeOrigin, spawnNode node )
{
	return node.pos + RotateVector( relativeOrigin, < 0, node.ang.y, 0 > )
}






void function OV_ReportInstanceTransform( ArtViewerModelInstance inst )
{
	spawnNode node = file.spawnNodes[ file.currentNode ]
	vector relativeOrigin = ArtViewer_WorldToNodeRelativeOrigin( inst.modelMoverRealOrigin, node )
	OVReportModelTransform( inst.id, relativeOrigin.x, relativeOrigin.y, relativeOrigin.z, inst.rotationDelta[0], inst.rotationDelta[1] )
}

void function ArtViewer_SetEntityOrigin( ArtViewerModelInstance inst, vector origin )
{
	inst.modelMoverRealOrigin = origin
	inst.modelMover.SetOrigin( origin )
	OV_ReportInstanceTransform( inst )
}

vector function ArtViewer_GetEntityOrigin( ArtViewerModelInstance inst )
{
	return inst.modelMoverRealOrigin
}

void function ArtViewer_SetEntityAngles( ArtViewerModelInstance inst, vector angles )
{
	inst.modelMover.SetAngles( angles )
}

void function ArtViewer_UpdateEntityAngles( ArtViewerModelInstance inst )
{
	spawnNode node = file.spawnNodes[ file.currentNode ]
	vector pitchTowardCamera = AnglesCompose( node.ang + < 0, 180, 0>, <inst.rotationDelta[1], 0, 0> )
	vector newAng            = AnglesCompose( pitchTowardCamera, <0, inst.rotationDelta[0], 0> )

	ArtViewer_SetEntityAngles( inst, newAng )
	OV_ReportInstanceTransform( inst )
}

void function ArtViewer_UpdateEntityOrigin( ArtViewerModelInstance inst )
{
	vector transXY	= AnglesToRight( file.viewerCameraEntity.GetAngles() ) * inst.movementDelta[0]
	vector transZ 	= <0,0,-1> * inst.movementDelta[1]
	vector trans	= transXY + transZ

	trans *= ( file.lastZoomVal * FrameTime() ) 
	vector newOrigin = ArtViewer_GetEntityOrigin( inst ) + trans
	spawnNode currentNode = file.spawnNodes[ file.currentNode ]

	vector lowerBounds = ( currentNode.pos - < 0.0, 0.0, BOUNDING_BOX_HEIGHT / 2 > )
	vector upperBounds = ( currentNode.pos + < 0.0, 0.0, BOUNDING_BOX_HEIGHT / 2 > )

	if ( IsBitFlagSet( file.axisLockedFlags, AXIS_LOCKED_X ) )
	{
		trans = < 0.0, 0.0, trans.z >
	}
	else
	{
		if ( GetDistanceSqrFromLineSegment( lowerBounds, upperBounds, newOrigin ) > BOUNDING_BOX_RADIUS )
			trans = < 0.0, 0.0, trans.z >
	}

	if ( IsBitFlagSet( file.axisLockedFlags, AXIS_LOCKED_Y ) )
	{
		trans.z = 0.0
	}
	else
	{
		vector bottomVec     = Normalize( upperBounds - lowerBounds )
		vector pointToBottom = Normalize( newOrigin - lowerBounds )

		vector topVec     = Normalize( lowerBounds - upperBounds )
		vector pointToTop = Normalize( newOrigin - upperBounds )

		if ( DotProduct( bottomVec, pointToBottom ) < 0 || DotProduct( topVec, pointToTop ) < 0.0  )
			trans.z = 0.0
	}

	newOrigin = ArtViewer_GetEntityOrigin( inst ) + trans
	ArtViewer_SetEntityOrigin( inst, newOrigin )
}

float function StepTowardsZero( float vel, float amount )
{
	if ( vel > 0.0 )
		return vel > amount ? (  vel - amount ) : 0.0
	else if ( vel < 0.0 )
		return vel < amount ? ( vel + amount ) : 0.0

	return 0.0
}

void function ArtViewer_UpdateAnglesFromInput( ArtViewerModelInstance inst )
{
	float[2] currentRotationDelta = inst.rotationDelta
	float[2] newRotationDelta

	if ( IsControllerModeActive() )
	{
		float stickXRaw         = clamp( InputGetAxis( ANALOG_RIGHT_X ), -1.0, 1.0 )
		float stickXRemappedAbs = ( fabs( stickXRaw ) < STICK_DEADZONE ) ? 0.0 : ( ( fabs( stickXRaw ) - STICK_DEADZONE ) / ( 1.0 - STICK_DEADZONE ) )
		float stickX            = EaseIn( stickXRemappedAbs ) * (stickXRaw < 0.0 ? -1.0 : 1.0)
		inst.rotationVel[0]    += stickX * MAX_TURN_SPEED * FrameTime() * STICK_ROTATE_SPEED

		float stickYRaw         = clamp( InputGetAxis( ANALOG_RIGHT_Y ), -1.0, 1.0 )
		float stickYRemappedAbs = ( fabs( stickYRaw ) < STICK_DEADZONE ) ? 0.0 : ( ( fabs( stickYRaw ) - STICK_DEADZONE ) / ( 1.0 - STICK_DEADZONE ) )
		float stickY            = EaseIn( stickYRemappedAbs ) * ( -stickYRaw < 0.0 ? -1.0 : 1.0 )
		inst.rotationVel[1]    -= stickY * MAX_TURN_SPEED * FrameTime() * STICK_ROTATE_SPEED
	}
	else if ( file.mouseMode == eArtViewerMouseMode.ROTATE )
	{
		inst.rotationVel[0] += file.mouseDelta[0]
		inst.rotationVel[1] += file.mouseDelta[1]
	}

	newRotationDelta[0] = currentRotationDelta[0] + (inst.rotationVel[0] * FrameTime()) % 360.0
	newRotationDelta[1] = currentRotationDelta[1] + (inst.rotationVel[1] * FrameTime()) % 360.0

	float velDecay = 180 * FrameTime()
	float dampX = max( fabs( inst.rotationVel[0] ) / 60.0, 0.1 )
	float dampY = max( fabs( inst.rotationVel[1] ) / 60.0, 0.1 )
	inst.rotationVel[0] = clamp( StepTowardsZero( inst.rotationVel[0], velDecay * dampX ), -MAX_TURN_SPEED, MAX_TURN_SPEED )
	inst.rotationVel[1] = clamp( StepTowardsZero( inst.rotationVel[1], velDecay * dampY ), -MAX_TURN_SPEED, MAX_TURN_SPEED )

	if ( currentRotationDelta[0] == newRotationDelta[0] && currentRotationDelta[1] == newRotationDelta[1] )
		return

	if ( !IsBitFlagSet( file.axisLockedFlags, AXIS_LOCKED_Y ) )
		currentRotationDelta[0] = newRotationDelta[0]
	if ( !IsBitFlagSet( file.axisLockedFlags, AXIS_LOCKED_X ) )
		currentRotationDelta[1] = newRotationDelta[1]

	ArtViewer_UpdateEntityAngles( inst )
}

void function ArtViewer_UpdateOriginFromInput( ArtViewerModelInstance inst )
{
	float[2] currentMoveDelta = inst.movementDelta
	float[2] newMoveDelta

	if ( IsControllerModeActive() )
	{
		float stickXRaw         = clamp( InputGetAxis( ANALOG_RIGHT_X ), -1.0, 1.0 )
		float stickXRemappedAbs = ( fabs( stickXRaw ) < STICK_DEADZONE ) ? 0.0 : ( ( fabs( stickXRaw ) - STICK_DEADZONE ) / ( 1.0 - STICK_DEADZONE ) )
		float stickX            = EaseIn( stickXRemappedAbs ) * (stickXRaw < 0.0 ? -1.0 : 1.0)
		newMoveDelta[0]         = stickX * FrameTime() * STICK_MOVE_SPEED

		float stickYRaw         = clamp( InputGetAxis( ANALOG_RIGHT_Y ), -1.0, 1.0 )
		float stickYRemappedAbs = ( fabs( stickYRaw ) < STICK_DEADZONE ) ? 0.0 : ( ( fabs( stickYRaw ) - STICK_DEADZONE ) / ( 1.0 - STICK_DEADZONE ) )
		float stickY            = EaseIn( stickYRemappedAbs ) * ( -stickYRaw < 0.0 ? -1.0 : 1.0 )
		newMoveDelta[1]         = -stickY * FrameTime() * STICK_MOVE_SPEED
	}
	else if ( file.mouseMode == eArtViewerMouseMode.MOVE )
	{
		newMoveDelta[0] = file.mouseDelta[0] * MOUSE_MOVE_SPEED
		newMoveDelta[1] = file.mouseDelta[1] * MOUSE_MOVE_SPEED
	}

	if ( newMoveDelta[0] == 0.0 && newMoveDelta[1] == 0.0 )
		return

	currentMoveDelta[0] = newMoveDelta[0]
	currentMoveDelta[1] = newMoveDelta[1]

	ArtViewer_UpdateEntityOrigin( inst )
}

void function ArtViewer_UpdateZoomFromMouseMovement()
{
	if ( file.mouseMode == eArtViewerMouseMode.ZOOM )
	{
		file.mouseWheelNewValue += MOUSE_ZOOM_SPEED * ( file.mouseDelta[0] + file.mouseDelta[1] )
		file.mouseDelta[0] = 0
		file.mouseDelta[1] = 0
	}
}

bool function ShouldMoveModel()
{
	if ( file.models.len() == 0 )
		return false

	if ( file.showCharacterSelectMenu )
		return false

	return true
}

void function MoveModel( entity player )
{
	player.EndSignal( "Stop_MoveModel" )

	while ( ShouldMoveModel() )
	{
		bool controller = IsControllerModeActive()

		
		
		
		
		
		foreach ( id in file.selectedIds )
		{
			ArtViewerModelInstance ornull instOrNull = OV_FindInstanceById( id )
			if ( instOrNull == null )
				continue

			ArtViewerModelInstance inst = expect ArtViewerModelInstance( instOrNull )

			if ( controller )
			{
				if ( InputIsButtonDown( BUTTON_SHOULDER_RIGHT ) )
					ArtViewer_UpdateAnglesFromInput( inst )
				else
					ArtViewer_UpdateOriginFromInput( inst )
			}
			else
			{
				ArtViewer_UpdateAnglesFromInput( inst )
				ArtViewer_UpdateOriginFromInput( inst )
			}
		}

		if ( !controller )
			ArtViewer_UpdateZoomFromMouseMovement() 

		
		file.mouseDelta[0] = 0
		file.mouseDelta[1] = 0

		ArtViewer_SetCameraZoomPos()
		WaitFrame()
	}
}

void function ResetViewerModelOriginAndAngles( ArtViewerModelInstance inst )
{
	if ( inst.viewerModel == null || inst.modelMover == null )
		return

	spawnNode node = file.spawnNodes[ file.currentNode ]

	inst.rotationDelta[0] = 0
	inst.rotationDelta[1] = 0
	inst.rotationVel[0] = 0
	inst.rotationVel[1] = 0

	inst.movementDelta[0] = 0
	inst.movementDelta[1] = 0

	ArtViewer_SetEntityOrigin( inst, node.pos )
	ArtViewer_SetEntityAngles( inst, node.ang + <0, 180, 0> ) 
}

void function SetCharmModel( ArtViewerModelInstance inst )
{
	inst.viewerModel.Hide()

	Assert( file.availableAssets.len() > 0 )
	if ( file.availableAssets.len() == 0 )
	{
		Warning( "Art Viewer - ERROR: No avaliable charms to update with." )

		if ( IsValid( inst.viewerCharmModel ) )
			inst.viewerCharmModel.Hide()

		return
	}

	ItemFlavor charmToApply = file.availableAssets[ inst.currentAsset ]
	string charmModel = WeaponCharm_GetCharmModel( charmToApply )
	if ( charmModel == "" )
	{
		if ( IsValid( inst.viewerCharmModel ) )
			inst.viewerCharmModel.Hide()

		return
	}

	if ( IsValid( inst.viewerCharmModel ) )
		inst.viewerCharmModel.Destroy()

	inst.viewerCharmModel = CreateClientSidePropDynamicCharm( <0, 0, 0>, CHARM_ROTATION_OFFSET, charmModel )

	Assert( IsValid( inst.modelMover ) )
	if ( !IsValid( inst.modelMover ) )
	{
		inst.viewerCharmModel.Hide()
		return
	}

	inst.viewerCharmModel.SetOrigin( ArtViewer_GetEntityOrigin( inst ) + <0, 0, 5.0> )
	inst.viewerCharmModel.SetParent( inst.modelMover, "", true )
	
	inst.viewerCharmModel.SetModelScale( VIEWER_CHARM_SIZE * OV_GetInstanceScale( inst ) )
}

void function UpdateCharacterSkin( ArtViewerModelInstance inst )
{
	inst.viewerModel.SetAngles( <0, 0, 0> )

	Assert( file.availableAssetSkins.len() > 0 )
	if ( file.availableAssetSkins.len() == 0 )
	{
		Warning( "Art Viewer - ERROR: No avaliable character skins to update with." )
		return
	}

	inst.viewerModel.Show()
	if ( IsValid( inst.viewerCharmModel ) )
		inst.viewerCharmModel.Hide()

	ItemFlavor skinToApply = file.availableAssetSkins[ inst.currentAssetSkin ]
	CharacterSkin_Apply( inst.viewerModel, skinToApply )

	if ( !inst.useWorldModel )
	{
		asset armsModel = CharacterSkin_GetArmsModel( skinToApply )
		if ( armsModel != $"" )
		{
			
			
			
			
			inst.viewerModel.SetSkin( 0 ) 
			inst.viewerModel.SetModel( armsModel )

			int skinIndex = inst.viewerModel.GetSkinIndexByName( CharacterSkin_GetSkinName( skinToApply ) )
			int camoIndex = CharacterSkin_GetCamoIndex( skinToApply )
			if ( skinIndex == -1 )
			{
				skinIndex = 0
				camoIndex = 0
			}

			inst.viewerModel.SetSkin( skinIndex )
			inst.viewerModel.SetCamo( camoIndex )
		}
	}

	inst.modelMover.SetOrigin( GetViewerModelRotatePoint( inst ) )

	if ( inst.id == file.activeId && file.showCharacterSelectMenu )
	{
		UpdateCharacterSelectLightingAndBackground( skinToApply )
	}

	
	OVUpdateKitModel( inst )

	
	
	OVApplyLegendVisibility( inst )
}



void function OVApplyLegendVisibility( ArtViewerModelInstance inst )
{
	if ( !IsValid( inst.viewerModel ) )
		return

	
	
	
	if ( inst.hideLegendSkin || !inst.visible || inst.currentAssetType == eAssetType.ASSETTYPE_CHARM )
		inst.viewerModel.Hide()
	else
		inst.viewerModel.Show()
}





void function OVApplyInstanceVisibility( ArtViewerModelInstance inst )
{
	OVApplyLegendVisibility( inst ) 

	if ( IsValid( inst.viewerCharmModel ) )
	{
		if ( inst.visible )
			inst.viewerCharmModel.Show()
		else
			inst.viewerCharmModel.Hide()
	}

	if ( IsValid( inst.kitModel ) )
	{
		if ( inst.visible )
			inst.kitModel.Show()
		else
			inst.kitModel.Hide()
	}
}





void function OVHideNonActiveInstances()
{
	foreach ( inst in file.models )
	{
		if ( inst.id == file.activeId )
			continue

		if ( IsValid( inst.viewerModel ) )
			inst.viewerModel.Hide()
		if ( IsValid( inst.viewerCharmModel ) )
			inst.viewerCharmModel.Hide()
		if ( IsValid( inst.kitModel ) )
			inst.kitModel.Hide()
	}
}


void function OVRestoreAllInstanceVisibility()
{
	foreach ( inst in file.models )
		OVApplyInstanceVisibility( inst )
}




void function OVUpdateKitModel( ArtViewerModelInstance inst )
{
	bool shouldShow = inst.currentKitModelAsset != $""
		&& inst.currentAssetType == eAssetType.ASSETTYPE_CHARACTER

	if ( !shouldShow )
	{
		if ( IsValid( inst.kitModel ) )
			inst.kitModel.Destroy()
		return
	}

	if ( !IsValid( inst.modelMover ) )
		return

	
	
	
	
	
	PrecacheModel( inst.currentKitModelAsset )
	if ( GetModelIndex( string( inst.currentKitModelAsset ) ) < 0 )
	{
		Warning( "Art Viewer - Kit model \"%s\" could not be loaded (its rpak isn't resident in this session), so it can't be shown. Skipping.", string( inst.currentKitModelAsset ) )
		if ( IsValid( inst.kitModel ) )
			inst.kitModel.Destroy()
		return
	}

	if ( !IsValid( inst.kitModel ) )
	{
		inst.kitModel = CreateClientSidePropDynamic( ArtViewer_GetEntityOrigin( inst ), <0, 0, 0>, inst.currentKitModelAsset )
		if ( !IsValid( inst.kitModel ) )
		{
			Warning( "Art Viewer - ERROR: Failed to spawn kit model %s.", string( inst.currentKitModelAsset ) )
			return
		}
	}
	else if ( inst.kitModel.GetModelName() != inst.currentKitModelAsset )
	{
		inst.kitModel.SetSkin( 0 ) 
		inst.kitModel.SetModel( inst.currentKitModelAsset )
	}

	inst.kitModel.SetAngles( <0, 0, 0> )
	inst.kitModel.SetOrigin( ArtViewer_GetEntityOrigin( inst ) )
	inst.kitModel.ClearParent()
	inst.kitModel.SetParent( inst.modelMover, "", true )
	inst.kitModel.SetModelScale( OV_GetInstanceScale( inst ) ) 
	inst.kitModel.Show()

	
	
	
	
	if ( inst.currentKitBodygroup != "" )
	{
		int groupIndex = inst.kitModel.FindBodygroup( inst.currentKitBodygroup )
		if ( groupIndex >= 0 )
			inst.kitModel.SetBodygroupModelByIndex( groupIndex, inst.currentKitBodygroupModel )
		else
			Warning( "Art Viewer - Kit model \"%s\" has no bodygroup named \"%s\".", string( inst.currentKitModelAsset ), inst.currentKitBodygroup )
	}

	if ( file.availableAssetSkins.len() > 0 )
	{
		ItemFlavor skin = file.availableAssetSkins[ inst.currentAssetSkin ]

		int skinIndex = inst.kitModel.GetSkinIndexByName( CharacterSkin_GetSkinName( skin ) )
		int camoIndex = CharacterSkin_GetCamoIndex( skin )
		if ( skinIndex == -1 )
		{
			skinIndex = 0
			camoIndex = 0
		}

		inst.kitModel.SetSkin( skinIndex )
		inst.kitModel.SetCamo( camoIndex )
	}
}

void function UpdateWeaponSkin( ArtViewerModelInstance inst )
{
	Assert( file.availableAssetSkins.len() > 0 )
	if ( file.availableAssetSkins.len() == 0 )
	{
		Warning( "Art Viewer - ERROR: No avaliable weapon skins to update with." )
		return
	}

	ItemFlavor skinToApply = file.availableAssetSkins[ inst.currentAssetSkin ]

	inst.viewerModel.Show()
	if ( IsValid( inst.viewerCharmModel ) )
	{
		
		
		
		
		
		
		if ( inst.viewerCharmModel != GetCharmForWeaponEntity( inst.viewerModel ) )
			inst.viewerCharmModel.Destroy()
		else
			inst.viewerCharmModel.Hide()
	}

	if ( inst.useWorldModel )
	{
		DestroyCharmForWeaponEntity( inst.viewerModel )

		asset model = WeaponSkin_GetWorldModel( skinToApply )
		inst.viewerModel.SetModel( model )

		int skinIndex = inst.viewerModel.GetSkinIndexByName( WeaponSkin_GetSkinName( skinToApply ) )
		int camoIndex = WeaponSkin_GetCamoIndex( skinToApply )

		if ( skinIndex == -1 )
		{
			skinIndex = 0
			camoIndex = 0
		}

		if ( camoIndex >= CAMO_SKIN_COUNT )
		{
			Assert ( false, "Tried to set camoIndex of " + string(camoIndex) + " but the maximum index is " + string(CAMO_SKIN_COUNT) )
			camoIndex = 0
		}

		inst.viewerModel.SetSkin( skinIndex )
		inst.viewerModel.SetCamo( camoIndex )
	}
	else
	{
		ItemFlavor ornull charmToApply = null
		if ( file.availableCharms.len() > 0 )
			charmToApply = file.availableCharms[ inst.currentCharm ]

		WeaponCosmetics_Apply( inst.viewerModel, skinToApply, charmToApply )
		inst.viewerCharmModel = GetCharmForWeaponEntity( inst.viewerModel )
	}

	bool isReactive = WeaponSkin_DoesReactToKills( skinToApply )
	ItemFlavor weaponFlavor = WeaponSkin_GetWeaponFlavor( skinToApply )
	string weaponName = WeaponItemFlavor_GetClassname( weaponFlavor )
	ShowDefaultBodygroupsOnFakeWeapon( inst.viewerModel, weaponName )
	if ( isReactive )
	{
		
		for ( int levelIdx = 0; levelIdx < WeaponSkin_GetReactToKillsLevelCount( skinToApply ); levelIdx++ )
		{
			WeaponReactiveKillsData rtked = WeaponSkin_GetReactToKillsDataForLevel( skinToApply, levelIdx )

			foreach ( asset fx in rtked.persistentFX3PList )
				if ( fx != $"" )
					PrecacheParticleSystem( fx )

			foreach ( asset fx in rtked.persistentLobbyFX3PList )
				if ( fx != $"" )
					PrecacheParticleSystem( fx )
		}

		MenuWeaponModel_ApplyReactiveSkinBodyGroup( skinToApply, weaponName, inst.viewerModel )
	}

	MenuWeaponModel_ClearReactiveEffects( inst.viewerModel )

	
	
	
	
	if ( isReactive && !inst.scaleEnabled )
	{
		MenuWeaponModel_Start3PReactiveEffects( inst.viewerModel, skinToApply, false )
	}

	inst.viewerModel.kv.rendercolor = "0 0 0 255" 
	inst.viewerModel.SetAngles( WEAPON_ROTATION_OFFSET ) 

	int MenuAttachmentID = inst.viewerModel.LookupAttachment( "MENU_ROTATE" )
	if ( MenuAttachmentID != 0 )
	{
		inst.modelMover.SetOrigin( inst.viewerModel.GetAttachmentOrigin( MenuAttachmentID ) )
	}
	else
	{
		if ( !inst.useWorldModel )
			Warning( "Failed to find weapon rotate attachment. Falling back onto the model rotate point." )

		inst.modelMover.SetOrigin( GetViewerModelRotatePoint( inst ) )
	}

	OVApplyLegendVisibility( inst ) 
}

void function UpdateCurrentWeaponClassname()
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()
	OVSetCurrentWeaponClassname( GetGlobalSettingsString( ItemFlavor_GetAsset( file.availableAssets[ inst.currentAsset ] ), "entityClassname" ) )
}

void function UpdateModelViewerSkin( ArtViewerModelInstance inst )
{
	entity player = GetLocalClientPlayer()
	player.Signal( "Stop_MoveModel" )

	bool isActive = ( inst.id == file.activeId )

	Assert( IsValid( inst.modelMover ) && IsValid( inst.viewerModel ) )
	if ( !IsValid( inst.modelMover ) || !IsValid( inst.viewerModel ) )
		return

	ArtViewer_SetEntityOrigin( inst, inst.modelMoverRealOrigin )

	vector prevAng = inst.modelMover.GetAngles()
	vector prevPos = ArtViewer_GetEntityOrigin( inst )

	ArtViewer_SetEntityAngles( inst, <0, 0, 0> )
	inst.viewerModel.ClearParent()

	switch ( inst.currentAssetType )
	{
		case eAssetType.ASSETTYPE_CHARACTER:
			UpdateCharacterSkin( inst )
			break
		case eAssetType.ASSETTYPE_WEAPON:
			UpdateWeaponSkin( inst )
			break
		case eAssetType.ASSETTYPE_CHARM:
			SetCharmModel( inst )
			break
		default:
			Warning( "Art Viewer - ERROR: Unexpected asset type: ", inst.currentAssetType )
			return
	}

	inst.viewerModel.SetParent( inst.modelMover, "", true )
	ArtViewer_SetEntityAngles( inst, prevAng )
	ArtViewer_SetEntityOrigin( inst, prevPos )

	
	
	
	OV_ApplyModelScale( inst )

	
	
	
	if ( inst.scaleEnabled )
		OV_ReanchorScaledInstance( inst )

	OVPostModelUpdate()

	
	if ( isActive )
	{
		SetupCamZoom( file.shouldResetCameraOnModelUpdate )
		if ( file.shouldResetCameraOnModelUpdate )
			file.shouldResetCameraOnModelUpdate = false
	}

	thread MoveModel( player )
}






void function OVReanchorInstance( ArtViewerModelInstance inst )
{
	if ( !IsValid( inst.modelMover ) || !IsValid( inst.viewerModel ) )
		return

	ArtViewer_SetEntityOrigin( inst, inst.modelMoverRealOrigin )

	vector prevAng = inst.modelMover.GetAngles()
	vector prevPos = ArtViewer_GetEntityOrigin( inst )

	ArtViewer_SetEntityAngles( inst, <0, 0, 0> )
	inst.viewerModel.ClearParent()
	inst.modelMover.SetOrigin( GetViewerModelRotatePoint( inst ) )
	inst.viewerModel.SetParent( inst.modelMover, "", true )

	ArtViewer_SetEntityAngles( inst, prevAng )
	ArtViewer_SetEntityOrigin( inst, prevPos )
}



void function UpdateModelToCurrentEnvNode()
{
	spawnNode node = file.spawnNodes[ file.currentNode ]
	spawnNode prevNode = file.spawnNodes[ file.previousNode ]
	float angDiff = ( node.ang.y - prevNode.ang.y )

	UpdateSunAngles( node.ang )
	file.viewerCameraEntity.SetAngles( node.ang )
	SetupCamZoom( false )

	foreach ( inst in file.models )
	{
		if ( !IsValid( inst.modelMover ) )
		{
			Warning( "Art Viewer - ERROR: Invalid model mover on current node update." )
			continue
		}

		float dist = Distance( prevNode.pos, ArtViewer_GetEntityOrigin( inst ) )
		vector normVec = Normalize( ArtViewer_GetEntityOrigin( inst ) - prevNode.pos )

		vector posOffset = ( RotateVector( normVec, < 0, angDiff, 0 > ) * dist )
		ArtViewer_SetEntityOrigin( inst, node.pos + posOffset )
		ArtViewer_SetEntityAngles( inst, inst.modelMover.GetAngles() + < 0, angDiff, 0 > )
	}
}

void function UpdateSunAngles( vector angles )
{
	entity lightEnvironmentEntity = GetLightEnvironmentEntity()

	Assert( IsValid( lightEnvironmentEntity ) )
	if ( !IsValid( lightEnvironmentEntity ) )
	{
		Warning( "Art Viewer - ERROR: Invalid Light Environment Entity on sun angle update." )
		return
	}

	angles += file.shouldBeInShadow ? < 0, 180, 0 > :  < 0, 0, 0 >
	lightEnvironmentEntity.OverrideAngles( SUN_PITCH, angles.y )
}


float function OV_GetInstanceScale( ArtViewerModelInstance inst )
{
	return inst.scaleEnabled ? inst.scale : 1.0
}




void function OV_ApplyModelScale( ArtViewerModelInstance inst )
{
	float s = OV_GetInstanceScale( inst )

	if ( IsValid( inst.viewerModel ) )
		inst.viewerModel.SetModelScale( s )

	if ( IsValid( inst.kitModel ) )
		inst.kitModel.SetModelScale( s )

	if ( IsValid( inst.viewerCharmModel ) )
	{
		float charmBase = ( inst.currentAssetType == eAssetType.ASSETTYPE_CHARM ) ? VIEWER_CHARM_SIZE : 1.0
		inst.viewerCharmModel.SetModelScale( charmBase * s )
	}
}

vector function GetViewerModelRotatePoint( ArtViewerModelInstance inst )
{
	
	
	
	
	if ( !inst.hasCurrentModelBounds || ( file.showCharacterSelectMenu && inst.id == characterSelectMenu.focusedInstId ) )
	{
		return inst.viewerModel.GetOrigin()
	}

	vector mins = inst.modelBounds.mins
	vector maxs = inst.modelBounds.maxs

	AABB rotatedBounds = RotateAABB( mins, maxs, inst.viewerModel.GetAngles() )

	mins = rotatedBounds.mins
	maxs = rotatedBounds.maxs

	
	
	float s = OV_GetInstanceScale( inst )
	return inst.viewerModel.GetOrigin() + <mins.x + ( ( maxs.x - mins.x ) * 0.5 ), mins.y + ( ( maxs.y - mins.y ) * 0.5 ), mins.z + ( ( maxs.z - mins.z ) * 0.5 )> * s
}






vector function OV_GetInstancePivot( ArtViewerModelInstance inst )
{
	if ( inst.currentAssetType == eAssetType.ASSETTYPE_WEAPON )
	{
		int menuAttachmentID = inst.viewerModel.LookupAttachment( "MENU_ROTATE" )
		if ( menuAttachmentID != 0 )
			return inst.viewerModel.GetAttachmentOrigin( menuAttachmentID )
	}

	return GetViewerModelRotatePoint( inst )
}







void function OV_ReanchorScaledInstance( ArtViewerModelInstance inst )
{
	if ( !IsValid( inst.modelMover ) || !IsValid( inst.viewerModel ) )
		return

	ArtViewer_SetEntityOrigin( inst, inst.modelMoverRealOrigin )

	vector prevAng = inst.modelMover.GetAngles()
	vector prevPos = ArtViewer_GetEntityOrigin( inst )

	ArtViewer_SetEntityAngles( inst, <0, 0, 0> )
	inst.viewerModel.ClearParent()

	
	
	inst.viewerModel.SetAngles( inst.currentAssetType == eAssetType.ASSETTYPE_WEAPON ? WEAPON_ROTATION_OFFSET : <0, 0, 0> )

	inst.modelMover.SetOrigin( OV_GetInstancePivot( inst ) )
	inst.viewerModel.SetParent( inst.modelMover, "", true )

	ArtViewer_SetEntityAngles( inst, prevAng )
	ArtViewer_SetEntityOrigin( inst, prevPos )
}








void function OV_RefreshWeaponReactiveEffects( ArtViewerModelInstance inst )
{
	if ( inst.currentAssetType != eAssetType.ASSETTYPE_WEAPON )
		return

	if ( !IsValid( inst.viewerModel ) )
		return

	if ( file.availableAssetSkins.len() == 0 )
		return

	ItemFlavor skinToApply = file.availableAssetSkins[ inst.currentAssetSkin ]
	if ( !WeaponSkin_DoesReactToKills( skinToApply ) )
		return

	ItemFlavor weaponFlavor = WeaponSkin_GetWeaponFlavor( skinToApply )
	string weaponName = WeaponItemFlavor_GetClassname( weaponFlavor )

	
	for ( int levelIdx = 0; levelIdx < WeaponSkin_GetReactToKillsLevelCount( skinToApply ); levelIdx++ )
	{
		WeaponReactiveKillsData rtked = WeaponSkin_GetReactToKillsDataForLevel( skinToApply, levelIdx )

		foreach ( asset fx in rtked.persistentFX3PList )
			if ( fx != $"" )
				PrecacheParticleSystem( fx )

		foreach ( asset fx in rtked.persistentLobbyFX3PList )
			if ( fx != $"" )
				PrecacheParticleSystem( fx )
	}

	MenuWeaponModel_ApplyReactiveSkinBodyGroup( skinToApply, weaponName, inst.viewerModel )
	MenuWeaponModel_ClearReactiveEffects( inst.viewerModel )

	if ( !inst.scaleEnabled )
		MenuWeaponModel_Start3PReactiveEffects( inst.viewerModel, skinToApply, false )
}


float function GetCurrentModelWidth()
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()
	return ( inst.modelBounds.maxs.x - inst.modelBounds.mins.x ) * OV_GetInstanceScale( inst )
}

float function GetCurrentModelHeight()
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()
	return ( inst.modelBounds.maxs.z - inst.modelBounds.mins.z ) * OV_GetInstanceScale( inst )
}

float function GetCurrentModelDepth()
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()
	return ( inst.modelBounds.maxs.y - inst.modelBounds.mins.y ) * OV_GetInstanceScale( inst )
}

void function OutsourceViewer_ResetView()
{
	spawnNode currNode = file.spawnNodes[ file.currentNode ]
	file.viewerCameraEntity.SetAngles( currNode.ang )

	SetupCamZoom( true )

	file.viewerCameraEntity.SetTargetFOV( DEFAULT_FOV, false, 0, 0 )
}



void function OutsourceViewer_FollowBoneThread( entity player, entity viewerModel, int boneIndex )
{
	player.EndSignal( "Stop_CameraBoneLock" )

	
	
	while ( file.cameraLockedToBone && IsValid( viewerModel ) && IsValid( file.boneAnchorMover ) )
	{
		file.boneAnchorMover.SetOrigin( viewerModel.GetBoneOrigin( boneIndex ) )
		file.boneAnchorMover.SetAngles( viewerModel.GetBoneAngles( boneIndex ) )
		WaitFrame()
	}
}

void function OutsourceViewer_UnlockCameraFromBone()
{
	if ( !file.cameraLockedToBone )
		return

	file.cameraLockedToBone = false
	GetLocalClientPlayer().Signal( "Stop_CameraBoneLock" )

	if ( IsValid( file.viewerCameraEntity ) )
	{
		file.viewerCameraEntity.ClearParent()
		
		
		file.viewerCameraEntity.SetOrigin( file.cameraLockRestoreOrigin )
		file.viewerCameraEntity.SetAngles( file.cameraLockRestoreAngles )
	}

	if ( IsValid( file.boneAnchorMover ) )
	{
		file.boneAnchorMover.Destroy()
		file.boneAnchorMover = null
	}
}

void function OutsourceViewer_LockCameraToBone( string boneName )
{
	
	OutsourceViewer_UnlockCameraFromBone()

	
	
	
	ArtViewerModelInstance inst = OV_GetActiveInstance()
	if ( inst.currentAssetType != eAssetType.ASSETTYPE_CHARACTER
		&& inst.currentAssetType != eAssetType.ASSETTYPE_WEAPON )
	{
		Warning( "Art Viewer - Cannot lock camera to bone: the selected model is not a Character or Weapon." )
		return
	}

	if ( !IsValid( inst.viewerModel ) || !IsValid( file.viewerCameraEntity ) )
	{
		Warning( "Art Viewer - Cannot lock camera to bone: no valid model/camera." )
		return
	}

	int boneIndex = inst.viewerModel.LookupBone( boneName )
	if ( boneIndex < 0 )
	{
		Warning( "Art Viewer - Cannot lock camera to bone: model has no bone named \"" + boneName + "\"." )
		return
	}

	
	file.cameraLockRestoreOrigin = file.viewerCameraEntity.GetOrigin()
	file.cameraLockRestoreAngles = file.viewerCameraEntity.GetAngles()

	
	
	
	vector bonePos = inst.viewerModel.GetBoneOrigin( boneIndex )
	vector boneAng = inst.viewerModel.GetBoneAngles( boneIndex )
	file.boneAnchorMover = CreateClientsideScriptMover( $"mdl/dev/empty_model.rmdl", bonePos, boneAng )
	if ( !IsValid( file.boneAnchorMover ) )
	{
		Warning( "Art Viewer - Cannot lock camera to bone: failed to create anchor." )
		return
	}

	file.viewerCameraEntity.SetParent( file.boneAnchorMover, "", true )

	file.cameraLockedToBone = true
	thread OutsourceViewer_FollowBoneThread( GetLocalClientPlayer(), inst.viewerModel, boneIndex )
}

void function InitArtViewerEnvironments()
{
	array<string> spawnNodeNames
	array<entity> infoTargetEntities = GetClientEntArrayBySignifier( OUTSOURCE_INFO_TARGET_CLASS_NAME )
	if ( infoTargetEntities.len() > 0 )
	{
		foreach ( infoTarget in infoTargetEntities )  
		{
			string infoTargetName = infoTarget.GetScriptName()
			if ( infoTargetName.find( OUTSOURCE_VIEWER_NODES_SCRIPT_NAME ) >= 0 )
			{
				spawnNode newNode
				newNode.pos = infoTarget.GetOrigin()
				newNode.ang = infoTarget.GetAngles()
				file.spawnNodes.append( newNode )

				
				string envName = infoTargetName.slice( OUTSOURCE_VIEWER_NODES_SCRIPT_NAME.len() )
				envName = strip( envName )
				if ( envName == "" )
				{
					spawnNodeNames.append( "Environment " + file.spawnNodes.len() )
					printt( "Art Viewer - Environment found: ", file.spawnNodes.len() )
				}
				else
				{
					spawnNodeNames.append( envName )
					printt( "Art Viewer - Environment found: ", envName )
				}
			}
		}
	}

	if ( file.spawnNodes.len() == 0 )
	{
		Warning( "Art Viewer - Error: No environments found." )
		return
	}

	printf( "Art Viewer - Environment init complete, found %i environments.", file.spawnNodes.len() )
	InitOutsourceUI_EnvironmentNodes( spawnNodeNames )
}





bool function OV_CreateInstanceEntities( ArtViewerModelInstance inst, vector pos, vector ang )
{
	inst.modelMover = CreateClientsideScriptMover( $"mdl/dev/empty_model.rmdl", pos, ang + <0, 180, 0> ) 
	inst.viewerModel = CreateOVClientSideEntity( inst.id, pos, ang + <0, 180, 0>, $"mdl/dev/empty_model.rmdl" )

	if ( !IsValid( inst.modelMover ) || !IsValid( inst.viewerModel ) )
		return false

	inst.viewerModel.SetFadeDistance( MODEL_FADE_DIST )
	ArtViewer_SetEntityOrigin( inst, pos )
	return true
}




void function OV_SceneSetup( vector pos, vector ang )
{
	OVSceneInit() 

	file.viewerCameraFOV = DEFAULT_FOV
	file.viewerCameraEntity = CreateClientSidePointCamera( <0, 0, 0>, <0, 0, 0>, file.viewerCameraFOV )
	file.cubemapSpheres = CreateClientSidePropDynamic( < 0, 0, 0 >, < 0, 0, 0 >, $"mdl/dev/envballs.rmdl" )
	file.cubemapSpheres.SetParent( file.viewerCameraEntity )
	file.cubemapSpheres.Hide()
	GetLocalClientPlayer().SetMenuCameraEntityWithAudio( file.viewerCameraEntity )
}

void function OVSpawnModels( vector pos, vector ang )
{
	
	file.models.clear()
	file.selectedIds.clear()

	ArtViewerModelInstance inst = OV_CreateInstance( 0 )
	file.activeId = inst.id
	file.selectedIds.append( inst.id )

	inst.currentAssetType	= eAssetType.ASSETTYPE_CHARACTER
	inst.currentAsset		= 0
	inst.currentAssetSkin	= 0
	inst.currentCharm		= 0

	OV_SceneSetup( pos, ang )

	if ( !OV_CreateInstanceEntities( inst, pos, ang ) )
	{
		Warning( "Art Viewer - Error: Failed on model spawning, shutting down." )
		OVShutdown()
		return
	}

	RefreshAssetItemFlavors()
	file.shouldResetCameraOnModelUpdate = true
	ClientCodeCallback_UpdateOutsourceModel( ARTVIEWER_PROPERTIES_ASSETTYPE, 0 )

	OutsourceViewer_ResetView()
	UpdateSunAngles( ang )
}

void function OVStart()
{
	if ( file.outsourceViewerRunning )
		return

	InitArtViewerEnvironments()
	if ( file.spawnNodes.len() == 0 ) 
		return

	file.outsourceViewerRunning = true

	file.models.clear()
	file.selectedIds.clear()
	file.activeId = -1

	InitCharacterSelectMenu()
	InitViewerGladiatorCard()
	UpdateMainHudVisibility( GetLocalViewPlayer() )

	RegisterSignal( "Stop_MoveModel" )
	RegisterSignal( "Stop_CameraBoneLock" )

	file.screenHeight = float( GetScreenSize().height )
	file.screenWidth = float( GetScreenSize().width )

	OVSpawnModels( file.spawnNodes[0].pos, file.spawnNodes[0].ang )
}

void function OVShutdown()
{
	if ( !file.outsourceViewerRunning )
		return
	file.outsourceViewerRunning = false

	
	
	OutsourceViewer_UnlockCameraFromBone()

	file.spawnNodes.clear()
	file.currentNode = 0
	file.previousNode = 0

	
	
	foreach ( inst in file.models )
	{
		if ( IsValid( inst.viewerCharmModel ) )
			inst.viewerCharmModel.Destroy()
		if ( IsValid( inst.kitModel ) )
			inst.kitModel.Destroy()
		if ( IsValid( inst.viewerModel ) )
			inst.viewerModel.Destroy()
		if ( IsValid( inst.modelMover ) )
			inst.modelMover.Destroy()
	}
	file.models.clear()
	file.selectedIds.clear()
	file.activeId = -1

	if ( IsValid( file.cubemapSpheres ) )
		file.cubemapSpheres.Destroy()

	DestroyCharacterSelectMenu()
	DestroyViewerGladiatorCard()

	entity player = GetLocalClientPlayer()
	player.ClearMenuCameraEntity()
	UpdateMainHudVisibility( player )

	if ( IsValid( file.viewerCameraEntity ) )
		file.viewerCameraEntity.Destroy()
}
#endif





void function ServerCallback_OVToggle()
{
#if ( DEV && !HEADLESS_PROG )
	if ( !file.outsourceViewerRunning )
	{
		OVStart()
	}
	else
	{
		OVShutdown()
	}
#endif
}

void function ServerCallback_OVUpdateModelBounds( int instanceId, int requestToken, vector min, vector max )
{
#if ( DEV && !HEADLESS_PROG )
	
	
	
	ArtViewerModelInstance ornull instOrNull = OV_FindInstanceById( instanceId )
	if ( instOrNull == null )
		return

	ArtViewerModelInstance inst = expect ArtViewerModelInstance( instOrNull )
	if ( requestToken != inst.boundsRequestToken )
		return

	inst.hasCurrentModelBounds = true
	table<string, vector> tab = { mins = min, maxs = max }
	inst.modelBounds = tab
	UpdateModelViewerSkin( inst )
#endif
}






void function ClientCodeCallback_ResetCamera()
{
#if ( DEV && !HEADLESS_PROG )
	OutsourceViewer_ResetView()
#endif
}

void function ClientCodeCallback_ResetModel()
{
#if ( DEV && !HEADLESS_PROG )
	
	
	file.previousMousePos[0] = 0
	file.previousMousePos[1] = 0
	file.mouseDelta[0] = 0
	file.mouseDelta[1] = 0

	array<int> idsToReset = file.selectedIds.len() > 0 ? clone file.selectedIds : [file.activeId]
	foreach ( id in idsToReset )
	{
		ArtViewerModelInstance ornull inst = OV_FindInstanceById( id )
		if ( inst != null )
			ResetViewerModelOriginAndAngles( expect ArtViewerModelInstance( inst ) )
	}
#endif
}

void function ClientCodeCallback_SwitchOutsourceEnv( int envNum )
{
#if ( DEV && !HEADLESS_PROG )
	if ( envNum < 0 || envNum >= file.spawnNodes.len() )
	{
		Warning( "Art Viewer - Error: Tried to switch to an invalid node" )
		return
	}

	file.previousNode = file.currentNode
	file.currentNode = envNum

	
	
	
	if ( !file.showCharacterSelectMenu )
		UpdateModelToCurrentEnvNode()
#endif
}

void function ClientCodeCallback_UpdateOutsourceModel( int pickerProperty, int updatedValue )
{
#if ( DEV && !HEADLESS_PROG )
	
	ArtViewerModelInstance inst = OV_GetActiveInstance()

	switch ( pickerProperty )
	{
		case ARTVIEWER_PROPERTIES_ASSETTYPE:
			if ( updatedValue >= eAssetType._count )
				return

			inst.currentAssetType = updatedValue
			inst.currentAsset = 0
			inst.currentAssetSkin = 0
			
			
			
			if ( OVIsAutomatedRenderingActive() )
				file.shouldResetCameraOnModelUpdate = true

			if ( inst.currentAssetType != eAssetType.ASSETTYPE_CHARM && inst.currentAssetType != eAssetType.ASSETTYPE_WEAPON )
				inst.currentCharm = 0

			RefreshAssetItemFlavors()
			break
		case ARTVIEWER_PROPERTIES_ASSET:
			if ( updatedValue >= file.availableAssets.len() )
				return

			if ( inst.currentAssetType == eAssetType.ASSETTYPE_CHARM )
				inst.currentCharm = updatedValue
			else
				inst.currentAsset = updatedValue

			inst.currentAssetSkin = 0
			RefreshAssetItemFlavors()
			break
		case ARTVIEWER_PROPERTIES_SKIN:
			if ( updatedValue >= file.availableAssetSkins.len() )
				return

			inst.currentAssetSkin = updatedValue
			break
		case ARTVIEWER_PROPERTIES_CHARM:
			if ( updatedValue >= file.availableCharms.len() )
				return

			inst.currentCharm = updatedValue
			break
		case ARTVIEWER_PROPERTIES_WORLDMODEL:
			inst.useWorldModel = bool( updatedValue )
			break
		default:
			return
			break
	}

	OV_RequestModelUpdate( inst )
#endif
}

#if ( DEV && !HEADLESS_PROG )





void function OV_RequestModelUpdate( ArtViewerModelInstance inst )
{
	inst.hasCurrentModelBounds = false
	inst.boundsRequestToken += 1
	string modelName
	ItemFlavor currentSkin
	switch ( inst.currentAssetType )
	{
		case eAssetType.ASSETTYPE_CHARACTER:
			if ( file.availableAssetSkins.len() == 0  )
				return

			currentSkin = file.availableAssetSkins[ inst.currentAssetSkin ]
			modelName = string( CharacterSkin_GetBodyModel( currentSkin ) )
			break
		case eAssetType.ASSETTYPE_WEAPON:
			if ( file.availableAssetSkins.len() == 0  )
				return

			currentSkin = file.availableAssetSkins[ inst.currentAssetSkin ]
			modelName = string( WeaponSkin_GetWorldModel( currentSkin ) )
			break
		case eAssetType.ASSETTYPE_CHARM:
			UpdateModelViewerSkin( inst )
			return
			break
		default:
			return
			break
	}

	if ( modelName != "" )
	{



	}
}
#endif

void function ClientCodeCallback_SetAxisLockedFlags( int flags )
{
#if ( DEV && !HEADLESS_PROG )
	file.axisLockedFlags = flags
#endif
}

void function ClientCodeCallback_LockCameraToBone( bool locked, string boneName )
{
#if ( DEV && !HEADLESS_PROG )
	if ( locked )
		OutsourceViewer_LockCameraToBone( boneName )
	else
		OutsourceViewer_UnlockCameraFromBone()
#endif
}





void function ClientCodeCallback_UpdateOutsourceKitModel( string kitModel, string bodygroup, int bodygroupModel )
{
#if ( DEV && !HEADLESS_PROG )
	ArtViewerModelInstance inst = OV_GetActiveInstance()

	inst.currentKitModelAsset = kitModel == "" ? $"" : GetAssetFromString( kitModel )
	inst.currentKitBodygroup = bodygroup
	inst.currentKitBodygroupModel = bodygroupModel

	
	
	
	
	if ( IsValid( inst.kitModel ) )
		inst.kitModel.Destroy()

	OVUpdateKitModel( inst )
#endif
}



void function ClientCodeCallback_ToggleOutsourceHideLegendSkin( bool hideLegend )
{
#if ( DEV && !HEADLESS_PROG )
	ArtViewerModelInstance inst = OV_GetActiveInstance()
	inst.hideLegendSkin = hideLegend
	OVApplyLegendVisibility( inst )
#endif
}





void function ClientCodeCallback_OVAddModel( int id, int assetType, int assetName, int skin, int charm, bool useWorldModel )
{
#if ( DEV && !HEADLESS_PROG )
	spawnNode node = file.spawnNodes[ file.currentNode ]

	ArtViewerModelInstance inst = OV_CreateInstance( id )
	inst.currentAssetType	= assetType
	inst.currentAsset		= assetName
	inst.currentAssetSkin	= skin
	inst.currentCharm		= charm
	inst.useWorldModel		= useWorldModel

	
	
	
	
	if ( assetType == eAssetType.ASSETTYPE_CHARM )
		inst.currentCharm = assetName

	if ( !OV_CreateInstanceEntities( inst, node.pos, node.ang ) )
	{
		Warning( "Art Viewer - ERROR: Failed to create entities for added model." )
		int rbIdx = file.models.find( inst ) 
		if ( rbIdx != -1 )
			file.models.remove( rbIdx )
		return
	}

	
	file.activeId = id
	file.selectedIds.clear()
	file.selectedIds.append( id )

	RefreshAssetItemFlavors()
	OV_RequestModelUpdate( inst )
#endif
}





void function ClientCodeCallback_OVRemoveModel( int id )
{
#if ( DEV && !HEADLESS_PROG )
	ArtViewerModelInstance ornull instOrNull = OV_FindInstanceById( id )
	if ( instOrNull == null )
		return
	ArtViewerModelInstance inst = expect ArtViewerModelInstance( instOrNull )

	if ( IsValid( inst.viewerCharmModel ) )
		inst.viewerCharmModel.Destroy()
	if ( IsValid( inst.kitModel ) )
		inst.kitModel.Destroy()
	if ( IsValid( inst.viewerModel ) )
		inst.viewerModel.Destroy()
	if ( IsValid( inst.modelMover ) )
		inst.modelMover.Destroy()

	int selIdx = file.selectedIds.find( id )
	if ( selIdx != -1 )
		file.selectedIds.remove( selIdx )

	int modelIdx = file.models.find( inst )
	if ( modelIdx != -1 )
		file.models.remove( modelIdx )
#endif
}





void function ClientCodeCallback_OVSetActiveModel( int id )
{
#if ( DEV && !HEADLESS_PROG )
	ArtViewerModelInstance ornull instOrNull = OV_FindInstanceById( id )
	if ( instOrNull == null )
		return

	file.activeId = id
	RefreshAssetItemFlavors()

	
	
	
	
	SetupCamZoom( false )
#endif
}



void function ClientCodeCallback_OVSetModelSelected( int id, bool selected )
{
#if ( DEV && !HEADLESS_PROG )
	int idx = file.selectedIds.find( id )
	if ( selected )
	{
		if ( idx == -1 && OV_FindInstanceById( id ) != null )
			file.selectedIds.append( id )
	}
	else if ( idx != -1 )
	{
		file.selectedIds.remove( idx )
	}
#endif
}



void function ClientCodeCallback_OVSetModelVisible( int id, bool visible )
{
#if ( DEV && !HEADLESS_PROG )
	ArtViewerModelInstance ornull instOrNull = OV_FindInstanceById( id )
	if ( instOrNull == null )
		return
	ArtViewerModelInstance inst = expect ArtViewerModelInstance( instOrNull )

	inst.visible = visible
	OVApplyInstanceVisibility( inst )
#endif
}




void function ClientCodeCallback_OVSetModelTransform( int id, float originX, float originY, float originZ, float rotYaw, float rotPitch )
{
#if ( DEV && !HEADLESS_PROG )
	ArtViewerModelInstance ornull instOrNull = OV_FindInstanceById( id )
	if ( instOrNull == null )
		return
	ArtViewerModelInstance inst = expect ArtViewerModelInstance( instOrNull )

	inst.rotationDelta[0] = rotYaw
	inst.rotationDelta[1] = rotPitch

	ArtViewer_UpdateEntityAngles( inst )

	
	
	
	spawnNode node = file.spawnNodes[ file.currentNode ]
	ArtViewer_SetEntityOrigin( inst, ArtViewer_NodeRelativeToWorldOrigin( <originX, originY, originZ>, node ) )
#endif
}




void function ClientCodeCallback_OVSetModelScale( int id, bool scaleEnabled, float scale )
{
#if ( DEV && !HEADLESS_PROG )
	ArtViewerModelInstance ornull instOrNull = OV_FindInstanceById( id )
	if ( instOrNull == null )
		return
	ArtViewerModelInstance inst = expect ArtViewerModelInstance( instOrNull )

	bool vfxStateChanged = ( inst.scaleEnabled != scaleEnabled )
	inst.scaleEnabled = scaleEnabled
	inst.scale = scale

	OV_ApplyModelScale( inst )

	
	
	
	
	
	if ( vfxStateChanged )
		OV_RefreshWeaponReactiveEffects( inst )

	
	
	OV_ReanchorScaledInstance( inst )
#endif
}

void function ClientCodeCallback_UpdateMousePos( float posX, float posY, bool imGuiFocused )
{
#if ( DEV && !HEADLESS_PROG )
	if ( IsControllerModeActive() )
		return

	float screenScaleXModifier = 1920.0 / file.screenWidth 
	float mousePosXAdjustedForScale  = posX * screenScaleXModifier

	float screenScaleYModifier = 1080.0 / file.screenHeight 
	float mousePosYAdjustedForScale  = posY * screenScaleYModifier

	if ( posX >= 0.0 && posY >= 0.0 && posX <= file.screenWidth && posY <= file.screenHeight && !imGuiFocused )
	{
		file.mouseDelta[0] = mousePosXAdjustedForScale - file.previousMousePos[0]
		file.mouseDelta[1] = mousePosYAdjustedForScale - file.previousMousePos[1]
	}

	file.previousMousePos[0] = mousePosXAdjustedForScale
	file.previousMousePos[1] = mousePosYAdjustedForScale

	bool leftDown = InputIsButtonDown( MOUSE_LEFT )
	bool middleDown = InputIsButtonDown( MOUSE_MIDDLE )
	bool rightDown = InputIsButtonDown( MOUSE_RIGHT )

	if ( leftDown && !middleDown && !rightDown )
		file.mouseMode = eArtViewerMouseMode.ROTATE
	else if ( middleDown && !leftDown && !rightDown )
		file.mouseMode = eArtViewerMouseMode.MOVE
	else if ( ( rightDown && !leftDown && !middleDown ) || ( leftDown && middleDown && !rightDown ) )
		file.mouseMode = eArtViewerMouseMode.ZOOM
	else
		file.mouseMode = eArtViewerMouseMode.NONE

	if ( file.mouseMode != eArtViewerMouseMode.NONE && file.mouseMode != eArtViewerMouseMode.ROTATE )
	{
		
		foreach ( id in file.selectedIds )
		{
			ArtViewerModelInstance ornull inst = OV_FindInstanceById( id )
			if ( inst == null )
				continue

			ArtViewerModelInstance selInst = expect ArtViewerModelInstance( inst )
			selInst.rotationVel[0] = 0
			selInst.rotationVel[1] = 0
		}
	}
#endif
}

void function ClientCodeCallback_InputMouseScrolled( bool up )
{
#if ( DEV && !HEADLESS_PROG )
	if ( up )
		file.mouseWheelNewValue++
	else
		file.mouseWheelNewValue--
#endif
}

void function ClientCodeCallback_ToggleModelInShadow( bool inShadow )
{
#if ( DEV && !HEADLESS_PROG )
	file.shouldBeInShadow = inShadow
	UpdateSunAngles( file.spawnNodes[ file.currentNode ].ang )
#endif
}

void function ClientCodeCallback_ToggleOutsourceCubemapSpheres( bool enableCubemapSpheres )
{
#if ( DEV && !HEADLESS_PROG )
	if ( enableCubemapSpheres )
	{
		file.cubemapSpheres.Show()
	}
	else
	{
		file.cubemapSpheres.Hide()
	}
#endif
}

#if ( DEV && !HEADLESS_PROG )




void function OVFocusCharacterSelectInstance( ArtViewerModelInstance inst )
{
	
	
	
	int prevFocusedId = characterSelectMenu.focusedInstId
	characterSelectMenu.focusedInstId = inst.id

	
	
	
	
	if ( prevFocusedId != inst.id )
	{
		ArtViewerModelInstance ornull prevOrNull = OV_FindInstanceById( prevFocusedId )
		if ( prevOrNull != null )
		{
			ArtViewerModelInstance prev = expect ArtViewerModelInstance( prevOrNull )
			ArtViewer_SetEntityOrigin( prev, characterSelectMenu.restoreViewModelPos )
			ArtViewer_SetEntityAngles( prev, characterSelectMenu.restoreViewModelAng )
			OVReanchorInstance( prev )
		}
	}

	characterSelectMenu.restoreViewModelPos = ArtViewer_GetEntityOrigin( inst )
	characterSelectMenu.restoreViewModelAng = inst.modelMover.GetAngles()
	characterSelectMenu.restoreViewModelNode = file.currentNode

	ArtViewer_SetEntityOrigin( inst, characterSelectMenu.modelNode.GetOrigin() )
	ArtViewer_SetEntityAngles( inst, characterSelectMenu.modelNode.GetAngles() )
	UpdateModelViewerSkin( inst )

	UpdateCharacterSelectLightingAndBackground( file.availableAssetSkins[ inst.currentAssetSkin ] )

	OVHideNonActiveInstances() 
}
#endif

void function ClientCodeCallback_ToggleCharacterSelectMenu( bool enableCharacterSelectMenu )
{
#if ( DEV && !HEADLESS_PROG )
		entity player = GetLocalClientPlayer()
		if ( enableCharacterSelectMenu )
		{
			ArtViewerModelInstance inst = OV_GetActiveInstance()
			if ( inst.currentAssetType != eAssetType.ASSETTYPE_CHARACTER )
				return

			
			
			if ( !file.showCharacterSelectMenu )
			{
				player.SetMenuCameraEntityWithAudio( characterSelectMenu.camera )
				file.showCharacterSelectMenu = true
				characterSelectMenu.focusedInstId = -1
			}

			OVFocusCharacterSelectInstance( inst )
			RuiSetVisible( characterSelectMenu.vignetteRui, true )
		}
		else
		{
			if ( !file.showCharacterSelectMenu )
				return

			file.showCharacterSelectMenu = false

			
			
			ArtViewerModelInstance ornull focusedOrNull = OV_FindInstanceById( characterSelectMenu.focusedInstId )
			if ( focusedOrNull != null )
			{
				ArtViewerModelInstance focused = expect ArtViewerModelInstance( focusedOrNull )
				ArtViewer_SetEntityOrigin( focused, characterSelectMenu.restoreViewModelPos )
				ArtViewer_SetEntityAngles( focused, characterSelectMenu.restoreViewModelAng )
				file.previousNode = characterSelectMenu.restoreViewModelNode

				
				
				
				
				if ( focused.id == file.activeId )
					UpdateModelViewerSkin( focused )
				else
					OVReanchorInstance( focused )
			}

			UpdateModelToCurrentEnvNode()
			OVRestoreAllInstanceVisibility() 

			player.SetMenuCameraEntityWithAudio( file.viewerCameraEntity )
			RuiSetVisible( characterSelectMenu.vignetteRui, false )
			characterSelectMenu.focusedInstId = -1
		}
#endif
}

#if ( DEV && !HEADLESS_PROG )



array<ItemFlavor> function OVGetActiveGladCardStances()
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()
	if ( inst.currentAssetType != eAssetType.ASSETTYPE_CHARACTER || file.availableAssets.len() == 0 )
		return []

	ItemFlavor character = file.availableAssets[ inst.currentAsset ]
	return GetValidItemFlavorsForLoadoutSlot( Loadout_GladiatorCardStance( character ) )
}




void function OVPushGladCardStanceUIToCode( array<ItemFlavor> stances )
{
	array<string> names = []
	foreach ( ItemFlavor stance in stances )
	{
		
		
		string locId = ItemFlavor_GetLongName( stance )
		if ( locId == "" )
			locId = ItemFlavor_GetShortName( stance )

		string displayName = Localize( locId )

		
		string idStr = locId
		if ( idStr.len() > 0 && idStr.slice( 0, 1 ) == "#" )
			idStr = idStr.slice( 1 )

		string label
		if ( displayName == "" || displayName == locId || displayName == idStr )
			label = ( idStr == "" ) ? ( "Pose " + string( names.len() + 1 ) ) : idStr 
		else
			label = displayName + " (" + idStr + ")"

		names.append( label )
	}

	UpdateOVGladCardStances( names, file.gladCardStanceSelection )
}







void function ArtViewer_ApplyGladCardContent()
{
	ArtViewerModelInstance inst = OV_GetActiveInstance()

	
	
	if ( inst.currentAssetType != eAssetType.ASSETTYPE_CHARACTER || file.availableAssets.len() == 0 )
	{
		SetNestedGladiatorCardOverrideCharacter( file.nestedGCHandle, null )
		SetNestedGladiatorCardOverrideSkin( file.nestedGCHandle, null )
		SetNestedGladiatorCardOverrideFrame( file.nestedGCHandle, null )
		SetNestedGladiatorCardOverrideStance( file.nestedGCHandle, null )
		return
	}

	ItemFlavor character = file.availableAssets[ inst.currentAsset ]
	SetNestedGladiatorCardOverrideCharacter( file.nestedGCHandle, character )

	
	if ( inst.currentAssetSkin >= 0 && inst.currentAssetSkin < file.availableAssetSkins.len() )
		SetNestedGladiatorCardOverrideSkin( file.nestedGCHandle, file.availableAssetSkins[ inst.currentAssetSkin ] )
	else
		SetNestedGladiatorCardOverrideSkin( file.nestedGCHandle, null )

	
	
	
	array<ItemFlavor> frames = GetValidItemFlavorsForLoadoutSlot( Loadout_GladiatorCardFrame( character ) )
	SetNestedGladiatorCardOverrideFrame( file.nestedGCHandle, frames.len() > 0 ? frames[0] : null )

	
	
	
	
	array<ItemFlavor> stances = OVGetActiveGladCardStances()

	if ( character != file.gladCardStanceChar )
	{
		file.gladCardStanceChar = character
		file.gladCardStanceSelection = 0
	}

	if ( file.gladCardStanceSelection < 0 || file.gladCardStanceSelection >= stances.len() )
		file.gladCardStanceSelection = 0

	SetNestedGladiatorCardOverrideStance( file.nestedGCHandle, stances.len() > 0 ? stances[ file.gladCardStanceSelection ] : null )

	
	OVPushGladCardStanceUIToCode( stances )
}
#endif





void function ClientCodeCallback_ToggleOutsourceGladCard( bool showGladCard )
{
#if ( DEV && !HEADLESS_PROG )
	
	
	
	
	
	
	DEV_GladiatorCards_ToggleForceMoving( showGladCard )

	if ( showGladCard )
	{
		ArtViewer_ApplyGladCardContent()
		ChangeNestedGladiatorCardOwner( file.nestedGCHandle, LocalClientEHI() )
	}

	RuiSetVisible( file.gladCardRui, showGladCard )
#endif
}




void function ClientCodeCallback_OVSetGladCardStance( int index )
{
#if ( DEV && !HEADLESS_PROG )
	array<ItemFlavor> stances = OVGetActiveGladCardStances()
	if ( index < 0 || index >= stances.len() )
		return

	file.gladCardStanceSelection = index
	SetNestedGladiatorCardOverrideStance( file.nestedGCHandle, stances[ index ] )
#endif
}

#if ( DEV && !HEADLESS_PROG )
entity function DEV_OutsourceViewer_GetCameraEntity()
{
	return file.viewerCameraEntity
}

string function DEV_OutsourceViewer_GetCameraSerializationString()
{
	if ( file.viewerCameraEntity == null )
		return ""

	ArtViewerModelInstance inst = OV_GetActiveInstance()
	spawnNode node = file.spawnNodes[ file.currentNode ]
	vector rightVec = CrossProduct( <0, 0, 1>, file.zoomNormVec )

	vector modelPos = RotateVector( inst.modelMover.GetOrigin() - node.pos, <0, 90.0 - file.viewerCameraEntity.GetAngles().y, 0> )
	vector modelRot = inst.modelMover.GetAngles() - node.ang
	float camZoom = file.lastZoomVal
	float camFOV = file.viewerCameraEntity.GetCameraFOV()
	return format( "%f,%f,%f,%f,%f,%f,%f,%f", modelPos.x, modelPos.y, modelPos.z, modelRot.x, modelRot.y, modelRot.z, camZoom, camFOV )
}

void function DEV_OutsourceViewer_SetCameraData( vector modelPos, vector modelRot, float camFOV, float camZoom )
{
	if ( file.viewerCameraEntity == null )
		return

	ArtViewerModelInstance inst = OV_GetActiveInstance()
	spawnNode node = file.spawnNodes[ file.currentNode ]
	vector rightVec = CrossProduct( <0, 0, 1>, file.zoomNormVec )

	ArtViewer_SetEntityOrigin( inst, node.pos + modelPos.x * rightVec + modelPos.y * file.zoomNormVec + <0, 0, modelPos.z> )
	ArtViewer_SetEntityAngles( inst, node.ang + modelRot )

	file.viewerCameraEntity.SetTargetFOV( camFOV, false, 0, 0 )

	file.lastZoomVal = camZoom;
	SetupCamZoom( false );
}

string function DEV_OutsourceViewer_SetAsset( string assetStr, bool isDefault )
{
	bool succeeded = false

	try
	{
		if ( isDefault )
		{
			asset setAsset = GetAssetFromString( assetStr )

			if ( !IsValidItemFlavorSettingsAsset( setAsset ) )
			{
				return "Asset was not an item flavor"
			}

			ItemFlavor setAssetFlavor = GetItemFlavorByAsset( setAsset )

			int flavorIndex = 0
			foreach ( assetFlavor in file.availableAssets )
			{
				if ( assetFlavor == setAssetFlavor )
				{
					ClientCodeCallback_UpdateOutsourceModel( ARTVIEWER_PROPERTIES_ASSET, flavorIndex )
					OV_GetActiveInstance().viewerModel.ClearClientSkinOverride()
					succeeded = true
					break
				}

				flavorIndex++
			}

			if ( !succeeded )
				return "Failed to set asset to " + assetStr
		}
		else
		{
			ItemFlavor focusFlavor = GetItemFlavorByGRXRef( assetStr )
			int flavorIndex = 0

			if ( OV_GetActiveInstance().currentAssetType != eAssetType.ASSETTYPE_CHARM )
			{
				ItemFlavor ornull parentFlavor = ItemFlavor_GetParentFlavor( focusFlavor )

				if ( parentFlavor == null )
					return "Non-existent parent flavor"

				foreach ( assetFlavor in file.availableAssets )
				{
					if ( assetFlavor == parentFlavor )
					{
						ClientCodeCallback_UpdateOutsourceModel( ARTVIEWER_PROPERTIES_ASSET, flavorIndex )
						succeeded = true
						break
					}

					flavorIndex++
				}

				if ( !succeeded )
					return "Failed to set asset to parent asset of grx " + assetStr

				flavorIndex = 0

				foreach ( skinFlavor in file.availableAssetSkins )
				{
					if ( skinFlavor == focusFlavor )
					{
						ClientCodeCallback_UpdateOutsourceModel( ARTVIEWER_PROPERTIES_SKIN, flavorIndex )
						RefreshSkinItemFlavorsForCurrentAsset() 
						succeeded = true
						break
					}

					flavorIndex++
				}

				if ( !succeeded )
					return "Failed to set skin to grx " + assetStr
			}
			else
			{
				foreach ( assetFlavor in file.availableAssets )
				{
					if ( assetFlavor == focusFlavor )
					{
						ClientCodeCallback_UpdateOutsourceModel( ARTVIEWER_PROPERTIES_ASSET, flavorIndex )
						succeeded = true
						break
					}

					flavorIndex++
				}

				if ( !succeeded )
					return "Failed to set asset to grx " + assetStr
			}
		}
	}
	catch ( e )
	{
		return string( e )
	}

	file.shouldResetCameraOnModelUpdate = false
	return ""
}
#endif
