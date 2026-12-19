global function ShPassiveAugmentReloadExpert_Init

struct
{
	float fastReloadDuration = 4.0
	float timeBeforeStowedReload = 4.0
	string sfxReloaded       = "UI_InGame_GoldMag_Reload"
} tuning

struct
{
	bool initialized = false
} file

void function ShPassiveAugmentReloadExpert_Init()
{
	RegisterTuningStruct( "tuning", "augment_reload_expert_" )

	if ( file.initialized )
		return






















	file.initialized = true
}



















































































































