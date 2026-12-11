global function Endorsement_ArcRounds_Init

struct {
	float range = 250
	float arcDamageFactor = 0.5
} tuning

const float ARC_TARGET_CACHE_MAX_LIFETIME = 15.0
struct PlayerArcTargetCacheData
{
	float time
	int arcs
	array<entity> entities
}

struct {





} file

const asset FX_ARC_BEAM = $"P_wpn_unH_painchain_beam"
const string ARCROUNDS_IMPACT_TABLE = "exp_pain_chain"

void function Endorsement_ArcRounds_Init()
{
	PrecacheParticleSystem( FX_ARC_BEAM )
	PrecacheImpactEffectTable( ARCROUNDS_IMPACT_TABLE )

	RegisterTuningStruct( "tuning", "endorsement_arcrounds_" )




}











































































































































































