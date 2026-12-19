
global function SetNPCAsset
global function CloneNPCAssets
global function GetNPCAsset


global enum eNPC
{

	PROWLER,			
	DIRE_PROWLER,		









	SPECTRE,			



	DEATH_SPECTRE,		


	SHOTGUN_SPECTRE,	
























	SPIDER_JUNGLE,		











	MARVIN,				





















































































































	_count
}

global enum eNPCRank
{
	HENCHMAN,	
	AUTO,		
	BOUNTY,		
	BOSS,		
}


global enum eNPCAsset
{
	BODY,
	BODY_PRIME,

	HATCH,
	HATCH_PRIME,

	GIB_PIECE_0,
	GIB_PIECE_1,
	GIB_PIECE_2,
	GIB_PIECE_3,
	GIB_PIECE_4,

	_model_end,

	WEAPON_0,
	WEAPON_1,

	WEAPON_GRENADE,

	WEAPON_TACTICAL,
	WEAPON_ORDNANCE,
	WEAPON_DEFENSIVE,
	WEAPON_MELEE,

	WEAPON_ULTIMATE_0,
	WEAPON_ULTIMATE_1,
	WEAPON_ULTIMATE_2,

	_weapon_end,
	_count
}

asset[eNPCAsset._count][eNPC._count] s_npcAssetMap

void function SetNPCAsset( int npcType, int npcAssetType, asset theAsset )
{
	if ( npcAssetType < eNPCAsset._model_end )
	{
		PrecacheModel( theAsset )
	}
	else if ( npcAssetType < eNPCAsset._weapon_end )
	{
		PrecacheWeapon( theAsset )
	}

	s_npcAssetMap[npcType][npcAssetType] = theAsset
}

void function CloneNPCAssets( int npcType, int sourceNpcType )
{
	for ( int i = 0; i < eNPCAsset._count; i++ )
	{
		s_npcAssetMap[ npcType ][ i ] = s_npcAssetMap[ sourceNpcType ][ i ]
	}
}

asset function GetNPCAsset( int npcType, int npcAssetType )
{
	asset result = s_npcAssetMap[npcType][npcAssetType]
	Assert( (result != $""), format( "Asset type '%s' for npc type '%s' has not been registered.", GetEnumString( "eNPCAsset", npcAssetType ), GetEnumString( "eNPC", npcType ) ) )
	return result
}







