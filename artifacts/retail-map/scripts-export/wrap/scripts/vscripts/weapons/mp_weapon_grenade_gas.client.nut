global function MpWeaponGrenadeGas_Init
global function OnProjectileCollision_weapon_grenade_gas
global function OnWeaponReadyToFire_weapon_grenade_gas
global function OnWeaponTossReleaseAnimEvent_weapon_greande_gas
global function OnWeaponDeactivate_weapon_grenade_gas

const float WEAPON_GAS_GRENADE_DELAY = 1.0
const float WEAPON_GAS_GRENADE_DURATION = 20.0

const string GAS_GRENADE_WARNING_SOUND 	= "weapon_vortex_gun_explosivewarningbeep"

const string GAS_GRENADE_MOVER_SCRIPTNAME = "caustic_gas_nade_mover"

const asset GAS_GRENADE_FX_GLOW_FP = $"P_wpn_grenade_gas_glow_FP"
const asset GAS_GRENADE_FX_GLOW_3P = $"P_wpn_grenade_gas_glow_3P"
global const string GAS_GRENADE_THREAT_SCRIPTNAME = "caustic_ult_gas_grenade_threat_indicator"
global const asset GAS_GRENADE_THREAT_MODEL = $"mdl/hud/grenade_indicator/caustic_grenade_indicator.rmdl"

void function MpWeaponGrenadeGas_Init()
{
	PrecacheParticleSystem( GAS_GRENADE_FX_GLOW_FP )
	PrecacheParticleSystem( GAS_GRENADE_FX_GLOW_3P )

	PrecacheModel( GAS_GRENADE_THREAT_MODEL )


	AddCreateCallback( "prop_script", GasGrenade_OnPropScriptCreated )

}

void function OnWeaponReadyToFire_weapon_grenade_gas( entity weapon )
{
	weapon.PlayWeaponEffect( GAS_GRENADE_FX_GLOW_FP, GAS_GRENADE_FX_GLOW_3P, "FX_TRAIL", true )



	entity owner = weapon.GetWeaponOwner()
	if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
	{
		TwoStepUltData data
		data.cancelType = eTwoStepCancelType.SCROLL
		TwoStepUlt_CreateRui( data )
	}


}

void function OnWeaponDeactivate_weapon_grenade_gas( entity weapon )
{
	weapon.StopWeaponEffect( GAS_GRENADE_FX_GLOW_FP, GAS_GRENADE_FX_GLOW_3P )
	Grenade_OnWeaponDeactivate( weapon )



	entity owner = weapon.GetWeaponOwner()
	if ( TwoStepUltUI_IsEnabled() && owner == GetLocalClientPlayer() )
	{
		thread TwoStepUlt_DestroyRui()
	}


}

var function OnWeaponTossReleaseAnimEvent_weapon_greande_gas( entity weapon, WeaponPrimaryAttackParams attackParams )
{
	weapon.StopWeaponEffect( GAS_GRENADE_FX_GLOW_FP, GAS_GRENADE_FX_GLOW_3P )

	var result = Grenade_OnWeaponToss( weapon, attackParams, 1.0 )
	return result
}


void function OnProjectileCollision_weapon_grenade_gas( entity projectile, vector pos, vector normal, entity hitEnt, int hitBox, bool isCritical, bool isPassthrough )
{
	entity player = projectile.GetOwner()
	if ( hitEnt == player )
		return

	if ( projectile.GrenadeHasIgnited() )
		return

	DeployableCollisionParams cp
	cp.pos = pos
	cp.normal = normal
	cp.hitEnt = hitEnt
	cp.hitBox = hitBox
	cp.isCritical = isCritical

	cp.deployableFlags = eDeployableFlags.VEHICLES_NO_STICK


	bool result = PlantStickyEntityOnWorldThatBouncesOffWalls( projectile, cp, DOT_45DEGREE, ZERO_VECTOR, true )










	projectile.GrenadeIgnite()
}

void function GasGrenade_OnPropScriptCreated( entity ent )
{
	const float THREAT_INDICATOR_BUFFER = 150.0
	switch ( ent.GetScriptName() )
	{
		case GAS_GRENADE_THREAT_SCRIPTNAME:
			ShowGrenadeArrow( GetLocalViewPlayer(), ent, GAS_CLOUD_RADIUS_LARGE + THREAT_INDICATOR_BUFFER, 0, false, eThreatIndicatorVisibility.INDICATOR_SHOW_TO_ENEMIES )
			break
	}
}

























































































































