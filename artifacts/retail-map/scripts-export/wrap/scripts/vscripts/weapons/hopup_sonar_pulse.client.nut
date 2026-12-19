
global function HopupSonarPulse_Init
global function HopupSonarPulse_OnProjectilePlantSuccessful


global const string HOPUP_SONAR_PULSE_MOD = "hopup_sonar_pulse"

const float VAR_SONAR_ACTIVE_TIME = 8.0
const float VAR_SONAR_RADIUS = 240.0
const string SFX_PULSEBLADE_ACTIVE_1P = "pilot_pulseblade_sonar_pulse_1p"
const string SFX_PULSEBLADE_ACTIVE_3P = "pilot_pulseblade_sonar_pulse_3p"

struct
{
	float radius = VAR_SONAR_RADIUS
	float activeTime = VAR_SONAR_ACTIVE_TIME
} tuning

void function HopupSonarPulse_Init()
{
	HopupSonarPulse_InitTunings()
}

void function HopupSonarPulse_InitTunings()
{
	tuning.radius   		= GetCurrentPlaylistVarFloat( "hopup_sonar_pulse_radius", tuning.radius )
	tuning.activeTime   	= GetCurrentPlaylistVarFloat( "hopup_sonar_pulse_active_time", tuning.activeTime )
}

void function HopupSonarPulse_OnProjectilePlantSuccessful( entity projectile, string weaponClassName )
{
	if ( !projectile.HasWeaponMod( HOPUP_SONAR_PULSE_MOD ) )
		return





















	ServerCallback_SonarPulseFromPosition( projectile.GetOrigin(), tuning.radius, 1, 0.0, 1.0, false )

}
      