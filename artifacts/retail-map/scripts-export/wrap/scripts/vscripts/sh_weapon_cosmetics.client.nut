global function ShWeaponCosmetics_LevelInit

global function Loadout_WeaponSkin
global function Loadout_GetEquippedWeaponAddOn
global function Loadout_GetLore
global function WeaponSkin_GetWorldModel
global function WeaponSkin_GetViewModel
global function WeaponSkin_HasStoryBlurb
global function WeaponSkin_GetStoryBlurbBodyText
global function WeaponSkin_GetSkinName
global function WeaponSkin_GetCamoIndex
global function WeaponSkin_GetHackyRUISchemeIdentifier
global function WeaponSkin_DoesReactToKills
global function WeaponSkin_ShouldDisplayVideoOnInspect

global function WeaponSkin_GetReactToKillsLevelCount
global function WeaponSkin_GetReactToKillsDataForLevel

global function WeaponSkin_GetSortOrdinal
global function WeaponSkin_GetWeaponFlavor
global function WeaponSkin_GetVideo
global function WeaponSkin_GetStoreImage
global function WeaponSkin_GetMenuAnimSeq

global function WeaponSkin_HasVoice
global function WeaponSkin_GetVoice

global function WeaponSkin_PlayerOwnsAnyWithVoice


global function WeaponSkin_IsMythicWeapon
global function WeaponSkin_IsOrdnanceSkin

global function WeaponSkin_SetIsMythicMod

global function Loadout_WeaponCharm
global function WeaponCharm_IsTheEmpty
global function WeaponCharm_GetCharmModel
global function WeaponCharm_HasStoryBlurb
global function WeaponCharm_GetStoryBlurbBodyText
global function WeaponCharm_GetAttachmentName
global function WeaponCharm_GetSortOrdinal
global function GetWeaponThatCharmIsCurrentlyEquippedToForPlayer






global function WeaponAddon_DoesKnockFX 


global function WeaponAddon_GetKnockFXAttachmentNameHuman
global function WeaponAddon_GetKnockFXAttachmentNameMech
global function WeaponAddon_GetKnockFXHuman
global function WeaponAddon_GetKnockFXMech
global function WeaponAddOn_GetKOSound1Pv3P
global function WeaponAddOn_GetKOSound3Pv3P






global function WeaponCosmetics_Apply
global function WeaponCosmetics_ApplyModelAndSkin
global function WeaponCosmetics_ApplySkinOnly

#if DEV
global function DEV_TestWeaponSkinData
global function DEV_GetCharmForCurrentWeapon
global function DEV_SetCharmForCurrentWeapon
global function DEV_SetWeaponLightDebugState
global function DEV_GetWeaponLightRigOffset
#endif





global function AddCallback_UpdatePlayerWeaponEffects
global function ServerCallback_UpdatePlayerWeaponEffects
global function GetCharmForWeaponEntity
global function DestroyCharmForWeaponEntity
global function UpdateWeaponLights



global function WeaponSkin_ShouldHideIfLocked



global function Loadout_WeaponAddOn
global function WeaponAddOn_GetAllAddOnsForWeapon
global function WeaponAddOn_WeaponHasEquippableAddOn
global function WeaponAddOn_WeaponHasEquippableDoesKnockFXAddOn
global function WeaponAddOn_IsTheEmpty



const array<int> GUID_USE_WORLD_MODEL =
[
	1725531147, 
]










global struct WeaponReactiveControlPoint
{
	int index
	int type
	string attachName
	int attachType
	vector value
}

global struct WeaponReactiveControlPointCollection
{
	array<WeaponReactiveControlPoint> controlPoints
}

global struct WeaponReactiveKillsData
{
	int                killCount
	string             killSoundEvent1p
	string             killSoundEvent3p
	string             persistentSoundEvent1p
	string             persistentSoundEvent3p
	float              emissiveIntensity
	array<asset>       killFX1PList
	array<asset>       killFX3PList
	array<string>      killFXAttachmentList
	array<asset>       transitionFX1PList
	array<asset>       transitionFX3PList
	array<string>      transitionFXAttachmentList
	array<asset>       persistentFX1PList
	array<asset>       persistentFX3PList
	array<string>      persistentFXAttachmentList
	array<WeaponReactiveControlPointCollection> persistentFXControlPointCollectionList
	array<asset>       persistentLobbyFX3PList
	array<string>      persistentLobbyFXAttachmentList
	array<WeaponReactiveControlPointCollection> persistentLobbyFXControlPointCollectionList
	table<string, int> bodygroupSubmodelIdxMap
	array<string>      weaponModsToAdd
	array<string>      weaponModsToRemove
}







global const int ORDNANCE_CATEGORY_GUID = 1487808783
global const array< int > ORDNANCE_WEAPON_GUIDS = [ 126741601, 1725531147, 182426403 ]


global const vector WEAPON_LIGHT_RIG_OFFSET = <215, -45, 180> 
global const vector WEAPON_OVERVIEW_LIGHT_RIG_OFFSET = <0, 180, 0 >
global const vector WEAPON_SKIN_PREVIEW_LIGHT_RIG_OFFSET = <0, 90, 0> 
const asset LIGHT_RIG_MDL = $"mdl/empty/lights/empty_lights.rmdl"
const array< string > LIGHT_NAMES = [
	"LIGHT_1",
	"LIGHT_2",
	"LIGHT_3",
	"LIGHT_4",
]

const array<string> ROOM_LIGHT_NAMES = [
	"char_sel_light_key",
	"char_sel_light_fill",
	"char_sel_light_rim_l",
	"char_sel_light_rim_r",
]

global const string WEAPON_LIGHT_SIGNAL_NAME = "UpdateWeaponLights"


struct FileStruct_LifetimeLevel
{
	bool hasSetupCharms = false
	array<ItemFlavor> allCharms

	table<ItemFlavor, LoadoutEntry>             loadoutWeaponSkinSlotMap
	table<ItemFlavor, LoadoutEntry>             loadoutWeaponCharmSlotMap
	table<ItemFlavor, LoadoutEntry>	            loadoutWeaponAddOnSlotMap
	table<ItemFlavor, int>                      cosmeticFlavorSortOrdinalMap


		table<ItemFlavor, table<asset, int> > weaponModelLegendaryIndexMapMap
		table<ItemFlavor, int>                weaponSkinLegendaryIndexMap



		table<entity, entity>    menuWeaponCharmEntityMap


	table< ItemFlavor, array< ItemFlavor > > weaponAddOnsMap 
}
FileStruct_LifetimeLevel& fileLevel

struct
{
	array< void functionref(entity, ItemFlavor, ItemFlavor) > callbacks_UpdatePlayerWeaponCosmetics
	array< void functionref( entity ) > callback_UpdatePlayerWeaponEffects
} file






