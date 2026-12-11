global function OnWeaponReload_weapon_autopistol_fusion


void function OnWeaponReload_weapon_autopistol_fusion( entity weapon, int milestoneIndex )
{

		if ( !(InPrediction() && IsFirstTimePredicted()) )
			return


	weapon.SetWeaponChargeFractionForced (0.0)
}