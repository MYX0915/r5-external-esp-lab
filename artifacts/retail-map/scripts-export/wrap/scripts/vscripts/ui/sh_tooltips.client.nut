global function Sh_InitToolTips
global function UpdateToolTipElement

global function Hud_SetToolTipData
global function Hud_ClearToolTipData
global function Hud_GetToolTipData
global function Hud_HasToolTipData
global function Hud_ClearAllToolTips

global function AddCallback_OnUpdateTooltip

global function _ToolTips_GetToolTipData
global function _ToolTips_SetToolTipData
global function _ToolTips_HasToolTipData
global function _ToolTips_ClearToolTipData














const int TOOLTIP_HEIGHT = 192


const int ATTACHMENT_STAT_MAX_NUM = 5


struct ToolTipElementData
{
	var element
}

struct ToolTipInfo
{
	asset ruiAsset
	bool  hasActionText
}

struct ToolTipMenuData
{
	var menu
	var toolTip
	int toolTipFlags	
}

struct {
	bool enabled = false

	asset currentTooltipRui
	var tooltipRui

	table< string, ToolTipMenuData > menusWithToolTips
	table< int, ToolTipInfo> tooltipInfos

	table< string, ToolTipData > _toolTipElements
	string                     lastFocusElement

	table< int, array<void functionref(int style, ToolTipData)> > onUpdateTooltipCallbacks

#if UI_AUTOMATION
	table<var, float> uiAutomationLastTimeMap
	table<var, float> uiAutomationExpiredTimeMap
#endif
}
file

void function Sh_InitToolTips()
{
	file.enabled = GetConVarBool( "gameCursor_ModeActive" )





	ToolTipInfo tooltipInfo

	foreach ( style in eTooltipStyle )
	{
		file.onUpdateTooltipCallbacks[ style ] <- []
		file.tooltipInfos[ style ] <- clone tooltipInfo
	}

	int style

	style = eTooltipStyle.NONE
	file.tooltipInfos[ style ].ruiAsset = $"ui/empty_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = false

	style = eTooltipStyle.DEFAULT
	file.tooltipInfos[ style ].ruiAsset = $"ui/generic_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.LOOT_PROMPT
	file.tooltipInfos[ style ].ruiAsset = LOOT_PICKUP_HINT_DEFAULT_RUI
	file.tooltipInfos[ style ].hasActionText = false

	style = eTooltipStyle.WEAPON_LOOT_PROMPT
	file.tooltipInfos[ style ].ruiAsset = WEAPON_PICKUP_HINT_DEFAULT_RUI
	file.tooltipInfos[ style ].hasActionText = false


	style = eTooltipStyle.WEAPON_LOOT_PROMPT_STATS
	file.tooltipInfos[ style ].ruiAsset = WEAPON_PICKUP_HINT_STATS_RUI
	file.tooltipInfos[ style ].hasActionText = false

	style = eTooltipStyle.ATTACHMENT_LOOT_PROMPT
	file.tooltipInfos[ style ].ruiAsset = ATTACHMENT_PICKUP_HINT_STATS_RUI
	file.tooltipInfos[ style ].hasActionText = false

	style = eTooltipStyle.WEAPON_INVENTORY_TOOLTIP
	file.tooltipInfos[ style ].ruiAsset = $"ui/weapon_tooltip.rpak"
	file.tooltipInfos[ style].hasActionText = true

	style = eTooltipStyle.ATTACHMENT_INVENTORY_TOOLTIP
	file.tooltipInfos[ style ].ruiAsset = $"ui/attachment_tooltip.rpak"
	file.tooltipInfos[ style].hasActionText = true


	style = eTooltipStyle.BUTTON_PROMPT
	file.tooltipInfos[ style ].ruiAsset = $"ui/button_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.ACCESSIBLE
	file.tooltipInfos[ style ].ruiAsset = $"ui/accessibility_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.CRAFTING_INFO
	file.tooltipInfos[ style ].ruiAsset = $"ui/crafting_info_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.CURRENCY
	file.tooltipInfos[ style ].ruiAsset = $"ui/currency_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true


	style = eTooltipStyle.ARENAS_SHOP_WEAPON
	file.tooltipInfos[ style ].ruiAsset = $"ui/arenas_weapon_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = false








	style = eTooltipStyle.CLUB_MEMBER
	file.tooltipInfos[ style ].ruiAsset = $"ui/club_member_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.GLADIATOR_CARD_BADGE
	file.tooltipInfos[ style ].ruiAsset = $"ui/gladiator_card_badge_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.MINI_PROMO_APEX_PACK
	file.tooltipInfos[ style ].ruiAsset = $"ui/mini_promo_apex_pack_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.CUSTOM_MATCHES
	file.tooltipInfos[ style ].ruiAsset = $"ui/custom_match_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.STORE_CONFIRM
	file.tooltipInfos[ style ].ruiAsset = $"ui/cannot_afford_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.BOOSTED
	file.tooltipInfos[ style ].ruiAsset = $"ui/boosted_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

	style = eTooltipStyle.MULTI_ITEM_LIST
	file.tooltipInfos[ style ].ruiAsset = $"ui/multi_item_list_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true








	style = eTooltipStyle.PROGRESSIVE_ENDORSEMENT
	file.tooltipInfos[ style ].ruiAsset = $"ui/progressive_wildcard_tooltip.rpak"
	file.tooltipInfos[ style ].hasActionText = true

}



















































































































































































































