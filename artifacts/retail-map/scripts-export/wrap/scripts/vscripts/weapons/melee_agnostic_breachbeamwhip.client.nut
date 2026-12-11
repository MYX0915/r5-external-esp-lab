
global function MeleeBreachbeamwhip_Init

global function OnWeaponActivate_melee_agnostic_breachbeamwhip
global function OnWeaponDeactivate_melee_agnostic_breachbeamwhip


const asset BREACHWHIP_FX_SEGMENT_01_SWIPE_FP = $"P_breachwhip_segment_swipe_01"
const asset BREACHWHIP_FX_SEGMENT_01_SWIPE_3P = $"P_breachwhip_segment_swipe_01_3p"


const asset BREACHWHIP_FX_SEGMENT_02_SWIPE_FP = $"P_breachwhip_segment_swipe_02"
const asset BREACHWHIP_FX_SEGMENT_02_SWIPE_3P = $"P_breachwhip_segment_swipe_02_3p"


const asset BREACHWHIP_FX_SEGMENT_TIP_SWIPE_FP = $"P_breachwhip_segment_tip_swipe_01"
const asset BREACHWHIP_FX_SEGMENT_TIP_SWIPE_3P = $"P_breachwhip_segment_tip_swipe_01_3p"


const asset WHIP_SEGMENT_ELEC_FX_1P = $"P_breachwhip_base_init"


void function MeleeBreachbeamwhip_Init()
{
	PrecacheParticleSystem( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP )
	PrecacheParticleSystem( BREACHWHIP_FX_SEGMENT_01_SWIPE_3P )
	PrecacheParticleSystem( BREACHWHIP_FX_SEGMENT_02_SWIPE_FP )
	PrecacheParticleSystem( BREACHWHIP_FX_SEGMENT_02_SWIPE_3P )
	PrecacheParticleSystem( BREACHWHIP_FX_SEGMENT_TIP_SWIPE_FP )
	PrecacheParticleSystem( BREACHWHIP_FX_SEGMENT_TIP_SWIPE_3P )

	
	PrecacheParticleSystem( WHIP_SEGMENT_ELEC_FX_1P )

}

void function OnWeaponActivate_melee_agnostic_breachbeamwhip( entity weapon )
{
	
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_TIP_SWIPE_FP, BREACHWHIP_FX_SEGMENT_TIP_SWIPE_3P, "fx_def_whip_tip", true )

	
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_b_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_c_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_d_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_e_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_f_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_g_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_h_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_i_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_j_sub_upper", true )

	
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_02_SWIPE_FP, BREACHWHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_k_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_02_SWIPE_FP, BREACHWHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_l_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_02_SWIPE_FP, BREACHWHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_m_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_02_SWIPE_FP, BREACHWHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_n_sub_upper", true )
	weapon.PlayWeaponEffect( BREACHWHIP_FX_SEGMENT_02_SWIPE_FP, BREACHWHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_o_sub_upper", true )
}

void function OnWeaponDeactivate_melee_agnostic_breachbeamwhip( entity weapon )
{
	weapon.StopWeaponEffect( BREACHWHIP_FX_SEGMENT_01_SWIPE_FP, BREACHWHIP_FX_SEGMENT_01_SWIPE_3P )
	weapon.StopWeaponEffect( BREACHWHIP_FX_SEGMENT_02_SWIPE_FP, BREACHWHIP_FX_SEGMENT_02_SWIPE_3P )
	weapon.StopWeaponEffect( BREACHWHIP_FX_SEGMENT_TIP_SWIPE_FP, BREACHWHIP_FX_SEGMENT_TIP_SWIPE_3P )

}


