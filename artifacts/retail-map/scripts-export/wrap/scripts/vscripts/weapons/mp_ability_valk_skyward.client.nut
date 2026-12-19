global function MpAbilityValkSkyward_Init
global function OnWeaponAttemptOffhandSwitch_ability_valk_skyward
global function OnWeaponPrimaryAttack_ability_valk_skyward
global function OnWeaponActivate_ability_valk_skyward
global function OnWeaponDeactivate_ability_valk_skyward

global function ValkUlt_CanPlayerFireTacDuringSkydive


global function ServerToClient_PlayPleaseWaitSound
global function UpdateValkFlightRui
global function DestroyValkLaunchRui
global function ServerToClient_ValkUltCanceled
global function ServerToClient_SetSkydiveAfterUlt
global function ServerToClient_RemoveFromPlayersWaiting
global function ClientCodeCallback_OnSkywardLaunchStateChanged
global function AddCallback_OnSkywardLaunchStateChanged


global function ValkUlt_Canceled_ClearOffhand

global function ValkUlt_AllyCancel

global function GetValkUltMaxHeight

global function CodeCallback_PlayerSkywardDeployBegin
global function CodeCallback_PlayerSkywardLaunchBegin
global function CodeCallback_PlayerSkywardLaunchEnd

const asset SKYWARD_JUMPJETS_FRIENDLY = $"P_valk_jet_fly_ON"
const asset SKYWARD_JUMPJETS_ENEMY = $"P_valk_jet_fly_ON"
const asset SKYWARD_AFTERBURNER_FX = $"P_valk_launch_eng"
const asset SKYWARD_RADIUS_FX = $"P_radius_marker"


const string SKYWARD_PROXY_SCRIPT_NAME = "valk_ult_proxy"

const asset VALK_SKYWARD_USE_MODEL = $"mdl/humans_r5/pilots_r5/pilot_valkyrie/invisible_prop.rmdl"

const array<vector> attachPositions = [<-10, -50, -40>, <-10, 50, -40>, <-50, 25, -60>, <-20, -50, -60>]

struct LaunchSettings
{
	float totalUpTime
	float slowUpTime
	float fastUpTime
	float totalUpDistance
	float slowUpDistance
}

struct
{

		var countdownRui
		var launchRui
		var flightRui
		array< void functionref( entity, bool ) > onSkywardLaunchStateChangedCallbacks

	float ultStartTime
	table<entity, bool> isInLaunchingState
	table<entity, float> valkUltDebounce

	table<entity, bool>	playerToFinishedLaunchSuccessfully











} file


enum eSkydiveFiringMode
{
	None,
	OnlyFromValkUlt,
	ExceptFromPlane,
	Always
}

struct Tuning
{
	int allowedToFireTacDuringUltMode = eSkydiveFiringMode.ExceptFromPlane

	float launchTime = 5.0
	float transitionTime = 1.2
	float transitionSpeedScale = 0.5

	float launchHeightScaleUpgraded = 1.15

	float waitTimeBeforeLaunch = 1.5
	float slowTime = 1.33
	float refundAmount = 0.8
	float maxHeight = 4500.0

	float launchTimeUpgraded = 3.0
	float slowTimeUpgraded = 0.6
	float transitionTimeUpgraded = 0.6
	float fastLaunchHeightScale = 1.0

	float allyUseDebounceTime = 1.0
	float valkUseDebounceTime = 0.75
}
Tuning tuning

