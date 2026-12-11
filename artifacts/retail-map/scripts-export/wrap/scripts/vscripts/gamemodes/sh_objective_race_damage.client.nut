global function ObjectiveRaceDamage_Init
global function ObjectiveRaceDamage_IsObjectiveEnabled
global function ObjectiveRaceDamage_IsObjectiveEnabled_Airborne
global function ObjectiveRaceDamage_IsObjectiveEnabled_Explosive
global function ObjectiveRaceDamage_IsObjectiveEnabled_Haunt








const int OBJECTIVE_RACE_DAMAGE_OBJECTIVE_TYPE = eObjectiveSystem_ObjectiveType.RACE_DAMAGE
const int OBJECTIVE_RACE_DAMAGE_AIRBORNE_OBJECTIVE_TYPE = eObjectiveSystem_ObjectiveType.RACE_DAMAGE_AIRBORNE
const int OBJECTIVE_RACE_DAMAGE_EXPLOSIVE_OBJECTIVE_TYPE = eObjectiveSystem_ObjectiveType.RACE_DAMAGE_EXPLOSIVE
const int OBJECTIVE_RACE_DAMAGE_HAUNT_OBJECTIVE_TYPE = eObjectiveSystem_ObjectiveType.RACE_DAMAGE_HAUNT

const array< int > OBJECTIVE_RACE_DAMAGE_OBJECTIVE_TYPES = [
	OBJECTIVE_RACE_DAMAGE_OBJECTIVE_TYPE,
	OBJECTIVE_RACE_DAMAGE_AIRBORNE_OBJECTIVE_TYPE,
	OBJECTIVE_RACE_DAMAGE_EXPLOSIVE_OBJECTIVE_TYPE,
	OBJECTIVE_RACE_DAMAGE_HAUNT_OBJECTIVE_TYPE,
]

struct DamageRaceVariant
{
	int eObjectiveType = OBJECTIVE_RACE_DAMAGE_OBJECTIVE_TYPE
	string displayName = "#HALLOWEEN_S30_CHALLENGE_DAMAGE"
	string matchModifierRef = ""

	bool functionref() isEnabled = null
	float functionref() getObjectiveDuration = null
	int functionref() getScoreGoal = null





	float objectiveDurationRound1 = 180.0
	float objectiveDurationRound2 = 180.0
	float objectiveDurationRound3 = 180.0
	float objectiveDurationRound4 = 75.0

	float damagePerPlayerPerMin1 = 83.33
	float damagePerPlayerPerMin2 = 83.33
	float damagePerPlayerPerMin3 = 83.33
	float damagePerPlayerPerMin4 = 10.0
}


struct
{
	
	float timeIncomingMin = 8.0
	float timeIncomingMax = 8.0

	float goalIsMultipleOf = 50.0

	
	float objectiveDurationRound1 = 181.0
	float objectiveDurationRound2 = 151.0
	float objectiveDurationRound3 = 121.0
	float objectiveDurationRound4 = 75.0

	float damagePerPlayerPerMin1 = 72.22
	float damagePerPlayerPerMin2 = 66.66
	float damagePerPlayerPerMin3 = 55.55
	float damagePerPlayerPerMin4 = 10.0

	
	float airborne_objectiveDurationRound1 = 180.0
	float airborne_objectiveDurationRound2 = 180.0
	float airborne_objectiveDurationRound3 = 180.0
	float airborne_objectiveDurationRound4 = 75.0

	float airborne_damagePerPlayerPerMin1 = 19.44
	float airborne_damagePerPlayerPerMin2 = 19.44
	float airborne_damagePerPlayerPerMin3 = 19.44
	float airborne_damagePerPlayerPerMin4 = 10.0

	
	float explosive_objectiveDurationRound1 = 180.0
	float explosive_objectiveDurationRound2 = 180.0
	float explosive_objectiveDurationRound3 = 180.0
	float explosive_objectiveDurationRound4 = 75.0

	float explosive_damagePerPlayerPerMin1 = 33.33
	float explosive_damagePerPlayerPerMin2 = 33.33
	float explosive_damagePerPlayerPerMin3 = 33.33
	float explosive_damagePerPlayerPerMin4 = 10.0

	
	float haunt_objectiveDurationRound1 = 180.0
	float haunt_objectiveDurationRound2 = 180.0
	float haunt_objectiveDurationRound3 = 180.0
	float haunt_objectiveDurationRound4 = 75.0

