
global function ShPassiveAugmentInfiniteAmmo_Init
global function Augment_InfiniteAmmo_ShouldBlockDefaultPickup
global function Augments_InfiniteAmmo_RequireAltUseForUnneededAmmo
global function Augment_InfiniteAmmo_AllowCrateWeapons





struct
{
	bool lockInventorySlots = true
	bool convertLockedAmmo = false
	bool requireAltUseForUnneededAmmo = false
	bool allowCrateWeapons = true
	bool clearAltAmmoMagOnDrop = true
} tuning

struct
{
	bool initialized = false
	bool hasInventoryCallback = false
} file

void function ShPassiveAugmentInfiniteAmmo_Init()
{
	if ( file.initialized )
		return

	RegisterTuningStruct( "tuning", "augment_infinite_ammo_" )

	AddCallback_OnPassiveChanged( ePassives.PAS_AUGMENT_INFINITE_AMMO, Augment_InfiniteAmmo_OnPassiveChanged )









	file.initialized = true
}

void function Augment_InfiniteAmmo_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !IsValid( player ) )
		return


		if ( player != GetLocalClientPlayer() )
			return


	if ( didHave )
	{


































			if ( tuning.lockInventorySlots )
		{
			Survival_RemoveLockedInventoryCallback( player, Augment_InfiniteAmmo_GetLockedInventorySlots )

				file.hasInventoryCallback = false

		}


			InfiniteAmmo_UpdateWeaponHUDForCAR( false )

	}

	if ( nowHas && !didHave )
	{



















		if ( tuning.lockInventorySlots )
		{



				
				if ( !file.hasInventoryCallback )
				{
					Survival_AddLockedInventoryCallback( player, Augment_InfiniteAmmo_GetLockedInventorySlots )
					file.hasInventoryCallback = true
				}

		}


			InfiniteAmmo_UpdateWeaponHUDForCAR( true )


	}
}




































































































































































































array< LockedInventoryData > function Augment_InfiniteAmmo_GetLockedInventorySlots( entity player, array< LockedInventoryData > alreadyLockedSlots )
{
	array< LockedInventoryData > newLockedSlotsData
	if ( !tuning.lockInventorySlots )
		return newLockedSlotsData

	array < string > weaponAmmoRefs = Augment_InfiniteAmmo_GetWeaponAmmoTypeRefsForPlayer( player )
	Assert( weaponAmmoRefs.len() == 2, "Infinite Ammo Amp: Something went wrong when determine your weapons' ammo types, send this to BR Systems" )

	string backupAmmoRef = GetBackupAmmoRef( weaponAmmoRefs )

	array< ConsumableInventoryItem > playerInventory = SURVIVAL_GetMainInventory( player, false, true )

	foreach ( weaponAmmoRef in weaponAmmoRefs )
	{
		array< int > lockedSlots
		foreach ( lockedData in newLockedSlotsData )
		{
			lockedSlots.append( lockedData.slot )
		}

		int slot = -1
		LootData lootData
		if ( !SURVIVAL_Loot_IsRefValid( weaponAmmoRef ) )
		{
			slot = GetFirstInventorySlotOfAnyAmmoType( playerInventory, lockedSlots )
			lootData = slot == -1 ? SURVIVAL_Loot_GetLootDataByRef( backupAmmoRef ) : SURVIVAL_Loot_GetLootDataByIndex( playerInventory[slot].type )
		}
		else
		{
			slot = GetFirstInventorySlotOfAmmoType( playerInventory, weaponAmmoRef, lockedSlots )
			lootData = SURVIVAL_Loot_GetLootDataByRef( weaponAmmoRef )
		}

		bool isEmptySlot = false
		if ( slot == -1 )
		{

			slot = GetFirstEmptyInventorySlot( player, playerInventory, lockedSlots )
			isEmptySlot = true
		}

		bool alreadyLocked = false
		foreach ( lockedData in alreadyLockedSlots )
		{
			if ( lockedData.slot == slot )
			{
				alreadyLocked = true
				break
			}
		}

		
		
		
		
		
		
		if ( slot == -1 )
		{
			Warning( "Infinite Ammo Amp: Tried to lock an invalid slot, idx -1. Preventing this from locking as it would crash." )
			continue
		}

		if ( alreadyLocked  )
			continue

		LockedInventoryData lockedData
		lockedData.slot = slot
		lockedData.lootIdx = lootData.index
		lockedData.isEmptySlot = isEmptySlot
		lockedData.lockedReason = eLockedInventoryReason.AUGMENT_INFINITE_AMMO
		newLockedSlotsData.append( lockedData )
	}

	return newLockedSlotsData
}

