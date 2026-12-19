global function Passive_ExplosiveScan_Init

const array< int > SOURCES_ORDNANCE = [
	eDamageSourceId.mp_weapon_frag_grenade,
	eDamageSourceId.mp_weapon_grenade_emp,
	eDamageSourceId.mp_weapon_arc_blast,
	eDamageSourceId.mp_weapon_thermite_grenade,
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

const float TIME_SCAN_NOTIF_DEBOUNCE = 0.1

struct {
	float duration = 2.0
	bool sourcesOrdnance = true
	bool sourcesWeapons = true
	bool sourcesAbilities = true
} tuning

struct {
	array< int > validDamageSources
	table< entity, float > lastScanTime
} file


void function Passive_ExplosiveScan_Init()
{
	Passive_ExplosiveScan_SetupTuning()





	Passive_ExplosiveScan_SetupSources()
}

void function Passive_ExplosiveScan_SetupTuning()
{
	tuning.duration				= GetCurrentPlaylistVarFloat( "passive_explosive_scan_duration", tuning.duration )
	tuning.sourcesOrdnance		= GetCurrentPlaylistVarBool( "passive_explosive_scan_use_ordnances", tuning.sourcesOrdnance )
	tuning.sourcesWeapons		= GetCurrentPlaylistVarBool( "passive_explosive_scan_use_weapons", tuning.sourcesWeapons )
	tuning.sourcesAbilities		= GetCurrentPlaylistVarBool( "passive_explosive_scan_use_abilities", tuning.sourcesAbilities )
}

void function Passive_ExplosiveScan_SetupSources()
{
	if ( tuning.sourcesOrdnance )
	{
		file.validDamageSources.extend( SOURCES_ORDNANCE )
	}
	if ( tuning.sourcesWeapons )
	{
		file.validDamageSources.extend( SOURCES_WEAPONS )
	}
	if ( tuning.sourcesAbilities )
	{
		file.validDamageSources.extend( SOURCES_ABILITIES )
	}
}


















