	float haunt_damagePerPlayerPerMin1 = 55.55
	float haunt_damagePerPlayerPerMin2 = 55.55
	float haunt_damagePerPlayerPerMin3 = 55.55
	float haunt_damagePerPlayerPerMin4 = 10.0

#if DEV
		
		float devTimeIncoming = 5.0
		float devObjectiveDuration = 45.0
		int devScoreGoal = 150
#endif
} tuning

struct
{
	table< int, DamageRaceVariant> objectiveTypeToVariantData
} file

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________INIT__________________(){}
#endif

void function ObjectiveRaceDamage_Init()
{

		ObjectiveRaceDamage_RegisterVariants()






	RegisterTuningStruct( "tuning", "objective_race_damage_" )
}



void function ObjectiveRaceDamage_RegisterVariants()
{
	DamageRaceVariant damageRace 
	damageRace.isEnabled = ObjectiveRaceDamage_IsObjectiveEnabled
	damageRace.getObjectiveDuration = ObjectiveRaceDamage_GetObjectiveDuration
	damageRace.getScoreGoal = ObjectiveRaceDamage_GetScoreGoal



	damageRace.objectiveDurationRound1 = tuning.objectiveDurationRound1
	damageRace.objectiveDurationRound2 = tuning.objectiveDurationRound2
	damageRace.objectiveDurationRound3 = tuning.objectiveDurationRound3
	damageRace.objectiveDurationRound4 = tuning.objectiveDurationRound4
	damageRace.damagePerPlayerPerMin1 = tuning.damagePerPlayerPerMin1
	damageRace.damagePerPlayerPerMin2 = tuning.damagePerPlayerPerMin2
	damageRace.damagePerPlayerPerMin3 = tuning.damagePerPlayerPerMin3
	damageRace.damagePerPlayerPerMin4 = tuning.damagePerPlayerPerMin4
	ObjectiveRaceDamage_RegisterVariant( damageRace )

	DamageRaceVariant damageRaceAirborne
	damageRaceAirborne.eObjectiveType = OBJECTIVE_RACE_DAMAGE_AIRBORNE_OBJECTIVE_TYPE
	damageRaceAirborne.displayName = "#HALLOWEEN_S30_CHALLENGE_DAMAGE_AIRBORNE"
	damageRaceAirborne.matchModifierRef = "matchmod_combo_feather_serum"
	damageRaceAirborne.isEnabled = ObjectiveRaceDamage_IsObjectiveEnabled_Airborne
	damageRaceAirborne.getObjectiveDuration = ObjectiveRaceDamage_GetObjectiveDuration_Airborne
	damageRaceAirborne.getScoreGoal = ObjectiveRaceDamage_GetScoreGoal_Airborne




	damageRaceAirborne.objectiveDurationRound1 = tuning.airborne_objectiveDurationRound1
	damageRaceAirborne.objectiveDurationRound2 = tuning.airborne_objectiveDurationRound2
	damageRaceAirborne.objectiveDurationRound3 = tuning.airborne_objectiveDurationRound3
	damageRaceAirborne.objectiveDurationRound4 = tuning.airborne_objectiveDurationRound4
	damageRaceAirborne.damagePerPlayerPerMin1 = tuning.airborne_damagePerPlayerPerMin1
	damageRaceAirborne.damagePerPlayerPerMin2 = tuning.airborne_damagePerPlayerPerMin2
	damageRaceAirborne.damagePerPlayerPerMin3 = tuning.airborne_damagePerPlayerPerMin3
	damageRaceAirborne.damagePerPlayerPerMin4 = tuning.airborne_damagePerPlayerPerMin4
	ObjectiveRaceDamage_RegisterVariant( damageRaceAirborne )

	DamageRaceVariant damageRaceExplosive
	damageRaceExplosive.eObjectiveType = OBJECTIVE_RACE_DAMAGE_EXPLOSIVE_OBJECTIVE_TYPE
	damageRaceExplosive.displayName = "#HALLOWEEN_S30_CHALLENGE_DAMAGE_EXPLOSIVE"
	damageRaceExplosive.matchModifierRef = "matchmod_combo_explosive_time"
	damageRaceExplosive.isEnabled = ObjectiveRaceDamage_IsObjectiveEnabled_Explosive
	damageRaceExplosive.getObjectiveDuration = ObjectiveRaceDamage_GetObjectiveDuration_Explosive
	damageRaceExplosive.getScoreGoal = ObjectiveRaceDamage_GetScoreGoal_Explosive




	damageRaceExplosive.objectiveDurationRound1 = tuning.explosive_objectiveDurationRound1
	damageRaceExplosive.objectiveDurationRound2 = tuning.explosive_objectiveDurationRound2
	damageRaceExplosive.objectiveDurationRound3 = tuning.explosive_objectiveDurationRound3
	damageRaceExplosive.objectiveDurationRound4 = tuning.explosive_objectiveDurationRound4
	damageRaceExplosive.damagePerPlayerPerMin1 = tuning.explosive_damagePerPlayerPerMin1
	damageRaceExplosive.damagePerPlayerPerMin2 = tuning.explosive_damagePerPlayerPerMin2
	damageRaceExplosive.damagePerPlayerPerMin3 = tuning.explosive_damagePerPlayerPerMin3
	damageRaceExplosive.damagePerPlayerPerMin4 = tuning.explosive_damagePerPlayerPerMin4
	ObjectiveRaceDamage_RegisterVariant( damageRaceExplosive )

	DamageRaceVariant damageRaceHaunt
	damageRaceHaunt.eObjectiveType = OBJECTIVE_RACE_DAMAGE_HAUNT_OBJECTIVE_TYPE
	damageRaceHaunt.displayName = "#HALLOWEEN_S30_CHALLENGE_DAMAGE_HAUNT"
	damageRaceHaunt.matchModifierRef = "matchmod_haunt"
	damageRaceHaunt.isEnabled = ObjectiveRaceDamage_IsObjectiveEnabled_Haunt
	damageRaceHaunt.getObjectiveDuration = ObjectiveRaceDamage_GetObjectiveDuration_Haunt
	damageRaceHaunt.getScoreGoal = ObjectiveRaceDamage_GetScoreGoal_Haunt




	damageRaceHaunt.objectiveDurationRound1 = tuning.haunt_objectiveDurationRound1
	damageRaceHaunt.objectiveDurationRound2 = tuning.haunt_objectiveDurationRound2
	damageRaceHaunt.objectiveDurationRound3 = tuning.haunt_objectiveDurationRound3
	damageRaceHaunt.objectiveDurationRound4 = tuning.haunt_objectiveDurationRound4
	damageRaceHaunt.damagePerPlayerPerMin1 = tuning.haunt_damagePerPlayerPerMin1
	damageRaceHaunt.damagePerPlayerPerMin2 = tuning.haunt_damagePerPlayerPerMin2
	damageRaceHaunt.damagePerPlayerPerMin3 = tuning.haunt_damagePerPlayerPerMin3
	damageRaceHaunt.damagePerPlayerPerMin4 = tuning.haunt_damagePerPlayerPerMin4
	ObjectiveRaceDamage_RegisterVariant( damageRaceHaunt )
}



