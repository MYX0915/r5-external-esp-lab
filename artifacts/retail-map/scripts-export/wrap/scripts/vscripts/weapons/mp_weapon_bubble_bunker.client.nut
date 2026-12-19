global function MpWeaponBubbleBunker_Init

global function OnWeaponTossReleaseAnimEvent_WeaponBubbleBunker
global function OnWeaponTossPrep_WeaponBubbleBunker
global function OnWeaponOwnerChanged_WeaponBubbleBunker




global function GibraltarIsInDome
global function InDomeShield
global function BubbleBunker_ShouldGibraltarGiveFastRevive


global function ServerToClient_StopThunderDomeClientAudio


global const string GIBRALTAR_DOME_SCRIPTNAME = "gibraltar_dome_shield"
global const string BUBBLE_BUNKER_MOVER_SCRIPTNAME = "Gibraltar_BubbleShield_mover"
global const string BUBBLE_BUNKER_WEAPON_NAME = "mp_weapon_bubble_bunker"

const float BUBBLE_BUNKER_DEPLOY_DELAY = 1.0
const float BUBBLE_BUNKER_DURATION_WARNING = 5.0

const bool BUBBLE_BUNKER_DAMAGE_ENEMIES = false

const float BUBBLE_BUNKER_ANGLE_LIMIT = 0.55

const asset BUBBLE_BUNKER_BEAM_FX = $"P_wpn_BBunker_beam"
const asset BUBBLE_BUNKER_BEAM_END_FX = $"P_wpn_BBunker_beam_end"
const asset BUBBLE_BUNKER_SHIELD_FX = $"P_wpn_BBunker_shield"
const asset BUBBLE_BUNKER_SHIELD_COLLISION_MODEL = $"mdl/fx/bb_shield.rmdl"
const asset BUBBLE_BUNKER_SHIELD_PROJECTILE = $"mdl/props/gibraltar_bubbleshield/gibraltar_bubbleshield.rmdl"

const asset BUBBLE_BUNKER_SHIELD_COLLISION_MODEL_SMALL = $"mdl/fx/bb_shield_small.rmdl"
const asset BUBBLESHIELD_FX_ASSET_SMALL = $"P_wpn_BBunker_shield_small"
const asset BUBBLE_BUNKER_SMALL_BEAM_FX = $"P_wpn_BBunker_beam_small"
const asset BUBBLE_BUNKER_SMALL_BEAM_END_FX = $"P_wpn_BBunker_beam_small_end"
const string BUBBLE_BUNKER_SOUND_ENDING_UPGRADE = "Gibraltar_BabyBubbleShield_LegendUpgrade_Ending"
const string BUBBLE_BUNKER_SOUND_FINISH_UPGRADE = "Gibraltar_BabyBubbleShield_LegendUpgrade_Deactivate"






const string BUBBLE_BUNKER_SOUND_ENDING = "Gibraltar_BubbleShield_Ending"
const string BUBBLE_BUNKER_SOUND_FINISH = "Gibraltar_BubbleShield_Deactivate"

const BUBBLE_BUNKER_THROW_POWER = 800.0
const BUBBLE_BUNKER_RADIUS = 240 

const string GIBRALTAR_IS_TEAMMATE_NETVAR = "isGibraltarTeammate"
const asset THUNDER_DOME_FX = $"P_wpn_BBunker_beam_thunder"
const asset HEALING_DOME_FX = $"P_wpn_BBunker_beam_heal"
const asset EMP_WARNING_FX_3P = $"P_emp_body_human"
const asset HALO_HEAL_FX_1P = $"P_LLR_ult_boost_screen"
const string HALO_APPLY_FAST_HEAL_SOUND = "Gibraltar_BubbleShield_DomeHealing_Enter_1p"
const string HALO_REMOVE_FAST_HEAL_SOUND = "Gibraltar_BubbleShield_DomeHealing_Exit_1p"
const string THUNDER_DOME_LOOP_3P = "Gibraltar_BubbleShield_ThunderDome_Loop_3p"
const string THUNDER_DOME_HIT_DEACTIVATE_3P = "Gibraltar_BubbleShield_ThunderDome_HitDeactivate_3p"
const string THUNDER_DOME_PLAYER_DAMAGE_1P = "Gibraltar_BubbleShield_ThunderDome_PlayerDamage_1p"
const string THUNDER_DOME_PLAYER_DAMAGE_3P = "Gibraltar_BubbleShield_ThunderDome_PlayerDamage_3p"
const string THUNDER_DOME_LOOP_PERIMETER_3P = "Gibraltar_BubbleShield_ThunderDome_Loop_Perimeter_3p"
const string HEALING_DOME_LOOP_3P = "Gibraltar_BubbleShield_DomeHealing_Loop_3p"

