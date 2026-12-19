global function Hopscotch_Esaw_Init


global function OnWeaponActivate_weapon_esaw_hopscotch
global function OnWeaponDeactivate_weapon_esaw_hopscotch
global function OnWeaponSustainedDischargeBegin_Hopscotch
global function Hopscotch_PlayerHasHopscotchDevotion
global function Hopscotch_PlayerHasHopscotchDevotionInInventory
global function Hopscotch_Esaw_IsEnabled





global const string HOPSCOTCH_DEVOTION_REF = "mp_weapon_esaw_hopscotch"

const asset VFX_HOPSCOTCH_EYE = $"P_HS_aura_eye"
const asset VFX_HOPSCOTCH_EYE_PATHFINDER = $"P_HS_aura_eye"
const asset VFX_HOPSCOTCH_TRAIL = $"P_HS_aura_body"

const string HOPSCOTCH_DEVOTION_SHIELD_ENTER_1P_SFX = "Hopscotch_ShieldBonus_Activate_1p"
const string HOPSCOTCH_DEVOTION_SHIELD_ENTER_3P_SFX = "Hopscotch_ShieldBonus_Activate_3p"
const string HOPSCOTCH_DEVOTION_SHIELD_EXIT_1P_SFX = "Hopscotch_ShieldBonus_Deactivate_1p"
const string HOPSCOTCH_DEVOTION_SHIELD_EXIT_3P_SFX = "Hopscotch_ShieldBonus_Deactivate_3p"

const string SIG_HOPSCOTCH_ESAW_IN_INVENTORY_START = "hopscotch_esaw_in_inventory_start"
const string SIG_HOPSCOTCH_ESAW_IN_INVENTORY_STOP = "hopscotch_esaw_in_inventory_stop"
const string SIG_HOPSCOTCH_WAIT_FOR_SHADOW_FORM_EXIT_START = "hopscotch_esaw_wait_for_shadow_form_exit_start"
const string SIG_HOPSCOTCH_WAIT_FOR_SHADOW_FORM_EXIT_STOP = "hopscotch_esaw_wait_for_shadow_form_exit_stop"

const string HOPSCOTCH_VFX_ATTACH_POINT_TRAIL = "CHESTFOCUS"

const asset HOPSCOTCH_WEAPON_BEAM_FX = $"P_HS_gameplay_beam"








struct {
	int hopscotchDevotionEnabled = eCachedBool.NOT_CACHED






} file

struct {
	bool weaponNeedsToBeActive = true

	bool grantMonsterVisionPassive = false
	bool visionPassiveTracksOnDamage = true
	float visionPassiveDuration = 5.0
	bool testCloakFix = true















} tuning

void function Hopscotch_Esaw_Init()
{
	if ( !Hopscotch_Esaw_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( HOPSCOTCH_DEVOTION_REF )
		return
	}

	RegisterTuningStruct( "tuning", "hopscotch_devotion_" )
	RegisterSignal( SIG_HOPSCOTCH_ESAW_IN_INVENTORY_START )
	RegisterSignal( SIG_HOPSCOTCH_ESAW_IN_INVENTORY_STOP )
	RegisterSignal( SIG_HOPSCOTCH_WAIT_FOR_SHADOW_FORM_EXIT_START )
	RegisterSignal( SIG_HOPSCOTCH_WAIT_FOR_SHADOW_FORM_EXIT_STOP )

	
	if ( !Endorsements_IsActive() && tuning.grantMonsterVisionPassive )
	{
		Endorsement_SpeedScan_Init()
	}























	PrecacheParticleSystem( HOPSCOTCH_WEAPON_BEAM_FX )
}

bool function Hopscotch_Esaw_IsEnabled()
{
	if ( file.hopscotchDevotionEnabled == eCachedBool.NOT_CACHED )
	{
		bool hopscotchDevotionEnabled = false
		if ( GetCurrentPlaylistVarBool( "hopscotch_devotion_enabled", false ) )
		{
			hopscotchDevotionEnabled = true
		}

		file.hopscotchDevotionEnabled = hopscotchDevotionEnabled ? eCachedBool.TRUE : eCachedBool.FALSE
	}

	return bool(file.hopscotchDevotionEnabled)
}


















































bool function Hopscotch_WeaponRefIsHopscotchDevotion( string ref )
{
	return ref == HOPSCOTCH_DEVOTION_REF
}

bool function Hopscotch_WeaponIsHopscotchDevotion( entity weapon )
{
	return IsValid( weapon ) && Hopscotch_WeaponRefIsHopscotchDevotion( weapon.GetWeaponClassName() )
}

bool function Hopscotch_PlayerHasHopscotchDevotion( entity player )
{
	if ( !IsValid( player ) )
		return false

	
	if ( tuning.weaponNeedsToBeActive )
	{
		return Hopscotch_WeaponIsHopscotchDevotion( player.GetActiveWeapon( eActiveInventorySlot.mainHand ) )
	}
	
	else 
	{
		
		return Hopscotch_PlayerHasHopscotchDevotionInInventory( player, [] )
	}

	unreachable
}

bool function Hopscotch_PlayerHasHopscotchDevotionInInventory( entity player, array<entity> weaponsToIgnore )
{
	array<entity> weapons = player.GetMainWeapons()
	foreach ( entity weaponEnt in weapons )
	{
		if ( weaponsToIgnore.contains( weaponEnt ) )
			continue

		if ( Hopscotch_WeaponIsHopscotchDevotion( weaponEnt ) )
			return true
	}

	return false
}

void function OnWeaponActivate_weapon_esaw_hopscotch( entity weapon )
{

		
		weapon.w.useRapidHitbeep = true


	Hopscotch_Esaw_GrantPassivesToWeaponOwner( weapon )
}

void function OnWeaponDeactivate_weapon_esaw_hopscotch( entity weapon )
{
	Hopscotch_Esaw_RemovePassivesFromWeaponOwner( weapon )
}

int function OnWeaponSustainedDischargeBegin_Hopscotch( entity weapon )
{
	if ( !IsValid( weapon ) )
		return 1

	return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

void function Hopscotch_Esaw_GrantPassivesToWeaponOwner( entity weapon )
{
	entity player = weapon.GetOwner()
	
	if ( !IsValid( player ) )
		return
































}

void function Hopscotch_Esaw_RemovePassivesFromWeaponOwner( entity weapon )
{
	entity player = weapon.GetOwner()
	
	if ( !IsValid( player ) )
		return





























}




































































































































































































































































































































































