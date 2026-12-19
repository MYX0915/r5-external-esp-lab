
global function ShPassiveAugmentArmorOverflow_Init

struct
{
	float shieldRegenCooldown = 30
	float shieldChargeTickDelay = .1
	int shieldRegenPerTick = 1
	int shieldDecayPerTick = 1
	int shieldRegenAmountMax = 25
} tuning

struct
{
	bool hasCheckedEnabled = false



} file

void function ShPassiveAugmentArmorOverflow_Init()
{
	RegisterTuningStruct( "tuning", "augment_armor_overflow_" )




}





































































































      