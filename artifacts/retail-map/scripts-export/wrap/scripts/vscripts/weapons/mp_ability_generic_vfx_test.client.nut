global function MpWeaponGenericVFX_Init

global function OnWeaponActivate_GenericVFX
global function OnWeaponDeactivate_GenericVFX
global function OnWeaponTossCancel_weapon_GenericVFX
global function OnWeaponTossReleaseAnimEvent_weapon_GenericVFX
global function OnProjectileCollision_weapon_GenericVFX

const asset SPAWN_ENT = $"mdl/props/sparrow_ult_arrow/w_sparrow_tact.rmdl"

const asset GENERIC_FX_EXPLOSION = $"DEV_explosion_radius_color"
const asset GENERIC_FX_GAS = $"DEV_gas_radius_color_alpha"
const asset GENERIC_FX_LINE = $"DEV_line_scale_color_alpha"
const asset GENERIC_FX_PLANE_CURVED = $"DEV_plane_curve_radius_color_alpha"
const asset GENERIC_FX_PLANE_RECT = $"DEV_plane_rect_radius_color_alpha"
const asset GENERIC_FX_PLANE_SQUARE = $"DEV_plane_square_radius_color_alpha"
const asset GENERIC_FX_PLANE_TALL = $"DEV_plane_tall_radius_color_alpha"
const asset GENERIC_FX_PREVIEW_RADIUS = $"DEV_preview_ring_radius_color_alpha"
const asset GENERIC_FX_PREVIEW_CYL = $"DEV_preview_cyl_radius_color_alpha"
const asset GENERIC_FX_PREVIEW_SPHERE = $"DEV_preview_sphere_radius_color_alpha"

const asset GENERIC_FLASH_1P_SCREEN_FX = $"DEV_1p_flash_color_alpha"
int COCKPIT_GENERIC_FLASH_1P_SCREEN_FX

const asset GENERIC_LOOP_1P_SCREEN_FX = $"DEV_1p_loop_color_alpha"
int COCKPIT_GENERIC_LOOP_1P_SCREEN_FX

const asset GENERIC_LOOP_ELEC_1P_SCREEN_FX = $"DEV_1p_loop_elec_color_alpha"
int COCKPIT_GENERIC_LOOP_ELEC_1P_SCREEN_FX

const asset GENERIC_LOOP_SPARKLE_1P_SCREEN_FX = $"DEV_1p_loop_sparkle_color_alpha"
int COCKPIT_GENERIC_LOOP_SPARKLE_1P_SCREEN_FX

const asset GENERIC_LOOP_STREAKS_1P_SCREEN_FX = $"DEV_1p_loop_streaks_color_alpha"
int COCKPIT_GENERIC_LOOP_STREAKS_1P_SCREEN_FX

void function MpWeaponGenericVFX_Init()
{
	PrecacheParticleSystem( GENERIC_FX_EXPLOSION )
	PrecacheParticleSystem( GENERIC_FX_GAS )
	PrecacheParticleSystem( GENERIC_FX_LINE )
	PrecacheParticleSystem( GENERIC_FX_PLANE_CURVED )
	PrecacheParticleSystem( GENERIC_FX_PLANE_RECT )
	PrecacheParticleSystem( GENERIC_FX_PLANE_SQUARE )
	PrecacheParticleSystem( GENERIC_FX_PLANE_TALL )
	PrecacheParticleSystem( GENERIC_FX_PREVIEW_RADIUS )
	PrecacheParticleSystem( GENERIC_FX_PREVIEW_CYL )
	PrecacheParticleSystem( GENERIC_FX_PREVIEW_SPHERE )

	COCKPIT_GENERIC_FLASH_1P_SCREEN_FX = PrecacheParticleSystem( GENERIC_FLASH_1P_SCREEN_FX )
	COCKPIT_GENERIC_LOOP_1P_SCREEN_FX = PrecacheParticleSystem( GENERIC_LOOP_1P_SCREEN_FX )
	COCKPIT_GENERIC_LOOP_ELEC_1P_SCREEN_FX = PrecacheParticleSystem( GENERIC_LOOP_ELEC_1P_SCREEN_FX )
	COCKPIT_GENERIC_LOOP_SPARKLE_1P_SCREEN_FX = PrecacheParticleSystem( GENERIC_LOOP_SPARKLE_1P_SCREEN_FX )
	COCKPIT_GENERIC_LOOP_STREAKS_1P_SCREEN_FX = PrecacheParticleSystem( GENERIC_LOOP_STREAKS_1P_SCREEN_FX )

	PrecacheModel( SPAWN_ENT )
}






