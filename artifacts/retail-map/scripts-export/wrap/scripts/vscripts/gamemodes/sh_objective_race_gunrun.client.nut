global function ObjectiveRaceGunRun_Init
global function ObjectiveRaceGunRun_IsObjectiveEnabled








const int OBJECTIVE_RACE_GUNRUN_OBJECTIVE_TYPE = eObjectiveSystem_ObjectiveType.RACE_GUNRUN


struct
{
	float timeIncomingMin = 8.0
	float timeIncomingMax = 8.0

	float objectiveDurationRound1 = 180.0
	float objectiveDurationRound2 = 180.0
	float objectiveDurationRound3 = 180.0
	float objectiveDurationRound4 = 75.0

	int gunrunGoal1 = 4
	int gunrunGoal2 = 4
	int gunrunGoal3 = 4
	int gunrunGoal4 = 1

#if DEV
		float devTimeIncoming = 5.0
		float devObjectiveDuration = 45.0
		int devScoreGoal = 3
#endif
} tuning


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INIT__________________(){}
#endif

void function ObjectiveRaceGunRun_Init()
{

		ObjectiveRaceGunRun_RegisterVariant( OBJECTIVE_RACE_GUNRUN_OBJECTIVE_TYPE, "#HALLOWEEN_S30_CHALLENGE_GUNRUN" )






	RegisterTuningStruct( "tuning", "objective_race_gunrun_" )
}


void function ObjectiveRaceGunRun_RegisterVariant( int objectiveType, string displayName )
{
	ObjectiveRace_VariantConfig config
	config.isEnabled = ObjectiveRaceGunRun_IsObjectiveEnabled
	config.getTimeIncoming = ObjectiveRaceGunRun_GetTimeIncoming
	config.getScoreGoal = ObjectiveRaceGunRun_GetCurrentRoundGoalScale
	config.getObjectiveDuration = ObjectiveRaceGunRun_GetObjectiveDuration
	config.matchModifierRef = "matchmod_combo_gunrun_sling"
	config.displayName = displayName




	ObjectiveRace_RegisterVariant( objectiveType, config )
}


bool function ObjectiveRaceGunRun_IsObjectiveEnabled()
{
	return GetCurrentPlaylistVarBool( "gamemode_objective_race_gunrun_active", false )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________GETTERS__________________(){}
#endif


int function ObjectiveRaceGunRun_GetCurrentRoundForTuning()
{
	int currentRound = SURVIVAL_GetCurrentDeathFieldStage() + 1
	return ClampInt( currentRound, 1, 4 )
}



int function ObjectiveRaceGunRun_GetCurrentRoundGoalScale()
{
	switch ( ObjectiveRaceGunRun_GetCurrentRoundForTuning() )
	{
		case 1:
			return tuning.gunrunGoal1
		case 2:
			return tuning.gunrunGoal2
		case 3:
			return tuning.gunrunGoal3
		case 4:
		default:
			return tuning.gunrunGoal4
	}

	unreachable
}



float function ObjectiveRaceGunRun_GetObjectiveDuration()
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devObjectiveDuration
	}
#endif

	switch ( ObjectiveRaceGunRun_GetCurrentRoundForTuning() )
	{
		case 1:
			return tuning.objectiveDurationRound1
		case 2:
			return tuning.objectiveDurationRound2
		case 3:
			return tuning.objectiveDurationRound3
		case 4:
		default:
			return tuning.objectiveDurationRound4
	}

	unreachable
}



float function ObjectiveRaceGunRun_GetTimeIncoming()
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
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









