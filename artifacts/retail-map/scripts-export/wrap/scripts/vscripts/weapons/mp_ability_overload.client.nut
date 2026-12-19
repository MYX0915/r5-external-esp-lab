global function OnWeaponPrimaryAttack_Overload
global function MpAbilityOverload_Init
global function MpAbilityOverload_OnWeaponTossPrep
global function OnWeaponDeactivate_Overload

const asset OVERLOAD_CHARGE_UP_FX = $"P_emp_chargeup"
const asset OVERLOAD_RADIUS_FX = $"P_emp_charge_radius_MDL"
const asset FX_EMP_SUPPORT_FX = $"P_emp_explosion"
const asset OVERLOAD_WARNING_FX_3P = $"P_emp_body_human"
const asset OVERLOAD_BIG_CHARGE_UP_FX = $"P_emp_chargeup_focus_inf"

const string OVERLOAD_EXPLOSION_TABLE = "exp_drone_emp"
const string OVERLOAD_CHARGE_UP_SFX = "Char11_UltimateA_A_3p"

struct
{
} file

struct
{
	float empRadius = 1180.0
	bool useThrow = true
	bool useSonarScan = true
} tuning

void function MpAbilityOverload_Init()
{
	RegisterTuningStruct( "tuning", "bh_overload_" )

	PrecacheWeapon( "mp_ability_overload" )
	PrecacheParticleSystem( OVERLOAD_BIG_CHARGE_UP_FX )




}

void function MpAbilityOverload_OnWeaponTossPrep( entity weapon, WeaponTossPrepParams prepParams )
{
	entity weaponOwner = weapon.GetWeaponOwner()

	if ( tuning.useThrow )
	{
		weapon.EmitWeaponSound_1p3p( GetGrenadeDeploySound_1p( weapon ), GetGrenadeDeploySound_3p( weapon ) )
	}










}


var function OnWeaponPrimaryAttack_Overload( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity weaponOwner = weapon.GetWeaponOwner()
	Assert ( weaponOwner.IsPlayer() )

	int ammoReq = weapon.GetAmmoPerShot()

	if ( tuning.useThrow )
	{
		weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )
		entity deployable = ThrowDeployable( weapon, attackParams, 1000.0, OnOverloadDevicePlanted, null, null )
		if ( deployable )
		{
			entity player = weapon.GetWeaponOwner()
			PlayerUsedOffhand( player, weapon, true, deployable )












		}
	}
	else
	{
		PlayerUsedOffhand( weaponOwner, weapon )
		thread Overload_Start( weaponOwner, weaponOwner, true )
	}

	return ammoReq
}


void function OnWeaponDeactivate_Overload( entity weapon )
{
	entity weaponOwner = weapon.GetWeaponOwner()








}

void function OnOverloadDevicePlanted( entity projectile, DeployableCollisionParams collisionParams )
{























































}

void function DeployOverloadDevice( entity owner, entity device )
{
	waitthread Overload_Start( owner, device, false )

	wait 2.0

	waitthread Overload_Start( owner, device, false )

	wait 2.0

	waitthread Overload_Start( owner,device, true )

	device.Destroy()
}

void function Overload_Start( entity playerOwner, entity sourceEnt, bool isBig )
{
	EndSignal( sourceEnt, "OnDestroy" )











































































































































































}





















































































































































































































