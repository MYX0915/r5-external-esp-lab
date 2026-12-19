
global function ShPassiveAugmentCombatAwareness_Init

const string ENDORSEMENT_SFX_1P = "Unhinged_Wildcard_CombatAwareness_Pulse_1p"
const string ENDORSEMENT_SFX_3P = "Unhinged_Wildcard_CombatAwareness_Pulse_3p"

struct
{
	int mapHackPingCount = 3
	float mapHackPingDelay = 4.0
	float mapHackPingDistance = 8000.0
	float mapHackPingDuration = 10.0

	bool showEnemyHighlight = false
	float enemyHighlightDuration = 3.0

	float assistTimeGap = MAX_ASSIST_TIME_GAP
} tuning

struct
{
	bool initialized = false
} file

void function ShPassiveAugmentCombatAwareness_Init()
{
	RegisterTuningStruct( "tuning", "augment_combat_awareness_" )

	if ( file.initialized )
		return






	file.initialized = true
}

































































































































      