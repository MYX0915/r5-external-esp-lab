global function OnWeaponActivate_ability_grapple
global function OnWeaponPrimaryAttack_ability_grapple
global function OnWeaponAttemptOffhandSwitch_ability_grapple
global function OnWeaponReadyToFire_ability_grapple
global function CodeCallback_OnGrappleActivate
global function CodeCallback_OnGrappleAttach
global function CodeCallback_OnGrappleDetach
global function CodeCallback_GrappleDetachFromNPC
global function GrappleWeaponInit










struct
{
	int grappleExplodeImpactTable
	array<void functionref( entity player, entity hitent, vector hitpos, vector hitNormal )> onGrappledCallbacks
	array<void functionref( entity player )> onGrappleDetachCallbacks
	table <entity, array<int> > playerToGrappleCooldownQueue
	table <entity, bool> playerToRunningGrappleCooldown
	int grappleDrainBaseCost = 100
	float grappleDrainMinDist = 300
	float grappleDrainMaxDist = 4500
	float grappleDrainMaxDist_Zscalar = 0.0
} file

const int GRAPPLEFLAG_CHARGED	= (1<<0)
const int CHANCE_TO_COMMENT_GRAPPLE = 33
global const string GRAPPLE_WEAPON_NAME = "mp_ability_grapple"

void function GrappleWeaponInit()
{
	file.grappleExplodeImpactTable = PrecacheImpactEffectTable( "exp_rocket_archer" )

	RegisterSignal( "Grapple_OnTouchGround" )
	RegisterSignal( "Grapple_CooldownQueue" )

	file.grappleDrainBaseCost = GetCurrentPlaylistVarInt( "pathfinder_grapple_drain_base_cost", file.grappleDrainBaseCost )
	file.grappleDrainMinDist = GetCurrentPlaylistVarFloat( "pathfinder_grapple_drain_min_dist", file.grappleDrainMinDist )
	file.grappleDrainMaxDist = GetCurrentPlaylistVarFloat( "pathfinder_grapple_drain_max_dist", file.grappleDrainMaxDist )
	file.grappleDrainMaxDist_Zscalar = GetCurrentPlaylistVarFloat( "pathfinder_grapple_drain_z_scalar", file.grappleDrainMaxDist_Zscalar )












}

void function OnWeaponActivate_ability_grapple( entity weapon )
{
	entity weaponOwner = weapon.GetWeaponOwner()
	int pmLevel = -1
	if ( (pmLevel >= 2) && IsValid( weaponOwner ) )
		weapon.SetScriptTime0( Time() )
	else
		weapon.SetScriptTime0( 0.0 )

	
	{
		int oldFlags = weapon.GetScriptFlags0()
		weapon.SetScriptFlags0( oldFlags & ~GRAPPLEFLAG_CHARGED )
	}
}

var function OnWeaponPrimaryAttack_ability_grapple( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()

	if ( owner.IsPlayer() )
	{








		int pmLevel = -1
		float scriptTime = weapon.GetScriptTime0()
		if ( (pmLevel >= 2) && (scriptTime != 0.0) )
		{
			float chargeMaxTime = weapon.GetWeaponSettingFloat( eWeaponVar.custom_float_0 )
			float chargeTime = (Time() - scriptTime)
			if ( chargeTime >= chargeMaxTime )
			{
				int oldFlags = weapon.GetScriptFlags0()
				weapon.SetScriptFlags0( oldFlags | GRAPPLEFLAG_CHARGED )
			}
		}
	}

	PlayerUsedOffhand( owner, weapon )

	vector grappleDirection = attackParams.dir
	entity grappleAutoAimTarget = null
	if ( owner.IsPlayer() )
	{
		if ( !owner.IsGrappleActive() )
		{
			entity autoAimTarget = GrappleAutoAim_FindTarget( owner )
			if ( autoAimTarget )
			{

				if ( !( Unhinged_IsModeActive() && autoAimTarget.IsPlayer() ) )

				{
					vector ownerToTarget = autoAimTarget.GetWorldSpaceCenter() - attackParams.pos
					grappleDirection = Normalize( ownerToTarget )
					grappleAutoAimTarget = autoAimTarget
				}
			}
		}
	}
	owner.Grapple( grappleDirection )

	if ( owner.IsPlayer() && owner.IsGrappleActive() && grappleAutoAimTarget )
	{
		owner.SetGrappleAutoAimTarget( grappleAutoAimTarget )
	}
	return 0
}

