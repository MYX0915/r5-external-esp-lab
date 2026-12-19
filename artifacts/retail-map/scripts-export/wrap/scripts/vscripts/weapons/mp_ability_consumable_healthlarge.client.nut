global function Consumable_HealthLarge_Init
global function Consumable_HealthLarge_TryUse




struct 
{
	ConsumableInfo consumableInfo
} file

void function Consumable_HealthLarge_Init()
{
	file.consumableInfo.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_health_large" )
	file.consumableInfo.healAmount = 100
	file.consumableInfo.shieldAmount = 0
	file.consumableInfo.cancelSoundName = "Health_Syringe_Failure"
	file.consumableInfo.modName = "health_large"
	file.consumableInfo.consumableType = eHealthPickupType.HEALTH_LARGE
	file.consumableInfo.tryUseFunc = Consumable_HealthLarge_TryUse


		file.consumableInfo.canQueueItem = Consumable_HealthLarge_CanQueue






	Consumable_Register_ConsumableInfo( file.consumableInfo )
}

int function Consumable_HealthLarge_TryUse( entity player )
{
	return Consumable_TryUseFunc_HealingItem( player, file.consumableInfo )
}


bool function Consumable_HealthLarge_CanQueue( entity player )
{
	return Consumable_PlayerCanQueueHealthItem( player, eHealthPickupType.HEALTH_LARGE )
}









