

global function WeaponUtilityBombTag_Init


global enum eBombDetonationStyle
{
	TIMED,
	MANUAL,

	_count,
}


global struct BombSettings
{
	void functionref( entity, BombSettings )									callback_OnBombPlanted				= null
	void functionref( entity, BombSettings )									callback_OnDestroy					= null
	void functionref( entity, BombSettings )									callback_OnDetonate					= null
	void functionref( entity, BombSettings, PassByReferenceBool )				callback_CheckPreDetonate			= null
	void functionref( entity, BombSettings )									callback_OnDefuse					= null
	void functionref( entity, BombSettings )									callback_OnDetach					= null

	asset																		model								= $"mdl/dev/empty_model.rmdl"
	int																			detonationStyle						= eBombDetonationStyle.TIMED
	float																		detonationTime						= 0.0
	entity																		bombTarget							= null
	entity																		bombOwner							= null
	int																			bombTeam							= TEAM_INVALID
}









const string SIG_BOMB_TAG_DEFUSE = "WeaponUtilityBomb_Defuse"
const string SIG_BOMB_TAG_LIFETIME_START = "WeaponUtilityBomb_Lifetime_Start"
const string SIG_BOMB_TAG_LIFETIME_STOP = "WeaponUtilityBomb_Lifetime_Stop"


struct
{
	table< entity, BombSettings >												bombToBombSettings
} file

void function WeaponUtilityBombTag_Init()
{
	
	RegisterSignal( SIG_BOMB_TAG_LIFETIME_START )
	RegisterSignal( SIG_BOMB_TAG_LIFETIME_STOP )
	RegisterSignal( SIG_BOMB_TAG_DEFUSE )
}












































































































































































      