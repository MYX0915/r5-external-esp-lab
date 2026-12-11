global function MpWeaponWaveMotionFist_Init
global function OnWeaponActivate_waveMotionFist
global function OnWeaponDeactivate_waveMotionFist
global function OnWeaponAttemptOffhandSwitch_waveMotionFist
global function OnWeaponToss_waveMotionFist
global function OnWeaponTossPrep_waveMotionFist
global function OnProjectileCollision_waveMotionFist

const string ABILITY_SNBK_WAVE_MOTION_FIST_REF										= "mp_ability_snbk_wave_motion_fist"


const string WAVEMOTIONFIST_SOUND_PROJECTILE_FIRE_3P    = "Snbk_Wavemotionfist_Fire_3p"
const string WAVEMOTIONFIST_SOUND_PROJECTILE_FIRE_1P    = "Snbk_Wavemotionfist_Fire_1p"
const string WAVEMOTIONFIST_SOUND_PROJECTILE_HOLD_3P    = "Snbk_Wavemotionfist_Hold_3p"
const string WAVEMOTIONFIST_SOUND_PROJECTILE_HOLD_1P	= "Snbk_Wavemotionfist_Hold_1p"
const string WAVEMOTIONFIST_SOUND_PROJECTILE_IDLE_1P	= "Snbk_Wavemotionfist_Idle_1p"


const string WMF_LOCKED_ON_1P = "Snbk_China_Wavemotionfist_Lock_1p_to_3p"
const string WMF_TARGET_OF_LOCK_ON_1P = "Snbk_China_Wavemotionfist_Lock_3p_to_1p"
const string WMF_LOCKED_ON_LOST_1P = "Snbk_China_Wavemotionfist_Lock_1p_to_3p_Lost"
const string WMF_TARGET_OF_LOCK_ON_LOST_1P = "Snbk_China_Wavemotion_Lock_3p_to_1p_Lost"
const string WMF_HOMING_MISSILE_SFX_LOOP = "Snbk_China_Wavemotionfist_Fire_1p"


const asset WMF_LOCK_ON_INIT = $"P_clbr_tac_wpn_Lockon_init"
const asset WMF_LOCK_ON_MARKER = $"P_clbr_tac_wpn_Lockon"
const asset BUILDUP_FX = $"P_snapback_japan_tact_start"



global const string WAVE_MOTION_FIST_THREAT_INDICATOR_SCRIPTNAME = "WaveMotionFist_threat"


struct
{
	bool  hasSettingsData = false
	int   waveFistRadius = 100
	int   waveFistDamage = 50
	float boltRadiusGrowTime = 0.55
	float boltRadiusExponent = 1.5
	float shieldDamageScale = 1.0
	bool  doOnHitPing = true
	bool doesRadialDamage = false
	int radialDamage = 10
	float waitPerPiercingTick = 0.25
	float breachGlassDamageMod = 4.0

	
	float missileHomingSpeed = 1500.0
	float missileNoTargetSpeed = 3000.0
	float missileLifetime = 5.0
	float missileFarDist = 800
	float missileFarDistSqr = 800*800
	float missileCloseDist = 200
	float missileCloseDistSqr = 200*200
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

void function MpWeaponWaveMotionFist_Init()
{
	if ( !WaveMotionFist_IsAbilityEnabled() )
		return

	RegisterTuningStruct( "tuning", "snbk_wavemotionfist_" )

	PrecacheParticleSystem( WMF_LOCK_ON_INIT )
	PrecacheParticleSystem( WMF_LOCK_ON_MARKER )
	PrecacheParticleSystem( BUILDUP_FX )

	WaveMotionFist_SetWeaponSettings()









}

bool function WaveMotionFist_IsAbilityEnabled()
{
	return GetCurrentPlaylistVarBool( "snbk_wavemotionfist_is_enabled", false ) && SNBK_Tacticals_Shared_IsEnabled()
}

void function WaveMotionFist_SetWeaponSettings()
{
	file.weaponSettings.damageSettings.boltRadiusExponent = tuning.boltRadiusExponent
	file.weaponSettings.damageSettings.boltRadiusGrowTime = tuning.boltRadiusGrowTime
	file.weaponSettings.damageSettings.damage = tuning.waveFistDamage
	file.weaponSettings.damageSettings.radialDamage = tuning.radialDamage
	file.weaponSettings.damageSettings.radius = tuning.waveFistRadius
	file.weaponSettings.damageSettings.doesRadialDamage = tuning.doesRadialDamage
	file.weaponSettings.damageSettings.doOnHitPing = tuning.doOnHitPing
	file.weaponSettings.damageSettings.shieldDamageScale = tuning.shieldDamageScale
	file.weaponSettings.damageSettings.damageSourceId = eDamageSourceId.mp_ability_snbk_wave_motion_fist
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
		vfxSetting.vfxAsset = WMF_LOCK_ON_INIT
		vfxSetting.attachPoint = "CHESTFOCUS"
		file.weaponSettings.idToVFXSetting[eSNBKTacticalVFX.LOCK_ON_ACQUIRE] <- vfxSetting
	}
	{
		SNBKVFXSetting vfxSetting
		vfxSetting.vfxAsset = WMF_LOCK_ON_MARKER
		vfxSetting.attachPoint = "CHESTFOCUS"
		file.weaponSettings.idToVFXSetting[eSNBKTacticalVFX.LOCK_ON_MARK] <- vfxSetting
	}
	{
		SNBKVFXSetting vfxSetting
		vfxSetting.vfxAsset = BUILDUP_FX
		vfxSetting.attachPoint = "R_HAND"
		file.weaponSettings.idToVFXSetting[eSNBKTacticalVFX.HAND_BUILDUP] <- vfxSetting
	}

