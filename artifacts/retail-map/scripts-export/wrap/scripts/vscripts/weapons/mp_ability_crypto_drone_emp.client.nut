global function MpAbilityCryptoDroneEMP_Init
global function OnWeaponAttemptOffhandSwitch_ability_crypto_drone_emp
global function OnWeaponPrimaryAttack_ability_crypto_drone_emp


global function ServerToClient_DestroyCryptoUltRui











global function Drone_HasLOSToEntity


const asset EMP_CHARGE_UP_FX = $"P_emp_chargeup"
const CAMERA_EMP_EXPLOSION = "exp_drone_emp"
const asset FX_EMP_SUPPORT_FX = $"P_emp_explosion"
const asset EMP_WARNING_FX_SCREEN = $"P_emp_screen_player"
const asset EMP_WARNING_FX_3P = $"P_emp_body_human"
const asset EMP_WARNING_FX_GROUND = $"P_emp_body_human"
const asset EMP_RADIUS_FX = $"P_emp_charge_radius_MDL"



const string EMP_CHARGING_3P = "Crypto_Ultimate_EMP_ChargeUp_3p"
const string EMP_CHARGING_CRYPTO_3P = "Crypto_Ultimate_EMP_ChargeUp_3p"
const string EMP_CHARGING_1P = "Crypto_Ultimate_EMP_ChargeUp_1p"
const float ULT_SCAN_TIME = 4.0

const asset ULT_CHARGE_3P_FX		= $"P_ar_target_drone_upgrade"
const string ULT_CHARGE_1P_AUDIO 	= "Crypto_Upgrade_Passive_PowerCoupling_1p"

struct
{






		int colorCorrection
		int screenFxHandle

} file

struct
{
	float ultChargeEMPCooldown		= 5.0
	float ultChargePlayerCooldown 	= 10.0
	bool ultChargeCooldownOnEmp		= true
	int ultChargeAmountPlayer		= 5
	int ultChargeAmountBeacon		= 20
	float reducedTurnSlow = 0.3
	float normalTurnSlow = 0.7
	float reducedMoveSlow = 0.15
	float normalMoveSlow = 0.35
} tuning

void function MpAbilityCryptoDroneEMP_Init()
{
	PrecacheParticleSystem( EMP_CHARGE_UP_FX )
	PrecacheParticleSystem( FX_EMP_SUPPORT_FX )
	PrecacheImpactEffectTable( CAMERA_EMP_EXPLOSION )
	PrecacheParticleSystem( EMP_WARNING_FX_SCREEN )

	Remote_RegisterClientFunction( "ServerToClient_DestroyCryptoUltRui", "entity", "float", 0.0, FLT_MAX, 32 )

	AddCallback_OnBleedoutStarted( ServerToClient_DestroyCryptoUltRui )
	AddCallback_OnBleedoutEnded( CreateCryptoUltRui )


	PrecacheParticleSystem( EMP_WARNING_FX_3P )
	PrecacheParticleSystem( EMP_RADIUS_FX )
	RegisterSignal( "Emp_Detonated" )
	RegisterSignal( "EMP_Destroy" )

		RegisterSignal( "EndEMPWarningFX" )
		StatusEffect_RegisterEnabledCallback( eStatusEffect.crypto_emp_warning, EMPWarningVisualsEnabled )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.crypto_emp_warning, EMPWarningVisualsDisabled )

	RegisterNetworkedVariable( "isDoingEMPSequence", SNDC_PLAYER_EXCLUSIVE, SNVT_BOOL, false )
	PrecacheParticleSystem( ULT_CHARGE_3P_FX )
	RegisterTuningStruct( "tuning", "crypto_ult_charge_" )






}


bool function CryptoDroneLOSUltimateEnabled()
{
	return  GetCurrentPlaylistVarBool( "crypto_drone_los_ultimate_enabled",  false )
}


bool function OnWeaponAttemptOffhandSwitch_ability_crypto_drone_emp( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	if ( !IsValid( player ) )
		return false



	var ultimateRui = GetUltimateRui()
	if ( RuiIsAlive( ultimateRui ) ) 
	{
		RuiSetBool( ultimateRui, "isInUltState", true )
	}




	entity tacticalWeapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
	int MaxClipCount 	= tacticalWeapon.GetWeaponPrimaryClipCountMax()
	int CurrentClipCount 	= tacticalWeapon.GetWeaponPrimaryClipCount()

	bool hasCamera = StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera )
	bool canDeployCamera = CurrentClipCount >= MaxClipCount



	if ( !hasCamera && !canDeployCamera )



	{

			AddPlayerHint( 1.0, 0.25, $"rui/hud/tactical_icons/tactical_crypto", "#CRYPTO_ULTIMATE_CAMERA_NOT_READY" )

		return false
	}

	if ( StatusEffect_HasSeverity( player, eStatusEffect.crypto_camera_is_recalling ) )
	{
		
		return false
	}

	if ( player.GetPlayerNetBool( "isDoingEMPSequence" ) )
		return false

	return true
}


