global function MpWeaponMortarFireball_Init
global function MortarFireball_IsEnabled
global function OnProjectileCollision_weapon_mortar_fireball
global function OnWeaponActivate_ability_mortar_fireball
global function OnWeaponDeactivate_ability_mortar_fireball
global function OnWeaponPrimaryAttack_ability_mortar_fireball
global function OnWeaponAttemptOffhandSwitch_ability_mortar_fireball
global function OnWeaponReadyToFire_ability_mortar_fireball


global function OnCreateClientPreviewFX_ability_mortar_fireball
global function OnUpdateClientPreviewFX_ability_mortar_fireball
global function OnDestroyClientPreviewFX_ability_mortar_fireball



const asset INFERNO_LAUNCHER_IMPACT_FX = $"P_snapback_india_ult_impact"
const string INFERNO_INITIAL_IMPACT_TABLE = "snapback_japan_ult"


const string INFERNO_BOMB_FLIGHT_SOUND = "Snbk_India_Ult_Fireball_Projectile_Trail_3p"
const string INFERNO_CHARGEUP_1P_SOUND = "Snbk_India_Ult_Fireball_ChargeUp_1p"
const string INFERNO_CHARGEUP_3P_SOUND = "Snbk_India_Ult_Fireball_ChargeUp_3p"
const string INFERNO_FIRE_1P_SOUND = "Snbk_India_Ult_Fireball_Launch_1p"
const string INFERNO_FIRE_3P_SOUND = "Snbk_India_Ult_Fireball_Launch_3p"
const string INFERNO_ACTIVATE_1P_SOUND = "Snbk_India_Ult_Fireball_Activate_1p"
const string INFERNO_ACTIVATE_3P_SOUND = "Snbk_India_Ult_Fireball_Activate_3p"
const string INFERNO_DEACTIVATE_1P_SOUND = "Snbk_India_Ult_Fireball_Deactivate_1p"
const string INFERNO_DEACTIVATE_3P_SOUND = "Snbk_India_Ult_Fireball_Deactivate_3p"
const string INFERNO_EXPLOSION_SFX = "Snbk_India_Ult_Fireball_Explosion_3p"
const string INFERNO_MOVEMENT_SFX = "Snbk_India_Ult_Fireball_Projectile_Trail_3p"
const string INFERNO_RADIAL_SFX = "Snbk_India_Ult_Fireball_Flame_LP_3p"



const asset FX_FIREBALL_PREVIEW_RADIAL_INNER = $"P_snapback_india_ult_prefire_ar_inner"
const asset FX_FIREBALL_PREVIEW_RADIAL_OUTER = $"P_snapback_india_ult_prefire_ar_outer"
const asset FX_FIREBALL_RADIAL = $"P_snapback_india_ult_aoe"
const asset FX_FIREBALL_PRE_HANDS = $"P_snapback_india_ult_prefire_hand"
const asset FX_FIREBALL_PRE_MUZZLE = $"P_snapback_india_prefire_proj" 
const asset FX_FIREBALL_MUZZLE = $"P_snapback_india_ult_fire"
const asset MORTAR_FIREBALL_PREFIRE	= $"P_snapback_india_ult_prefire"
const asset MORTAR_FIREBALL_PROJECTILE	= $"P_snapback_india_ult_proj"
const string FX_GROUND_JETWASH	= "pilot_emote_thruster_wash"



global const string SIG_MORTAR_FIREBALL_END_PREFIRE_FX = "MortarFireballEndPrefireFx"
const string SIG_MORTAR_FIREBALL_DEACTIVATE = "MortarFireballDeactivate"
const string SIG_MORTAR_FIREBALL_END = "MortarFireballEnd"

struct
{
	
	float damageRadius = 300.0
	int   explosionDamage = 70
	float knockbackZVelocity = 200.0
	float knockbackMagnitude = 300.0
	bool explosionDestroysStructures = true

	
	float preburnWarningTime = 0.5
	float tickInterval = 0.7
	float firepreburnDuration = 0.5
	float burnDuration = 8.0
	float burnTime = 2.8
	int   burnDamage = 25
	int   burnStackMax = 4

	
	float radialAoeDuration = 10.0
	float radialDamageRadius = 100.0
	float radialDamage = 10.0

	float plantDotCheck = DOT_45DEGREE

	bool drawDebug = false
} tuning

struct
{
	table< entity, array<entity> > jetDriveFx

