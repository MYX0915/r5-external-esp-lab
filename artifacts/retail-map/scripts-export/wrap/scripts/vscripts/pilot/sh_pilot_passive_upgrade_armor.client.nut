global function Passive_UpgradeArmor_Init

struct {
	string shieldRef = "armor_pickup_lv3"
} tuning

struct {
	table< entity, string > playerToPreviousArmor
} file


void function Passive_UpgradeArmor_Init()
{
	Passive_UpgradeArmor_SetupTuning()




}

void function Passive_UpgradeArmor_SetupTuning()
{
	tuning.shieldRef = GetCurrentPlaylistVarString( "passive_upgrade_armor_ref", tuning.shieldRef )
}



















































