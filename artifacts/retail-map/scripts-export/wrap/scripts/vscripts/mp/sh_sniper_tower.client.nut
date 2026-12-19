global function ShSniperTowers_Init

const string SNIPER_TOWER_PANEL = "sniper_tower_panel"














struct SniperTowerData
{
	entity panel









}

struct
{
	table< entity, SniperTowerData >		sniperTowerDataMap
} file

void function ShSniperTowers_Init()
{






		AddCreateCallback( "prop_dynamic", OnPanelCreated )

}




























































void function OnPanelCreated( entity panel )
{
	if ( panel.GetScriptName() != SNIPER_TOWER_PANEL )
		return

	AddCallback_OnUseEntity_ClientServer( panel, SniperTower_OnUse )
	SetCallback_CanUseEntityCallback( panel, SniperTower_CanUse )
	AddEntityCallback_GetUseEntOverrideText( panel, SniperTowerUseTextOverride )
}

string function SniperTowerUseTextOverride( entity panel )
{
	return "#SNIPERTOWER_HINT"
}


bool function SniperTower_CanUse( entity player, entity panel, int useFlags )
{
	if ( !SURVIVAL_PlayerCanUse_AnimatedInteraction( player, panel ) )
		return false

	return true
}

void function SniperTower_OnUse( entity panel, entity player, int useInputFlags )
{
	if ( !IsBitFlagSet( useInputFlags, USE_INPUT_LONG ) )
		return

	ExtendedUseSettings settings
	settings.duration = 0.3






		settings.loopSound = "survival_titan_linking_loop"
		settings.successSound = "ui_menu_store_purchase_success"
		settings.hint = Localize( "#SNIPERTOWER_ACTIVATE" )


	thread ExtendedUse( panel, player, settings )
}


























