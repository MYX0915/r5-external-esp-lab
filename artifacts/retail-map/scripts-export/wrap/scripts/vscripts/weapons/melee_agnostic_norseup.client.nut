
global function MeleeNorseup_Init

global function OnWeaponActivate_melee_agnostic_norseup
global function OnWeaponDeactivate_melee_agnostic_norseup

void function MeleeNorseup_Init()
{
}

void function OnWeaponActivate_melee_agnostic_norseup( entity weapon )
{





		entity owner = weapon.GetOwner()
		if ( !IsValid( owner ) )
		{
			return
		}

		if ( owner.IsPlayerCameraInThirdPerson() )
		{
			weapon.PlayWeaponEffectReturnViewEffectHandle( $"", $"P_fireball_atk_3p", "fx_base", true )
		}
		else
		{
			weapon.PlayWeaponEffectReturnViewEffectHandle( $"P_fireball_atk_1p", $"", "fx_base", true )
		}

}

void function OnWeaponDeactivate_melee_agnostic_norseup( entity weapon )
{





		entity owner = weapon.GetOwner()
		if ( !IsValid( owner ) )
		{
			return
		}

		if ( owner.IsPlayerCameraInThirdPerson() )
		{
			weapon.StopWeaponEffect( $"", $"P_fireball_atk_3p" )
		}
		else
		{
			weapon.StopWeaponEffect( $"P_fireball_atk_1p", $"" )
		}

}