struct
{
	int thunderDomeDamage = 50
	float empDuration = 1.5
	float thunderDomeTriggerDelay = 0.25
} tuning








struct
{






	var inBubbleRui

} file



void function MpWeaponBubbleBunker_Init()
{
	PrecacheParticleSystem( BUBBLE_BUNKER_BEAM_END_FX )
	PrecacheParticleSystem( BUBBLE_BUNKER_BEAM_FX )
	PrecacheParticleSystem( BUBBLE_BUNKER_SHIELD_FX )
	PrecacheParticleSystem( THUNDER_DOME_FX )
	PrecacheParticleSystem( HEALING_DOME_FX )
	PrecacheParticleSystem( EMP_WARNING_FX_3P )
	PrecacheModel( BUBBLE_BUNKER_SHIELD_COLLISION_MODEL )
	PrecacheModel( BUBBLE_BUNKER_SHIELD_PROJECTILE )

	PrecacheScriptString( GIBRALTAR_DOME_SCRIPTNAME )
	PrecacheScriptString( BUBBLE_BUNKER_MOVER_SCRIPTNAME )

	PrecacheParticleSystem( BUBBLESHIELD_FX_ASSET_SMALL )
	PrecacheParticleSystem( BUBBLE_BUNKER_SMALL_BEAM_FX )
	PrecacheParticleSystem( BUBBLE_BUNKER_SMALL_BEAM_END_FX )
	PrecacheModel( BUBBLE_BUNKER_SHIELD_COLLISION_MODEL_SMALL )











	RegisterTuningStruct( "tuning", "gibraltar_thunder_" )

	Remote_RegisterClientFunction( "ServerToClient_StopThunderDomeClientAudio", "entity" )
	RegisterNetworkedVariable( GIBRALTAR_IS_TEAMMATE_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_BOOL )


		AddCreateCallback( "prop_dynamic", OnClientBubbleCreated )

		StatusEffect_RegisterEnabledCallback( eStatusEffect.bubble_bunker, InsideBubbleBunker )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.bubble_bunker, LeftBubbleBunker )

		RegisterSignal( "EndAmbientLoopAudio" )


}

float function BubbleBunker_BaseScaler()
{
	return GetCurrentPlaylistVarFloat( "passive_upgrade_gibraltar_bunker_throw_base_scaler", 1.0 )
}

float function BubbleBunker_UpgradedScaler()
{
	return GetCurrentPlaylistVarFloat( "passive_upgrade_gibraltar_bunker_throw_upgraded_scaler", 1.1 )
}

float function BubbleBunker_GetThrowPower( entity player )
{
	float result = BUBBLE_BUNKER_THROW_POWER

	if( LegendUpgrades_IsEnabled() )
	{
		result *= BubbleBunker_BaseScaler()
	}

	return result
}

var function OnWeaponTossReleaseAnimEvent_WeaponBubbleBunker( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	int ammoReq = weapon.GetAmmoPerShot()
	weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )

	entity deployable = ThrowDeployable( weapon, attackParams, BubbleBunker_GetThrowPower( weapon.GetOwner() ), OnBubbleBunkerPlanted, null, null )
	if ( deployable )
	{
		entity player = weapon.GetWeaponOwner()
		PlayerUsedOffhand( player, weapon, true, deployable )





















	}

	return ammoReq
}

void function OnWeaponTossPrep_WeaponBubbleBunker( entity weapon, WeaponTossPrepParams prepParams )
{
	weapon.EmitWeaponSound_1p3p( GetGrenadeDeploySound_1p( weapon ), GetGrenadeDeploySound_3p( weapon ) )
}

void function OnWeaponOwnerChanged_WeaponBubbleBunker( entity weapon, WeaponOwnerChangedParams wocp )
{








}

void function OnBubbleBunkerPlanted( entity projectile, DeployableCollisionParams collisionParams )
{































































}


































































































































































































































































































































































































































































































































































































































