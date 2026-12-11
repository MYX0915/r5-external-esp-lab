global function ObjectiveRace_RegisterVariant
global function ObjectiveRace_IsObjectiveEnabled





















global function ObjectiveRace_GetObjectiveData
global function ObjectiveRace_GetObjectiveSpawnDelayTime
global function ObjectiveRace_GetMatchModifierRef
global function ObjectiveRace_GetObjectiveType
global function ObjectiveRace_GetObjectiveGoal
global function ObjectiveRace_GetObjectiveScore
global function ObjectiveRace_GetObjectiveDisplayName



global function ServerCallback_ObjectiveRace_StartHUD
global function ServerCallback_ObjectiveRace_EndHUD













const string NETVAR_HALLOWEEN_S30_RACE_END_TIME = "halloween_s30_race_end_time"
const string NETVAR_OBJECTIVE_RACE_OBJECTIVE_TYPE = "objective_race_objective_type"
const string NETVAR_OBJECTIVE_RACE_SCORE_GOAL = "objective_race_score_goal"
const string NETVAR_OBJECTIVE_RACE_SCORE = "objective_race_score"



const float OBJECTIVE_RACE_RUI_OUTRO_TIME = 1.5
const float RUI_FADE_IN_TIME = 4.0
const float RUI_FADE_OUT_TIME = 4.0
const float TIME_OBJECTIVE_RACE_SFX_DEBOUNCE = 0.25
const string SFX_OBJECTIVE_RACE_PROGRESS = "Wildcard_NorseHunter_UI_LevelProgress_1p"






global struct ObjectiveRace_VariantConfig
{
	bool functionref() isEnabled = null
	float functionref() getTimeIncoming = null
	float functionref() getObjectiveDuration = null
	int functionref() getScoreGoal = null
	string matchModifierRef = ""
	string displayName = ""





}

struct ObjectiveRace_VariantData
{
	bool functionref() isEnabled = null











		float objectiveSpawnDelayDuration = 0.0

		float functionref() getTimeIncoming = null
		int functionref() getScoreGoal = null
		float functionref() getObjectiveDuration = null
		string matchModifierRef = ""
		string displayName = ""

}

struct
{
	bool useFullUI = true



} tuning

struct
{
	table< int, ObjectiveRace_VariantData > objectiveTypeToVariant
	table< int, ObjectiveSystem_CommonData > teamToCurrentObjective
	bool firstInitDone = false


		var timerRui = null
		float lastChallengeProgressSFXTime = -1.0

} file


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________REGISTRATION__________________(){}
#endif

void function ObjectiveRace_RegisterVariant( int objectiveType, ObjectiveRace_VariantConfig config )
{
	Assert( config.isEnabled != null, "ObjectiveRace_RegisterVariant: config.isEnabled must be set" )





	Assert( config.getTimeIncoming != null, "ObjectiveRace_RegisterVariant: config.getTimeIncoming must be set" )
	Assert( config.getScoreGoal != null, "ObjectiveRace_RegisterVariant: config.getScoreGoal must be set" )
	Assert( config.getObjectiveDuration != null, "ObjectiveRace_RegisterVariant: config.getObjectiveDuration must be set" )
	Assert( config.displayName != "", "ObjectiveRace_RegisterVariant: config.displayName must be set" )

	ObjectiveRace_VariantData variantData

	variantData.getTimeIncoming = config.getTimeIncoming
	variantData.getScoreGoal = config.getScoreGoal
	variantData.getObjectiveDuration = config.getObjectiveDuration
	variantData.matchModifierRef = config.matchModifierRef
	variantData.displayName = config.displayName





	variantData.isEnabled = config.isEnabled
	file.objectiveTypeToVariant[ objectiveType ] <- variantData


		ObjectiveSystem_Interface objectiveInterface
		objectiveInterface.isEnabled = config.isEnabled




		ObjectiveManager_RegisterObjectiveType( objectiveType, objectiveInterface )


	ObjectiveRace_InitForAll()
}

bool function ObjectiveRace_IsObjectiveEnabled( int objectiveType )
{
	Assert( objectiveType in file.objectiveTypeToVariant, "ObjectiveRace_IsObjectiveEnabled: unknown objectiveType " + objectiveType )
	return file.objectiveTypeToVariant[ objectiveType ].isEnabled()
}

