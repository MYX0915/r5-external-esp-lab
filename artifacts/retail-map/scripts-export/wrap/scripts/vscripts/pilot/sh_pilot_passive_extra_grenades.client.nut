global function Passive_ExtraGrenades_Init
global function Passive_ExtraGrenades_Count

struct
{
	int extraCount = 1
} tuning

void function Passive_ExtraGrenades_Init()
{
	Passive_MoveShieldRegen_SetupTuning()
}

void function Passive_MoveShieldRegen_SetupTuning()
{
	tuning.extraCount = GetCurrentPlaylistVarInt( "passive_extra_grenades_count", tuning.extraCount )
}

int function Passive_ExtraGrenades_Count()
{
	return tuning.extraCount
}
