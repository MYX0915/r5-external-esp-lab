global function Consumable_UltimateBattery_Init
global function Consumable_UltimateBattery_TryUse




struct
{
	ConsumableInfo consumableInfo
} file

void function Consumable_UltimateBattery_Init()
{
	file.consumableInfo.ultimateAmount = 35.0
	file.consumableInfo.healAmount = 0
	file.consumableInfo.healTime = 0.0
	file.consumableInfo.lootData = SURVIVAL_Loot_GetLootDataByRef( "health_pickup_ultimate" )
	file.consumableInfo.cancelSoundName = ""
	file.consumableInfo.modName = "ultimate_battery"
	file.consumableInfo.consumableType = eHealthPickupType.ULTIMATE
	file.consumableInfo.tryUseFunc = Consumable_UltimateBattery_TryUse





	Consumable_Register_ConsumableInfo( file.consumableInfo )

	Consumable_Register_ModNameToConsumableType( "ultimate_battery_fast", eHealthPickupType.ULTIMATE )
}

int function Consumable_UltimateBattery_TryUse( entity player )
{
	ConsumableInfo info = file.consumableInfo
	int count           = SURVIVAL_CountItemsInInventory( player, info.lootData.ref )

	if ( count == 0 )
		return eUseConsumableResult.DENY_NONE

	entity ultimateAbility = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )
	if ( !IsValid( ultimateAbility ) )
		return eUseConsumableResult.DENY_ULT_NOTREADY
	int ammo    = ultimateAbility.GetWeaponPrimaryClipCount()
	int maxAmmo = ultimateAbility.GetWeaponPrimaryClipCountMax()

	if ( ammo >= maxAmmo )
		return eUseConsumableResult.DENY_ULT_FULL
	if ( !ultimateAbility.IsReadyToFire() )
		return eUseConsumableResult.DENY_ULT_NOTREADY

	if( ultimateAbility.HasMod( ULTIMATE_ACTIVE_MOD_STRING ) )
		return eUseConsumableResult.DENY_ULT_NOTREADY

	return eUseConsumableResult.ALLOW
}







