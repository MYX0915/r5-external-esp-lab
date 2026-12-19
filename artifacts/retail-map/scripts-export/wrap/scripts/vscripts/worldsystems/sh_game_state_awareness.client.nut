global function GameStateAwareness_IsEnabled
global function GameStateAwareness_Init





const string GAMESTATEAWARENESS_VOICELINE_SETTING_NETVAR = "gameStateAwareness_voicelineSetting"

const string CR_FULL_SHIELDS = "CR_ShieldsFull"
const string CR_FULL_HEALTH = "CR_HealthFull"

struct{







	table< entity, int >	playerVoiceLineSettings
}file

global enum gameStateAwarenessVoiceLineSetting
{
	NO_VO,
	LIMITED_VO,
	FULL_VO,
	COUNT
}

bool function GameStateAwareness_IsEnabled()
{
	return GetCurrentPlaylistVarBool( "game_state_awareness_enabled", true )
}

bool function GameStateAwareness_IsLowAmmoEnabled()
{
	return GetCurrentPlaylistVarBool( "game_state_awareness_lowammo_enabled", true )
}

bool function GameStateAwareness_IsLowHealthEnabled()
{
	return GetCurrentPlaylistVarBool( "game_state_awareness_lowhealth_enabled", true )
}

bool function GameStateAwareness_IsLowShieldEnabled()
{
	return GetCurrentPlaylistVarBool( "game_state_awareness_lowshield_enabled", true )
}

bool function GameStateAwareness_ShouldPlayOnNoAmmo()
{
	return GetCurrentPlaylistVarBool( "game_state_awareness_shouldplayonnoammo", true )
}

float function GameStateAwareness_LowAmmoDebounceTime()
{
	return GetCurrentPlaylistVarFloat( "game_state_awareness_lowammo_debounce", 35.0 ) 
}

float function GameStateAwareness_LowHealthDebounceTime()
{
	return GetCurrentPlaylistVarFloat( "game_state_awareness_lowhealth_debounce", 25.0 ) 
}

float function GameStateAwareness_LowShieldDebounceTime()
{
	return GetCurrentPlaylistVarFloat( "game_state_awareness_lowshield_debounce", 25.0 ) 
}

float function GameStateAwareness_LowHealthPercentage()
{
	return GetCurrentPlaylistVarFloat( "game_state_awareness_lowhealth_percentage", 0.75 )
}

float function GameStateAwareness_LowShieldPercentage()
{
	return GetCurrentPlaylistVarFloat( "game_state_awareness_lowshield_percentage", 0.55 )
}

int function GameStateAwareness_AmmoStackFraction()
{
	return GetCurrentPlaylistVarInt( "game_state_awareness_ammostackfrac", 3 )
}

float function GameStateAwareness_LimitedVOAmmoDebounceAddition()
{
	return GetCurrentPlaylistVarFloat( "game_state_awareness_limitedVO_ammo_debounce", 120.0 )
}

void function GameStateAwareness_Init()
{
	if ( !GameStateAwareness_IsEnabled() )
		return











}


























































































































































































































































































































































