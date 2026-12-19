
global function MpAbilityBoostKitNessieSummon_Init

global function NessieSummon_GetCooldownTotal
global function NessieSummon_GetNessieSummonCount

global function NessieSummon_TryActivate


const string PVAR_NESSIE_SUMMON_COOLDOWN_SEC = "boost_kit_nessie_summon_cooldown_sec"

const string NESSIE_SUMMON_COUNT = "nessie_summon_count"
const string NESSIE_SUMMON_FOLLOW_MOVE = "nessie_summon_follow_move"
const string NESSIE_SUMMON_FOLLOW_COMBAT = "nessie_summon_follow_combat"
const string NESSIE_SUMMON_FOLLOW_GOAL = "nessie_summon_follow_goal"
const string NESSIE_SUMMON_ENEMY_DIST = "nessie_summon_enemy_dist"


global const string BOOST_KIT_NESSIE_SUMMON_NAME = BOOST_KIT_NAME + "_nessie_summon"


global const string SIG_NESSIE_SUMMON_STOP = "nessie_summon_stop"


const float NESSIE_SUMMON_COOLDOWN_SEC = 25.0

const float NESSIE_SUMMON_MAX_DIST = 75 * METERS_TO_INCHES
const float NESSIE_SUMMON_MAX_DIST_COMBAT = 200 * METERS_TO_INCHES
const float NESSIE_SUMMON_MAX_DIST_SQR = NESSIE_SUMMON_MAX_DIST * NESSIE_SUMMON_MAX_DIST
const float NESSIE_SUMMON_MAX_DIST_COMBAT_SQR = NESSIE_SUMMON_MAX_DIST_COMBAT * NESSIE_SUMMON_MAX_DIST_COMBAT

void function MpAbilityBoostKitNessieSummon_Init()
{



	AddCallback_OnPassiveChanged( ePassives.PAS_NESSIE_SUMMON, NessieSummon_OnPassiveChanged )
}

float function NessieSummon_GetCooldownTotal()
{
	return GetCurrentPlaylistVarFloat( PVAR_NESSIE_SUMMON_COOLDOWN_SEC, NESSIE_SUMMON_COOLDOWN_SEC )
}

int function NessieSummon_GetNessieSummonCount()
{
	return GetWeaponInfoFileKeyField_GlobalInt( BOOST_KIT_NESSIE_SUMMON_NAME, NESSIE_SUMMON_COUNT )
}

float function NessieSummon_GetFollowMove()
{
	return GetWeaponInfoFileKeyField_GlobalFloat( BOOST_KIT_NESSIE_SUMMON_NAME, NESSIE_SUMMON_FOLLOW_MOVE )
}

float function NessieSummon_GetFollowCombat()
{
	return GetWeaponInfoFileKeyField_GlobalFloat( BOOST_KIT_NESSIE_SUMMON_NAME, NESSIE_SUMMON_FOLLOW_COMBAT )
}

float function NessieSummon_GetFollowGoal()
{
	return GetWeaponInfoFileKeyField_GlobalFloat( BOOST_KIT_NESSIE_SUMMON_NAME, NESSIE_SUMMON_FOLLOW_GOAL )
}

float function NessieSummon_GetEnemyDist()
{
	return GetWeaponInfoFileKeyField_GlobalFloat( BOOST_KIT_NESSIE_SUMMON_NAME, NESSIE_SUMMON_ENEMY_DIST )
}























void function NessieSummon_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{






	if ( didHave )
	{
		float cooldown = NessieSummon_GetCooldownTotal()
		BoostKit_TryActivate( player, cooldown )

			
			thread PROTO_BoostKitHUD_Think( player, int(cooldown ), true )




	}

	if ( nowHas )
	{




	}
}

bool function NessieSummon_TryActivate( entity player )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_NESSIE_SUMMON ) )
		return false

	if ( !BoostKit_TryActivate( player, NessieSummon_GetCooldownTotal() ) )
		return false

	return true
}




































      