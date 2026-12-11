
global function MpWeaponEpg_Init
global function OnWeaponActivate_weapon_epg
global function OnWeaponDeactivate_weapon_epg
global function OnWeaponPrimaryAttack_weapon_epg
global function OnProjectileCollision_weapon_epg
global function OnProjectileExplode_weapon_epg

global function EPG_ShouldSpawnInDeathbox


const string PVAR_EPG_SPAWN_IN_DEATHBOX = "epg_spawn_in_deathbox"
const string PVAR_EPG_LOOT_BEAM = "epg_loot_beam"
const string PVAR_EPG_PREDICT_COLLISION = "epg_predict_collision"
const string PVAR_EPG_LAUNCH_TEAMMATES = "epg_launch_teammates"


global const string EPG_WEAPON_REF = "mp_weapon_epg"

struct
{
	bool spawnInDeathbox = false
	bool spawnLootBeam = true
	bool predictCollision = true
	bool launchTeammates = false
	float knockbackRadius = 0.0
} tuning

bool function EPG_ShouldSpawnInDeathbox()
{
	return tuning.spawnInDeathbox
}

bool function EPG_HasLootBeam()
{
	return tuning.spawnLootBeam
}


void function MpWeaponEpg_Init()
{
	tuning.spawnInDeathbox = GetCurrentPlaylistVarBool( PVAR_EPG_SPAWN_IN_DEATHBOX, tuning.spawnInDeathbox )
	tuning.spawnLootBeam = GetCurrentPlaylistVarBool( PVAR_EPG_LOOT_BEAM, tuning.spawnLootBeam )
	tuning.predictCollision = GetCurrentPlaylistVarBool( PVAR_EPG_PREDICT_COLLISION, tuning.predictCollision )
	tuning.launchTeammates = GetCurrentPlaylistVarBool( PVAR_EPG_LAUNCH_TEAMMATES, tuning.launchTeammates )









}


void function OnWeaponActivate_weapon_epg( entity weapon )
{
	tuning.knockbackRadius = GetWeaponInfoFileKeyField_GlobalFloat( EPG_WEAPON_REF, "owner_launch_radius_max" )
}


void function OnWeaponDeactivate_weapon_epg( entity weapon )
{
}


var function OnWeaponPrimaryAttack_weapon_epg( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity player = weapon.GetWeaponOwner()

	bool projectilePredicted      = PROJECTILE_PREDICTED
	bool projectileLagCompensated = PROJECTILE_LAG_COMPENSATED







	entity projectile = Grenade_Launch( weapon, attackParams.pos, attackParams.dir, projectilePredicted, projectileLagCompensated, weapon.GetWeaponDamageFlags(), <0, 0, 0> )

	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function OnProjectileCollision_weapon_epg( entity projectile, vector pos, vector normal, entity hitEnt, int hitbox, bool isCritical, bool isPassthrough )
{
	projectile.GrenadeExplode( normal )

	if ( tuning.predictCollision )
	{
		EPG_LaunchFromAttack( projectile )
	}
}

void function OnProjectileExplode_weapon_epg( entity projectile )
{
	
	

	if ( !tuning.predictCollision )
	{
		EPG_LaunchFromAttack( projectile )
	}
}

void function EPG_LaunchFromAttack( entity projectile )
{
	vector origin   = projectile.GetOrigin()
	entity attacker = projectile.GetOwner()

	if ( PlayerHasPassive( attacker, ePassives.PAS_EXPLOSIVE_KNOCKBACK ) && Passive_ExplosiveKnockback_IsUsingWeapons() )
	{
		array< entity > players = GetEntitiesFromArrayNearPos( GetPlayerArray_Alive(), origin, tuning.knockbackRadius )
		foreach ( entity player in players )
		{
			if ( !IsValid( player ) )
				continue

			EPG_Launch( projectile, player )
		}
	}
	else
	{
		if ( EPG_IsAttackInRange( attacker, origin ) )
		{
			EPG_Launch( projectile, attacker )
		}
	}
}

bool function EPG_IsAttackInRange( entity player, vector origin )
{
	if ( !IsValid( player ) )
		return false

	float distanceSqr = DistanceSqr( origin, player.GetOrigin() )

	float radiusMaxSqr = tuning.knockbackRadius * tuning.knockbackRadius

	return ( distanceSqr <= radiusMaxSqr )
}

void function EPG_Launch( entity projectile, entity player )
{

		if ( !InPrediction() )
			return


	if ( !IsValid( player ) )
		return

	if ( !player.IsPlayer() )
		return

	entity owner = projectile.GetOwner()
	if ( !tuning.launchTeammates && ( player != owner && player.GetTeam() == owner.GetTeam() ) )
		return

	float radiusMin = GetWeaponInfoFileKeyField_GlobalFloat( EPG_WEAPON_REF, "owner_launch_radius_min" )
	float radiusMax = GetWeaponInfoFileKeyField_GlobalFloat( EPG_WEAPON_REF, "owner_launch_radius_max" )
	float radiusMinSqr = radiusMin * radiusMin
	float radiusMaxSqr = radiusMax * radiusMax
	float forceMin = GetWeaponInfoFileKeyField_GlobalFloat( EPG_WEAPON_REF, "owner_launch_force_min" )
	float forceMax = GetWeaponInfoFileKeyField_GlobalFloat( EPG_WEAPON_REF, "owner_launch_force_max" )
	if ( PlayerHasPassive( player, ePassives.PAS_EXPLOSIVE_KNOCKBACK ) && Passive_ExplosiveKnockback_IsUsingWeapons() )
	 {
		 if ( player == owner )
		 {
			 forceMax = Passive_ExplosiveKnockback_GetEPGForceSelf()
		 }
		 else
		 {
			 forceMax = Passive_ExplosiveKnockback_GetEPGForceOthers()
		 }
	 }

	vector origin = projectile.GetOrigin()
	float distanceSqr = DistanceSqr( origin, player.GetOrigin() )
	float impulseForce = GraphCapped( distanceSqr, radiusMinSqr, radiusMaxSqr, forceMax, forceMin )
	vector impulse     = impulseForce * Normalize( player.GetOrigin() - origin )

#if DEV
		float distance = sqrt( distanceSqr )
		printt( "EPG LAUNCH: " + distance + " :: " + impulse + " :: " + impulseForce )
#endif

	impulse += player.GetVelocity()
	player.PlayerLaunch( impulse, false )
}












































      