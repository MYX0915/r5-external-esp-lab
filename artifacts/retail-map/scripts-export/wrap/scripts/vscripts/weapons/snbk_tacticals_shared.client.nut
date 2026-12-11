
global function SNBK_Tacticals_Init
global function SNBK_Tacticals_Shared_IsEnabled
global function SNBK_Tacticals_RegisterWeaponSettings
global function SNBK_Tacticals_LaunchProjectile_Thread











const string SIG_SNBK_TACTICALS_LOCKON_END											= "snbk_tacticals_lockon_end"
const string SIG_SNBK_TACTICALS_TARGETING_END										= "snbk_tacticals_targeting_end"
const string SIG_SNBK_TACTICALS_HOMING_END											= "snbk_tacticals_homing_end"
const string SIG_SNBK_TACTICALS_THREAT_INDICATOR_END								= "snbk_tacticals_threat_indicator_end"
const string SIG_SNBK_TACTICALS_HAND_BUILDUP_END									= "snbk_tacticals_hand_buildup_end"


global enum eSNBKTacticalVFX
{
	LOCK_ON_ACQUIRE,
	LOCK_ON_MARK,
	HAND_BUILDUP,
}


struct SNBKProjectileData
{
	entity threatIndicator															= null
}

struct SNBKWeaponData
{
	entity bestLockOnTarget															= null
}

global struct SNBKVFXSetting
{
	asset vfxAsset																	= $""
	string attachPoint																= ""
}

global struct SNBKWeaponDamageSettings
{
	int radius = 100
	int damage = 20
	float boltRadiusGrowTime = 0.55
	float boltRadiusExponent = 1.5
	float shieldDamageScale = 1.0
	bool doOnHitPing = true
	bool doesRadialDamage = false
	int radialDamage = 10
	int damageSourceId = eDamageSourceId.damagedef_unknown
	float waitPerPiercingTick = 0.2
	float breachGlassDamageMod = 1.5
}

global struct SNBKWeaponMissileSettings
{
	float homingSpeed = 1500.0
	float noTargetSpeed = 3000.0
	float lifetime = 5.0
	float farDist = 800
	float farDistSqr = 640000 
	float closeDist = 200
	float closeDistSqr = 40000 
	float homingShortDelay = 0.15
	float homingLongDelay = 0.2
}

global struct SNBKWeaponTargetingSettings
{
	int maxFOV = 5
	float maxRange = 3000.0
	float minRange = 120.0
	float lockOnDelay = 0.1
	float lockOnTimeout = 4.0
}

global struct SNBKWeaponSettings
{
	SNBKWeaponDamageSettings damageSettings
	SNBKWeaponMissileSettings missileSettings
	SNBKWeaponTargetingSettings targetingSettings
	table< int, SNBKVFXSetting > idToVFXSetting
}

struct
{
	table< string, SNBKWeaponSettings > weaponRefToWeaponSettings
	table< entity, SNBKProjectileData > projectileToData
	table< entity, SNBKWeaponData > weaponToWeaponData
} file

void function SNBK_Tacticals_Init()
{
	if ( !SNBK_Tacticals_Shared_IsEnabled() )
		return

	
	RegisterSignal( SIG_SNBK_TACTICALS_LOCKON_END )
	RegisterSignal( SIG_SNBK_TACTICALS_TARGETING_END )
	RegisterSignal( SIG_SNBK_TACTICALS_HOMING_END )
	RegisterSignal( SIG_SNBK_TACTICALS_THREAT_INDICATOR_END )
	RegisterSignal( SIG_SNBK_TACTICALS_HAND_BUILDUP_END )

	SnapBack_AddCallback_OnPlayerExitFighterMode( SNBK_Tacticals_Shared_OnPlayerExitFighterMode )
}

bool function SNBK_Tacticals_Shared_IsEnabled()
{
	return GetCurrentPlaylistVarBool( "snbk_tacticals_shared_is_enabled", false )
}

void function SNBK_Tacticals_RegisterWeaponSettings( string weaponRef, SNBKWeaponSettings weaponSettings )
{
	file.weaponRefToWeaponSettings[weaponRef] <- weaponSettings
}





















































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____PROJECTILE___________________________(){}
#endif

void function SNBK_Tacticals_LaunchProjectile_Thread( entity weapon, vector pos, vector dir )
{
	AssertIsNewThread()

	entity owner = weapon.GetOwner()
	if ( !IsValid( owner ) )
		return

	EndSignal( owner, "OnDeath", "OnDestroy" )

	OnThreadEnd(
		function() : ( owner )
		{



		}
	)


















	wait 0.3
}


































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____HOMING_____________________________(){}
#endif
















































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACK_____________________________(){}
#endif

void function SNBK_Tacticals_Shared_OnPlayerExitFighterMode( entity player )
{

		FightersGear_DestroyTargetingRui( player )

}