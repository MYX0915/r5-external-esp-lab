global function CryptoIntroCameraTease_Init

const string INFO_HUMAN_PROXY_EDITOR_CLASS_NAME  = "info_human_proxy"

const string CRYPTO_INTRO_CAMERA_TEASE_SCRIPT_NAME = "crypto_intro_camera_tease"
const string CRYPTO_INTRO_CAMERA_TEASE_CLIENT_SCRIPT_NAME = "crypto_intro_camera_tease_client"
const string CRYPTO_INTRO_CAMERA_TEASE_ENABLED_PLAYLIST_VAR = "crypto_intro_camera_tease_enabled"
const string CRYPTO_INTRO_CAMERA_TEASE_CHANCE_PLAYLIST_VAR = "crypto_intro_camera_tease_chance"
const string CRYPTO_INTRO_CAMERA_TEASE_FORCE_PLAYLIST_VAR = "crypto_intro_camera_tease_force"
const float CRYPTO_INTRO_CAMERA_TEASE_FOV = 45.0
const string WAYPOINT_CRYPTO_INTRO_CAMERA_TEASE_NAME = "crypto_tease_waypoint"
const int WAYPOINT_CRYPTO_INTRO_CAMERA_TEASE_TIME_INDEX = 0

const asset CRYPTO_MODEL = $"mdl/Humans/class/medium/pilot_medium_crypto.rmdl"
const asset SCREWDRIVER_MODEL = $"mdl/props/screwdriverMrig_02/screwdriverMrig_02.rmdl"

const string CRYPTO_INTRO_CAMERA_TEASE_LIGHT_KEY = "crypto_key_light"
const string CRYPTO_INTRO_CAMERA_TEASE_LIGHT_FILL = "crypto_fill_light"
const string CRYPTO_INTRO_CAMERA_TEASE_LIGHT_RIM = "crypto_rim_light"

struct
{










    entity clientEnt
    entity lightFill
    entity lightKey
    entity lightRim


    entity waypoint

} file

void function CryptoIntroCameraTease_Init()
{
    if ( !GetCurrentPlaylistVarBool( CRYPTO_INTRO_CAMERA_TEASE_ENABLED_PLAYLIST_VAR, false ) )
        return

    if ( GetMapName() != "mp_rr_desertlands_mu5" )
        return



































    AddCallback_ClientOnPlayerConnectionStateChanged( CryptoIntroCamerTease_OnPlayerConnectionStateChanged )
    AddCallback_OnGameStateChanged( CryptoIntroCamerTease_OnGameStateChanged )
	AddCreateCallback( "prop_dynamic", OnClientEntSpawned )

    Waypoints_RegisterCustomType( WAYPOINT_CRYPTO_INTRO_CAMERA_TEASE_NAME, CryptoIntroCamerTease_Waypt_CL_OnCreated )


}





















































































































void function OnClientEntSpawned( entity ent )
{
    if ( ent.GetScriptName() != CRYPTO_INTRO_CAMERA_TEASE_CLIENT_SCRIPT_NAME )
        return

    file.clientEnt = ent
}

void function CryptoIntroCamerTease_OnPlayerConnectionStateChanged( entity player )
{
    if ( IsValid( player ) && player == GetLocalClientPlayer() && player.IsConnectionActive() )
	{
		if ( !IsValid( file.clientEnt ) || !IsValid( file.waypoint ))
            return

        float time = Time() - file.waypoint.GetWaypointFloat( WAYPOINT_CRYPTO_INTRO_CAMERA_TEASE_TIME_INDEX )
        EmitSoundOnEntityWithSeek( file.clientEnt, "Crypto_Tease_MatchIntro_S30_1", time )
	}

   file.lightFill = GetEntByScriptName( CRYPTO_INTRO_CAMERA_TEASE_LIGHT_FILL )
    if ( file.lightFill )
    {       
        file.lightFill.SetTweakLightRealtimeShadows( true )
        file.lightFill.SetTweakLightUpdateShadowsEveryFrame( true )
    }
    file.lightKey = GetEntByScriptName( CRYPTO_INTRO_CAMERA_TEASE_LIGHT_KEY )
    if ( file.lightKey )
    {
        file.lightKey.SetTweakLightRealtimeShadows( true )
        file.lightKey.SetTweakLightUpdateShadowsEveryFrame( true )
    }
    file.lightRim = GetEntByScriptName( CRYPTO_INTRO_CAMERA_TEASE_LIGHT_RIM )
    if ( file.lightRim )
    {
        file.lightRim.SetTweakLightRealtimeShadows( true )
        file.lightRim.SetTweakLightUpdateShadowsEveryFrame( true )
    }
}

void function CryptoIntroCamerTease_OnGameStateChanged( int newState )
{
    if ( newState == eGameState.Playing )
    {
        if ( file.lightFill ) 
        {
            file.lightFill.SetTweakLightUpdateShadowsEveryFrame( false )
            file.lightFill.SetTweakLightBrightness( 0 )
        }
        if ( file.lightKey )
        {
            file.lightKey.SetTweakLightUpdateShadowsEveryFrame( false )
            file.lightKey.SetTweakLightBrightness( 0 )
        }
        if ( file.lightRim )
        {
            file.lightRim.SetTweakLightUpdateShadowsEveryFrame( false )
            file.lightRim.SetTweakLightBrightness( 0 )
        }
    }
}

void function CryptoIntroCamerTease_Waypt_CL_OnCreated( entity wp )
{
    if ( !IsValid( wp ) )
        return

    if ( wp.GetWaypointCustomType() != WAYPOINT_CRYPTO_INTRO_CAMERA_TEASE_NAME )
        return

    file.waypoint = wp
}


