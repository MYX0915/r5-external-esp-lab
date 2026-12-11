global function MpWeaponChargeGauntletAltMode_Init
global function OnWeaponActivate_weapon_charge_gauntlet_alt_mode
global function OnWeaponDeactivate_weapon_charge_gauntlet_alt_mode
global function OnWeaponPrimaryAttack_weapon_charge_gauntlet_alt_mode
global function OnWeaponChargeBegin_weapon_charge_gauntlet_alt_mode

const asset SPARROW_TARGETING_MARKER = $"P_ar_sprw_ult_artillery_marker"

const string INSTANT_HOLSTER_MOD = "instant_holster"

void function MpWeaponChargeGauntletAltMode_Init()
{
	PrecacheParticleSystem( SPARROW_TARGETING_MARKER )

	RegisterSignal( "UltArrow_EndPreview" )
}


void function OnWeaponActivate_weapon_charge_gauntlet_alt_mode( entity weapon )
{

		


	if( weapon.HasMod( INSTANT_HOLSTER_MOD ) )
	{
		weapon.RemoveMod( INSTANT_HOLSTER_MOD )
	}
}

void function OnWeaponDeactivate_weapon_charge_gauntlet_alt_mode( entity weapon )
{

		weapon.Signal( "UltArrow_EndPreview" )

}

var function OnWeaponPrimaryAttack_weapon_charge_gauntlet_alt_mode( entity weapon, WeaponPrimaryAttackParams attackParams )
{

		weapon.Signal( "UltArrow_EndPreview" )

		if ( !(InPrediction() && IsFirstTimePredicted()) )
			return


	entity bolt = FireBallisticRoundWithDrop( weapon, attackParams.pos, attackParams.dir, true, true, 0, false )

	int ammoPerShot = weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )

	int currentAmmo = weapon.GetWeaponPrimaryClipCount()












	return ammoPerShot
}










bool function OnWeaponChargeBegin_weapon_charge_gauntlet_alt_mode( entity weapon )
{
	if ( weapon.GetWeaponChargeFraction() == 0.0 )
		weapon.EmitWeaponSound_1p3p( "Weapon_ChargeRifle_TriggerOn", "" )
	else
		weapon.EmitWeaponSound_1p3p( "weapon_chargerifle_chargeupclick_1p", "" )

	return true
}


int function FireDefender( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	weapon.EmitWeaponNpcSound( LOUD_WEAPON_AI_SOUND_RADIUS_MP, 0.2 )

	weapon.FireWeapon_Default( attackParams.pos, attackParams.dir, 1.0, 1.0, false )
	










	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function ArrowUlt_ProjectileLanded( entity projectile, DeployableCollisionParams collisionParams )
{






























}


void function ShowUltArrowImpactSpot( entity weapon )
{
	EndSignal( weapon, "UltArrow_EndPreview" )
	EndSignal( weapon, "OnDestroy" )

	int fxHandle
	int ringFX
	if ( IsValid( weapon ) )
	{
		ringFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( SPARROW_TARGETING_MARKER ), ZERO_VECTOR, ZERO_VECTOR )
		EffectSetControlPointVector( ringFX, 1, <255,0,0> )
		EffectSetControlPointVector( ringFX, 2, <100 / 20, 0, 0> )

		
		
		
	}

	OnThreadEnd(
		function() : ( fxHandle, ringFX )
		{
			if ( fxHandle != -1 )
				EffectStop( fxHandle, true, false )

			if ( ringFX != -1 )
				EffectStop( ringFX, true, false )
		}
	)

	while( IsValid( fxHandle ) )
	{
		vector dropPosition = weapon.GetMostRecentGrenadeImpactPos()
		
		EffectSetControlPointVector( fxHandle, 0, dropPosition )
		EffectSetControlPointVector( ringFX, 0, dropPosition )
		WaitFrame()
	}
}

