global function Endorsement_ProgressiveVampirism_Init

global const string PROGRESSIVE_VAMPIRISM_REF = "progressive_vampirism"

const asset FX_HEAL_HEALED_3P = $"P_heal_3p_loop"
const asset FX_HEAL_HEALED_FP = $"P_heal_loop_screen"

const string HEAL_START_FP = "Unhinged_Wildcard_Healing_Start_1p"
const string HEAL_START_3P = "CampFire_Healing_Start_3P"

const float HEALING_VFX_DURATION = 0.25

struct
{
	int requriedProgress = 1000
	float healingFactorLevel_0 = 0.15
	float healingFactorLevel_1 = 0.3
} tuning

struct
{



} file

void function Endorsement_ProgressiveVampirism_Init()
{
	if ( !Endorsement_IsValidRef( PROGRESSIVE_VAMPIRISM_REF ) )
		return

	RegisterTuningStruct( "tuning", PROGRESSIVE_VAMPIRISM_REF + "_" )

	PrecacheParticleSystem( FX_HEAL_HEALED_FP )
	PrecacheParticleSystem( FX_HEAL_HEALED_3P )

	EndorsementProgressiveSetting endorsementSetting
	endorsementSetting.progressRequiredForLevel = [ 0, tuning.requriedProgress ]

	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( PROGRESSIVE_VAMPIRISM_REF )
	EndorsementProgressive_RegisterEndorsementSetting( endorsementDefinition.endorsementID, endorsementSetting )
	endorsementSetting.progressiveLevelsDesc = "#PROGRESSIVE_VAMPIRISM_LEVEL_DESC"
	endorsementSetting.progressiveType = "#PROGRESSIVE_VAMPIRISM_PROGRESSION_TYPE"
	endorsementSetting.standardPower = "#PROGRESSIVE_VAMPIRISM_STANDARD_POWER"
	endorsementSetting.enhancedPower = "#PROGRESSIVE_VAMPIRISM_ENHANCED_POWER"
	endorsementSetting.taskDescription = "#PROGRESSIVE_VAMPIRISM_TASK_DESC"
	endorsementSetting.subDescription = "#ENDORSEMENT_PROGRESSIVE_VAMPIRISM_SUB_DESC"





}


























