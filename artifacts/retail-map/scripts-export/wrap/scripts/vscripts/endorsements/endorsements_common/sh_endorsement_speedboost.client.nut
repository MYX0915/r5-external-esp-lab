global function Endorsement_SpeedBoost_Init

struct {
	float speedBoost = 0.15
} tuning

struct {
	bool initialized = false



} file

void function Endorsement_SpeedBoost_Init()
{
	if ( file.initialized )
		return

	RegisterTuningStruct( "tuning", "endorsement_speedboost_" )





	file.initialized = true
}















