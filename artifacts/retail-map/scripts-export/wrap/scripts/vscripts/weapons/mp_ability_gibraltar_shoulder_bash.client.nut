global function MpPassiveShoulderBash_Init
global function PassiveShoulderBash_OnPassiveChanged

const string GIBRALTAR_SHOULDER_BASH_AVAILABLE_NETVAR = "isShoulderBashAvailable"

struct
{
	table<entity, float> lastSprintPressTime
	table<entity, float> cooldownForBash
	EntitySet playersInBash


		var ShoulderBashRui

} file

struct
{
	float doubleTapSprintTime 	= 0.25
	float cooldownTime = 2.0
	float reactivateDelay = 0.4
	float momentumDelay = 2.0
	float minSprintSpeedFrac = 0.75



	float speedBoostAmount = 0.18
} tuning

void function MpPassiveShoulderBash_Init()
{
	RegisterTuningStruct( "tuning", "shoulder_bash_" )

	AddCallback_OnPassiveChanged( ePassives.PAS_SHOULDER_BASH, PassiveShoulderBash_OnPassiveChanged )
	RegisterNetworkedVariable( GIBRALTAR_SHOULDER_BASH_AVAILABLE_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_BOOL )


		AddCallback_CreatePlayerPassiveRui( CreateShoulderBashCooldownRui )
		AddCallback_DestroyPlayerPassiveRui( DestroyShoulderBashCooldownRui )

		RegisterSignal( "EndShoulderBashRui" )


	RegisterSignal( "EndShouldBashPassive" )
	RegisterSignal( "StopTrackingTimeForMaxSpeed" )
}

void function PassiveShoulderBash_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !IsAlive( player ) )
		return

	if ( nowHas )
	{



	}

	else if ( didHave )
	{





			player.Signal( "EndShoulderBashRui" )

	}
}

bool function CheckIsCurrentSpeedStateIsValid( entity player )
{
	if( !IsValid( player ) )
	{
		return false
	}

	float speed = Length2D( player.GetVelocity() )
	
	float minSpeed = player.GetPlayerSprintSpeed() * tuning.minSprintSpeedFrac * ( 1.0 - StatusEffect_GetSeverity( player, eStatusEffect.speed_boost ) )
	if ( speed < minSpeed )
		return false

	entity activeWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )

	if( IsValid( activeWeapon ) )
	{
		if ( activeWeapon == player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 ) )
		{
			return true
		}

		if( activeWeapon.GetWeaponSettingFloat( eWeaponVar.move_speed_modifier ) >= 1.15 )
		{
			return true
		}
	}

	return false
}


















































































void function CreateShoulderBashCooldownRui( entity player )
{
	entity viewPlayer = GetLocalViewPlayer()
	if ( player != viewPlayer )
		return

	if ( file.ShoulderBashRui != null )
		return

	if ( PlayerHasPassive( viewPlayer, ePassives.PAS_SHOULDER_BASH ) )
	{
		
		file.ShoulderBashRui = CreateCockpitRui( $"ui/shoulder_bash_rui.rpak" )
		RuiSetAsset( file.ShoulderBashRui, "buff0Icon", $"rui/hud/gametype_icons/survival/perk_assault_battle_surge" )
		RuiSetFloat2( file.ShoulderBashRui, "buff0IconScale", < 0.5, 0.5, 1.0 > )
		RuiSetResolutionToScreenSize( file.ShoulderBashRui )
		thread TrackShouldBashState( viewPlayer )
	}
}

void function DestroyShoulderBashCooldownRui( entity player )
{
	entity viewPlayer = GetLocalViewPlayer()
	if ( player != viewPlayer )
		return


	if ( !PlayerHasPassive( viewPlayer, ePassives.PAS_SHOULDER_BASH ) )
	{
		if ( file.ShoulderBashRui != null )
		{			
			RuiDestroyIfAlive( file.ShoulderBashRui )
			file.ShoulderBashRui = null
		}
	}
}

void function TrackShouldBashState( entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy", "EndShoulderBashRui" )


	bool firstTimeReachingMaxSpeed = false

	while( true )
	{
		if( file.ShoulderBashRui != null )
		{
			bool isAvailable = player.GetPlayerNetBool( GIBRALTAR_SHOULDER_BASH_AVAILABLE_NETVAR )

			if( CheckIsCurrentSpeedStateIsValid( player ) )
			{
				if( !firstTimeReachingMaxSpeed )
				{
					firstTimeReachingMaxSpeed = true
					RuiSetFloat( file.ShoulderBashRui, "buff0StartTime", Time() )
					RuiSetFloat( file.ShoulderBashRui, "buff0EffectDuration", tuning.cooldownTime )
					RuiSetBool( file.ShoulderBashRui, "isVisible", true )
					HudBuffQueue_QueueBuff( "GIB_SHOULDER_BASH", file.ShoulderBashRui, eHudBuffQueuePriority.MEDIUM )
				}

				if( isAvailable )
				{
					RuiSetFloat( file.ShoulderBashRui, "buff0StartTime", 0 )
					RuiSetFloat( file.ShoulderBashRui, "buff0EffectDuration",0 )
					RuiSetBool( file.ShoulderBashRui, "isAvailable", true )					
				}
			}
			else
			{
				if ( firstTimeReachingMaxSpeed )
					HudBuffQueue_RemoveBuff( "GIB_SHOULDER_BASH" )
				firstTimeReachingMaxSpeed = false
				RuiSetBool( file.ShoulderBashRui, "isVisible", false )
				RuiSetBool( file.ShoulderBashRui, "isAvailable", false )				
			}
		}

		WaitFrame()
	}
}

