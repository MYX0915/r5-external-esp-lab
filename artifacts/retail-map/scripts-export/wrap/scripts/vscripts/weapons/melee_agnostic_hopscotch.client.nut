
global function MeleeHopscotch_Init

global function OnWeaponActivate_melee_agnostic_hopscotch
global function OnWeaponDeactivate_melee_agnostic_hopscotch

const FX_SWIPE_1P = $"P_Hopscotch_knife_swipe"
const FX_SWIPE_3P = $"P_Hopscotch_knife_swipe_3P"

void function MeleeHopscotch_Init()
{
	PrecacheParticleSystem( FX_SWIPE_1P )
	PrecacheParticleSystem( FX_SWIPE_3P )
}

void function OnWeaponActivate_melee_agnostic_hopscotch( entity weapon )
{
    weapon.PlayWeaponEffect( FX_SWIPE_1P, FX_SWIPE_3P, "FX_blade" )
}

void function OnWeaponDeactivate_melee_agnostic_hopscotch( entity weapon )
{
    weapon.StopWeaponEffect( FX_SWIPE_1P, FX_SWIPE_3P )
}


