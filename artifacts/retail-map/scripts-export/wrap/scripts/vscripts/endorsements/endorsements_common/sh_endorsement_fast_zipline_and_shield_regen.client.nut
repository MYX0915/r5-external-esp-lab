




global function Endorsement_FastZiplineAndShields_Init


const string MOD_FAST_ZIPLINE_NAME = "endorsement_fast_zipline"

const string SFX_MOVE_SHIELD_REGEN_LOOP = "Unhinged_Wildcard_Recharger_Loop_1p"
const string SFX_MOVE_SHIELD_REGEN_FULL = "Unhinged_Wildcard_Recharger_Charge_Full_1p"



const string SIGNAL_ENDORSEMENT_FAST_ZIPLINE_SHIELD_REGEN = "endorsement_fast_zipline_and_shield_regen_stop"

struct
{
	int regenAmount 			= 1
	float regenRate 			= 0.05
	float minActivationSpeed	= 200
} tuning

void function Endorsement_FastZiplineAndShields_Init()
{
	RegisterTuningStruct( "tuning", "endorsement_zipline_" )

	RegisterSignal( SIGNAL_ENDORSEMENT_FAST_ZIPLINE_SHIELD_REGEN )






}























































































