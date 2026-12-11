global function CLEndorsementAnnouncementQueue_Init
global function EndorsementAnnouncement_QueueItem

global function EndorsementAnnouncement_OnLevelUp


const float MESSAGE_DURATION = 4.0
const float OUTRO_DURATION = 1.05
const vector MESSAGE_SIZE = <154, 50, 0>
const string ENDORSEMENT_ANNOUNCEMENT_QUEUE_KEY = "EndorsementAnnouncement"


const string ENDORSEMENT_ANNOUNCEMENT_SELECT_SFX_1P = "Unhinged_WildcardStation_UI_Select_Last_1P"


struct
{

		float messageDurationShortProgressive = 8.0
		float messageDurationLongProgressive = 11.0

} tuning

struct {
	int queueId = -1
	int count = 0


	HudNotificationQueueItem ornull activeProgressiveItem = null
	array<int> shownProgEndorsementIDs = []

} file

void function CLEndorsementAnnouncementQueue_Init()
{
	bool quadsPosition = false








	RegisterTuningStruct( "tuning", "cl_endorsement_announcement_queue_" )

	file.queueId = HudNotificationQueue_CreateAndRegisterQueue( ENDORSEMENT_ANNOUNCEMENT_QUEUE_KEY )

	HudNotificationQueueConfiguration configSettings = HudNotificationQueue_GetConfigure( file.queueId )
	configSettings.maxVisibleItems = 3
	configSettings.allowIndirectUpdates = true
	configSettings.padding = 2
	configSettings.stackDirection = eHudNotificationQueueStackDirection.BOTTOM_TO_TOP
	configSettings.itemAnchorPin = <0, 1.0, 0>
	configSettings.screenSpacePin = <0.0, 1.0, 0.0>
	configSettings.startPosition = quadsPosition ? < 50, -450, 0 > : < 50, -350, 0 >

	configSettings.itemUpdatesRefreshDuration = true
	configSettings.padding = 8
	configSettings.startPosition = < 50, -400, 0 >


#if SUPPORTS_COMPACT_UI

        if ( IsUsingCompactUILayout() )

           configSettings.startPosition = < 50, -430, 0 >
#endif

	HudNotificationQueue_Configure( file.queueId, configSettings )
}

