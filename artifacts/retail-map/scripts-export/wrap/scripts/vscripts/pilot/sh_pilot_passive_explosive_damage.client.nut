global function Passive_ExplosiveDamage_Init

global function Passive_ExplosiveDamage_GetValidDamageSources

const array< int > SOURCES_ORDNANCE = [
	eDamageSourceId.mp_weapon_frag_grenade,
	eDamageSourceId.mp_weapon_grenade_emp,
	eDamageSourceId.mp_weapon_arc_blast,
	eDamageSourceId.mp_weapon_thermite_grenade,

	eDamageSourceId.mp_weapon_grenade_rev_shell,




]

const array< int > SOURCES_WEAPONS = [
	eDamageSourceId.mp_weapon_bow_frag_arrow,

	eDamageSourceId.mp_weapon_epg,


	eDamageSourceId.mp_weapon_vinson_mythic_s26_bulletBuff,
	eDamageSourceId.mp_weapon_vinson_mythic_s26_bombBuff,

]

const array< int > SOURCES_ABILITIES = [
	eDamageSourceId.damagedef_bangalore_smoke_explosion,
	eDamageSourceId.damagedef_creeping_bombardment_detcord_explosion,
	eDamageSourceId.damagedef_defensive_bombardment,
	eDamageSourceId.mp_weapon_cluster_bomb_launcher,
	eDamageSourceId.damagedef_wrecking_ball,
	eDamageSourceId.mp_ability_crypto_drone_emp,
	eDamageSourceId.mp_ability_valk_cluster_missile,
	eDamageSourceId.endorsement_knockexplode,
]

struct
{
	float damageMultiplier = 1.0
	array< int > invalidDamageSources
} tuning

struct
{
	array< int > validDamageSources
} file


void function Passive_ExplosiveDamage_Init()
{
	Passive_ExplosiveDamage_SetupTuning()








	Passive_ExplosiveDamage_SetupSources()
}

void function Passive_ExplosiveDamage_SetupTuning()
{
	RegisterTuningStruct( "tuning", "passive_explosive_damage_" )

	tuning.invalidDamageSources.clear()
	string invalidSourcesStr = GetCurrentPlaylistVarString( "passive_explosive_damage_invalid_sources", "" )
	if ( invalidSourcesStr == "" )
		return

	foreach ( string token in GetTrimmedSplitString( invalidSourcesStr, " " ) )
	{
		if ( token == "" )
			continue

		int tokenEnum = eDamageSourceId.invalid
		if ( token.isnumeric() )
		{
			tokenEnum = token.tointeger()
		}
		else if ( token in eDamageSourceId )
		{
			tokenEnum = eDamageSourceId[token]
		}

		if ( tokenEnum > eDamageSourceId.invalid && tokenEnum < eDamageSourceId._count )
		{
			tuning.invalidDamageSources.append( tokenEnum )
		}
		else
		{
			Warning( "Passive_ExplosiveDamage_SetupTuning: invalid damage source '%s' in playlist var 'passive_explosive_damage_invalid_sources'\n", token )
		}
	}
}

void function Passive_ExplosiveDamage_SetupSources()
{
	file.validDamageSources.clear()
	file.validDamageSources.extend( SOURCES_ORDNANCE )
	file.validDamageSources.extend( SOURCES_WEAPONS )
	file.validDamageSources.extend( SOURCES_ABILITIES )

	foreach ( int invalidSource in tuning.invalidDamageSources )
	{
		file.validDamageSources.removebyvalue( invalidSource )
	}
}

array< int > function Passive_ExplosiveDamage_GetValidDamageSources()
{
	return file.validDamageSources
}





















