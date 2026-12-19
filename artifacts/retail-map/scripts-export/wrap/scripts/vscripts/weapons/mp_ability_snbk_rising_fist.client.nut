global function MpAbilityRisingFist_Init
global function OnWeaponActivate_ability_rising_fist
global function OnWeaponDeactivate_ability_rising_fist
global function OnWeaponAttemptOffhandSwitch_ability_rising_fist
global function OnWeaponChargeBegin_RisingFist
global function OnWeaponPrimaryAttack_ability_rising_fist

const string RISING_FIST_WEAPON_REF = "mp_ability_snbk_rising_fist"


const string SIG_SNBK_RISING_FIST_ATTACK_END = "RisingFistAttackEnd"
const string SIG_SNBK_RISING_FIST_EXIT_TRIGGER = "RisingFistPlayerExitTrigger"






const asset VFX_RISING_FIST_LAUNCHER_JETS = $"P_pilot_dash_launch_thruster"
const string VFX_RISING_FIST_LAUNCHER_TAKEOFF_IMPACT = "snapback_japan_ult"
const asset VFX_RISING_FIST_LAUNCH_ATK_3P = $"P_pilot_sword_swipe_launch_3P"
const asset VFX_RISING_FIST_RHAND_CHARGE_FX = $"P_SB_japan_ult_start"
const asset VFX_RISING_FIST_BODY_LAUNCH_FX = $"P_SB_japan_ult_cylinder"
const asset VFX_RISING_FIST_JET_DRIVE = $"P_pilot_dash_launch_thruster"


const string SFX_RISING_FIST_ACTIVATE_1P = "Snbk_Japan_Ult_RisingFist_Activate_1p"
const string SFX_RISING_FIST_ACTIVATE_3P = "Snbk_Japan_Ult_RisingFist_Activate_3p"
const string SFX_RISING_FIST_IMPACT_1P_VS_3P = "Snbk_Japan_Ult_RisingFist_Impact_1p_vs_3p"
const string SFX_RISING_FIST_IMPACT_3P_VS_3P = "Snbk_Japan_Ult_RisingFist_Impact_3p_vs_3p"
const string SFX_RISING_FIST_LAUNCH_1P = "Snbk_Japan_Ult_RisingFist_Launch_1p"
const string SFX_RISING_FIST_LAUNCH_3P = "Snbk_Japan_Ult_RisingFist_Launch_3p"

struct
{
	float triggerRadius = 120.0
	int risingFistDamage = 90
	float enemyStatusEffectDuration = 2.0
	float turnSlowStatusEffectSeverity = 0.5
	float chargeUpSlowStatusEffectSeverity = 0.7
	float chargeUpSlowStatusEffectDuration = 0.1
	float postLaunchHoverHoldDuration = 0.4
} tuning

struct TriggerData
{
	entity trigger
	array<entity> enemiesInTrigger
}

struct PlayerFX
{
	entity handChargeEffect = null
}

struct
{





} file

void function MpAbilityRisingFist_Init()
{
	if ( !RisingFist_IsAbilityEnabled() )
		return

	RegisterTuningStruct( "tuning", "snbk_risingfist_" )

	RegisterVariables()
}

void function RegisterVariables()
{
	
	PrecacheParticleSystem( VFX_RISING_FIST_LAUNCHER_JETS )
	PrecacheParticleSystem( VFX_RISING_FIST_LAUNCH_ATK_3P )
	PrecacheParticleSystem( VFX_RISING_FIST_RHAND_CHARGE_FX )
	PrecacheParticleSystem( VFX_RISING_FIST_BODY_LAUNCH_FX )
	PrecacheParticleSystem( VFX_RISING_FIST_JET_DRIVE )

	
	RegisterSignal( SIG_SNBK_RISING_FIST_ATTACK_END )
	RegisterSignal( SIG_SNBK_RISING_FIST_EXIT_TRIGGER )

	
	PrecacheImpactEffectTable( VFX_RISING_FIST_LAUNCHER_TAKEOFF_IMPACT )

	if ( SnapBack_DestructibleVehicle_IsEnabled() )
	{



	}

	tuning.chargeUpSlowStatusEffectDuration = GetWeaponInfoFileKeyField_GlobalFloat( RISING_FIST_WEAPON_REF, "charge_time" )
}

