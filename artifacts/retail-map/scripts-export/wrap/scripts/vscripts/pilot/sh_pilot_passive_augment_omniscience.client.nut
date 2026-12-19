global function ShPassiveAugmentScans_Init


global function ServerToClient_ScanInfo_MessageRingScanned


const string ENDORSEMENT_SFX = "Unhinged_Wildcard_ISeeYou_RingScan_1p"

struct
{
	bool initialized = false



} file

struct
{
	float ringScanWaitTime_pickup = 30
	float ringScanWaitTime_deathfieldShrinkComplete = 15 
	bool useCombatAwareness = true
} tuning

void function ShPassiveAugmentScans_Init()
{
	if ( file.initialized )
		return

	RegisterTuningStruct( "tuning", "augment_scans_" )







	Remote_RegisterClientFunction( "ServerToClient_ScanInfo_MessageRingScanned" )

	file.initialized = true
}

























































































const string RING_SCAN_MESSAGE = "UI_InGame_Crafting_Extractor_Collect_Squad"
void function ServerToClient_ScanInfo_MessageRingScanned()
{
	AnnouncementMessageRight( GetLocalViewPlayer(), Localize( "#SURVIVAL_SCAN_INFO_RING_SCANNED" ), "", <214, 214, 214>, $"", 2.5, RING_SCAN_MESSAGE )
}