void function ShWeaponCosmetics_LevelInit()
{
	FileStruct_LifetimeLevel newFileLevel
	fileLevel = newFileLevel

	AddCallback_OnItemFlavorRegistered( eItemType.loot_main_weapon, OnItemFlavorRegistered_LootMainWeapon )
	


	Remote_RegisterServerFunction( "ClientCallback_WeaponCosmeticsApply", "int", WEAPON_INVENTORY_SLOT_PRIMARY_0, WEAPON_INVENTORY_SLOT_PRIMARY_1 )
	Remote_RegisterClientFunction( "ServerCallback_UpdatePlayerWeaponEffects", "entity" )



		RegisterSignal( WEAPON_LIGHT_SIGNAL_NAME )

}


void function OnItemFlavorRegistered_LootMainWeapon( ItemFlavor weaponFlavor )
{
	bool isOrdnance = WeaponItemFlavor_GetStatsCategory( weaponFlavor ) == WEAPON_STAT_CATEGORY_ORDNANCE

	
	{
		array<ItemFlavor> skinList = RegisterReferencedItemFlavorsFromArray( weaponFlavor, "skins", "flavor" )
		MakeItemFlavorSet( skinList, fileLevel.cosmeticFlavorSortOrdinalMap, true )
		foreach( ItemFlavor skin in skinList )
		{
			int quality = ItemFlavor_GetQuality( skin )
			if ( quality == eRarityTier.NONE || quality >= eRarityTier.LEGENDARY ) 
				SetupWeaponSkin( skin )
		}

		LoadoutEntry entry = RegisterLoadoutSlot( eLoadoutEntryType.ITEM_FLAVOR, "weapon_skin_for_" + ItemFlavor_GetGUIDString( weaponFlavor ), eLoadoutEntryClass.WEAPON )
		entry.category     = eLoadoutCategory.WEAPON_SKINS
#if DEV
			entry.pdefSectionKey = "weapon " + ItemFlavor_GetGUIDString( weaponFlavor )
			entry.DEV_name       = DEV_ItemFlavor_GetCleanedAssetPath( weaponFlavor ) + " Skin"
#endif
		entry.defaultItemFlavor   = isOrdnance ? skinList[0] : skinList[1] 
		entry.favoriteItemFlavor  = skinList[0]
		entry.validItemFlavorList = skinList
		entry.isSlotLocked        = bool function( EHI playerEHI ) {
			return !IsLobby()
		}
		entry.networkTo           = eLoadoutNetworking.PLAYER_EXCLUSIVE
		entry.maxFavoriteCount    = isOrdnance ? 0 : NUM_FAVORITES_MAX_COUNT
















		AddCallback_ItemFlavorLoadoutSlotDidChange_AnyPlayer( entry, void function( EHI playerEHI, ItemFlavor skin ) : ( weaponFlavor, entry ) {



		} )
		fileLevel.loadoutWeaponSkinSlotMap[weaponFlavor] <- entry
	}

	
	{
		array<ItemFlavor> charmList = fileLevel.allCharms
		if ( !fileLevel.hasSetupCharms ) 
		{
			charmList = RegisterReferencedItemFlavorsFromArray( weaponFlavor, "charms", "flavor" )
			MakeItemFlavorSet( charmList, fileLevel.cosmeticFlavorSortOrdinalMap, true )
			foreach ( ItemFlavor charm in charmList )
			{
				SetupWeaponCharm( charm )
			}
			fileLevel.allCharms      = charmList
			fileLevel.hasSetupCharms = true
		}

		LoadoutEntry charmEntry = RegisterLoadoutSlot( eLoadoutEntryType.ITEM_FLAVOR, "weapon_charm_for_" + ItemFlavor_GetGUIDString( weaponFlavor ), eLoadoutEntryClass.WEAPON )
		charmEntry.category     = eLoadoutCategory.WEAPON_CHARMS
#if DEV
			charmEntry.pdefSectionKey = "weapon " + ItemFlavor_GetGUIDString( weaponFlavor )
			charmEntry.DEV_name       = DEV_ItemFlavor_GetCleanedAssetPath( weaponFlavor ) + " Charm"
#endif
		charmEntry.defaultItemFlavor    = charmList[0]
		charmEntry.validItemFlavorList  = isOrdnance ? [ charmList[0] ] : charmList
		charmEntry.isSlotLocked         = bool function( EHI playerEHI ) {
			return !IsLobby()
		}
		charmEntry.networkTo            = eLoadoutNetworking.PLAYER_EXCLUSIVE
		charmEntry.isItemFlavorUnlocked = bool function( EHI playerEHI, ItemFlavor flavor, bool shouldIgnoreGRX = false, bool shouldIgnoreOtherSlots = false ) : ( weaponFlavor ) {
			if ( !shouldIgnoreOtherSlots ) 
			{
				ItemFlavor ornull flavorCurrentWeaponEquippedTo = GetWeaponThatCharmIsCurrentlyEquippedToForPlayer( playerEHI, flavor )
				if ( flavorCurrentWeaponEquippedTo != null && flavorCurrentWeaponEquippedTo != weaponFlavor )
					return false
			}
			return IsItemFlavorGRXUnlockedForLoadoutSlot( playerEHI, flavor, shouldIgnoreGRX, shouldIgnoreOtherSlots )
		}


















		AddCallback_ItemFlavorLoadoutSlotDidChange_AnyPlayer( charmEntry, void function( EHI playerEHI, ItemFlavor charm ) : ( weaponFlavor, charmEntry ) {



		} )

		fileLevel.loadoutWeaponCharmSlotMap[weaponFlavor] <- charmEntry
	}

	
	{
		array<ItemFlavor> addOnList = RegisterReferencedItemFlavorsFromArray( weaponFlavor, "addOns", "flavor" )
		MakeItemFlavorSet( addOnList, fileLevel.cosmeticFlavorSortOrdinalMap, true )
		Assert( WeaponAddOn_IsTheEmpty( addOnList[0] ), "Empty Weaponn AddOn must be the first item in the weapon add-on list" )
		fileLevel.weaponAddOnsMap[ weaponFlavor ] <- addOnList.slice( 1 ) 


			foreach ( ItemFlavor addOnFlav in addOnList )
			{
				if ( WeaponAddon_DoesKnockFX( addOnFlav ) )
				{
					PrecacheParticleSystem( WeaponAddon_GetKnockFXHuman( addOnFlav ) )
					PrecacheParticleSystem( WeaponAddon_GetKnockFXMech( addOnFlav ) )
				}
			}


		LoadoutEntry entry = RegisterLoadoutSlot( eLoadoutEntryType.ITEM_FLAVOR, "weapon_addon_0_for_" + ItemFlavor_GetGUIDString( weaponFlavor ), eLoadoutEntryClass.WEAPON ) 
		entry.category     = eLoadoutCategory.WEAPON_ADDONS
#if DEV
			entry.pdefSectionKey = "weapon " + ItemFlavor_GetGUIDString( weaponFlavor )
			entry.DEV_name       = DEV_ItemFlavor_GetCleanedAssetPath( weaponFlavor ) + " AddOn"
#endif
		entry.defaultItemFlavor         = addOnList[0]
		entry.validItemFlavorList       = addOnList
		entry.isSlotLocked              = bool function( EHI playerEHI ) { return !IsLobby() }
		entry.associatedCharacterOrNull = null
		entry.networkTo                 = eLoadoutNetworking.PLAYER_EXCLUSIVE
		entry.stryderCharDataArrayIndex = ePlayerStryderCharDataArraySlots.INVALID

		fileLevel.loadoutWeaponAddOnSlotMap[weaponFlavor] <- entry
	}
}

