global function PassiveSoftLandingsPathfinder_Init





global const string SOFTLANDING_PATHFINDER_SOUND_START 	= "Pathfinder_Passive_SoftLanding_1P"




const asset SOFTLANDING_SCREEN_FX 		= $"P_soft_landing_1p"



const string SOFTLANDING_STOP_ABILITY_SIGNAL = "passive_softLandings_stop_ability"


const string SOFTLANDING_STOP_CC_SIGNAL = "PassiveSoftLandings_StopColorCorrection"
const string GLIDE_UPGRADE_STOP_SIGNAL = "SoftLandings_GlideStop"



const string HORIZON_AIR_CONTROL_MOD = "horizon_air_control_passive"

const bool PASSIVE_SOFTLANDINGS_DEBUG = false








struct
{
	float effectDuration = 1.0
	float zVelocityThreshold = -800
} tuning

struct
{





		int colorCorrection
		int ScreenFxId

} file


void function PassiveSoftLandingsPathfinder_Init()
{
	RegisterTuningStruct( "tuning", "pathfinder_softlanding_" )

	RegisterSignal( SOFTLANDING_STOP_ABILITY_SIGNAL )

	AddCallback_OnPassiveChanged( ePassives.PAS_PAS_UPGRADE_THREE, PassiveSoftLandings_OnPassiveChanged )


		file.ScreenFxId = PrecacheParticleSystem( SOFTLANDING_SCREEN_FX )

		RegisterSignal( SOFTLANDING_STOP_CC_SIGNAL )

		file.colorCorrection = ColorCorrection_Register( "materials/correction/soft_landing_passive.raw_hdr" )

}
void function PassiveSoftLandings_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_PATHFINDER ) )
		return

	if ( didHave )
	{
		player.Signal( SOFTLANDING_STOP_ABILITY_SIGNAL )

		if ( HasPlayerSettingMod( player, HORIZON_AIR_CONTROL_MOD ) )
		{
			TakePlayerSettingsMods( player, [ HORIZON_AIR_CONTROL_MOD ] )
		}
	}
	else
	{
		thread PassiveSoftLandings_HardLandingThread( player )

		if ( !HasPlayerSettingMod( player, HORIZON_AIR_CONTROL_MOD ) )
		{
			GivePlayerSettingsMods( player, [ HORIZON_AIR_CONTROL_MOD ] )
		}
	}
}

void function PassiveSoftLandings_HardLandingThread( entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy", SOFTLANDING_STOP_ABILITY_SIGNAL )

	OnThreadEnd(
		function() : ( player )
		{
#if PASSIVE_SOFTLANDINGS_DEBUG
				printt("PassiveSoftLandings_HardLandingThread ENDED" )
#endif
		}
	)

	bool wasInAir       = false
	float minVelocityZ  = 0.0
	while ( true )
	{
		if ( player.IsZiplining() )
		{
#if PASSIVE_SOFTLANDINGS_DEBUG
				printt( "HORIZON ON ZIPLINE" )
#endif

			minVelocityZ = 0.0
			wasInAir = false
		}
		else if ( player.IsOnGround() )
		{
			if ( wasInAir )
			{
				if ( HasPlayerMovementEventCallback( player, ePlayerMovementEvents.TOUCH_GROUND, PathfinderSoftLanding_OnTouchGround ) )
				{
					RemovePlayerMovementEventCallback( player, ePlayerMovementEvents.TOUCH_GROUND, PathfinderSoftLanding_OnTouchGround )
				}
				minVelocityZ = 0.0
				wasInAir = false
			}
		}
		else
		{
			wasInAir = true
			if (  player.GetVelocity().z < minVelocityZ )
			{
				minVelocityZ = player.GetVelocity().z

				if( minVelocityZ <= tuning.zVelocityThreshold )
				{
					if ( !HasPlayerMovementEventCallback( player, ePlayerMovementEvents.TOUCH_GROUND, PathfinderSoftLanding_OnTouchGround ) )
					{
						AddPlayerMovementEventCallback( player, ePlayerMovementEvents.TOUCH_GROUND, PathfinderSoftLanding_OnTouchGround )
					}
				}
			}
#if PASSIVE_SOFTLANDINGS_DEBUG
				printt( "HORIZON IN AIR " + minVelocityZ )
#endif
		}
		WaitFrame()
	}


}

void function PassiveSoftLandings_Start( entity player )
{
	if ( IsValid( player ) )
	{

			EmitSoundOnEntity( player, SOFTLANDING_PATHFINDER_SOUND_START )
			ScreenFlash( 1.6, 1.6, 1.6, 0.15, 0.6 )
			ClientScreenShake( 2, 100, 0.15, ZERO_VECTOR )
			int fxHandle = StartParticleEffectOnEntityWithPos( player, file.ScreenFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID, player.EyePosition(), <0, 0, 0> )
			EffectSetIsWithCockpit( fxHandle, true )




	}
}

void function PathfinderSoftLanding_OnTouchGround( entity player )
{
	if ( HasPlayerSettingMod( player, HORIZON_AIR_CONTROL_MOD ) && PlayerHasPassive( player, ePassives.PAS_PATHFINDER ) )
	{
		PassiveSoftLandings_Start( player )
	}
}