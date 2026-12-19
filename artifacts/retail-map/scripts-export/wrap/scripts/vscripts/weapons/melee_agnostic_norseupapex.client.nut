
global function MeleeNorseupapex_Init

global function OnWeaponActivate_melee_agnostic_norseupapex
global function OnWeaponDeactivate_melee_agnostic_norseupapex

void function MeleeNorseupapex_Init()
{
}

void function OnWeaponActivate_melee_agnostic_norseupapex( entity weapon )
{





		entity owner = weapon.GetOwner()
		if ( !IsValid( owner ) )
		{
			return
		}

		if ( owner.IsPlayerCameraInThirdPerson() )
		{
			weapon.PlayWeaponEffectReturnViewEffectHandle( $"", $"P_fireball_atk_apex_3p", "fx_base", true )
		}
		else
		{
			weapon.PlayWeaponEffectReturnViewEffectHandle( $"P_fireball_atk_1p_apex", $"", "fx_base", true )
		}

}

void function OnWeaponDeactivate_melee_agnostic_norseupapex( entity weapon )
{





		entity owner = weapon.GetOwner()
		if ( !IsValid( owner ) )
		{
			return
		}

		if ( owner.IsPlayerCameraInThirdPerson() )
		{
			weapon.StopWeaponEffect( $"", $"P_fireball_atk_apex_3p" )
		}
		else
		{
			weapon.StopWeaponEffect( $"P_fireball_atk_1p_apex", $"" )
		}

}


