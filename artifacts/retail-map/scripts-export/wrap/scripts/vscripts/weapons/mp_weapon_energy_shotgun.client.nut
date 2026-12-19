global function MpWeaponEnergyShotgun_Init
global function OnWeaponActivate_weapon_energy_shotgun
global function OnWeaponDeactivate_weapon_energy_shotgun
global function OnWeaponPrimaryAttack_weapon_energy_shotgun
global function OnWeaponChargeLevelIncreased_weapon_energy_shotgun
global function OnWeaponChargeEnd_weapon_energy_shotgun







const array<asset> MYTHIC_PK_FX_ASSETS_REFERENCES = [
	$"P_pk_myth_core_start_t2_rt01",
	$"P_pk_myth_reload_bite_rt01",
	$"P_pk_myth_reload_bite_sm_rt01",
	$"P_pk_myth_drawfirst_bubbles_rt01",
	$"P_pk_myth_drawfirst_bite_rt01",
	$"P_pk_myth_reload_clip_attach_rt01",
	$"P_pk_myth_reload_clip_push_rt01",
	$"P_pk_myth_reload_clip_push_quick_rt01",
	$"P_wpn_pk_myth_sprint_swim_l_rt01",
	$"P_wpn_pk_myth_sprint_swim_r_rt01",
	$"P_pk_myth_sprint_bite_rt01",
	$"P_pk_myth_inspect_b_gib_shake_rt01",
	$"P_pk_myth_inspect_b_gib_bite_rt01",
	$"P_pk_myth_insp_water_rt01",
	$"P_pk_myth_core_t1_trail_rt01",

	$"P_pk_myth_core_start_t2_rt02",
	$"P_pk_myth_reload_bite_rt02",
	$"P_pk_myth_reload_bite_sm_rt02",
	$"P_pk_myth_drawfirst_bubbles_rt02",
	$"P_pk_myth_drawfirst_bite_rt02",
	$"P_pk_myth_reload_clip_attach_rt02",
	$"P_pk_myth_reload_clip_push_rt02",
	$"P_pk_myth_reload_clip_push_quick_rt02",
	$"P_wpn_pk_myth_sprint_swim_l_rt02",
	$"P_wpn_pk_myth_sprint_swim_r_rt02",
	$"P_pk_myth_sprint_bite_rt02",
	$"P_pk_myth_inspect_b_gib_shake_rt02",
	$"P_pk_myth_inspect_b_gib_bite_rt02",
	$"P_pk_myth_insp_water_rt02",
	$"P_pk_myth_core_t1_trail_rt02",

	$"P_pk_myth_core_start_t2_rt03",
	$"P_pk_myth_reload_bite_rt03",
	$"P_pk_myth_reload_bite_sm_rt03",
	$"P_pk_myth_drawfirst_bubbles_rt03",
	$"P_pk_myth_drawfirst_bite_rt03",
	$"P_pk_myth_reload_clip_attach_rt03",
	$"P_pk_myth_reload_clip_push_rt03",
	$"P_pk_myth_reload_clip_push_quick_rt03",
	$"P_wpn_pk_myth_sprint_swim_l_rt03",
	$"P_wpn_pk_myth_sprint_swim_r_rt03",
	$"P_pk_myth_sprint_bite_rt03",
	$"P_pk_myth_inspect_b_gib_shake_rt03",
	$"P_pk_myth_inspect_b_gib_bite_rt03",
	$"P_pk_myth_insp_water_rt03",
	$"P_pk_myth_core_t1_trail_rt03",
]

const array<int> MYTHIC_PK_WEAPON_SKIN_GUIDS = [
	1411282619,
	1449092979,
	243740585
]





struct
{
	EnergyChargeWeaponData chargeWeaponData
} file

void function MpWeaponEnergyShotgun_Init()
{

		
		
		AddCallback_OnItemFlavorRegistered( eItemType.weapon_skin, void function( ItemFlavor skin ) {
			if ( MYTHIC_PK_WEAPON_SKIN_GUIDS.contains( ItemFlavor_GetGUID( skin ) ) )
			{
				PrecacheAllParticleSystemsOfMeleeSkinVfxAliases( skin )
			}
		} )

}

void function OnWeaponActivate_weapon_energy_shotgun( entity weapon )
{




		if ( weapon.HasMod( KINETIC_LOADER_HOPUP ) )
		{




			OnWeaponActivate_Kinetic_Loader( weapon )
		}


















}

void function OnWeaponDeactivate_weapon_energy_shotgun( entity weapon )
{



}

var function OnWeaponPrimaryAttack_weapon_energy_shotgun( entity weapon, WeaponPrimaryAttackParams attackParams)
{
	bool playerFired = true
	return Fire_EnergyShotgun( weapon, attackParams, playerFired )
}









int function Fire_EnergyShotgun( entity weapon, WeaponPrimaryAttackParams attackParams, bool playerFired )
{
	float patternScale = 1.0
	if ( weapon.HasMod( "npc_shotgunner" ) )
		patternScale = weapon.GetWeaponSettingFloat( eWeaponVar.blast_pattern_npc_scale )

	return Fire_EnergyChargeWeapon( weapon, attackParams, file.chargeWeaponData, playerFired, patternScale )
}

bool function OnWeaponChargeLevelIncreased_weapon_energy_shotgun( entity weapon )
{
	return EnergyChargeWeapon_OnWeaponChargeLevelIncreased( weapon, file.chargeWeaponData )
}

void function OnWeaponChargeEnd_weapon_energy_shotgun( entity weapon )
{
	EnergyChargeWeapon_OnWeaponChargeEnd( weapon, file.chargeWeaponData )
}
