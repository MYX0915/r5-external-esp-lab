global function Sh_BloodhoundTeaseBirds_Init

global function ServerCallback_SpawnedBirdSpot
global function ServerCallback_BirdTriggeredFlyaway
global function ServerCallback_ClearBirdSpots









global const string BLOODHOUND_TEASE_S29_PLAYLIST_VAR = "bloodhound_s29_tease_enabled"

const string BIRD_SPOT_SCRIPT_NAME = "bloodhound_tease_bird_spot"
const string BIRD_PARTICLE_NAME = $"P_birds_idle_to_scatter_5_cp"
const string BIRD_PARTICLE_NAME_REDUCED = $"P_birds_idle_to_scatter_cp"
const string SERVER_CALLBACK_SPAWNED_BIRD_SPOT = "ServerCallback_SpawnedBirdSpot"
const string SERVER_CALLBACK_CLEAR_BIRD_SPOT = "ServerCallback_ClearBirdSpots"
const string SERVER_CALLBACK_BIRD_TRIGGERED_FLYAWAY = "ServerCallback_BirdTriggeredFlyaway"
const string BLOODHOUND_TEASE_TUNING_STRUCT_PREFIX = "bloodhound_tease_birds_"
const string BIRD_AMBIENT_AUDIO = "Ravens_Gound_Stationary_Constant"
const string BIRD_FLYAWAY_AUDIO = "Ravens_Gound_FlyAway_Stinger"

struct
{
    float bird_spawn_chance = 0.5
    float bird_spawn_min_distance = 1000
    float bird_detection_radius = 500
    float bird_bullet_detection_radius = 100

	int bird_max_vo_playcount = 1

    float bird_los_look_vo_radius = 1000

    int max_bird_spots_per_frame = 10

    bool use_reduced_birds = false
} tuning











const array<vector> circlingBirdAudioPositions =  [
    < -7887.796875, -29759.308594, 3805.229248 >,
    < 19484.837891, 27398.574219, -262.205292 >,
    < 9518.864258, -22088.210938, 1814.815430 >,
    < 4564.936523, 28774.453125, 2371.617188 >
]


struct
{








        int activeBirdSpotHandle = -1

}file

void function Sh_BloodhoundTeaseBirds_Init()
{
    if ( !GetCurrentPlaylistVarBool( BLOODHOUND_TEASE_S29_PLAYLIST_VAR, false ) )
        return









        AddCallback_EntitiesDidLoad( EntitiesDidLoad )


    Remote_RegisterClientFunction ( SERVER_CALLBACK_SPAWNED_BIRD_SPOT, "vector", -FLT_MAX, FLT_MAX, 32 )
    Remote_RegisterClientFunction ( SERVER_CALLBACK_CLEAR_BIRD_SPOT )
    Remote_RegisterClientFunction ( SERVER_CALLBACK_BIRD_TRIGGERED_FLYAWAY, "vector", -FLT_MAX, FLT_MAX, 32 )
    RegisterTuningStruct( "tuning", BLOODHOUND_TEASE_TUNING_STRUCT_PREFIX )

    PrecacheParticleSystem( tuning.use_reduced_birds ? BIRD_PARTICLE_NAME_REDUCED : BIRD_PARTICLE_NAME )
}





























































































































































































































































































































void function EntitiesDidLoad()
{
    if ( GetMapName().find( "mp_rr_desertlands_hu" ) == -1 )
        return

    foreach ( vector audioPosition in circlingBirdAudioPositions )
    {
        EmitSoundAtPosition( TEAM_ANY, audioPosition, "Ravens_SkyFlock_Loop" )
    }
}

void function ServerCallback_SpawnedBirdSpot( vector position )
{
    int particleHandle = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( tuning.use_reduced_birds ? BIRD_PARTICLE_NAME_REDUCED : BIRD_PARTICLE_NAME ), position, <0,0,0> )

    if ( file.activeBirdSpotHandle > -1 && EffectDoesExist( file.activeBirdSpotHandle ) )
    {
        EffectSetControlPointVector( file.activeBirdSpotHandle, 6, <0.02, 0.02, 0.02> )
        thread BirdParticleCleanupThread( file.activeBirdSpotHandle )
        file.activeBirdSpotHandle = -1
    }

    file.activeBirdSpotHandle = particleHandle
    EffectSetControlPointVector( particleHandle, 6, <1200, 1200, 1200> )
}

void function ServerCallback_BirdTriggeredFlyaway( vector position )
{
    if ( file.activeBirdSpotHandle == -1 )
        return

    if ( EffectDoesExist( file.activeBirdSpotHandle ) )
    {
        EffectSetControlPointVector( file.activeBirdSpotHandle, 6, <0.02, 0.02, 0.02> )
        thread BirdParticleCleanupThread( file.activeBirdSpotHandle )
    }

    file.activeBirdSpotHandle = -1
}

void function BirdParticleCleanupThread( int particleHandle )
{
    wait  12.0 
    if ( EffectDoesExist( particleHandle ) )
    {
        EffectStop( particleHandle, true, false )
    }
}

void function ServerCallback_ClearBirdSpots()
{
    if ( file.activeBirdSpotHandle == -1 )
        return

    if ( EffectDoesExist( file.activeBirdSpotHandle ) )
    {
        printt( "Clearing Bloodhound Tease Bird Spot: " + file.activeBirdSpotHandle +  " for: " + GetLocalViewPlayer() )
        EffectStop( file.activeBirdSpotHandle, true, false )
    }

    file.activeBirdSpotHandle = -1
}



































