void function Hud_SetToolTipData( var element, ToolTipData toolTipData )
{
	_ToolTips_SetToolTipData( element, toolTipData )
}

void function Hud_ClearAllToolTips()
{
	file._toolTipElements.clear()
}

void function Hud_ClearToolTipData( var element )
{
	_ToolTips_ClearToolTipData( element )
}

ToolTipData function Hud_GetToolTipData( var element )
{
	return _ToolTips_GetToolTipData( element )
}

bool function Hud_HasToolTipData( var element )
{
	return _ToolTips_HasToolTipData( element )
}

void function _ToolTips_SetToolTipData( var element, ToolTipData toolTipData )
{
	if ( !(string(element) in file._toolTipElements) )
		file._toolTipElements[string(element)] <- toolTipData

	file._toolTipElements[string(element)] = toolTipData
}

ToolTipData function _ToolTips_GetToolTipData( var element )
{
	ToolTipData emptyToolTip
	emptyToolTip.tooltipStyle = eTooltipStyle.NONE

	if ( !(string(element) in file._toolTipElements) )
		return emptyToolTip

	return file._toolTipElements[string(element)]
}

bool function _ToolTips_HasToolTipData( var element )
{
	return (string(element) in file._toolTipElements)
}

void function _ToolTips_ClearToolTipData( var element )
{
	if ( !(string(element) in file._toolTipElements) )
		return

	delete file._toolTipElements[string(element)]
}