void function SetupWeaponCharm( ItemFlavor charm )
{
	string charmModel = WeaponCharm_GetCharmModel( charm )


		if ( charmModel != "" )
			RegisterModel( charmModel )

}

void function SetupWeaponSkin( ItemFlavor skin )
{
	if ( ItemFlavor_IsTheFavoriteSentinel( skin ) )
		return

	asset worldModel = WeaponSkin_GetWorldModel( skin )
	asset viewModel  = WeaponSkin_GetViewModel( skin )


		if ( worldModel != $"" )
			PrecacheModel( worldModel )
		if ( viewModel != $"" )
			PrecacheModel( viewModel )

		ItemFlavor weaponFlavor = WeaponSkin_GetWeaponFlavor( skin )

		if ( !(weaponFlavor in fileLevel.weaponModelLegendaryIndexMapMap) )
			fileLevel.weaponModelLegendaryIndexMapMap[weaponFlavor] <- {}

		table<asset, int> weaponLegendaryIndexMap = fileLevel.weaponModelLegendaryIndexMapMap[weaponFlavor]

		if ( !(worldModel in weaponLegendaryIndexMap) )
		{
			int skinLegendaryIndex = weaponLegendaryIndexMap.len()
			weaponLegendaryIndexMap[worldModel] <- skinLegendaryIndex

			SetWeaponLegendaryModel( WeaponItemFlavor_GetClassname( weaponFlavor ), skinLegendaryIndex, viewModel, worldModel )

			foreach ( string childClassname in WeaponItemFlavor_GetChildClassNames( weaponFlavor ) )
			{
				SetWeaponLegendaryModel( childClassname, skinLegendaryIndex, viewModel, worldModel )
			}
		}

		fileLevel.weaponSkinLegendaryIndexMap[skin] <- weaponLegendaryIndexMap[worldModel]

		
		bool isLobby = IsLobby()
		if ( WeaponSkin_DoesReactToKills( skin ) )
		{
			for ( int levelIdx = 0; levelIdx < WeaponSkin_GetReactToKillsLevelCount( skin ); levelIdx++ )
			{
				WeaponReactiveKillsData rtked = WeaponSkin_GetReactToKillsDataForLevel( skin, levelIdx )
				if ( !isLobby ) 
				{
					foreach ( asset fx in rtked.killFX1PList )
						if ( fx != $"" )
							PrecacheParticleSystem( fx )

					foreach ( asset fx in rtked.transitionFX1PList )
						if ( fx != $"" )
							PrecacheParticleSystem( fx )

					foreach ( asset fx in rtked.persistentFX1PList )
						if ( fx != $"" )
							PrecacheParticleSystem( fx )
				}

				foreach ( asset fx in rtked.killFX3PList )
					if ( fx != $"" )
						PrecacheParticleSystem( fx )

				foreach ( asset fx in rtked.transitionFX3PList )
					if ( fx != $"" )
						PrecacheParticleSystem( fx )

				foreach ( asset fx in rtked.persistentFX3PList )
					if ( fx != $"" )
						PrecacheParticleSystem( fx )

				if ( isLobby ) 
				{
					foreach ( asset fx in rtked.persistentLobbyFX3PList )
						if ( fx != $"" )
							PrecacheParticleSystem( fx )
				}
			}
		}

}







LoadoutEntry function Loadout_WeaponSkin( ItemFlavor weaponFlavor )
{
	return fileLevel.loadoutWeaponSkinSlotMap[weaponFlavor]
}

asset ornull function Loadout_GetLore( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.loot_main_weapon )

	asset lore = GetGlobalSettingsAsset( ItemFlavor_GetAsset( flavor ), "loreFlav" )

	if ( lore == "" )
		return null

	return lore
}

LoadoutEntry function Loadout_WeaponCharm( ItemFlavor weaponFlavor )
{
	return fileLevel.loadoutWeaponCharmSlotMap[weaponFlavor]
}


bool function WeaponCharm_IsTheEmpty( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_charm )

	return GetGlobalSettingsBool( ItemFlavor_GetAsset( flavor ), "isTheEmpty" )
}

string function WeaponCharm_GetCharmModel( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_charm )

	string charmName = GetGlobalSettingsAsset( ItemFlavor_GetAsset( flavor ), "charmModel" )
	if ( charmName == $"" )
		return charmName;
	return charmName + ".rmdl"
}

bool function WeaponCharm_HasStoryBlurb( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_charm )

	return ( WeaponCharm_GetStoryBlurbBodyText( flavor ) != "" )
}

string function WeaponCharm_GetStoryBlurbBodyText( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_charm )

	return GetGlobalSettingsString( ItemFlavor_GetAsset( flavor ), "customSkinMenuBlurb" )
}

string function WeaponCharm_GetAttachmentName( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_charm )

	return GetGlobalSettingsString( ItemFlavor_GetAsset( flavor ), "attachmentName" )
}

int function WeaponCharm_GetSortOrdinal( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_charm )

	return fileLevel.cosmeticFlavorSortOrdinalMap[flavor]
}


ItemFlavor ornull function GetWeaponThatCharmIsCurrentlyEquippedToForPlayer( EHI playerEHI, ItemFlavor charmFlav )
{
	if ( WeaponCharm_IsTheEmpty( charmFlav ) )
		return null

	foreach ( ItemFlavor weaponFlav in GetAllWeaponItemFlavors( false ) )
	{
		LoadoutEntry otherEntry = Loadout_WeaponCharm( weaponFlav )

		if ( LoadoutSlot_GetItemFlavor_ForValidation( playerEHI, otherEntry ) == charmFlav )
			return weaponFlav
	}

	return null
}


int function WeaponSkin_GetSortOrdinal( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return fileLevel.cosmeticFlavorSortOrdinalMap[flavor]
}

#if DEV
void function DEV_SetCharmForCurrentWeapon( asset charmModel, string attachmentName )
{
	entity player = GetLocalClientPlayer()
	PrecacheModel( charmModel )
	if ( IsValid( player ) )
	{
		entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if ( IsValid( weapon ) )
			weapon.SetWeaponCharm( charmModel, attachmentName )
		else
			printt( "Error: No active weapon to attach the charm to." )
	}
	else
	{
		printt( "Error: No valid local player. Can't attach charm to the active weapon." )
	}
}

