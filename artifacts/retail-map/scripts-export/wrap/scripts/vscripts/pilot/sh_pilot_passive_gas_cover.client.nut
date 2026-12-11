global function Passive_GasCover_Init

const string SIG_GAS_COVER_END = "SIG_GAS_COVER_END"

struct GasCoverSettings
{
	float										smokeCoverValidTriggerTime								= 0.0
	int											activeGasCount											= 0
}

struct
{
	table<entity, GasCoverSettings>			playerToSmokeCoverSettings
} file

struct
{
	float gasCoverDurationSec = 8.0
	float gasCoverDispersalSec = 3.0
	float gasCoverRadius = 175.0
	int gasCoverMaxInstances = 4
	bool maintainWhileKnocked = true
} tuning

void function Passive_GasCover_Init()
{
	RegisterTuningStruct( "tuning", "pas_gas_cover_" )
	RegisterSignal( SIG_GAS_COVER_END )







}











































































































