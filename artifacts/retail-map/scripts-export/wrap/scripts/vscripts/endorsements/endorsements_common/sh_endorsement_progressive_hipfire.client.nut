global function Endorsement_ProgressiveHipfire_Init

const string PROGRESSIVE_HIPFIRE_REF = "progressive_hipfire"

struct
{
	string controlledValue = "@EpHipLvl"
	int requriedProgress = 1000
} tuning

void function Endorsement_ProgressiveHipfire_Init()
{
	if ( !Endorsement_IsValidRef( PROGRESSIVE_HIPFIRE_REF ) )
		return

	RegisterTuningStruct( "tuning", "progressive_hipfire_" )

	EndorsementProgressiveSetting endorsementSetting
	endorsementSetting.progressRequiredForLevel = [ 0, tuning.requriedProgress ]
	endorsementSetting.controlledValue = tuning.controlledValue
	endorsementSetting.progressiveLevelsDesc = "#PROGRESSIVE_HIPFIRE_LEVEL_DESC"
	endorsementSetting.progressiveType = "#PROGRESSIVE_HIPFIRE_PROGRESSION_TYPE"
	endorsementSetting.standardPower = "#PROGRESSIVE_HIPFIRE_STANDARD_POWER" 
	endorsementSetting.enhancedPower = "#PROGRESSIVE_HIPFIRE_ENHANCED_POWER" 
	endorsementSetting.taskDescription = "#PROGRESSIVE_HIPFIRE_TASK_DESC"
	endorsementSetting.subDescription = "#ENDORSEMENT_PROGRESSIVE_HIPFIRE_SUB_DESC"

	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( PROGRESSIVE_HIPFIRE_REF )
	EndorsementProgressive_RegisterEndorsementSetting( endorsementDefinition.endorsementID, endorsementSetting )







}






