entity function DEV_GetCharmForCurrentWeapon()
{
	entity player = GetLocalClientPlayer()
	entity charm  = null
	if ( IsValid( player ) )
	{
		entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if ( IsValid( weapon ) )
			charm = weapon.GetCurrentWeaponCharm()
		else
			printt( "Error: No active wpeaon to get the current charm." )
	}
	else
	{
		printt( "Error: No valid local player. Can't get charm for the active wepaon." )
	}
	return charm
}
#endif






















































































ItemFlavor function WeaponSkin_GetWeaponFlavor( ItemFlavor skin )
{
	Assert( ItemFlavor_GetType( skin ) == eItemType.weapon_skin )

	Assert( GetGlobalSettingsAsset( ItemFlavor_GetAsset( skin ), "parentItemFlavor" ) != "", "No parentItemFlavor for skin "+ string(ItemFlavor_GetAsset( skin )) )

	return GetItemFlavorByAsset( GetGlobalSettingsAsset( ItemFlavor_GetAsset( skin ), "parentItemFlavor" ) )
}


asset function WeaponSkin_GetWorldModel( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsAsset( ItemFlavor_GetAsset( flavor ), "worldModel" )
}


asset function WeaponSkin_GetViewModel( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsAsset( ItemFlavor_GetAsset( flavor ), "viewModel" )
}


string function WeaponSkin_GetSkinName( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsString( ItemFlavor_GetAsset( flavor ), "skinName" )
}

bool function WeaponSkin_HasStoryBlurb( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return ( WeaponSkin_GetStoryBlurbBodyText( flavor ) != "" )
}

string function WeaponSkin_GetStoryBlurbBodyText( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsString( ItemFlavor_GetAsset( flavor ), "customSkinMenuBlurb" )
}

int function WeaponSkin_GetCamoIndex( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsInt( ItemFlavor_GetAsset( flavor ), "camoIndex" )
}


int function WeaponSkin_GetHackyRUISchemeIdentifier( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsInt( ItemFlavor_GetAsset( flavor ), "hackyRUISchemeIdentifier" )
}


bool function WeaponSkin_DoesReactToKills( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsBool( ItemFlavor_GetAsset( flavor ), "featureReactsToKills" )
}

bool function WeaponSkin_ShouldDisplayVideoOnInspect( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsBool( ItemFlavor_GetAsset( flavor ), "forceVideoInspect" )
}


int function WeaponSkin_GetReactToKillsLevelCount( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )
	Assert( WeaponSkin_DoesReactToKills( flavor ) )

	var skinBlock = ItemFlavor_GetSettingsBlock( flavor )
	return GetSettingsArraySize( GetSettingsBlockArray( skinBlock, "featureReactsToKillsLevels" ) )
}



WeaponReactiveControlPointCollection function GetWeaponReactiveControlPointCollection( var block )
{
	WeaponReactiveControlPointCollection controlPointCollection
	foreach ( var controlPointBlock in IterateSettingsArray( GetSettingsBlockArray( block, "controlPoints" ) ) )
	{
		WeaponReactiveControlPoint controlPoint

		controlPoint.index = GetSettingsBlockInt( controlPointBlock, "controlPointIndex" )

		string controlPointType = GetSettingsBlockString( controlPointBlock, "controlPointType" )
		Assert( controlPointType in eControlPointType )
		controlPoint.type = eControlPointType[ controlPointType ]
		switch ( controlPoint.type )
		{
		case eControlPointType.COLOR:
			controlPoint.value = GetSettingsBlockVector( controlPointBlock, "controlPointColor" )
			controlPoint.value *= 255.0
			break
		case eControlPointType.VECTOR:
			controlPoint.value = GetSettingsBlockVector( controlPointBlock, "controlPointVector" )
			break
		case eControlPointType.ATTACH:
			controlPoint.attachName = GetSettingsBlockString( controlPointBlock, "attachmentName" )
			controlPoint.attachType = ResolveParticleAttachmentTypeForControlPoint( GetSettingsBlockString( controlPointBlock, "attachmentType" ) )
			break
		default:
			Assert( false )
			break
		}

		controlPointCollection.controlPoints.append( controlPoint )
	}

	return controlPointCollection
}



WeaponReactiveKillsData function WeaponSkin_GetReactToKillsDataForLevel( ItemFlavor flavor, int levelIdx )
{
	

	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )
	Assert( WeaponSkin_DoesReactToKills( flavor ) )

	var skinBlock           = ItemFlavor_GetSettingsBlock( flavor )
	var reactsToKillsLevels = GetSettingsBlockArray( skinBlock, "featureReactsToKillsLevels" )
	Assert( levelIdx < GetSettingsArraySize( reactsToKillsLevels ) )
	var levelBlock = GetSettingsArrayElem( reactsToKillsLevels, levelIdx )

	WeaponReactiveKillsData rtked
	rtked.killCount = GetSettingsBlockInt( levelBlock, "killCount" )
	rtked.killSoundEvent1p = GetSettingsBlockString( levelBlock, "killSoundEvent1p" )
	rtked.killSoundEvent3p = GetSettingsBlockString( levelBlock, "killSoundEvent3p" )
	rtked.persistentSoundEvent1p = GetSettingsBlockString( levelBlock, "persistentSoundEvent1p" )
	rtked.persistentSoundEvent3p = GetSettingsBlockString( levelBlock, "persistentSoundEvent3p" )
	rtked.emissiveIntensity = GetSettingsBlockFloat( levelBlock, "emissiveIntensity" )
	foreach ( var killFXBlock in IterateSettingsArray( GetSettingsBlockArray( levelBlock, "killFXList" ) ) )
	{
		rtked.killFX1PList.append( GetSettingsBlockStringAsAsset( killFXBlock, "fx1p" ) )
		rtked.killFX3PList.append( GetSettingsBlockStringAsAsset( killFXBlock, "fx3p" ) )
		rtked.killFXAttachmentList.append( GetSettingsBlockString( killFXBlock, "attachment" ) )
	}
	foreach ( var transitionFXBlock in IterateSettingsArray( GetSettingsBlockArray( levelBlock, "transitionFXList" ) ) )
	{
		rtked.transitionFX1PList.append( GetSettingsBlockStringAsAsset( transitionFXBlock, "fx1p" ) )
		rtked.transitionFX3PList.append( GetSettingsBlockStringAsAsset( transitionFXBlock, "fx3p" ) )
		rtked.transitionFXAttachmentList.append( GetSettingsBlockString( transitionFXBlock, "attachment" ) )
	}
	foreach ( var persistentFXBlock in IterateSettingsArray( GetSettingsBlockArray( levelBlock, "persistentFXList" ) ) )
	{
		rtked.persistentFX1PList.append( GetSettingsBlockStringAsAsset( persistentFXBlock, "fx1p" ) )
		rtked.persistentFX3PList.append( GetSettingsBlockStringAsAsset( persistentFXBlock, "fx3p" ) )
		rtked.persistentFXAttachmentList.append( GetSettingsBlockString( persistentFXBlock, "attachment" ) )
		rtked.persistentFXControlPointCollectionList.append( GetWeaponReactiveControlPointCollection( persistentFXBlock ) )
	}
	foreach ( var persistentFXBlock in IterateSettingsArray( GetSettingsBlockArray( levelBlock, "persistentLobbyFXList" ) ) )
	{
		
		rtked.persistentLobbyFX3PList.append( GetSettingsBlockStringAsAsset( persistentFXBlock, "fx3p" ) )
		rtked.persistentLobbyFXAttachmentList.append( GetSettingsBlockString( persistentFXBlock, "attachment" ) )
		rtked.persistentLobbyFXControlPointCollectionList.append( GetWeaponReactiveControlPointCollection( persistentFXBlock ) )
	}
	foreach ( var bodygroupChangeBlock in IterateSettingsArray( GetSettingsBlockArray( levelBlock, "bodygroupChangeList" ) ) )
	{
		string name     = GetSettingsBlockString( bodygroupChangeBlock, "bodygroupName" )
		int submodelIdx = GetSettingsBlockInt( bodygroupChangeBlock, "submodelIdx" )
		rtked.bodygroupSubmodelIdxMap[name] <- submodelIdx
	}
	foreach ( var weaponModBlock in IterateSettingsArray( GetSettingsBlockArray( levelBlock, "weaponModListAdd" ) ) )
	{
		rtked.weaponModsToAdd.append( GetSettingsBlockString( weaponModBlock, "weaponMod" ) )
	}
	foreach ( var weaponModBlock in IterateSettingsArray( GetSettingsBlockArray( levelBlock, "weaponModListRemove" ) ) )
	{
		rtked.weaponModsToRemove.append( GetSettingsBlockString( weaponModBlock, "weaponMod" ) )
	}
	return rtked
}


