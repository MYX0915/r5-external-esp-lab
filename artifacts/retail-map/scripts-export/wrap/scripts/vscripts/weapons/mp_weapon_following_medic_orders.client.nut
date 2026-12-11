global function MpWeaponMedicOrders_Init
global function OnWeaponPrimaryAttack_ability_medic_orders
global function OnWeaponActivate_following_medic_orders
global function OnWeaponDeactivate_following_medic_orders

global const string MEDIC_ORDERS_WEAPON_NAME 	= "mp_weapon_following_medic_orders"
global const string HALO_HELD_ASSIGN_MOD 		= "halo_held_assign"
global const string HALO_HELD_RECALL_MOD 		= "halo_held_recall"

void function MpWeaponMedicOrders_Init()
{
	PrecacheWeapon( MEDIC_ORDERS_WEAPON_NAME )

	AddCallback_OnPassiveChanged( ePassives.PAS_DRONE_RIDER, OnPassiveChangedMedicOrders )
}

void function OnPassiveChangedMedicOrders( entity player, int passive, bool didHave, bool nowHas )
{

		if ( !IsValid( GetLocalClientPlayer() ) || player != GetLocalClientPlayer() )
			return


	if ( didHave && !nowHas )
	{








	}
	else if ( nowHas && !didHave )
	{






	}
}

void function OnWeaponActivate_following_medic_orders( entity weapon )
{

		if( !InPrediction() )
			return


	if( !IsValid( weapon ) )
		return

	entity owner = weapon.GetOwner()
	if( !IsValid( owner ) )
		return

	entity activeWeapon = owner.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if( !IsValid( activeWeapon ) )
		return
	bool haloHeld = activeWeapon.GetWeaponClassName() == "mp_ability_lifeline_halo"




	if( weapon.w.droneIsAssginedToATarget )

	{
		if( haloHeld )
		{
			if( weapon.HasMod( MEDIC_ASSIGN_MOD ) )
				weapon.RemoveMod( MEDIC_ASSIGN_MOD )

			if ( weapon.HasMod( HALO_HELD_RECALL_MOD ) )
				weapon.RemoveMod( HALO_HELD_RECALL_MOD )

			if ( !weapon.HasMod( HALO_HELD_ASSIGN_MOD ) )
				weapon.AddMod( HALO_HELD_ASSIGN_MOD )
		}
		else
		{
			if ( weapon.HasMod( HALO_HELD_ASSIGN_MOD ) )
				weapon.RemoveMod( HALO_HELD_ASSIGN_MOD )

			if ( weapon.HasMod( HALO_HELD_RECALL_MOD ) )
				weapon.RemoveMod( HALO_HELD_RECALL_MOD )

			if ( !weapon.HasMod( MEDIC_ASSIGN_MOD ) )
				weapon.AddMod( MEDIC_ASSIGN_MOD )
		}
	}
	else
	{
		if( weapon.HasMod( MEDIC_ASSIGN_MOD ) )
				weapon.RemoveMod( MEDIC_ASSIGN_MOD )

		if( haloHeld )
		{
			if ( weapon.HasMod( HALO_HELD_ASSIGN_MOD ) )
				weapon.RemoveMod( HALO_HELD_ASSIGN_MOD )

			if ( !weapon.HasMod( HALO_HELD_RECALL_MOD ) )
				weapon.AddMod( HALO_HELD_RECALL_MOD )
		}
	}
}

void function OnWeaponDeactivate_following_medic_orders( entity weapon )
{

		if( !InPrediction() )
			return


	if( weapon.HasMod( HALO_HELD_ASSIGN_MOD ) )
		weapon.RemoveMod( HALO_HELD_ASSIGN_MOD )
	if( weapon.HasMod( HALO_HELD_RECALL_MOD ) )
		weapon.RemoveMod( HALO_HELD_RECALL_MOD )
}


var function OnWeaponPrimaryAttack_ability_medic_orders( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	return 0
}

