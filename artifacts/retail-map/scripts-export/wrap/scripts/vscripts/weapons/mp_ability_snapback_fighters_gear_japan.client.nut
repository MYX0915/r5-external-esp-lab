global function Ability_SnapBack_FightersGear_Japan_Init
global function Ability_SnapBack_FightersGear_Japan_IsEnabled
global function Ability_SnapBack_FightersGear_Japan_IsValidRef
global function Ability_SnapBack_FightersGear_Japan_CanDropEquipmentOnDeath
global function Ability_SnapBack_FightersGear_Japan_GetUniqueFighterData



const string ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_ENABLED = "ability_snapback_fighters_gear_japan_is_enabled"




global const string ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF = ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE + "_japan"
const string FIGHTERS_GEAR_JAPAN_TACTICAL_REF = "mp_ability_snbk_wave_motion_fist"
const string FIGHTERS_GEAR_JAPAN_ULTIMATE_REF = "mp_ability_snbk_rising_fist"
const string FIGHTERS_GEAR_JAPAN_MELEE_MOD_REF = "japan_melee"


const asset FIGHTERS_GEAR_JAPAN_TRANSFORMATION_IN_FX = $"P_snapback_japan_powerup_start"
const asset FIGHTERS_GEAR_JAPAN_FIGHTER_PASSIVE_AURA_FX = $"P_snapback_japan_powerup_end"
const asset FIGHTERS_GEAR_JAPAN_TRANSFORMATION_OUT_FX = $"P_snapback_japan_powerdown"


const string SFX_TRANSFORM_IN_JAPAN = "Snbk_Gears_Activate_Japan_1p"
const string SFX_TRANSFORM_OUT_JAPAN = "Snbk_Gears_Disable_Japan_1p"


const string SFX_SELECTED_FIGHTER_JAPAN = "Snbk_UI_FighterSelected_Japan_1p"

const array<int> SNAPBACK_FIGHTERS_GEAR_JAPAN_FIGHTER_PASSIVES = [
	ePassives.PAS_ENDORSEMENT_PILOT, 
	ePassives.PAS_SNAPBACK_ASH_DASH, 
	ePassives.PAS_SHOULDER_BASH, 
]



struct
{
	bool droppedOnDeath = false
}
tuning


void function Ability_SnapBack_FightersGear_Japan_Init()
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() || !Ability_SnapBack_FightersGear_Japan_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF )
		return
	}

	RegisterTuningStruct( "tuning", "snapback_fighters_gear_japan_" )

	PrecacheWeapon( FIGHTERS_GEAR_JAPAN_TACTICAL_REF )
	PrecacheWeapon( FIGHTERS_GEAR_JAPAN_ULTIMATE_REF )

	PrecacheParticleSystem( FIGHTERS_GEAR_JAPAN_TRANSFORMATION_IN_FX )
	PrecacheParticleSystem( FIGHTERS_GEAR_JAPAN_TRANSFORMATION_OUT_FX )
	PrecacheParticleSystem( FIGHTERS_GEAR_JAPAN_FIGHTER_PASSIVE_AURA_FX )






		AddCallback_OnClientScriptInit( FightersGear_Japan_RegisterTooltipCallback )

}

bool function Ability_SnapBack_FightersGear_Japan_IsEnabled()
{
	return GetCurrentPlaylistVarBool( ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_ENABLED, false )
}

bool function Ability_SnapBack_FightersGear_Japan_IsValidRef( string ref )
{
	return (ref.find( ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF ) != -1)
}

bool function Ability_SnapBack_FightersGear_Japan_CanDropEquipmentOnDeath()
{
	return tuning.droppedOnDeath
}

UniqueFighterData function Ability_SnapBack_FightersGear_Japan_GetUniqueFighterData()
{
	UniqueFighterData data

	if ( !Ability_SnapBack_FightersGear_Japan_IsEnabled() )
		return data

	data.fighterRef = ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF

	data.canDropAsLoot = tuning.droppedOnDeath

	data.tacticalAbilityRef = FIGHTERS_GEAR_JAPAN_TACTICAL_REF
	data.ultimateAbilityRef = FIGHTERS_GEAR_JAPAN_ULTIMATE_REF
	data.meleeMod = FIGHTERS_GEAR_JAPAN_MELEE_MOD_REF
	data.fighterPassives = SNAPBACK_FIGHTERS_GEAR_JAPAN_FIGHTER_PASSIVES

	data.announcmentText = "#ANNOUNCEMENT_FIGHTERSGEAR_JAPAN"
	data.inventoryTextOverride = "#SNAPBACK_FIGHTERSGEAR_JAPAN_TRANSFORMED_DESC"
	data.fighterSelectionSFX = SFX_SELECTED_FIGHTER_JAPAN

	data.transformationInFX = FIGHTERS_GEAR_JAPAN_TRANSFORMATION_IN_FX
	data.transformationOutFX = FIGHTERS_GEAR_JAPAN_TRANSFORMATION_OUT_FX
	data.fighterPassiveAuraFX = FIGHTERS_GEAR_JAPAN_FIGHTER_PASSIVE_AURA_FX

	data.transformInSFX = SFX_TRANSFORM_IN_JAPAN
	data.transformOutSFX = SFX_TRANSFORM_OUT_JAPAN
	return data
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif


void function FightersGear_Japan_RegisterTooltipCallback( entity player )
{
	AddCallback_OnUpdateTooltip( eTooltipStyle.DEFAULT, FightersGear_Japan_OnUpdateTooltip )
}



void function FightersGear_Japan_OnUpdateTooltip( int style, ToolTipData tooltipData )
{
	if ( tooltipData.titleText != Localize( "#WPN_SNAPBACK_FIGHTERSGEAR_JAPAN_NAME" ) )
		return

	entity player = GetLocalViewPlayer()

	bool isFighter = PlayerHasPassive( player, ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN )
	bool hasEnoughGauge = FighterGear_CanPlayerTransformFromGaugeValue( player )

	tooltipData.rarity = 4
	tooltipData.iconImage = $"rui/hud/wildcard_huds/snapback/icon_japan_snapback"
	tooltipData.titleText = "#WPN_SNAPBACK_FIGHTERSGEAR_JAPAN_NAME"
	tooltipData.descText = isFighter ? "#SNAPBACK_FIGHTERSGEAR_JAPAN_TRANSFORMED_LONGDESC" : "#WPN_SNAPBACK_FIGHTERSGEAR_JAPAN_LONGDESC"
	tooltipData.actionHint4 = "#FIGHTERS_GEAR_CAN_NOT_DROP"
	tooltipData.actionHint3 = Localize( "#WPN_WAVE_MOTION_SHORT_ICON" ) + " : " + Localize( "#WPN_WAVE_MOTION_FIST_INV_DESC" )
	tooltipData.actionHint2 = Localize( "#WPN_RISING_FIST_SHORT_ICON" ) + " : " + Localize( IsControllerModeActive()  ? "#WPN_RISING_FIST_LONGDESC_CONTROLLER": "#WPN_RISING_FIST_LONGDESC" )
	tooltipData.actionHint1 = isFighter ? "#SNAPBACK_FIGHTERS_GEAR_LOOT_ALT" : hasEnoughGauge ? "#SNAPBACK_FIGHTERS_GEAR_LOOT_ALT_ENTER" : "#FIGHTERS_GEAR_CAN_NOT_TRANSFORM_GAUGE"
}

