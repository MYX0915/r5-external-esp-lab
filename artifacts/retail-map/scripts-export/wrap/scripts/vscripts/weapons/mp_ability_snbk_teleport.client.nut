global function MpWeaponSnbkTeleport_Init
global function SNBK_Teleport_IsEnabled
global function SNBK_Teleport_OnWeaponActivate
global function SNBK_Teleport_OnWeaponPrimaryAttack
global function OnWeaponAttemptOffhandSwitch_snbk_teleport

global const string SNBK_TELEPORT_WEAPON_NAME = "mp_ability_snbk_teleport"

const string SNBK_TELEPORT_START = "snbk_teleport_start"
const string SNBK_TELEPORT_STOP = "snbk_teleport_stop"


const asset SNBK_TELEPORT_CP1_TRAIL_FX = $"P_snapback_india_TP_trail_CP01"
const asset SNBK_TELEPORT_BODY_FX = $"P_snapback_india_TP_start"
const asset SNBK_TELEPORT_BODY_FX_END = $"P_snapback_india_TP_end"



const string SFX_SNBK_TELEPORT_ACTION_IN_1P = "Snbk_India_Tac_Teleport_Activate_Player_1p"
const string SFX_SNBK_TELEPORT_ACTION_IN_3P = "Snbk_India_Tac_Teleport_Activate_3p"
const string SFX_SNBK_TELEPORT_ACTION_OUT_1P = "Snbk_India_Tac_Teleport_Exit_Player_3p"
const string SFX_SNBK_TELEPORT_ACTION_OUT_FRIENDLY = "Snbk_India_Tac_Teleport_Exit_3p_Friendly"
const string SFX_SNBK_TELEPORT_ACTION_OUT_ENEMY = "Snbk_India_Tac_Teleport_Exit_3p_Enemy"

struct
{

	int colorCorrection

	table< entity, entity > playerTrailFX

    float teleportFxOffset = 45.0
} file

struct
{
	float teleportDistance = 10 		
	float teleportDuration = 0.0		
    float iterationStepHeight = 18.0	
    int maxStepIterations = 8

    float exitVelocityMultiplier = 0.5 

    bool applyBonusOnTeleport = true 

    
    float empStunDuration = 1.0
    float moveSlowSeverity = 0.4
    float turnSlowSeverity = 0.4
    bool empDrainMovementPassives = true 

#if DEV
    bool displayDebugDrawTraces = false
#endif
} tuning

void function MpWeaponSnbkTeleport_Init()
{
	if ( !SNBK_Teleport_IsEnabled() )
		return

	RegisterTuningStruct( "tuning", "snbk_teleport_" )

	RegisterSignal( SNBK_TELEPORT_START )
	RegisterSignal( SNBK_TELEPORT_STOP )

	PrecacheParticleSystem( SNBK_TELEPORT_CP1_TRAIL_FX )
	PrecacheParticleSystem( SNBK_TELEPORT_BODY_FX )
	PrecacheParticleSystem( SNBK_TELEPORT_BODY_FX_END )
}

bool function SNBK_Teleport_IsEnabled()
{
	return GetCurrentPlaylistVarBool( "snbk_teleport_is_enabled", false )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________WEAPON_CALLBACKS___________________________() {}
#endif

void function SNBK_Teleport_OnWeaponActivate( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	if ( !IsValid( owner ) )
		return





    PlayerUsedOffhand( owner, weapon )
}

bool function OnWeaponAttemptOffhandSwitch_snbk_teleport( entity weapon )
{
    entity owner = weapon.GetWeaponOwner()
    if ( !IsValid( owner ) )
        return false

    if ( !FightersGear_CanPlayerPerformAbility( owner, weapon ) )
        return false

    return true
}

var function SNBK_Teleport_OnWeaponPrimaryAttack( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity weaponOwner = weapon.GetWeaponOwner()
	Assert( weaponOwner.IsPlayer() )

    

    return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________TELEPORT___________________________() {}
#endif





































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________FX___________________________() {}
#endif









































