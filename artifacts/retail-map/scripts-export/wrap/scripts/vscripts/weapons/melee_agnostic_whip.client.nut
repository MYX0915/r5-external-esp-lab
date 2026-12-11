global function MeleeWhip_Init

global function OnWeaponActivate_melee_agnostic_whip
global function OnWeaponDeactivate_melee_agnostic_whip


const asset WHIP_FX_SEGMENT_01_SWIPE_FP = $"P_whip_segment_swipe_01"
const asset WHIP_FX_SEGMENT_01_SWIPE_3P = $"P_whip_segment_swipe_01_3p"


const asset WHIP_FX_SEGMENT_02_SWIPE_FP = $"P_whip_segment_swipe_02"
const asset WHIP_FX_SEGMENT_02_SWIPE_3P = $"P_whip_segment_swipe_02_3p"


const asset WHIP_FX_SEGMENT_TIP_SWIPE_FP = $"P_whip_segment_tip_swipe_01"
const asset WHIP_FX_SEGMENT_TIP_SWIPE_3P = $"P_whip_segment_tip_swipe_01_3p"


const asset WHIP_FX_INSP_BASE_TIP = $"P_whip_insp_tip_glow"
const asset WHIP_FX_INSP_BASE_SEGMENT_TOP = $"P_whip_insp_base_seg_top_glow"
const asset WHIP_FX_INSP_BASE_SEGMENT_TIP = $"P_whip_insp_swipe_tip_01"
const asset WHIP_FX_INSP_BASE_SWIPE_01 = $"P_whip_segment_tip_swipe_01"
const asset WHIP_FX_INSP_BASE_SWIPE_02 = $"P_whip_insp_seg_swipe_02"
const asset WHIP_FX_INSP_BASE_SEGMENT_SWIPE_01 = $"P_whip_insp_seg_swipe_01"
const asset WHIP_FX_INSP_BASE_INIT = $"P_whip_base_init"
const asset WHIP_FX_INSP_BASE_DISABLE = $"P_whip_base_disable"
const asset WHIP_FX_INSP_SEGMENT_IDLE_TOP_ELEC = $"P_whip_segment_top_idle_elec_01"
const asset WHIP_FX_INSP_SEGMENT_IDLE_TIP = $"P_whip_segment_tip_idle_01"
const asset WHIP_FX_INSP_SEGMENT_IDLE_TOP = $"P_whip_base_idle_01"



void function MeleeWhip_Init()
{
	PrecacheParticleSystem( WHIP_FX_SEGMENT_01_SWIPE_FP )
	PrecacheParticleSystem( WHIP_FX_SEGMENT_01_SWIPE_3P )
	PrecacheParticleSystem( WHIP_FX_SEGMENT_02_SWIPE_FP )
	PrecacheParticleSystem( WHIP_FX_SEGMENT_02_SWIPE_3P )
	PrecacheParticleSystem( WHIP_FX_SEGMENT_TIP_SWIPE_FP )
	PrecacheParticleSystem( WHIP_FX_SEGMENT_TIP_SWIPE_3P )
	PrecacheParticleSystem( WHIP_FX_INSP_BASE_TIP )
	PrecacheParticleSystem( WHIP_FX_INSP_BASE_SEGMENT_TOP )
	PrecacheParticleSystem( WHIP_FX_INSP_BASE_SEGMENT_TIP )
	PrecacheParticleSystem( WHIP_FX_INSP_BASE_SWIPE_01 )
	PrecacheParticleSystem( WHIP_FX_INSP_BASE_SWIPE_02 )
	PrecacheParticleSystem( WHIP_FX_INSP_BASE_SEGMENT_SWIPE_01 )
	PrecacheParticleSystem( WHIP_FX_INSP_BASE_INIT )
	PrecacheParticleSystem( WHIP_FX_INSP_BASE_DISABLE )
	PrecacheParticleSystem( WHIP_FX_INSP_SEGMENT_IDLE_TOP_ELEC )
	PrecacheParticleSystem( WHIP_FX_INSP_SEGMENT_IDLE_TIP )
	PrecacheParticleSystem( WHIP_FX_INSP_SEGMENT_IDLE_TOP )

}

void function OnWeaponActivate_melee_agnostic_whip( entity weapon )
{
	
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_TIP_SWIPE_FP, WHIP_FX_SEGMENT_TIP_SWIPE_3P, "fx_def_whip_tip", true )

	
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_01_SWIPE_FP, WHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_b_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_01_SWIPE_FP, WHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_c_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_01_SWIPE_FP, WHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_d_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_01_SWIPE_FP, WHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_e_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_01_SWIPE_FP, WHIP_FX_SEGMENT_01_SWIPE_3P, "fx_def_whip_f_sub_upper", true )

	
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_02_SWIPE_FP, WHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_g_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_02_SWIPE_FP, WHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_h_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_02_SWIPE_FP, WHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_i_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_02_SWIPE_FP, WHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_j_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_02_SWIPE_FP, WHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_k_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_02_SWIPE_FP, WHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_l_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_02_SWIPE_FP, WHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_m_sub_upper", true )
	weapon.PlayWeaponEffect( WHIP_FX_SEGMENT_02_SWIPE_FP, WHIP_FX_SEGMENT_02_SWIPE_3P, "fx_def_whip_n_sub_upper", true )
}

void function OnWeaponDeactivate_melee_agnostic_whip( entity weapon )
{
	weapon.StopWeaponEffect( WHIP_FX_SEGMENT_01_SWIPE_FP, WHIP_FX_SEGMENT_01_SWIPE_3P )
	weapon.StopWeaponEffect( WHIP_FX_SEGMENT_02_SWIPE_FP, WHIP_FX_SEGMENT_02_SWIPE_3P )
	weapon.StopWeaponEffect( WHIP_FX_SEGMENT_TIP_SWIPE_FP, WHIP_FX_SEGMENT_TIP_SWIPE_3P )
}

