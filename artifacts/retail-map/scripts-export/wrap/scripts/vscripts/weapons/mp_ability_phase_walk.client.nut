global function MpAbilityPhaseWalk_Init

global function OnWeaponActivate_ability_phase_walk
global function OnWeaponAttemptOffhandSwitch_ability_phase_walk
global function OnWeaponChargeBegin_ability_phase_walk
global function OnWeaponChargeEnd_ability_phase_walk

const string SOUND_ACTIVATE_1P = "pilot_phaseshift_firstarmraise_1p" 
const string SOUND_ACTIVATE_3P = "pilot_phaseshift_firstarmraise_3p" 

const bool	PHASE_WALK_NO_ACTIVATION_SLOW	= true
const bool	PHASE_WALK_CAN_EARLY_EXIT		= true
const float PHASE_WALK_CANCEL_TELL_TIME 	= 0.25
const float PHASE_WALK_ACTIVATION_SLOW_AMT	= 0.2
const float PHASE_WALK_PRE_TELL_TIME = 1.5
const asset PHASE_WALK_APPEAR_PRE_FX = $"P_phase_dash_pre_end_mdl"
const asset PHASE_WALK_APPEAR_FAST_PRE_FX = $"P_phase_dash_pre_end_fast_mdl"

const float SPEEDBOOST_STRENGTH = 0.3





struct
{
	float phaseWalk_speedBoost			= SPEEDBOOST_STRENGTH
	float phaseWalk_activationSlowAmt	= PHASE_WALK_ACTIVATION_SLOW_AMT
	float phaseWalk_endTellTime 		= PHASE_WALK_PRE_TELL_TIME
	float phaseWalk_cancelTellTime		= PHASE_WALK_CANCEL_TELL_TIME

	bool phaseWalk_hasNoActivationSlow	= PHASE_WALK_NO_ACTIVATION_SLOW
	bool phaseWalk_canEarlyExit			= PHASE_WALK_CAN_EARLY_EXIT
} tuning


struct
{



} file

void function MpAbilityPhaseWalk_Init()
{
	PrecacheParticleSystem( PHASE_WALK_APPEAR_PRE_FX )
	PrecacheParticleSystem( PHASE_WALK_APPEAR_FAST_PRE_FX )


	RegisterTuningStruct( "tuning", "wraith_phase_walk_" )


	if( tuning.phaseWalk_canEarlyExit )
	{
		RegisterSignal("PhaseWalk_RemoveCancelHint")
		Remote_RegisterServerFunction( "ClientCallback_AttemptCancelPhaseWalk" )


			RegisterConCommandTriggeredCallback( "+offhand1", PhaseWalk_AttemptCancel ) 
			RegisterConCommandTriggeredCallback( "+attack", PhaseWalk_AttemptCancel ) 

	}
}
bool function MpAbilityPhaseWalk_ShouldUseQuickPhase( entity weapon )
{
	return weapon.HasMod( "ult_active" )
}

void function OnWeaponActivate_ability_phase_walk( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()
	float deploy_time = weapon.GetWeaponSettingFloat( eWeaponVar.deploy_time )
















	if ( !MpAbilityPhaseWalk_ShouldUseQuickPhase( weapon ) )
	{








			if ( !InPrediction() )
				return

			EmitSoundOnEntity( owner, SOUND_ACTIVATE_1P )


		if( !tuning.phaseWalk_hasNoActivationSlow )
		{
			float amount = tuning.phaseWalk_activationSlowAmt
			StatusEffect_AddTimed( owner, eStatusEffect.move_slow, amount, deploy_time, deploy_time )
		}

	}
}

bool function OnWeaponAttemptOffhandSwitch_ability_phase_walk( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( IsValid( player ) && player.IsPhaseShifted() )
		return false

	return true
}













































