global function HopupUltimateAccelerator_Init






global function ServerToClient_HopupUltimateAccelerator_TacticalRuiFlash


global const string ULTIMATE_ACCELERATOR_WEAPON_MOD = "hopup_ultimate_accelerator"

global const vector ULTIMATE_ACCELERATOR_COLOR = < 255, 156, 84 > 
const string SIGNAL_TAC_FLASH = "Signal_UltimateAccelerator_TacFlash"

struct {
	table< entity, float >      playerStoredUltimatePercentage





} file

struct
{
	bool activeWeaponBulkGainEnabled	= true
	bool legendAbilitiesEnabled			= false
	bool disableAssistsInMixtape		= true
	bool shouldGiveUltOnDamage			= false
	float chargeQuick					= 22.0
	float chargeAverage					= 18.0
	float chargeLong					= 16.0
	float bulkUltGain					= 0.15
	float upgradeUltAccelBulkUltGain	= 0.5
	float evoMult						= 0.3
	float assistTime					= 3.0
} tuning

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________UtilityFunctions___________________________(){}
#endif

void function HopupUltimateAccelerator_Init()
{
	RegisterTuningStruct( "tuning", "hopup_ultimate_accelerator_" )
	AddCallback_EntitiesDidLoad( EntitiesDidLoad )










		AddCallback_OnPrimaryWeaponStatusUpdate( HopupUltimateAccelerator_OnPrimaryWeaponStatusUpdate )
		RegisterSignal( SIGNAL_TAC_FLASH )


	Remote_RegisterClientFunction( "ServerToClient_HopupUltimateAccelerator_TacticalRuiFlash" )
}

void function EntitiesDidLoad()
{

		RuiSetGameTime( GetUltimateRui(), "ultIsFlashingTime", Time() )
		RuiSetGameTime( GetTacticalRui(), "tacIsFlashingTime", Time() )

}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________HopupUltimateAccelerator___________________________(){}
#endif

bool function HopupUltimateAccelerator_PlayerCanUseAccelerator( entity player, bool skipWeaponCheck = false )
{






	if ( !IsValidPlayer( player ) )
		return false







	if( PlayerHasPassive( player, ePassives.PAS_BATTERY_POWERED ) && PlayerHasPassive( player, ePassives.PAS_PAS_UPGRADE_TWO ) )
		return true

	if ( skipWeaponCheck )
		return false

	array< entity > playerWeapons = player.GetMainWeapons()
	bool hasHopupEquipped = false
	foreach ( entity weapon in playerWeapons )
	{
		if ( tuning.activeWeaponBulkGainEnabled )
		{
			entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
			if ( weapon != activeWeapon )
				continue
		}

		array < string > currentAttachments = weapon.GetMods()
		foreach ( attachment in currentAttachments )
		{
			if ( !SURVIVAL_Loot_IsRefValid( attachment ) )
				continue

			if ( attachment == ULTIMATE_ACCELERATOR_WEAPON_MOD )
			{
				hasHopupEquipped = true
				break
			}
		}
	}

	return hasHopupEquipped
}





















































































































































































































































































void function HopupUltimateAccelerator_OnPrimaryWeaponStatusUpdate(  entity selectedWeapon, var weaponRui  )
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	bool canUseAccelerator = HopupUltimateAccelerator_PlayerCanUseAccelerator( player )
	RuiSetBool( GetUltimateRui(), "shouldUltBeVisible", canUseAccelerator )
}

void function ServerToClient_HopupUltimateAccelerator_TacticalRuiFlash()
{
	thread TacticalRuiFlash_Thread()
}

void function TacticalRuiFlash_Thread()
{
	entity localPlayer = GetLocalClientPlayer()
	if ( !IsValid( localPlayer ) )
		return

	Signal( localPlayer, SIGNAL_TAC_FLASH )
	EndSignal( localPlayer, SIGNAL_TAC_FLASH )

	RuiSetBool( GetTacticalRui(), "tacIsFlashing", true )
	float waitTime = Time() + 0.8

	OnThreadEnd(
		function() : ()
		{
			RuiSetBool( GetTacticalRui(), "tacIsFlashing", false )
		}
	)
	while ( Time() < waitTime )
	{
		WaitFrame()
	}

	RuiSetGameTime( GetTacticalRui(), "tacIsFlashingTime", Time() )
}