	int impactPreviewFX = -1
	int impactPreviewFX_inner = -1

	bool hasFiredWeapon = false

	float weaponActivationTime = 0.0

} file

void function MpWeaponMortarFireball_Init()
{
	if ( !MortarFireball_IsEnabled() )
		return

	RegisterTuningStruct( "tuning", "snapback_mortarfireball_" )
	RegisterVariables()

	if ( SnapBack_DestructibleVehicle_IsEnabled() )
	{



	}
}

bool function MortarFireball_IsEnabled()
{
	return GetCurrentPlaylistVarBool( "snbk_mortarfireball_is_enabled", false )
}

void function RegisterVariables()
{
	PrecacheParticleSystem( INFERNO_LAUNCHER_IMPACT_FX )
	PrecacheParticleSystem( MORTAR_FIREBALL_PREFIRE )
	PrecacheParticleSystem( MORTAR_FIREBALL_PROJECTILE )
	PrecacheParticleSystem( FX_FIREBALL_PREVIEW_RADIAL_INNER )
	PrecacheParticleSystem( FX_FIREBALL_PREVIEW_RADIAL_OUTER )
	PrecacheParticleSystem( FX_FIREBALL_RADIAL )
	PrecacheParticleSystem( FX_FIREBALL_PRE_HANDS )
	PrecacheParticleSystem( FX_FIREBALL_PRE_MUZZLE )
	PrecacheParticleSystem( FX_FIREBALL_MUZZLE )

	RegisterSignal( SIG_MORTAR_FIREBALL_DEACTIVATE )
	RegisterSignal( SIG_MORTAR_FIREBALL_END_PREFIRE_FX )

	PrecacheImpactEffectTable( FX_GROUND_JETWASH )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____WEAPON_FUNCTIONS___________________________(){}
#endif

void function OnWeaponActivate_ability_mortar_fireball(entity weapon)
{
	entity owner = weapon.GetWeaponOwner()
	Assert( owner.IsPlayer() )














		if ( owner != GetLocalViewPlayer() )
			return

		file.weaponActivationTime = Time()

		EmitSoundOnEntity( owner, INFERNO_ACTIVATE_1P_SOUND )

}

void function OnWeaponDeactivate_ability_mortar_fireball(entity weapon)
{
	entity owner = weapon.GetWeaponOwner()
	Assert( owner.IsPlayer() )












		if ( owner != GetLocalViewPlayer() )
			return

		
		EmitSoundOnEntity(owner, INFERNO_DEACTIVATE_1P_SOUND)



	owner.Signal( SIG_MORTAR_FIREBALL_DEACTIVATE )
}

bool function OnWeaponAttemptOffhandSwitch_ability_mortar_fireball( entity weapon )
{
	if ( !FightersGear_CanPlayerPerformAbility( weapon.GetWeaponOwner(), weapon ) )
        return false

	return true
}

void function OnWeaponReadyToFire_ability_mortar_fireball( entity weapon )
{
}

var function OnWeaponPrimaryAttack_ability_mortar_fireball( entity weapon, WeaponPrimaryAttackParams attackParams )
{

	file.hasFiredWeapon = true


	entity owner = weapon.GetWeaponOwner()

	if ( !IsValid( owner ) )
		return


		owner.Signal( SIG_MORTAR_FIREBALL_DEACTIVATE )


	PlayerUsedOffhand( owner, weapon )
	thread MortarFireball_PrimaryAttack_Thread( owner, weapon, attackParams )

	return weapon.GetAmmoPerShot()
}

var function MortarFireball_PrimaryAttack_Thread( entity owner, entity weapon, WeaponPrimaryAttackParams attackParams )
{













		EmitSoundOnEntity( weapon.GetWeaponOwner(), INFERNO_CHARGEUP_1P_SOUND )





















	LaunchBomb( owner, weapon )


























	wait 0.5
}

void function TravelingSoundLoop_Thread(entity nade)
{
	while ( IsValid( nade ) )
	{
		EmitSoundOnEntity( nade, INFERNO_MOVEMENT_SFX )
		wait 2
	}
}

void function LaunchBomb(entity player, entity weapon)
{
	if ( !IsValid( weapon ) )
		return


	if ( !weapon.ShouldPredictProjectiles() )
		return









		EmitSoundOnEntity( player, INFERNO_FIRE_1P_SOUND )

}

void function OnProjectileCollision_weapon_mortar_fireball( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical, bool isPassthrough )
{
	if ( !IsValid( hitEnt ) )
		return

	entity projectileOwner = projectile.GetOwner()

	if ( IsValid( projectileOwner ) && hitEnt == projectileOwner )
		return

	if ( hitEnt.IsPlayer() && IsFriendlyTeam( hitEnt.GetTeam(), projectile.GetTeam() ) )
		return

	if ( hitEnt.IsPlayerVehicle() && IsFriendlyTeam( hitEnt.GetTeam(), projectile.GetTeam() ) )
		return

	vector normalPos = pos + normal * 10.0 








}


vector function MortarFireball_GetPredictedImpactPos( entity owner, entity weapon )
{
	if ( !IsValid( owner ) || !IsValid( weapon ) )
		return <0, 0, 0>

	vector indicatorImpactPos = weapon.GetMostRecentGrenadeImpactPos()
	if ( LengthSqr( indicatorImpactPos ) > 1.0 )
		return indicatorImpactPos

	float launchSpeed = weapon.GetWeaponSettingFloat( eWeaponVar.projectile_launch_speed )
	float pitchOffset = weapon.GetWeaponSettingFloat( eWeaponVar.projectile_launch_pitch_offset )
	float gravityScale = weapon.GetWeaponSettingFloat( eWeaponVar.projectile_gravity_scale )

	if ( launchSpeed <= 0.0 )
	{
		return owner.GetCrosshairTraceEndPos()
	}

	if ( gravityScale <= 0.0 )
	{
		gravityScale = 1.0
	}

	vector launchAngles = VectorToAngles( weapon.GetAttackDirection() )
	launchAngles.x -= pitchOffset

	vector position = weapon.GetAttackPosition()
	vector velocity = AnglesToForward( launchAngles ) * launchSpeed
	float gravity = GetConVarFloat( "sv_gravity" ) * gravityScale
	float stepTime = 0.05
	float maxSimTime = 3.0

	for ( float elapsed = 0.0; elapsed < maxSimTime; elapsed += stepTime )
	{
		vector nextPos = position + ( velocity * stepTime )
		TraceResults trace = TraceLine( position, nextPos, [ owner ], TRACE_MASK_SOLID, TRACE_COLLISION_GROUP_NONE )
		if ( trace.fraction < 1.0 )
		{
			return trace.endPos
		}

		velocity.z -= gravity * stepTime
		position = nextPos
	}

	return owner.GetCrosshairTraceEndPos()
}

void function OnCreateClientPreviewFX_ability_mortar_fireball( entity weapon, entity player )
{
	file.hasFiredWeapon = false
}

void function OnUpdateClientPreviewFX_ability_mortar_fireball( entity weapon, entity player )
{
	
	if ( Time() < (file.weaponActivationTime + 0.7 ))
		return

	if ( file.hasFiredWeapon )
		return

	vector dropPosition = MortarFireball_GetPredictedImpactPos( player, weapon )

	if ( file.impactPreviewFX == -1 )
	{
		file.impactPreviewFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( FX_FIREBALL_PREVIEW_RADIAL_OUTER ), dropPosition, <0,0,0> )
		EffectSetControlPointVector( file.impactPreviewFX, 3, < tuning.damageRadius,0,0> )
	}

	if ( file.impactPreviewFX_inner == -1 )
	{
		file.impactPreviewFX_inner = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( FX_FIREBALL_PREVIEW_RADIAL_INNER ), dropPosition, <0,0,0> )
		EffectSetControlPointVector( file.impactPreviewFX_inner, 3, < tuning.radialDamageRadius,0,0> )
	}

	EffectSetControlPointVector( file.impactPreviewFX, 0, dropPosition )
	EffectSetControlPointVector( file.impactPreviewFX_inner, 0, dropPosition )
}

void function OnDestroyClientPreviewFX_ability_mortar_fireball( entity weapon, entity player )
{
	if ( file.impactPreviewFX != -1 )
	{
		EffectStop( file.impactPreviewFX,  !file.hasFiredWeapon, file.hasFiredWeapon )
	}
	if ( file.impactPreviewFX_inner != -1 )
	{
		EffectStop( file.impactPreviewFX_inner, !file.hasFiredWeapon, file.hasFiredWeapon )
	}

	file.impactPreviewFX = -1
	file.impactPreviewFX_inner = -1
	
	file.hasFiredWeapon = true
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____FIREBALL____________________________(){}
#endif





































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____VFX_SERVER___________________________(){}
#endif




































































