global function MpAbilityHalo_Init

global function OnWeaponTossPrep_ability_halo
global function OnWeaponToss_ability_halo
global function OnWeaponTossReleaseAnimEvent_ability_halo
global function OnWeaponDeactivate_ability_halo
global function OnWeaponTossCancel_ability_halo
global function IsHalo
global function IsHaloShield
global function Halo_IsAllowedStickyEnt


global const string HALO_SCRIPTNAME 		= "lifeline_halo"
global const string HALO_SHIELD_SCRIPTNAME 	= "lifeline_halo_shield"
global const string HALO_MOVER_NAME 		= "lifeline_halo_mover"


const asset HALO_MODEL = $"mdl/props/lifeline_drone_rework/lifeline_drone_rework.rmdl"
const asset HALO_SHIELD_MODEL = $"mdl/fx/shield_wall_col.rmdl"


const asset HALO_SHIELD_FX = $"P_LLR_shield_MDL"
const asset HALO_SHIELD_LOW_FX = $"P_LLR_shield_glitch_MDL"
const asset HALO_DESTROY_FX = $"P_LLR_halo_exp"
const asset HALO_SHOCKWAVE_FX = $"P_halo_shockwave"
const asset HALO_HEAL_FX_1P = $"P_LLR_ult_boost_screen"
const asset HALO_HEAL_GROUND_FX = $"P_LLR_halo_teleport_beam"
const asset HALO_RADIUS_PREVIEW_FX = $"LLR_halo_AR_mesh"
const asset FX_DRONE_MEDIC_JET_CTR = $"P_LL_med_drone_jet_ctr_loop"
const asset FX_DRONE_MEDIC_EYE = $"P_LL_med_drone_eye"
const asset FX_DRONE_MEDIC_JET_LOOP = $"P_LL_med_drone_jet_loop"
const vector HALO_COLOR_FRIENDLY = <30, 225, 177>
const vector HALO_COLOR_ENEMY = <255, 66, 100>


const string HALO_DEPLOY_SOUND = "LifelineRevived_Ult_Start_3p"
const string HALO_DURATION_WARNING_SOUND = "LifelineRevived_Ult_Ending_3p"
const string HALO_DESTROY_SOUND = "LifelineRevived_Ult_Stop_3p"
const string HALO_IDLE_SOUND = "LifelineRevived_Ult_Loop_3p"
const string HALO_APPLY_FAST_HEAL_SOUND = "LifelineRevived_Ult_FastHeal_Enabled_1p"
const string HALO_REMOVE_FAST_HEAL_SOUND = "LifelineRevived_Ult_FastHeal_Disabled_1p"
const string HALO_PERIMETER_SOUND = "LifelineRevived_Ult_Loop_Perimeter_3p"
const string HALO_RING_DAMAGE_SOUND = "VoidRing_Damage"


const float HALO_LIFETIME = 20.0
const float HALO_ACTIVATION_DELAY = 0.75
const float HALO_DURATION_WARNING = 5.0
const float HALO_RADIUS = 245
const float HALO_TRIGGER_HEIGHT = 160
const vector HALO_RADIUS_PREVIEW_COLOR = <60, 110, 300>
const float HALO_RING_DAMAGE_MULTIPLIER = 2
const vector HALO_INTERSECTION_BOUND_MINS = <-16, -16, 0>
const vector HALO_INTERSECTION_BOUND_MAXS = <16, 16, 32>

const bool HALO_DEBUG_DRAW = false
const bool HALO_DEBUG_DRAW_INTERSECTION = false

struct
{








	float lifetime
	float activationDelay
	float durationWarning
	float haloRadius
	float haloTriggerHeight
} file

