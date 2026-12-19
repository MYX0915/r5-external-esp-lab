global function Ability_SnapBack_FightersGear_Japan_Demon_Init
global function Ability_SnapBack_FightersGear_Japan_Demon_IsEnabled
global function Ability_SnapBack_FightersGear_Japan_Demon_IsValidRef
global function Ability_SnapBack_FightersGear_Japan_Demon_CanDropEquipmentOnDeath
global function Ability_SnapBack_FightersGear_Japan_Demon_GetUniqueFighterData



const string ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_ENABLED = "ability_snapback_fighters_gear_japan_demon_is_enabled"




global const string ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF = ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE + "_japan_demon"
const string FIGHTERS_GEAR_JAPAN_DEMON_TACTICAL_REF = "mp_ability_snbk_tactical_japan_demon"
const string FIGHTERS_GEAR_JAPAN_DEMON_ULTIMATE_REF = "mp_weapon_snbk_flash_finisher"
const string FIGHTERS_GEAR_JAPAN_DEMON_MELEE_MOD_REF = "japan_demon_melee"


const asset FIGHTERS_GEAR_JAPAN_DEMON_TRANSFORMATION_IN_FX = $"P_snapback_japan_demon_powerup_start"
const asset FIGHTERS_GEAR_JAPAN_DEMON_FIGHTER_PASSIVE_AURA_FX = $"P_snapback_japan_demon_powerup_end"
const asset FIGHTERS_GEAR_JAPAN_DEMON_TRANSFORMATION_OUT_FX = $"P_snapback_japan_demon_powerdown"


const string SFX_SELECTED_FIGHTER_JAPAN_DEMON = "Snbk_UI_FighterSelected_Japan_Demon_1p"
const string SFX_TRANSFORM_IN_JAPAN_DEMON = "Snbk_Gears_Activate_JapanDemon_1p"
const string SFX_TRANSFORM_OUT_JAPAN_DEMON = "Snbk_Gears_Disable_JapanDemon_1p"

const array<int> SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_FIGHTER_PASSIVES = [
	ePassives.PAS_ENDORSEMENT_PILOT, 
	
	ePassives.PAS_SHOULDER_BASH, 
	ePassives.PAS_AUGMENT_SPEED
]



struct
{
	bool droppedOnDeath = false

	
	bool hasCustomCritChance = false
	float critPercChance = 0.33
	float critScale = 1.1
}
tuning


void function Ability_SnapBack_FightersGear_Japan_Demon_Init()
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() || !Ability_SnapBack_FightersGear_Japan_Demon_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF )
		return
	}

	RegisterTuningStruct( "tuning", "snapback_fighters_gear_japan_demon_" )

	AddCallback_OnPassiveChanged( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON, Ability_SnapBack_FightersGear_Japan_Demon_OnPassiveChanged )

	PrecacheWeapon( FIGHTERS_GEAR_JAPAN_DEMON_TACTICAL_REF )
	PrecacheWeapon( FIGHTERS_GEAR_JAPAN_DEMON_ULTIMATE_REF )

	PrecacheParticleSystem( FIGHTERS_GEAR_JAPAN_DEMON_TRANSFORMATION_IN_FX )
	PrecacheParticleSystem( FIGHTERS_GEAR_JAPAN_DEMON_TRANSFORMATION_OUT_FX )
	PrecacheParticleSystem( FIGHTERS_GEAR_JAPAN_DEMON_FIGHTER_PASSIVE_AURA_FX )






		AddCallback_OnClientScriptInit( FightersGear_Japan_Demon_RegisterTooltipCallback )

}

bool function Ability_SnapBack_FightersGear_Japan_Demon_IsEnabled()
{
	return GetCurrentPlaylistVarBool( ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_ENABLED, false )
}

bool function Ability_SnapBack_FightersGear_Japan_Demon_IsValidRef( string ref )
{
	return (ref.find( ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF ) != -1)
}

bool function Ability_SnapBack_FightersGear_Japan_Demon_CanDropEquipmentOnDeath()
{
	return tuning.droppedOnDeath
}

