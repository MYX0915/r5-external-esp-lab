global function Endorsement_ProgressiveSlide_Init

const string PROGRESSIVE_SLIDE_REF = "progressive_slide"

struct
{
	int requriedProgress = 1000
	int progressMultiplier = 10
	float level_0 = 0.2
	float level_1 = 0.4
} tuning

struct
{
	table< entity, float > playerToPendingSlideTimeStamp
} file

void function Endorsement_ProgressiveSlide_Init()
{
	if ( !Endorsement_IsValidRef( PROGRESSIVE_SLIDE_REF ) )
		return

	RegisterTuningStruct( "tuning", PROGRESSIVE_SLIDE_REF + "_" )

	EndorsementProgressiveSetting endorsementSetting
	endorsementSetting.progressRequiredForLevel = [ 0, tuning.requriedProgress ]
	endorsementSetting.statusEffectSeverityPerLevel = [ tuning.level_0, tuning.level_1 ]

	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( PROGRESSIVE_SLIDE_REF )
	EndorsementProgressive_RegisterEndorsementSetting( endorsementDefinition.endorsementID, endorsementSetting )
	endorsementSetting.progressiveLevelsDesc = "#PROGRESSIVE_SLIDE_LEVEL_DESC"
	endorsementSetting.progressiveType = "#PROGRESSIVE_SLIDE_PROGRESSION_TYPE"
	endorsementSetting.standardPower = "#PROGRESSIVE_SLIDE_STANDARD_POWER"
	endorsementSetting.enhancedPower = "#PROGRESSIVE_SLIDE_ENHANCED_POWER"
	endorsementSetting.taskDescription = "#PROGRESSIVE_SLIDE_TASK_DESC"
	endorsementSetting.subDescription = "#ENDORSEMENT_PROGRESSIVE_SLIDE_SUB_DESC"







}





































