array < string > function Augment_InfiniteAmmo_GetWeaponAmmoTypeRefsForPlayer( entity player, entity droppedWeapon = null )
{
	string ammoTypeRef1 = "", ammoTypeRef2 = ""
	entity weapon1 = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_0 )
	entity weapon2 = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_1 )
	if ( IsValid( weapon1 ) && weapon1 != droppedWeapon )
	{
		string weaponRef = GetWeaponClassNameWithLockedSet( weapon1 )
		if( SURVIVAL_Loot_IsRefValid( weaponRef ) )
		{
			ammoTypeRef1 = GetWeaponAmmoType( weaponRef )
		}
	}

	if ( IsValid( weapon2 ) && weapon2 != droppedWeapon  )
	{
		string weaponRef = GetWeaponClassNameWithLockedSet( weapon2 )
		if( SURVIVAL_Loot_IsRefValid( weaponRef ) )
		{
			ammoTypeRef2 = GetWeaponAmmoType( weaponRef )
		}
	}

	if ( ammoTypeRef1 == "" && ammoTypeRef2 == "" )
		return [ BULLET_AMMO, BULLET_AMMO ]
	else if ( ammoTypeRef1 == "" )
		return [ ammoTypeRef2, ammoTypeRef2 ]
	else if ( ammoTypeRef2 == "" )
		return [ ammoTypeRef1, ammoTypeRef1 ]

	return [ ammoTypeRef1, ammoTypeRef2 ]
}

bool function Augment_InfiniteAmmo_ShouldBlockDefaultPickup( entity player, LootData lootData )
{
	if ( lootData.lootType != eLootType.AMMO || !PlayerHasPassive( player, ePassives.PAS_AUGMENT_INFINITE_AMMO ) )
		return false

	
	array< ConsumableInventoryItem > playerInventory = SURVIVAL_GetMainInventory( player )
	array< LockedInventoryData > allLockedSlotsData = Survival_GetAllLockedInventoryData( player ).clonevalues()
	foreach ( lockedData in allLockedSlotsData )
	{
		if ( lockedData.lockedReason != eLockedInventoryReason.AUGMENT_INFINITE_AMMO )
			continue

		if ( lockedData.lootIdx != lootData.index )
			continue

		int numItemsInSlot = playerInventory[lockedData.slot].count
		if ( numItemsInSlot < SURVIVAL_GetInventorySlotCountForPlayer( player, lootData ) )
			return false
	}

	return true
}


bool function Augments_InfiniteAmmo_RequireAltUseForUnneededAmmo()
{
	return tuning.requireAltUseForUnneededAmmo
}

bool function Augment_InfiniteAmmo_AllowCrateWeapons()
{
	return tuning.allowCrateWeapons
}

string function GetBackupAmmoRef( array< string > ammoRefs )
{
	Assert( ammoRefs.len() == 2, "You can only call this function with two ammo refs" )

	if ( SURVIVAL_Loot_IsRefValid( ammoRefs[0] ) )
		return ammoRefs[0]

	if ( SURVIVAL_Loot_IsRefValid( ammoRefs[1] ) )
		return ammoRefs[1]

	return BULLET_AMMO
}

int function GetFirstInventorySlotOfAmmoType( array<ConsumableInventoryItem> playerInventory, string ammoTypeRef, array< int > excludeSlots = [] )
{
	for ( int i = 0; i < playerInventory.len(); i++ )
	{
		if ( excludeSlots.contains( i ) )
			continue

		ConsumableInventoryItem item = playerInventory[i]
		if ( !SURVIVAL_Loot_IsLootIndexValid( item.type ) || item.count == 0 )
			continue

		LootData lootData = SURVIVAL_Loot_GetLootDataByIndex( playerInventory[i].type )
		if ( lootData.ref == ammoTypeRef )
			return i
	}

	return -1
}

int function GetFirstInventorySlotOfAnyAmmoType( array<ConsumableInventoryItem> playerInventory, array< int > excludeSlots = [] )
{
	int emptySlotCount = 0
	for ( int i = 0; i < playerInventory.len(); i++ )
	{
		if ( excludeSlots.contains( i ) )
			continue

		ConsumableInventoryItem item = playerInventory[i]
		if ( !SURVIVAL_Loot_IsLootIndexValid( item.type ) || item.count == 0 )
			continue

		LootData lootData = SURVIVAL_Loot_GetLootDataByIndex( playerInventory[i].type )
		if ( lootData.lootType == eLootType.AMMO )
			return i
	}

	return -1
}

int function GetFirstEmptyInventorySlot( entity player, array<ConsumableInventoryItem> playerInventory, array< int > excludeSlots = [] )
{
	for ( int i = 0; i < SURVIVAL_GetInventoryLimit( player ); i++ )
	{
		if ( excludeSlots.contains( i ) )
			continue

		if ( i < playerInventory.len() && SURVIVAL_Loot_IsLootIndexValid( playerInventory[i].type ) && playerInventory[i].count != 0 )
			continue

		return i
	}

	return -1
}

