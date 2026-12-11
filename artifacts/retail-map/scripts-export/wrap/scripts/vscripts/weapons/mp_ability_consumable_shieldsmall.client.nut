global function Consumable_ShieldSmall_Init
global function Consumable_ShieldSmall_TryUse




struct
{
	ConsumableInfo consumableInfo
} file

void function Consumable_ShieldSmall_Init()
{
	file.consumableInfo.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_combo_small" )
	file.consumableInfo.healAmount = 0
	file.consumableInfo.shieldAmount = 25
	file.consumableInfo.healCap = 0.0
	file.consumableInfo.cancelSoundName = "shield_battery_failure"
	file.consumableInfo.modName = "shield_small"
	file.consumableInfo.consumableType = eHealthPickupType.SHIELD_SMALL
	file.consumableInfo.tryUseFunc = Consumable_ShieldSmall_TryUse


		file.consumableInfo.canQueueItem = Consumable_ShieldSmall_CanQueue






	if( Perk_SprintHeal_BonusSmallHealEnabled() )
	{
		file.consumableInfo.shieldBonus[ePassives.PAS_BONUS_SMALL_HEAL] = Perk_SprintHeal_GetExtraSmallMedsHealAmount()
	}

	Consumable_Register_ConsumableInfo( file.consumableInfo )
}

int function Consumable_ShieldSmall_TryUse( entity player )
{
	return Consumable_TryUseFunc_HealingItem( player, file.consumableInfo )
}


bool function Consumable_ShieldSmall_CanQueue( entity player )
{
	return Consumable_PlayerCanQueueHealthItem( player, eHealthPickupType.SHIELD_SMALL )
}








