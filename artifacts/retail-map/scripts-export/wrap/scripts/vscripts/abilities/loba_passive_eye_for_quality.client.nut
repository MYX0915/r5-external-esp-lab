

global function ShLobaPassiveEyeForQuality_LevelInit

global function GetEyeForQualityRadius
global function GetEyeForQualityCanSee


global function GetEyeForQualityLoot
global function EyeForQualityAllowLongRangeItems
global function ServerToClient_OnGoldBagReceived
global function GetGoldBagUpgradeIndex



global function GetCanLobaHackVaults
global function GetLobaVaultHackTime

const string GOLD_BAG_RPC_FUNC = "ServerToClient_OnGoldBagReceived"












global const string MOD_LOBA_ADS_MELEE = "loba_ads_melee"

struct{

	array<entity> highlightLoot





} file


struct{
	string backpackUpgradeLootRef = "backpack_pickup_lv3"
	int backpackUpgradeTier = 3
	bool canHackVaults = true
	float vaultHackTime = 8.0

	int goldBagUpgradeIndex = 4

} tuning


void function ShLobaPassiveEyeForQuality_LevelInit()
{







		RegisterTuningStruct( "tuning", "loba_" )

		RegisterSignal( "LobaPassiveEyeForQuality_StopThink" )
		AddCallback_OnPassiveChanged( ePassives.PAS_LOBA_EYE_FOR_QUALITY, OnPassiveChanged )

		Remote_RegisterClientFunction( GOLD_BAG_RPC_FUNC )



		AddCreateCallback( "player", OnPlayerCreated )
		AddCallback_OnLootBinOpening( OnLootBinOpening )




		AddCallback_EditLootDesc( Loba_EditUALootDesc )

}


void function OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{
		Signal( player, "LobaPassiveEyeForQuality_StopThink" )


















	}

	if ( nowHas )
	{







			thread ClientThinkThread( player )

	}
}





































































void function ServerToClient_OnGoldBagReceived( )
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) || !IsAlive( player ) )
		return

	UpdateInventoryCounter( player, tuning.backpackUpgradeLootRef )
	EmitSoundOnEntity( player, "survival_loot_pickup_backpack" )

	foreach( teammate in GetPlayerArrayOfTeam( player.GetTeam() ) )
	{
		if ( teammate == player )
			continue
		if ( PlayerHasPassive( teammate, ePassives.PAS_LOBA_EYE_FOR_QUALITY ) && PlayerHasPassive( teammate, ePassives.PAS_PAS_UPGRADE_ONE ) )
		{
			ServerCallback_PromptSayThanks( teammate )
			break
		}
	}
}



string function Loba_EditUALootDesc( string lootRef, entity player, string originalDesc )
{
	string finalDesc = originalDesc

	
	if ( lootRef == "health_pickup_ultimate"
			&& IsValid( player )
			&& LoadoutSlot_IsReady( ToEHI( player ), Loadout_Character() )
			&& ItemFlavor_GetAsset( LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_Character() ) ) == $"settings/itemflav/character/loba.rpak" )
	{
		finalDesc = Localize( "#SURVIVAL_PICKUP_HEALTH_ULTIMATE_HINT_LOBA" )
	}
	return finalDesc
}




void function OnPlayerCreated( entity player )
{
	
	if ( player == GetLocalClientPlayer() || player == GetLocalViewPlayer() )
	{
		bool hasPassive = PlayerHasPassive( player, ePassives.PAS_LOBA_EYE_FOR_QUALITY )
		OnPassiveChanged( player, ePassives.PAS_LOBA_EYE_FOR_QUALITY, hasPassive, hasPassive )
	}
}