var function OnWeaponPrimaryAttack_ability_crypto_drone_emp( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity weaponOwner = weapon.GetWeaponOwner()

	if( !IsValid( weaponOwner ) )
		return

	int ammoReq = weapon.GetAmmoPerShot()


	entity tacticalWeapon = weaponOwner.GetOffhandWeapon( eOffhandInv.TACTICAL )
	int MaxClipCount      = tacticalWeapon.GetWeaponPrimaryClipCountMax()
	int CurrentClipCount  = tacticalWeapon.GetWeaponPrimaryClipCount()
	bool isDeployingCamera = !IsValid( weaponOwner.p.cryptoActiveCamera ) && CurrentClipCount >= MaxClipCount

	if ( isDeployingCamera )
	{













		ServerToClient_DestroyCryptoUltRui( weaponOwner, 0.0 )

	}
	else

	{

		if ( !IsValid( weaponOwner.p.cryptoActiveCamera ) )



		{
			return 0
		}
		else if ( StatusEffect_HasSeverity( weaponOwner, eStatusEffect.crypto_camera_is_recalling ) )
		{
			return 0
		}
		else
		{









		}

		PlayerUsedOffhand( weaponOwner, weapon )
	}

	return ammoReq
}


bool function Drone_HasLOSToEntity( entity trap, entity player, string attachId, float maxDist )
{
	int attachID       = trap.LookupAttachment( attachId )
	vector startOrigin = trap.GetAttachmentOrigin( attachID )
	int traceMask    = TRACE_MASK_BLOCKLOS  | CONTENTS_WINDOW_NOCOLLIDE | CONTENTS_WINDOW

	if ( maxDist >= 0.0 && DistanceSqr( startOrigin, player.GetOrigin() ) > maxDist * maxDist )
		return false

	array<entity> ignoreEnts = GetPlayerArray_AliveConnected()
	ignoreEnts.append( trap )

	return IsEntityVisibleFromPoint( player, startOrigin, ignoreEnts, traceMask )
}

















































void function ServerToClient_DestroyCryptoUltRui( entity player, float endTime )
{

	if ( TwoStepUltUI_IsActive() && TwoStepUltUI_IsEnabled() )
	{
		thread TwoStepUlt_DestroyRui()
	}

}

void function CreateCryptoUltRui( entity playerParam )
{
	entity player = GetLocalClientPlayer()

	if ( !IsValid( player ) || playerParam != player || player != GetLocalViewPlayer() )
		return

	if ( !IsAlive( player ) || Bleedout_IsBleedingOut( player ) ) 
		return

	bool isCrypto = PlayerHasPassive( player, ePassives.PAS_CRYPTO )

	if ( !isCrypto )
		return

	entity ultWeapon = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )

	if ( !IsValid( ultWeapon ) || ultWeapon == null )
		return

	int ammoMax = ultWeapon.GetWeaponPrimaryClipCountMax()
	int ammoCurrent = ultWeapon.GetWeaponPrimaryClipCount()


#if SUPPORTS_COMPACT_UI
	TwoStepUltUI_SetInUltState( !IsUsingCompactUILayout() )
	if ( TwoStepUltUI_IsEnabled() && !TwoStepUltUI_IsActive() && isCrypto && (ammoMax == ammoCurrent) && !IsUsingCompactUILayout() )
#else
	if ( TwoStepUltUI_IsEnabled() && !TwoStepUltUI_IsActive() && isCrypto && (ammoMax == ammoCurrent) )
#endif
	{
		TwoStepUltData data
		bool isDroneDeployed = StatusEffect_HasSeverity( player, eStatusEffect.crypto_has_camera )
		data.customDeployText = isDroneDeployed ? "#EMP_ACTIVE_DRONE_PC" : "#DEPLOY_AND_EMP_DRONE_PC"
		data.customDeployTextController = isDroneDeployed ? "#EMP_ACTIVE_DRONE_CONTROLLER" : "#DEPLOY_AND_EMP_DRONE_CONTROLLER"
		data.sortKey = 0
		data.fadeInTime = 0.1
		data.fadeOutTime = 0.1
		data.containerResize = 0.815
		TwoStepUlt_CreateRui( data )
	}

}









































































































































































































































































































































































































































































































































































































































void function EMPWarningVisualsEnabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( ent != GetLocalViewPlayer() )
		return

	entity player = ent

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	thread EMPWarningFXThink( player, cockpit )
}

void function EMPWarningVisualsDisabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( ent != GetLocalViewPlayer() )
		return

	ent.Signal( "EndEMPWarningFX" )
}

void function EMPWarningFXThink( entity player, entity cockpit )
{
	player.EndSignal( "OnDeath" )
	cockpit.EndSignal( "OnDestroy" )

	int fxHandle = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( EMP_WARNING_FX_SCREEN ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( fxHandle, true )
	vector controlPoint = <1, 1, 1>
	EffectSetControlPointVector( fxHandle, 1, controlPoint )

	
	int fxHandleGround = StartParticleEffectOnEntity( player, GetParticleSystemIndex( EMP_WARNING_FX_GROUND ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )

	player.WaitSignal( "EndEMPWarningFX" )

	if ( EffectDoesExist( fxHandle ) )
		EffectStop( fxHandle, true, false )

	if ( EffectDoesExist( fxHandleGround ) )
		EffectStop( fxHandleGround, true, false )
}



























#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________ON_THE_GRID___________________________(){}
#endif




























































































































































































