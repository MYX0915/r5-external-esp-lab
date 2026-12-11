global function ShPassiveGuardianAngel_Init

global function PassiveGuardianAngel_GetShieldBonus
global function PassiveGuardianAngel_GetHealthBonus





global const string GUARDIAN_ANGEL_SOUND = "Survival_Gameplay_Revival_GoldBackpack_Start"
global const string GUARDIAN_ANGEL_SUCCESS_SOUND = "Survival_Gameplay_Revival_GoldBackpack_End"


struct
{
	int guardianAngelShieldBonus = 50
	int guardianAngelHealthBonus = 50
} tuning


void function ShPassiveGuardianAngel_Init()
{
	RegisterTuningStruct( "tuning", "guardian_angel_" )







}

int function PassiveGuardianAngel_GetShieldBonus()
{
	return tuning.guardianAngelShieldBonus
}

int function PassiveGuardianAngel_GetHealthBonus()
{
	return tuning.guardianAngelHealthBonus
}
































































      