void function ClientThinkThread( entity player )
{
	EndSignal( player, "OnDestroy" )
	Signal( player, "LobaPassiveEyeForQuality_StopThink" )
	EndSignal( player, "LobaPassiveEyeForQuality_StopThink" )

	if ( player != GetLocalViewPlayer() )
		return

	float range = GetEyeForQualityRadius()

	EntitySet currLootSet

	OnThreadEnd( void function() : ( currLootSet ) {
		foreach ( entity loot, void _ in currLootSet )
		{
			if ( !IsValid( loot ) )
				continue

			loot.e.eyeForQuality_isScanned = false
			SURVIVAL_Loot_UpdateHighlightForLoot( loot )
		}

		file.highlightLoot.clear()
	} )

	while ( true )
	{
		EntitySet noLongerExistingLootSet = clone currLootSet
		currLootSet.clear()

		array<entity> newLootList
		if ( IsAlive( player ) )
			newLootList = GetSurvivalLootNearbyPlayer( player, range, false, false, false )

		foreach ( entity loot in newLootList )
		{
			if ( loot in noLongerExistingLootSet )
				delete noLongerExistingLootSet[loot]

			if ( !SURVIVAL_Loot_IsLootIndexValid( loot.GetSurvivalInt() ) )
				continue;

			LootData data = SURVIVAL_Loot_GetLootDataByIndex( loot.GetSurvivalInt() )

			if ( GetEyeForQualityCanSee( data ) )
			{
				currLootSet[loot] <- IN_SET

				if ( !loot.e.eyeForQuality_isScanned )
				{
					file.highlightLoot.append( loot )

					loot.e.eyeForQuality_isScanned = true
					SURVIVAL_Loot_UpdateHighlightForLoot( loot, data )
					loot.SetFadeDistance( range )
				}
			}
		}

		foreach ( entity noLongerExistingLoot, void _ in noLongerExistingLootSet )
		{
			file.highlightLoot.fastremovebyvalue( noLongerExistingLoot )

			if ( !IsValid( noLongerExistingLoot ) )
				continue

			noLongerExistingLoot.e.eyeForQuality_isScanned = false
			SURVIVAL_Loot_UpdateHighlightForLoot( noLongerExistingLoot )

			float fadeDist = 2000.0
			if ( SURVIVAL_Loot_IsLootIndexValid( noLongerExistingLoot.GetSurvivalInt() ) )
				fadeDist = GetFadeDistForLoot( SURVIVAL_Loot_GetLootDataByIndex( noLongerExistingLoot.GetSurvivalInt() ) )
			noLongerExistingLoot.SetFadeDistance( fadeDist )
		}

		WaitFrame()
	}
}




void function OnLootBinOpening( entity lootBin )
{
	if ( !PlayerHasPassive( GetLocalViewPlayer(), ePassives.PAS_LOBA_EYE_FOR_QUALITY ) )
		return

	if ( !IsValid( lootBin ) )
		return

	if ( !lootBin.DoesShareRealms( GetLocalViewPlayer() ) )
		return

	array<entity> loot = LootBin_GetSpawnedLoot( lootBin, true, true )
	thread FadeLootBinLootHighlightsOutThenIn( loot )
}




void function FadeLootBinLootHighlightsOutThenIn( array<entity> loot )
{
	foreach ( entity lootEnt in loot )
	{
		if ( !IsValid( lootEnt ) )
			continue

		lootEnt.Highlight_SetVisibilityType( HIGHLIGHT_VIS_LOS )
		lootEnt.Highlight_SetFadeInTime( 0.1 )
		lootEnt.Highlight_SetFadeOutTime( 0.1 )
	}

	wait 0.5

	foreach ( entity lootEnt in loot )
	{
		if ( !IsValid( lootEnt ) )
			continue

		SURVIVAL_Loot_UpdateHighlightForLoot( lootEnt )
	}
}













float function GetEyeForQualityRadius()
{
	return GetCurrentPlaylistVarFloat( "loba_pas_eye_for_quality_range", GetBlackMarketNearbyLootRadius() )
}

bool function GetEyeForQualityCanSee( LootData data )
{
	if ( data.tier - 1 >= eRarityTier.EPIC )
		return true

	if ( data.ref.find( "hopup_golden_horse" ) != -1 )
		return true


	return false
}


array<entity> function GetEyeForQualityLoot()
{
	ArrayRemoveInvalid( file.highlightLoot )

	return file.highlightLoot
}

bool function EyeForQualityAllowLongRangeItems( entity player )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_LOBA_EYE_FOR_QUALITY ) )
		return false

	bool isUnarmed = false
	entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( activeWeapon == player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 ) )
	{
		isUnarmed = true
	}

	return isUnarmed && (player.GetZoomFrac() > 0.0)
}

int function GetGoldBagUpgradeIndex()
{
	return tuning.goldBagUpgradeIndex
}



bool function GetCanLobaHackVaults()
{
	return tuning.canHackVaults
}

float function GetLobaVaultHackTime()
{
	return tuning.vaultHackTime
}






















































