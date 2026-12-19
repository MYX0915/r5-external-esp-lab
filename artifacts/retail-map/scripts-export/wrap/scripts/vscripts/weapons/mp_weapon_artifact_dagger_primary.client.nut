global function MpWeaponArtifactDaggerPrimary_Init

global function OnWeaponActivate_weapon_artifact_dagger_primary
global function OnWeaponDeactivate_weapon_artifact_dagger_primary
global function OnWeaponOwnerChanged_weapon_artifact_dagger





void function MpWeaponArtifactDaggerPrimary_Init()
{
	RegisterScriptAnimWindowCallbacks( "Artifact_Dagger", ArtifactDagger_ScriptAnimWindowStartCallback, ArtifactDagger_ScriptAnimWindowStopCallback )


		AddOnSpectatorTargetChangedCallback( ArtifactDagger_OnSpectatorChanged )

}


void function ArtifactDagger_SetupSpectator( entity player, bool startFX )
{
	if ( IsValid( player ) && player.IsPlayer() )
	{
		entity weapon = player.GetActiveWeapon( eActiveInventorySlot.mainHand )
		if ( weapon != null && weapon.GetWeaponClassName() == ARTIFACT_DAGGER_MP_WEAPON )
		{
			if ( player.p.artifactConfig == null )
			{
				Artifacts_StoreLoadoutDataOnPlayerEntityStruct( player, weapon, false )
			}

			
			

			if ( player.p.artifactConfig != null )
			{
				Artifacts_Loadouts_SetupWeaponComponents( weapon, player )
				Artifacts_FX_StopWeaponFX( weapon, eArtifactFXPackageType.IDLE )
				Artifacts_FX_StopWeaponFX( weapon, eArtifactFXPackageType.ATTACK )

				if ( startFX )
				{
					Artifacts_FX_StartWeaponFX( weapon, eArtifactFXPackageType.IDLE )
					Artifacts_FX_StartWeaponFX( weapon, eArtifactFXPackageType.BLADE_EMISSIVE )
				}
			}
		}
	}
}

void function ArtifactDagger_OnSpectatorChanged( entity spectatingPlayer, entity oldSpectatorTarget, entity newSpectatorTarget )
{
	ArtifactDagger_SetupSpectator( oldSpectatorTarget, false )
	ArtifactDagger_SetupSpectator( newSpectatorTarget, true )
}


void function OnWeaponActivate_weapon_artifact_dagger_primary( entity weapon )
{
	entity owner = weapon.GetOwner()
	if ( owner.p.artifactConfig != null )
	{
		Artifacts_Loadouts_SetupWeaponComponents( weapon, owner )
		Artifacts_FX_StopWeaponFX( weapon, eArtifactFXPackageType.IDLE ) 
		Artifacts_FX_StopWeaponFX( weapon, eArtifactFXPackageType.ATTACK ) 
		Artifacts_FX_StartWeaponFX( weapon, eArtifactFXPackageType.IDLE )
		Artifacts_FX_StartWeaponFX( weapon, eArtifactFXPackageType.BLADE_EMISSIVE )
	}
}

void function OnWeaponDeactivate_weapon_artifact_dagger_primary( entity weapon )
{
	weapon.Signal( "WeaponDeactivateEvent" )
	Artifacts_FX_StopWeaponFX( weapon, eArtifactFXPackageType.IDLE )
	Artifacts_FX_StopWeaponFX( weapon, eArtifactFXPackageType.BLADE_EMISSIVE )




}

void function OnWeaponOwnerChanged_weapon_artifact_dagger( entity weapon, WeaponOwnerChangedParams params )
{
	entity owner = params.newOwner

	if( !IsValid( owner ) )
		return

	if ( !owner.IsBot() )
	{

			
			
			if ( !LoadoutSlot_IsReady( ToEHI( owner ), Loadout_Character() ) )
			{
				thread OnWeaponOwnerChanged_weapon_artifact_dagger_WaitForLoadout( weapon, owner )
				return
			}


		ArtifactDagger_SetupOwnerLoadout( weapon, owner )
	}
}

void function ArtifactDagger_SetupOwnerLoadout( entity weapon, entity owner )
{
	Artifacts_StoreLoadoutDataOnPlayerEntityStruct( owner, weapon, false )
	Artifacts_Loadouts_SetupWeaponComponents( weapon, owner )
	Artifacts_OnWeaponOwnerChanged( weapon, owner )
}


void function OnWeaponOwnerChanged_weapon_artifact_dagger_WaitForLoadout( entity weapon, entity owner )
{
	EndSignal( owner, "OnDestroy" )
	EndSignal( weapon, "OnDestroy" )

	LoadoutSlot_WaitForItemFlavor( ToEHI( owner ), Loadout_Character(), true )

	ArtifactDagger_SetupOwnerLoadout( weapon, owner )
}









void function ArtifactDagger_ScriptAnimWindowStartCallback( entity ent, string parameter )
{
	entity weapon = TryResolveScriptAnimWindowWeapon( ent )

	
	
	if ( !IsValid( weapon ) || !IsValid( weapon.GetWeaponViewmodel() ) || weapon.GetWeaponClassName() != ARTIFACT_DAGGER_MP_WEAPON )
		return

	Artifacts_FX_ScriptAnimWindowCallback( weapon, parameter, true )
}

void function ArtifactDagger_ScriptAnimWindowStopCallback( entity ent, string parameter )
{
	entity weapon = TryResolveScriptAnimWindowWeapon( ent )

	
	
	if ( !IsValid( weapon ) || !IsValid( weapon.GetWeaponViewmodel() ) || weapon.GetWeaponClassName() != ARTIFACT_DAGGER_MP_WEAPON )
		return

	Artifacts_FX_ScriptAnimWindowCallback( weapon, parameter, false )
}