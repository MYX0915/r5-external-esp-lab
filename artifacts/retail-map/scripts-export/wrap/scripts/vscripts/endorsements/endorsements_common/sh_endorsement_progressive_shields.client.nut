global function Endorsement_ProgressiveShields_Init

global const string PROGRESSIVE_SHIELDS_REF = "progressive_shields"

const string SIGNAL_PROGRESSIVE_SHEILDS_REGEN_STOP = "progressive_shields_regen_stop"

const string SFX_PROGRESSIVE_SHEILDS_SHIELD_REGEN_LOOP = "Unhinged_Wildcard_Recharger_Loop_1p"
const string SFX_PROGRESSIVE_SHEILDS_SHIELD_REGEN_FULL = "Wildcard_NorseHunter_UI_ShieldRegen_1p"

struct
{
	int requriedProgress = 1000

	
	int regenAmountLevel_0 = 3
	int regenAmountLevel_1 = 6

	float regenDelay = 3.0
	bool stopRegenOnDamage = true
} tuning

struct
{




} file

void function Endorsement_ProgressiveShields_Init()
{
	if ( !Endorsement_IsValidRef( PROGRESSIVE_SHIELDS_REF ) )
		return

	RegisterTuningStruct( "tuning", PROGRESSIVE_SHIELDS_REF + "_" )

	EndorsementProgressiveSetting endorsementSetting
	endorsementSetting.progressRequiredForLevel = [ 0, tuning.requriedProgress ]

	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( PROGRESSIVE_SHIELDS_REF )
	EndorsementProgressive_RegisterEndorsementSetting( endorsementDefinition.endorsementID, endorsementSetting )
	endorsementSetting.progressiveLevelsDesc = "#PROGRESSIVE_SHIELDS_LEVEL_DESC"
	endorsementSetting.progressiveType = "#PROGRESSIVE_SHIELDS_PROGRESSION_TYPE"
	endorsementSetting.standardPower = "#PROGRESSIVE_SHIELDS_STANDARD_POWER"  
	endorsementSetting.enhancedPower = "#PROGRESSIVE_SHIELDS_ENHANCED_POWER"
	endorsementSetting.taskDescription = "#PROGRESSIVE_SHIELDS_TASK_DESC"  
	endorsementSetting.subDescription = "#ENDORSEMENT_PROGRESSIVE_SHIELDS_SUB_DESC"








}




























































































