
global function ShAnimatedBackground_Init


global function AnimatedBackground_GetForIdentifier
global function AnimatedBackground_GetRui
global function AnimatedBackground_GetIntroFrames
global function AnimatedBackground_GetTotalFrames
global function AnimatedBackground_GetType
global function AnimatedBackground_GetIdentifiers
global function AnimatedBackground_GetBaseEvent
global function AnimatedBackground_GetStoreMilestoneEvent



global function AnimatedBackground_Create
global function AnimatedBackground_Destroy
#if DEV
global function AnimatedBackground_DevCreate
#endif



global enum eAnimatedBackgroundType
{
	CUSTOM
	EVENT
	STORE
	GAMEMODE
}




global struct AnimatedBackground
{
	ItemFlavor&   animatedBackground
	int           type
	array<string> identifiers
	asset         rui
	int           introFrames
	int           totalFrames
}

struct FileStruct_LifetimeLevel
{
	
	
	
	
	
	
	
	
	
	
	
	table<ItemFlavor, AnimatedBackground> animatedBackgroundSetMap
}

FileStruct_LifetimeLevel& fileLevel






const float ANIMATED_BACKGROUND_ASPECT           = 1920.0 / 1080.0 
const float ANIMATED_BACKGROUND_DISTANCE         = 700.0 

struct
{
	
	var   animatedBackgroundTopo
	var   animatedBackgroundRui
	table signalDummy
	bool  followSignalRegistered = false
} fileClient

void function AnimatedBackground_RegisterFollowSignal()
{
	if ( fileClient.followSignalRegistered )
	{
		return
	}

	RegisterSignal( "EndAnimatedBackgroundFollow" )
	fileClient.followSignalRegistered = true
}






void function ShAnimatedBackground_Init()
{
	FileStruct_LifetimeLevel newFileLevel
	fileLevel = newFileLevel

	AddCallback_RegisterRootItemFlavors( void function() {
		foreach ( asset animatedBackgroundAsset in GetBaseItemFlavorsFromArray( "animatedBackgrounds" ) )
		{
			RegisterItemFlavorFromSettingsAsset( animatedBackgroundAsset )
		}
	} )

	AddCallback_OnItemFlavorRegistered( eItemType.animated_background, AnimatedBackground_OnItemFlavorRegistered )
	AddCallbackOrMaybeCallNow_OnAllItemFlavorsRegistered( AnimatedBackground_PopulateExistingAnimatedBackgrounds )


		AnimatedBackground_RegisterFollowSignal()

}




void function AnimatedBackground_OnItemFlavorRegistered( ItemFlavor animatedBackground )
{
	Assert( ItemFlavor_GetType( animatedBackground ) == eItemType.animated_background )

	AnimatedBackground info
	info.animatedBackground = animatedBackground

	fileLevel.animatedBackgroundSetMap[ animatedBackground ] <- info
}




void function AnimatedBackground_PopulateExistingAnimatedBackgrounds()
{
	foreach ( ItemFlavor animatedBackground, AnimatedBackground info in fileLevel.animatedBackgroundSetMap )
	{
		info.type        = AnimatedBackground_GetType( animatedBackground )
		info.identifiers = AnimatedBackground_GetIdentifiers( animatedBackground )
		info.rui         = AnimatedBackground_GetRui( animatedBackground )
		info.introFrames = AnimatedBackground_GetIntroFrames( animatedBackground )
		info.totalFrames = AnimatedBackground_GetTotalFrames( animatedBackground )
	}
}






AnimatedBackground ornull function AnimatedBackground_GetForIdentifier( string identifier )
{
	if ( identifier == "" )
		return null

	foreach ( ItemFlavor animatedBackground, AnimatedBackground info in fileLevel.animatedBackgroundSetMap )
	{
		if ( info.identifiers.contains( identifier ) )
			return info
	}

	return null
}