void function ObjectiveRace_InitForAll()
{
	if ( file.firstInitDone )
		return

	file.firstInitDone = true

	RegisterTuningStruct( "tuning", "objective_race_common_" )






		RegisterSignal( "ObjectiveRace_HUD" )





	ObjectiveRace_RegisterNetworking()
}

void function ObjectiveRace_RegisterNetworking()
{

		RegisterNetworkedVariable( NETVAR_HALLOWEEN_S30_RACE_END_TIME, SNDC_PLAYER_EXCLUSIVE, SNVT_TIME, -1 )
		RegisterNetworkedVariable( NETVAR_OBJECTIVE_RACE_OBJECTIVE_TYPE, SNDC_PLAYER_EXCLUSIVE, SNVT_INT, -1 )
		RegisterNetworkedVariable( NETVAR_OBJECTIVE_RACE_SCORE_GOAL, SNDC_PLAYER_EXCLUSIVE, SNVT_BIG_INT, 0 )
		RegisterNetworkedVariable( NETVAR_OBJECTIVE_RACE_SCORE, SNDC_PLAYER_EXCLUSIVE, SNVT_BIG_INT, 0 )


		Remote_RegisterClientFunction( "ServerCallback_ObjectiveRace_StartHUD", "int", 0, eObjectiveSystem_ObjectiveType._count )
		Remote_RegisterClientFunction( "ServerCallback_ObjectiveRace_EndHUD", "int", 0, eObjectiveSystem_ObjectiveType._count )








		RegisterNetVarIntChangeCallback( NETVAR_OBJECTIVE_RACE_SCORE, NetvarUpdate_ObjectiveRace_ChallengeProgress )


}















array< string > function ObjectiveRace_GetLiteScoringAlliances()
{

		return HalloweenS30_GetAllAlliances()



}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________OBJECTIVE_INTERFACE__________________(){}
#endif

























































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________STATE_TRANSITIONS__________________(){}
#endif



















































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ADD_CALLBACKS__________________(){}
#endif
































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________IMPLEMENTATION__________________(){}
#endif











































































































































































void function NetvarUpdate_ObjectiveRace_ChallengeProgress( entity player, int newVal )
{
	if ( !IsValid( player ) || player != GetLocalViewPlayer() )
		return

	if ( Time() - file.lastChallengeProgressSFXTime < TIME_OBJECTIVE_RACE_SFX_DEBOUNCE )
		return

	EmitUISound( SFX_OBJECTIVE_RACE_PROGRESS )

	file.lastChallengeProgressSFXTime = Time()
}



#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________SETTERS_AND_GETTERS__________________(){}
#endif






















































































ObjectiveSystem_CommonData ornull function ObjectiveRace_GetObjectiveData( int team )
{
	if ( !(team in file.teamToCurrentObjective) )
	{
		Assert( false, format( "Objective Race: %s: unknown team %s: " + FUNC_NAME(), team ) )
		return null
	}

	return file.teamToCurrentObjective[ team ]
}

float function ObjectiveRace_GetObjectiveSpawnDelayTime( int objectiveType )
{
	Assert( objectiveType in file.objectiveTypeToVariant, "ObjectiveRace_GetObjectiveSpawnDelayTime: unknown objectiveType " + objectiveType )
	return file.objectiveTypeToVariant[ objectiveType ].objectiveSpawnDelayDuration
}

string function ObjectiveRace_GetMatchModifierRef( int objectiveType )
{
	Assert( objectiveType in file.objectiveTypeToVariant, "ObjectiveRace_GetMatchModifierRef: unknown objectiveType " + objectiveType )
	return file.objectiveTypeToVariant[ objectiveType ].matchModifierRef
}

int function ObjectiveRace_GetObjectiveType( entity player )
{





		return player.GetPlayerNetInt( NETVAR_OBJECTIVE_RACE_OBJECTIVE_TYPE )

}

int function ObjectiveRace_GetObjectiveGoal( entity player )
{





		return player.GetPlayerNetInt( NETVAR_OBJECTIVE_RACE_SCORE_GOAL )

}

int function ObjectiveRace_GetObjectiveScore( entity player )
{





		return player.GetPlayerNetInt( NETVAR_OBJECTIVE_RACE_SCORE )

}

