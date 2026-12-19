global function Passive_ExplosiveKnockback_Init







global function Passive_ExplosiveKnockback_IsUsingWeapons


global function Passive_ExplosiveKnockback_GetEPGForceSelf
global function Passive_ExplosiveKnockback_GetEPGForceOthers



const table< int, int > SOURCES_ORDNANCE = {
	[eDamageSourceId.mp_weapon_frag_grenade] = 1000,
}

const table< int, int > SOURCES_WEAPONS = {

		[eDamageSourceId.mp_weapon_bow_frag_arrow] = 500,


		

	[eDamageSourceId.mp_weapon_vinson_mythic_s26_bulletBuff] = 250,
	[eDamageSourceId.mp_weapon_vinson_mythic_s26_bombBuff] = 750,
}

const table< int, int > SOURCES_ABILITIES = {
	[eDamageSourceId.damagedef_creeping_bombardment_detcord_explosion] = 250,
	[eDamageSourceId.damagedef_defensive_bombardment] = 350,
	
	[eDamageSourceId.mp_ability_valk_cluster_missile] = 350,
	[eDamageSourceId.endorsement_knockexplode] = 600,
}

const float FORCE_WRECKING_BALL = 750.0
const float FORCE_EPG_SELF		= 1125.0
const float FORCE_EPG_OTHERS	= 200.0

struct {
	bool sourcesOrdnance = true
	bool sourcesWeapons = true
	bool sourcesAbilities = true
} tuning

struct {
	table< int, int > buffedForces

	table< int, int > originalMaxForce
} file


void function Passive_ExplosiveKnockback_Init()
{
	Passive_ExplosiveKnockback_SetupTuning()





	Passive_ExplosiveKnockback_SetupSources()
}

void function Passive_ExplosiveKnockback_SetupTuning()
{
	tuning.sourcesOrdnance		= GetCurrentPlaylistVarBool( "passive_explosive_knockback_use_ordnances", tuning.sourcesOrdnance )
	tuning.sourcesWeapons		= GetCurrentPlaylistVarBool( "passive_explosive_knockback_use_weapons", tuning.sourcesWeapons )
	tuning.sourcesAbilities		= GetCurrentPlaylistVarBool( "passive_explosive_knockback_use_abilities", tuning.sourcesAbilities )
}

void function Passive_ExplosiveKnockback_SetupSources()
{
	if ( tuning.sourcesOrdnance )
	{
		foreach ( key, value in SOURCES_ORDNANCE )
		{
			file.buffedForces[key] <- value
		}
	}
	if ( tuning.sourcesWeapons )
	{
		foreach ( key, value in SOURCES_WEAPONS )
		{
			file.buffedForces[key] <- value
		}
	}
	if ( tuning.sourcesAbilities )
	{
		foreach ( key, value in SOURCES_ABILITIES )
		{
			file.buffedForces[key] <- value
		}
	}
}















































































bool function Passive_ExplosiveKnockback_IsUsingWeapons()
{
	return tuning.sourcesWeapons
}


















float function Passive_ExplosiveKnockback_GetEPGForceSelf()
{
	return FORCE_EPG_SELF
}





float function Passive_ExplosiveKnockback_GetEPGForceOthers()
{
	return FORCE_EPG_OTHERS
}