bool function RisingFist_IsAbilityEnabled()
{
	return GetCurrentPlaylistVarBool( "snbk_risingfist_is_enabled", false )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____WEAPON_FUNCTIONS___________________________(){}
#endif

void function OnWeaponActivate_ability_rising_fist( entity weapon )
{










}

void function OnWeaponDeactivate_ability_rising_fist( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( HasCallback_PlayerLanded( player, RisingFist_OnPlayerLanded ) )
	{
		RemoveCallback_PlayerLanded( player, RisingFist_OnPlayerLanded )
	}

	player.Signal( SIG_SNBK_RISING_FIST_ATTACK_END )








}

bool function OnWeaponAttemptOffhandSwitch_ability_rising_fist( entity weapon )
{
	if ( !FightersGear_CanPlayerPerformAbility( weapon.GetOwner(), weapon ) )
		return false

	return true
}

bool function OnWeaponChargeBegin_RisingFist( entity weapon )
{
	entity ownerPlayer = weapon.GetWeaponOwner()


	if ( !InPrediction() || !IsFirstTimePredicted() )
		return false

	if ( GetLocalViewPlayer() != ownerPlayer )
		return false



	Assert( ownerPlayer.IsPlayer() )

	if ( !FightersGear_CanPlayerPerformAbility( ownerPlayer, weapon ) )
		return false

		StatusEffect_AddTimed( ownerPlayer, eStatusEffect.move_slow, tuning.chargeUpSlowStatusEffectSeverity, tuning.chargeUpSlowStatusEffectDuration, 0.1 )

	ownerPlayer.DisableWeaponTypes( WPT_MELEE | WPT_TACTICAL )









	return true
}

var function OnWeaponPrimaryAttack_ability_rising_fist( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity ownerPlayer = weapon.GetWeaponOwner()
	if ( !IsValid( ownerPlayer ) )
		return 0

	RisingFist_Deploy( ownerPlayer, weapon )

	
	PlayerUsedOffhand( ownerPlayer, weapon )

	return weapon.GetAmmoPerShot()
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____ATTACK_START___________________________(){}
#endif

void function RisingFist_Deploy( entity player, entity weapon )
{

		if ( !InPrediction() || ( InPrediction() && IsFirstTimePredicted() ) )
		{
			EmitSoundOnEntity( player, SFX_RISING_FIST_LAUNCH_1P )
		}








	thread RisingFist_LaunchPlayer_Thread( player )
}

void function RisingFist_OnPlayerLanded( entity player )
{
	if ( !SnapBack_IsPlayerInFightersGear( player ) )
		return

	entity mainHandWpn = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( !IsValid( mainHandWpn ) )
		return

	if ( mainHandWpn.GetWeaponClassName() != RISING_FIST_WEAPON_REF )
		return

	mainHandWpn.FastHolster()	
}

void function RisingFist_LaunchPlayer_Thread( entity player )
{

	player.EndSignal( "OnDeath", "OnDestroy", "BleedOut_OnStartDying", SIG_SNBK_RISING_FIST_ATTACK_END )





	array<entity> movementEffects

	PassByReferenceBool needsControlUnfreeze









	OnThreadEnd(
		function() : ( player, movementEffects, needsControlUnfreeze )
		{
				Signal( player, SIG_FIGHTERS_GEAR_ABILITY_FINISHED )































		}
	)

	printt( "RISING FIST : SHOULD LAUNCH NOW" )


	if ( InPrediction() && IsFirstTimePredicted() )

	{
		float velZ        = GetWeaponInfoFileKeyField_GlobalFloat( RISING_FIST_WEAPON_REF, "launcher_vel_z" )

		
		player.PlayerLaunchWithHangTime( <0, 0, velZ>, false, tuning.postLaunchHoverHoldDuration )
		AddCallback_PlayerLanded( player, RisingFist_OnPlayerLanded )
	}









	WaitFrame()

	while ( player.GetVelocity().z > 0.0 )
	{
		WaitFrame()
	}














	wait tuning.postLaunchHoverHoldDuration

	player.Signal( SIG_SNBK_RISING_FIST_ATTACK_END )
}



















#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____TRIGGERS___________________________(){}
#endif




















































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____TARGET_EFFECTS___________________________(){}
#endif












#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____VFX___________________________(){}
#endif


















































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____DEV___________________________(){}
#endif
















