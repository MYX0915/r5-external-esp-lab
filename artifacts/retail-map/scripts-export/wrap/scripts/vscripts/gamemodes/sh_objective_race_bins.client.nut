global function ObjectiveRaceBins_Init
global function ObjectiveRaceBins_IsObjectiveEnabled












const int OBJECTIVE_RACE_BINS_OBJECTIVE_TYPE = eObjectiveSystem_ObjectiveType.RACE_BINS


struct
{
	float timeIncomingMin = 5.0
	float timeIncomingMax = 10.0

	float objectiveDurationRound1 = 150.0
	float objectiveDurationRound2 = 150.0
	float objectiveDurationRound3 = 120.0
	float objectiveDurationRound4 = 90.0

	float binPoolMaxRound1 = 0.20
	float binPoolMaxRound2 = 0.45
	float binPoolMaxRound3 = 1.2
	float binPoolMaxRound4 = 2.5

	int scoreRegularBin = 1
	int scoreMythicBin = 3

#if DEV
		float devTimeIncoming = 3.0
		float devObjectiveDuration = 30.0
		int devScoreGoal = 1
#endif
} tuning


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INIT__________________(){}
#endif

void function ObjectiveRaceBins_Init()
{

		ObjectiveRaceBins_RegisterVariant()






	RegisterTuningStruct( "tuning", "objective_race_bins_" )
}


void function ObjectiveRaceBins_RegisterVariant()
{
	ObjectiveRace_VariantConfig config
	config.isEnabled = ObjectiveRaceBins_IsObjectiveEnabled
	config.getTimeIncoming = ObjectiveRaceBins_GetTimeIncoming
	config.getScoreGoal = ObjectiveRaceBins_GetScoreGoal
	config.getObjectiveDuration = ObjectiveRaceBins_GetObjectiveDuration
	config.displayName = "#HALLOWEEN_S30_CHALLENGE_BINS"




	ObjectiveRace_RegisterVariant( OBJECTIVE_RACE_BINS_OBJECTIVE_TYPE, config )
}


bool function ObjectiveRaceBins_IsObjectiveEnabled()
{
	return GetCurrentPlaylistVarBool( "gamemode_objective_race_bins_active", false )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________GETTERS__________________(){}
#endif


int function ObjectiveRaceBins_GetCurrentRound()
{
	int currentRound = SURVIVAL_GetCurrentDeathFieldStage() + 1
	return ClampInt( currentRound, 1, 4 )
}



float function ObjectiveRaceBins_GetObjectiveDuration()
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devObjectiveDuration
	}
#endif

	switch ( ObjectiveRaceBins_GetCurrentRound() )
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



float function ObjectiveRaceBins_GetCurrentRoundBinPoolScale()
{
	switch ( ObjectiveRaceBins_GetCurrentRound() )
	{
		case 1:
			return tuning.binPoolMaxRound1
		case 2:
			return tuning.binPoolMaxRound2
		case 3:
			return tuning.binPoolMaxRound3
		case 4:
		default:
			return tuning.binPoolMaxRound4
	}

	unreachable
}



float function ObjectiveRaceBins_GetTimeIncoming()
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devTimeIncoming
	}
#endif

	return RandomFloatRange( tuning.timeIncomingMin, tuning.timeIncomingMax )
}



int function ObjectiveRaceBins_GetScoreGoal()
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devScoreGoal
	}
#endif

	int totalBinsInSafeZone = -1

		vector safeZoneCenter = Cl_SURVIVAL_GetDeathFieldCenter()
		float safeZoneRadius = Cl_SURVIVAL_GetDeathFieldCurrentRadius()
		totalBinsInSafeZone = GetLootBinsInCircle( safeZoneCenter, safeZoneRadius ).len()





	if ( totalBinsInSafeZone <= 0 )
	{
		return 1
	}

	int maxPlayers = maxint( GetCurrentPlaylistVarInt( "max_players", 1 ), 1 )
	float totalBinPool = totalBinsInSafeZone * ObjectiveRaceBins_GetCurrentRoundBinPoolScale()
	float binsPerPlayer = totalBinPool / maxPlayers

	float newScoreGoal = binsPerPlayer * 3
	return maxint( int( floor( newScoreGoal ) ), 1 )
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









