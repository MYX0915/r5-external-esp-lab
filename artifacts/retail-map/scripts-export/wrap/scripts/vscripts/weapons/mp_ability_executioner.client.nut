global function MpAbilityExectioner_Init
global function PassiveRevenantRework_OnPassiveChanged
global function PassiveAssassinsInstinct_EntityShouldBeHighlighted

const vector EXECUTIONER_WAYPOINT_OFFSET = <0, 0, 96>

const asset FX_EXECUTIONER_WAYPOINT_TARGET = $"P_rev2_ar_target"

const string EXECUTIONER_MARKED_SOUND = "Revenant_Passive_WaypointAppear"

const asset EXECUTIONER_ICON = $"rui/hud/character_abilities/revenant_rework_marked"

const string REVENANT_WALL_CLIMBING_MOD = "wall_climbing_expert"















struct
{






		array< entity > currentHighlightTargets

}file

struct
{
	float highlightRange = 30 * METERS_TO_INCHES
	int highlightHealthThreshold = 40
	float markDuration = 2.75
	float markDurationUpgraded = 5.5
	float markDamageWindow = 30.0
	float upgradeBleedoutRegenRate = 3.0
} tuning

void function MpAbilityExectioner_Init()
{
	PrecacheParticleSystem( FX_EXECUTIONER_WAYPOINT_TARGET )

	RegisterSignal( "EndExecutionerPassive" )
	RegisterSignal( "StopWatchingExecutionerVictim" )
	AddCallback_OnPassiveChanged( ePassives.PAS_REVENANT_REWORK, PassiveRevenantRework_OnPassiveChanged )

	RegisterTuningStruct( "tuning", "assassins_instinct_" )










		StatusEffect_RegisterEnabledCallback( eStatusEffect.assassins_instinct, AssassinsInstinct_OnBeginHighlight )
		StatusEffect_RegisterDisabledCallback( eStatusEffect.assassins_instinct, AssassinsInstinct_OnEndHighlight )

}

void function PassiveRevenantRework_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !IsAlive( player ) )
		return

	if ( didHave && !nowHas )
	{
		player.Signal( "EndExecutionerPassive" )













	}





















}









































































































































































































































































































































































































bool function DoesPlayerPassExecutionerChecks( entity player, entity target )
{
	if ( !IsAlive( target ) )
		return false

	if( target == player )
		return false

	if ( target.IsPhaseShifted() )
		return false

	if( Bleedout_IsBleedingOut( target ) )
		return false

	if ( DoesPlayerPassExecutionHealthCheck( target ) )
		return true

	return false
}

bool function DoesPlayerPassExecutionHealthCheck( entity player )
{
	int shieldValue = GetEntityShieldValue( player )
	int healthValue = GetEntityHealthValue( player )

	int totalHealth = shieldValue + healthValue

	if ( ( totalHealth > 0 ) && ( totalHealth <= tuning.highlightHealthThreshold ) )
		return true

	return false
}

int function GetEntityHealthValue( entity ent )
{
	if ( !IsValid( ent ) )
		return 0

	int victimHealth = 100

	if ( ent.IsPlayerDecoy() )
	{
		entity decoyOwner = ent.GetOwner()

		if ( IsValid( decoyOwner ) )
			victimHealth = decoyOwner.GetHealth()
	}
	else
		victimHealth = ent.GetHealth()

	return victimHealth
}

int function GetEntityShieldValue( entity ent )
{
	if ( !IsValid( ent ) )
		return 0

	int victimShields = 0

	if ( ent.IsPlayerDecoy() )
	{
		entity decoyOwner = ent.GetOwner()

		if ( IsValid( decoyOwner ) )
			victimShields = decoyOwner.GetShieldHealth()
	}
	else
		victimShields = ent.GetShieldHealth()

	return victimShields
}


void function AssassinsInstinct_OnBeginHighlight( entity highlightTarget, int statusEffect, bool actuallyChanged )
{
	if( !IsValid( highlightTarget ) )
		return

	if( file.currentHighlightTargets.contains( highlightTarget ) )
		return

	thread AssassinsInstinct_HighlightThink( highlightTarget )

	file.currentHighlightTargets.append( highlightTarget )
}

void function AssassinsInstinct_OnEndHighlight( entity highlightTarget, int statusEffect, bool actuallyChanged )
{
	if( !IsValid( highlightTarget ) )
		return

	highlightTarget.Signal( "StopWatchingExecutionerVictim" )
}

void function AssassinsInstinct_HighlightThink( entity targetPlayer )
{
	if ( !IsValid( targetPlayer ) )
		return

	targetPlayer.EndSignal( "EndExecutionerPassive" )
	EndSignal( targetPlayer, "OnDeath", "OnDestroy", "StopWatchingExecutionerVictim" )

	ManageHighlightEntity( targetPlayer )

	OnThreadEnd(
		function() : ( targetPlayer )
		{
			if ( IsValid( targetPlayer ) )
			{
				ManageHighlightEntity( targetPlayer )
				file.currentHighlightTargets.fastremovebyvalue( targetPlayer )
			}
		}
	)

	while( StatusEffect_HasSeverity( targetPlayer, eStatusEffect.assassins_instinct ) )
	{
		WaitFrame()
	}
}


bool function PassiveAssassinsInstinct_EntityShouldBeHighlighted( entity viewPlayer, entity target )
{

		if ( StatusEffect_HasSeverity( target, eStatusEffect.assassins_instinct ) )
		{
			float distanceSqr = DistanceSqr( viewPlayer.EyePosition(), target.GetWorldSpaceCenter() )
			if ( distanceSqr > pow( PassiveAssassinsInstinct_GetHighlightRange( viewPlayer ), 2 ) )
				return false

			return true
		}


	return false
}


float function PassiveAssassinsInstinct_GetHighlightRange( entity player )
{
	float range = tuning.highlightRange



	return range
}