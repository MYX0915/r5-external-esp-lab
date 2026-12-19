global function Ability_SnapBack_FightersGear_India_Init
global function Ability_SnapBack_FightersGear_India_IsEnabled
global function Ability_SnapBack_FightersGear_India_IsValidRef
global function Ability_SnapBack_FightersGear_India_CanDropEquipmentOnDeath
global function Ability_SnapBack_FightersGear_India_GetUniqueFighterData





const string ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_ENABLED = "ability_snapback_fighters_gear_india_is_enabled"




global const string ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF = ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE + "_india"
const string FIGHTERS_GEAR_INDIA_TACTICAL_REF = "mp_ability_snbk_teleport"
const string FIGHTERS_GEAR_INDIA_ULTIMATE_REF = "mp_weapon_snbk_mortar_fireball"
const string FIGHTERS_GEAR_INDIA_MELEE_MOD_REF = "india_melee"
const string FIGHTERS_GEAR_INDIA_LOW_GRAV_MOD = "low_gravity_2"


const asset FIGHTERS_GEAR_INDIA_TRANSFORMATION_IN_FX = $"P_snapback_india_powerup_start"
const asset FIGHTERS_GEAR_INDIA_FIGHTER_PASSIVE_AURA_FX = $"P_snapback_india_powerup_end"
const asset FIGHTERS_GEAR_INDIA_TRANSFORMATION_OUT_FX = $"P_snapback_india_powerdown"
const asset EXTENDED_MELEE_FX = $"P_snapback_india_melee"


const string SFX_SELECTED_FIGHTER_INDIA = "Snbk_UI_FighterSelected_India_1p"
const string SFX_TRANSFORM_IN_INDIA = "Snbk_Gears_Activate_India_1p"
const string SFX_TRANSFORM_OUT_INDIA = "Snbk_Gears_Disable_India_1p"

const array<int> SNAPBACK_FIGHTERS_GEAR_INDIA_FIGHTER_PASSIVES = [
	
	ePassives.PAS_AUGMENT_SPEED,
	ePassives.PAS_SHOULDER_BASH, 
]



struct
{
	bool droppedOnDeath = false

	
	float fxX = 0
	float fxY = 0
	float fxZ = 0

	
	float endFxX = 20
	float endFxY = 1
	float endFxZ = -50
}
tuning

struct 
{
	int meleeParticleSystemIndex = -1
}
file


void function Ability_SnapBack_FightersGear_India_Init()
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() || !Ability_SnapBack_FightersGear_India_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF )
		return
	}

	RegisterTuningStruct( "tuning", "snapback_fighters_gear_india_" )

	AddCallback_OnPassiveChanged( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_INDIA, Ability_SnapBack_FightersGear_India_OnPassiveChanged )

	PrecacheWeapon( FIGHTERS_GEAR_INDIA_TACTICAL_REF )
	PrecacheWeapon( FIGHTERS_GEAR_INDIA_ULTIMATE_REF )

	PrecacheParticleSystem( FIGHTERS_GEAR_INDIA_TRANSFORMATION_IN_FX )
	PrecacheParticleSystem( FIGHTERS_GEAR_INDIA_TRANSFORMATION_OUT_FX )
	PrecacheParticleSystem( FIGHTERS_GEAR_INDIA_FIGHTER_PASSIVE_AURA_FX )
	file.meleeParticleSystemIndex = PrecacheParticleSystem( EXTENDED_MELEE_FX )






		AddCallback_OnClientScriptInit( FightersGear_India_RegisterTooltipCallback )

}

bool function Ability_SnapBack_FightersGear_India_IsEnabled()
{
	return GetCurrentPlaylistVarBool( ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_ENABLED, false )
}

bool function Ability_SnapBack_FightersGear_India_IsValidRef( string ref )
{
	return (ref.find( ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF ) != -1)
}

bool function Ability_SnapBack_FightersGear_India_CanDropEquipmentOnDeath()
{
	return tuning.droppedOnDeath
}

