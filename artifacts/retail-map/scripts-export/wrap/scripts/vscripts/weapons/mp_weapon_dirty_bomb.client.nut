global function MpWeaponDirtyBomb_Init

global function OnWeaponTossReleaseAnimEvent_weapon_dirty_bomb
global function OnWeaponTossPrep_weapon_dirty_bomb











global function HasCausticTrapHealthEnabled


global const string DIRTY_BOMB_SCRIPTNAME = "caustic_trap"
global const string CAUSTIC_DIRTY_BOMB_WEAPON_CLASS_NAME = "mp_weapon_dirty_bomb"
global const string DIRTY_BOMB_CLOUD_HOST_SCRIPTNAME = "caustic_trap_cloud_host"


const asset DIRTY_BOMB_CANISTER_MODEL = $"mdl/props/caustic_gas_tank/caustic_gas_tank.rmdl"
const asset DIRTY_BOMB_CANISTER_FRIENDLY_MODEL = $"mdl/props/caustic_gas_tank/caustic_gas_tank_friendly.rmdl"
global const asset DIRTY_BOMB_INDICATOR_MODEL = $"mdl/hud/grenade_indicator/caustic_barrel_indicator.rmdl"


const asset DIRTY_BOMB_CANISTER_EXP_FX = $"P_meteor_trap_EXP"
const asset DIRTY_BOMB_CANISTER_FX_ALL = $"P_gastrap_start"
const asset DIRTY_BOMB_CANISTER_EXPLODE_FX = $"P_gastrap_destroyed"


const string DIRTY_BOMB_WARNING_SOUND = "weapon_vortex_gun_explosivewarningbeep"
const string DIRTY_BOMB_CANISTER_EXPLODE_SOUND = "GasTrap_Destroyed_Explo"
const float DIRTY_BOMB_RING_DMG_FRAC	= 0.2


const float DIRTY_BOMB_TRACE_HEIGHT_END_OFFSET = 36
const float DIRTY_BOMB_GAS_FX_HEIGHT = 45.0
const float DIRTY_BOMB_GAS_CLOUD_HEIGHT = 48.0
const float DIRTY_BOMB_PUSH_CHECK_INTERVAL = 0.25
const float DIRTY_BOMB_PUSH_DISTANCE_EPSILON = 1.0 / 16.0

struct DirtyBombPlacementInfo
{
	vector origin
	vector angles
	entity parentTo
	bool   doDeployAnim = true

	entity originalProjectile
}

struct
{







	array< entity > canistersToActivate
} file

struct
{
	bool trapHealthEnabled = true
	bool enemiesCanPreDestroyTraps = false

	int warmupHealth = 100



	int health = 225
	int healthUpgraded = 200
	float ringDamageFrac = 0.2

	int maxCanisters = 6
	int upgradeAdditionalCanisters = 2

	float gasRadius = 300.0
	float detectionRadius = 260.0

	float gasDuration = 22.0 
	float gasDurationNoHealth = 25.0 
	float noSpawnRadius = 256.0

	float throwPower = 1.0

	float activationDelay = 0.8

	bool useFriendlyModel = true

} tuning

void function MpWeaponDirtyBomb_Init()
{
	RegisterTuningStruct( "tuning", "caustic_trap_" )

	DirtyBombPrecache()





	PrecacheModel( DIRTY_BOMB_INDICATOR_MODEL )


		AddCreateCallback( "prop_script", DirtyBomb_OnPropScriptCreated )

		AddCallback_MinimapEntShouldCreateCheck_Scriptname( DIRTY_BOMB_SCRIPTNAME, Minimap_DontCreateRuisForEnemies )
		RegisterMinimapPackage( "prop_script", eMinimapObject_prop_script.DIRTY_BOMB, MINIMAP_OBJECT_RUI, MinimapPackage_DirtyBomb, FULLMAP_OBJECT_RUI, MinimapPackage_DirtyBomb )

}


void function DirtyBombPrecache()
{
	RegisterSignal( "DirtyBomb_Detonated" )
	RegisterSignal( "DirtyBomb_PickedUp" )
	RegisterSignal( "DirtyBomb_Disarmed" )
	RegisterSignal( "DirtyBomb_Active" )

	PrecacheScriptString( DIRTY_BOMB_SCRIPTNAME )
	if ( tuning.trapHealthEnabled )
		PrecacheScriptString( DIRTY_BOMB_CLOUD_HOST_SCRIPTNAME )

	PrecacheParticleSystem( DIRTY_BOMB_CANISTER_EXP_FX )
	PrecacheParticleSystem( DIRTY_BOMB_CANISTER_FX_ALL )
	if ( tuning.trapHealthEnabled )
        PrecacheParticleSystem( DIRTY_BOMB_CANISTER_EXPLODE_FX )
	PrecacheModel( DIRTY_BOMB_CANISTER_MODEL )

	if ( tuning.useFriendlyModel )
		PrecacheModel( DIRTY_BOMB_CANISTER_FRIENDLY_MODEL )


        RegisterSignal( "DirtyBomb_StopPlacementProxy" )

}