asset function WeaponSkin_GetMenuAnimSeq( ItemFlavor weaponSkin )
{
	Assert( ItemFlavor_GetType( weaponSkin ) == eItemType.weapon_skin )

	return GetGlobalSettingsAsset( ItemFlavor_GetAsset( weaponSkin ), "menuAnimSeq" )
}

asset function WeaponSkin_GetVideo( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin || ItemFlavor_GetType( flavor ) == eItemType.weapon_addon )

	return GetGlobalSettingsStringAsAsset( ItemFlavor_GetAsset( flavor ), "video" )
}

asset function WeaponSkin_GetStoreImage( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )
	return GetGlobalSettingsAsset( ItemFlavor_GetAsset( flavor ), "storeImage" )
}


bool function WeaponSkin_HasVoice( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return WeaponSkin_GetVoice( flavor ) != ""
}

string function WeaponSkin_GetVoice( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsString( ItemFlavor_GetAsset( flavor ), "voice" )
}


bool function WeaponSkin_PlayerOwnsAnyWithVoice( entity player = null )
{
	foreach ( ItemFlavor skin in GetAllItemFlavorsOfType( eItemType.weapon_skin ) )
	{
		if ( WeaponSkin_HasVoice( skin ) && GRX_IsItemOwnedByPlayer_AllowOutOfDateData( skin, player ) )
			return true
	}

	return false
}



bool function WeaponSkin_IsMythicWeapon( ItemFlavor flavor )
{
	return ( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin || ItemFlavor_GetType( flavor ) == eItemType.weapon_addon ) && ItemFlavor_GetQuality( flavor ) == eRarityTier.MYTHIC
}

bool function WeaponSkin_IsOrdnanceSkin( ItemFlavor weaponSkin )
{
	Assert( ItemFlavor_GetType( weaponSkin ) == eItemType.weapon_skin || ItemFlavor_GetType( weaponSkin ) == eItemType.weapon_addon )

	ItemFlavor ornull parentFlav = ItemFlavor_GetParentFlavor( weaponSkin )
	if ( parentFlav == null )
	{

			Warning( "%s() -- ItemFlavor %s has no parent flavor! Can't determine if this is an ordance skin or not.", FUNC_NAME(), ItemFlavor_GetLongName( weaponSkin ) )

		return false
	}

	expect ItemFlavor( parentFlav )

	return ORDNANCE_WEAPON_GUIDS.contains( parentFlav.guid )
}


void function WeaponSkin_SetIsMythicMod( entity weapon, ItemFlavor skin, int ornull override )
{
	
	if ( override != null )
		weapon.SetScriptInt0( expect int( override ) )
	else
		weapon.SetScriptInt0( ItemFlavor_GetQuality( skin ) == eRarityTier.MYTHIC ? 1 : 0 )
}



bool function WeaponSkin_ShouldHideIfLocked( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_skin )

	return GetGlobalSettingsBool( ItemFlavor_GetAsset( flavor ), "shouldHideIfLocked" )
}



const bool CHARM_DEBUG = false

void function WeaponCosmetics_Apply( entity ent, ItemFlavor ornull skinOrNull, ItemFlavor ornull charmOrNull )
{
	if ( skinOrNull != null )
	{
		if( ent.IsWeaponX() )
			ent.ClearReactiveEffects()

		ItemFlavor skin = expect ItemFlavor( skinOrNull )
		Assert( ItemFlavor_GetType( skin ) == eItemType.weapon_skin )
		ent.e.skinItemFlavorGUID = ItemFlavor_GetGUID( skin )
		WeaponCosmetics_ApplyModelAndSkin( ent, skin )

		if( ent.IsWeaponX() )
		{
			ent.UpdateReactiveEffects()



		}
	}

	if ( charmOrNull != null )
	{
		ItemFlavor charm = expect ItemFlavor( charmOrNull )
		Assert( ItemFlavor_GetType( charm ) == eItemType.weapon_charm )
		string charmModel = WeaponCharm_GetCharmModel( charm )
		string attachmentName = WeaponCharm_GetAttachmentName( charm )

		ent.e.charmItemFlavorGUID = ItemFlavor_GetGUID( charm )


















			Assert( ent.IsClientOnly(), ent + " isn't client only" )
			Assert( ent.GetCodeClassName() == "dynamicprop", ent + " has classname \"" + ent.GetCodeClassName() + "\" instead of \"dynamicprop\"" )

			if ( CHARM_DEBUG )
				printt( "CHARM_DEBUG: Setting weapon charm " + string(ItemFlavor_GetAsset( charm )) + " for weapon " + ent + " ( " + ent.GetModelName() + " ) (client)" )

			DestroyCharmForWeaponEntity( ent )
			if ( charmModel != "" )
			{
				entity charmEnt = CreateClientSidePropDynamicCharm( ent.GetOrigin(), ent.GetAngles(), charmModel )
				charmEnt.MakeSafeForUIScriptHack()
				charmEnt.kv.renderamt = ent.kv.renderamt
				if ( ent.IsHidden() )
					charmEnt.Hide()
				charmEnt.SetParent( ent, attachmentName, false )
				charmEnt.SetModelScale( ent.GetModelScale() )

				fileLevel.menuWeaponCharmEntityMap[ent] <- charmEnt

				AddEntityDestroyedCallback( charmEnt,
					void function ( entity charmEnt ) : ( ent )
					{
						if ( ent in fileLevel.menuWeaponCharmEntityMap )
						{
							delete fileLevel.menuWeaponCharmEntityMap[ent]
						}
					}
				)
			}

	}
}