bool function OnWeaponAttemptOffhandSwitch_ability_grapple( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	bool allowSwitch = (ownerPlayer.GetSuitGrapplePower() >= 100.0)

	if ( !allowSwitch )
	{
		Assert( ownerPlayer == weapon.GetWeaponOwner() )
		ownerPlayer.Grapple( <0,0,1> )
	}

	return allowSwitch
}

void function OnWeaponReadyToFire_ability_grapple( entity weapon )
{



}

void function DoGrappleImpactExplosion( entity player, entity grappleWeapon, entity hitent, vector hitpos, vector hitNormal )
{

	if ( !grappleWeapon.ShouldPredictProjectiles() )
		return


	vector origin = hitpos + hitNormal * 16.0
	int damageType = (DF_RAGDOLL | DF_EXPLOSION | DF_ELECTRICAL)
	WeaponFireGrenadeParams fireGrenadeParams
	fireGrenadeParams.pos = origin
	fireGrenadeParams.vel = hitNormal
	fireGrenadeParams.angVel = <0,0,0>
	fireGrenadeParams.fuseTime = 0.01
	fireGrenadeParams.scriptTouchDamageType = damageType
	fireGrenadeParams.scriptExplosionDamageType = damageType
	fireGrenadeParams.clientPredicted = true
	fireGrenadeParams.lagCompensated = true
	fireGrenadeParams.useScriptOnDamage = true
	entity nade = grappleWeapon.FireWeaponGrenade( fireGrenadeParams )
	if ( !IsValid( nade ) || nade == null )
		return

	nade.SetImpactEffectTable( file.grappleExplodeImpactTable )
	nade.GrenadeExplode( hitNormal )
}

void function CodeCallback_OnGrappleActivate( entity player )
{
}

void function CodeCallback_OnGrappleAttach( entity player, entity hitent, vector hitpos, vector hitNormal )
{











	
	if ( IsValid( player ) && player.HasPassive( ePassives.PAS_ENDORSEMENT_PHASE_PULL ) )
	{
		MeleeGrapple_OnMeleeGrappleAttach( player, hitent, hitpos, hitNormal )
		return
	}
































	
	{
		if ( !IsValid( player ) )
			return

		entity grappleWeapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
		if ( !IsValid( grappleWeapon ) )
			return
		if ( !grappleWeapon.GetWeaponSettingBool( eWeaponVar.grapple_weapon ) )
			return

		if ( grappleWeapon.GetWeaponSettingBool( eWeaponVar.grapple_scaled_ammo_drain ) )
		{
			thread GrappleDecreaseAmmo( player, grappleWeapon )
		}
		else
		{
			int newAmmo = maxint( 0, grappleWeapon.GetWeaponPrimaryClipCount() - grappleWeapon.GetWeaponSettingInt( eWeaponVar.ammo_min_to_fire ) )
			grappleWeapon.SetWeaponPrimaryClipCount( newAmmo )
		}

		int flags = grappleWeapon.GetScriptFlags0()
		if ( !IsBitFlagSet( flags, GRAPPLEFLAG_CHARGED ) )
			return

		int expDamage = grappleWeapon.GetWeaponSettingInt( eWeaponVar.explosion_damage )
		if ( expDamage <= 0 )
			return

		DoGrappleImpactExplosion( player, grappleWeapon, hitent, hitpos, hitNormal )
	}
}

struct GrappleDistanceInfo
{
	vector startPos
	vector lastPos
	float  distanceTraveled
	float  distanceTraveled_z
}

