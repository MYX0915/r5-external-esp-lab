


global function EnemyHealthBar_Init


global function DisplayEnemyHealthBar




global function ShowHealthRUIWithLOSCheck
global function ShouldHideHealthForPlayer
global function ShowDummieHealthBar
const float MAX_DISTANCE = 12000 

struct
{
	bool forceHideEnemyHPBar = false
} file



void function EnemyHealthBar_Init()
{

	file.forceHideEnemyHPBar = GetCurrentPlaylistVarBool( "hud_hide_enemyHPBar", false )
	RegisterSignal( "EnemyHealthBarStart" )
	RegisterSignal( "EnemyHealthBarEnd" )

	if( EnemyHealthBar_GetAlwaysDisplay() )
	{
		AddCallback_OnPlayerLifeStateChanged( EnemyHealthBar_OnPlayerLifeStateChanged )
	}

}


void function EnemyHealthBar_OnPlayerLifeStateChanged( entity player, int oldState, int newState )
{
	Assert( newState != oldState, "State didn't actually change, currently didn't handle this" )

	if( newState == LIFE_ALIVE )
	{
		OnPlayerLifeStateChanged( player )
	}
}

void function OnPlayerLifeStateChanged( entity player )
{
	entity localPlayer = GetLocalClientPlayer()
	if( !IsValid( localPlayer ) || player == localPlayer )
		return

	ShowHealthRUIWithLOSCheck( localPlayer, player, -1, GetEnemyAssistHighlightFarFadeDistance() )
}

void function ShowHealthRUIWithLOSCheck( entity owner, entity victim, float duration, float maxDrawDist = MAX_DISTANCE )
{
	if ( !DisplayEnemyHealthBar() )
		return

	if ( victim.IsCloakedIgnoreFlicker( true ) )
		return

	if ( GetTotalLOSRequiredNoRestoreReconScans( owner, victim ) > 0 && victim in owner.p.damageHealthBarStartTime && victim in owner.p.reconScanRUIs )
	{
		var rui = owner.p.reconScanRUIs[victim]
		if ( IsValid( rui ) && RuiIsAlive( rui ) )
		{
			owner.p.damageHealthBarStartTime[victim] = Time()

				if ( ExperimentalHealthBars_ProxyParticleEnabled() )
				{
					if ( victim in owner.p.proxyParticleFX )
					{
						owner.p.proxyParticleFX[victim].hasFailedVisibilityTest = false
					}
				}
				else if ( ExperimentalHealthBars_ProxyVisibilityEnabled() )
				{
					if ( victim in owner.p.proxyVisibilityState )
					{
						owner.p.proxyVisibilityState[victim].hasFailedVisibilityTest = false
					}
				}

			return
		}
	}

	thread ShowHealthRUIWithLOSCheck_Thread( owner, victim, duration, maxDrawDist )
}

void function ShowHealthRUIWithLOSCheck_Thread( entity owner, entity victim, float duration, float maxDrawDist )
{
	Assert ( IsNewThread(), "Must be threaded off." )

	if ( !IsValid( victim ) )
		return

	if ( !victim.IsConnectionActive() )
		return






	
	
	if( !EnemyHealthBar_GetAlwaysDisplay() )  
	{
		victim.EndSignal( "PlayerHealthRevealed" )
	}

	victim.Signal( "EnemyHealthBarStart" )
	victim.EndSignal( "EnemyHealthBarStart" )
	victim.EndSignal( "EnemyHealthBarEnd" )

	victim.EndSignal( "OnDestroy" )
	victim.EndSignal( "OnDeath" )

	if( EnemyHealthBar_GetAlwaysDisplay() )
	{
		WaitFrame() 
		
		if( !IsValid( victim ) )
			return
	}

	owner.p.damageHealthBarStartTime[victim] <- Time()
	int healthBarMode = EnemyHealthBar_GetAlwaysDisplay() ? eShowHealthbarMode.REQUIRE_LOS : eShowHealthbarMode.REQUIRE_LOS_NO_RESTORE

	OnThreadEnd(
		function() : ( owner, victim, healthBarMode )
		{
			ReconScan_RemoveHudForTarget( owner, victim, healthBarMode )

			if( IsValid( owner ) && IsValid( victim ) && EnemyHealthBar_GetAlwaysDisplay() )
			{
				ShowHealthRUIWithLOSCheck( owner, victim, -1, GetEnemyAssistHighlightFarFadeDistance() )
			}
		}
	)

	var rui = ReconScan_ShowHudForTarget( owner, victim, healthBarMode, false, $"ui/recon_scan_target.rpak", null )

	RuiSetBool( rui, "showFriendlyHealthBars", EnemyHealthBar_GetAlwaysDisplay() )
	RuiSetFloat( rui, "maxDrawDist", maxDrawDist )
	RuiSetBool( rui, "isFriendly", IsFriendlyTeam( owner.GetTeam(), victim.GetTeam() ) )

	while ( Time() < owner.p.damageHealthBarStartTime[victim] + duration || ( duration == -1 && EnemyHealthBar_GetAlwaysDisplay() ) )
	{
		if ( IsValid( victim ) && IsValid( owner ) )
		{
			if( ShouldHideHealthForPlayer( victim ) )
			{
				if ( IsValid( rui ) && RuiIsAlive( rui ) )
				{
					RuiSetBool( rui, "isVisible", false )
				}
				return
			}
		}
		WaitFrame()
	}
}

