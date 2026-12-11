





global function Endorsement_SelfDestruct_Init












global function Endorsement_SelfDestruct_OnKnocked






const string SELF_DESTRUCT_IMPACT_FX_TABLE = "exp_zerosacrifice"

const float RADIUS_EXPLOSION_THREAT_OFFSET = 50.0
const vector POS_EXPLOSION_THREAT_OFFSET = <0, 0, 30>

const string SIGNAL_SELF_DESTRUCT_CANCELLED = "self_destruct_cancelled"


const asset VFX_SELF_DESTRUCTL_RANGE_RADIUS_REMINDER = $"P_ar_edge_ring_mid"


global const string SELF_DESTRUCT_FINAL_WARNING_1P = "Unhinged_Wildcard_ZeroSacrifice_FinalWarning_1p"
const string SELF_DESTRUCT_FINAL_WARNING_3P = "Unhinged_Wildcard_ZeroSacrifice_FinalWarning_3p"
const string SELF_DESTRUCT_WARNING_1P = "Unhinged_Wildcard_ZeroSacrifice_WarningBeep_1p"
const string SELF_DESTRUCT_WARNING_3P = "Unhinged_Wildcard_ZeroSacrifice_WarningBeep_3p"
const string SELF_DESTRUCT_WARNING_3P_ENEMY = "Unhinged_Wildcard_ZeroSacrifice_WarningBeep_3p_Enemy"

const array<int> IGNORE_DAMAGE_TYPES = [
	eDamageSourceId.damagedef_suicide,
	eDamageSourceId.damagedef_crush,
	eDamageSourceId.fall,
	eDamageSourceId.outOfBounds
]


struct
{
	float holdTime 					= 1.5
	bool requireNoTeammatesOnDeath 	= false
	bool interruptableWithFinisher 	= false
	float explosionRadiusMin		= 275.0
	float explosionRadiusMax		= 300.0
	float explosionDamage			= 100.0
	float explosionForce			= 1000.0
} tuning

struct
{
	bool initialized = false
} file

void function Endorsement_SelfDestruct_Init()
{
	if ( file.initialized )
		return

	RegisterTuningStruct( "tuning", "endorsement_selfdestruct_" )












		Remote_RegisterClientFunction( "Endorsement_SelfDestruct_OnKnocked", "entity" )


	PrecacheImpactEffectTable( SELF_DESTRUCT_IMPACT_FX_TABLE )
	PrecacheParticleSystem( VFX_SELF_DESTRUCTL_RANGE_RADIUS_REMINDER )

	file.initialized = true
}
































































































































































































































































































































void function Begin_Detonation_Sequence_Thread( entity player )
{
	
}



void function Endorsement_SelfDestruct_OnKnocked( entity player )
{
	
}































