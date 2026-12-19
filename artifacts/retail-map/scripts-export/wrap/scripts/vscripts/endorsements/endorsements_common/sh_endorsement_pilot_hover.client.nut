


global function Endorsement_PilotHover_Init
global function Endorsement_PilotHover_AddWeaponRefToExclusionList
global function Endorsement_PilotHover_RemoveWeaponRefToExclusionList


global function ServerToClient_Endorsement_PilotHover_StartHoverHintThread







const string PVAR_PILOT_HOVER_COOLDOWN_SEC = "passive_pilot_hover_cooldown_sec"


const string SIG_PILOT_HOVER_STOP = "PilotHoverStop"
const string SIG_PILOT_HOVER_STOP_VFX = "PilotHoverStopVFX"


const string PILOT_HOVER_PLAYER_MOD = "pilot_hover"


const float PILOT_HOVER_COOLDOWN_SEC = 0.0


const asset VFX_PILOT_HOVER_JUMPKIT = $"P_Vantage_thrusters_prelaunch"

struct
{

		bool hoverHintActive = false


	array<string> excludedWeaponRefs = []
} file

void function Endorsement_PilotHover_Init()
{
	PrecacheParticleSystem( VFX_PILOT_HOVER_JUMPKIT )






	RegisterSignal( SIG_PILOT_HOVER_STOP )
	AddCallback_OnPassiveChanged( ePassives.PAS_ENDORSEMENT_PILOT_HOVER, Endorsement_PilotHover_OnPassiveChanged )
	AddCallback_OnPlayerWeaponSwitched( Endorsement_PilotHover_CheckWeaponExclusion )

	Remote_RegisterClientFunction( "ServerToClient_Endorsement_PilotHover_StartHoverHintThread", "entity" )
}

void function Endorsement_PilotHover_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( didHave )
	{
		
		
		if ( HasPlayerSettingMod( player, PILOT_HOVER_PLAYER_MOD ) )
		{
			int oldMaxHealth = player.GetMaxHealth()
			TakePlayerSettingsMods( player, [PILOT_HOVER_PLAYER_MOD], oldMaxHealth > 0 )
		}

		player.Signal( SIG_PILOT_HOVER_STOP )
	}

	if ( nowHas )
	{
		if ( !HasPlayerSettingMod( player, PILOT_HOVER_PLAYER_MOD ) )
		{
			entity mainHandWeapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
			if ( !( IsValid( mainHandWeapon ) && Endorsement_PilotHover_IsWeaponExcludedFromHover( mainHandWeapon ) ) )
			{
				GivePlayerSettingsMods( player, [PILOT_HOVER_PLAYER_MOD] )
			}
		}





			thread Endorsement_PilotHover_Hint_Thread( player )

	}
}









































































bool function Endorsement_PilotHover_CanHover( entity player )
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
		if ( Endorsement_PilotHover_IsWeaponExcludedFromHover( mainHandWeapon ) )
			return false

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

void function Endorsement_PilotHover_AddWeaponRefToExclusionList( string weaponRef )
{
	if ( !file.excludedWeaponRefs.contains( weaponRef ) )
	{
		file.excludedWeaponRefs.append( weaponRef )
	}
}

void function Endorsement_PilotHover_RemoveWeaponRefToExclusionList( string weaponRef )
{
	if ( file.excludedWeaponRefs.contains( weaponRef ) )
	{
		file.excludedWeaponRefs.fastremovebyvalue( weaponRef )
	}
}

bool function Endorsement_PilotHover_IsWeaponExcludedFromHover( entity weapon )
{
	LootData weaponData = SURVIVAL_GetLootDataFromWeapon( weapon )
	return file.excludedWeaponRefs.contains( weaponData.ref )
}

void function Endorsement_PilotHover_CheckWeaponExclusion( entity player, entity activedWeapon, entity previousActiveWeapon )
{
	if ( !player.HasPassive( ePassives.PAS_ENDORSEMENT_PILOT_HOVER ) )
		return

	if ( Endorsement_PilotHover_IsWeaponExcludedFromHover( activedWeapon ) && HasPlayerSettingMod( player, PILOT_HOVER_PLAYER_MOD ) )
	{
		int oldMaxHealth = player.GetMaxHealth()
		TakePlayerSettingsMods( player, [PILOT_HOVER_PLAYER_MOD], oldMaxHealth > 0 )
		player.Signal( SIG_PILOT_HOVER_STOP )
	}
	else if ( !HasPlayerSettingMod( player, PILOT_HOVER_PLAYER_MOD ) )
	{
		GivePlayerSettingsMods( player, [PILOT_HOVER_PLAYER_MOD] )

			thread Endorsement_PilotHover_Hint_Thread( player )

	}
}

void function Endorsement_PilotHover_SetHoverActivationEnabled( entity player, bool enabled )
{
	if ( !player.HasPassive( ePassives.PAS_ENDORSEMENT_PILOT_HOVER ) )
		return

	if ( !enabled && HasPlayerSettingMod( player, PILOT_HOVER_PLAYER_MOD ) )
	{
		int oldMaxHealth = player.GetMaxHealth()
		TakePlayerSettingsMods( player, [PILOT_HOVER_PLAYER_MOD], oldMaxHealth > 0 )
		player.Signal( SIG_PILOT_HOVER_STOP )
	}
	else if ( !HasPlayerSettingMod( player, PILOT_HOVER_PLAYER_MOD ) )
	{
		GivePlayerSettingsMods( player, [PILOT_HOVER_PLAYER_MOD] )
	}
}



void function ServerToClient_Endorsement_PilotHover_StartHoverHintThread( entity player )
{
	thread Endorsement_PilotHover_Hint_Thread( player )
}

void function Endorsement_PilotHover_Hint_Thread( entity player )
{
	AssertIsNewThread()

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
		function() : (displayedHint, player )
		{
			if ( displayedHint[0] != "" )
				HidePlayerHint( displayedHint[0] )
			file.hoverHintActive = false

			Endorsements_UpdateLocalPlayerEndorsementProgressByPassiveID( player, ePassives.PAS_ENDORSEMENT_PILOT_HOVER, eEndorsementConveyanceFlags.UNIT_FRAME, -1.0 )
		}
	)

	while( true )
	{
		string hint

		if ( Endorsement_PilotHover_CanHover( player ) )
		{
			bool shouldHideHint = false






				if( GetGameState() >= eGameState.WinnerDetermined )
				{
					shouldHideHint = true
				}

			if( shouldHideHint )
			{
				hint = ""
			}
			else
			{
				hint = "#ENDORSEMENT_PILOT_HOVER_PLAYER_HINT"
			}
		}
		else
		{
			hint = ""
		}

		Endorsements_UpdateLocalPlayerEndorsementProgressByPassiveID( player, ePassives.PAS_ENDORSEMENT_PILOT_HOVER, eEndorsementConveyanceFlags.UNIT_FRAME, player.GetHoverMeter() / 1.8 ) 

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