bool function ShouldHideHealthForPlayer( entity victim )
{
	bool phaseShifted = victim.IsPlayer() ? victim.IsPhaseShiftedOrPending() : false
	if ( phaseShifted )
	{
		return true
	}

	if ( victim.IsCloakedIgnoreFlicker( true ) )
	{
		return true
	}

	if( victim.IsPlayer() && MirageUltimate_IsHealthbarHidden( victim ) )
	{
		return true
	}

	if( PlayerHasPassive( victim, ePassives.PAS_GAS_GEAR ) && StatusEffect_HasSeverity( victim, eStatusEffect.gas_cloud ) )
	{
		return true
	}






	return false
}

void function ShowDummieHealthBar( entity attacker, entity victim, float duration, float maxDrawDist = MAX_DISTANCE )
{
	if ( !DisplayEnemyHealthBar() )
		return

	if ( GetTotalLOSRequiredNoRestoreReconScans( attacker, victim ) > 0 )
	{
		var rui = null
		if ( victim in attacker.p.reconScanRUIs )
		{
			rui = attacker.p.reconScanRUIs[victim]
			if ( IsValid( rui ) && RuiIsAlive( rui ) )
			{
				attacker.p.damageHealthBarStartTime[victim] <- Time()
				return 
			}
		}
	}
	thread ShowDummieHealthBar_Thread( attacker, victim, duration, maxDrawDist )
}

void function ShowDummieHealthBar_Thread( entity attacker, entity victim, float duration, float maxDrawDist )
{
	if ( !IsValid( victim ) )
		return

	victim.Signal( "EnemyHealthBarStart" )
	victim.EndSignal( "EnemyHealthBarStart" )
	victim.EndSignal( "EnemyHealthBarEnd" )

	victim.EndSignal( "OnDestroy" )
	victim.EndSignal( "OnDeath" )

	OnThreadEnd(
		function() : ( attacker, victim )
		{
			if ( IsValid( attacker ) && IsValid( victim ) )
			{
				ReconScan_RemoveHudForSimpleEntity( attacker, victim )
			}
		}
	)

	attacker.p.damageHealthBarStartTime[victim] <- Time()

	var rui = ReconScan_ShowHudForSimpleEntity( attacker, victim )
	RuiSetFloat( rui, "maxDrawDist", maxDrawDist )

	while ( Time() < attacker.p.damageHealthBarStartTime[victim] + duration )
	{
		WaitFrame()
	}
}




bool function DisplayEnemyHealthBar()
{
	return !file.forceHideEnemyHPBar && GetConVarBool( "hud_setting_showEnemyHealthBar" ) && !(IsPrivateMatch() && GetLocalClientPlayer().IsObserver())
}



bool function EnemyHealthBar_GetAlwaysDisplay()
{
	return GetCurrentPlaylistVarBool( "enemy_healthBar_always_show", false )
}


      