void function MpAbilityHalo_Init()
{




















		PrecacheParticleSystem( HALO_HEAL_FX_1P )
		PrecacheParticleSystem( HALO_RADIUS_PREVIEW_FX )

		RegisterSignal( "EndRadiusPreview" )

		StatusEffect_RegisterEnabledCallback( eStatusEffect.halo_visuals, Halo_HealVisualsEnabled )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.halo_visuals, Halo_HealVisualsDisabled )

		AddCreateCallback( "prop_script", OnClientHaloCreated )

		AddCallback_MinimapEntShouldCreateCheck_Scriptname( HALO_SCRIPTNAME, Minimap_DontCreateRuisForEnemies )


	PrecacheScriptString( HALO_SCRIPTNAME )

	AddCallback_OnPassiveChanged( ePassives.PAS_PAS_UPGRADE_TWO, LifelineHaloPlusOneCharge_PassiveChanged )


	file.lifetime        	= GetCurrentPlaylistVarFloat( "lifeline_halo_lifetime", HALO_LIFETIME )
	file.activationDelay 	= GetCurrentPlaylistVarFloat( "lifeline_halo_activationDelay", HALO_ACTIVATION_DELAY )
	file.durationWarning	= GetCurrentPlaylistVarFloat( "lifeline_halo_durationWarning", HALO_DURATION_WARNING )
	file.haloRadius 		= GetCurrentPlaylistVarFloat( "lifeline_halo_radius", HALO_RADIUS )
	file.haloTriggerHeight 	= GetCurrentPlaylistVarFloat( "lifeline_halo_trigger_height", HALO_TRIGGER_HEIGHT )
}


void function LifelineHaloPlusOneCharge_PassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	entity ultimateAbility = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )
	if ( !IsValid( ultimateAbility ) )
		return














		RefreshUltimateRui( player )

}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________WeaponCallbacks___________________________(){}
#endif

void function OnWeaponTossPrep_ability_halo( entity weapon, WeaponTossPrepParams prepParams )
{
	weapon.EmitWeaponSound_1p3p( GetGrenadeDeploySound_1p( weapon ), GetGrenadeDeploySound_3p( weapon ) )


		if ( weapon.GetWeaponOwner() != GetLocalViewPlayer() )
			return

		thread WeaponActiveThread_Client( weapon.GetWeaponOwner(), weapon )



		if( !InPrediction() )
			return


		entity owner = weapon.GetWeaponOwner()
#if SUPPORTS_COMPACT_UI
		if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() && !IsUsingCompactUILayout() )
#else
		if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
#endif
		{
			TwoStepUltData data
			data.cancelType = eTwoStepCancelType.SCROLL
			TwoStepUlt_CreateRui( data )
		}


}

var function OnWeaponToss_ability_halo( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetOwner()
	if ( !IsValid( owner ) )
		return

	weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )


		owner.Signal("EndRadiusPreview")


	return -1
}

var function OnWeaponTossReleaseAnimEvent_ability_halo( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	entity owner = weapon.GetOwner()
	if ( !IsValid( owner ) )
		return

	int ammoReq = weapon.GetAmmoPerShot()

		owner.Signal("EndRadiusPreview")


	entity deployable = ThrowDeployable( weapon, attackParams, 1.0, OnHaloPlanted, null, null )
	if ( deployable )
	{
		entity player = weapon.GetWeaponOwner()
		PlayerUsedOffhand( player, weapon, true, deployable )
















	}

	return ammoReq
}

void function OnWeaponDeactivate_ability_halo( entity weapon )
{

		entity owner = weapon.GetOwner()
		if ( !IsValid( owner ) )
			return

		owner.Signal("EndRadiusPreview")


#if SUPPORTS_COMPACT_UI
		if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() && !IsUsingCompactUILayout() )
#else
		if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
#endif
		{
			thread TwoStepUlt_DestroyRui()
		}


}

