global function MpAbilityNone_Init

void function MpAbilityNone_Init()
{

		AddCallback_OnWeaponStatusUpdate( MpAbilityNone_WeaponStatusCheck )

}


void function MpAbilityNone_WeaponStatusCheck( entity player, var rui, int slot )
{
	switch ( slot )
	{
		case eOffhandInv.TACTICAL:
		case eOffhandInv.ULTIMATE:
		{
			entity weapon = player.GetOffhandWeapon( slot )
			if ( !IsValid( weapon ) )
				return

			string weaponName = weapon.GetWeaponClassName()
			if( slot ==  eOffhandInv.TACTICAL && weaponName != "mp_ability_tac_none")
				return
			if( slot ==  eOffhandInv.ULTIMATE && weaponName != "mp_ability_ult_none")
				return

			RuiSetString( rui, "hintText", Localize( "#WPN_ABILITY_NONE_DESC" ) )
			break
		}
	}
}

