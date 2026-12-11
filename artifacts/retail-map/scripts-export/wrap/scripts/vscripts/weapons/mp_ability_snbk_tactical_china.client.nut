global function Ability_SNBK_TacticalChina_Init
global function Ability_SNBK_TacticalChina_OnWeaponActivate
global function Ability_SNBK_TacticalChina_OnWeaponDeactivate
global function Ability_SNBK_TacticalChina_OnWeaponAttemptOffhandSwitch
global function Ability_SNBK_TacticalChina_OnWeaponToss
global function Ability_SNBK_TacticalChina_OnWeaponTossPrep
global function Ability_SNBK_TacticalChina_OnProjectileCollision

const string ABILITY_SNBK_TACTICAL_CHINA_REF											= "mp_ability_snbk_tactical_china"


const asset VFX_SNBK_TACTICAL_CHINA_LOCK_ON_ACQUIRE										= $"P_clbr_tac_wpn_Lockon_init"
const asset VFX_SNBK_TACTICAL_CHINA_LOCK_ON_MARK										= $"P_clbr_tac_wpn_Lockon"
const asset VFX_SNBK_TACTICAL_CHINA_BUILDUP												= $"P_snapback_china_tack_start"


const string SFX_SNBK_TACTICAL_CHINA_PROJECTILE_HOLD_1P									= "Snbk_China_Wavemotionfist_Hold_1p"
const string SFX_SNBK_TACTICAL_CHINA_PROJECTILE_HOLD_3P									= "Snbk_China_Wavemotionfist_Hold_3p"
const string SFX_SNBK_TACTICAL_CHINA_PROJECTILE_IDLE_1P									= "Snbk_Wavemotionfist_Idle_3p"
const string SFX_SNBK_TACTICAL_CHINA_PROJECTILE_FIRE_1P									= "Snbk_China_Wavemotionfist_Fire_1p"
const string SFX_SNBK_TACTICAL_CHINA_PROJECTILE_FIRE_3P									= "Snbk_China_Wavemotionfist_Fire_3p"

struct
{
	bool  hasSettingsData = false
	int   damageRadius = 100
	int   damage = 35
	float boltRadiusGrowTime = 0.55
	float boltRadiusExponent = 1.5
	float shieldDamageScale = 1.0
	bool  doOnHitPing = true
	bool doesRadialDamage = false
	int radialDamage = 10
	float waitPerPiercingTick = 0.25
	float breachGlassDamageMod = 2.0

	
	float missileHomingSpeed = 1500.0
	float missileNoTargetSpeed = 3000.0
	float missileLifetime = 5.0
	float missileFarDist = 800
	float missileFarDistSqr = 640000 
	float missileCloseDist = 200
	float missileCloseDistSqr = 40000 
	float missileHomingShortDelay = 0.15
	float missileHomingLongDelay = 0.2

	
	int targetingMaxFOV = 8
	float targetingMaxRange = 2047.0
	float targetingMinRange = 120.0
	float targetingLockOnDelay = 0.1
	float targetingLockOnTimeout = 4.0
} tuning

struct
{
	SNBKWeaponSettings weaponSettings
} file

void function Ability_SNBK_TacticalChina_Init()
{
	if ( !Ability_SNBK_TacticalChina_IsEnabled() )
		return

	RegisterTuningStruct( "tuning", "snbk_tactical_china_" )

	PrecacheParticleSystem( VFX_SNBK_TACTICAL_CHINA_LOCK_ON_ACQUIRE )
	PrecacheParticleSystem( VFX_SNBK_TACTICAL_CHINA_LOCK_ON_MARK )
	PrecacheParticleSystem( VFX_SNBK_TACTICAL_CHINA_BUILDUP )

	Ability_SNBK_TacticalChina_SetWeaponSettings()









}

bool function Ability_SNBK_TacticalChina_IsEnabled()
{
	return GetCurrentPlaylistVarBool( "snbk_tactical_china_is_enabled", false ) && SNBK_Tacticals_Shared_IsEnabled()
}

