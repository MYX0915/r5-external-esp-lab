





global function MatchModifier_Register_ReplaceWeapon

global function MatchModifier_ReplaceWeapon_AreWeaponsLockedForAnyPlayer
global function MatchModifier_ReplaceWeapon_IsSlingRestricted


global function ServerToClient_MatchModifier_UpdateCurrentWeaponHud







const string MATCH_MODIFIER_PARAMS_FORMAT = "weapon array (none for no weapon), slot (allprimary)"

const string MATCH_MODIFIER_PARAMS_OPTION_UNLOCK_WEAPONS = "unlockWeapons"
const string MATCH_MODIFIER_PARAMS_OPTION_GUNRUN_RULES = "gunrunRules"

const string MATCH_MODIFIER_REPLACE_WEAPON_LOCKED_NETVAR = "MatchModifier_ReplaceWeapon_WeaponLocked"







const string SFX_MATCH_MODIFIER_REPLACE_WEAPON = "Wildcard_Juiced_WeaponParty_WpnUpgrade_1p"
const string SFX_MATCH_MODIFIER_TAKEAWAY_WEAPON = "Wildcard_Juiced_WeaponParty_WpnDowngrade_1p"

struct ReplaceWeaponParams
{
	string weapon = ""
	string slot = ""

	array< string > options
	bool unlockWeapons = false
	bool gunrunRules = false
}

struct {
	bool inited = false








} file

void function MatchModifier_Register_ReplaceWeapon()
{
	MatchModifiers_RegisterSettings( eMatchModifier.REPLACE_WEAPON, MatchModifier_GetSettings_ReplaceWeapon() )
}

MatchModifierSettings function MatchModifier_GetSettings_ReplaceWeapon()
{
	MatchModifierSettings settings
	settings.Init   = MatchModifier_Init_ReplaceWeapon








		settings.viewOnActivated = MatchModifier_ReplaceWeapon_View_OnActivated
		settings.viewOnDeactivated = MatchModifier_ReplaceWeapon_View_OnDeactivated

	return settings
}

void function MatchModifier_Init_ReplaceWeapon( MatchModifierData data )
{
	if ( file.inited )
		return

	

	Remote_RegisterClientFunction( "ServerToClient_MatchModifier_UpdateCurrentWeaponHud", "entity", "entity" )
	RegisterNetworkedVariable( MATCH_MODIFIER_REPLACE_WEAPON_LOCKED_NETVAR, SNDC_PLAYER_EXCLUSIVE, SNVT_BOOL, false )





	file.inited = true
}
































































































































































































































































































































































































































































void function MatchModifier_ReplaceWeapon_View_OnActivated( MatchModifierData data )
{
	UpdateLockedSlingPrimaryCallbacks( GetLocalViewPlayer(), true )
}

void function MatchModifier_ReplaceWeapon_View_OnDeactivated( MatchModifierData data )
{
	UpdateLockedSlingPrimaryCallbacks( GetLocalViewPlayer(), false )
}

void function ServerToClient_MatchModifier_UpdateCurrentWeaponHud( entity player, entity weapon )
{
	UpdateHudDataForMainWeapons( player, weapon )
}


bool function MatchModifier_ReplaceWeapon_AreWeaponsLockedForAnyPlayer( entity player )
{

		if ( !IsValidPlayer( player ) )
			return false
		if ( player != GetLocalViewPlayer() )
			return false

		return player.GetPlayerNetBool( MATCH_MODIFIER_REPLACE_WEAPON_LOCKED_NETVAR )

















	return false
}

bool function MatchModifier_ReplaceWeapon_IsSlingRestricted()
{
	return GetCurrentPlaylistVarBool( "matchmod_replace_weapon_sling_restricted", true ) 
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________GUN_RUN_RULES___________________________(){}
#endif






































































      