asset function AnimatedBackground_GetRui( ItemFlavor animatedBackground )
{
	Assert( ItemFlavor_GetType( animatedBackground ) == eItemType.animated_background )

	asset ruiAsset = GetGlobalSettingsAsset( ItemFlavor_GetAsset( animatedBackground ), "ruiAsset" )
	if ( ruiAsset == $"" )
		return $""

	
	
	
	array<string> parts = split( string( ruiAsset ), "/" )
	if ( parts.len() == 0 )
		return $""

	string baseName = parts[ parts.len() - 1 ]
	if ( baseName.endswith( ".rpak" ) )
		baseName = baseName.slice( 0, baseName.len() - 5 )

	return CastStringToAsset( "ui/" + baseName + ".rpak" )
}



int function AnimatedBackground_GetIntroFrames( ItemFlavor animatedBackground )
{
	Assert( ItemFlavor_GetType( animatedBackground ) == eItemType.animated_background )
	return GetGlobalSettingsInt( ItemFlavor_GetAsset( animatedBackground ), "introFrames" )
}



int function AnimatedBackground_GetTotalFrames( ItemFlavor animatedBackground )
{
	Assert( ItemFlavor_GetType( animatedBackground ) == eItemType.animated_background )
	return GetGlobalSettingsInt( ItemFlavor_GetAsset( animatedBackground ), "totalFrames" )
}



int function AnimatedBackground_GetType( ItemFlavor animatedBackground )
{
	Assert( ItemFlavor_GetType( animatedBackground ) == eItemType.animated_background )

	string typeString = GetGlobalSettingsString( ItemFlavor_GetAsset( animatedBackground ), "type" )
	if ( typeString in eAnimatedBackgroundType )
		return eAnimatedBackgroundType[ typeString ]

	Warning( "Animated background \"%s\" has invalid type \"%s\", defaulting to EVENT. Valid types:\n%s",
		string( ItemFlavor_GetAsset( animatedBackground ) ), typeString, GetAllEnumValues( "eAnimatedBackgroundType" ).join( "\n" ) )
	return eAnimatedBackgroundType.EVENT
}








array<string> function AnimatedBackground_GetIdentifiers( ItemFlavor animatedBackground )
{
	Assert( ItemFlavor_GetType( animatedBackground ) == eItemType.animated_background )

	array<string> identifiers

	
	
	
	if ( AnimatedBackground_GetType( animatedBackground ) == eAnimatedBackgroundType.EVENT )
	{
		ItemFlavor ornull baseEvent = AnimatedBackground_GetBaseEvent( animatedBackground )
		if ( baseEvent != null )
			identifiers.append( string( ItemFlavor_GetGUID( expect ItemFlavor( baseEvent ) ) ) )

		ItemFlavor ornull storeMilestoneEvent = AnimatedBackground_GetStoreMilestoneEvent( animatedBackground )
		if ( storeMilestoneEvent != null )
			identifiers.append( string( ItemFlavor_GetGUID( expect ItemFlavor( storeMilestoneEvent ) ) ) )

		return identifiers
	}

	string identifier = GetGlobalSettingsString( ItemFlavor_GetAsset( animatedBackground ), "identifier" )
	if ( identifier != "" )
		identifiers.append( identifier )

	return identifiers
}





ItemFlavor ornull function AnimatedBackground_GetBaseEvent( ItemFlavor animatedBackground )
{
	Assert( ItemFlavor_GetType( animatedBackground ) == eItemType.animated_background )

	asset baseEventAsset = GetGlobalSettingsAsset( ItemFlavor_GetAsset( animatedBackground ), "baseEvent" )
	if ( baseEventAsset == $"" )
		return null

	if ( IsValidItemFlavorSettingsAsset( baseEventAsset ) )
		return GetItemFlavorByAsset( baseEventAsset )

	return null
}





ItemFlavor ornull function AnimatedBackground_GetStoreMilestoneEvent( ItemFlavor animatedBackground )
{
	Assert( ItemFlavor_GetType( animatedBackground ) == eItemType.animated_background )

	if ( !GetGlobalSettingsBool( ItemFlavor_GetAsset( animatedBackground ), "hasStoreMilestoneEvent" ) )
		return null

	asset storeMilestoneEventAsset = GetGlobalSettingsAsset( ItemFlavor_GetAsset( animatedBackground ), "storeMilestoneEvent" )
	if ( storeMilestoneEventAsset == $"" )
		return null

	if ( IsValidItemFlavorSettingsAsset( storeMilestoneEventAsset ) )
		return GetItemFlavorByAsset( storeMilestoneEventAsset )

	return null
}















