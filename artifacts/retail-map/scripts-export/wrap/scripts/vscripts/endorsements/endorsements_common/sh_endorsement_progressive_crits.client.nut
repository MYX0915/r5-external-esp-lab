global function Endorsement_ProgressiveCrits_Init

const string PROGRESSIVE_CRITS_REF = "progressive_crits"

struct
{
	int requriedProgress = 1000
	float critChanceLevel_0 = 0.15
	float critChanceLevel_1 = 0.3
} tuning

struct
{



} file

void function Endorsement_ProgressiveCrits_Init()
{	
	if ( !Endorsement_IsValidRef( PROGRESSIVE_CRITS_REF ) )
		return

	RegisterTuningStruct( "tuning", PROGRESSIVE_CRITS_REF + "_" )

	EndorsementProgressiveSetting endorsementSetting
	endorsementSetting.progressRequiredForLevel = [ 0, tuning.requriedProgress ]

	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( PROGRESSIVE_CRITS_REF )
	EndorsementProgressive_RegisterEndorsementSetting( endorsementDefinition.endorsementID, endorsementSetting )
	endorsementSetting.progressiveLevelsDesc = "#PROGRESSIVE_CRIT_LEVEL_DESC"
	endorsementSetting.progressiveType = "#PROGRESSIVE_CRIT_PROGRESSION_TYPE"
	endorsementSetting.standardPower = "#PROGRESSIVE_CRIT_STANDARD_POWER"
	endorsementSetting.enhancedPower = "#PROGRESSIVE_CRIT_ENHANCED_POWER"
	endorsementSetting.taskDescription = "#PROGRESSIVE_CRIT_TASK_DESC"
	endorsementSetting.subDescription = "#ENDORSEMENT_PROGRESSIVE_CRITS_SUB_DESC"





}







