string function ObjectiveRace_GetObjectiveDisplayName( entity player )
{
	int objectiveType = ObjectiveRace_GetObjectiveType( player )

	Assert( objectiveType in file.objectiveTypeToVariant, "ObjectiveRace_GetObjectiveDisplayName: unknown objectiveType " + objectiveType )
	ObjectiveRace_VariantData variantData = file.objectiveTypeToVariant[ objectiveType ]

	return variantData.displayName
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________RUI_HUD__________________(){}
#endif


void function ServerCallback_ObjectiveRace_StartHUD( int objectiveType )
{
	if ( !(objectiveType in file.objectiveTypeToVariant) )
		return

		if ( file.timerRui != null )
		{
			RuiDestroyIfAlive( file.timerRui )
		}

	thread ObjectiveRace_HUDThread( objectiveType )
	}



void function ServerCallback_ObjectiveRace_EndHUD( int objectiveType )
{
	if ( !(objectiveType in file.objectiveTypeToVariant) )
		return

	thread ObjectiveRace_HUDThread_BeginOutro( objectiveType )
}



void function ObjectiveRace_HUDThread( int objectiveType )
{
	string signalName = "ObjectiveRace_HUD"
	Signal( clGlobal.signalDummy, signalName )
	EndSignal( clGlobal.signalDummy, signalName )

	OnThreadEnd(
		function () : ()
		{
			if ( file.timerRui != null )
			{
				RuiDestroyIfAlive( file.timerRui )
				file.timerRui = null
			}
		}
	)

	wait( RUI_FADE_IN_TIME )

	file.timerRui = CreateCockpitRui( $"ui/objective_race_common.rpak", MINIMAP_Z_BASE - 1 )

	RuiSetGameTimeIfExists( file.timerRui, "startTime", Time() )
	RuiSetFloat3IfExists( file.timerRui, "factionColor", AllianceLite_GetAllianceColor( AllianceLite_GetPlayerAlliance( GetLocalViewPlayer() ) ) / 255.0 )

	while ( true )
{
		WaitFrame()

		if ( file.timerRui == null )
			break

		entity player = GetLocalViewPlayer()
		if ( !IsValid( player ) )
			continue

		if ( file.timerRui == null || !RuiIsAlive( file.timerRui ) ) 
			return

		ObjectiveRace_VariantData variantData = file.objectiveTypeToVariant[ objectiveType ]
		int scoreGoal = ObjectiveRace_GetObjectiveGoal( player )
		int currentScore = ObjectiveRace_GetObjectiveScore( player )
		float progressFraction = scoreGoal > 0 ? ( float( currentScore ) / float( scoreGoal ) ) : 0.0
		string displayName = Localize( variantData.displayName )

		bool isWeaponInspect = false
		entity viewWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if( IsValid( viewWeapon ) )
		{
			if ( viewWeapon.GetWeaponActivity() == ACT_VM_WEAPON_INSPECT )
				isWeaponInspect = true
		}
		RuiSetBoolIfExists( file.timerRui, "weaponInspect", isWeaponInspect )

		RuiSetStringIfExists( file.timerRui, "challengeTitle", displayName )
		RuiSetFloatIfExists( file.timerRui, "progressFraction", progressFraction )
		RuiSetStringIfExists( file.timerRui, "rewardText", Localize( "#OBJECTIVE_RACE_REWARD_TEXT", HalloweenS30_GetChosenRewardDisplayName( player ) ) )
		RuiSetImageIfExists( file.timerRui, "icon", HalloweenS30_GetCurrentObjectiveIcon() )

		
	{
			
			float timeRemaining = max( player.GetPlayerNetTime( NETVAR_HALLOWEEN_S30_RACE_END_TIME ) - Time() - 0.33, 0.0 )
			int minutes = int( ceil( timeRemaining ) / 60 )
			int seconds = int( ceil( timeRemaining ) ) % 60
			string stringTimer = format( "%d:%02d", minutes, seconds )

			RuiSetStringIfExists( file.timerRui, "timeRemaining", stringTimer )
		}
	}
}



void function ObjectiveRace_HUDThread_BeginOutro( int objectiveType )
{
	EndSignal( clGlobal.signalDummy, "ObjectiveRace_HUD" )

	RuiSetGameTimeIfExists( file.timerRui, "outroTime", Time() + RUI_FADE_OUT_TIME )

	wait( OBJECTIVE_RACE_RUI_OUTRO_TIME + RUI_FADE_OUT_TIME )

	if ( file.timerRui != null )
	{
	RuiDestroyIfAlive( file.timerRui )
		file.timerRui = null
	}
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________DEV_HUD__________________(){}
#endif

























































































































































































