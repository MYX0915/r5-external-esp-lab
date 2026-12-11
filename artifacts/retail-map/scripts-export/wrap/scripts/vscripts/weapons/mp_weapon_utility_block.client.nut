
global function MpWeaponUtilityBlock_Init

global function WeaponUtilityBlock_StartBlocking
global function WeaponUtilityBlock_StopBlocking
global function WeaponUtilityBlock_IsPlayerBlocking
global function WeaponUtilityBlock_CanPlayerDeflect

global function WeaponUtilityBlock_RegisterBlockInterface
global function WeaponUtilityBlock_IsAttackBlocked

global const string WEAPON_UTILITY_BLOCK_DEFLECT_END_TIME = "weapon_utility_block_deflect_end_time"


global struct WeaponBlockInterface
{






	void functionref( entity, entity )									callback_OnBlockStart						= null
	void functionref( entity, entity )									callback_OnBlockEnd							= null

	float functionref()													GetDeflectTime								= null
}








const string WEAPON_UTILITY_BLOCK_MOD = "blocking_util"


const string SIG_WEAPON_UTILITY_BLOCK_WAKE_BLOCKING_THREAD = "WeaponUtilityBlock_WakeBlockingThread"
const string SIG_WEAPON_UTILITY_BLOCK_START_BLOCKING_THREAD = "WeaponUtilityBlock_StartBlockingThread"
const string SIG_WEAPON_UTILITY_BLOCK_END_BLOCKING_THREAD = "WeaponUtilityBlock_EndBlockingThread"
const string SIG_WEAPON_UTILITY_BLOCK_START_DEFLECT_THREAD = "WeaponUtilityBlock_StartDeflectThread"
const string SIG_WEAPON_UTILITY_BLOCK_END_DEFLECT_THREAD = "WeaponUtilityBlock_EndDeflectThread"


struct PlayerBlockData
{
	bool										isBlocking											= false
	bool										isBlockGestureOn									= false
}

struct
{
	table< entity, PlayerBlockData >			playerToBlockData
	table< string, WeaponBlockInterface >		weaponClassNameToWeaponBlockInterface
} file


void function MpWeaponUtilityBlock_Init()
{
	file.playerToBlockData.clear()
	file.weaponClassNameToWeaponBlockInterface.clear()

	
	RegisterSignal( SIG_WEAPON_UTILITY_BLOCK_WAKE_BLOCKING_THREAD )
	RegisterSignal( SIG_WEAPON_UTILITY_BLOCK_START_BLOCKING_THREAD )
	RegisterSignal( SIG_WEAPON_UTILITY_BLOCK_END_BLOCKING_THREAD )
	RegisterSignal( SIG_WEAPON_UTILITY_BLOCK_START_DEFLECT_THREAD )
	RegisterSignal( SIG_WEAPON_UTILITY_BLOCK_END_DEFLECT_THREAD )







	SetCallback_CanDeflectProjectile( WeaponUtilityBlock_CanDeflectProjectile )
	SetCallback_OnDeflectProjectile( WeaponUtilityBlock_OnDeflectProjectile )

	
	RegisterNetworkedVariable( WEAPON_UTILITY_BLOCK_DEFLECT_END_TIME, SNDC_PLAYER_EXCLUSIVE, SNVT_TIME, 0.0 )
}




void function WeaponUtilityBlock_StartBlocking( entity weapon )
{
	thread WeaponUtilityBlock_BlockingThread( weapon )
}

void function WeaponUtilityBlock_StopBlocking( entity weapon )
{
	if ( !IsValid( weapon ) || !IsValid( weapon.GetOwner() ) )
		return

	entity player = weapon.GetOwner()
	Signal( player, SIG_WEAPON_UTILITY_BLOCK_END_BLOCKING_THREAD )
}

bool function WeaponUtilityBlock_IsPlayerBlocking( entity player )
{
	if ( !IsValid( player ) )
		return false







		{
			if ( player == GetLocalViewPlayer() )
			{
				return (player in file.playerToBlockData) && file.playerToBlockData[player].isBlocking
			}
			else
			{
				if ( !player.IsPlayer() )
					return false

				entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
				return IsValid( weapon ) && weapon.HasMod( WEAPON_UTILITY_BLOCK_MOD )
			}
		}


	return false
}

