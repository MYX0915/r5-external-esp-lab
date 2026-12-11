global function MpAbilityEnergySphere_Init
global function EnergySphere_GetAbilityName
global function OnWeaponActivate_ability_energy_sphere
global function OnWeaponDeactivate_ability_energy_sphere
global function OnWeaponAttemptOffhandSwitch_ability_energy_sphere
global function OnWeaponChargeBegin_ability_energy_sphere
global function OnWeaponPrimaryAttack_ability_energy_sphere

const string ENERGY_SPHERE_WEAPON_REF = "mp_ability_snbk_energy_sphere"


const string SIG_SNBK_ENERGY_SPHERE_ATTACK_END = "EnergySphereAttackEnd"
const string SIG_SNBK_ENERGY_SPHERE_EXIT_TRIGGER = "EnergySpherePlayerExitTrigger"
const string SIG_SNBK_ENERGY_SPHERE_ATTACK_INTERRUPTED = "EnergySphereAttackInterrupted"





const string SFX_SNBK_ENERGY_SPHERE_CHARGE_UP_1P = "Snbk_China_Ult_EnergySphere_ChargeUp_1p"
const string SFX_SNBK_ENERGY_SPHERE_CHARGE_UP_3P = "Snbk_China_Ult_EnergySphere_ChargeUp_3p"
const string SFX_SNBK_ENERGY_SPHERE_DEPLOY_1P = "Snbk_China_Ult_EnergySphere_Blast_1p"
const string SFX_SNBK_ENERGY_SPHERE_DEPLOY_3P = "Snbk_China_Ult_EnergySphere_Blast_3p"


const asset EMP_CHARGE_UP_FX = $"P_snapback_china_ult_start"
const asset EMP_RADIUS_FX = $"P_snapback_china_ult_dome"
const asset EMP_RADIUS_hands_FX = $"P_snapback_china_ult_dome_Hands"
const string ENERGY_SPHERE_GROUND_IMPACT = "snapback_china_ult"

const string IN_AIR_STOP_PLAYER_SETTING = "in_air_stop"


struct
{
	float damageRadius = 250.0
	int damage = 30
	float damageInterval = 0.30
	float buildupDuration = 0.5
	float abilityDuration = 2.0
	float knockbackMagnitude = 300.0
	float knockbackZVelocity = 300.0
} tuning

struct
{
#if DEV
	bool drawDebug = false
#endif

} file

void function MpAbilityEnergySphere_Init()
{
	if ( !EnergySphere_IsAbilityEnabled() )
		return

	RegisterTuningStruct( "tuning", "snbk_energysphere_" )

	RegisterVariables()





		tuning.abilityDuration = GetWeaponInfoFileKeyField_GlobalFloat( ENERGY_SPHERE_WEAPON_REF, "fire_duration" )
		tuning.buildupDuration = GetWeaponInfoFileKeyField_GlobalFloat( ENERGY_SPHERE_WEAPON_REF, "charge_time" )
}

void function RegisterVariables()
{
	
	PrecacheParticleSystem( EMP_CHARGE_UP_FX )
	PrecacheParticleSystem( EMP_RADIUS_FX )
	PrecacheParticleSystem( EMP_RADIUS_hands_FX )

	
	RegisterSignal( SIG_SNBK_ENERGY_SPHERE_ATTACK_END )
	RegisterSignal( SIG_SNBK_ENERGY_SPHERE_EXIT_TRIGGER )
	RegisterSignal( SIG_SNBK_ENERGY_SPHERE_ATTACK_INTERRUPTED )

	PrecacheImpactEffectTable( ENERGY_SPHERE_GROUND_IMPACT)

	if ( SnapBack_DestructibleVehicle_IsEnabled() )
	{



	}
}

bool function EnergySphere_IsAbilityEnabled()
{
	return GetCurrentPlaylistVarBool( "snbk_energysphere_is_enabled", false )
}

string function EnergySphere_GetAbilityName()
{
	if ( EnergySphere_IsAbilityEnabled() )
		return "mp_ability_snbk_energy_sphere"

	Assert( false, FUNC_NAME() + " :: Ability is not enabled. Can not attach to fighter" )

	return ""
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____WEAPON_FUNCTIONS___________________________(){}
#endif

void function OnWeaponActivate_ability_energy_sphere( entity weapon )
{
	tuning.damage = GetWeaponInfoFileKeyField_GlobalInt( ENERGY_SPHERE_WEAPON_REF, "trigger_damage" )





}

void function OnWeaponDeactivate_ability_energy_sphere( entity weapon )
{











}

bool function OnWeaponAttemptOffhandSwitch_ability_energy_sphere( entity weapon )
{
	if ( !FightersGear_CanPlayerPerformAbility( weapon.GetOwner(), weapon ) )
		return false

	return true
}

bool function OnWeaponChargeBegin_ability_energy_sphere( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )

	if ( !FightersGear_CanPlayerPerformAbility( ownerPlayer, weapon ) )
		return false














	return true
}

var function OnWeaponPrimaryAttack_ability_energy_sphere( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	if ( !IsValid( ownerPlayer ) )
		return 0








	
	PlayerUsedOffhand( ownerPlayer, weapon )

	return weapon.GetAmmoPerShot()
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____ATTACK_START___________________________(){}
#endif

void function EnergySphere_Deploy_Thread( entity player, entity weapon )
{
	AssertIsNewThread()

	EndSignal( player, "OnDeath", "OnDestroy", "BleedOut_OnStartDying", SIG_SNBK_ENERGY_SPHERE_ATTACK_INTERRUPTED )










	OnThreadEnd(
		function( string signalId ) : ( player )
		{
			if ( IsValid( player ) )
			{
































				Signal( player, SIG_SNBK_ENERGY_SPHERE_ATTACK_END )
				Signal( player, SIG_FIGHTERS_GEAR_ABILITY_FINISHED )
			}
		}
	)












	wait tuning.abilityDuration
}






























#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____ATTACK_ACTIVE___________________________(){}
#endif






























































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____EFFECTS___________________________(){}
#endif



























































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____DEV___________________________(){}
#endif







