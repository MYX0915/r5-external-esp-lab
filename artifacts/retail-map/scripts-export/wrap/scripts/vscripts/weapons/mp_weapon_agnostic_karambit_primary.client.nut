global function MpWeaponKarambitPrimary_Init

global function OnWeaponActivate_weapon_agnostic_karambit_primary
global function OnWeaponDeactivate_weapon_agnostic_karambit_primary

global function Karambit_SetWeaponKVRenderColor


global function OnCreateVMFx_weapon_agnostic_karambit_primary
global function Karambit_SetFxControlPointColor


const table< string, vector > KARAMBIT_SKIN_NAME_TO_COLOR = {
	["default"] = <255, 35, 35>, 
	[""] = <255, 35, 35>, 
	["karambit"] = <255, 35, 35>, 
	["karambit_rt01"] = <200, 200, 35>,
	["karambit_rt02"] = <255, 125, 0>,
	["karambit_rt03"] = <255, 0, 155>,
	["karambit_rt04"] = <92, 200, 255>,
	["karambit_rt05"] = <62, 252, 162>,
}

const asset KARAMBIT_AMB_FP = $"P_karambit_plasma_mdl"
const asset KARAMBIT_Deathbox = $"P_BD_Karambit_mdl"

const asset KARAMBIT_blade = $"P_karambit_blade_mdl"
const asset KARAMBIT_blade_rt01 = $"P_karambit_blade_mdl_rt01"
const asset KARAMBIT_blade_rt02 = $"P_karambit_blade_mdl_rt02"
const asset KARAMBIT_blade_rt03 = $"P_karambit_blade_mdl_rt03"
const asset KARAMBIT_blade_rt04 = $"P_karambit_blade_mdl_rt04"
const asset KARAMBIT_blade_rt05 = $"P_karambit_blade_mdl_rt05"

const asset KARAMBIT_off = $"P_karambit_plasma_off_mdl"
const asset KARAMBIT_off_rt01 = $"P_karambit_plasma_off_mdl_rt01"
const asset KARAMBIT_off_rt02 = $"P_karambit_plasma_off_mdl_rt02"
const asset KARAMBIT_off_rt03 = $"P_karambit_plasma_off_mdl_rt03"
const asset KARAMBIT_off_rt04 = $"P_karambit_plasma_off_mdl_rt04"
const asset KARAMBIT_off_rt05 = $"P_karambit_plasma_off_mdl_rt05"

const asset KARAMBIT_trail = $"p_karambit_melee_swipe_trail_01"
const asset KARAMBIT_trail_rt01 = $"p_karambit_melee_swipe_trail_jump_rt01"
const asset KARAMBIT_trail_rt02 = $"p_karambit_melee_swipe_trail_jump_rt02"
const asset KARAMBIT_trail_rt03 = $"p_karambit_melee_swipe_trail_jump_rt03"
const asset KARAMBIT_trail_rt04 = $"p_karambit_melee_swipe_trail_jump_rt04"
const asset KARAMBIT_trail_rt05 = $"p_karambit_melee_swipe_trail_jump_rt05"

const asset KARAMBIT_tip = $"p_wpn_karambit_blade_Tip"
const asset KARAMBIT_tip_rt01 = $"p_wpn_karambit_blade_Tip_rt01"
const asset KARAMBIT_tip_rt02 = $"p_wpn_karambit_blade_Tip_rt02"
const asset KARAMBIT_tip_rt03 = $"p_wpn_karambit_blade_Tip_rt03"
const asset KARAMBIT_tip_rt04 = $"p_wpn_karambit_blade_Tip_rt04"
const asset KARAMBIT_tip_rt05 = $"p_wpn_karambit_blade_Tip_rt05"