var function OnWeaponTossCancel_weapon_GenericVFX( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetOwner()

	return 0
}

var function OnWeaponTossReleaseAnimEvent_weapon_GenericVFX( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetOwner()

	bool spawn1pEffects = true
	var result = -1


		if( spawn1pEffects )
			thread Spawn1pEffects( player )


	if( !spawn1pEffects )
		result = Projectile_FireProjectile( weapon, attackParams )

	return result
}


int function Projectile_FireProjectile( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )
	bool projectilePredicted      = PROJECTILE_PREDICTED
	bool projectileLagCompensated = PROJECTILE_LAG_COMPENSATED







	entity grenade     = Grenade_Launch( weapon, attackParams.pos, (attackParams.dir), projectilePredicted, projectileLagCompensated, weapon.GetWeaponDamageFlags(), ZERO_VECTOR )
	entity weaponOwner = weapon.GetWeaponOwner()
	weaponOwner.Signal( "ThrowGrenade" )

	PlayerUsedOffhand( weaponOwner, weapon, true, grenade )

	if ( IsValid( grenade ) )
	{
		grenade.proj.savedDir = weaponOwner.GetViewForward()
		grenade.proj.savedOrigin = grenade.GetOrigin()
	}








	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function OnWeaponActivate_GenericVFX( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )
}
void function OnWeaponDeactivate_GenericVFX( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	Assert( ownerPlayer.IsPlayer() )


		if ( !InPrediction() ) 
			return





}

void function OnProjectileCollision_weapon_GenericVFX( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{
	bool isBounceTarget = ( hitEnt.IsPlayer() || hitEnt.IsNPC() )
	entity hitEntParent = hitEnt.GetParent()
	if ( IsValid( hitEntParent ) )
		isBounceTarget = isBounceTarget || hitEntParent.IsPlayer() || hitEntParent.IsNPC()



































	projectile.SetVelocity( <0, 0, 0> )
	projectile.StopPhysics()

}




























































































































void function Spawn1pEffects( entity player )
{
	player.EndSignal( "OnDeath", "OnDestroy", "BleedOut_OnStartDying" )

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	bool spawn1pFlash = false
	bool spawn1pLoop = false
	bool spawn1pLoopElec = false
	bool spawn1pLoopSparkle = false
	bool spawn1pLoopStreaks = true

	int screenEffect

	if( spawn1pFlash )
		screenEffect = COCKPIT_GENERIC_FLASH_1P_SCREEN_FX

	if( spawn1pLoop )
		screenEffect = COCKPIT_GENERIC_LOOP_1P_SCREEN_FX

	if( spawn1pLoopElec )
		screenEffect = COCKPIT_GENERIC_LOOP_ELEC_1P_SCREEN_FX

	if( spawn1pLoopSparkle )
		screenEffect = COCKPIT_GENERIC_LOOP_SPARKLE_1P_SCREEN_FX

	if( spawn1pLoopStreaks )
		screenEffect = COCKPIT_GENERIC_LOOP_STREAKS_1P_SCREEN_FX

	int fxHandle = StartParticleEffectOnEntity( cockpit, screenEffect, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetControlPointVector( fxHandle, 3, <255, 0, 0> )
	EffectSetControlPointVector( fxHandle, 4, <100, 0, 0> )


	EffectSetIsWithCockpit( fxHandle, true )
	OnThreadEnd(
		function() : ( fxHandle )
		{
			if ( EffectDoesExist( fxHandle ) )
				EffectStop( fxHandle, false, true )
		}
	)

	wait 5.0
}

