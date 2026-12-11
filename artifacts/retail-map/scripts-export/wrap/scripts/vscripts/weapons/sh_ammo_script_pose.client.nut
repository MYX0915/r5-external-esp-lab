global function AmmoScriptPose_Init
global function OnWeaponActivate_AmmoScriptPose
global function OnWeaponDeactivate_AmmoScriptPose

const string AMMO_SCRIPT_POSE_DEACTIVATED_SIGNAL_NAME = "ammo_script_pose_deactivated"

void function AmmoScriptPose_Init()
{

		RegisterSignal( AMMO_SCRIPT_POSE_DEACTIVATED_SIGNAL_NAME )

}

void function OnWeaponActivate_AmmoScriptPose( entity weapon )
{

		entity player = weapon.GetWeaponOwner()
		if ( IsValid( player ) && IsLocalViewPlayer( player ) )
		{
			thread SyncScriptPoseParamToAmmo_Thread( weapon )
		}

}

void function OnWeaponDeactivate_AmmoScriptPose( entity weapon )
{

		weapon.Signal( AMMO_SCRIPT_POSE_DEACTIVATED_SIGNAL_NAME )

}


void function SyncScriptPoseParamToAmmo_Thread( entity weapon )
{
	weapon.EndSignal( "OnDestroy" )
	weapon.EndSignal( AMMO_SCRIPT_POSE_DEACTIVATED_SIGNAL_NAME )

	
	table weaponScope = expect table( weapon.s )
	weaponScope.hasAmmoScriptPose <- true

	while ( true )
	{		
		entity owner = weapon.GetWeaponOwner()		
		
        if ( IsValid( owner ) && IsLocalViewPlayer( owner ) )
        {
		    int currentAmmo = weapon.GetWeaponPrimaryClipCount()
		    int maxAmmo = weapon.GetWeaponPrimaryClipCountMax()
		    if ( maxAmmo > 0 )
		    {
			    float ammoPercentage = Clamp( float(currentAmmo) / float(maxAmmo), 0.0, 1.0 )
			    weapon.SetScriptPoseParam0( ammoPercentage )
		    }
        }
		else
		{
			break
		}

		WaitFrame()
	}
}