void function MpAbilityValkSkyward_Init()
{
	SetupTuning()

	PrecacheParticleSystem( SKYWARD_JUMPJETS_FRIENDLY )
	PrecacheParticleSystem( SKYWARD_JUMPJETS_ENEMY )
	PrecacheParticleSystem( SKYWARD_AFTERBURNER_FX )
	PrecacheParticleSystem( SKYWARD_RADIUS_FX )
	PrecacheParticleSystem( $"P_valk_launch_engage" )
	PrecacheParticleSystem( $"P_valk_launch_eng" )

	PrecacheModel( VALK_SKYWARD_USE_MODEL )
	PrecacheScriptString( SKYWARD_PROXY_SCRIPT_NAME )

	PrecacheMaterial( $"models/cable/valk_team_cable" )

	RegisterSignal( "OnSkywardLaunched" )
	RegisterSignal( "OnSkywardCanceled" )
	RegisterSignal( "OnSkywardDone" )
	RegisterSignal( "AllyCanceledSkyward" )
	RegisterSignal( "ValkUltAllyLaunchFinished" )
	RegisterSignal( "OnSkywardInterrupted" )
	RegisterSignal( "OnSkywardAllyUse" )
	RegisterSignal( "HideSkydiveTacHint" )

	
	RegisterSignal( "OnSkywardDeployStateEnd" )

	Remote_RegisterClientFunction( "ServerToClient_PlayPleaseWaitSound", "entity" )
	Remote_RegisterClientFunction( "ServerToClient_ValkUltCanceled", "entity" )
	Remote_RegisterClientFunction( "ServerToClient_SetSkydiveAfterUlt", "entity", "bool" )
	Remote_RegisterClientFunction( "ServerToClient_RemoveFromPlayersWaiting", "entity", "entity" )









		StatusEffect_RegisterEnabledCallback( eStatusEffect.skyward_embark, ValkUlt_ShowEmbarkUI )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.skyward_embark, ValkUlt_DestroyEmbarkUI )
		AddCreateCallback( "prop_script", OnPropScriptCreated )
		AddCallback_PlayerClassChanged( OnLocalPlayerClassChanged, true )
		AddOnSpectatorTargetChangedCallback( OnSpectatorTargetChanged )


	AddCallback_GameStateEnter( eGameState.Resolution, ValkUlt_EnterGameStateResolution)
}