	SNBK_Tacticals_RegisterWeaponSettings( ABILITY_SNBK_WAVE_MOTION_FIST_REF, file.weaponSettings )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____WEAPON_FUNCTIONS___________________________(){}
#endif

void function OnWeaponActivate_waveMotionFist( entity weapon )
{











		entity owner = weapon.GetWeaponOwner()
		if ( IsValid( owner ) )
		{
			FightersGear_CreateTargetingRui( owner, SrgbToLinear( UNHINGED_COLOR_UI ) )
		}


	weapon.EmitWeaponSound_1p3p( WAVEMOTIONFIST_SOUND_PROJECTILE_HOLD_1P, WAVEMOTIONFIST_SOUND_PROJECTILE_HOLD_3P )
}

void function OnWeaponDeactivate_waveMotionFist( entity weapon )
{
	weapon.StopWeaponSound( WAVEMOTIONFIST_SOUND_PROJECTILE_HOLD_1P )
	weapon.StopWeaponSound( WAVEMOTIONFIST_SOUND_PROJECTILE_HOLD_3P )

	entity owner = weapon.GetOwner()
	if ( IsValid( owner ) )
	{
		StopSoundOnEntity( owner, WAVEMOTIONFIST_SOUND_PROJECTILE_IDLE_1P )	


			FightersGear_DestroyTargetingRui( owner )





	}
}


bool function OnWeaponAttemptOffhandSwitch_waveMotionFist( entity weapon )
{
	if ( !FightersGear_CanPlayerPerformAbility( weapon.GetOwner(), weapon ) )
		return false

	return true
}

var function OnWeaponToss_waveMotionFist( entity weapon, WeaponPrimaryAttackParams attackParams )
{

		if ( !(InPrediction() && IsFirstTimePredicted()) )
			return


	weapon.StopWeaponSound( WAVEMOTIONFIST_SOUND_PROJECTILE_HOLD_1P )
	weapon.StopWeaponSound( WAVEMOTIONFIST_SOUND_PROJECTILE_HOLD_3P )
	weapon.EmitWeaponSound_1p3p( WAVEMOTIONFIST_SOUND_PROJECTILE_FIRE_1P, WAVEMOTIONFIST_SOUND_PROJECTILE_FIRE_3P )

	entity owner = weapon.GetWeaponOwner()
	if ( !IsValid( owner ) )
		return





	StopSoundOnEntity( owner, WAVEMOTIONFIST_SOUND_PROJECTILE_IDLE_1P )	

	if ( owner.IsPlayer() )
	{
		PlayerUsedOffhand( owner, weapon )
	}

	thread SNBK_Tacticals_LaunchProjectile_Thread( weapon, attackParams.pos, attackParams.dir )
	return weapon.GetAmmoPerShot()
}

void function OnWeaponTossPrep_waveMotionFist( entity weapon, WeaponTossPrepParams prepParams )
{




}

void function OnProjectileCollision_waveMotionFist( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{



}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif











