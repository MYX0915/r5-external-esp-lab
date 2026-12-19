global function MpAbilitySpikeStrip_Init
global function OnWeaponDeactivate_ability_spike_strip
global function OnProjectileCollision_ability_spike_strip
global function OnWeaponTossReleaseAnimEvent_ability_spike_strip
global function OnWeaponPrimaryAttack_ability_spike_strip
global function CanReclaimSpikeTrap








global function OnClientAnimEvent_ability_spike_strip



const asset SPIKE_STRIP_MUZZLE_FLASH_FP = $"P_wpn_mflash_bang_rocket_FP"
const asset SPIKE_STRIP_MUZZLE_FLASH_3P = $"P_wpn_mflash_bang_rocket"
const asset SPIKE_STRIP_SPLASH_FX = $"P_ferro_spike_main_active_AR_oneshot"
const asset SPIKE_STRIP_SPIKE_DORMANT = $"mdl/fx/ferrofluid_tac_calm_side_01.rmdl"
const asset SPIKE_STRIP_SPIKE_L_CORNER_DORMANT = $"mdl/fx/ferrofluid_tac_calm_side_L.rmdl"
const asset SPIKE_STRIP_SPIKE_R_CORNER_DORMANT = $"mdl/fx/ferrofluid_tac_calm_side_R.rmdl"
const asset SPIKE_STRIP_SPIKE_L_CORNER_ACTIVE = $"mdl/fx/ferrofluid_tac_spike_side_L.rmdl"
const asset SPIKE_STRIP_SPIKE_R_CORNER_ACTIVE = $"mdl/fx/ferrofluid_tac_spike_side_R.rmdl"
const asset SPIKE_STRIP_SPIKE_ACTIVE = $"mdl/fx/ferrofluid_tac_spike_side_01.rmdl"
const asset SPIKE_STRIP_SPIKE_CORE_DORMANT = $"mdl/fx/ferrofluid_tac_calm_core_01.rmdl"
const asset SPIKE_STRIP_SPIKE_CORE_ACTIVE = $"mdl/fx/ferrofluid_tac_spike_core_01.rmdl"
const asset SPIKE_STRIP_CORE_DORMANT_FX = $"P_ferro_spike_main"
const asset SPIKE_STRIP_CORE_ACTIVE_FX = $"P_ferro_spike_main_active"

const asset SPIKE_STRIP_CORE_DORMANT_SMALL_FX = $"P_ferro_spike_main_small"
const asset SPIKE_STRIP_CORE_ACTIVE_SMALL_FX = $"P_ferro_spike_main_active_small"

const asset SPIKE_STRIP_SPIKE_DORMANT_AR = $"mdl/fx/ferrofluid_tac_spike_side_01_ar.rmdl"
const asset SPIKE_STRIP_SPIKE_L_CORNER_DORMANT_AR = $"mdl/fx/ferrofluid_tac_calm_side_L_ar.rmdl"
const asset SPIKE_STRIP_SPIKE_R_CORNER_DORMANT_AR = $"mdl/fx/ferrofluid_tac_calm_side_R_ar.rmdl"
const asset SPIKE_STRIP_SPIKE_CORE_DORMANT_AR = $"mdl/fx/ferrofluid_tac_calm_core_01_ar.rmdl"
const asset SPIKE_STRIP_AR_FX = $"P_ferro_tac_ar"
const asset SPIKE_STRIP_ORB_IDLE_3P_FX = $"P_ferro_tac_orb_idle_3p"


const string SPIKE_STRIP_GO_ACTIVE_SFX = "Catalyst_Tactical_Activate_FerroSpikes_3p"
const string SPIKE_STRIP_GO_DORMANT_SFX = "Catalyst_Tactical_Activate_BackToCalm_3p"
const string SPIKE_STRIP_ACTIVE_IDLE_SFX = "Catalyst_Tactical_Idle_HarmfulStage_3p"
const string SPIKE_STRIP_DORMANT_IDLE_SFX = "Catalyst_Tactical_Idle_CalmStage_3p"
const string SPIKE_STRIP_EXPLOSION_SFX = "Catalyst_Tactical_Land_Explo_3p"
const string SPIKE_STRIP_PLAYER_DAMAGE_1P = "flesh_catalyst_Tac_ferrospikes_damage_1p"
const string SPIKE_STRIP_PLAYER_DAMAGE_3P = "flesh_catalyst_Tac_ferrospikes_damage_3p"
const string SPIKE_STRIP_DISSOLVE_3P = "Catalyst_Tactical_Dissolve_3p"
const string SPIKE_STRIP_DESTROY_3P = "Catalyst_Tactical_Destroy_3p"
const float SPIKE_STRIP_SFX_Z_OFFSET = 20.0

const float SPIKE_STRIP_IDLE_SFX_SEEK_SHIFT = 0.5
const float SPIKE_STRIP_IDLE_SFX_SEEK_VARIANCE = 0.15
const float SPIKE_STRIP_ACTIVE_IDLE_SFX_REPEAT_TIME = 18.0   
const float SPIKE_STRIP_DORMANT_IDLE_SFX_REPEAT_TIME = 18.0  


global const string SPIKE_STRIP_CORE_SPIKE_NAME = "core_spike_target_name"
const string SPIKE_STRIP_USE_ENTITY_NAME = "core_spike_use_entity"
const string SPIKE_STRIP_INFO_CLASS_NAME = "spike_strip_info"
const string KILL_CLIENT_THREAD_SIGNAL = "spike_strip_kill_client_thread"
global const string SPIKE_STRIP_WEAPON_NAME = "mp_ability_spike_strip"
const string SPIKE_STRIP_EXPLOSION_IMPACT_TABLE = "exp_ferro_tac_SM"
global const string SIG_SPIKE_STRIP_DESTROY = "spike_strip_destroy"


const vector SPIKE_STRIP_PRE_SPIKE_FX_COLOR = < 0, 0, 0>
const vector FRIENDLY_SPIKE_COLOR = <80, 150, 255>
const vector ENEMY_SPIKE_COLOR = <255, 32, 10>
const vector NON_THREATENING_SPIKE_COLOR = <10, 10, 10>
const float FRIENDLY_OUTLINE_COLOR = 0.1
const float ENEMY_OUTLINE_COLOR = 1.0

const array< vector > SPIKE_STRIP_TEST_OFFSETS = [ < 0, 0, 25 >, < 60, 60 , 25 >, < -60, 60 , 25 >, < 60, -60 , 25 >, < -60, -60 , 25 > , < 60, 0 , 25 >, < -60, 0 , 25 >, < 0, -60 , 25 >, < 0, 60 , 25 > ]

const bool SPIKE_STRIP_DEBUG = false

struct SpikeData
{
	vector startPos
	entity moveParent
	vector angles
	asset model = SPIKE_STRIP_SPIKE_DORMANT
	bool valid
}

enum eSpikePlantType
{
	NONE,
	CORE,
	WAITING_FOR_PLANT_TEST,
	SUCCESS,
	FAIL_STANDARD,
	FAIL_SURFACE_PLANT,
	FAIL_CORE_NOT_VISIBLE
}

struct SpikeListNode
{
	int grid_XPos
	int grid_YPos
}

struct SpikeGridCellState
{
	SpikeData spikeRef
	int plantResult = eSpikePlantType.NONE
	float plantTestHeight = 0.0
}

struct MoveSlowData
{
	int handle
	int refCount
}

struct SpikeGridData
{
	int gridLength
	int gridWidth
	int gridLengthAdjusted
	int gridWidthAdjusted
}

enum eSpikeState
{
	HIDDEN,
	DORMANT,
	ACTIVE
}

struct
{







	array< entity > upgradedFrenzySpikeCoreArray

	table< asset, asset > altModelTable
	table< entity, entity > totemToInfoEntTable
	table< asset, asset > arModelTable
} file

struct
{
	
	int maxTraps = 3
	float spikeDelay = 1.0
	int numSpikesInLine = 4
	int numSpikesWidth = 2
	float placementAngleDOTMax = DOT_45DEGREE
	float detectionRadius = 350.0
	float spikeScaleDormant = 1.0
	float spikeScaleActive = 1.0
	float spikeScaleAR = 2.0
	float spikeDistanceFromCoreThresholdSQR = 250 * 250

	
	float spikeDamage = 15.0

	

	int upgradeFrenzyNumSpikesInLine = 2
	int upgradeFrenzyNumSpikesWidth = 1

	int upgradeMaxTraps = 4
	float upgradeHiddenDetectionRadius = 330.0
	float upgradeSoleSpikeDelay = 0.5
	float upgradeSoleSpikeDamage = 20.0










































		float spikeDelayBeforeExpanding = 0.3

} tuning

void function MpAbilitySpikeStrip_Init()
{
	RegisterTuningStruct( "tuning", "catalyst_spike_strip_" )

	PrecacheScriptString( SPIKE_STRIP_CORE_SPIKE_NAME )
	PrecacheScriptString( SPIKE_STRIP_USE_ENTITY_NAME )
	PrecacheModel( SPIKE_STRIP_SPIKE_CORE_DORMANT )
	PrecacheModel( SPIKE_STRIP_SPIKE_CORE_ACTIVE )
	PrecacheModel( SPIKE_STRIP_SPIKE_DORMANT )
	PrecacheModel( SPIKE_STRIP_SPIKE_L_CORNER_DORMANT )
	PrecacheModel( SPIKE_STRIP_SPIKE_R_CORNER_DORMANT )
	PrecacheModel( SPIKE_STRIP_SPIKE_L_CORNER_ACTIVE )
	PrecacheModel( SPIKE_STRIP_SPIKE_R_CORNER_ACTIVE )
	PrecacheModel( SPIKE_STRIP_SPIKE_ACTIVE )
	PrecacheModel( SPIKE_STRIP_SPIKE_DORMANT_AR )
	PrecacheModel( SPIKE_STRIP_SPIKE_L_CORNER_DORMANT_AR )
	PrecacheModel( SPIKE_STRIP_SPIKE_R_CORNER_DORMANT_AR )
	PrecacheModel( SPIKE_STRIP_SPIKE_CORE_DORMANT_AR )
	PrecacheParticleSystem( SPIKE_STRIP_SPLASH_FX )
	PrecacheParticleSystem( SPIKE_STRIP_CORE_DORMANT_FX )

	PrecacheParticleSystem( SPIKE_STRIP_CORE_DORMANT_SMALL_FX )
	PrecacheParticleSystem( SPIKE_STRIP_CORE_ACTIVE_SMALL_FX )

	PrecacheParticleSystem( SPIKE_STRIP_CORE_ACTIVE_FX )
	PrecacheParticleSystem( SPIKE_STRIP_AR_FX )
	PrecacheParticleSystem( SPIKE_STRIP_ORB_IDLE_3P_FX )
	PrecacheImpactEffectTable( SPIKE_STRIP_EXPLOSION_IMPACT_TABLE )
	RegisterSignal( KILL_CLIENT_THREAD_SIGNAL )

	Remote_RegisterServerFunction( "ClientCallback_TryPickupSpikeStrip", "typed_entity", "prop_ferro_prop" )

	file.altModelTable[ SPIKE_STRIP_SPIKE_CORE_DORMANT ]     <- SPIKE_STRIP_SPIKE_CORE_ACTIVE
	file.altModelTable[ SPIKE_STRIP_SPIKE_DORMANT ]          <- SPIKE_STRIP_SPIKE_ACTIVE
	file.altModelTable[ SPIKE_STRIP_SPIKE_L_CORNER_DORMANT ] <- SPIKE_STRIP_SPIKE_L_CORNER_ACTIVE
	file.altModelTable[ SPIKE_STRIP_SPIKE_R_CORNER_DORMANT ] <- SPIKE_STRIP_SPIKE_R_CORNER_ACTIVE
	file.arModelTable[ SPIKE_STRIP_SPIKE_CORE_DORMANT ]     <- SPIKE_STRIP_SPIKE_CORE_DORMANT_AR
	file.arModelTable[ SPIKE_STRIP_SPIKE_DORMANT ]          <- SPIKE_STRIP_SPIKE_DORMANT_AR
	file.arModelTable[ SPIKE_STRIP_SPIKE_L_CORNER_DORMANT ] <- SPIKE_STRIP_SPIKE_L_CORNER_DORMANT_AR
	file.arModelTable[ SPIKE_STRIP_SPIKE_R_CORNER_DORMANT ] <- SPIKE_STRIP_SPIKE_R_CORNER_DORMANT_AR


		AddTargetNameCreateCallback( SPIKE_STRIP_CORE_SPIKE_NAME, MainSpikeCreated )
		AddTargetNameCreateCallback( SPIKE_STRIP_USE_ENTITY_NAME, UseEntityCreated )
		AddCreateCallback( SPIKE_STRIP_INFO_CLASS_NAME, InfoEntityCreated )
		RegisterConCommandTriggeredCallback( "+scriptCommand5", OnCharacterButtonPressed )
		AddCallback_UseEntGainFocus( SpikeStrip_OnGainFocus )
		AddCallback_UseEntLoseFocus( SpikeStrip_OnLoseFocus )
		AddCallback_MinimapEntShouldCreateCheck_Targetname( SPIKE_STRIP_CORE_SPIKE_NAME, SpikeStrip_MinimapDontCreateRuisForEnemies )
		RegisterDefaultMinimapPackage( "prop_ferro_prop", $"", void function( entity ent, var rui ) {} )
		RegisterMinimapPackage( "prop_ferro_prop", eMinimapObject_prop_script.SPIKE_STRIP, MINIMAP_OBJECT_RUI, MinimapPackage_SpikeStrip, FULLMAP_OBJECT_RUI, MinimapPackage_SpikeStrip )


	RegisterSignal( SIG_SPIKE_STRIP_DESTROY )
}