void function Ability_SNBK_TacticalChina_SetWeaponSettings()
{
	file.weaponSettings.damageSettings.boltRadiusExponent = tuning.boltRadiusExponent
	file.weaponSettings.damageSettings.boltRadiusGrowTime = tuning.boltRadiusGrowTime
	file.weaponSettings.damageSettings.damage = tuning.damage
	file.weaponSettings.damageSettings.radialDamage = tuning.radialDamage
	file.weaponSettings.damageSettings.radius = tuning.damageRadius
	file.weaponSettings.damageSettings.doesRadialDamage = tuning.doesRadialDamage
	file.weaponSettings.damageSettings.doOnHitPing = tuning.doOnHitPing
	file.weaponSettings.damageSettings.shieldDamageScale = tuning.shieldDamageScale
	file.weaponSettings.damageSettings.damageSourceId = eDamageSourceId.mp_ability_snbk_tactical_china
	file.weaponSettings.damageSettings.waitPerPiercingTick = tuning.waitPerPiercingTick	
	file.weaponSettings.damageSettings.breachGlassDamageMod = tuning.breachGlassDamageMod

	file.weaponSettings.missileSettings.closeDist = tuning.missileCloseDist
	file.weaponSettings.missileSettings.closeDistSqr = tuning.missileCloseDistSqr
	file.weaponSettings.missileSettings.farDist = tuning.missileFarDist
	file.weaponSettings.missileSettings.farDistSqr = tuning.missileFarDistSqr
	file.weaponSettings.missileSettings.homingShortDelay = tuning.missileHomingShortDelay
	file.weaponSettings.missileSettings.homingLongDelay = tuning.missileHomingLongDelay
	file.weaponSettings.missileSettings.homingSpeed = tuning.missileHomingSpeed
	file.weaponSettings.missileSettings.noTargetSpeed = tuning.missileNoTargetSpeed
	file.weaponSettings.missileSettings.lifetime = tuning.missileLifetime

	file.weaponSettings.targetingSettings.lockOnDelay = tuning.targetingLockOnDelay
	file.weaponSettings.targetingSettings.lockOnTimeout = tuning.targetingLockOnTimeout
	file.weaponSettings.targetingSettings.maxFOV = tuning.targetingMaxFOV
	file.weaponSettings.targetingSettings.maxRange = tuning.targetingMaxRange
	file.weaponSettings.targetingSettings.minRange = tuning.targetingMinRange

	{
		SNBKVFXSetting vfxSetting
		vfxSetting.vfxAsset = VFX_SNBK_TACTICAL_CHINA_LOCK_ON_ACQUIRE
		vfxSetting.attachPoint = "CHESTFOCUS"
		file.weaponSettings.idToVFXSetting[eSNBKTacticalVFX.LOCK_ON_ACQUIRE] <- vfxSetting
	}
	{
		SNBKVFXSetting vfxSetting
		vfxSetting.vfxAsset = VFX_SNBK_TACTICAL_CHINA_LOCK_ON_MARK
		vfxSetting.attachPoint = "CHESTFOCUS"
		file.weaponSettings.idToVFXSetting[eSNBKTacticalVFX.LOCK_ON_MARK] <- vfxSetting
	}
	{
		SNBKVFXSetting vfxSetting
		vfxSetting.vfxAsset = VFX_SNBK_TACTICAL_CHINA_BUILDUP
		vfxSetting.attachPoint = "R_HAND"
		file.weaponSettings.idToVFXSetting[eSNBKTacticalVFX.HAND_BUILDUP] <- vfxSetting
	}

	SNBK_Tacticals_RegisterWeaponSettings( ABILITY_SNBK_TACTICAL_CHINA_REF, file.weaponSettings )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____WEAPON_FUNCTIONS___________________________(){}
#endif

void function Ability_SNBK_TacticalChina_OnWeaponActivate( entity weapon )
{














		entity owner = weapon.GetWeaponOwner()
		if ( IsValid( owner ) )
		{
			FightersGear_CreateTargetingRui( owner, SrgbToLinear( UNHINGED_COLOR_UI ) )
		}


	weapon.EmitWeaponSound_1p3p( SFX_SNBK_TACTICAL_CHINA_PROJECTILE_HOLD_1P, SFX_SNBK_TACTICAL_CHINA_PROJECTILE_HOLD_3P )
}

void function Ability_SNBK_TacticalChina_OnWeaponDeactivate( entity weapon )
{
	weapon.StopWeaponSound( SFX_SNBK_TACTICAL_CHINA_PROJECTILE_HOLD_1P )
	weapon.StopWeaponSound( SFX_SNBK_TACTICAL_CHINA_PROJECTILE_HOLD_3P )

	entity owner = weapon.GetOwner()
	if ( IsValid( owner ) )
	{
		StopSoundOnEntity( owner, SFX_SNBK_TACTICAL_CHINA_PROJECTILE_IDLE_1P )	


			FightersGear_DestroyTargetingRui( owner )





	}

}


bool function Ability_SNBK_TacticalChina_OnWeaponAttemptOffhandSwitch( entity weapon )
{
	if ( !FightersGear_CanPlayerPerformAbility( weapon.GetOwner(), weapon ) )
		return false

	return true
}

var function Ability_SNBK_TacticalChina_OnWeaponToss( entity weapon, WeaponPrimaryAttackParams attackParams )
{

	if ( !(InPrediction() && IsFirstTimePredicted()) )
		return


	weapon.StopWeaponSound( SFX_SNBK_TACTICAL_CHINA_PROJECTILE_HOLD_1P )
	weapon.StopWeaponSound( SFX_SNBK_TACTICAL_CHINA_PROJECTILE_HOLD_3P )
	weapon.EmitWeaponSound_1p3p( SFX_SNBK_TACTICAL_CHINA_PROJECTILE_FIRE_1P, SFX_SNBK_TACTICAL_CHINA_PROJECTILE_FIRE_3P )

	entity owner = weapon.GetWeaponOwner()
	if ( !IsValid( owner ) )
		return





	StopSoundOnEntity( owner, SFX_SNBK_TACTICAL_CHINA_PROJECTILE_IDLE_1P )	

	if ( owner.IsPlayer() )
	{
		PlayerUsedOffhand( owner, weapon )
	}

	thread SNBK_Tacticals_LaunchProjectile_Thread( weapon, attackParams.pos, attackParams.dir )

	return weapon.GetAmmoPerShot()
}

void function Ability_SNBK_TacticalChina_OnWeaponTossPrep( entity weapon, WeaponTossPrepParams prepParams )
{




}

void function Ability_SNBK_TacticalChina_OnProjectileCollision( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{



}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif











