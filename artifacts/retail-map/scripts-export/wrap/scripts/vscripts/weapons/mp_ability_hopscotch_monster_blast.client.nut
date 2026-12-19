
global function Ability_HopScotch_Monster_Blast_Init
global function OnWeaponActivate_ability_hopscotch_monster_blast
global function OnWeaponPrimaryAttack_ability_hopscotch_monster_blast


global const string HOPSCOTCH_MONSTER_BLAST_ABILITY_NAME = "mp_ability_hopscotch_monster_blast"


const array<vector> MONSTER_BLAST_WAVE_DIRECTIONS = [ <0,0,0>, <0,180,0>, <0,90,0>, <0,-90,0> ]


const string MONSTER_BLAST_ULTIMATE_ACTIVATION					= "Wattson_Ultimate_F"
const string HOPSCOTCH_SHOCKWAVE_EMP_BLAST_1P_SFX				= "Hopscotch_ShockWave_EMP_Blast_1p"
const string HOPSCOTCH_SHOCKWAVE_EMP_BLAST_3P_SFX				= "Hopscotch_ShockWave_EMP_Blast_3p"


const asset MONSTER_BLAST_IMPACT_FX 							= $"P_armored_leap_shockwave"
const asset WAVE_SEGMENT_FX 									= $"P_pilot_sword_slam_imp_default"
const string MONSTER_BLAST_IMPACT_FX_TABLE 						= "exp_armored_leap_WallSlam"	


const string MONSTER_BLAST_END_SIGNAL							= "monster_blast_shockwave_end_signal"

struct {



} file

struct {

    
	float shockwaveDamageCooldown 	= 1.0
	int shockwaveDamage		  		= 25
	float shockwaveDuration			= 2.2
	float shockwaveSEDuration		= 0.35
    float vertSpeedOnImpact = 600
	float horizSpeedOnImpact = 100
	float shellshockSeverity = 0.8
	float turnSlowSeverity = 0.25
	float moveSlowSeverity = 0.25
	int spreadCount = 1
    float initialRadius = 400.0
	float waveSegmentRadius = 80.0
	int waveMaxCount = 6
	float waveStepDist = 110.0
	bool launchUpAllies = true
    bool launchUpEnemies = true




} tuning

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INIT___________________________(){}
#endif

void function Ability_HopScotch_Monster_Blast_Init()
{
    if ( !Ability_HopScotch_Monster_Mode_IsEnabled() )
        return

    RegisterTuningStruct( "tuning", "hopscotch_monster_blast_" )

    
    PrecacheParticleSystem( MONSTER_BLAST_IMPACT_FX )
    PrecacheParticleSystem( WAVE_SEGMENT_FX )

    
    PrecacheImpactEffectTable( MONSTER_BLAST_IMPACT_FX_TABLE )

    PrecacheWeapon( HOPSCOTCH_MONSTER_BLAST_ABILITY_NAME )

    
    RegisterSignal( MONSTER_BLAST_END_SIGNAL )




}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________WEAPON_CALLBACKS___________________________(){}
#endif

void function OnWeaponActivate_ability_hopscotch_monster_blast( entity weapon )
{
    entity player = weapon.GetWeaponOwner()
	if ( !IsValidPlayer ( player ) )
		return

    if ( !Ability_HopScotch_Monster_Mode_IsActive( player ) )
    {
        Assert( false, "OnWeaponActivate_ability_hopscotch_monster_blast: Player is not in Monster Mode!" )
        return
    }
}

var function OnWeaponPrimaryAttack_ability_hopscotch_monster_blast( entity weapon, WeaponPrimaryAttackParams params )
{
    entity player = weapon.GetWeaponOwner()
	if ( !IsValidPlayer ( player ) )
		return 0

    if ( !Ability_HopScotch_Monster_Mode_IsActive( player ) )
    {
        Assert( false, "OnWeaponPrimaryAttack_ability_hopscotch_monster_blast: Player is not in Monster Mode!" )
        return 0
    }

    PlayerUsedOffhand( player, weapon )
    MonsterBlast_TriggerMonsterBlast( player )

    return weapon.GetAmmoPerShot()
}

void function MonsterBlast_TriggerMonsterBlast( entity player )
{












}



#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________SHOCKWAVE___________________________(){}
#endif













































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________HELPERS___________________________(){}
#endif


array<entity> function GetAllyPlayerArray( entity owner )
{
	int team = owner.GetTeam()
	int alliance

	if ( AllianceProximity_IsUsingAlliances()  )
	{
		alliance = AllianceProximity_GetAllianceFromTeam( team )
	}

	array<entity> playerArray = GetPlayerArray_Alive()
	array<entity> validAllyArray

	
	foreach ( entity player in playerArray )
	{
		if ( player == owner )
			continue

		if ( player.IsPhaseShifted() )
			continue

		if( player.Player_IsSkywardFollowing() ) 
			continue

		int playerTeam = player.GetTeam()
		if( !IsFriendlyTeam( team, playerTeam ) )
			continue

		if ( AllianceProximity_IsUsingAlliances()  )
		{
			if ( !IsTeamInAlliance( playerTeam, alliance ) )
				continue
		}

		validAllyArray.append( player )
	}

	return validAllyArray
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________DEV___________________________(){}
#endif