float function GetUpgradedTriggerRadius()
{
	return tuning.upgradeHiddenDetectionRadius
}

int function GetMaxTraps( entity player )
{

	return PlayerHasFrenzyUpgrade( player ) ? tuning.upgradeMaxTraps : tuning.maxTraps



}

float function GetTriggerRadius()
{
	return tuning.detectionRadius
}

float function GetActivationDelay( entity player )
{
	if( PlayerHasPassive( player, ePassives.PAS_TAC_UPGRADE_THREE ) ) 
		return tuning.upgradeSoleSpikeDelay

	return tuning.spikeDelay
}

asset function GetSpikeDormantVFX( entity player )
{

	if( PlayerHasFrenzyUpgrade( player ) )
	{
		return SPIKE_STRIP_CORE_DORMANT_SMALL_FX
	}


	return SPIKE_STRIP_CORE_DORMANT_FX
}

asset function GetSpikeActiveVFX( entity player )
{

	if( PlayerHasFrenzyUpgrade( player ) )
	{
		return SPIKE_STRIP_CORE_ACTIVE_SMALL_FX
	}


	return SPIKE_STRIP_CORE_ACTIVE_FX
}

float function GetDamage( entity player )
{
	if( PlayerHasPassive( player, ePassives.PAS_TAC_UPGRADE_THREE ) )
		return tuning.upgradeSoleSpikeDamage

	return tuning.spikeDamage
}

SpikeGridData function GetSpikeGridData( entity owner, entity totem )
{
	SpikeGridData returnData

	bool playerHasFrenzyUpgrade = file.upgradedFrenzySpikeCoreArray.contains( totem )
	returnData.gridLength = playerHasFrenzyUpgrade ? tuning.upgradeFrenzyNumSpikesInLine : tuning.numSpikesInLine
	returnData.gridWidth = playerHasFrenzyUpgrade ? tuning.upgradeFrenzyNumSpikesWidth : tuning.numSpikesWidth





	returnData.gridLengthAdjusted = ( returnData.gridLength * 2 ) + 1
	returnData.gridWidthAdjusted = ( returnData.gridWidth * 2 ) + 1

	return returnData
}

bool function PlayerHasHiddenSpikes( entity player )
{
	return IsValid( player ) && player.HasPassive( ePassives.PAS_LOCKDOWN ) && player.HasPassive( ePassives.PAS_TAC_UPGRADE_ONE ) 	
}


bool function PlayerHasFrenzyUpgrade( entity player )
{
	return PlayerHasPassive( player, ePassives.PAS_TAC_UPGRADE_TWO )
}


void function OnWeaponDeactivate_ability_spike_strip( entity weapon )
{

		if( weapon.GetOwner() == GetLocalViewPlayer() )
			weapon.Signal( KILL_CLIENT_THREAD_SIGNAL )







}