void function UpdateToolTipElement( var toolTipElement, var focusElement )
{
	if ( !Hud_HasToolTipData( focusElement ) )
		return

	ToolTipData dt = Hud_GetToolTipData( focusElement )

	foreach ( func in file.onUpdateTooltipCallbacks[dt.tooltipStyle] )
	{
		func( dt.tooltipStyle, dt )
	}

	asset ruiAsset = file.tooltipInfos[ dt.tooltipStyle ].ruiAsset













	if ( IsBitFlagSet( dt.tooltipFlags, eToolTipFlag.HIDDEN ) )
	{
		HideTooltipRui()
		return
	}

	switch ( dt.commsAction )
	{
		case eCommsAction.INVENTORY_NEED_AMMO_BULLET:
		case eCommsAction.INVENTORY_NEED_AMMO_SPECIAL:
		case eCommsAction.INVENTORY_NEED_AMMO_HIGHCAL:
		case eCommsAction.INVENTORY_NEED_AMMO_SHOTGUN:



		case eCommsAction.INVENTORY_NEED_AMMO_SNIPER:
		case eCommsAction.INVENTORY_NEED_AMMO_ARROWS:
			dt.commsPromptDefault = IsControllerModeActive() ? "#PING_PROMPT_REQUEST_AMMO_GAMEPAD" : "#PING_PROMPT_REQUEST_AMMO"
	}

	string commsPrompt = dt.commsPromptDefault
	if ( IsBitFlagSet( dt.tooltipFlags, eToolTipFlag.EMPTY_SLOT ) || ( dt.commsAction != eCommsAction.BLANK ) && commsPrompt == "" )
		commsPrompt = IsControllerModeActive() ? "#PING_PROMPT_REQUEST_GAMEPAD" : "#PING_PROMPT_REQUEST"

	var rui = GetTooltipRui()

	if ( file.tooltipInfos[ dt.tooltipStyle ].hasActionText )
	{
		array<string> actionList
		if ( dt.actionHint1 != "" )
			actionList.append( dt.actionHint1 )
		if ( dt.actionHint2 != "" )
			actionList.append( dt.actionHint2 )
		if ( dt.actionHint3 != "" )
			actionList.append( dt.actionHint3 )
		if ( dt.actionHint4 != "" )
			actionList.append( dt.actionHint4 )

		RuiSetString( rui, "titleText", dt.titleText )
		RuiSetString( rui, "descText", dt.descText )
		RuiSetString( rui, "actionText1", actionList.len() > 0 ? actionList[0] : "" )
		RuiSetString( rui, "actionText2", actionList.len() > 1 ? actionList[1] : ""  )
		RuiSetString( rui, "actionText3", actionList.len() > 2 ? actionList[2] : ""  )
		RuiSetString( rui, "actionText4", actionList.len() > 3 ? actionList[3] : ""  )
		RuiSetString( rui, "commsPrompt", commsPrompt )
		RuiSetInt( rui, "tooltipFlags", dt.tooltipFlags )

		if ( file.lastFocusElement != string(focusElement) )
			RuiSetGameTime( rui, "changeTime", ClientTime() )

		file.lastFocusElement = string(focusElement)
	}

	if ( dt.tooltipStyle == eTooltipStyle.DEFAULT )
	{
		RuiSetInt( rui, "rarity", dt.rarity )
		RuiSetAsset( rui, "iconImage", dt.iconImage )
	}

	if ( dt.tooltipStyle == eTooltipStyle.CLUB_MEMBER )
	{
		RuiSetInt( rui, "memberRank", dt.clubMemberData.memberRank )
		RuiSetBool( rui, "isOnline", dt.clubMemberData.isOnline )
		RuiSetBool( rui, "isInGame", dt.clubMemberData.isInGame )
		RuiSetBool( rui, "isInMatch", dt.clubMemberData.isInMatch )
	}

	if ( dt.tooltipStyle == eTooltipStyle.CUSTOM_MATCHES )
	{
		RuiSetBool( rui, "isAdmin", dt.customMatchData.isAdmin )
		RuiSetInt( rui, "adminActions", dt.customMatchData.isAdmin ? dt.customMatchData.adminActions : 0 )
		RuiSetInt( rui, "actionEnabledMask", dt.customMatchData.actionEnabledMask )
	}

	if ( dt.tooltipStyle == eTooltipStyle.STORE_CONFIRM )
	{
		RuiSetFloat3( rui, "descTextAltColor", dt.storeTooltipData.tooltipAltDescColor )
		RuiSetInt( rui, "rarity", dt.rarity )
	}

	if ( dt.tooltipStyle == eTooltipStyle.CURRENCY )
	{
		RuiSetBool( rui, "premiumCurrencyIsNegative", dt.currencyToolTipData.premiumCurrencyIsNegative )
	}

	if ( dt.tooltipStyle == eTooltipStyle.BOOSTED )
	{
		RuiSetInt( rui, "state", dt.boostedToolTipData.state )
	}

	if ( dt.tooltipStyle == eTooltipStyle.MULTI_ITEM_LIST )
	{
		for ( int idx = 0; idx < MULTI_ITEM_TOOLTIP_MAX_COUNT; idx++ )
		{
			if ( dt.multiItemListTooltipData.tooltipItems.len() > idx )
			{
				TooltipItemEntry itemEntry = dt.multiItemListTooltipData.tooltipItems[idx]

				RuiSetBool( rui, "visible" + idx, true )

				RuiSetString( rui, "titleText" + idx, itemEntry.titleText )
				RuiSetColorAlpha( rui, "titleTextColor" + idx, itemEntry.titleTextColor, 1.0 )

				RuiSetString( rui, "descText" + idx, itemEntry.descText )
				RuiSetColorAlpha( rui, "descTextColor" + idx, itemEntry.descTextColor, 1.0 )

				RuiSetAsset( rui, "image" + idx, itemEntry.image )
				RuiSetColorAlpha( rui, "imageColor" + idx, itemEntry.imageColor, 1.0 )
			}
			else
			{
				RuiSetBool( rui, "visible" + idx, false )

				RuiSetString( rui, "titleText" + idx, "" )
				RuiSetColorAlpha( rui, "titleTextColor" + idx, <1, 1, 1>, 1 )

				RuiSetString( rui, "descText" + idx, "" )
				RuiSetColorAlpha( rui, "descTextColor" + idx, <0.55, 0.55, 0.55>, 1 )

				RuiSetAsset( rui, "image" + idx, $"" )
				RuiSetColorAlpha( rui, "imageColor" + idx, <1, 1, 1>, 1 )
			}
		}
	}


	if ( dt.tooltipStyle == eTooltipStyle.PROGRESSIVE_ENDORSEMENT )
	{
		RuiSetBool( rui, "isProgressive", dt.isProgressive )
		RuiSetInt( rui, "progress", dt.progress )
		RuiSetString( rui, "progressType", dt.progressionType )
		if (dt.goals.len() > 0)
		{
			for( int goalIndex = 1; goalIndex < 2; goalIndex++ ) 
				RuiSetFloat( rui, "goal" + goalIndex, dt.goals[goalIndex - 1] )
		}
		RuiSetInt( rui, "rarity", dt.rarity )
		RuiSetString( rui, "standardPower", dt.standardPower )
		RuiSetString( rui, "enhancedPower", dt.enhancedPower )
	}



	if ( dt.tooltipStyle == eTooltipStyle.WEAPON_INVENTORY_TOOLTIP )
	{
		RuiSetInt( rui, "rarity", dt.rarity )
		RuiSetBool( rui, "displayStats", true )
		RuiSetBoolIfExists( rui, "hasStockpileRegen", dt.hasAmmoRegen )

		int index = 1
		foreach ( weaponStat in dt.lootPromptData.stats )
		{
			int posOrNeg = 0
			if ( weaponStat.linearStatValAdded > 0 )
			{
				posOrNeg = 1
			}
			else if ( weaponStat.linearStatValAdded < 0 )
			{
				posOrNeg = -1
			}
			if ( weaponStat.statRef == "damage_near_value" )
			{
				RuiSetFloatIfExists( rui, "damageStat", weaponStat.newStatValue )
				RuiSetIntIfExists( rui, "damageDiffPosOrNeg", posOrNeg )
				RuiSetStringIfExists( rui, "dmgShortLabel", weaponStat.statShortName )
			}
			else if ( weaponStat.statRef == "damage_headshot" )
			{
				RuiSetFloatIfExists( rui, "headStat", weaponStat.newStatValue )
				RuiSetIntIfExists( rui, "headDiffPosOrNeg", posOrNeg )
				RuiSetStringIfExists( rui, "headShortLabel", weaponStat.statShortName )
			}
			else if ( weaponStat.statRef == "fire_rate" )
			{
				RuiSetFloatIfExists( rui, "rofStat", weaponStat.newStatValue )
				RuiSetIntIfExists( rui, "rofDiffPosOrNeg", posOrNeg )
				RuiSetStringIfExists( rui, "rofShortLabel", weaponStat.statShortName )
			}
			else if ( weaponStat.statRef == "ammo_clip_size" )
			{
				RuiSetFloatIfExists( rui, "magStat", weaponStat.newStatValue )
				RuiSetIntIfExists( rui, "magDiffPosOrNeg", posOrNeg )
				RuiSetStringIfExists( rui, "magShortLabel", weaponStat.statShortName )
			}
			else if ( weaponStat.statRef == "ammo_stockpile_max" && dt.hasAmmoRegen )
			{	
				RuiSetFloatIfExists( rui, "stockpileMaxNewVal", weaponStat.newStatValue )
				RuiSetFloatIfExists( rui, "stockpileMaxOldVal", weaponStat.previousStatValue )
				RuiSetStringIfExists( rui, "stockpileLabel", weaponStat.statName )
				RuiSetImageIfExists( rui, "stockpileAmmoImage", $"rui/hud/gametype_icons/survival/sur_ammo_special"  )
			}
			else
			{
				Assert( index <= ATTACHMENT_STAT_MAX_NUM )

				RuiSetStringIfExists( rui, "weaponStatName" + string(index), weaponStat.statName )
				RuiSetFloatIfExists( rui, "weaponStatLinearPrevVal" + string( index ), weaponStat.linearPreviousVal )
				RuiSetFloatIfExists( rui, "weaponStatLinearNewVal" + string( index ), weaponStat.linearNewVal )
				RuiSetFloatIfExists( rui, "weaponStatNewVal" + string( index ), weaponStat.newStatValue )
				RuiSetFloatIfExists( rui, "weaponStatOldVal" + string( index ), weaponStat.previousStatValue )
				index++
			}
		}

		if ( dt.lootPromptData.extraStat.statName != "" )
		{
			RuiSetStringIfExists( rui, "extraStatName", dt.lootPromptData.extraStat.statName )
			RuiSetBoolIfExists( rui, "isExtraStatPos", dt.lootPromptData.extraStat.isStatImproved )
			RuiSetFloat3IfExists( rui, "extraStatTextColor", SrgbToLinear( GetKeyColor( COLORID_LOOT_TIER4 ) / 255.0 ) )
		}
		else
		{
			RuiSetStringIfExists( rui, "extraStatName", "" )
			RuiSetBoolIfExists( rui, "isExtraStatPos", true )
			RuiSetFloat3IfExists( rui, "extraStatTextColor", <0,0,0> )
		}

	}
	else if ( dt.tooltipStyle == eTooltipStyle.ATTACHMENT_INVENTORY_TOOLTIP )
	{
		RuiSetBoolIfExists( rui, "displayStats", true )
		RuiSetBoolIfExists( rui, "hasStockpileRegen", false )
		RuiSetBoolIfExists( rui, "isHopup", dt.lootPromptData.isHopup )


		if ( dt.tooltipStyle == eTooltipStyle.ATTACHMENT_INVENTORY_TOOLTIP )
		{
			for ( int index = 1; index <= ATTACHMENT_STAT_MAX_NUM; index++ )
			{
				RuiSetIntIfExists( rui, "rarity", dt.rarity )

				if ( dt.lootPromptData.stats.len() >= index )
				{
					WeaponStatData weaponStat = dt.lootPromptData.stats[index - 1]

					if ( weaponStat.statRef == "ammo_stockpile_max" )
					{
						RuiSetBoolIfExists( rui, "hasStockpileRegen", true )	

						RuiSetFloatIfExists( rui, "stockpileMaxNewVal", weaponStat.newStatValue )
						RuiSetFloatIfExists( rui, "stockpileMaxOldVal", weaponStat.previousStatValue )
						RuiSetStringIfExists( rui, "stockpileLabel", weaponStat.statName )
						RuiSetImageIfExists( rui, "stockpileAmmoImage", $"rui/hud/gametype_icons/survival/sur_ammo_special" )
					}
					else
					{
						RuiSetStringIfExists( rui, "weaponStatName" + string(index), weaponStat.statName )
						RuiSetFloatIfExists( rui, "weaponStatLinearPrevVal" + string( index ), weaponStat.linearPreviousVal )
						RuiSetFloatIfExists( rui, "weaponStatLinearNewVal" + string( index ), weaponStat.linearNewVal )
						RuiSetFloatIfExists( rui, "weaponStatNewVal" + string( index ), weaponStat.newStatValue )
						RuiSetFloatIfExists( rui, "weaponStatOldVal" + string( index ), weaponStat.previousStatValue )

					}
				}
				else
				{
					RuiSetStringIfExists( rui, "weaponStatName" + string(index), "" )
					RuiSetFloatIfExists( rui, "weaponStatLinearPrevVal" + string( index ), 0.0 )
					RuiSetFloatIfExists( rui, "weaponStatLinearNewVal" + string( index ), 0.0 )
					RuiSetFloatIfExists( rui, "weaponStatNewVal" + string( index ), 0.0 )
					RuiSetFloatIfExists( rui, "weaponStatOldVal" + string( index ), 0.0 )
				}
			}

			if ( dt.lootPromptData.extraStat.statName != "" )
			{
				RuiSetStringIfExists( rui, "extraStatName", dt.lootPromptData.extraStat.statName )
				RuiSetBoolIfExists( rui, "isExtraStatPos", dt.lootPromptData.extraStat.isStatImproved )
				RuiSetFloat3IfExists( rui, "extraStatTextColor", SrgbToLinear( GetKeyColor( COLORID_LOOT_TIER4 ) / 255.0 ) )
			}
			else
			{
				RuiSetStringIfExists( rui, "extraStatName", "" )
				RuiSetBoolIfExists( rui, "isExtraStatPos", true )
				RuiSetFloat3IfExists( rui, "extraStatTextColor", <0,0,0> )
			}
		}

	}


	if ( dt.usePromptTextOverride.len() > 0 )
	{
		RuiSetString( rui, "usePromptText", dt.usePromptTextOverride )
	}
}

void function AddCallback_OnUpdateTooltip( int style, void functionref(int style, ToolTipData) func )
{
	Assert( !file.onUpdateTooltipCallbacks[ style ].contains( func ) )

	file.onUpdateTooltipCallbacks[ style ].append( func )
}
























