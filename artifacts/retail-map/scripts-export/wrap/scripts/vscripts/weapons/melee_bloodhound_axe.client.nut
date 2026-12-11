global function MeleeBloodhoundAxe_Init

global function OnWeaponActivate_melee_bloodhound_axe
global function OnWeaponDeactivate_melee_bloodhound_axe

global function BloodhoundAxe_ScriptAnimWindowStartCallback
global function BloodhoundAxe_ScriptAnimWindowStopCallback

const string MELEE_WEAPON_NAME = "melee_bloodhound_axe"

const AXE_FX_ATTACK_SWIPE_FP = $"P_wpn_bhaxe_swipe_FP"
const AXE_FX_ATTACK_SWIPE_3P = $"P_wpn_bhaxe_swipe_3P"
const AXE_FX_ATTACH_CROW_MOUTH = "FX_CROW_MOUTH"

const BHAXE_RT01_FX_ATTACK_SWIPE_FP = $"P_bhaxe_rt01_swipe"
const BHAXE_RT01_FX_ATTACK_SWIPE_3P = $"P_bhaxe_rt01_swipe_3P"
const string BHAXE_SMEAR_STOP_PARAM = "Rt01_StopSmearFx"
const string BHAXE_CALLBACK_NAME = "BH_Axe"

void function MeleeBloodhoundAxe_Init()
{
	PrecacheParticleSystem( AXE_FX_ATTACK_SWIPE_FP )
	PrecacheParticleSystem( AXE_FX_ATTACK_SWIPE_3P )

	PrecacheParticleSystem( BHAXE_RT01_FX_ATTACK_SWIPE_FP )
	PrecacheParticleSystem( BHAXE_RT01_FX_ATTACK_SWIPE_3P )
	RegisterScriptAnimWindowCallbacks( BHAXE_CALLBACK_NAME, BloodhoundAxe_ScriptAnimWindowStartCallback, BloodhoundAxe_ScriptAnimWindowStopCallback )
}



void function OnWeaponActivate_melee_bloodhound_axe( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "axe" )
	{
		weapon.PlayWeaponEffect( AXE_FX_ATTACK_SWIPE_FP, AXE_FX_ATTACK_SWIPE_3P, AXE_FX_ATTACH_CROW_MOUTH )
	}
	else if ( meleeSkinName == "axe_rt01" )
	{
		weapon.PlayWeaponEffect( BHAXE_RT01_FX_ATTACK_SWIPE_FP, BHAXE_RT01_FX_ATTACK_SWIPE_3P, AXE_FX_ATTACH_CROW_MOUTH )
	}
}

void function OnWeaponDeactivate_melee_bloodhound_axe( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "axe" )
	{
		weapon.StopWeaponEffect( AXE_FX_ATTACK_SWIPE_FP, AXE_FX_ATTACK_SWIPE_3P )
	}
	else if ( meleeSkinName == "axe_rt01" )
	{
		weapon.StopWeaponEffect( BHAXE_RT01_FX_ATTACK_SWIPE_FP, BHAXE_RT01_FX_ATTACK_SWIPE_3P )
	}
}


void function BloodhoundAxe_ScriptAnimWindowStartCallback( entity ent, string parameter )
{
	entity weapon = TryResolveScriptAnimWindowWeapon( ent )

	
	if ( !IsValid( weapon ) || weapon.GetWeaponClassName() != MELEE_WEAPON_NAME )
		return

	if ( parameter == BHAXE_SMEAR_STOP_PARAM )

		weapon.StopWeaponEffect( BHAXE_RT01_FX_ATTACK_SWIPE_FP, BHAXE_RT01_FX_ATTACK_SWIPE_3P )
	weapon.StopWeaponEffect( AXE_FX_ATTACK_SWIPE_FP, AXE_FX_ATTACK_SWIPE_3P )
}

void function BloodhoundAxe_ScriptAnimWindowStopCallback( entity ent, string parameter ) {}