UniqueFighterData function Ability_SnapBack_FightersGear_India_GetUniqueFighterData()
{
	UniqueFighterData data

	if ( !Ability_SnapBack_FightersGear_India_IsEnabled() )
		return data

	data.fighterRef = ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF

	data.canDropAsLoot = tuning.droppedOnDeath

	data.tacticalAbilityRef = FIGHTERS_GEAR_INDIA_TACTICAL_REF
	data.ultimateAbilityRef = FIGHTERS_GEAR_INDIA_ULTIMATE_REF
	data.meleeMod = FIGHTERS_GEAR_INDIA_MELEE_MOD_REF
	data.fighterPassives = SNAPBACK_FIGHTERS_GEAR_INDIA_FIGHTER_PASSIVES

	data.announcmentText = "#ANNOUNCEMENT_FIGHTERSGEAR_INDIA"
	data.inventoryTextOverride = "#SNAPBACK_FIGHTERSGEAR_INDIA_TRANSFORMED_DESC"
	data.fighterSelectionSFX = SFX_SELECTED_FIGHTER_INDIA

	data.transformationInFX = FIGHTERS_GEAR_INDIA_TRANSFORMATION_IN_FX
	data.transformationOutFX = FIGHTERS_GEAR_INDIA_TRANSFORMATION_OUT_FX
	data.fighterPassiveAuraFX = FIGHTERS_GEAR_INDIA_FIGHTER_PASSIVE_AURA_FX

	data.transformInSFX = SFX_TRANSFORM_IN_INDIA
	data.transformOutSFX = SFX_TRANSFORM_OUT_INDIA

	return data
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif

void function Ability_SnapBack_FightersGear_India_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !IsValidPlayer( player ) )
		return

	if ( nowHas )
	{
		if ( !HasPlayerSettingMod( player, FIGHTERS_GEAR_INDIA_LOW_GRAV_MOD ) )
		{
			GivePlayerSettingsMods( player, [FIGHTERS_GEAR_INDIA_LOW_GRAV_MOD] )
		}
	}
	else
	{
		if ( HasPlayerSettingMod( player, FIGHTERS_GEAR_INDIA_LOW_GRAV_MOD ) )
		{
			TakePlayerSettingsMods( player, [FIGHTERS_GEAR_INDIA_LOW_GRAV_MOD] )
		}
	}
}

bool function Ability_SnapBack_FightersGear_India_OnMeleeAttackAnimEvent( entity attacker, entity meleeAttackWeapon, int impactTableOverride )
{
	if ( !PlayerHasPassive( attacker, ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_INDIA ) )
		return false

	if ( !FightersGear_WeaponIsFightersGear( meleeAttackWeapon ) )
		return false

	return true
}


void function FightersGear_India_RegisterTooltipCallback( entity player )
{
	AddCallback_OnUpdateTooltip( eTooltipStyle.DEFAULT, FightersGear_India_OnUpdateTooltip )
}



void function FightersGear_India_OnUpdateTooltip( int style, ToolTipData tooltipData )
{
	if ( tooltipData.titleText != Localize( "#WPN_SNAPBACK_FIGHTERSGEAR_INDIA_NAME" ) )
		return

	entity player = GetLocalViewPlayer()

	bool isFighter = PlayerHasPassive( player, ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_INDIA )
	bool hasEnoughGauge = FighterGear_CanPlayerTransformFromGaugeValue( player )

	tooltipData.rarity = 4
	tooltipData.iconImage = $"rui/hud/wildcard_huds/snapback/icon_india_snapback"
	tooltipData.titleText = "#WPN_SNAPBACK_FIGHTERSGEAR_INDIA_NAME"
	tooltipData.descText = isFighter ? "#SNAPBACK_FIGHTERSGEAR_INDIA_TRANSFORMED_LONGDESC" : "#WPN_SNAPBACK_FIGHTERSGEAR_INDIA_LONGDESC"
	tooltipData.actionHint4 = "#FIGHTERS_GEAR_CAN_NOT_DROP"
	tooltipData.actionHint3 = Localize( "#WPN_SNBK_TELEPORT_SHORT_ICON" ) + " : " + Localize( "#WPN_SNBK_TELEPORT_INV_DESC" )
	tooltipData.actionHint2 = Localize( "#WPN_MORTAR_FIREBALL_SHORT_ICON" ) + " : " + Localize( IsControllerModeActive() ? "#WPN_MORTAR_FIREBALL_LONGDESC_CONTROLLER" : "#WPN_MORTAR_FIREBALL_LONGDESC" )
	tooltipData.actionHint1 = isFighter ? "#SNAPBACK_FIGHTERS_GEAR_LOOT_ALT" : hasEnoughGauge ? "#SNAPBACK_FIGHTERS_GEAR_LOOT_ALT_ENTER" : "#FIGHTERS_GEAR_CAN_NOT_TRANSFORM_GAUGE"
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____VFX___________________________(){}
#endif























