void function WeaponCosmetics_ApplyModelAndSkin( entity ent, ItemFlavor skin )
{
	ent.SetSkin( 0 ) 























































	Assert( ent.IsClientOnly(), ent + " isn't client only" )
	Assert( ent.GetCodeClassName() == "dynamicprop", ent + " has classname \"" + ent.GetCodeClassName() + "\" instead of \"dynamicprop\"" )

	int guid = ItemFlavor_GetGUID( WeaponSkin_GetWeaponFlavor( skin ) )
	if ( GUID_USE_WORLD_MODEL.contains( guid ) )
	{
		ent.SetModel( WeaponSkin_GetWorldModel( skin ) )
	}
	else
	{
		ent.SetModel( WeaponSkin_GetViewModel( skin ) )
	}

	
	ItemFlavor weaponFlavor = WeaponSkin_GetWeaponFlavor( skin )
	string weaponName = WeaponItemFlavor_GetResolvedBaseClassname( weaponFlavor )

	SetBodyGroupsForWeaponConfig( ent, weaponName, [] )


	WeaponCosmetics_ApplySkinOnly( ent, skin )
}



void function WeaponCosmetics_ApplySkinOnly( entity ent, ItemFlavor skin )
{
	int skinIndex = ent.GetSkinIndexByName( WeaponSkin_GetSkinName( skin ) )
	int camoIndex = WeaponSkin_GetCamoIndex( skin )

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

	ent.SetSkin( skinIndex )
	ent.SetCamo( camoIndex )
}




void function ServerCallback_UpdatePlayerWeaponEffects( entity weaponEnt )
{
	foreach ( callbackFunc in file.callback_UpdatePlayerWeaponEffects )
	{
		callbackFunc( weaponEnt )
	}
}

entity function GetCharmForWeaponEntity( entity weapEnt )
{
	Assert( IsValid( weapEnt ) )
	Assert( weapEnt.IsClientOnly(), weapEnt + " isn't client only" )
	Assert( weapEnt.GetCodeClassName() == "dynamicprop", weapEnt + " has classname \"" + weapEnt.GetCodeClassName() + "\" instead of \"dynamicprop\"" )

	entity charmEnt = null
	if ( weapEnt in fileLevel.menuWeaponCharmEntityMap )
		charmEnt = fileLevel.menuWeaponCharmEntityMap[weapEnt]

	return charmEnt
}

void function DestroyCharmForWeaponEntity( entity weapEnt )
{
	Assert( IsValid( weapEnt ) )
	Assert( weapEnt.IsClientOnly(), weapEnt + " isn't client only" )
	Assert( weapEnt.GetCodeClassName() == "dynamicprop", weapEnt + " has classname \"" + weapEnt.GetCodeClassName() + "\" instead of \"dynamicprop\"" )

	if ( weapEnt in fileLevel.menuWeaponCharmEntityMap )
	{
		entity charmEnt = fileLevel.menuWeaponCharmEntityMap[weapEnt]
		delete fileLevel.menuWeaponCharmEntityMap[weapEnt]

		if ( IsValid( charmEnt ) )
			charmEnt.Destroy()
	}
}






































void function AddCallback_UpdatePlayerWeaponEffects( void functionref( entity player ) callbackFunc )
{
	Assert( !file.callback_UpdatePlayerWeaponEffects.contains( callbackFunc ), "Already added " + string( callbackFunc ) + " with AddCallback_UpdatePlayerWeaponEffects" )
	file.callback_UpdatePlayerWeaponEffects.append( callbackFunc )
}


bool function WeaponAddon_DoesKnockFX( ItemFlavor addOn )
{
	Assert( ItemFlavor_GetType( addOn ) == eItemType.weapon_addon )
	return GetGlobalSettingsBool( ItemFlavor_GetAsset( addOn ), "knockFX" ) 
}



string function WeaponAddon_GetKnockFXAttachmentNameHuman( ItemFlavor addOn )
{
	Assert( ItemFlavor_GetType( addOn ) == eItemType.weapon_addon )
	string attachmentName = GetGlobalSettingsString( ItemFlavor_GetAsset( addOn ), "knockFxAttachmentHuman" )
	if ( attachmentName == "" )
	{
		attachmentName = "CHESTFOCUS"
	}
	return attachmentName
}



string function WeaponAddon_GetKnockFXAttachmentNameMech( ItemFlavor addOn )
{
	Assert( ItemFlavor_GetType( addOn ) == eItemType.weapon_addon )
	string attachmentName = GetGlobalSettingsString( ItemFlavor_GetAsset( addOn ), "knockFxAttachmentMech" )
	if ( attachmentName == "" )
	{
		attachmentName = "CHESTFOCUS"
	}
	return attachmentName
}



asset function WeaponAddon_GetKnockFXHuman( ItemFlavor addOn )
{
	Assert( ItemFlavor_GetType( addOn ) == eItemType.weapon_addon )
	return GetGlobalSettingsStringAsAsset( ItemFlavor_GetAsset( addOn ), "knockFxHuman" )
}



asset function WeaponAddon_GetKnockFXMech( ItemFlavor addOn )
{
	Assert( ItemFlavor_GetType( addOn ) == eItemType.weapon_addon )
	return GetGlobalSettingsStringAsAsset( ItemFlavor_GetAsset( addOn ), "knockFxMech" )
}



















string function WeaponAddOn_GetKOSound1Pv3P( ItemFlavor weaponAddOn )
{
	Assert( ItemFlavor_GetType( weaponAddOn ) == eItemType.weapon_addon )

	return GetGlobalSettingsString( ItemFlavor_GetAsset( weaponAddOn ), "koSound1p3p" )
}



string function WeaponAddOn_GetKOSound3Pv3P( ItemFlavor weaponAddOn )
{
	Assert( ItemFlavor_GetType( weaponAddOn ) == eItemType.weapon_addon )

	return GetGlobalSettingsString( ItemFlavor_GetAsset( weaponAddOn ), "koSound3p3p" )
}



LoadoutEntry function Loadout_WeaponAddOn( ItemFlavor weapon )
{
	return fileLevel.loadoutWeaponAddOnSlotMap[ weapon ]
}



