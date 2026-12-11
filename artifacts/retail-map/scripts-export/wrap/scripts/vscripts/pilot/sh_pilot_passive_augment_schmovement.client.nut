
global function ShPassiveAugmentSchmovement_Init


global function ServerToClient_StartSchmovement
global function ServerToClient_EndSchmovement


const JET_DRIVE_LAUNCH_FX = $"P_sprw_passive_jet_burst"

struct
{
	float speedIncrease = 0.08
	bool fullSchmovementEnabled = true
	bool onlySpeedBoostEnabled = false
	bool doubleJumpSpreadEnabled = false

	float doubleJumpCooldownScalar = 0.6
	float doubleJumpCooldownScalar_Sparrow = 1.3
} tuning

struct
{
	bool initialized = false

		var doubleJumpRui

} file

void function ShPassiveAugmentSchmovement_Init()
{
	if ( file.initialized )
		return

	RegisterTuningStruct( "tuning", "augment_schmovement_" )

	RegisterSignal( "SchmovementEnded" )





	Remote_RegisterClientFunction( "ServerToClient_StartSchmovement")
	Remote_RegisterClientFunction( "ServerToClient_EndSchmovement")

	file.initialized = true
}
























































































































































































void function ServerToClient_StartSchmovement()
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	if ( !HasPlayerSettingMod( player, SPARROW_DOUBLE_JUMP_ENABLE_MOD ) )
	{
		CreateDoubleJumpRui( player )
	}
}

void function ServerToClient_EndSchmovement()
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	player.Signal( "SchmovementEnded" )
	DestroyPassiveRui( player )
}

void function CreateDoubleJumpRui( entity player )
{
	if ( file.doubleJumpRui == null )
	{
		
		file.doubleJumpRui = CreateCockpitRui( $"ui/ash_dash_meter.rpak", 32000 )

		RuiTrackFloat( file.doubleJumpRui, "bleedoutEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "bleedoutEndTime" ) )
		RuiTrackFloat( file.doubleJumpRui, "reviveEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "reviveEndTime" ) )
		RuiSetInt( file.doubleJumpRui, "numDashSegments", 1 )
		RuiSetFloat( file.doubleJumpRui, "barScaleFrac", 6 )
		RuiSetFloat( file.doubleJumpRui, "barHeightDisplacement", 25 )
	}

	thread DisplayDoubleJumpCounter( player )
}

void function DisplayDoubleJumpCounter( entity player )
{
	player.EndSignal( "SchmovementEnded", "OnDeath", "OnDestroy" )

	OnThreadEnd(
		function() : ( player )
		{
			if ( IsValid( player ) )
			{
				DestroyPassiveRui( player )
			}
		}
	)

	bool isVisible = true
	RuiSetVisible( file.doubleJumpRui, true )

	while( file.doubleJumpRui != null && IsValid( player ) )
	{
		if ( HasPlayerSettingMod( player, "pas_monarch_flight_jumps" ) ) 
		{
			if ( isVisible )
			{
				isVisible = false
				RuiSetVisible( file.doubleJumpRui, isVisible )
				RuiSetBool( file.doubleJumpRui, "isVisible", isVisible )
			}
			WaitFrame()
			continue
		}

		bool weaponsHolstered = HasHolsteredWeapons( player )

		if ( weaponsHolstered && !isVisible )
		{
			isVisible = true
			RuiSetVisible( file.doubleJumpRui, true )
		}
		else if ( !weaponsHolstered && isVisible )
		{
			isVisible = false
			RuiSetVisible( file.doubleJumpRui, false )
		}

		if ( weaponsHolstered )
		{
			float suitPower = player.GetSuitJumpPower()
			float suitPowerFrac = suitPower / 100

			if ( suitPowerFrac < 1 )
			{
				RuiSetBool( file.doubleJumpRui, "isVisible", true )
			}

			RuiSetFloat( file.doubleJumpRui, "dashFrac", suitPowerFrac )
		}

		WaitFrame()
	}
}

void function DestroyPassiveRui( entity player )
{
	if ( file.doubleJumpRui != null )
	{
		RuiDestroyIfAlive( file.doubleJumpRui )
		file.doubleJumpRui = null
	}
}


bool function HasHolsteredWeapons( entity player )
{
	if ( SURVIVAL_GetPrimaryWeapons( player ).len() < 1 )
		return true

	int meleeWeapon = WEAPON_INVENTORY_SLOT_PRIMARY_2
	entity weapon = player.GetActiveWeapon(0)
	if ( !IsValid( weapon ) )
		return true

	return weapon == player.GetNormalWeapon( meleeWeapon )
}

      