global function DroneZap_Init

global function OnWeaponActivate_weapon_drone_zap
global function OnWeaponDeactivate_weapon_drone_zap
global function OnProjectileCollision_drone_zap



const asset DRONE_ZAP_IMPACT_EFFCT = $"P_crypto_zap_aoe"
const asset DRONE_ZAP_IMPACT_E_EFFCT = $"P_crypto_zap_e_aoe"



void function DroneZap_Init()
{
	PrecacheParticleSystem( DRONE_ZAP_IMPACT_EFFCT )
	PrecacheParticleSystem( DRONE_ZAP_IMPACT_E_EFFCT )
}

void function OnWeaponActivate_weapon_drone_zap( entity weapon )
{
}

void function OnWeaponDeactivate_weapon_drone_zap( entity weapon )
{
}

void function OnProjectileCollision_drone_zap( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{







}




















































