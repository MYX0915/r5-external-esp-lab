
global function MpWeaponGrenadeDefensiveBombardment_Init
global function OnProjectileCollision_WeaponDefensiveBombardment
global function OnProjectileCollision_WeaponDefensiveBombardmentExplosion
global function OnWeaponTossReleaseAnimEvent_WeaponDefensiveBombardment
global function OnWeaponOwnerChanged_WeaponDefensiveBombardment
global function OnWeaponReadyToFire_WeaponDefensiveBombardment
global function OnWeaponDeactivate_WeaponDefensiveBombardment

#if DEV
global function SetDefensiveBombardmentDebugEnabled
global function GetDefensiveBombardmentDebugEnabled
#endif


const string DEFENSIVE_BOMBARDMENT_MISSILE_WEAPON = "mp_weapon_defensive_bombardment_weapon"

const string DEFENSIVE_BOMBARDMENT_MISSILE_TRIPLE_WEAPON = "mp_weapon_defensive_bombardment_triple_weapon"
const float TRIPLE_BOMBARDMENT_AR_SCALE = 0.5
const float NORMAL_BOMBARDMENT_AR_SCALE = 1.5


const asset FX_BOMBARDMENT_MARKER = $"P_ar_artillery_marker"

const float DEFENSIVE_BOMBARDMENT_DURATION			= 6.0 
const float DEFENSIVE_BOMBARDMENT_RADIUS 		 	= 1024 
const int	DEFENSIVE_BOMBARDMENT_DENSITY			= 6	
const float DEFENSIVE_BOMBARDMENT_SHELLSHOCK_DURATION = 4.0

const float DEFENSIVE_BOMBARDMENT_DELAY 			= 1.0 


const asset FX_DEFENSIVE_BOMBARDMENT_SCAN = $"P_artillery_marker_scan"

struct
{
#if DEV
		bool debugEnabled = false
#endif




} file

void function MpWeaponGrenadeDefensiveBombardment_Init()
{
	PrecacheWeapon( DEFENSIVE_BOMBARDMENT_MISSILE_WEAPON )

	PrecacheWeapon( DEFENSIVE_BOMBARDMENT_MISSILE_TRIPLE_WEAPON )

	PrecacheParticleSystem( FX_DEFENSIVE_BOMBARDMENT_SCAN )
	PrecacheParticleSystem( FX_BOMBARDMENT_MARKER )





}

#if DEV
void function SetDefensiveBombardmentDebugEnabled( bool enable = false )
{
	if( enable )
		file.debugEnabled = true
	else
		file.debugEnabled = false
}

bool function GetDefensiveBombardmentDebugEnabled()
{
	if( file.debugEnabled )
		return true

	return false
}
#endif

void function OnWeaponReadyToFire_WeaponDefensiveBombardment( entity weapon, WeaponTossPrepParams attackParams )
{
	Grenade_OnWeaponTossPrep(weapon, attackParams)



	entity owner = weapon.GetWeaponOwner()
	if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
	{
		TwoStepUltData data
		data.cancelType = eTwoStepCancelType.SCROLL
		TwoStepUlt_CreateRui( data )
	}


}

void function OnWeaponDeactivate_WeaponDefensiveBombardment( entity weapon )
{
	Grenade_OnWeaponDeactivate( weapon )



	entity owner = weapon.GetWeaponOwner()
	if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
	{
		thread TwoStepUlt_DestroyRui()
	}


}

void function OnWeaponOwnerChanged_WeaponDefensiveBombardment( entity weapon, WeaponOwnerChangedParams changeParams )
{
























}

var function OnWeaponTossReleaseAnimEvent_WeaponDefensiveBombardment( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()

	if ( !IsValid( owner ) )
		return


















	Grenade_OnWeaponTossReleaseAnimEvent( weapon, attackParams )
	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function OnProjectileCollision_WeaponDefensiveBombardment( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{
	entity player = projectile.GetOwner()
	if ( hitEnt == player )
		return

	if ( projectile.GrenadeHasIgnited() )
		return

	DeployableCollisionParams cp
	cp.pos = pos
	cp.normal = normal
	cp.hitEnt = hitEnt
	cp.hitBox = hitBox
	cp.isCritical = isCritical

	cp.deployableFlags = eDeployableFlags.VEHICLES_NO_STICK

	bool didStick = PlantStickyEntityOnWorldThatBouncesOffWalls( projectile, cp )













	projectile.GrenadeIgnite()
	projectile.SetDoesExplode( false )
}

void function OnProjectileCollision_WeaponDefensiveBombardmentExplosion( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical, bool isPassthrough )
{




















}
















































































































