void function EndorsementAnnouncement_QueueItem( entity player, int endorsementID, bool isLocalPlayer = false )
{
	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromID( endorsementID )

	HudNotificationQueueItem queueItem
	queueItem.ruiAsset = isLocalPlayer ? $"ui/endorsement_announcement_local.rpak" : $"ui/endorsement_announcement.rpak"
	queueItem.key = string( endorsementID )
	queueItem.size = MESSAGE_SIZE
	queueItem.duration = MESSAGE_DURATION
	queueItem.outroDuration = OUTRO_DURATION
	
	queueItem.priority = isLocalPlayer ? eHudNotificationQueuePriority.CRITICAL : eHudNotificationQueuePriority.LOW

	ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_Character() )
	asset legendIcon     = CharacterClass_GetGalleryPortrait( character )


	bool isFirstAppearance = file.shownProgEndorsementIDs.find( endorsementID ) == -1
	if ( isFirstAppearance )
		file.shownProgEndorsementIDs.append( endorsementID )


	queueItem.ruiArgs = {
		["legendIcon"] 			= HudNotificationQueue_CreateRuiArg( "legendIcon", legendIcon  ),
		["endorsementIcon"] 	= HudNotificationQueue_CreateRuiArg( "endorsementIcon", endorsementDefinition.endorsementIcon  ),
		["duration"] 			= HudNotificationQueue_CreateRuiArg( "duration", queueItem.duration ),
		["teamMemberIndex"] 	= HudNotificationQueue_CreateRuiArg( "teamMemberIndex", player.GetTeamMemberIndex() ),

		["isFirstAppearance"] 	= HudNotificationQueue_CreateRuiArg( "isFirstAppearance", isFirstAppearance ),

	}


	if ( Endorsements_IsEndorsementProgressiveByType( endorsementDefinition.endorsementType ) && EndorsementProgressive_IsEnabled() )
	{
		queueItem.duration = !isFirstAppearance ? tuning.messageDurationShortProgressive : tuning.messageDurationLongProgressive
		queueItem.ruiAsset = $"ui/endorsement_announcement_local_progressive.rpak"
		queueItem.size = <154, 70, 0>

		int endorsementId = endorsementID
		int endorsementIndex = Endorsements_GetPlayerEndorsementSlot( player, endorsementID )
		float nextLevelMilestone = EndorsementProgressive_GetNextLevelMilestone( endorsementID )
		string endorsementName = endorsementDefinition.displayName

		string netVarStr = "EndorsementProgressive_EndorsementProgress_" + endorsementIndex

		queueItem.onIntro = void function( HudNotificationQueueItem item ) : ( endorsementId, endorsementIndex, nextLevelMilestone, endorsementName, isFirstAppearance )
		{
			if ( !RuiIsAlive( item.ruiInstance ) )
				return

			string progressiveEndorsementSlot = "EndorsementProgressive_EndorsementProgress_" + endorsementIndex
			entity player = GetLocalViewPlayer()

			EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromID( endorsementId )


			RuiTrackFloat( item.ruiInstance, "progress", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( progressiveEndorsementSlot ) )
			RuiSetFloatIfExists( item.ruiInstance, "nextLevelMilestone", nextLevelMilestone )
			RuiSetIntIfExists( item.ruiInstance, "level", EndorsementProgressive_GetLevelForProgress( endorsementId, player.GetPlayerNetInt( progressiveEndorsementSlot ) ) )
			RuiSetStringIfExists( item.ruiInstance, "displayName", endorsementName )
			RuiSetStringIfExists( item.ruiInstance, "subDescription", Endorsements_GetSubDescription( endorsementId ) )

			RuiSetStringIfExists( item.ruiInstance, "standardPower", Endorsements_GetStandardPower( endorsementId ) )
			RuiSetStringIfExists( item.ruiInstance, "enhancedPower", Endorsements_GetEnhancedPower( endorsementId ) )









			RuiSetBoolIfExists( item.ruiInstance, "isFirstAppearance", isFirstAppearance )

			int progress = EndorsementProgressive_GetEndorsementProgressForClientPlayer( endorsementId )
			if ( progress >= nextLevelMilestone && !isFirstAppearance )
				RuiSetGameTimeIfExists( item.ruiInstance, "levelUpStartTime", Time() )

			if ( isFirstAppearance )
			{
				EmitSoundOnEntity( player, ENDORSEMENT_ANNOUNCEMENT_SELECT_SFX_1P )
			}
		}

		queueItem.onUpdate = void function( bool isVisible, HudNotificationQueueItem item ) : ( endorsementId, isFirstAppearance, nextLevelMilestone, endorsementIndex )
		{
			
			RuiSetBoolIfExists( item.ruiInstance, "isFirstAppearance", isFirstAppearance )

			int progress = EndorsementProgressive_GetEndorsementProgressForClientPlayer( endorsementId )
			if ( progress >= nextLevelMilestone && !isFirstAppearance )
				RuiSetGameTimeIfExists( item.ruiInstance, "levelUpStartTime", Time() )
		}

		queueItem.onOutro = void function( HudNotificationQueueItem item ) : ( endorsementId, isFirstAppearance, nextLevelMilestone )
		{
			RuiSetBoolIfExists( item.ruiInstance, "isFirstAppearanceOutro", true )

			int progress = EndorsementProgressive_GetEndorsementProgressForClientPlayer( endorsementId )
			if ( progress >= nextLevelMilestone && !isFirstAppearance )
				RuiSetBoolIfExists( item.ruiInstance, "levelUpAnimOutro", true )

			file.activeProgressiveItem = null
			Endorsements_SetLevelUpHUDNotifFalse()
		}

		file.activeProgressiveItem = queueItem
	}



	if ( GamemodeVariant_UH_HalloweenS30_IsEnabled() )
	{
		queueItem.ruiAsset = $"ui/endorsement_announcement_description.rpak"
		queueItem.size = <154, 70, 0>
		queueItem.duration = 10.0

		string endorsementName = endorsementDefinition.displayName
		string endorsementDescription = endorsementDefinition.displayDescription

		queueItem.onIntro = void function( HudNotificationQueueItem item ) : ( endorsementName, endorsementDescription )
		{
			if ( !RuiIsAlive( item.ruiInstance ) )
				return

			RuiSetStringIfExists( item.ruiInstance, "endorsementName", endorsementName )
			RuiSetStringIfExists( item.ruiInstance, "endorsementDescription", endorsementDescription )
		}
	}


	HudNotificationQueue_QueueItem( file.queueId, queueItem, ePersistenceContext.PLAYER )
}


void function EndorsementAnnouncement_OnLevelUp()
{
	if ( file.activeProgressiveItem == null )
		return

	HudNotificationQueueItem item = expect HudNotificationQueueItem( file.activeProgressiveItem )
	HudNotificationQueue_UpdateItem( item )
}
      