global function MpWeaponDefenderRailgun_Init
global function OnWeaponActivate_weapon_defender_railgun
global function OnWeaponReload_weapon_defender_railgun
global function OnWeaponPrimaryAttack_weapon_defender_railgun
global function OnWeaponChargeBegin_weapon_defender_railgun


global function OnWeaponActivate_weapon_defender
global function OnWeaponSustainedDischargeBegin_Defender


global function ServerToClient_Defender_SignalModToggled



const asset DEFENDER_FX_RELOAD_1P = $"P_wpn_defender_reload_FP"
const asset DEFENDER_FX_RELOAD_3P = $"P_wpn_defender_reload"

const asset DEFENDER_FX_OW = $"P_wpn_defender_beam_ow"
const asset DEFENDER_FX_CHRG_OW = $"P_wpn_defender_charge_ow"
const asset DEFENDER_FX_ARC_OW = $"P_wpn_defender_charge_arc_ow"
const asset DEFENDER_FX_BEAM_OW = $"P_wpn_defender_beam_ow_loop"

const string SIG_DEFENDER_FIRED = "DefenderFired"
const string SIG_DEFENDER_MOD_TOGGLED = "Defender_OnWeaponModToggled"
const string MOD_FULL_AUTO = "full_auto"

void function MpWeaponDefenderRailgun_Init()
{
	PrecacheParticleSystem( DEFENDER_FX_RELOAD_1P )
	PrecacheParticleSystem( DEFENDER_FX_RELOAD_3P )

	
	PrecacheParticleSystem( DEFENDER_FX_OW )
	PrecacheParticleSystem( DEFENDER_FX_CHRG_OW )
	PrecacheParticleSystem( DEFENDER_FX_ARC_OW )
	PrecacheParticleSystem( DEFENDER_FX_BEAM_OW )

	RegisterSignal( SIG_DEFENDER_FIRED )
	RegisterSignal( SIG_DEFENDER_MOD_TOGGLED )
	Remote_RegisterClientFunction( "ServerToClient_Defender_SignalModToggled", "entity" )





}


void function OnWeaponActivate_weapon_defender_railgun( entity weapon )
{

}

void function OnWeaponReload_weapon_defender_railgun( entity weapon, int milestoneIndex )
{
	weapon.PlayWeaponEffect( DEFENDER_FX_RELOAD_1P, DEFENDER_FX_RELOAD_3P, "shell" )
	weapon.PlayWeaponEffect( DEFENDER_FX_RELOAD_1P, DEFENDER_FX_RELOAD_3P, "shell2" )
}


var function OnWeaponPrimaryAttack_weapon_defender_railgun( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	if ( weapon.GetWeaponChargeFraction() < 1.0 )
		return 0

	return FireDefender( weapon, attackParams )
}

bool function OnWeaponChargeBegin_weapon_defender_railgun( entity weapon )
{
	if ( weapon.GetWeaponChargeFraction() == 0.0 )
		weapon.EmitWeaponSound_1p3p( "Weapon_ChargeRifle_TriggerOn", "" )
	else
		weapon.EmitWeaponSound_1p3p( "weapon_chargerifle_chargeupclick_1p", "" )

	return true
}

int function FireDefender( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	weapon.Signal( SIG_DEFENDER_FIRED )

	weapon.EmitWeaponNpcSound( LOUD_WEAPON_AI_SOUND_RADIUS_MP, 0.2 )

	weapon.FireWeapon_Default( attackParams.pos, attackParams.dir, 1.0, 1.0, false )

	if ( weapon.HasMod( "altfire_selectfire" ) )
	{
		weapon.StopWeaponSound( "weapon_chargerifle_windup_auto_aftershot_3p" )
		weapon.EmitWeaponSound_1p3p( "weapon_chargerifle_windup_auto_aftershot_1p", "weapon_chargerifle_windup_auto_aftershot_3p" )

		thread DefenderHoldCharge_Thread( weapon )








	}

	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function DefenderHoldCharge_Thread( entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( SIG_DEFENDER_FIRED )
	weapon.EndSignal( SIG_DEFENDER_MOD_TOGGLED )

	OnThreadEnd(
		function() : ( weapon )
		{
			if ( IsValid( weapon ) )
			{
				weapon.StopWeaponSound( "weapon_chargerifle_windup_auto_aftershot_3p" )
				weapon.StopWeaponSound( "weapon_chargerifle_windup_auto_aftershot_1p" )


				if ( InPrediction() ) 

				{
					if ( weapon.HasMod( MOD_FULL_AUTO ) )
					{
						weapon.SetWeaponChargeFraction( 1.0 )
					}
				}
			}
		}
	)

	float time = Time() + 1.15

	while( time > Time() )
	{

		if ( InPrediction() ) 

			weapon.SetWeaponChargeFractionForced ( 1.0 ) 

		WaitFrame()
	}

	waitthread StopAftershotAudio_Thread( weapon )
}

void function StopAftershotAudio_Thread( entity weapon )
{
	wait 0.15

	if ( IsValid( weapon ) )
		weapon.StopWeaponSound( "weapon_chargerifle_windup_auto_aftershot_1p" )
}

void function OnWeaponActivate_weapon_defender( entity weapon )
{

		
		weapon.w.useRapidHitbeep = true

}

int function OnWeaponSustainedDischargeBegin_Defender( entity weapon )
{
	if ( !IsValid( weapon ) )
		return 3
	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}































































void function ServerToClient_Defender_SignalModToggled( entity weapon )
{
	if ( !IsValid( weapon ) )
		return

	weapon.Signal( SIG_DEFENDER_MOD_TOGGLED )
}

