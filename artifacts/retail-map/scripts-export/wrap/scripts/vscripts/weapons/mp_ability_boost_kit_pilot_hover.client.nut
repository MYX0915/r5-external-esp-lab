
global function MpAbilityBoostKitPilotHover_Init

global function PilotHover_GetCooldownTotal


const string PVAR_PILOT_HOVER_COOLDOWN_SEC = "boost_kit_pilot_hover_cooldown_sec"


const string SIG_PILOT_HOVER_STOP = "PilotHoverStop"
const string SIG_PILOT_HOVER_STOP_VFX = "PilotHoverStopVFX"


global const string BOOST_KIT_PILOT_HOVER_NAME = BOOST_KIT_NAME + "_pilot_hover"
const string PILOT_HOVER_PLAYER_MOD = "pilot_hover"


const float PILOT_HOVER_COOLDOWN_SEC = 0.0


const asset VFX_PILOT_HOVER_JUMPKIT = $"P_Vantage_thrusters_prelaunch"

struct
{




		bool hoverHintActive = false

} file

void function MpAbilityBoostKitPilotHover_Init()
{
	PrecacheParticleSystem( VFX_PILOT_HOVER_JUMPKIT )





	RegisterSignal( SIG_PILOT_HOVER_STOP )
	AddCallback_OnPassiveChanged( ePassives.PAS_PILOT_HOVER, PilotHover_OnPassiveChanged )






}

float function PilotHover_GetCooldownTotal()
{
	return GetCurrentPlaylistVarFloat( PVAR_PILOT_HOVER_COOLDOWN_SEC, PILOT_HOVER_COOLDOWN_SEC )
}

void function PilotHover_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{
		
		
		int oldMaxHealth = player.GetMaxHealth()
		TakePlayerSettingsMods( player, [PILOT_HOVER_PLAYER_MOD], oldMaxHealth > 0 )
		player.Signal( SIG_PILOT_HOVER_STOP )
	}

	if ( nowHas )
	{
		GivePlayerSettingsMods( player, [PILOT_HOVER_PLAYER_MOD] )




			thread PilotHover_Hint_Thread( player )

	}
}

bool function PilotHover_TryActivate( entity player )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_PILOT_HOVER ) )
		return false

	if ( !BoostKit_TryActivate( player, PilotHover_GetCooldownTotal() ) )
		return false

	return true
}

























































bool function CanHover( entity player )
{
	if ( player.IsOnGround() )
		return false

	if ( player.IsZiplining() )
		return false

	if ( player.IsHovering() )
		return false

	if ( player.GetHoverMeter() <= 0.0 )
		return false

	entity mainHandWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
	if ( IsValid( mainHandWeapon ) )
	{
		if ( mainHandWeapon.GetWeaponSettingBool( eWeaponVar.zoom_effects ) )
			return true
		else
			return false
	}
	else
	{
		return false
	}

	return true
}


void function PilotHover_Hint_Thread( entity player )
{
	if ( !IsValid( player ) )
		return

	if ( !IsLocalViewPlayer( player ) )
		return

	if ( file.hoverHintActive )
		return

	player.Signal( SIG_PILOT_HOVER_STOP )
	EndSignal( player, "BleedOut_OnStartDying" )
	EndSignal( player, "OnDeath" )
	EndSignal( player, "OnDestroy" )
	EndSignal( player, SIG_PILOT_HOVER_STOP )

	file.hoverHintActive = true

	string[1] displayedHint = [""]

	OnThreadEnd(
		function() : (displayedHint)
		{
			if ( displayedHint[0] != "" )
				HidePlayerHint( displayedHint[0] )
			file.hoverHintActive = false
		}
	)

	while( true )
	{
		string hint

		if ( CanHover( player ) )
		{
			hint = "#SURVIVAL_PICKUP_BOOST_KIT_PILOT_HOVER_PLAYER_HINT"
		}
		else
		{
			hint = ""
		}

		if ( hint != displayedHint[0] )
		{
			if ( displayedHint[0] != "" )
			{
				HidePlayerHint( displayedHint[0] )
			}
			if ( hint != "" )
			{
				AddPlayerHint( 60.0, 0.0, $"", hint )
			}
			displayedHint[0] = hint
		}
		WaitFrame()
	}
}


      