global function Ability_SnapBack_FightersGear_China_Init
global function Ability_SnapBack_FightersGear_China_IsEnabled
global function Ability_SnapBack_FightersGear_China_IsValidRef
global function Ability_SnapBack_FightersGear_China_CanDropEquipmentOnDeath
global function Ability_SnapBack_FightersGear_China_GetUniqueFighterData



const string ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_ENABLED = "ability_snapback_fighters_gear_china_is_enabled"




global const string ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF = ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE + "_china"
const string FIGHTERS_GEAR_CHINA_TACTICAL_REF = "mp_ability_snbk_tactical_china"
const string FIGHTERS_GEAR_CHINA_ULTIMATE_REF = "mp_ability_snbk_energy_sphere"
const string FIGHTERS_GEAR_CHINA_MELEE_MOD_REF = "china_melee"


const asset FIGHTERS_GEAR_CHINA_TRANSFORMATION_IN_FX = $"copy_P_snapback_china_powerup_start"
const asset FIGHTERS_GEAR_CHINA_FIGHTER_PASSIVE_AURA_FX = $"copy_P_snapback_china_powerup_end"
const asset FIGHTERS_GEAR_CHINA_TRANSFORMATION_OUT_FX = $"P_snapback_china_powerdown"


const string SFX_TRANSFORM_IN_CHINA = "Snbk_Gears_Activate_China_1p"
const string SFX_TRANSFORM_OUT_CHINA = "Snbk_Gears_Disable_China_1p"
const string SFX_SELECTED_FIGHTER_CHINA = "Snbk_UI_FighterSelected_China_1p"


const array<int> SNAPBACK_FIGHTERS_GEAR_CHINA_FIGHTER_PASSIVES = [
	ePassives.PAS_ENDORSEMENT_PILOT, 
	ePassives.PAS_SNAPBACK_ASH_DASH, 
	ePassives.PAS_SHOULDER_BASH 
	
]



struct
{
	bool droppedOnDeath = false
}
tuning


void function Ability_SnapBack_FightersGear_China_Init()
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() || !Ability_SnapBack_FightersGear_China_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF )
		return
	}

	RegisterTuningStruct( "tuning", "snapback_fighters_gear_china_" )

	PrecacheWeapon( FIGHTERS_GEAR_CHINA_TACTICAL_REF )
	PrecacheWeapon( FIGHTERS_GEAR_CHINA_ULTIMATE_REF )

	PrecacheParticleSystem( FIGHTERS_GEAR_CHINA_TRANSFORMATION_IN_FX )
	PrecacheParticleSystem( FIGHTERS_GEAR_CHINA_TRANSFORMATION_OUT_FX )
	PrecacheParticleSystem( FIGHTERS_GEAR_CHINA_FIGHTER_PASSIVE_AURA_FX )






		AddCallback_OnClientScriptInit( FightersGear_China_RegisterTooltipCallback )

}

bool function Ability_SnapBack_FightersGear_China_IsEnabled()
{
	return GetCurrentPlaylistVarBool( ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_ENABLED, false )
}

bool function Ability_SnapBack_FightersGear_China_IsValidRef( string ref )
{
	return (ref.find( ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF ) != -1)
}

bool function Ability_SnapBack_FightersGear_China_CanDropEquipmentOnDeath()
{
	return tuning.droppedOnDeath
}

UniqueFighterData function Ability_SnapBack_FightersGear_China_GetUniqueFighterData()
{
	UniqueFighterData data

	if ( !Ability_SnapBack_FightersGear_China_IsEnabled() )
		return data

	data.fighterRef = ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF

	data.canDropAsLoot = tuning.droppedOnDeath

	data.tacticalAbilityRef = FIGHTERS_GEAR_CHINA_TACTICAL_REF
	data.ultimateAbilityRef = FIGHTERS_GEAR_CHINA_ULTIMATE_REF
	data.fighterPassives = SNAPBACK_FIGHTERS_GEAR_CHINA_FIGHTER_PASSIVES
	data.meleeMod = FIGHTERS_GEAR_CHINA_MELEE_MOD_REF

	data.announcmentText = "#ANNOUNCEMENT_FIGHTERSGEAR_CHINA"
	data.inventoryTextOverride = "#SNAPBACK_FIGHTERSGEAR_CHINA_TRANSFORMED_DESC"
	data.fighterSelectionSFX = SFX_SELECTED_FIGHTER_CHINA

	data.transformationInFX = FIGHTERS_GEAR_CHINA_TRANSFORMATION_IN_FX
	data.transformationOutFX = FIGHTERS_GEAR_CHINA_TRANSFORMATION_OUT_FX
	data.fighterPassiveAuraFX = FIGHTERS_GEAR_CHINA_FIGHTER_PASSIVE_AURA_FX

	data.transformInSFX = SFX_TRANSFORM_IN_CHINA
	data.transformOutSFX = SFX_TRANSFORM_OUT_CHINA
	return data
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif


void function FightersGear_China_RegisterTooltipCallback( entity player )
{
	AddCallback_OnUpdateTooltip( eTooltipStyle.DEFAULT, FightersGear_China_OnUpdateTooltip )
}



void function FightersGear_China_OnUpdateTooltip( int style, ToolTipData tooltipData )
{
	if ( tooltipData.titleText != Localize( "#WPN_SNAPBACK_FIGHTERSGEAR_CHINA_NAME" ) )
		return

	entity player = GetLocalViewPlayer()

	bool isFighter = PlayerHasPassive( player, ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_CHINA )
	bool hasEnoughGauge = FighterGear_CanPlayerTransformFromGaugeValue( player )

	tooltipData.rarity = 4
	tooltipData.iconImage = $"rui/hud/wildcard_huds/snapback/icon_china_snapback"
	tooltipData.titleText = "#WPN_SNAPBACK_FIGHTERSGEAR_CHINA_NAME"
	tooltipData.descText = isFighter ? "#SNAPBACK_FIGHTERSGEAR_CHINA_TRANSFORMED_LONGDESC" : "#WPN_SNAPBACK_FIGHTERSGEAR_CHINA_LONGDESC"
	tooltipData.actionHint4 = "#FIGHTERS_GEAR_CAN_NOT_DROP"
	tooltipData.actionHint3 = Localize( "#WPN_SNBK_TACTICAL_CHINA_SHORT_ICON" ) + " : " + Localize( "#WPN_SNBK_TACTICAL_CHINA_INV_DESC" )
	tooltipData.actionHint2 = Localize( "#WPN_ENERGY_SPHERE_SHORT_ICON" ) + " : " + Localize( IsControllerModeActive() ? "#WPN_ENERGY_SPHERE_LONGDESC_CONTROLLER" : "#WPN_ENERGY_SPHERE_LONGDESC" )
	tooltipData.actionHint1 = isFighter ? "#SNAPBACK_FIGHTERS_GEAR_LOOT_ALT" : hasEnoughGauge ? "#SNAPBACK_FIGHTERS_GEAR_LOOT_ALT_ENTER" : "#FIGHTERS_GEAR_CAN_NOT_TRANSFORM_GAUGE"
}