void function ObjectiveRaceDamage_RegisterVariant( DamageRaceVariant variantData )
{
	ObjectiveRace_VariantConfig config
	config.isEnabled = variantData.isEnabled
	config.getTimeIncoming = ObjectiveRaceDamage_GetTimeIncoming
	config.getObjectiveDuration = variantData.getObjectiveDuration
	config.getScoreGoal = variantData.getScoreGoal
	config.matchModifierRef = variantData.matchModifierRef
	config.displayName = variantData.displayName





	file.objectiveTypeToVariantData[ variantData.eObjectiveType ] <- variantData
	ObjectiveRace_RegisterVariant( variantData.eObjectiveType, config )
}


bool function ObjectiveRaceDamage_IsObjectiveEnabled()
{
	return GetCurrentPlaylistVarBool( "gamemode_objective_race_damage_active", false )
}

bool function ObjectiveRaceDamage_IsObjectiveEnabled_Airborne()
{
	return GetCurrentPlaylistVarBool( "gamemode_objective_race_damage_airborne_active", false )
}

bool function ObjectiveRaceDamage_IsObjectiveEnabled_Explosive()
{
	return GetCurrentPlaylistVarBool( "gamemode_objective_race_damage_explosive_active", false )
}

bool function ObjectiveRaceDamage_IsObjectiveEnabled_Haunt()
{
	return GetCurrentPlaylistVarBool( "gamemode_objective_race_damage_haunt_active", false )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________GETTERS__________________(){}
#endif


int function ObjectiveRaceDamage_GetCurrentRoundForTuning()
{
	int currentRound = SURVIVAL_GetCurrentDeathFieldStage() + 1
	return ClampInt( currentRound, 1, 4 )
}



float function ObjectiveRaceDamage_GetCurrentRoundGoalScale( int objectiveType )
{
	DamageRaceVariant variantData = file.objectiveTypeToVariantData[ objectiveType ]
	switch ( ObjectiveRaceDamage_GetCurrentRoundForTuning() )
	{
		case 1:
			return variantData.damagePerPlayerPerMin1
		case 2:
			return variantData.damagePerPlayerPerMin2
		case 3:
			return variantData.damagePerPlayerPerMin3
		case 4:
		default:
			return variantData.damagePerPlayerPerMin4
	}

	unreachable
}



float function ObjectiveRaceDamage_GetObjectiveDuration()
{
	return ObjectiveRaceDamage_GetObjectiveDurationForVariant( OBJECTIVE_RACE_DAMAGE_OBJECTIVE_TYPE )
}



float function ObjectiveRaceDamage_GetObjectiveDuration_Airborne()
{
	return ObjectiveRaceDamage_GetObjectiveDurationForVariant( OBJECTIVE_RACE_DAMAGE_AIRBORNE_OBJECTIVE_TYPE )
}



float function ObjectiveRaceDamage_GetObjectiveDuration_Explosive()
{
	return ObjectiveRaceDamage_GetObjectiveDurationForVariant( OBJECTIVE_RACE_DAMAGE_EXPLOSIVE_OBJECTIVE_TYPE )
}



float function ObjectiveRaceDamage_GetObjectiveDuration_Haunt()
{
	return ObjectiveRaceDamage_GetObjectiveDurationForVariant( OBJECTIVE_RACE_DAMAGE_HAUNT_OBJECTIVE_TYPE )
}



float function ObjectiveRaceDamage_GetObjectiveDurationForVariant( int objectiveType )
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devObjectiveDuration
	}
