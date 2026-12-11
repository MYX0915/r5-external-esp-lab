global function Consumable_ShieldLarge_Init
global function Consumable_ShieldLarge_TryUse




struct 
{
	ConsumableInfo consumableInfo
} file

void function Consumable_ShieldLarge_Init()
{
	file.consumableInfo.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_combo_large" )
	file.consumableInfo.healAmount = 0
	file.consumableInfo.shieldAmount = 999
	file.consumableInfo.healCap = 0.0
	file.consumableInfo.cancelSoundName = "shield_battery_failure"
	file.consumableInfo.modName = "shield_large"
	file.consumableInfo.consumableType = eHealthPickupType.SHIELD_LARGE
	file.consumableInfo.tryUseFunc = Consumable_ShieldLarge_TryUse


		file.consumableInfo.canQueueItem = Consumable_ShieldLarge_CanQueue






	Consumable_Register_ConsumableInfo( file.consumableInfo )
}

int function Consumable_ShieldLarge_TryUse( entity player )
{
	return Consumable_TryUseFunc_HealingItem( player, file.consumableInfo )
}



bool function Consumable_ShieldLarge_CanQueue( entity player )
{
	return Consumable_PlayerCanQueueHealthItem( player, eHealthPickupType.SHIELD_LARGE )
}