bool function OnWeaponChargeBegin_ability_phase_walk( entity weapon )
{
	entity owner = weapon.GetWeaponOwner()







	float chargeTime = weapon.GetWeaponSettingFloat( eWeaponVar.charge_time )

	
	{
		bool doStatus = true

			if ( !InPrediction() )
				doStatus = false


		if ( doStatus )
		{
			int speedHandle = StatusEffect_AddTimed( owner, eStatusEffect.speed_boost, tuning.phaseWalk_speedBoost, chargeTime, chargeTime * 0.3 )




		}
	}












	float maxPhaseTime = GetWeaponInfoFileKeyField_WithMods_GlobalFloat( weapon.GetWeaponClassName(), [ "longer_phase" ], "charge_time" )
	PhaseShift( owner, 0, maxPhaseTime, PHASETYPE_BALANCE )


		if ( tuning.phaseWalk_canEarlyExit )
			thread PhaseWalk_CancelPhaseHint_Thread( owner )


	owner.Signal( "WreckingBall_CleanupFX" )

	return true
}






















































































































void function OnWeaponChargeEnd_ability_phase_walk( entity weapon )
{
	entity player = weapon.GetWeaponOwner()















	if( tuning.phaseWalk_canEarlyExit )
		Signal( player, "PhaseWalk_RemoveCancelHint" )
}

entity function PhaseWalk_GetWeapon( entity player )
{
	int slot







	{
		slot = eOffhandInv.TACTICAL
	}

	return player.GetOffhandWeapon( slot )
}

bool function PhaseWalk_CanCancel( entity player )
{



	{
		if ( !player.HasPassive( ePassives.PAS_VOICES ) )
			return false
	}

	entity weapon = PhaseWalk_GetWeapon( player )
	if ( !IsValid( weapon ) )
		return false

	if ( weapon.GetWeaponClassName() != "mp_ability_phase_walk" && weapon.GetWeaponClassName() != "mp_titanability_phase_walk" )
		return false

	if ( !weapon.IsWeaponCharging() )
		return false

	return true
}


void function PhaseWalk_AttemptCancel( entity player ) 
{
	if ( player != GetLocalViewPlayer() )
		return

	if ( !player.IsPhaseShifted() )
		return

	if ( !PhaseWalk_CanCancel( player ) )
		return

	Remote_ServerCallFunction( "ClientCallback_AttemptCancelPhaseWalk" )
	Signal( player, "PhaseWalk_RemoveCancelHint" )

}
































void function PhaseWalk_CancelPhaseHint_Thread( entity player )
{
	player.EndSignal( "OnDeath" )
	player.EndSignal( "ForceStopPhaseShift" )
	player.EndSignal( "PhaseWalk_RemoveCancelHint" )

	if ( !IsValid( GetLocalClientPlayer() ) )
		return

	array<var> ruis
	var rui = CreateCockpitRui( $"ui/mobile_shield_command_prompt.rpak", HUD_Z_BASE )

	const string PHASE_WALK_CANCEL_HINT = "#WRAITH_PHASE_WALK_CANCEL_HINT"

	const string PHASE_WALK_CANCEL_AND_DOUBLE_JUMP_HINT = "#WRAITH_PHASE_WALK_CANCEL_AND_DOUBLE_JUMP_HINT"

	ruis.append( rui )

	OnThreadEnd(
		function() : ( ruis )
		{
			foreach ( rui in ruis )
				RuiDestroyIfAlive( rui )
		}
	)

	bool doubleJumpHintSet = false

	RuiSetString( rui, "promptText_Redirect", PHASE_WALK_CANCEL_HINT )

	while ( IsValid( rui ) )
	{
		if( !doubleJumpHintSet )
		{
			if ( player.HasPassive( ePassives.PAS_PHASE_DOUBLE_JUMP ) )
			{
				RuiSetString( rui, "promptText_Redirect", PHASE_WALK_CANCEL_AND_DOUBLE_JUMP_HINT )
				doubleJumpHintSet = true
			}
		}

		WaitFrame()
	}
}

