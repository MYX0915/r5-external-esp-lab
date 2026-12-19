global function ObjectiveRaceKnocks_Init
global function ObjectiveRaceKnocks_IsObjectiveEnabled








const int OBJECTIVE_RACE_KNOCKS_OBJECTIVE_TYPE = eObjectiveSystem_ObjectiveType.RACE_KNOCKS
const int OBJECTIVE_RACE_KNOCKS_MOD_OBJECTIVE_TYPE = eObjectiveSystem_ObjectiveType.RACE_KNOCKS_MOD

const array< int > OBJECTIVE_RACE_KNOCKS_OBJECTIVE_TYPES = [
	OBJECTIVE_RACE_KNOCKS_OBJECTIVE_TYPE,
	OBJECTIVE_RACE_KNOCKS_MOD_OBJECTIVE_TYPE,
]

struct KnocksRaceVariant
{
	int eObjectiveType = OBJECTIVE_RACE_KNOCKS_OBJECTIVE_TYPE
	string displayName = "#HALLOWEEN_S30_CHALLENGE_KNOCKS"
	string matchModifierRef = ""

	bool functionref() isEnabled = null
	float functionref() getObjectiveDuration = null
	int functionref() getScoreGoal = null




	float objectiveDurationRound1 = 180.0
	float objectiveDurationRound2 = 180.0
	float objectiveDurationRound3 = 180.0
	float objectiveDurationRound4 = 75.0

	int knocksGoal1 = 4
	int knocksGoal2 = 4
	int knocksGoal3 = 4
	int knocksGoal4 = 1
}


struct
{
	float timeIncomingMin = 8.0
	float timeIncomingMax = 8.0

	
	float objectiveDurationRound1 = 181.0
	float objectiveDurationRound2 = 151.0
	float objectiveDurationRound3 = 121.0
	float objectiveDurationRound4 = 75.0

	int knocksGoal1 = 4
	int knocksGoal2 = 3
	int knocksGoal3 = 3
	int knocksGoal4 = 1

	
	float mod_objectiveDurationRound1 = 180.0
	float mod_objectiveDurationRound2 = 180.0
	float mod_objectiveDurationRound3 = 180.0
	float mod_objectiveDurationRound4 = 75.0

	int mod_knocksGoal1 = 4
	int mod_knocksGoal2 = 4
	int mod_knocksGoal3 = 4
	int mod_knocksGoal4 = 1

#if DEV
		float devTimeIncoming = 5.0
		float devObjectiveDuration = 45.0
		int devScoreGoal = 2
#endif
} tuning

struct
{
	table< int, KnocksRaceVariant> objectiveTypeToVariantData
} file


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INIT__________________(){}
#endif

void function ObjectiveRaceKnocks_Init()
{

		KnocksRaceVariant knocksRace
		knocksRace.eObjectiveType = OBJECTIVE_RACE_KNOCKS_OBJECTIVE_TYPE
		knocksRace.displayName = "#HALLOWEEN_S30_CHALLENGE_KNOCKS"
		knocksRace.matchModifierRef = ""
		knocksRace.isEnabled = ObjectiveRaceKnocks_IsObjectiveEnabled
		knocksRace.getObjectiveDuration = ObjectiveRaceKnocks_GetObjectiveDuration
		knocksRace.getScoreGoal = ObjectiveRaceKnocks_GetScoreGoal



		knocksRace.objectiveDurationRound1 = tuning.objectiveDurationRound1
		knocksRace.objectiveDurationRound2 = tuning.objectiveDurationRound2
		knocksRace.objectiveDurationRound3 = tuning.objectiveDurationRound3
		knocksRace.objectiveDurationRound4 = tuning.objectiveDurationRound4
		knocksRace.knocksGoal1 = tuning.knocksGoal1
		knocksRace.knocksGoal2 = tuning.knocksGoal2
		knocksRace.knocksGoal3 = tuning.knocksGoal3
		knocksRace.knocksGoal4 = tuning.knocksGoal4
		ObjectiveRaceKnocks_RegisterVariant( knocksRace )

		KnocksRaceVariant knocksRaceMod
		knocksRaceMod.eObjectiveType = OBJECTIVE_RACE_KNOCKS_MOD_OBJECTIVE_TYPE
		knocksRaceMod.displayName = "#HALLOWEEN_S30_CHALLENGE_KNOCKS"
		knocksRaceMod.matchModifierRef = "matchmod_combo_race_knocks"
		knocksRaceMod.isEnabled = ObjectiveRaceKnocks_IsObjectiveEnabled_Mod
		knocksRaceMod.getObjectiveDuration = ObjectiveRaceKnocks_GetObjectiveDuration_Mod
		knocksRaceMod.getScoreGoal = ObjectiveRaceKnocks_GetScoreGoal_Mod



		knocksRaceMod.objectiveDurationRound1 = tuning.mod_objectiveDurationRound1
		knocksRaceMod.objectiveDurationRound2 = tuning.mod_objectiveDurationRound2
		knocksRaceMod.objectiveDurationRound3 = tuning.mod_objectiveDurationRound3
		knocksRaceMod.objectiveDurationRound4 = tuning.mod_objectiveDurationRound4
		knocksRaceMod.knocksGoal1 = tuning.mod_knocksGoal1
		knocksRaceMod.knocksGoal2 = tuning.mod_knocksGoal2
		knocksRaceMod.knocksGoal3 = tuning.mod_knocksGoal3
		knocksRaceMod.knocksGoal4 = tuning.mod_knocksGoal4
		ObjectiveRaceKnocks_RegisterVariant( knocksRaceMod )







	RegisterTuningStruct( "tuning", "objective_race_knocks_" )
}