void function SetupTuning()
{
	Tuning defaultTuning

	tuning.launchTime = GetCurrentPlaylistVarFloat( "valk_ult_launchTime", defaultTuning.launchTime )
	tuning.transitionTime = GetCurrentPlaylistVarFloat( "valk_ult_transitionTime", defaultTuning.transitionTime )
	tuning.transitionSpeedScale = GetCurrentPlaylistVarFloat( "valk_ult_transitionSpeedScale", defaultTuning.transitionSpeedScale )

	tuning.waitTimeBeforeLaunch = GetCurrentPlaylistVarFloat( "valk_ult_waitTimeBeforeLaunch", defaultTuning.waitTimeBeforeLaunch )
	tuning.slowTime = GetCurrentPlaylistVarFloat( "valk_ult_slowTime", defaultTuning.slowTime )
	tuning.refundAmount = GetCurrentPlaylistVarFloat( "valk_ult_cancel_refund_amount", defaultTuning.refundAmount )
	tuning.maxHeight = GetCurrentPlaylistVarFloat( "valk_ult_up_distance", defaultTuning.maxHeight )
	tuning.launchHeightScaleUpgraded = GetCurrentPlaylistVarFloat( "valk_ult_launchHeightScaleUpgraded", defaultTuning.launchHeightScaleUpgraded )

	tuning.launchTimeUpgraded = GetCurrentPlaylistVarFloat( "valk_ult_launchTimeUpgraded", defaultTuning.launchTimeUpgraded )
	tuning.slowTimeUpgraded = GetCurrentPlaylistVarFloat( "valk_ult_slowTimeUpgraded", defaultTuning.slowTimeUpgraded )
	tuning.transitionTimeUpgraded = GetCurrentPlaylistVarFloat( "valk_ult_transitionTimeUpgraded", defaultTuning.transitionTimeUpgraded )
	tuning.fastLaunchHeightScale = GetCurrentPlaylistVarFloat( "valk_ult_fastLaunchHeightScale", defaultTuning.fastLaunchHeightScale )

	tuning.allowedToFireTacDuringUltMode = GetCurrentPlaylistVarInt( "valk_ult_allowedToFireTacDuringUltMode", defaultTuning.allowedToFireTacDuringUltMode )

	tuning.allyUseDebounceTime = GetCurrentPlaylistVarFloat( "valk_ult_allyUseDebounceTime", defaultTuning.allyUseDebounceTime )
	tuning.valkUseDebounceTime = GetCurrentPlaylistVarFloat( "valk_ult_valkUseDebounceTime", defaultTuning.valkUseDebounceTime )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________Callbacks___________________________(){}
#endif
void function OnSpectatorTargetChanged( entity player, entity prevTarget, entity newTarget )
{
	if ( player.GetTeam() != TEAM_SPECTATOR )
		return

	if ( IsValid( newTarget ) && PlayerHasPassive( newTarget, ePassives.PAS_VALK ) )
	{
		bool isPlayerInAir = newTarget.Player_IsSkydiving() || StatusEffect_HasSeverity( newTarget, eStatusEffect.skyward_embark )
		UpdateValkFlightRui( newTarget, isPlayerInAir )
	}
	else if ( IsValid( prevTarget ) && PlayerHasPassive( prevTarget, ePassives.PAS_VALK ) )
	{
		UpdateValkFlightRui( newTarget, false );
	}
}



void function OnLocalPlayerClassChanged( entity player )
{
	
	if ( !player.Player_IsSkydiving() )
		UpdateValkFlightRui( player, false )
}































void function OnPostTakeDamage( entity owner, var damageInfo )
{
	if ( !IsThisPlayerInDeployState( owner ) )
		return

















}

























bool function ValkUlt_CanUseZipline( entity player, entity zipline, vector ziplineClosestPoint )
{
	if ( player.Player_IsSkywardLaunching() )
		return false

	return true
}

void function ValkUlt_EnterGameStateResolution()
{

		UpdateValkFlightRui( GetLocalViewPlayer(), false )












}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________Weapon_Funcs___________________________(){}
#endif
bool function OnWeaponAttemptOffhandSwitch_ability_valk_skyward( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	entity tactical = owner.GetOffhandWeapon( eOffhandInv.TACTICAL )


		if ( !PlayerHasPassive( owner, ePassives.PAS_VALK ) )
			return false



	LaunchSettings settings = Helper_GetLaunchParams( owner )
	float fastUpSpeed     = (settings.totalUpDistance - settings.slowUpDistance) / settings.fastUpTime

	float transitionDist = fastUpSpeed * tuning.transitionTime * tuning.transitionSpeedScale

	if ( owner.HasPassive( ePassives.PAS_ULT_UPGRADE_ONE ) )
	{
		transitionDist = fastUpSpeed * tuning.transitionTimeUpgraded * tuning.transitionSpeedScale
	}

	float traceDist      = GetValkUltMaxHeight( owner ) + 40 + transitionDist 

	TraceResults results = TraceHull( owner.GetOrigin(), owner.GetOrigin() + <0, 0, traceDist>, owner.GetPlayerMins(), owner.GetPlayerMaxs(), [ owner ], TRACE_MASK_PLAYERSOLID_BRUSHONLY , TRACE_COLLISION_GROUP_PLAYER_MOVEMENT )
	if ( results.fraction < 1.0 )
	{
		if( IsValid( tactical ) && !tactical.IsBurstFireInProgress() )
		{
			owner.CancelOffhandWeapon( eOffhandInv.TACTICAL )
		}


			ValkUlt_ClearanceFailed( owner )

		return false
	}

	if ( GondolasAreActive() && IsPlayerInsideGondola( owner ) )
	{
		if( IsValid( tactical ) && !tactical.IsBurstFireInProgress() )
		{
			owner.CancelOffhandWeapon( eOffhandInv.TACTICAL )
		}


			ValkUlt_ClearanceFailed( owner )

		return false
	}

	bool blockBecauseDebounce = false

	
	if (owner in file.valkUltDebounce)
	{
		if (Time() < file.valkUltDebounce[owner] + tuning.valkUseDebounceTime)
		{
			blockBecauseDebounce = true
		}
	}

	if (blockBecauseDebounce)
		return false

	
	if ( IsValid( tactical ) && tactical.IsBurstFireInProgress() )
		return false

	if ( owner.IsPhaseShifted() )
		return false

	if (HoverVehicle_IsPlayerInAnyVehicle(owner))
		return false

	if ( !owner.IsOnGround() )
		return false

	if ( owner.IsZiplining() )
		return false

	if ( owner.IsWallRunning() )
		return false

	if ( StatusEffect_HasSeverity( owner, eStatusEffect.in_olympus_rift ) )
		return false

	if ( StatusEffect_HasSeverity( owner, eStatusEffect.in_black_hole_field ) )
		return false

	if ( owner.IsSlipping() )
		return false

	if( owner.Player_IsSkywardLaunching() )
		return false

	file.valkUltDebounce[owner] <- Time()

	TryHideHolsteredSpear( owner )

	return true
}



void function ValkUlt_ClearanceFailed( entity player )
{
	AddPlayerHint( 1.0, 0.25, $"rui/hud/ultimate_icons/ultimate_valk", "#SKYWARD_CLEARANCE_FAIL" )
	EmitSoundOnEntity( player, "Valk_Hover_VerticalClearanceWarning_1P" )
}



void function OnWeaponActivate_ability_valk_skyward( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	owner.Player_DeploySkywardLaunch( 20, 2.0, false )






		if ( owner == GetLocalViewPlayer() )
		{
			weapon.w.valkAlliesWaitingForLaunch.clear()
			Rumble_Play( "rumble_stim_activate", {} )
		}

}


void function OnWeaponDeactivate_ability_valk_skyward( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()

	Assert( owner.IsPlayer() )


		if ( owner != GetLocalViewPlayer() )
			return


	ValkUlt_Canceled( owner )
}


var function OnWeaponPrimaryAttack_ability_valk_skyward( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetWeaponOwner()

	float timeBeforeLaunchWaitTime = tuning.waitTimeBeforeLaunch

	if ( Time() < weapon.w.valkUltStartTime + timeBeforeLaunchWaitTime )
	{














		return false

	}
	else
	{
		weapon.w.valkUltStartTime = Time()
	}
	
	{
		LaunchSettings settings = Helper_GetLaunchParams( owner )

		if ( IsValid( owner ) )
		{
			
			
			owner.Player_BeginSkywardLaunch( settings.slowUpDistance / settings.slowUpTime, settings.slowUpTime, (settings.totalUpDistance - settings.slowUpDistance) / settings.fastUpTime, settings.fastUpTime )
		}
	}

	PlayerUsedOffhand( owner, weapon )
	return weapon.GetAmmoPerShot()

}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________Launch___________________________(){}
#endif



























































































































































































































































































































































































































































































































void function ValkUlt_DoClientSoundsForLaunch( entity owner, float slowUpTime, float fastUpTime )
{
	EndSignal( owner, "OnDeath", "OnDestroy", "OnSkywardDone", "OnSkywardInterrupted" )
	EmitSoundOnEntity( owner, "Valk_Ultimate_BuildUp_1P" )
	OnThreadEnd(
		function() : ( owner )
		{
			StopSoundOnEntity( owner, "Valk_Ultimate_BuildUp_1P" )
			StopSoundOnEntity( owner, "Valk_Ultimate_BlastOff_1P" )
		}
	)

	Wait( slowUpTime )
	
	StopSoundOnEntity( owner, "Valk_Ultimate_BuildUp_1P" )
	EmitSoundOnEntity( owner, "Valk_Ultimate_BlastOff_1P" )
	Wait( fastUpTime )
}


































































void function ValkUlt_ClientOnlyIdleLoop1P( entity owner )
{
	EndSignal( owner, "OnDeath", "OnDestroy", "BleedOut_OnStartDying", "OnSkywardCanceled", "OnSkywardInterrupted", "OnSkywardLaunched",
		"OnSkywardDeployStateEnd" )
	
	
	

	EmitSoundOnEntity( owner, "Valk_Ultimate_Idle_Loop_1P" )
	OnThreadEnd(
		function() : ( owner )
		{
			StopSoundOnEntity( owner, "Valk_Ultimate_Idle_Loop_1P" )
		}
	)
	while( owner.Player_IsSkywardLaunching() )
	{
		WaitFrame()
	}
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________PreLaunch___________________________(){}
#endif





























void function ValkUlt_ChargeBarSounds( entity valk, float chargeTime )
{
	EndSignal( valk, "OnDestroy" )
	EndSignal( valk, "OnSkywardCanceled" )
	EndSignal( valk, "BleedOut_OnStartDying" )
	EmitSoundOnEntity( valk, "Valk_Ultimate_ProgressBar_Charging" )
	OnThreadEnd(
		function() : ( valk )
		{
			StopSoundOnEntity( valk, "Valk_Ultimate_ProgressBar_Charging" )
			if ( valk.Player_IsSkywardLaunching() )
				EmitSoundOnEntity( valk, "Valk_Ultimate_ProgressBar_Complete" )
		}
	)
	Wait( chargeTime )
}




void function ServerToClient_PlayPleaseWaitSound( entity player )
{
	EmitSoundOnEntity( player, "Menu.Invalid" )
}



void function ServerToClient_ValkUltCanceled( entity player )
{
	player.Signal( "OnSkywardCanceled" )
}



void function ServerToClient_SetSkydiveAfterUlt( entity player, bool inSkydive )
{
	if ( !IsValid ( player ) )
		return

	player.p.inSkydiveAfterUlt = inSkydive
}



void function ServerToClient_RemoveFromPlayersWaiting( entity player, entity weapon )
{
	if ( !IsValid( weapon ) )
		return

	weapon.w.valkAlliesWaitingForLaunch.fastremovebyvalue( player )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CancelLaunch___________________________(){}
#endif














































void function ValkUlt_Canceled_ClearOffhand( entity player )
{
	if ( !IsValid ( player ) )
		return

	if ( IsValid( player ) && IsAlive( player ) )
	{
		player.ClearOffhand( eActiveInventorySlot.mainHand )
	}
}

void function ValkUlt_Canceled( entity player )
{
	if ( !IsThisPlayerInDeployState( player ) )
		return

	player.Signal( "OnSkywardCanceled" )


		UpdateValkFlightRui( player, false )



	entity offhandWeapon = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )

	if ( !IsValid( offhandWeapon ) )
		return

	string weaponName = offhandWeapon.GetWeaponClassName()
	if ( weaponName != "mp_ability_valk_skyward" )
		return








	float refundAmount = tuning.refundAmount

	if ( IsValid( offhandWeapon ) )
		offhandWeapon.SetWeaponPrimaryClipCount( int( offhandWeapon.GetWeaponPrimaryClipCountMax() * refundAmount ) )
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________AllyUse_Client___________________________(){}
#endif


void function OnPropScriptCreated( entity proxy )
{
	if ( proxy.GetScriptName() != SKYWARD_PROXY_SCRIPT_NAME )
		return

	SetCallback_CanUseEntityCallback( proxy, ValkUlt_CanUseAlly )
	AddEntityCallback_GetUseEntOverrideText( proxy, ValkUlt_UseOverrideText )
}




string function ValkUlt_UseOverrideText( entity proxy )
{
	entity user = GetLocalClientPlayer()
	entity valk = proxy.GetOwner()

	if ( IsPlayerAttachedToValkUlt( user, proxy ) )
	{
		return "#SKYWARD_ALLY_CANCEL_PROMPT"
	}

	if ( user == valk || !ValkUlt_CanUseAlly( user, proxy, 0 ) )
		return ""


	return "#SKYWARD_ALLY_USE_PROMPT"

}



bool function ValkUlt_CanUseAlly( entity ally, entity proxy, int useFlags )
{
	entity valk = proxy.GetParent()

	
	if( ally.Player_IsSkywardLaunching() && !IsPlayerAttachedToValkUlt( ally, proxy ) )
		return false

	
	if ( StatusEffect_HasSeverity( ally, eStatusEffect.placing_phase_tunnel ) )
		return false

	if ( Bleedout_IsBleedingOut( ally ) )
		return false

	if ( !ally.Player_IsSkywardLaunching() )
	{
		if ( ally.Player_IsSkydiving() )
			return false

		if ( !ally.IsOnGround() )
			return false
	}

	if ( Crafting_IsPlayerAtWorkbench( ally ) )
		return false

	if ( ally.p.isInExtendedUse )
		return false

	if( PlayerHasPassive( ally, ePassives.PAS_AXIOM )  && IsNewcastleIn3PLeapCamera( ally ) )
		return false






	if ( ally == valk )
	{
		return false
	}

	if ( IsEnemyTeam( ally.GetTeam(), valk.GetTeam() ) )
	{
		return false
	}

	entity weapon = valk.GetOffhandWeapon( eOffhandInv.ULTIMATE )

	if ( Time() < ally.p.nextAllowUseValkUltTime )
		return false

	if ( GetPlayerIsEmoting( ally ) )
		return false

	if ( ally.ContextAction_IsActive() )
		return false

	if ( PlayerDrone_IsPlayerInDroneView( ally ) )
		return false

	if ( ally.IsPhaseShiftedOrPending() )
		return false

	if ( weapon.w.valkAlliesWaitingForLaunch.len() >= GetMaxTeamSize() - 1 )
	{
		bool isFiringRangeMode = GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_FIRING_RANGE )
		if ( !isFiringRangeMode ) 
			return false
	}

	return true
}


void function ValkUlt_AllyUse( entity proxy, entity ally, int useInputFlags )
{
	

	if( !IsValid( ally ) )
		return

	if ( ally.p.nextAllowUseValkUltTime > Time() )
		return

	if ( !ValkUlt_CanUseAlly( ally, proxy, useInputFlags ) )
		return

	entity valk = proxy.GetParent()
	if ( valk == ally )
	{
		return
	}









	entity weapon = valk.GetOffhandWeapon( eOffhandInv.ULTIMATE )

	if( IsValid( ally ) )
		ally.Signal( "OnSkywardAllyUse" )






	
	weapon.w.valkAlliesWaitingForLaunch.append( ally )

	
	ally.p.nextAllowUseValkUltTime = Time() + tuning.allyUseDebounceTime
}



void function ValkUlt_AllyCancel( entity ally )
{
	if( !IsValid( ally ) )
		return

	if ( ally.p.nextAllowUseValkUltTime > Time() )
		return

	if (file.isInLaunchingState[ally])
		ally.Player_StopFollowSkywardLaunch( true )

	ally.p.nextAllowUseValkUltTime = Time() + tuning.allyUseDebounceTime







	ally.Signal( "AllyCanceledSkyward" )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CodeCallbacks___________________________(){}
#endif

void function CodeCallback_PlayerSkywardDeployBegin( entity owner )
{
	
	
	if ( !PlayerHasPassive( owner, ePassives.PAS_VALK ) )
		return

	entity weapon = owner.GetOffhandWeapon ( eOffhandInv.ULTIMATE )

	if ( !IsValid( weapon ) )
		return

	weapon.w.valkUltStartTime = Time()

		if ( !(GetLocalViewPlayer() == owner) )
			return

		EmitSoundOnEntity( owner, "Valk_Ultimate_Activate_1P" )
		thread ValkUlt_ClientOnlyIdleLoop1P( owner )
		file.isInLaunchingState[owner] <- false

}


void function CodeCallback_PlayerSkywardLaunchBegin( entity owner )
{
	if ( !IsValid( owner ) )
		return






		
		
		
		if ( owner.HasPassive( ePassives.PAS_VALK ) )
		{
			if ( !(GetLocalViewPlayer() == owner) )
				return

			file.isInLaunchingState[owner] <- true
			LaunchSettings settings = Helper_GetLaunchParams( owner )

			thread ValkUlt_DoClientSoundsForLaunch( owner, settings.slowUpTime, settings.fastUpTime )
			thread UpdateLaunchRui( owner, settings.totalUpDistance )
		}

}


void function CodeCallback_PlayerSkywardLaunchEnd( entity owner, bool interrupted )
{
	if ( !IsValid( owner ) )
		return













}


void function AddCallback_OnSkywardLaunchStateChanged( void functionref( entity owner, bool isInterrupted ) func )
{
	Assert( !file.onSkywardLaunchStateChangedCallbacks.contains( func ) )
	file.onSkywardLaunchStateChangedCallbacks.append( func )
}



void function RemoveCallback_OnSkywardLaunchStateChanged( void functionref( entity owner, bool isInterrupted ) func )
{
	Assert( file.onSkywardLaunchStateChangedCallbacks.contains( func ) )
	file.onSkywardLaunchStateChangedCallbacks.removebyvalue( func )
}



void function ClientCodeCallback_OnSkywardLaunchStateChanged( entity owner, bool isInterrupted )
{
	foreach ( func in file.onSkywardLaunchStateChangedCallbacks )
	{
		func( owner, isInterrupted )
	}

	if ( owner != GetLocalClientPlayer() )
		return

	switch (owner.GetSkywardLaunchState())
	{
		case PLAYER_SKYWARD_LAUNCH_STATE_LAUNCH:
			owner.Signal( "OnSkywardLaunched" )
			break
		case PLAYER_SKYWARD_LAUNCH_STATE_NONE:
			file.isInLaunchingState[owner] <- false
			if ( isInterrupted )
			{
				owner.Signal( "OnSkywardInterrupted" )
			}
			else
			{
				file.playerToFinishedLaunchSuccessfully[owner] <- true
				owner.Signal( "OnSkywardDone" )
				delete file.playerToFinishedLaunchSuccessfully[owner]
			}
			break
	}
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________RUI___________________________(){}
#endif



void function ValkUlt_ShowEmbarkUI( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	if ( !PlayerHasPassive( player, ePassives.PAS_VALK ) )
		return

	UpdateValkFlightRui( player, true )
	file.countdownRui = CreateFullscreenRui( $"ui/skyward_embark.rpak" )

	float timeBeforeLaunchWaitTime = tuning.waitTimeBeforeLaunch

	thread ValkUlt_ChargeBarSounds( player, timeBeforeLaunchWaitTime )

	entity weapon = player.GetOffhandWeapon ( eOffhandInv.ULTIMATE )

	RuiSetGameTime( file.countdownRui, "startTime", weapon.w.valkUltStartTime )
	RuiSetGameTime( file.countdownRui, "endTime", weapon.w.valkUltStartTime + timeBeforeLaunchWaitTime - 0.05 )
	RuiSetGameTime( file.countdownRui, "showCancelHintTime", weapon.w.valkUltStartTime + tuning.valkUseDebounceTime )
}




void function ValkUlt_DestroyEmbarkUI( entity player, int statusEffect, bool actuallyChanged )
{
	if ( player != GetLocalViewPlayer() )
		return

	if ( file.countdownRui != null )
	{
		RuiDestroyIfAlive( file.countdownRui )
		file.countdownRui = null
	}

	if ( !player.Player_IsSkywardLaunching() )
	{
		UpdateValkFlightRui( player, false )
	}
}






void function UpdateLaunchRui( entity owner, float totalUpDistance )
{
	owner.EndSignal( "OnDeath" )
	owner.EndSignal( "BleedOut_OnStartDying" )
	owner.EndSignal( "OnSkywardInterrupted" )

	file.launchRui = CreateFullscreenRui( $"ui/skyward_launch.rpak" )
	thread Valk_EnableHudColorCorrection()
	RuiSetFloat( file.launchRui, "seaHeight", GetSeaHeightForDisplay() )
	RuiTrackFloat3( file.launchRui, "playerPos", owner, RUI_TRACK_ABSORIGIN_FOLLOW )
	RuiSetFloat( file.launchRui, "maxHeight", totalUpDistance )

	OnThreadEnd ( function() : ( owner )
	{
		DestroyValkLaunchRui()
		UpdateValkFlightRui( owner, false )
	} )

	while( true )
	{
		if ( file.launchRui )
		{
			RuiSetFloat3( file.launchRui, "cameraAngle", owner.CameraAngles() )
			RuiSetFloat( file.launchRui, "seaHeight", GetSeaHeightForDisplay() )
			RuiSetBool( file.launchRui, "isFullmapOpen", Fullmap_IsVisible() || IsScoreboardShown())
		}
		WaitFrame()
	}
}




bool function DestroyValkLaunchRui()
{
	if ( file.launchRui )
	{
		RuiDestroyIfAlive( file.launchRui )
		file.launchRui = null
		return true
	}
	return false
}



void function UpdateValkTacDuringSkydiveHint_Thread( entity player, var rui = null )
{
	EndSignal( player, "OnDeath", "OnDestroy" )
	EndSignal( clGlobal.levelEnt, "HideSkydiveTacHint" )
	EndSignal( clGlobal.signalDummy, "ViewPlayerChanged" )

	bool hintShown = false
	while ( true )
	{
		entity weapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
		hintShown = weapon.GetWeaponPrimaryClipCount() >= weapon.GetWeaponPrimaryClipCountMax()

		if ( rui != null && RuiIsAlive( rui ) )
			RuiSetBool( rui, "hintShown", !hintShown )

		WaitFrame()
	}
}


void function UpdateValkFlightRui( entity player, bool isInAir, var rui = null )
{

		bool isValk = false
		if ( LoadoutSlot_IsReady( ToEHI( player ), Loadout_Character() ) )
			isValk = ItemFlavor_GetAsset( LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_Character() ) ) == VALKYRIE_ITEMFLAV

		bool showValkRui = isInAir && isValk

		bool hideTacRui = showValkRui
		hideTacRui = showValkRui && !ValkUlt_CanPlayerFireTacDuringSkydive( player, false, true )

		if ( showValkRui && !hideTacRui )
		{
			thread UpdateValkTacDuringSkydiveHint_Thread( player, rui )
		}
		else
		{
			if ( isValk && rui != null  && RuiIsAlive( rui ) )
				RuiSetBool( rui, "hintShown", true )
			Signal( clGlobal.levelEnt, "HideSkydiveTacHint" )
		}

		RuiSetBool( GetDpadMenuRui(), "isValkAirborn", showValkRui )
		RuiSetBool( GetWeaponRui(), "isValkAirborn", showValkRui )
		RuiSetBool( GetTacticalRui(), "isValkAirborn", hideTacRui )
		RuiSetBool( GetUltimateRui(), "isValkAirborn", showValkRui )
		RuiSetBool( GetMinimapFrameRui(), "isValkAirborn", showValkRui )
		RuiSetBool( GetMinimapYouRui(), "isValkAirborn", showValkRui )
		if ( Valk_GetJetPackRui() != null )
			RuiSetBool( Valk_GetJetPackRui(), "isValkAirborn", showValkRui )

		var customGadgetRui = GetCustomGadgetRui()
		if ( customGadgetRui )
		{
			RuiSetBoolIfExists( customGadgetRui, "isValkAirborn", showValkRui )
		}

		if ( showValkRui )
			thread Valk_EnableHudColorCorrection()
		else
			thread Valk_DisableHudColorCorrection()

		bool isValidMode = true

		if( GameMode_IsActive( eGameModes.ARENAS ) ) isValidMode = false


		if ( isValidMode && IsValid( GetCompassRui() ) )
			RuiSetBool( GetCompassRui(), "isValkAirborn", showValkRui )

		if ( isValk )
		{
			if ( isInAir && file.flightRui == null )
			{
				file.flightRui = CreatePermanentCockpitRui( $"ui/valk_flight.rpak" )
				RuiTrackFloat3( file.flightRui, "playerAngles", GetLocalViewPlayer(), RUI_TRACK_CAMANGLES_FOLLOW )
			}
			else if ( file.flightRui != null && !isInAir )
			{
				RuiSetBool( file.flightRui, "isFinished", true )
				file.flightRui = null
				DestroyValkLaunchRui()
			}
		}
		else
		{
			DestroyAllValkRui()
		}

}


void function DestroyAllValkRui()
{
	if ( GetDpadMenuRui() != null )
		RuiSetBool( GetDpadMenuRui(), "isValkAirborn", false )
	if ( GetWeaponRui() != null )
		RuiSetBool( GetWeaponRui(), "isValkAirborn", false )
	if ( GetTacticalRui() != null )
		RuiSetBool( GetTacticalRui(), "isValkAirborn", false )
	if ( GetUltimateRui() != null )
		RuiSetBool( GetUltimateRui(), "isValkAirborn", false )
	if ( Valk_GetJetPackRui() != null )
		RuiSetBool( Valk_GetJetPackRui(), "isValkAirborn", false )
	if ( GetMinimapFrameRui() != null )
		RuiSetBool( GetMinimapFrameRui(), "isValkAirborn", false )

	var customGadgetRui = GetCustomGadgetRui()
	if ( customGadgetRui )
	{
		RuiSetBoolIfExists( customGadgetRui, "isValkAirborn", false )
	}

	if ( file.countdownRui != null )
		RuiDestroyIfAlive( file.countdownRui )

	DestroyValkLaunchRui()

	if ( file.flightRui != null )
	{
		RuiSetBool( file.flightRui, "isFinished", true )
		RuiDestroyIfAlive( file.flightRui )
	}
	thread Valk_DisableHudColorCorrection()
	file.flightRui    = null
	file.launchRui    = null
	file.countdownRui = null
}



#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________Helpers___________________________(){}
#endif




























LaunchSettings function Helper_GetLaunchParams( entity owner )
{
	LaunchSettings settings

	settings.totalUpTime     = tuning.launchTime
	settings.slowUpTime      = tuning.slowTime

	if ( owner.HasPassive( ePassives.PAS_ULT_UPGRADE_ONE ) )
	{
		settings.totalUpTime = tuning.launchTimeUpgraded
		settings.slowUpTime  = tuning.slowTimeUpgraded
	}

	settings.fastUpTime      = settings.totalUpTime - settings.slowUpTime
	settings.totalUpDistance = GetValkUltMaxHeight( owner )
	settings.slowUpDistance  = (1.0 / 20.0) * settings.totalUpDistance

	return settings
}


bool function IsPlayerAttachedToValkUlt( entity player, entity valkUlt )
{
	if ( IsValid( player.GetParent() ) && player.GetParent() == valkUlt.GetParent() )
		return true

	return false
}


bool function IsThisPlayerInLaunchingState( entity player )
{
	if ( !(player in file.isInLaunchingState) )
		return false

	return file.isInLaunchingState[player]
}


bool function IsThisPlayerInDeployState( entity player )
{
	if ( !player.Player_IsSkywardLaunching() )
		return false

	return !IsThisPlayerInLaunchingState( player )
}


float function GetValkUltMaxHeight( entity player )
{
	float result = tuning.maxHeight

	if( IsValid( player ) && player.HasPassive( ePassives.PAS_ULT_UPGRADE_TWO ) )
		result *= tuning.launchHeightScaleUpgraded

	if( IsValid( player ) && player.HasPassive( ePassives.PAS_ULT_UPGRADE_ONE ) )
		result *= tuning.fastLaunchHeightScale

	return result
}

bool function ValkUlt_CanPlayerFireTacDuringSkydive( entity player, bool checkingOffSpawn, bool validateSkydive )
{
	if ( validateSkydive && !player.Player_IsSkydiving() )
		return false

	if ( !PlayerHasPassive( player, ePassives.PAS_VALK ) )
		return false

	switch( tuning.allowedToFireTacDuringUltMode )
	{
		case eSkydiveFiringMode.None:
			return false

		case eSkydiveFiringMode.ExceptFromPlane:
			return !checkingOffSpawn && !GetNV_FreefallIsFromPlane( player )

		case eSkydiveFiringMode.OnlyFromValkUlt:
			return player.Skydive_IsFromSkywardLaunch()

		case eSkydiveFiringMode.Always:
			return true
	}

	Assert( false, "allowedToFireTacDuringUltMode: unhandled enum type " + tuning.allowedToFireTacDuringUltMode )
	return false
}