var function OnWeaponPrimaryAttack_ability_spike_strip( entity weapon, WeaponPrimaryAttackParams attackParams )
{







		if( weapon.GetOwner() == GetLocalViewPlayer() )
			weapon.Signal( KILL_CLIENT_THREAD_SIGNAL )

	return Grenade_OnWeaponTossReleaseAnimEvent( weapon, attackParams )
}


var function OnWeaponTossReleaseAnimEvent_ability_spike_strip( entity weapon, WeaponPrimaryAttackParams attackParams )
{








		if( weapon.GetOwner() == GetLocalViewPlayer() )
			weapon.Signal( KILL_CLIENT_THREAD_SIGNAL )


	return Grenade_OnWeaponTossReleaseAnimEvent( weapon, attackParams )
}


void function OnProjectileCollision_ability_spike_strip( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{
	entity owner = projectile.GetOwner()

	if( !IsValid( owner ) || !IsAlive( owner ) )
	{



		return
	}

	if ( projectile.GrenadeHasIgnited() )
		return

	vector targetPos = pos
	vector targetNormal = normal

	projectile.proj.projectileBounceCount++
	int maxBounceCount = projectile.GetProjectileWeaponSettingInt( eWeaponVar.projectile_ricochet_max_count )
	bool destroyIfNotPlanted = ( projectile.proj.projectileBounceCount > maxBounceCount )



















	bool projectileIsOnGround = normal.Dot( <0,0,1> ) > tuning.placementAngleDOTMax
	if ( !projectileIsOnGround )
	{





		return
	}

	if( !CanDeployOnEnt( hitEnt, pos ) )
	{




		return
	}

	DeployableCollisionParams collisionParams
	collisionParams.pos = targetPos
	collisionParams.normal = targetNormal
	collisionParams.hitEnt = hitEnt
	collisionParams.hitBox = hitBox
	collisionParams.isCritical = isCritical

	bool result = PlantStickyEntity( projectile, collisionParams, <90, 0, 0> )
	if( !result )
	{




		return
	}





























}

bool function CanDeployOnEnt( entity ent, vector pos )
{
	if ( IsValid( ent ) )
	{
		if ( ent.IsPlayer() || ent.IsNPC() || IsDeathboxFlyer( ent ) )
			return false

		if ( ent.GetScriptName() == CRYPTO_DRONE_SCRIPTNAME  )
			return false

		if( ent.GetScriptName() == BUBBLE_SHIELD_SCRIPTNAME )
			return false

		if ( IsBreachableGlass( ent ) && ent.GetHealth() <= 0 )
			return false

		if ( ent.IsProjectile() )
			return false

		entity lootBin = GetLootBinForHitEnt( ent )
		if( IsValid( lootBin ) && !LootBin_IsBusy( lootBin ) )
			return true
	}

	return true
}

bool function CanReclaimSpikeTrap( entity trap )
{
	entity totem = trap.GetParent()
	if( !IsValid( totem ) )
		return false

	return totem.GetScriptName() != "busy"
}







































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































































void function OnClientAnimEvent_ability_spike_strip( entity weapon, string name )
{
	GlobalClientEventHandler( weapon, name )

	if ( name == "muzzle_flash" )
	{
		weapon.PlayWeaponEffect( SPIKE_STRIP_MUZZLE_FLASH_FP, SPIKE_STRIP_MUZZLE_FLASH_3P, "muzzle_flash" )
	}
}

void function WeaponActive_Client( entity owner, entity weapon )
{
	EndSignal( weapon, KILL_CLIENT_THREAD_SIGNAL )
	EndSignal( weapon, "OnDestroy" )
	EndSignal( owner, "OnDestroy" )

}

entity function SpikeStripCreatePlacementProxy( asset modelName )
{
	entity proxy = CreateClientSidePropDynamic( <0, 0, 0>, <0, 0, 0>, modelName )
	proxy.EnableRenderAlways()
	proxy.kv.rendermode = 3
	proxy.kv.renderamt = 1
	proxy.Hide()

	return proxy
}

bool function SpikeStrip_MinimapDontCreateRuisForEnemies( entity ent )
{
	if( ent.GetOwner() == GetLocalViewPlayer() )
		return true

	return Minimap_DontCreateRuisForEnemies( ent )
}

void function MainSpikeCreated( entity spike )
{
	
	if ( spike.GetNetworkedClassName() != "prop_ferro_prop" )
		return

	SetAllowForKillreplayProjectileCam( spike )
	SetCustomKillreplayChaseCamFromWeaponClass( spike, SPIKE_STRIP_WEAPON_NAME )

	entity player = GetLocalViewPlayer()
	thread DelayThreatIndicator( spike, player )

	entity owner = spike.GetOwner()
	if ( !IsValid( owner ) )
		return

	if( spike in file.totemToInfoEntTable && IsValid( file.totemToInfoEntTable[ spike ] ) )
	{

		if( PlayerHasFrenzyUpgrade( owner ) )
			file.upgradedFrenzySpikeCoreArray.append( spike )

		thread CreateSpikeStrip_Client( spike.GetOwner(), spike, VectorToAngles( spike.GetForwardVector() ), spike.GetOwner().GetTeam(), file.totemToInfoEntTable[ spike ] )
	}
}

void function DelayThreatIndicator( entity mainSpike, entity viewPlayer )
{
	EndSignal( mainSpike, "OnDestroy" )

	entity spikeOwner = mainSpike.GetOwner()
	if( !IsValid( spikeOwner ) )
		return

	if( spikeOwner == viewPlayer )
		return

	wait GetActivationDelay( spikeOwner )

	ShowGrenadeArrow( viewPlayer, mainSpike, GetTriggerRadius(), 0.0, true, eThreatIndicatorVisibility.INDICATOR_SHOW_TO_ENEMIES )
}

void function InfoEntityCreated( entity spikeInfoEnt )
{
	entity spike = spikeInfoEnt.GetMainSpike()
	if( spike != null )
	{
		file.totemToInfoEntTable[ spike ] <- spikeInfoEnt
	}

	if( IsValid( spike ) )
	{
		thread CreateSpikeStrip_Client( spike.GetOwner(), spike, VectorToAngles( spike.GetForwardVector() ), spike.GetOwner().GetTeam(), file.totemToInfoEntTable[ spike ] )
	}
}

void function CreateSpikeStrip_Client( entity owner, entity mainSpike, vector angles, int team, entity spikeInfoEnt )
{
	EndSignal( mainSpike, "OnDestroy" )
	EndSignal( spikeInfoEnt, "OnDestroy" )

	wait tuning.spikeDelayBeforeExpanding

	SpikeGridData spikeGridData = GetSpikeGridData( owner, mainSpike )
	int gridLength = spikeGridData.gridLengthAdjusted
	int gridWidth = spikeGridData.gridWidthAdjusted

	for( int i = 0; i < gridLength; i++  )
	{
		for( int j = 0; j < gridWidth; j++  )
		{
			if( spikeInfoEnt.GetSpikeEnabled( i, j ) )
			{
				asset model = SPIKE_STRIP_SPIKE_DORMANT
				if( i == 0 )
				{
					if ( j == 0 )
					{
						model = SPIKE_STRIP_SPIKE_R_CORNER_DORMANT
					}
					else if ( j == gridWidth - 1 )
					{
						model = SPIKE_STRIP_SPIKE_L_CORNER_DORMANT
					}
				}
				else if ( i == gridLength - 1 )
				{
					if ( j == 0 )
					{
						model = SPIKE_STRIP_SPIKE_L_CORNER_DORMANT
					}
					else if ( j == gridWidth - 1 )
					{
						model = SPIKE_STRIP_SPIKE_R_CORNER_DORMANT
					}
				}
				else if ( i == gridLength && j == gridWidth )
				{
					model = SPIKE_STRIP_SPIKE_CORE_DORMANT
				}

				CreateSpikeSegment_Client( spikeInfoEnt.GetSpikeParent( i, j ), mainSpike, spikeInfoEnt.GetSpikeAbsPosition( i, j ), spikeInfoEnt.GetSpikeAbsAngles( i, j ), team, model, spikeInfoEnt, i, j )
			}
		}
	}
}

void function CreateSpikeSegment_Client( entity moveParent, entity mainSpike, vector pos, vector angles, int team, asset model, entity spikeInfoEnt, int gridX, int gridY )
{
	entity proxy = CreateClientSidePropDynamic( pos, angles, model )
	if ( IsValid( moveParent ) )
		proxy.SetParent( moveParent, "", true, 0, true )

	proxy.e.baseModel = model
	if( model in file.altModelTable )
	{
		proxy.e.altModel = file.altModelTable[ model ]
	}
	else
	{
		proxy.e.altModel = SPIKE_STRIP_SPIKE_ACTIVE
	}

	thread SpikeLifetime_ClientThread( proxy, mainSpike, spikeInfoEnt, gridX, gridY )
}


void function SpikeLifetime_ClientThread( entity proxySpike, entity mainSpike, entity spikeInfoEnt, int gridX, int gridY )
{
	EndSignal( proxySpike, "OnDestroy" )
	EndSignal( mainSpike, "OnDestroy" )
	EndSignal( spikeInfoEnt, "OnDestroy" )
	entity parentEnt = proxySpike.GetParent()
	if ( IsValid( parentEnt ) )
	{
		EndSignal( parentEnt, "OnDestroy" )
	}

	entity owner = mainSpike.GetOwner()

	proxySpike.SetModelScale( tuning.spikeScaleDormant )
	proxySpike.SetModel( proxySpike.e.baseModel )

	OnThreadEnd(
		function() : ( proxySpike )
		{
			if ( IsValid( proxySpike ) )
			{
				proxySpike.Destroy()
			}
		}
	)

	float activationTime = spikeInfoEnt.GetMainSpikeCreationTime() + GetActivationDelay( owner )	
	while( Time() < activationTime )
	{
		if( IsValid( mainSpike ) && DistanceSqr( mainSpike.GetOrigin(), proxySpike.GetOrigin() ) > tuning.spikeDistanceFromCoreThresholdSQR )
		{
			proxySpike.Destroy()
			return
		}
		float remainingTime = activationTime - Time()
		float updateDelay = GetStaggeredWaitTime( 0.1 )
		wait (remainingTime > updateDelay ? updateDelay : remainingTime)
	}

	if ( !IsValid( proxySpike ) || !IsValid( mainSpike ) )
		return

	int lastSpikeState = eSpikeState.DORMANT
	while( true )
	{
		if ( !spikeInfoEnt.GetSpikeEnabled( gridX, gridY ) )
			return

		if( DistanceSqr( mainSpike.GetOrigin(), proxySpike.GetOrigin() ) > tuning.spikeDistanceFromCoreThresholdSQR )
		{
			return
		}

		if( IsValid( parentEnt ) )
		{
			entity lootBin = GetLootBinForHitEnt( parentEnt )
			if( lootBin && LootBin_IsBusy( lootBin ) )
			{
				return
			}
		}

		if ( mainSpike.IsSolid() )
		{
			if ( lastSpikeState != eSpikeState.ACTIVE  )
			{
				if ( lastSpikeState == eSpikeState.HIDDEN )
				{
					thread FadeSpikeIn( proxySpike )
				}
				proxySpike.SetModel( proxySpike.e.altModel )
				proxySpike.SetModelScale( tuning.spikeScaleActive )
				lastSpikeState = eSpikeState.ACTIVE
			}

		}
		else
		{
			
			bool areEnemiesInStrip = spikeInfoEnt.GetArePlayersInStrip()
			if ( !areEnemiesInStrip && PlayerHasHiddenSpikes( owner ) )
			{
				
				if ( lastSpikeState != eSpikeState.HIDDEN )
				{
					lastSpikeState = eSpikeState.HIDDEN
					if ( GetLocalViewPlayer().GetTeam() == owner.GetTeam() && proxySpike.e.baseModel in file.arModelTable )
					{
						
						thread FadeSpikeOutIn( proxySpike, file.arModelTable[ proxySpike.e.baseModel],  tuning.spikeScaleAR )
					}
					else
					{
						thread FadeSpikeOut( proxySpike )
					}
				}
			}
			else
			{
				if ( lastSpikeState != eSpikeState.DORMANT )
				{
					if ( lastSpikeState == eSpikeState.HIDDEN )
					{
						thread FadeSpikeIn( proxySpike )
					}
					proxySpike.SetModel( proxySpike.e.baseModel )
					proxySpike.SetModelScale( tuning.spikeScaleDormant )
					lastSpikeState = eSpikeState.DORMANT
				}
			}
		}

		WaitWithStagger( 0.1 )
	}
}

void function UseEntityCreated( entity useEnt )
{
	AddCallback_OnUseEntity_ClientServer( useEnt, SpikeStrip_OnUseClient )
	AddEntityCallback_GetUseEntOverrideText( useEnt, SpikeStrip_UseTextOverride )
}

void function SpikeStrip_OnUseClient( entity spike, entity player, int useFlags )
{
	if ( IsControllerModeActive() )
	{
		if ( !IsBitFlagSet( useFlags, USE_INPUT_LONG ) )
		{
			thread IssueReloadCommand( player )
		}
	}
}

void function OnCharacterButtonPressed( entity player )
{
	if( Perk_QuickPackup_RemoteInteractEnabled() )
		return

	entity useEnt = player.GetUsePromptEntity()
	if ( !IsValid( useEnt ) || useEnt.GetTargetName() != SPIKE_STRIP_USE_ENTITY_NAME )
		return

	if ( useEnt.GetOwner() != player )
		return

	CustomUsePrompt_SetLastUsedTime( Time() )

	entity coreSpike = useEnt.GetParent()
	if( IsValid( coreSpike ) )
		Remote_ServerCallFunction( "ClientCallback_TryPickupSpikeStrip", coreSpike )
}

void function SpikeStrip_OnGainFocus( entity ent )
{
	if ( !IsValid( ent ) )
		return

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	if ( player == ent.GetOwner() && ent.GetTargetName() == SPIKE_STRIP_USE_ENTITY_NAME )
	{
		SpikeStrip_UseTextOverride( ent )
		CustomUsePrompt_Show( ent )
	}
}

string function SpikeStrip_UseTextOverride( entity ent )
{
	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) || player != ent.GetOwner() )
		return ""

	if( Perk_QuickPackup_RemoteInteractEnabled() )
	{
		bool isRemotePickup = Perk_QuickPackup_IsRemotePickup( ent, player )
		if( isRemotePickup && !CanReclaimSpikeTrap( ent ) )
		{
			CustomUsePrompt_SetText( Localize( "#WPN_SPIKES_PICKUP_USE_CANT_RECLAIM_BUSY" ) )
		}
		else
		{
			CustomUsePrompt_SetText( Localize( "#WPN_SPIKES_PICKUP_USE" ) )
		}
	}
	else
	{
		CustomUsePrompt_SetText( Localize( "#WPN_SPIKES_PICKUP" ) )
	}

	return ""
}

