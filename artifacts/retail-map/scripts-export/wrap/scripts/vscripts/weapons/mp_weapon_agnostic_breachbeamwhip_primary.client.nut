
global function MpWeaponBreachbeamwhipPrimary_Init
global function OnWeaponActivate_weapon_agnostic_breachbeamwhip_primary
global function OnWeaponDeactivate_weapon_agnostic_breachbeamwhip_primary


const BREACHWHIP_BASE_01_IDLE_FX_1P = $"P_breachwhip_base_idle_01"
const BREACHWHIP_BASE_01_IDLE_FX_3P = $"P_breachwhip_base_idle_01_3p"
const BREACHWHIP_SEGMENT_ELEC_FX_1P = $"P_breachwhip_segment_top_idle_elec_01" 


const BREACHWHIP_SEGMENT_TOP_01_IDLE_FX_1P = $"P_breachwhip_segment_top_idle_01"
const BREACHWHIP_SEGMENT_TOP_01_IDLE_FX_3P = $"P_breachwhip_segment_top_idle_01" 
const BREACHWHIP_SEGMENT_BTM_01_IDLE_FX_1P = $"P_breachwhip_segment_btm_idle_01" 
const BREACHWHIP_SEGMENT_BTM_01_IDLE_FX_3P = $"P_breachwhip_segment_btm_idle_01"


const BREACHWHIP_SEGMENT_TOP_02_IDLE_FX_1P = $"P_breachwhip_segment_top_idle_01"
const BREACHWHIP_SEGMENT_TOP_02_IDLE_FX_3P = $"P_breachwhip_segment_top_idle_01"
const BREACHWHIP_SEGMENT_BTM_02_IDLE_FX_1P = $"P_breachwhip_segment_btm_idle_01"
const BREACHWHIP_SEGMENT_BTM_02_IDLE_FX_3P = $"P_breachwhip_segment_btm_idle_01"


const BREACHWHIP_SEGMENT_TIP_IDLE_FX_1P = $"P_breachwhip_segment_tip_idle_01"
const BREACHWHIP_SEGMENT_TIP_IDLE_FX_3P = $"P_breachwhip_segment_tip_idle_01_3p"


const BREACHWHIP_INSP_GUNPLA_PORTAL_INIt = $"P_breachwhip_insp_gunpla_portal_init"



void function MpWeaponBreachbeamwhipPrimary_Init()
{
	PrecacheParticleSystem( BREACHWHIP_BASE_01_IDLE_FX_1P )
	PrecacheParticleSystem( BREACHWHIP_BASE_01_IDLE_FX_3P )
	PrecacheParticleSystem( BREACHWHIP_SEGMENT_TOP_01_IDLE_FX_1P )
	PrecacheParticleSystem( BREACHWHIP_SEGMENT_TOP_01_IDLE_FX_3P )
	PrecacheParticleSystem( BREACHWHIP_SEGMENT_BTM_01_IDLE_FX_1P )
	PrecacheParticleSystem( BREACHWHIP_SEGMENT_BTM_01_IDLE_FX_3P )
	PrecacheParticleSystem( BREACHWHIP_SEGMENT_TIP_IDLE_FX_1P )
	PrecacheParticleSystem( BREACHWHIP_SEGMENT_TIP_IDLE_FX_3P )
	PrecacheParticleSystem( BREACHWHIP_SEGMENT_ELEC_FX_1P )
	
	PrecacheParticleSystem( BREACHWHIP_INSP_GUNPLA_PORTAL_INIt )

}

void function OnWeaponActivate_weapon_agnostic_breachbeamwhip_primary( entity weapon )
{
	
	weapon.PlayWeaponEffect( BREACHWHIP_BASE_01_IDLE_FX_1P, BREACHWHIP_BASE_01_IDLE_FX_3P, "fx_base" )

	
		weapon.PlayWeaponEffect( BREACHWHIP_SEGMENT_TIP_IDLE_FX_1P, BREACHWHIP_SEGMENT_TIP_IDLE_FX_3P, "fx_def_whip_tip" )



































}

void function OnWeaponDeactivate_weapon_agnostic_breachbeamwhip_primary( entity weapon )
{
	weapon.StopWeaponEffect( BREACHWHIP_SEGMENT_TOP_01_IDLE_FX_1P, BREACHWHIP_SEGMENT_TOP_01_IDLE_FX_3P )
	weapon.StopWeaponEffect( BREACHWHIP_SEGMENT_BTM_01_IDLE_FX_1P, BREACHWHIP_SEGMENT_BTM_01_IDLE_FX_3P )

	
	Assert( BREACHWHIP_SEGMENT_TOP_01_IDLE_FX_1P == BREACHWHIP_SEGMENT_TOP_02_IDLE_FX_3P )
	Assert( BREACHWHIP_SEGMENT_BTM_01_IDLE_FX_1P == BREACHWHIP_SEGMENT_BTM_02_IDLE_FX_1P )
	
	

	weapon.StopWeaponEffect( BREACHWHIP_BASE_01_IDLE_FX_1P, BREACHWHIP_BASE_01_IDLE_FX_3P )
}