void function GrappleDecreaseAmmo( entity player, entity grappleWeapon )
{

		if ( !InPrediction() )
			return


	player.EndSignal( "OnDeath" )
	grappleWeapon.EndSignal( "OnDestroy" )

	GrappleDistanceInfo info

	info.startPos = player.GetOrigin()
	info.lastPos = info.startPos
	info.distanceTraveled = 0.0
	info.distanceTraveled_z = 0.0

	float startTime = Time()

	int minAmmoToFire = grappleWeapon.GetWeaponSettingInt( eWeaponVar.ammo_min_to_fire )
	int startAmmo = grappleWeapon.GetWeaponPrimaryClipCount()
	int maxStockpile = grappleWeapon.GetWeaponSettingInt( eWeaponVar.ammo_stockpile_max )

	if ( grappleWeapon.HasMod( "upgrade_tac_one" ) ) 
	{
		grappleWeapon.SetWeaponPrimaryClipCount( max( startAmmo - minAmmoToFire, 0 ) )
	}
	else
	{
		grappleWeapon.SetWeaponPrimaryClipCount( 0 )
	}

	grappleWeapon.AddMod( "grapple_regen_stop" )
	grappleWeapon.RegenerateAmmoReset()

	OnThreadEnd(
		function() : ( player, info, startAmmo, minAmmoToFire, grappleWeapon )
		{
			if ( IsValid( player ) )
			{
				if ( IsValid( grappleWeapon ) )
				{

						if ( grappleWeapon.GetWeaponOwner() != player || !IsLocalViewPlayer( player ) )
							return



					info.distanceTraveled += Distance2D( info.lastPos, player.GetOrigin() )
					info.distanceTraveled_z = max( info.distanceTraveled_z, fabs( player.GetOrigin().z - info.startPos.z ) )

					float distanceTraveled = max( info.distanceTraveled, (info.distanceTraveled_z * file.grappleDrainMaxDist_Zscalar) )

					ReduceAmmoBasedOnDistance( grappleWeapon, distanceTraveled, startAmmo, minAmmoToFire )
				}
			}
		}
	)

	player.EndSignal( "JumpPad_GiveDoubleJump" )

	bool playerWasOnZipline = player.IsZiplining()
	while ( player.IsGrappleActive() || Length( player.GetVelocity() ) > 500.0 )
	{

		if ( player.IsZiplining() && !playerWasOnZipline )
			break

		if ( !player.IsZiplining() )
			playerWasOnZipline =  false

		if ((Time() - startTime) > 5)
			break


		info.distanceTraveled += Distance2D( info.lastPos, player.GetOrigin() )
		info.distanceTraveled_z = max( info.distanceTraveled_z, fabs( player.GetOrigin().z - info.startPos.z ) )

		info.lastPos = player.GetOrigin()

		
		wait 0.1
	}
}

void function ReduceAmmoBasedOnDistance( entity grappleWeapon, float distanceTraveled, int startAmmo, int ammoPerShot )
{

		if ( !InPrediction() )
			return


	if ( !IsValid( grappleWeapon.GetWeaponOwner() ) )
		return

	
	

	float XYScalar = GraphCapped( distanceTraveled, file.grappleDrainMinDist, file.grappleDrainMaxDist, 0, 1.0 )
	

	
	

	int amountToReduce = int( GraphCapped( XYScalar, 0, 1.0, 0, ammoPerShot ) ) 
	amountToReduce += file.grappleDrainBaseCost

	int newAmmo = minint( ammoPerShot, maxint( 0, startAmmo - amountToReduce ) )

	if ( grappleWeapon.HasMod( "arenas_tac_max_cooldown" ) )
	{
		if( grappleWeapon.GetWeaponPrimaryAmmoCount( AMMOSOURCE_STOCKPILE ) < grappleWeapon.GetWeaponSettingInt( eWeaponVar.ammo_min_to_fire ) )
			newAmmo = 0
	}

	
	
	

	if ( grappleWeapon.HasMod( "upgrade_tac_one" ) ) 
	{
		ApplyGrappleCooldown( grappleWeapon, ammoPerShot, amountToReduce )
	}
	else
	{
		grappleWeapon.SetWeaponPrimaryClipCount( newAmmo )
	}

	if ( grappleWeapon.HasMod( "grapple_regen_stop" ) )
		grappleWeapon.RemoveMod( "grapple_regen_stop" )

	grappleWeapon.RegenerateAmmoReset()
}

