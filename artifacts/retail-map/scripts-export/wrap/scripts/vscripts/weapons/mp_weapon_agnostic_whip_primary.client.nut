global function MpWeaponWhipPrimary_Init
global function OnWeaponActivate_weapon_agnostic_whip_primary
global function OnWeaponDeactivate_weapon_agnostic_whip_primary


const WHIP_SEGMENT_01_IDLE_FX_1P = $"P_whip_segment_idle_01" 
const WHIP_SEGMENT_01_IDLE_FX_3P = $"P_whip_segment_idle_01" 

const WHIP_SEGMENT_TIP_IDLE_FX_1P = $"P_whip_segment_tip_idle_01"
const WHIP_SEGMENT_TIP_IDLE_FX_3P = $"P_whip_segment_tip_idle_01_3p"

const WHIP_SEGMENT_ELEC_FX_1P = $"P_whip_segment_top_idle_elec_01"

void function MpWeaponWhipPrimary_Init()
{
	PrecacheParticleSystem( WHIP_SEGMENT_01_IDLE_FX_1P )
	PrecacheParticleSystem( WHIP_SEGMENT_01_IDLE_FX_3P )
	PrecacheParticleSystem( WHIP_SEGMENT_TIP_IDLE_FX_1P )
	PrecacheParticleSystem( WHIP_SEGMENT_TIP_IDLE_FX_3P )
	PrecacheParticleSystem( WHIP_SEGMENT_ELEC_FX_1P )


}

void function OnWeaponActivate_weapon_agnostic_whip_primary( entity weapon )
{

	
	weapon.PlayWeaponEffect( WHIP_SEGMENT_TIP_IDLE_FX_1P, WHIP_SEGMENT_TIP_IDLE_FX_3P, "fx_def_whip_tip" )
	
	














}

void function OnWeaponDeactivate_weapon_agnostic_whip_primary( entity weapon )
{
	
	weapon.StopWeaponEffect( WHIP_SEGMENT_TIP_IDLE_FX_1P, WHIP_SEGMENT_TIP_IDLE_FX_3P )
}

