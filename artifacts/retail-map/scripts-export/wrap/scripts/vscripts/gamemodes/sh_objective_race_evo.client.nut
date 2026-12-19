global function ObjectiveRaceEVO_Init
global function ObjectiveRaceEVO_IsObjectiveEnabled








const int OBJECTIVE_RACE_EVO_OBJECTIVE_TYPE = eObjectiveSystem_ObjectiveType.RACE_EVO


struct
{
	float timeIncomingMin = 8.0
	float timeIncomingMax = 8.0

	float objectiveDurationRound1 = 180.0
	float objectiveDurationRound2 = 180.0
	float objectiveDurationRound3 = 180.0
	float objectiveDurationRound4 = 75.0

	float goalIsMultipleOf = 50.0

	float evoPerPlayerPerMin1 = 83.33
	float evoPerPlayerPerMin2 = 83.33
	float evoPerPlayerPerMin3 = 83.33
	float evoPerPlayerPerMin4 = 10.0

#if DEV
		float devTimeIncoming = 5.0
		float devObjectiveDuration = 45.0
		int devScoreGoal = 150
#endif
} tuning


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INIT__________________(){}
#endif

void function ObjectiveRaceEVO_Init()
{

		ObjectiveRaceEVO_RegisterVariant( OBJECTIVE_RACE_EVO_OBJECTIVE_TYPE, "#HALLOWEEN_S30_CHALLENGE_EVO" )






	RegisterTuningStruct( "tuning", "objective_race_evo_" )
}


void function ObjectiveRaceEVO_RegisterVariant( int objectiveType, string displayName )
{
	ObjectiveRace_VariantConfig config
	config.isEnabled = ObjectiveRaceEVO_IsObjectiveEnabled
	config.getTimeIncoming = ObjectiveRaceEVO_GetTimeIncoming
	config.getScoreGoal = ObjectiveRaceEVO_GetScoreGoal
	config.getObjectiveDuration = ObjectiveRaceEVO_GetObjectiveDuration
	config.displayName = displayName




	ObjectiveRace_RegisterVariant( objectiveType, config )
}


bool function ObjectiveRaceEVO_IsObjectiveEnabled()
{
	return GetCurrentPlaylistVarBool( "gamemode_objective_race_evo_active", false )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________GETTERS__________________(){}
#endif


int function ObjectiveRaceEVO_GetCurrentRoundForTuning()
{
	int currentRound = SURVIVAL_GetCurrentDeathFieldStage() + 1
	return ClampInt( currentRound, 1, 4 )
}



float function ObjectiveRaceEVO_GetCurrentRoundGoalScale()
{
	switch ( ObjectiveRaceEVO_GetCurrentRoundForTuning() )
	{
		case 1:
			return tuning.evoPerPlayerPerMin1
		case 2:
			return tuning.evoPerPlayerPerMin2
		case 3:
			return tuning.evoPerPlayerPerMin3
		case 4:
		default:
			return tuning.evoPerPlayerPerMin4
	}

	unreachable
}



float function ObjectiveRaceEVO_GetObjectiveDuration()
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devObjectiveDuration
	}
#endif

	switch ( ObjectiveRaceEVO_GetCurrentRoundForTuning() )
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



float function ObjectiveRaceEVO_GetTimeIncoming()
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devTimeIncoming
	}
#endif

	return RandomFloatRange( tuning.timeIncomingMin, tuning.timeIncomingMax )
}



int function ObjectiveRaceEVO_GetScoreGoal()
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devScoreGoal
	}
#endif

	int evoPerPlayer = int( ObjectiveRaceEVO_GetCurrentRoundGoalScale() * ObjectiveRaceEVO_GetObjectiveDuration() / SECONDS_PER_MINUTE )
	float rawEvoGoal = float( evoPerPlayer * 3 )
	int newScoreGoal = int( RoundToNearestMultiplier( rawEvoGoal, tuning.goalIsMultipleOf ) )
	return maxint( newScoreGoal, 1 )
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