void function MpWeaponKarambitPrimary_Init()
{
	PrecacheParticleSystem( KARAMBIT_AMB_FP )
	PrecacheParticleSystem( KARAMBIT_Deathbox )

	PrecacheParticleSystem( KARAMBIT_blade )
	PrecacheParticleSystem( KARAMBIT_blade_rt01 )
	PrecacheParticleSystem( KARAMBIT_blade_rt02 )
	PrecacheParticleSystem( KARAMBIT_blade_rt03 )
	PrecacheParticleSystem( KARAMBIT_blade_rt04 )
	PrecacheParticleSystem( KARAMBIT_blade_rt05 )

	PrecacheParticleSystem( KARAMBIT_off )
	PrecacheParticleSystem( KARAMBIT_off_rt01 )
	PrecacheParticleSystem( KARAMBIT_off_rt02 )
	PrecacheParticleSystem( KARAMBIT_off_rt03 )
	PrecacheParticleSystem( KARAMBIT_off_rt04 )
	PrecacheParticleSystem( KARAMBIT_off_rt05 )

	PrecacheParticleSystem( KARAMBIT_trail )
	PrecacheParticleSystem( KARAMBIT_trail_rt01 )
	PrecacheParticleSystem( KARAMBIT_trail_rt02 )
	PrecacheParticleSystem( KARAMBIT_trail_rt03 )
	PrecacheParticleSystem( KARAMBIT_trail_rt04 )
	PrecacheParticleSystem( KARAMBIT_trail_rt05 )

	PrecacheParticleSystem( KARAMBIT_tip )
	PrecacheParticleSystem( KARAMBIT_tip_rt01 )
	PrecacheParticleSystem( KARAMBIT_tip_rt02 )
	PrecacheParticleSystem( KARAMBIT_tip_rt03 )
	PrecacheParticleSystem( KARAMBIT_tip_rt04 )
	PrecacheParticleSystem( KARAMBIT_tip_rt05 )
}

void function OnWeaponActivate_weapon_agnostic_karambit_primary( entity weapon )
{

		weapon.PlayWeaponEffect( KARAMBIT_AMB_FP, $"", "FX_blade", true )




	entity player = weapon.GetWeaponOwner()
	Karambit_SetWeaponKVRenderColor( weapon, player )

	AddCallback_ItemFlavorLoadoutSlotDidChange_AnyPlayer( Loadout_Character(), Karambit_OnPlayerChangedCharacterClass, false )
}

void function OnWeaponDeactivate_weapon_agnostic_karambit_primary( entity weapon )
{
	weapon.StopWeaponEffect( KARAMBIT_AMB_FP, $"" )

	RemoveCallback_ItemFlavorLoadoutSlotDidChange_AnyPlayer( Loadout_Character(), Karambit_OnPlayerChangedCharacterClass, false )
}

void function Karambit_SetWeaponKVRenderColor( entity weapon, entity player )
{
	if ( player.IsBot() )
		return 

	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName in KARAMBIT_SKIN_NAME_TO_COLOR )
		weapon.kv.rendercolor = KARAMBIT_SKIN_NAME_TO_COLOR[ meleeSkinName ]
}


const int COLOR_CONTROL_POINT = 1
void function OnCreateVMFx_weapon_agnostic_karambit_primary( entity weapon, int effectHandle )
{
	Karambit_SetFxControlPointColor( weapon, effectHandle )
}

void function Karambit_SetFxControlPointColor( entity weapon, int effectHandle )
{
	entity player = weapon.GetWeaponOwner()
	if ( player.IsBot() )
		return 

	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )
	if ( meleeSkinName in KARAMBIT_SKIN_NAME_TO_COLOR ) 
		EffectSetControlPointVector( effectHandle, COLOR_CONTROL_POINT, KARAMBIT_SKIN_NAME_TO_COLOR[ meleeSkinName ] )
}


void function Karambit_OnPlayerChangedCharacterClass( EHI playerEHI, ItemFlavor character )
{
	entity player = FromEHI( playerEHI )
	if ( !IsValid( player ) )
		return

	entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 )
	if ( !IsValid( weapon ) )
		return

	if ( weapon.GetWeaponClassName() != "mp_weapon_agnostic_karambit_primary" )
		return

	weapon.StopWeaponEffect( KARAMBIT_AMB_FP, $"" )
	weapon.PlayWeaponEffect( KARAMBIT_AMB_FP, $"", "FX_blade", true )

	Karambit_SetWeaponKVRenderColor( weapon, player )
}
