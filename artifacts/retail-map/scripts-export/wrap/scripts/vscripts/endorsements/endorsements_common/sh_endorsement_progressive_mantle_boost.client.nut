global function Endorsement_ProgressiveMantleBoost_Init

const string PROGRESSIVE_MANTLE_BOOST_REF = "progressive_mantle_boost"

struct
{
	int requriedProgress = 1000
	float level_0 = 0.2
	float level_1 = 0.4
} tuning

void function Endorsement_ProgressiveMantleBoost_Init()
{
	if ( !Endorsement_IsValidRef( PROGRESSIVE_MANTLE_BOOST_REF ) )
		return

	RegisterTuningStruct( "tuning", PROGRESSIVE_MANTLE_BOOST_REF + "_" )

	EndorsementProgressiveSetting endorsementSetting
	endorsementSetting.progressRequiredForLevel = [ 0, tuning.requriedProgress ]
	endorsementSetting.statusEffectSeverityPerLevel = [ tuning.level_0, tuning.level_1 ]

	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( PROGRESSIVE_MANTLE_BOOST_REF )
	EndorsementProgressive_RegisterEndorsementSetting( endorsementDefinition.endorsementID, endorsementSetting )
	endorsementSetting.progressiveLevelsDesc = "#PROGRESSIVE_MANTLE_BOOST_LEVEL_DESC"
	endorsementSetting.progressiveType = "#PROGRESSIVE_MANTLE_BOOST_PROGRESSION_TYPE"
	endorsementSetting.standardPower = "#PROGRESSIVE_MANTLE_BOOST_STANDARD_POWER"
	endorsementSetting.enhancedPower = "#PROGRESSIVE_MANTLE_BOOST_ENHANCED_POWER"
	endorsementSetting.taskDescription = "#PROGRESSIVE_MANTLE_BOOST_TASK_DESC"
	endorsementSetting.subDescription = "#ENDORSEMENT_PROGRESSIVE_MANTLE_BOOST_SUB_DESC"








}



























