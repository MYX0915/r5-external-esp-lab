global function MeleeKarambit_Init

global function OnWeaponActivate_melee_agnostic_karambit
global function OnWeaponDeactivate_melee_agnostic_karambit


global function OnCreateVMFx_melee_agnostic_karambit


const KARAMBIT_FX_ATTACK_SWIPE_FP = $"P_wpn_wpn_karam_swipe_FP"
const KARAMBIT_FX_ATTACK_SWIPE_3P = $"P_wpn_wpn_karam_swipe_3P"

const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{
	["karambit_rt01"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_karambit_primary] = eDamageSourceId.mp_weapon_agnostic_karambit_rt01_primary,
		[eDamageSourceId.melee_agnostic_karambit] = eDamageSourceId.melee_agnostic_karambit_rt01,
	},
	["karambit_rt02"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_karambit_primary] = eDamageSourceId.mp_weapon_agnostic_karambit_rt02_primary,
		[eDamageSourceId.melee_agnostic_karambit] = eDamageSourceId.melee_agnostic_karambit_rt02,
	},
	["karambit_rt03"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_karambit_primary] = eDamageSourceId.mp_weapon_agnostic_karambit_rt03_primary,
		[eDamageSourceId.melee_agnostic_karambit] = eDamageSourceId.melee_agnostic_karambit_rt03,
	},
	["karambit_rt04"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_karambit_primary] = eDamageSourceId.mp_weapon_agnostic_karambit_rt04_primary,
		[eDamageSourceId.melee_agnostic_karambit] = eDamageSourceId.melee_agnostic_karambit_rt04,
	},
	["karambit_rt05"] =
	{
		[eDamageSourceId.mp_weapon_agnostic_karambit_primary] = eDamageSourceId.mp_weapon_agnostic_karambit_rt05_primary,
		[eDamageSourceId.melee_agnostic_karambit] = eDamageSourceId.melee_agnostic_karambit_rt05,
	},
}

void function MeleeKarambit_Init()
{
	PrecacheParticleSystem( KARAMBIT_FX_ATTACK_SWIPE_FP )
	PrecacheParticleSystem( KARAMBIT_FX_ATTACK_SWIPE_3P )





}








void function OnWeaponActivate_melee_agnostic_karambit( entity weapon )
{

		weapon.PlayWeaponEffectReturnViewEffectHandle( KARAMBIT_FX_ATTACK_SWIPE_FP, KARAMBIT_FX_ATTACK_SWIPE_3P, "FX_blade" )




	entity player = weapon.GetWeaponOwner()
	Karambit_SetWeaponKVRenderColor( weapon, player )
}

void function OnWeaponDeactivate_melee_agnostic_karambit( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	weapon.StopWeaponEffect( KARAMBIT_FX_ATTACK_SWIPE_FP, KARAMBIT_FX_ATTACK_SWIPE_3P )
}


void function OnCreateVMFx_melee_agnostic_karambit( entity weapon, int effectHandle )
{
	Karambit_SetFxControlPointColor( weapon, effectHandle )
}