bool function WeaponAddOn_IsTheEmpty( ItemFlavor flavor )
{
	Assert( ItemFlavor_GetType( flavor ) == eItemType.weapon_addon )

	return GetGlobalSettingsBool( ItemFlavor_GetAsset( flavor ), "isTheEmpty" )
}



ItemFlavor function Loadout_GetEquippedWeaponAddOn( EHI playerEHI, ItemFlavor weapon )
{
	return LoadoutSlot_GetItemFlavor( playerEHI, Loadout_WeaponAddOn( weapon ) )
}



array< ItemFlavor > function WeaponAddOn_GetAllAddOnsForWeapon( ItemFlavor weapon )
{
	Assert( ItemFlavor_GetType( weapon ) == eItemType.loot_main_weapon )
	if ( weapon in fileLevel.weaponAddOnsMap )
		return fileLevel.weaponAddOnsMap[ weapon ]

	return []
}

bool function WeaponAddOn_WeaponHasEquippableAddOn( ItemFlavor weapon, bool functionref( ItemFlavor ) addOnFilterFunc = null )
{
	array<ItemFlavor> items = WeaponAddOn_GetAllAddOnsForWeapon( weapon )
	foreach ( item in items )
	{
		if ( addOnFilterFunc != null && !addOnFilterFunc( item ) )
		{
			continue
		}

		if ( GRX_IsItemOwnedByPlayer( item ) )
			return true
	}

	return false
}

bool function WeaponAddOn_WeaponHasEquippableDoesKnockFXAddOn( ItemFlavor weapon )
{
	return WeaponAddOn_WeaponHasEquippableAddOn( weapon, bool function( ItemFlavor addOn ) {
		return WeaponAddon_DoesKnockFX( addOn )
	} )
}



#if DEV
bool s_debugLights = false
bool s_turnOffRoomLights = false
vector s_debugRotationOverride = <0, 0, 0>
bool s_hasDebugRotationOverride = false
vector s_lastPassedRotation = <0, 0, 0>
const float s_debugTime = 10.0

vector function DEV_GetWeaponLightRigOffset()
{
	return s_lastPassedRotation
}

void function DEV_SetWeaponLightDebugState( bool roomLightsOff, bool debugDraw, vector rotation )
{
	s_turnOffRoomLights = roomLightsOff
	s_debugLights = debugDraw
	s_debugRotationOverride = rotation
	s_hasDebugRotationOverride = true
}
#endif
entity s_lightRigModel = null
entity s_weaponModel = null
string s_weaponModelName = "" 

void function CleanupLights( array<entity> lights )
{
	if ( IsValid( s_lightRigModel ) )
	{
		s_lightRigModel.Destroy()
#if DEV
			if ( s_debugLights )
				printt( "WeaponLightsDbg - OnThreadEnd - s_lightRigModel destroyed" )
#endif
	}

	foreach ( int idx, entity light in lights )
	{
		if ( !IsValid( light ) )
			continue

		light.SetTweakLightRealtimeShadows( false )
		light.SetTweakLightUpdateShadowsEveryFrame( false )
		light.SetTweakLightDistance( 2.0 ) 
		light.SetTweakLightBrightness( 0.01 )
#if DEV
			if ( s_debugLights )
				printf( "WeaponLightsDbg - OnThreadEnd - light %d dimmed", idx )
#endif
	}
}

#if DEV
void function DimRoomLights()
{
	foreach ( string roomLightName in ROOM_LIGHT_NAMES )
	{
		foreach ( entity roomLight in GetEntArrayByScriptName( roomLightName ) )
		{
			if ( IsValid( roomLight ) )
			{
				roomLight.SetTweakLightDistance( 1.0 )
				roomLight.SetTweakLightBrightness( 0.0 )
			}
		}
	}
	foreach ( bpLight in GetEntArrayByScriptName( "battlepass_stationary_light" ) )
	{
		if ( IsValid( bpLight ) )
		{
			bpLight.SetTweakLightDistance( 1.0 )
			bpLight.SetTweakLightBrightness( 0.0 )
		}
	}
}

void function DrawLightDebugArrows( vector origin, entity keyLight, entity rimLightL, entity rimLightR, entity fillLight )
{
	DebugDrawArrow( origin, keyLight.GetOrigin(), 2, COLOR_YELLOW, false, s_debugTime )
	DebugDrawArrow( origin, rimLightL.GetOrigin(), 2, COLOR_RED, false, s_debugTime )
	DebugDrawArrow( origin, rimLightR.GetOrigin(), 2, COLOR_BLUE, false, s_debugTime )
	DebugDrawArrow( origin, fillLight.GetOrigin(), 2, COLOR_GREEN, false, s_debugTime )
}
#endif

void function PositionLightsFromRig( entity keyLight, entity fillLight, entity rimLightL, entity rimLightR, int attachIdx_key, int attachIdx_fill, int attachIdx_rimL, int attachIdx_rimR )
{
	fillLight.SetTweakLightOrigin( s_lightRigModel.GetAttachmentOrigin( attachIdx_fill ) )
	fillLight.SetTweakLightAngles( s_lightRigModel.GetAttachmentAngles( attachIdx_fill ) )
	rimLightL.SetTweakLightOrigin( s_lightRigModel.GetAttachmentOrigin( attachIdx_rimL ) )
	rimLightL.SetTweakLightAngles( s_lightRigModel.GetAttachmentAngles( attachIdx_rimL ) )
	rimLightR.SetTweakLightOrigin( s_lightRigModel.GetAttachmentOrigin( attachIdx_rimR ) )
	rimLightR.SetTweakLightAngles( s_lightRigModel.GetAttachmentAngles( attachIdx_rimR ) )
	keyLight.SetTweakLightOrigin( s_lightRigModel.GetAttachmentOrigin( attachIdx_key ) )
	keyLight.SetTweakLightAngles( s_lightRigModel.GetAttachmentAngles( attachIdx_key ) )
}