bool function HasCausticTrapHealthEnabled()
{
	return tuning.trapHealthEnabled
}





















































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































float function DirtyBomb_GetCloudOverallRadius()
{
	return tuning.gasRadius
}


void function DirtyBomb_OnGainFocus( entity ent )
{
	if ( !IsValid( ent ) )
		return

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	if ( player == ent.GetBossPlayer() && ent.GetScriptName() == DIRTY_BOMB_SCRIPTNAME )
	{
		CustomUsePrompt_SetText( Localize( "#QUICK_PACKUP_PROMPT" ) )
		CustomUsePrompt_Show( ent )
	}
}

void function DirtyBomb_OnLoseFocus( entity ent )
{
	CustomUsePrompt_ClearForAny()
}

void function DirtyBomb_OnPropScriptCreated( entity ent )
{
	switch ( ent.GetScriptName() )
	{
		case DIRTY_BOMB_SCRIPTNAME:
			AddEntityCallback_GetUseEntOverrideText( ent, DirtyBomb_UseTextOverride )
			SetCallback_ShouldUseBlockReloadCallback( ent, Perk_QuickPackup_ShoudUseBlockReload )
			break

		case DIRTY_BOMB_CLOUD_HOST_SCRIPTNAME:
			const float THREAT_INDICATOR_BUFFER_RADIUS = 150
			ShowGrenadeArrow( GetLocalViewPlayer(), ent, tuning.gasRadius + THREAT_INDICATOR_BUFFER_RADIUS, 0, true, eThreatIndicatorVisibility.INDICATOR_SHOW_TO_ENEMIES )
			SetAllowForKillreplayProjectileCam( ent )
			SetCustomKillreplayChaseCamFromWeaponClass( ent, CAUSTIC_DIRTY_BOMB_WEAPON_CLASS_NAME )
			break
	}
}

string function DirtyBomb_UseTextOverride( entity ent )
{
	entity player = GetLocalViewPlayer()

	if ( player.IsTitan() )
		return "#WPN_DIRTY_BOMB_NO_INTERACTION"

	if ( player == ent.GetBossPlayer() )
	{
		return ""
	}

	return "#WPN_DIRTY_BOMB_NO_INTERACTION"
}






var function OnWeaponTossReleaseAnimEvent_weapon_dirty_bomb( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	int ammoReq = weapon.GetAmmoPerShot()
	weapon.EmitWeaponSound_1p3p( GetGrenadeThrowSound_1p( weapon ), GetGrenadeThrowSound_3p( weapon ) )

	vector angularVelocity = <0,0,500>
	entity deployable = ThrowDeployable( weapon, attackParams, tuning.throwPower, OnDirtyBombPlanted, null, angularVelocity )
	if ( deployable )
	{
		entity player = weapon.GetWeaponOwner()
		PlayerUsedOffhand( player, weapon )




















	}

	return ammoReq
}


void function OnWeaponTossPrep_weapon_dirty_bomb( entity weapon, WeaponTossPrepParams prepParams )
{
	weapon.EmitWeaponSound_1p3p( GetGrenadeDeploySound_1p( weapon ), GetGrenadeDeploySound_3p( weapon ) )
}


void function RestoreDirtyBombAmmo( entity owner )
{
	if ( IsAlive( owner ) )
	{
		entity weapon = owner.GetOffhandWeapon( eOffhandInv.TACTICAL )
		if ( IsValid( weapon ) && weapon.GetWeaponClassName() == CAUSTIC_DIRTY_BOMB_WEAPON_CLASS_NAME )
		{
			Weapon_AddSingleCharge( weapon )
		}
	}
}


void function OnDirtyBombPlanted( entity projectile, DeployableCollisionParams cp )
{





































}


void function MinimapPackage_DirtyBomb( entity ent, var rui )
{
#if MINIMAP_DEBUG
		printt( "Adding 'rui/hud/tactical_icons/tactical_caustic' icon to minimap" )
#endif
	RuiSetImage( rui, "defaultIcon", $"rui/hud/tactical_icons/tactical_caustic" )
	RuiSetImage( rui, "clampedDefaultIcon", $"rui/hud/tactical_icons/tactical_caustic" )
	RuiSetBool( rui, "useTeamColor", false )
	RuiSetFloat( rui, "iconBlend", 0.0 )
}

