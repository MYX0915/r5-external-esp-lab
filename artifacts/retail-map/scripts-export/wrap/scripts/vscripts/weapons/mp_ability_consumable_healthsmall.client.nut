global function Consumable_HealthSmall_Init
global function Consumable_HealthSmall_TryUse




struct 
{
	ConsumableInfo consumableInfo
} file

void function Consumable_HealthSmall_Init()
{
	file.consumableInfo.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_health_small" )
	file.consumableInfo.healAmount = 25
	file.consumableInfo.shieldAmount = 0
	file.consumableInfo.cancelSoundName = "Health_Syringe_Failure"
	file.consumableInfo.modName = "health_small"
	file.consumableInfo.consumableType = eHealthPickupType.HEALTH_SMALL
	file.consumableInfo.tryUseFunc = Consumable_HealthSmall_TryUse


		file.consumableInfo.canQueueItem = Consumable_HealthSmall_CanQueue






	if( Perk_SprintHeal_BonusSmallHealEnabled() )
	{
		file.consumableInfo.healBonus[ePassives.PAS_BONUS_SMALL_HEAL] = Perk_SprintHeal_GetExtraSmallMedsHealAmount()
	}

	Consumable_Register_ConsumableInfo( file.consumableInfo )
}

int function Consumable_HealthSmall_TryUse( entity player )
{
	return Consumable_TryUseFunc_HealingItem( player, file.consumableInfo )
}


bool function Consumable_HealthSmall_CanQueue( entity player )
{
	return Consumable_PlayerCanQueueHealthItem( player, eHealthPickupType.HEALTH_SMALL )
}