#endif

	DamageRaceVariant variantData = file.objectiveTypeToVariantData[ objectiveType ]
	switch ( ObjectiveRaceDamage_GetCurrentRoundForTuning() )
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



float function ObjectiveRaceDamage_GetTimeIncoming()
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devTimeIncoming
	}
#endif

	return RandomFloatRange( tuning.timeIncomingMin, tuning.timeIncomingMax )
}



int function ObjectiveRaceDamage_GetScoreGoal()
{
	return ObjectiveRaceDamage_GetScoreGoalForVariant( OBJECTIVE_RACE_DAMAGE_OBJECTIVE_TYPE )
}



int function ObjectiveRaceDamage_GetScoreGoal_Airborne()
{
	return ObjectiveRaceDamage_GetScoreGoalForVariant( OBJECTIVE_RACE_DAMAGE_AIRBORNE_OBJECTIVE_TYPE )
}



int function ObjectiveRaceDamage_GetScoreGoal_Explosive()
{
	return ObjectiveRaceDamage_GetScoreGoalForVariant( OBJECTIVE_RACE_DAMAGE_EXPLOSIVE_OBJECTIVE_TYPE )
}



int function ObjectiveRaceDamage_GetScoreGoal_Haunt()
{
	return ObjectiveRaceDamage_GetScoreGoalForVariant( OBJECTIVE_RACE_DAMAGE_HAUNT_OBJECTIVE_TYPE )
}



int function ObjectiveRaceDamage_GetScoreGoalForVariant( int objectiveType )
{
#if DEV
	if ( GetMapName() == "mp_rr_box" )
	{
		return tuning.devScoreGoal
	}
#endif

	int damagePerPlayer = int( ObjectiveRaceDamage_GetCurrentRoundGoalScale( objectiveType ) * ObjectiveRaceDamage_GetObjectiveDurationForVariant( objectiveType ) / SECONDS_PER_MINUTE )
	float rawDamageGoal = float( damagePerPlayer * 3 )
	int newScoreGoal = int( RoundToNearestMultiplier( rawDamageGoal, tuning.goalIsMultipleOf ) )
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









