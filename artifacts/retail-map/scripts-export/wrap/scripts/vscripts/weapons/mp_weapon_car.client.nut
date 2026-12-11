global function MpWeaponCar_Init
global function OnWeaponActivate_Car
global function OnWeaponDeactivate_Car
global function OnWeaponPrimaryAttack_weapon_Car
global function OnWeaponReadyToFire_Car
global function OnWeaponReloadFailed_Car

global const string CMDNAME_CAR_AMMO_SWAP = "ClientCallback_CarHandleAmmoSwap"
global const string CMDNAME_CAR_AMMO_SWAP_CRATE = "ClientCallback_CarHandleMagSwap_Crate"










global function Weapon_CAR_TryApplyAmmoSwap
global function Weapon_CAR_TryMagSwap_Crate


const string CAR_ALT_AMMO_MOD = "alt_ammo"
const string CAR_AMMO_SWAP_MOD_FOR_RELOAD = "ammo_type_swap"
const string CAR_AMMO_SWAP_FAIL_SFX = "weapon_car_CantSwapAmmo"
const string CAR_ALT_AMMO_CRATE_MOD = "alt_ammo_crate"

const vector CAR_AMMO_EMISSIVE_LIGHT_COLOR = <0.953125, 0.6015625, 0.2890625> 
const vector CAR_AMMO_EMISSIVE_HEAVY_COLOR = <0.41796875, 0.8046875, 0.65625> 

const vector REACTIVE_CAR_DISRUPTOR_EMISSIVE_COLOR = < 0, 0.5, 1.0 >
const vector REACTIVE_CAR_HAMMER_EMISSIVE_COLOR = < 1.0, 0.5, 0 >

const VFX_COCKPIT_HEALTH = $"VFX_NAME_"


void function MpWeaponCar_Init()
{







	Remote_RegisterServerFunction( CMDNAME_CAR_AMMO_SWAP )
	Remote_RegisterServerFunction( CMDNAME_CAR_AMMO_SWAP_CRATE )

	PrecacheParticleSystem( $"P_car_reac_spinners_small" )
	PrecacheParticleSystem( $"P_car_reac_spinners_small_2" )
	PrecacheParticleSystem( $"P_car_reac_spinners_small_3" )
	PrecacheParticleSystem( $"P_car_reac_spinners_small_4" )
	PrecacheParticleSystem( $"P_car_rt01_reac_spinners_small" )
	PrecacheParticleSystem( $"P_car_rt01_reac_spinners_small_2" )
	PrecacheParticleSystem( $"P_car_rt01_reac_spinners_small_3" )
	PrecacheParticleSystem( $"P_car_rt01_reac_spinners_small_4" )
	PrecacheParticleSystem( $"P_car_lvl2_kill_reac_spinners" )
	PrecacheParticleSystem( $"P_car_reac_spinners_kill_all_small" )
	PrecacheParticleSystem( $"P_car_rt01_reac_spinners_kill_all_small" )
	PrecacheParticleSystem( $"p_car_rear_reactor_glow" )
	PrecacheParticleSystem( $"p_car_rt01_rear_reactor_glow" )
	PrecacheParticleSystem( $"p_car_spinning_reactor_glow" )
	PrecacheParticleSystem( $"p_car_rt01_spinning_reactor_glow" )
	PrecacheParticleSystem( $"P_car_reac_spinners_lvl4" )
	PrecacheParticleSystem( $"P_car_reac_spinners_3p" )
	PrecacheParticleSystem( $"P_car_rt01_reac_spinners_lvl4" )
	PrecacheParticleSystem( $"p_car_lvl4_spinning_reactor_glow" )


		
		
		AddCallback_OnItemFlavorRegistered( eItemType.weapon_skin, void function( ItemFlavor skin ) {
			if ( MYTHIC_CAR_WEAPON_SKIN_GUIDS.contains( ItemFlavor_GetGUID( skin ) ) )
			{
				PrecacheAllParticleSystemsOfMeleeSkinVfxAliases( skin )
			}
		} )

}

void function OnWeaponActivate_Car( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return















		thread UpdatePoseParameter( weapon )



	if ( InPrediction() && weapon.IsPredicted() )

	{
		
		if ( weapon.HasMod( CAR_ALT_AMMO_MOD ) )
		{
			weapon.SetScriptVector( CAR_AMMO_EMISSIVE_LIGHT_COLOR )
		}
		else 
		{
			weapon.SetScriptVector( CAR_AMMO_EMISSIVE_HEAVY_COLOR )
		}

		if ( weapon.GetWeaponClassName() == "mp_weapon_car_crate")
		{
			if ( weapon.HasMod( CAR_ALT_AMMO_CRATE_MOD ) )
			{
				weapon.SetScriptVector( REACTIVE_CAR_HAMMER_EMISSIVE_COLOR )
			}
			else 
			{
				weapon.SetScriptVector( REACTIVE_CAR_DISRUPTOR_EMISSIVE_COLOR )
			}
		}
	}




}

void function OnWeaponDeactivate_Car( entity weapon )
{



}


void function OnWeaponReadyToFire_Car( entity weapon )
{
	if ( !IsValid( weapon ) )
		return





}

var function OnWeaponPrimaryAttack_weapon_Car( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	if ( !IsValid( weapon ) )
		return 0

	if ( !weapon.IsWeaponX() )
		return 0

	int clipCount = weapon.GetWeaponPrimaryClipCount()

	if ( clipCount > 0 )
	{
		GoldenHorsePurple_OnWeaponPrimaryAttack( weapon, attackParams )
		weapon.FireWeapon_Default( attackParams.pos, attackParams.dir, 1.0, 1.0, false )
		GoldenHorsePurple_PostFire( weapon )

		return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
	}
	else if ( clipCount <= 0 )
	{
		entity player = weapon.GetWeaponOwner()

		if ( !IsValid(player) )
			return 0




		HandleCarDryFire( player, weapon, clipCount )

		return 0
	}

}

