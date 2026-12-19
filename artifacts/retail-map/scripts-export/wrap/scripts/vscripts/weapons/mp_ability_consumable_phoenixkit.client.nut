global function Consumable_PhoenixKit_Init
global function Consumable_PhoenixKit_TryUse




struct 
{
	ConsumableInfo consumableInfo
} file

void function Consumable_PhoenixKit_Init()
{
	file.consumableInfo.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_combo_full" )
	file.consumableInfo.healAmount = 100
	file.consumableInfo.shieldAmount = 999
	file.consumableInfo.cancelSoundName = "shield_battery_failure"
	file.consumableInfo.modName = "phoenix_kit"
	file.consumableInfo.consumableType = eHealthPickupType.COMBO_FULL
	file.consumableInfo.tryUseFunc = Consumable_PhoenixKit_TryUse


		file.consumableInfo.canQueueItem = Consumable_PhoenixKit_CanQueue






	Consumable_Register_ConsumableInfo( file.consumableInfo )
}

int function Consumable_PhoenixKit_TryUse( entity player )
{
	return Consumable_TryUseFunc_HealingItem( player, file.consumableInfo )
}


bool function Consumable_PhoenixKit_CanQueue( entity player )
{
	return Consumable_PlayerCanQueueHealthItem( player, eHealthPickupType.COMBO_FULL )
}









