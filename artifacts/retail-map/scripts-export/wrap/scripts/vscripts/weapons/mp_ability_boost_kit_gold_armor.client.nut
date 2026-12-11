
global function MpAbilityBoostKitGoldArmor_Init
global function GoldArmor_GetCooldownTotal
global function GoldArmor_GetBoostKitIcon





global function ServerToClient_NotifyAllPerksGiven



const string PVAR_GOLD_ARMOR_COOLDOWN_SEC = "boost_kit_gold_armor_cooldown_sec"
const string PVAR_GOLD_ARMOR_RESET_ON_REMOVED = "boost_kit_gold_armor_reset_on_unequip"
const string PVAR_GOLD_ARMOR_UPGRADES_TO_DISABLE = "boost_kit_upgrades_to_disable_"


const string GOLD_ARMOR_MENU_ICON = "menu_icon"


global const string BOOST_KIT_GOLD_ARMOR_NAME = BOOST_KIT_NAME + "_gold_armor"


const float GOLD_ARMOR_COOLDOWN_SEC = 0.0
const bool GOLD_ARMOR_ALLOW_RESET = true
const float GOLD_ARMOR_PERKS_GRANTED_NOTI_DURATION = 4.0


const string FUNCNAME_ServerToClient_NotifyAllPerksGiven = "ServerToClient_NotifyAllPerksGiven"











struct {




}file

void function MpAbilityBoostKitGoldArmor_Init()
{





		Remote_RegisterClientFunction( FUNCNAME_ServerToClient_NotifyAllPerksGiven, "entity" )

}

float function GoldArmor_GetCooldownTotal()
{
	return GetCurrentPlaylistVarFloat( PVAR_GOLD_ARMOR_COOLDOWN_SEC, GOLD_ARMOR_COOLDOWN_SEC )
}

bool function GoldArmor_GetBlockResetOnRemoved()
{
	return GetCurrentPlaylistVarBool( PVAR_GOLD_ARMOR_RESET_ON_REMOVED, GOLD_ARMOR_ALLOW_RESET )
}

asset function GoldArmor_GetBoostKitIcon()
{
	var goldArmorIcon = GetWeaponInfoFileKeyFieldAsset_Global( BOOST_KIT_GOLD_ARMOR_NAME, GOLD_ARMOR_MENU_ICON )
	expect asset( goldArmorIcon )

	return goldArmorIcon
}




















































































































bool function GoldArmor_TryActivate( entity player )
{
	if ( !PlayerHasPassive( player, ePassives.PAS_GOLD_ARMOR ) )
		return false

	if ( !BoostKit_TryActivate( player, GoldArmor_GetCooldownTotal() ) )
		return false

	return true
}














void function ServerToClient_NotifyAllPerksGiven( entity player )
{
	thread ServerToClient_NotifyAllPerksGiven_Delayed( player )
}



void function ServerToClient_NotifyAllPerksGiven_Delayed( entity player )
{
	entity localPlayer = GetLocalViewPlayer()
	entity localClient = GetLocalClientPlayer()

	if( localPlayer != localClient )
	{
		player.EndSignal( "OnDestroy", "OnDeath" )
		Wait( .5 )
	}

	AnnouncementData announcement = Announcement_Create( "" )
	Announcement_SetStyle( announcement, ANNOUNCEMENT_STYLE_GOLD_ARMOR_BOOSTKIT )
	Announcement_SetPurge( announcement, true )
	Announcement_SetOptionalTextArgsArray( announcement, [Localize( "#SURVIVAL_PICKUP_BOOST_KIT_GOLD_ARMOR_POPUP" ).toupper()] )
	Announcement_SetPriority( announcement, 200 )
	announcement.duration = GOLD_ARMOR_PERKS_GRANTED_NOTI_DURATION
	AnnouncementFromClass( GetLocalViewPlayer(), announcement )
}

                       