



global function Endorsement_JumpCannonShieldRegen_Init

const string SFX_SHIELD_REGEN_LOOP = "Unhinged_Wildcard_Recharger_Loop_1p"
const string SFX_SHIELD_REGEN_FULL = "Unhinged_Wildcard_Recharger_Charge_Full_1p"



const string SIGNAL_ENDORSEMENT_JUMP_CANNON_SHIELD_REGEN = "endorsement_jump_cannon_shield_regen_stop"

struct
{
	int regenAmount 			= 1
	float regenRate 			= 0.05
	float regenMax 				= 50
} tuning

void function Endorsement_JumpCannonShieldRegen_Init()
{
	RegisterTuningStruct( "tuning", "endorsement_jumpcannon_" )

	RegisterSignal( SIGNAL_ENDORSEMENT_JUMP_CANNON_SHIELD_REGEN )









}














































































