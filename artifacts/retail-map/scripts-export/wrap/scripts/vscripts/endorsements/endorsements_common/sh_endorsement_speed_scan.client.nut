



global function Endorsement_SpeedScan_Init
global function Endorsement_SpeedScan_GetHudHighlightDuration
global function Endorsement_SpeedScan_GetIcon
global function Endorsement_SpeedScan_GetPrimaryTarget

const string SFX_SPEEDSCAN_ACTIVE_1P = "Unhinged_Wildcard_SpeedScan_1p"

const string SFX_SPEEDSCAN_ACTIVE_HOPSCOTCH_1P = "Hopscotch_HeatVision_Launch_Scan_1p"



const string ENDORSEMENT_SPEEDSCAN_SIGNAL = "endorsement_airborne_scan_stop"

const string ENDORSEMENT_SPEEDSCAN_PRIMARY_TARGET_NETVAR ="Endorsement_Speed_Scan_Primary_Target"

struct
{
	float scanRate = 0.5
	float hudHighlightRange = 50 
	float hudHighlightRangeSqr 
	float hudHighlightDuration = 2.0
	float minSpeedToScan = 400
	float minSpeedToScanSqr 
	bool includeSkydives = true
	bool useFOVCone = true
	bool useFOVConeAlways = false
	float FOVCone = 120.0
	bool showScanPulse = false
	bool showScanPulseOnActivation = false
	float scanPulseDebounceTime = 1.5
	bool selectPrimaryTarget = false
	bool skipPrimaryTargetInBleedout = true
} tuning

struct
{




} file

void function Endorsement_SpeedScan_Init()
{
	Endorsement_SpeedScan_SetupTuning()

	RegisterSignal( ENDORSEMENT_SPEEDSCAN_SIGNAL )

	if ( tuning.selectPrimaryTarget )
	{
		RegisterNetworkedVariable( ENDORSEMENT_SPEEDSCAN_PRIMARY_TARGET_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_ENTITY )
	}






}

void function Endorsement_SpeedScan_SetupTuning()
{
	RegisterTuningStruct( "tuning", "endorsement_speed_scan_" )
	tuning.hudHighlightRange = tuning.hudHighlightRange * METERS_TO_INCHES
	tuning.hudHighlightRangeSqr = tuning.hudHighlightRange * tuning.hudHighlightRange
	tuning.minSpeedToScanSqr    = tuning.minSpeedToScan * tuning.minSpeedToScan
}

float function Endorsement_SpeedScan_GetHudHighlightDuration()
{
	return tuning.hudHighlightDuration
}

asset function Endorsement_SpeedScan_GetIcon()
{
	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( "speedscan" )
	return endorsementDefinition.endorsementIcon
}











































































































































































entity function Endorsement_SpeedScan_GetPrimaryTarget( entity player )
{
	return tuning.selectPrimaryTarget ? player.GetPlayerNetEnt( ENDORSEMENT_SPEEDSCAN_PRIMARY_TARGET_NETVAR ) : null
}








































































