global function Endorsement_CritChance_Init





struct {
	float critEffectLength = 4.0
	float critScale = 1.0
} tuning

struct {
	table<entity, float> critChanceActive 
} file

void function Endorsement_CritChance_Init()
{
	RegisterTuningStruct( "tuning", "endorsement_critchance_" )





}
