bool function WeaponUtilityBlock_CanPlayerDeflect( entity player )
{
	if ( !WeaponUtilityBlock_IsPlayerBlocking( player ) )
		return false

	return player.GetPlayerNetTime( WEAPON_UTILITY_BLOCK_DEFLECT_END_TIME ) > Time()
}

void function WeaponUtilityBlock_RegisterBlockInterface( string weaponClassName, WeaponBlockInterface weaponBlockInterface )
{
	Assert( !(weaponClassName in file.weaponClassNameToWeaponBlockInterface), format( "%s - [%s] is already registered", FUNC_NAME(), weaponClassName ) )

	file.weaponClassNameToWeaponBlockInterface[weaponClassName] <- weaponBlockInterface
}




void function WeaponUtilityBlock_BlockingThread( entity weapon )
{
	AssertIsNewThread()

	if ( !IsValid( weapon.GetOwner() ) )
		return

	entity player = weapon.GetOwner()

	Signal( player, SIG_WEAPON_UTILITY_BLOCK_START_BLOCKING_THREAD )
	EndSignal( player, SIG_WEAPON_UTILITY_BLOCK_START_BLOCKING_THREAD )
	EndSignal( player, SIG_WEAPON_UTILITY_BLOCK_END_BLOCKING_THREAD )
	EndSignal( player, "OnDeath" )
	EndSignal( player, "OnDestroy" )
	EndSignal( weapon, "OnDestroy" )

	PlayerBlockData playerBlockData
	playerBlockData.isBlocking = true
	playerBlockData.isBlockGestureOn = false
	file.playerToBlockData[player] <- playerBlockData


	if ( InPrediction() && IsFirstTimePredicted() )

	{
		if ( !weapon.HasMod( WEAPON_UTILITY_BLOCK_MOD ) )
		{
			weapon.AddMod( WEAPON_UTILITY_BLOCK_MOD )
		}
	}

	string weaponClassName = weapon.GetWeaponClassName()
	WeaponBlockInterface weaponBlockInterface
	if ( weaponClassName in file.weaponClassNameToWeaponBlockInterface )
	{
		weaponBlockInterface = file.weaponClassNameToWeaponBlockInterface[weaponClassName]
	}

	if ( weaponBlockInterface.callback_OnBlockStart != null )
	{
		weaponBlockInterface.callback_OnBlockStart( player, weapon )
	}

	OnThreadEnd(
		function() : ( player, weapon, weaponBlockInterface )
		{
			if ( IsValid( player ) )
			{
				if ( player in file.playerToBlockData )
				{
					file.playerToBlockData[player].isBlocking = false
				}
			}

			if ( IsValid( weapon ) )
			{

				if ( InPrediction() && IsFirstTimePredicted )

				{
					if ( weapon.HasMod( WEAPON_UTILITY_BLOCK_MOD ) )
					{
						weapon.RemoveMod( WEAPON_UTILITY_BLOCK_MOD )
					}
				}
			}

			if ( weaponBlockInterface.callback_OnBlockEnd != null )
			{
				weaponBlockInterface.callback_OnBlockEnd( player, weapon )
			}
		}
	)






































	WaitForever()
}

bool function WeaponUtilityBlock_CanDeflectProjectile( entity collidingEntity, entity projectile, vector hitPos )
{
	if ( !IsValid( collidingEntity ) || !IsValid( projectile ) )
		return false

	entity weapon = collidingEntity.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( weapon ) || !weapon.HasMod( WEAPON_UTILITY_BLOCK_MOD ) )
		return false

	if ( !WeaponUtilityBlock_CanPlayerDeflect( collidingEntity ) )
		return false

	vector projectileDirection = Normalize( projectile.GetVelocity() )

	float dot  = collidingEntity.GetViewForward().Dot( projectileDirection )
	float validImpactDeflectionDotValue = weapon.GetWeaponSettingFloat( eWeaponVar.deflect_missile_impacts_dot )
	return dot <= validImpactDeflectionDotValue
}

void function WeaponUtilityBlock_OnDeflectProjectile( entity player, entity projectile )
{




















}



















































































































bool function WeaponUtilityBlock_IsAttackBlocked( entity player, int damageFlags, float damageAmount )
{
	return WeaponUtilityBlock_IsPlayerBlocking( player ) && IsBitFlagSet( damageFlags, DAMAGEFLAG_NOPAIN ) && damageAmount <= 0
}