void function UpdateWeaponLights( entity model, vector rotation, ItemFlavor item )
{
#if DEV
		s_lastPassedRotation = rotation
		if ( s_turnOffRoomLights )
			DimRoomLights()
#endif

	thread function() : ( model, rotation, item ) {
		if ( IsValid( s_lightRigModel ) && ( s_weaponModel == model ) && ( s_weaponModelName == model.GetModelName() ) )
			return

		Signal( level, WEAPON_LIGHT_SIGNAL_NAME )
		EndSignal( level, WEAPON_LIGHT_SIGNAL_NAME )
		EndSignal( model, "OnDestroy" )

		array<entity> lights = GetEntArrayByScriptName( "close_character_light" ) 

		OnThreadEnd( void function() : ( lights ) {
			CleanupLights( lights )
		} )

		CleanupLights( lights )

		
		vector origin = model.GetAttachmentOrigin( model.LookupAttachment( "MENU_ROTATE" ) )

		s_lightRigModel = CreateClientSidePropDynamic( origin, rotation, LIGHT_RIG_MDL )
		s_lightRigModel.MakeSafeForUIScriptHack()
		s_lightRigModel.Hide()

		s_weaponModel = model
		s_weaponModelName = model.GetModelName()

		LightData lightData
		int type = ItemFlavor_GetType( item )
		ItemFlavor weapon
		if ( type == eItemType.weapon_skin )
			weapon = WeaponSkin_GetWeaponFlavor( item )
		else if ( type == eItemType.melee_skin )
			weapon = Melee_GetWeaponForSkin( item )
		else
			weapon = item

		lightData = WeaponItemFlavor_GetMenuCustomLightData( weapon )

		if ( lightData.initialized )
		{
			Assert( lights.len() == LIGHT_NAMES.len() )
			if ( lights.len() != LIGHT_NAMES.len() )
				return

			foreach ( entity light in lights )
			{
				light.SetTweakLightRealtimeShadows( true )
				light.SetTweakLightUpdateShadowsEveryFrame( true )
			}

			entity keyLight  = lights[0]
			entity fillLight = lights[1]
			entity rimLightL = lights[2]
			entity rimLightR = lights[3]

			keyLight.SetTweakLightColor( lightData.key_color )
			keyLight.SetTweakLightBrightness( lightData.key_brightness )
			keyLight.SetTweakLightCone( lightData.key_cone )
			keyLight.SetTweakLightInnerCone ( lightData.key_innercone )
			keyLight.SetTweakLightDistance( lightData.key_distance )
			keyLight.SetTweakLightHalfBrightFrac( lightData.key_halfbrightfrac )
			keyLight.SetTweakLightSpecIntensity( lightData.key_specint )
			keyLight.SetTweakLightPBRFalloff( lightData.key_pbrfalloff )
			keyLight.SetTweakLightRealtimeShadows( lightData.key_castshadows )

			fillLight.SetTweakLightColor( lightData.fill_color )
			fillLight.SetTweakLightBrightness( lightData.fill_brightness )
			fillLight.SetTweakLightCone( lightData.fill_cone )
			fillLight.SetTweakLightInnerCone ( lightData.fill_innercone )
			fillLight.SetTweakLightDistance( lightData.fill_distance )
			fillLight.SetTweakLightHalfBrightFrac( lightData.fill_halfbrightfrac )
			fillLight.SetTweakLightSpecIntensity( lightData.fill_specint )
			fillLight.SetTweakLightPBRFalloff( lightData.fill_pbrfalloff )
			fillLight.SetTweakLightRealtimeShadows( lightData.fill_castshadows )

			rimLightL.SetTweakLightColor( lightData.rimL_color )
			rimLightL.SetTweakLightBrightness( lightData.rimL_brightness )
			rimLightL.SetTweakLightCone( lightData.rimL_cone )
			rimLightL.SetTweakLightInnerCone ( lightData.rimL_innercone )
			rimLightL.SetTweakLightDistance( lightData.rimL_distance )
			rimLightL.SetTweakLightHalfBrightFrac( lightData.rimL_halfbrightfrac )
			rimLightL.SetTweakLightSpecIntensity( lightData.rimL_specint )
			rimLightL.SetTweakLightPBRFalloff( lightData.rimL_pbrfalloff )
			rimLightL.SetTweakLightRealtimeShadows( lightData.rimL_castshadows )

			rimLightR.SetTweakLightColor( lightData.rimR_color )
			rimLightR.SetTweakLightBrightness( lightData.rimR_brightness )
			rimLightR.SetTweakLightCone( lightData.rimR_cone )
			rimLightR.SetTweakLightInnerCone ( lightData.rimR_innercone )
			rimLightR.SetTweakLightDistance( lightData.rimR_distance )
			rimLightR.SetTweakLightHalfBrightFrac( lightData.rimR_halfbrightfrac )
			rimLightR.SetTweakLightSpecIntensity( lightData.rimR_specint )
			rimLightR.SetTweakLightPBRFalloff( lightData.rimR_pbrfalloff )
			rimLightR.SetTweakLightRealtimeShadows( lightData.rimR_castshadows )

			s_lightRigModel.Anim_Play( lightData.animSeq )

			int attachIdx_fill = s_lightRigModel.LookupAttachment( LIGHT_NAMES[0] )
			int attachIdx_rimL = s_lightRigModel.LookupAttachment( LIGHT_NAMES[1] )
			int attachIdx_rimR = s_lightRigModel.LookupAttachment( LIGHT_NAMES[2] )
			int attachIdx_key  = s_lightRigModel.LookupAttachment( LIGHT_NAMES[3] )

			PositionLightsFromRig( keyLight, fillLight, rimLightL, rimLightR, attachIdx_key, attachIdx_fill, attachIdx_rimL, attachIdx_rimR )

#if DEV
			if ( s_debugLights )
			{
				foreach ( light in lights )
					printf( "WeaponLightDbg: distance to light %s is %1.2f", string( light ), Distance( origin, light.GetOrigin() ) )

				
				DrawLightDebugArrows( origin, keyLight, rimLightL, rimLightR, fillLight )
			}
#endif

#if DEV
			vector lastRotation = rotation
			bool lastRoomLightsOff = s_turnOffRoomLights
			while ( true )
			{
				WaitFrame()
				if ( !IsValid( s_lightRigModel ) )
					break

				if ( s_turnOffRoomLights && !lastRoomLightsOff )
				{
					lastRoomLightsOff = true
					DimRoomLights()
				}

				if ( !s_hasDebugRotationOverride )
					continue

				vector currentRotation = s_debugRotationOverride
				if ( currentRotation == lastRotation )
					continue

				lastRotation = currentRotation
				s_lightRigModel.SetAngles( currentRotation )
				s_lightRigModel.Anim_Play( lightData.animSeq )

				PositionLightsFromRig( keyLight, fillLight, rimLightL, rimLightR, attachIdx_key, attachIdx_fill, attachIdx_rimL, attachIdx_rimR )

				if ( s_debugLights )
					DrawLightDebugArrows( origin, keyLight, rimLightL, rimLightR, fillLight )
			}
#else
			WaitForever()
#endif
		}
	}()
}


#if DEV
void function DEV_TestWeaponSkinData()
{
	entity model = CreateClientSidePropDynamic( <0, 0, 0>, <0, 0, 0>, $"mdl/dev/empty_model.rmdl" )

	foreach ( weapon in GetAllWeaponItemFlavors( false ) )
	{
		array<ItemFlavor> weaponSkins = GetValidItemFlavorsForLoadoutSlot( Loadout_WeaponSkin( weapon ) )

		foreach ( skin in weaponSkins )
		{
			printt( string(ItemFlavor_GetAsset( skin )), "skinName:", WeaponSkin_GetSkinName( skin ) )
			WeaponCosmetics_Apply( model, skin, null )
		}
	}

	model.Destroy()
}
#endif
