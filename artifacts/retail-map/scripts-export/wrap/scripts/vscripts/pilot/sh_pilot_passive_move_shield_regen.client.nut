



global function Passive_MoveShieldRegen_Init


const int MOVE_SHIELD_REGEN_AMOUNT = 1
const float MOVE_SHIELD_REGEN_RATE = 0.05
const float MOVE_SHIELD_REGEN_ACTIVATION_MIN_SPEED = 200


const string SIGNAL_PASSIVE_MOVE_SHIELD_REGEN_STOP = "pas_move_shield_regen_stop"

const string SFX_MOVE_SHIELD_REGEN_LOOP = "Unhinged_Wildcard_Recharger_Loop_1p"
const string SFX_MOVE_SHIELD_REGEN_FULL = "Unhinged_Wildcard_Recharger_Charge_Full_1p"

struct
{
	int regenAmount 			= MOVE_SHIELD_REGEN_AMOUNT
	float regenRate 			= MOVE_SHIELD_REGEN_RATE
	float minActivationSpeed	= MOVE_SHIELD_REGEN_ACTIVATION_MIN_SPEED
} tuning

void function Passive_MoveShieldRegen_Init()
{
	Passive_MoveShieldRegen_SetupTuning()

	RegisterSignal( SIGNAL_PASSIVE_MOVE_SHIELD_REGEN_STOP )






}

void function Passive_MoveShieldRegen_SetupTuning()
{
	tuning.regenAmount        	= GetCurrentPlaylistVarInt( "passive_move_shield_regen_amount", MOVE_SHIELD_REGEN_AMOUNT )
	tuning.regenRate      		= GetCurrentPlaylistVarFloat( "passive_move_shield_regen_rate", MOVE_SHIELD_REGEN_RATE )
	tuning.minActivationSpeed	= GetCurrentPlaylistVarFloat( "passive_move_shield_min_activation_speed", MOVE_SHIELD_REGEN_ACTIVATION_MIN_SPEED )
}















































