var function AnimatedBackground_Create( string identifier )
{
	AnimatedBackground ornull infoOrNull = AnimatedBackground_GetForIdentifier( identifier )
	if ( infoOrNull == null )
		return null
	AnimatedBackground info = expect AnimatedBackground( infoOrNull )

	if ( info.rui == $"" )
		return null

	return AnimatedBackground_CreateWorldspacePlane( info.rui, info.introFrames, info.totalFrames )
}

#if DEV



var function AnimatedBackground_DevCreate( string ruiName )
{
	asset ruiAsset = CastStringToAsset( "ui/" + ruiName + ".rpak" )
	return AnimatedBackground_CreateWorldspacePlane( ruiAsset, 90, 720 )
}
#endif



var function AnimatedBackground_CreateWorldspacePlane( asset ruiAsset, int introNumFrames, int totalNumFrames )
{
	if ( !IsValid( clGlobal.menuCamera ) )
		return null

	
	AnimatedBackground_Destroy()

	
	
	fileClient.animatedBackgroundTopo = CreateRUITopology_Worldspace( clGlobal.menuCamera.GetOrigin(), clGlobal.menuCamera.GetAngles(), 1.0, 1.0 )
	fileClient.animatedBackgroundRui  = RuiCreate( ruiAsset, fileClient.animatedBackgroundTopo, RUI_DRAW_WORLD, 0 )

	
	RuiSetIntIfExists( fileClient.animatedBackgroundRui, "introNumFrames", introNumFrames )
	RuiSetIntIfExists( fileClient.animatedBackgroundRui, "totalNumFrames", totalNumFrames )

	
	RuiSetFloatIfExists( fileClient.animatedBackgroundRui, "startTime", Time() )

	AnimatedBackground_ApplyTransform()
	thread AnimatedBackground_FollowCameraThread()

	return fileClient.animatedBackgroundRui
}





void function AnimatedBackground_FollowCameraThread()
{
	Signal( fileClient.signalDummy, "EndAnimatedBackgroundFollow" )
	EndSignal( fileClient.signalDummy, "EndAnimatedBackgroundFollow" )

	while ( fileClient.animatedBackgroundTopo != null )
	{
		AnimatedBackground_ApplyTransform()
		WaitFrame()
	}
}






void function AnimatedBackground_ApplyTransform()
{
	if ( fileClient.animatedBackgroundTopo == null || !IsValid( clGlobal.menuCamera ) )
		return

	float distance = ANIMATED_BACKGROUND_DISTANCE
	vector angles  = clGlobal.menuCamera.GetAngles()
	vector origin  = clGlobal.menuCamera.GetOrigin() + AnglesToForward( angles ) * distance

	
	
	
	float fov          = clGlobal.menuCamera.GetCameraFOV()
	float tanHalfVert  = tan( fov * 0.5 * PI / 180.0 ) * ( 3.0 / 4.0 )

	UISize screenSize  = GetScreenSize()
	float screenAspect = float( screenSize.width ) / float( screenSize.height )

	float screenHeight = 2.0 * distance * tanHalfVert
	float screenWidth  = screenHeight * screenAspect

	
	
	float width      = screenWidth
	float coverWidth = screenHeight * ANIMATED_BACKGROUND_ASPECT
	if ( coverWidth > width )
		width = coverWidth
	float height = width / ANIMATED_BACKGROUND_ASPECT

	UpdateRUITopologyPos_Worldspace( fileClient.animatedBackgroundTopo, origin, angles, width, height )
}

void function AnimatedBackground_Destroy()
{
	AnimatedBackground_RegisterFollowSignal()
	Signal( fileClient.signalDummy, "EndAnimatedBackgroundFollow" )

	if ( fileClient.animatedBackgroundRui != null )
	{
		RuiDestroyIfAlive( fileClient.animatedBackgroundRui )
		fileClient.animatedBackgroundRui = null
	}

	if ( fileClient.animatedBackgroundTopo != null )
	{
		RuiTopology_Destroy( fileClient.animatedBackgroundTopo )
		fileClient.animatedBackgroundTopo = null
	}
}