UniqueFighterData function Ability_SnapBack_FightersGear_Japan_Demon_GetUniqueFighterData()
{
	UniqueFighterData data

	if ( !Ability_SnapBack_FightersGear_Japan_Demon_IsEnabled() )
		return data

	data.fighterRef = ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF

	data.canDropAsLoot = tuning.droppedOnDeath

	data.fighterPassives = SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_FIGHTER_PASSIVES
	data.tacticalAbilityRef = FIGHTERS_GEAR_JAPAN_DEMON_TACTICAL_REF
	data.ultimateAbilityRef = FIGHTERS_GEAR_JAPAN_DEMON_ULTIMATE_REF
	data.meleeMod = FIGHTERS_GEAR_JAPAN_DEMON_MELEE_MOD_REF

	data.announcmentText = "#ANNOUNCEMENT_FIGHTERSGEAR_JAPAN_DEMON"
	data.inventoryTextOverride = "#SNAPBACK_FIGHTERSGEAR_JAPAN_DEMON_TRANSFORMED_DESC"
	data.fighterSelectionSFX = SFX_SELECTED_FIGHTER_JAPAN_DEMON

	data.transformationInFX = FIGHTERS_GEAR_JAPAN_DEMON_TRANSFORMATION_IN_FX
	data.transformationOutFX = FIGHTERS_GEAR_JAPAN_DEMON_TRANSFORMATION_OUT_FX
	data.fighterPassiveAuraFX = FIGHTERS_GEAR_JAPAN_DEMON_FIGHTER_PASSIVE_AURA_FX

	data.transformInSFX = SFX_TRANSFORM_IN_JAPAN_DEMON
	data.transformOutSFX = SFX_TRANSFORM_OUT_JAPAN_DEMON

	return data
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif

void function Ability_SnapBack_FightersGear_Japan_Demon_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !IsValidPlayer( player ) )
		return

	if ( nowHas )
	{






	}
	else
	{






	}
}

































void function FightersGear_Japan_Demon_RegisterTooltipCallback( entity player )
{
	AddCallback_OnUpdateTooltip( eTooltipStyle.DEFAULT, FightersGear_Japan_Demon_OnUpdateTooltip )
}



void function FightersGear_Japan_Demon_OnUpdateTooltip( int style, ToolTipData tooltipData )
{	
	if ( tooltipData.titleText != Localize( "#WPN_SNAPBACK_FIGHTERSGEAR_JAPAN_DEMON_NAME" ) )
		return

	entity player = GetLocalViewPlayer()

	bool isFighter = PlayerHasPassive( player, ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON )
	bool hasEnoughGauge = FighterGear_CanPlayerTransformFromGaugeValue( player )

	tooltipData.rarity = 4
	tooltipData.iconImage = $"rui/hud/wildcard_huds/snapback/icon_demon_snapback"
	tooltipData.titleText = "#WPN_SNAPBACK_FIGHTERSGEAR_JAPAN_DEMON_NAME"
	tooltipData.descText = isFighter ? "#SNAPBACK_FIGHTERSGEAR_JAPAN_DEMON_TRANSFORMED_LONGDESC" : "#WPN_SNAPBACK_FIGHTERSGEAR_JAPAN_DEMON_LONGDESC"
	tooltipData.actionHint4 = "#FIGHTERS_GEAR_CAN_NOT_DROP"
	tooltipData.actionHint3 = Localize( "#WPN_SNBK_TACTICAL_JAPAN_DEMON_SHORT_ICON" ) + " : " + Localize( "#WPN_SNBK_TACTICAL_JAPAN_DEMON_INV_DESC" )
	tooltipData.actionHint2 = Localize( "#WPN_FLASH_FINISHER_SHORT_ICON" ) + " : " + Localize( IsControllerModeActive() ? "#WPN_FLASH_FINISHER_LONGDESC_CONTROLLER" : "#WPN_FLASH_FINISHER_LONGDESC" )
	tooltipData.actionHint1 = isFighter ? "#SNAPBACK_FIGHTERS_GEAR_LOOT_ALT" : hasEnoughGauge ? "#SNAPBACK_FIGHTERS_GEAR_LOOT_ALT_ENTER" : "#FIGHTERS_GEAR_CAN_NOT_TRANSFORM_GAUGE"
}

