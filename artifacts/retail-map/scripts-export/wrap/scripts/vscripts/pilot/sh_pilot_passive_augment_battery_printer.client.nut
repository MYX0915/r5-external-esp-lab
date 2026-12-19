
global function ShPassiveAugmentBatteryPrinter_Init
global function Augments_BatteryPrinter_PlayerHasInfiniteConsumableUses
global function Augments_BatteryPrinter_RequireAltUseForUnneededAmmo


global function ServerToClient_BatteryPrinter_MessageGotBattery
global function ShieldBatteryAugmentActive


struct
{
	bool infiniteBatsEnabled = true
	float batteryPrinterCooldown = 20
	int maxBatteriesInInventory = 6
	int shieldBatsRequired = 2
	bool requireAltUseForUnneededAmmo = false
} tuning

void function ShPassiveAugmentBatteryPrinter_Init()
{
	RegisterTuningStruct( "tuning", "augment_battery_printer_" )





	AddCallback_OnPassiveChanged( ePassives.PAS_AUGMENT_BATTERY_PRINTER, Augment_BatteryPrinter_OnPassiveChanged )

	Remote_RegisterClientFunction( "ServerToClient_BatteryPrinter_MessageGotBattery" )
}

void function Augment_BatteryPrinter_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{




		UpdateDpadHud( player )

	}

	if ( nowHas )
	{
		if ( !tuning.infiniteBatsEnabled )
		{



		}

		UpdateDpadHud( player )

	}
}

































bool function Augments_BatteryPrinter_PlayerHasInfiniteConsumableUses( entity player, string itemName )
{
	if ( !IsValid( player ) )
		return false

	if ( !tuning.infiniteBatsEnabled )
		return false

	if ( !PlayerHasPassive( player, ePassives.PAS_AUGMENT_BATTERY_PRINTER ) )
		return false

	if ( tuning.shieldBatsRequired > SURVIVAL_CountItemsInInventory( player, SHIELD_BATTERY_REF ) )
		return false

	return itemName == SHIELD_BATTERY_REF
}



const string BATTERY_MESSAGE_SOUND = "UI_InGame_Crafting_Extractor_Collect_Squad"
void function ServerToClient_BatteryPrinter_MessageGotBattery()
{
	Assert( SURVIVAL_Loot_IsRefValid( SHIELD_BATTERY_REF ), "The shield battery name must be valid. Something sus going on" )
	LootData data = SURVIVAL_Loot_GetLootDataByRef( SHIELD_BATTERY_REF )
	AnnouncementMessageRight( GetLocalViewPlayer(), Localize( "#SURVIVAL_BATTERY_PRINTER_BATTERY_GRANTED", data.hudIcon ), "", <214, 214, 214>, $"", 2.5, BATTERY_MESSAGE_SOUND )
}

bool function ShieldBatteryAugmentActive( entity player )
{
	if ( !IsValid( player ) )
		return false

	return PlayerHasPassive( player, ePassives.PAS_AUGMENT_BATTERY_PRINTER ) && tuning.shieldBatsRequired <= SURVIVAL_CountItemsInInventory( player, SHIELD_BATTERY_REF )
}


bool function Augments_BatteryPrinter_RequireAltUseForUnneededAmmo()
{
	return tuning.requireAltUseForUnneededAmmo
}

      