void function SpikeStrip_OnLoseFocus( entity ent )
{
	CustomUsePrompt_ClearForAny()
}

void function MinimapPackage_SpikeStrip( entity ent, var rui )
{
#if MINIMAP_DEBUG
		printt( "Adding 'rui/hud/gametype_icons/survival/catalyst_ult_map_icon' icon to minimap" )
#endif
	RuiSetImage( rui, "defaultIcon", $"rui/hud/gametype_icons/survival/catalyst_ult_map_icon" )
	RuiSetImage( rui, "clampedDefaultIcon", $"rui/hud/gametype_icons/survival/catalyst_ult_map_icon" )
	RuiSetBool( rui, "useTeamColor", false )
	RuiSetFloat( rui, "iconBlend", 0.0 )
}


void function FadeSpikeOutIn( entity spike, asset newModel, float newModelScale )
{
	waitthread FadeModelAlphaOverTime( spike, 0.25 )

	if ( !IsValid( spike ) )
		return




	spike.SetModel( newModel )
	spike.SetModelScale( newModelScale )
	waitthread FadeModelAlphaOverTime( spike, 0.25, 0, 255 )
}

void function FadeSpikeOut( entity spike )
{
	waitthread FadeModelAlphaOverTime( spike, 0.5 )
}

void function FadeSpikeIn( entity spike )
{



	waitthread FadeModelAlphaOverTime( spike, 0.25, 0, 255 )
}