void function ObjectiveRaceKnocks_RegisterVariant( KnocksRaceVariant variantData )
{
	ObjectiveRace_VariantConfig config
	config.isEnabled = variantData.isEnabled
	config.getTimeIncoming = ObjectiveRaceKnocks_GetTimeIncoming
	config.getScoreGoal = variantData.getScoreGoal
	config.getObjectiveDuration = variantData.getObjectiveDuration
	config.matchModifierRef = variantData.matchModifierRef
	config.displayName = variantData.displayName




	file.objectiveTypeToVariantData[ variantData.eObjectiveType ] <- variantData
	ObjectiveRace_RegisterVariant( variantData.eObjectiveType, config )
}


bool function ObjectiveRaceKnocks_IsObjectiveEnabled()
{
	return GetCurrentPlaylistVarBool( "gamemode_objective_race_knocks_active", false )
}

bool function ObjectiveRaceKnocks_IsObjectiveEnabled_Mod()
{
	return GetCurrentPlaylistVarBool( "gamemode_objective_race_knocks_mod_active", false )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________GETTERS__________________(){}
#endif


int function ObjectiveRaceKnocks_GetCurrentRoundForTuning()
{
	int currentRound = SURVIVAL_GetCurrentDeathFieldStage() + 1
	return ClampInt( currentRound, 1, 4 )
}



int function ObjectiveRaceKnocks_GetScoreGoal()
{
	return ObjectiveRaceKnocks_GetScoreGoalForVariant( OBJECTIVE_RACE_KNOCKS_OBJECTIVE_TYPE )
}



int function ObjectiveRaceKnocks_GetScoreGoal_Mod()
{
	return ObjectiveRaceKnocks_GetScoreGoalForVariant( OBJECTIVE_RACE_KNOCKS_MOD_OBJECTIVE_TYPE )
}



int function ObjectiveRaceKnocks_GetScoreGoalForVariant( int objectiveType )
{
#if DEV
	if ( IsTestMap() )
	{
		return tuning.devScoreGoal
	}
#endif

	KnocksRaceVariant variantData = file.objectiveTypeToVariantData[ objectiveType ]
	switch ( ObjectiveRaceKnocks_GetCurrentRoundForTuning() )
	{
		case 1:
			return variantData.knocksGoal1
		case 2:
			return variantData.knocksGoal2
		case 3:
			return variantData.knocksGoal3
		case 4:
		default:
			return variantData.knocksGoal4
	}

	unreachable
}



float function ObjectiveRaceKnocks_GetObjectiveDuration()
{
	return ObjectiveRaceKnocks_GetObjectiveDurationForVariant( OBJECTIVE_RACE_KNOCKS_OBJECTIVE_TYPE )
}



float function ObjectiveRaceKnocks_GetObjectiveDuration_Mod()
{
	return ObjectiveRaceKnocks_GetObjectiveDurationForVariant( OBJECTIVE_RACE_KNOCKS_MOD_OBJECTIVE_TYPE )
}



float function ObjectiveRaceKnocks_GetObjectiveDurationForVariant( int objectiveType )
{
#if DEV
	if ( IsTestMap() )
	{
		return tuning.devObjectiveDuration
	}
#endif

	KnocksRaceVariant variantData = file.objectiveTypeToVariantData[ objectiveType ]
	switch ( ObjectiveRaceKnocks_GetCurrentRoundForTuning() )
	{
		case 1:
			return variantData.objectiveDurationRound1
		case 2:
			return variantData.objectiveDurationRound2
		case 3:
			return variantData.objectiveDurationRound3
		case 4:
		default:
			return variantData.objectiveDurationRound4
	}

	unreachable
}



float function ObjectiveRaceKnocks_GetTimeIncoming()
{
#if DEV
	if ( IsTestMap() )
	{
		return tuning.devTimeIncoming
	}
#endif

	return RandomFloatRange( tuning.timeIncomingMin, tuning.timeIncomingMax )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________OBJECTIVE_INTERFACE__________________(){}
#endif















#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________IMPLEMENTATION__________________(){}
#endif




















































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________DEV_COMMANDS__________________(){}
#endif









