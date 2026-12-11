global function Passive_SmokeCover_Init


const string SIG_SMOKE_COVER_ON_EXIT_TRIGGER_CYLINDER													= "SmokeCover_OnExitTrigger"


const float SMOKE_COVER_DURATION																		= 30.0
const float SMOKE_COVER_DISPERSAL_TIME																	= 3.0
const float SMOKE_COVER_INNER_RADIUS																	= 320.0
const float SMOKE_COVER_OUTER_RADIUS																	= 350.0
const float SMOKE_COVER_SHIELD_REGEN_START_DELAY														= 2.0
const float SMOKE_COVER_SHIELD_REGEN_RATE																= 4.16


const asset VFX_SMOKE_COVER_SMOKESCREEN																	= $"P_smokescreen_FD"


const string SFX_SMOKE_COVER_DEPLOY_1P																	= "bangalore_smoke_screen_3p"
const string SFX_SMOKE_COVER_DEPLOY_3P																	= "bangalore_smoke_screen_3p"
const string SFX_SMOKE_COVER_STOP_1P																	= "bangalore_smoke_screen_stop_3p"
const string SFX_SMOKE_COVER_STOP_3P																	= "bangalore_smoke_screen_stop_3p"
const string SFX_SMOKE_COVER_EXPLOSION_3P																= "bangalore_smoke_grenade_explosion_3p"

struct SmokeCoverSettings
{
	float										smokeCoverValidTriggerTime								= 0.0
}

struct
{
	table<entity, SmokeCoverSettings>			playerToSmokeCoverSettings
} file

void function Passive_SmokeCover_Init()
{
	
	PrecacheParticleSystem( VFX_SMOKE_COVER_SMOKESCREEN )

	
	RegisterSignal( SIG_SMOKE_COVER_ON_EXIT_TRIGGER_CYLINDER )







}































































































































































