void function ApplyGrappleCooldown( entity grappleWeapon, int ammoPerShot, int ammoToReduce )
{
	if( !( grappleWeapon in file.playerToRunningGrappleCooldown ) )
	{
		file.playerToGrappleCooldownQueue[grappleWeapon] <- []
		file.playerToRunningGrappleCooldown[grappleWeapon] <- false

		thread CleanupGrappleCooldownQueue_Thread( grappleWeapon )
	}
	Assert( grappleWeapon in file.playerToGrappleCooldownQueue, "Player not in Cooldown Queue!" )

	file.playerToGrappleCooldownQueue[grappleWeapon].append( ammoToReduce )

	if( file.playerToRunningGrappleCooldown[grappleWeapon] == true )
		return

	thread RunCooldownQueue_Thread( grappleWeapon, ammoPerShot )
}

void function RunCooldownQueue_Thread( entity grappleWeapon, int ammoPerShot )
{
	if( !( grappleWeapon in file.playerToGrappleCooldownQueue ) )
		return
	if( file.playerToGrappleCooldownQueue[grappleWeapon].len() == 0 )
		return

	EndSignal( grappleWeapon, "OnDestroy", "Grapple_CooldownQueue" )

	file.playerToRunningGrappleCooldown[grappleWeapon] = true

	int cooldownToRefund = file.playerToGrappleCooldownQueue[grappleWeapon][0]
	file.playerToGrappleCooldownQueue[grappleWeapon].remove(0)

	int currentAmmo = grappleWeapon.GetWeaponPrimaryClipCount()
	int maxStockpile = grappleWeapon.GetWeaponSettingInt( eWeaponVar.ammo_stockpile_max )
	bool isChargeAvailable = currentAmmo >= ammoPerShot

	int targetAmount = isChargeAvailable ? ammoPerShot * 2 : ammoPerShot

	grappleWeapon.SetWeaponPrimaryClipCount( clamp( ammoPerShot - cooldownToRefund + currentAmmo, 0, maxStockpile ) )

	while ( currentAmmo < targetAmount )
	{
		if( isChargeAvailable )
		{
			if( currentAmmo < ( targetAmount - ammoPerShot ) )
			{
				isChargeAvailable = false
				targetAmount = ammoPerShot
			}
		}
		wait 0.1
		currentAmmo = grappleWeapon.GetWeaponPrimaryClipCount()
	}

	file.playerToRunningGrappleCooldown[grappleWeapon] = false

	if( file.playerToGrappleCooldownQueue[grappleWeapon].len() > 0 )
	{
		thread RunCooldownQueue_Thread( grappleWeapon, ammoPerShot )
	}
}

void function CleanupGrappleCooldownQueue_Thread( entity grappleWeapon )
{
	EndSignal( grappleWeapon, "OnDestroy", "Grapple_CooldownQueue" )

	OnThreadEnd(
		function() : ( grappleWeapon )
		{
			delete file.playerToGrappleCooldownQueue[grappleWeapon]
			delete file.playerToRunningGrappleCooldown[grappleWeapon]
		}
	)
	WaitForever()
}








void function CodeCallback_OnGrappleDetach( entity player )
{









}

bool function CodeCallback_GrappleDetachFromNPC( entity player, entity npc )
{
	if( IsValid( player ) && IsValid( npc ) )
	{
		if( npc.GetAIClassName() == "prowler" && Length( player.GetVelocity() ) > 400 )
		{
			return true
		}
	}

	return false
}












































































































