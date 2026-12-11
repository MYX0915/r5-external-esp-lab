global function Endorsement_Vampirism_Init

struct {
	float healFactor = 0.5
	float healEffectsDebounceTime = 0.5
} tuning

struct {



} file

const asset FX_HEAL_HEALED_3P = $"P_heal_3p_loop"
const asset FX_HEAL_HEALED_FP = $"P_heal_loop_screen"
const string HEAL_START_FP = "Unhinged_Wildcard_Healing_Start_1p"
const string HEAL_START_3P = "CampFire_Healing_Start_3P"
const float HEALING_VFX_DURATION = 0.25

void function Endorsement_Vampirism_Init()
{
	RegisterTuningStruct( "tuning", "endorsement_vampirism_" )

	PrecacheParticleSystem( FX_HEAL_HEALED_FP )
	PrecacheParticleSystem( FX_HEAL_HEALED_3P )






}


