void function OnWeaponReloadFailed_Car( entity weapon )
{








}


void function Weapon_CAR_TryApplyAmmoSwap( entity player, entity weapon )
{
	if ( !IsValid( player ) || !IsValid( weapon ) )
		return

	if ( weapon.HasMod( CAR_AMMO_SWAP_MOD_FOR_RELOAD ) || weapon.IsReloading() )
		return

	Remote_ServerCallFunction( CMDNAME_CAR_AMMO_SWAP )
}









































































































































































































































































































void function HandleCarDryFire( entity player, entity weapon, int clipCount )
{
	if ( !IsValid( player ) )
	{
		Warning( "CAR HandleCarDryFire reached with invalid player" )
		return
	}
	int currentHighcalStockPile 		= player.AmmoPool_GetCount( eAmmoPoolType.highcal )
	int currentLightStockPile   		= player.AmmoPool_GetCount( eAmmoPoolType.bullet )
	if ( clipCount <= 0 && currentHighcalStockPile <= 0 && currentLightStockPile <= 0 && player.IsInputCommandPressed(IN_ATTACK) )
	{
		weapon.DoDryfire()
	}
}



void function UpdatePoseParameter( entity weapon )
{
	AssertIsNewThread()

	if ( !IsValid( weapon ) )
		return

	weapon.EndSignal( "OnDestroy" )

	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) || !IsLocalViewPlayer( player ) )
		return

	player.EndSignal( "OnDeath" )

	bool isCrate = weapon.GetWeaponClassName() == "mp_weapon_car_crate"
	bool inLightAmmoModeLastFrame = isCrate ? weapon.HasMod( CAR_ALT_AMMO_CRATE_MOD ) : weapon.HasMod( CAR_ALT_AMMO_MOD )

	float swapAmmoTime = 0.0
	float swapAnimDuration = 0.25
	weapon.SetScriptPoseParam0( 0.0 )

	while( true )
	{
		bool inLightAmmoMode	= isCrate ? weapon.HasMod( CAR_ALT_AMMO_CRATE_MOD ) : weapon.HasMod( CAR_ALT_AMMO_MOD )
		if( inLightAmmoMode != inLightAmmoModeLastFrame )
		{
			swapAmmoTime = Time()
			inLightAmmoModeLastFrame = inLightAmmoMode
		}

		if( Time() - swapAmmoTime <= swapAnimDuration )
		{
			float swapAnimFrac = Clamp( Time() - swapAmmoTime, 0.0, swapAnimDuration ) / swapAnimDuration
			float poseParam = inLightAmmoMode ? swapAnimFrac : 1.0 - swapAnimFrac
			weapon.SetScriptPoseParam0( poseParam )
		}

		WaitFrame()
	}
}




void function Weapon_CAR_TryMagSwap_Crate( entity player, entity weapon )
{
	if ( !IsValid( player ) || !IsValid( weapon ) )
		return

	if ( weapon.HasMod( CAR_AMMO_SWAP_MOD_FOR_RELOAD ) || weapon.IsReloading() )
		return

	int activity = weapon.GetWeaponActivity()

	if ( activity == ACT_VM_RELOADEMPTY )
		return

	if ( activity == ACT_VM_RELOAD )
		return

	Weapon_CAR_FireModeMessage_Crate (player, weapon)

	Remote_ServerCallFunction( CMDNAME_CAR_AMMO_SWAP_CRATE )
}

void function Weapon_CAR_FireModeMessage_Crate ( entity player, entity weapon )
{
	if ( !IsValid( player ) || !IsValid( weapon ) )
		return

	string message = ""
	if ( weapon.HasMod( CAR_ALT_AMMO_CRATE_MOD ) )
		message = "#WPN_HOPUP_SHIELD_BREAKER"
	else
		message = "#WPN_HOPUP_UNSHIELDED_DMG"

	AnnouncementMessageRight( player, Localize( "#FIRE_MODE_COLON", Localize( message )), "", <1, 1, 1>, $"", 1.0 )

}












































































































































const array<asset> MYTHIC_CAR_FX_ASSETS_REFERENCES = [
	$"P_car_MT_core_Idle_end_fast_RT01",
	$"P_car_MT_core_idle_start_fast_rt01",
	$"P_Car_MT_mag_out_rt01",
	$"P_Car_MT_mag_suckin_rt01",
	$"P_Car_MT_Mag_crystal_rt01",
	$"P_Car_MT_Mag_crystal_empty_rt01",

	$"P_car_MT_core_Idle_end_fast_RT02",
	$"P_car_MT_core_idle_start_fast_rt02",
	$"P_Car_MT_mag_out_rt02",
	$"P_Car_MT_mag_suckin_rt02",
	$"P_Car_MT_Mag_crystal_rt02",
	$"P_Car_MT_Mag_crystal_empty_rt02",

	$"P_car_MT_core_Idle_end_fast_RT03",
	$"P_car_MT_core_idle_start_fast_rt03",
	$"P_Car_MT_mag_out_rt03",
	$"P_Car_MT_mag_suckin_rt03",
	$"P_Car_MT_Mag_crystal_rt03",
	$"P_Car_MT_Mag_crystal_empty_rt03",
]



const array<int> MYTHIC_CAR_WEAPON_SKIN_GUIDS = [
	1566591486,
	1077564046,
	606122548
]