var function OnWeaponTossCancel_ability_halo( entity weapon, WeaponPrimaryAttackParams attackParams)
{

		entity owner = weapon.GetOwner()
		if ( !IsValid( owner ) )
			return

		owner.Signal("EndRadiusPreview")


	return 0
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________BaseHaloFunctions___________________________(){}
#endif

bool function IsHalo( entity ent )
{
	if( !IsValid( ent ) )
		return false

	return ent.GetScriptName() == HALO_SCRIPTNAME
}

bool function IsHaloShield( entity ent )
{
	if( !IsValid( ent ) )
		return false

	return ent.GetScriptName() == HALO_SHIELD_SCRIPTNAME
}













bool function ShouldApplyHaloEffects( entity ent )
{
	if( !IsValid( ent ) )
		return false

	if( !ent.IsPlayer() || ent.IsPlayerDecoy() || IsTrainingDummie( ent ))
		return false

	return true
}


void function OnHaloPlanted( entity projectile, DeployableCollisionParams collisionParams )
{








































}














































































































































































































































































































































































































































































































































































































































bool function Halo_IsAllowedStickyEnt( entity halo, entity stickyEnt, string stickyEntWeaponClassName )
{
	if( !IsValid( halo ) || !IsValid( stickyEnt ) )
		return false
	if( IsFriendlyTeam( stickyEnt.GetTeam(), halo.GetTeam() ) )
		return false

	bool allowStick = false

	if ( stickyEntWeaponClassName == "mp_weapon_cluster_bomb_launcher" )
		allowStick = true

	if ( ( stickyEntWeaponClassName == "mp_weapon_arc_bolt" ) || ( stickyEntWeaponClassName == TETHER_TRAP_SCRIPTNAME ) )
		allowStick = true

	if( stickyEntWeaponClassName == "mp_ability_debuff_zone" )
		allowStick = true

	if ( stickyEntWeaponClassName == GRENADE_EMP_WEAPON_NAME )
		allowStick = true

	if( allowStick )
		thread Halo_TrackStickyEnt_Thread( halo, stickyEnt )

	return allowStick
}


void function Halo_TrackStickyEnt_Thread( entity halo, entity stickyEnt )
{
	EndSignal( halo, "OnDestroy" )
	EndSignal( stickyEnt, "OnDestroy" )

	OnThreadEnd(
		function() : ( stickyEnt )
		{




		}
	)

	bool hadLoS = true

	array<entity> ignoreArray	= HaloIgnoreArray()
	TraceResults initialTrace = TraceLine( halo.GetOrigin(), stickyEnt.GetOrigin(), ignoreArray, TRACE_MASK_VISIBLE, TRACE_COLLISION_GROUP_NONE )

	if(initialTrace.fraction < 1)
		hadLoS = false

	WaitFrame() 

	while ( true )
	{
		if( !IsValid( halo ) )
			return
		if( !IsValid( stickyEnt ) )
			return

		ignoreArray	= HaloIgnoreArray()
		TraceResults results = TraceLine( halo.GetOrigin(), stickyEnt.GetOrigin(), ignoreArray, TRACE_MASK_VISIBLE, TRACE_COLLISION_GROUP_NONE )
		if(	results.fraction < 1 )
		{





			return
		}

		WaitFrame()
	}
}

array<entity> function HaloIgnoreArray()
{
	array<entity> ignoreArray = GetPlayerArray_Alive()

	array<entity> haloShields = GetEntArrayByScriptName( HALO_SHIELD_SCRIPTNAME ) 
	foreach ( haloShield in haloShields )
	{
		if( !IsValid( haloShield ) )
			continue
		ignoreArray.append( haloShield )
	}

	array<entity> shadowShields = GetEntArrayByScriptName( FORGED_SHADOWS_SHIELD_NAME ) 
	foreach ( shadowShield in shadowShields )
	{
		if( !IsValid( shadowShield ) )
			continue
		ignoreArray.append( shadowShield )
	}

	array<entity> mobileShields = GetEntArrayByScriptName( MOBILE_SHIELD_SCRIPTNAME ) 
	foreach ( shieldWall in mobileShields )
	{
		if( !IsValid(shieldWall) )
			continue
		ignoreArray.append( shieldWall )
	}

	array<entity> thrownShields = GetEntArrayByScriptName( SHIELD_THROW_SCRIPTNAME ) 
	foreach ( shield in thrownShields )
	{
		if( !IsValid(shield) )
			continue
		ignoreArray.append( shield )
	}

	array<entity> bubbleShields = GetEntArrayByScriptName( BUBBLE_SHIELD_SCRIPTNAME ) 
	foreach ( bubble in bubbleShields )
	{
		if( !IsValid(bubble) )
			continue
		ignoreArray.append( bubble )
	}











	array<entity> holoEnts = GetPlayerDecoyArray() 
	ignoreArray.extend( holoEnts )

	return ignoreArray
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________HaloClientFunctions___________________________(){}
#endif


void function OnClientHaloCreated( entity halo )
{
	if ( halo.GetScriptName() != HALO_SHIELD_SCRIPTNAME )
		return

	thread HaloAmbientSound_Thread( halo )

	AddToAllowedAirdropDynamicEntities( halo )
	AddAirdropTraceIgnoreEnt( halo )
}

void function HaloAmbientSound_Thread( entity halo )
{
	Assert( IsNewThread(), "Must be threaded off" )
	EndSignal( halo, "OnDeath", "OnDestroy" )

	wait file.activationDelay

	var ambientLoop = EmitSoundOnSphere( halo.GetOrigin(), file.haloRadius, HALO_PERIMETER_SOUND, true )

	OnThreadEnd(
		function() : ( halo, ambientLoop )
		{
			StopSound( ambientLoop )
		}
	)

	WaitForever()
}

void function WeaponActiveThread_Client( entity owner, entity weapon )
{
	EndSignal( owner, "OnDeath", "OnDestroy", "EndRadiusPreview" )
	EndSignal( weapon, "OnDestroy" )

	wait 0.2

	int ringFX = StartParticleEffectInWorldWithHandle( GetParticleSystemIndex( HALO_RADIUS_PREVIEW_FX ), ZERO_VECTOR, ZERO_VECTOR )

	EffectSetControlPointVector( ringFX, 2, HALO_RADIUS_PREVIEW_COLOR )
	EffectSetControlPointVector( ringFX, 1, <file.haloRadius, file.haloRadius, file.haloRadius> )

	OnThreadEnd(
		function() : ( owner, ringFX, weapon)
		{
			if( EffectDoesExist( ringFX ) )
			{
				EffectStop( ringFX, true, false )
			}

			if( IsValid( weapon ) )
			{
				weapon.ClearIndicatorEffectOverrides()
			}
		}
	)

	while( IsValid( ringFX ) )
	{
		vector predictedImpactPos = weapon.GetMostRecentGrenadeImpactPos()
		EffectSetControlPointVector( ringFX, 0, predictedImpactPos )

		WaitFrame()
	}
}

void function Halo_HealVisualsEnabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( ent != GetLocalViewPlayer() )
		return

	entity player = ent

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	int fastHealsEnabled = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( HALO_HEAL_FX_1P ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( fastHealsEnabled, true )
	EffectSetControlPointVector( fastHealsEnabled, 1, <1, 1, 1> )

	EmitSoundOnEntity( player, HALO_APPLY_FAST_HEAL_SOUND )

	thread Halo_TrackBoostedRuiState( player )
}

void function Halo_HealVisualsDisabled( entity ent, int statusEffect, bool actuallyChanged )
{
	if ( ent != GetLocalViewPlayer() )
		return

	entity player = ent

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	int fastHealsDisabled = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( HALO_HEAL_FX_1P ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( fastHealsDisabled, true )
	EffectSetControlPointVector( fastHealsDisabled, 1, <1, 1, 1> )

	EmitSoundOnEntity( player, HALO_REMOVE_FAST_HEAL_SOUND )

	RuiSetBool( GetDpadMenuRui(), "isBoosted", false )
}

void function Halo_TrackBoostedRuiState( entity player )
{
	EndSignal( player, "OnDeath", "OnDestroy" )

	OnThreadEnd(
		function() : ()
		{
			RuiSetBool( GetDpadMenuRui(), "isBoosted", false )
		}
	)

	while( StatusEffect_HasSeverity( player, eStatusEffect.halo_visuals ) )
	{
		RuiSetBool( GetDpadMenuRui(), "isBoosted", true )
		RuiSetFloat3( GetDpadMenuRui(), "boostedColor", SrgbToLinear( < 0.0, 1.0, 0.73 > ) )

		WaitFrame()
	}
}