bool function GibraltarIsInDome( entity player )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_ADS_SHIELD ) )
		return false

	return InDomeShield( player )
}

bool function InDomeShield( entity player )
{
	return StatusEffect_HasSeverity( player, eStatusEffect.bubble_bunker )
}

bool function BubbleBunker_ShouldGibraltarGiveFastRevive( entity player )
{
	return GibraltarIsInDome( player ) && GetCurrentPlaylistVarBool( "gibraltar_fast_revive", true )
}


void function OnClientBubbleCreated( entity bubble )
{
	if ( bubble.GetScriptName() != GIBRALTAR_DOME_SCRIPTNAME )
		return

	entity owner = bubble.GetOwner()

	if( !IsValid( owner ) )
		return

	if( PlayerHasPassive( owner, ePassives.PAS_TAC_UPGRADE_TWO ) )
		thread BubbleAmbientSound_Thread( bubble )
}

void function BubbleAmbientSound_Thread( entity bubble )
{
	Assert( IsNewThread(), "Must be threaded off" )
	EndSignal( bubble, "OnDeath", "OnDestroy", "EndAmbientLoopAudio" )

	var ambientLoop = EmitSoundOnSphere( bubble.GetOrigin(), BUBBLE_BUNKER_RADIUS, THUNDER_DOME_LOOP_PERIMETER_3P, true )

	OnThreadEnd(
		function() : ( ambientLoop )
		{
			StopSound( ambientLoop )
		}
	)

	WaitForever()
}

void function ServerToClient_StopThunderDomeClientAudio( entity projectile )
{
	if( IsValid( projectile ) )
	{
		projectile.Signal( "EndAmbientLoopAudio" )
	}
}
void function InsideBubbleBunker( entity ent, int statusEffect, bool actuallyChanged )
{
	if( !BubbleBunkerStatusChanged( ent, actuallyChanged ) )
		return

	if( !ent.GetPlayerNetBool( GIBRALTAR_IS_TEAMMATE_NETVAR ) )
		return

	if ( file.inBubbleRui != null )
		return

	thread ActivateBoostedRui( ent, statusEffect )

	entity cockpit = ent.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	int fastHealsEnabled = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( HALO_HEAL_FX_1P ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( fastHealsEnabled, true )
	EffectSetControlPointVector( fastHealsEnabled, 1, <1, 1, 1> )

	EmitSoundOnEntity( ent, HALO_APPLY_FAST_HEAL_SOUND )

	




}

void function ActivateBoostedRui( entity ent, int statusEffect )
{
	EndSignal( ent, "OnDeath", "OnDestroy" )

	while( StatusEffect_HasSeverity( ent, statusEffect ) )
	{
		int kitType = Consumable_GetLocalViewPlayerSelectedConsumableType()

		if( kitType == 3 || kitType == 0 )
		{
			RuiSetBool( GetDpadMenuRui(), "isBoosted", true )
			RuiSetFloat3( GetDpadMenuRui(), "boostedColor", SrgbToLinear( < 0.0, 0.8227857543962835, 1.0 > ) )
		}
		else
		{
			RuiSetBool( GetDpadMenuRui(), "isBoosted", false )
		}

		WaitFrame()
	}
}

void function LeftBubbleBunker( entity ent, int statusEffect, bool actuallyChanged )
{
	if( !BubbleBunkerStatusChanged( ent, actuallyChanged ) )
		return

	if( !ent.GetPlayerNetBool( GIBRALTAR_IS_TEAMMATE_NETVAR ) )
		return

	RuiSetBool( GetDpadMenuRui(), "isBoosted", false )

	entity cockpit = ent.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	int fastHealsDisabled = StartParticleEffectOnEntity( cockpit, GetParticleSystemIndex( HALO_HEAL_FX_1P ), FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( fastHealsDisabled, true )
	EffectSetControlPointVector( fastHealsDisabled, 1, <1, 1, 1> )

	EmitSoundOnEntity( ent, HALO_REMOVE_FAST_HEAL_SOUND )

	if ( file.inBubbleRui != null )
	{
		RuiDestroyIfAlive( file.inBubbleRui )
		file.inBubbleRui = null
	}
}

bool function BubbleBunkerStatusChanged( entity ent, bool actuallyChanged )
{
	entity viewPlayer = GetLocalViewPlayer()
	if( ent != viewPlayer || !actuallyChanged )
		return false

	return true
}

