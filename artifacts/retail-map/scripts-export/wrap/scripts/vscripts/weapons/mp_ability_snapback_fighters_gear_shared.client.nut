














global function Ability_SnapBack_FightersGear_Shared_Init
global function Ability_SnapBack_FightersGear_IsEnabled
global function FightersGear_SelectionMenu_IsEnabled
global function Ability_SnapBack_FightersGear_IsValidRef
global function SnapBack_FightersGear_GetValidFighterGearRefs
global function Snapback_FightersGear_GetEquippedFighterGearLootRef
global function SnapBack_FightersGear_PlayerAtMaxFighterGauge
global function FightersGear_GetFighterGaugeMaxFillAmount
global function FightersGear_GetFightersGaugeSegmentCount
global function FightersGear_NewFighterNagIsActive
global function Ability_SnapBack_FightersGear_CanSpawnInDeathBox
global function Ability_SnapBack_FightersGear_TryActivate
global function SnapBack_FightersGear_GetCooldownTotal
global function SnapBack_IsPlayerInFightersGear
global function FightersGear_GetFighterSpecificMeleeMod
global function SnapBack_FightersGear_GetPassiveForLootRef
global function FightersGear_GetPlayerFighterGaugeFill
global function FighterGear_CanPlayerTransformFromGaugeValue
global function FightersGear_CanPlayerPerformAbility
global function IsFiringRangeOrBoxMap
global function CanFighterAbilityDamageHitEntity
global function FightersGear_GetFighterGaugeFillOnDamage

global function SnapBack_AddCallback_OnPlayerEnterFighterMode
global function SnapBack_AddCallback_OnPlayerExitFighterMode





























global function FightersGear_ResetMeleeCombo
global function FightersGear_IncreaseMeleeCombo_Thread
global function FightersGear_ResetMeleeComboForBlock_Thread

global function ServerToClient_FightersGear_Transform_Messaging
global function ServerToClient_FightersGear_GaugeDecayStart_Messaging
global function ServerToClient_FightersGear_ShowSelectionNag
global function ServerToClient_FightersGear_ShowHint
global function ClientToServer_FightersGear_SelectFighter
global function ClientToServer_FightersGear_SetSelectNag
global function ClientToServer_FightersGear_ExitFighterModeOnCharSelectOpen

global function ServerToClient_FightersGear_SetTargetingRuiHasTarget


global function FightersGear_CreateTargetingRui
global function FightersGear_DestroyTargetingRui
global function ServerToClient_FightersGear_EndRuiThread
global function FightersGear_OnPlayerSelectedFighter_ClearNag
global function FightersGear_OnPlayerSelectedFighter_ShowAnnouncement
global function FightersGear_IsSelectionNagVisible
global function SnapBack_FighterGauge_Rui_Thread
global function FightersGear_GetFighterPortraitImage
global function FightersGear_GetFighterGearIcon
global function FightersGear_GetFighterGearIconForRef
global function FightersGear_GetFighterAbilityDesc
global function FightersGear_GetFighterColor
global function FightersGear_GetFighterIconColor
global function FightersGear_GetFighterBaseColor
global function FightersGear_GetFighterName
global function FightersGear_UpdateInventoryUnitframeTheme
global function FightersGear_UpdateFullmapUnitframeTheme
global function FightersGear_ActivateFighterFrameTheme
global function GetTokenCoinImageFromGearRef










const string PVAR_ABILITY_SNAPBACK_FIGHTERS_GEAR_IS_ENABLED			= "ability_snapback_fighters_gear_is_enabled"
const string PVAR_FIGHTERS_GEAR_SELECTION_MENU_ENABLED				= "fighters_gear_selection_menu_enabled"


const string SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_START						= "ability_snapback_fighters_gear_lifetime_start"
global const string SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_STOP				= "ability_snapback_fighters_gear_lifetime_stop"
global const string SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_STOP_FORCE			= "ability_snapback_fighters_gear_lifetime_stop_force"
const string SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_TRANSFORMED							= "ability_snapback_fighters_gear_transformed"
global const string SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_TRANSFORMATION_START			= "ability_snapback_fighters_gear_transformation_start"
global const string SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_TRANSFORMATION_END			= "ability_snapback_fighters_gear_transformation_end"
global const string SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_FORCE_END_LEGEND_ABILITY		= "ability_snapback_fighters_gear_force_end_legend_ability"
const string SIG_FIGHTERS_GEAR_CLEAR_SELECTION_NAG									= "fighters_gear_clear_selection_nag"
global const string SIG_FIGHTERS_GEAR_ABILITY_FINISHED								= "fighters_gear_ability_finished"
global const string SIG_FIGHTERS_GEAR_GAUGE_EMPTY									= "fighters_gear_gauge_empty"
const string SIG_FIGHTERS_GEAR_COMBO_INCREASED										= "fighters_gear_combo_increased"


global const string ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE = "mp_ability_snapback_fighters_gear"
const asset SNAPBACK_FIGHTERS_GEAR_ICON_JAPAN 			= $"rui/hud/wildcard_huds/snapback/icon_japan_snapback"
const asset SNAPBACK_FIGHTERS_GEAR_ICON_CHINA 			= $"rui/hud/wildcard_huds/snapback/icon_china_snapback"
const asset SNAPBACK_FIGHTERS_GEAR_ICON_INDIA 			= $"rui/hud/wildcard_huds/snapback/icon_india_snapback"
const asset SNAPBACK_FIGHTERS_GEAR_ICON_DEMON 			= $"rui/hud/wildcard_huds/snapback/icon_demon_snapback"
const asset SNAPBACK_FIGHTERS_GEAR_MELEE 				= $"melee_fighters_gear"
const asset SNAPBACK_FIGHTERS_GEAR_MELEE_PRIMARY 		= $"mp_weapon_melee_fighters_gear"
const int FIGHTERS_GEAR_DISABLED_WEAPON_TYPES_EXCEPT_ABILITIES = WPT_ALL_EXCEPT_VIEWHANDS_OR_INCAP & ~WPT_MELEE & ~WPT_TACTICAL & ~WPT_ULTIMATE & ~WPT_OTHER

const string SNAPBACK_FIGHTERSGEAR_COMBO_STRING = "_combo_"
const string SNAPBACK_FIGHTERSGEAR_BLOCK_STRING = "_blocked"

const string FIGHTERSGEAR_FIGHTER_GAUGE_FILL = "snapbackfightergaugefill"
const string FIGHTERSGEAR_FIGHTER_SELECT_NAG = "snapbackfighterselectnag"
const string FIGHTERSGEAR_FIGHTER_INDEX = "snapbackfighterindex"

const float ON_KNOCKED_VFX_DURATION_WAIT = 1.5
const float TRANSFORM_OUT_VFX_DURATION = 1.0
const vector CENTER_OF_MASS_OFFSET = <0.0, 0.0, 40.0>

const string SFX_FIGHTERS_GEAR_TRANSFORM_IN_1P = "Snbk_Gears_Activate_1p"
const string SFX_FIGHTERS_GEAR_TRANSFORM_IN_3P = "Snbk_Gears_Activate_3p"
const string SFX_FIGHTERS_GEAR_TRANSFORM_OUT_1P = "Snbk_Gears_Disable_1p"
const string SFX_FIGHTERS_GEAR_TRANSFORM_OUT_3P = "Snbk_Gears_Disable_3p"
const string SFX_FIGHTERS_GEAR_FULL = "Snbk_UI_Gage_Full_Activate_1p"

const asset VFX_FIGHTERS_GEAR_TRANSFORM_DOWNED = $"P_alter_tac_portal_warp_body"


const asset ASSET_FIGHTERS_GEAR_PING_NAG_RUI = $"ui/endorsement_ping_nag.rpak"


const asset RUI_SNAPBACK_FIGHTER_GAUGE = $"ui/snapback_driveguage.rpak"
const asset RUI_SNAPBACK_WEAPON_WIDGET = $"ui/snapback_weapon_widget.rpak"
const asset RUI_SNAPBACK_FIGHTER_FRAME = $"ui/snapback_fighter_portrait_frame.rpak"


const asset SNAPBACK_FIGHTER_FRAME_OVERLAY = $"rui/hud/wildcard_huds/generic_player_info_theme_border"


const float CLIENT_RUI_TEAMMATE_UNITFRAME_SCALE = 0.4
const float CLIENT_RUI_FRAME_SCALE = 0.5
const float CLIENT_RUI_COMPACT_FRAME_SCALE = 0.8



global const vector SNAPBACK_COLOR_PURPLE_UI 				= <149, 0, 255> / 255.0
global const vector SNAPBACK_COLOR_PURPLE_DARK_UI 			= <63, 5, 84> / 255.0


const vector SNAPBACK_FIGHTERS_GEAR_JAPAN_COLOR_CORE       	= <252, 54, 54> 	
const vector SNAPBACK_FIGHTERS_GEAR_CHINA_COLOR_CORE       	= <0, 135, 186> 	
const vector SNAPBACK_FIGHTERS_GEAR_INDIA_COLOR_CORE       	= <237, 165, 17> 	
const vector SNAPBACK_FIGHTERS_GEAR_DEMON_COLOR_CORE 	  	= <153, 65, 190> 	

const vector SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_UI       	= SNAPBACK_FIGHTERS_GEAR_JAPAN_COLOR_CORE / 255
const vector SNAPBACK_FIGHTER_FRAME_COLOR_CHINA_UI       	= SNAPBACK_FIGHTERS_GEAR_CHINA_COLOR_CORE / 255
const vector SNAPBACK_FIGHTER_FRAME_COLOR_INDIA_UI       	= SNAPBACK_FIGHTERS_GEAR_INDIA_COLOR_CORE / 255
const vector SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_DEMON_UI 	= SNAPBACK_FIGHTERS_GEAR_DEMON_COLOR_CORE / 255



const vector SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_ICON        = <160, 40, 40> / 255
const vector SNAPBACK_FIGHTER_FRAME_COLOR_CHINA_ICON        = <0, 103, 145> / 255
const vector SNAPBACK_FIGHTER_FRAME_COLOR_INDIA_ICON        = <184, 127, 11> / 255
const vector SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_DEMON_ICON  = <117, 46, 147> / 255


const vector SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_BASE        = <50, 4, 4> / 255
const vector SNAPBACK_FIGHTER_FRAME_COLOR_CHINA_BASE        = <5, 26, 51> / 255
const vector SNAPBACK_FIGHTER_FRAME_COLOR_INDIA_BASE        = <54, 29, 4> / 255
const vector SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_DEMON_BASE  = <31, 10, 55> / 255

const vector SNAPBACK_FIGHTER_COLOR_INACTIVE                = COLOR_GRAY / 255


enum eSnapbackFighterThemeState
{
	FIGHTER_GEAR_ACTIVE,    
	FIGHTER_GEAR_TEAMMATE,  

	
	FIGHTER_FRAME_JAPAN,
	FIGHTER_FRAME_JAPAN_TEAMMATE,
	FIGHTER_FRAME_CHINA,
	FIGHTER_FRAME_CHINA_TEAMMATE,
	FIGHTER_FRAME_INDIA,
	FIGHTER_FRAME_INDIA_TEAMMATE,
	FIGHTER_FRAME_JAPAN_DEMON,
	FIGHTER_FRAME_JAPAN_DEMON_TEAMMATE
}

const string SIG_SNAPBACK_FIGHTER_GAUGE_DESTROY_RUI = "SnapBackDriveGaugeDestroyRui"
const string SIG_SNAPBACK_FIGHTERS_GEAR_COOLDOWN_DISPLAY_STOP = "SnapBackFightersGearCooldownDisplayStop"
const string SIG_SNAPBACK_WEAPON_WIDGET_STOP = "SnapBackWeaponWidgetStop"
const string SIG_FIGHTERS_GEAR_GAUGE_REGEN_START = "SnapBackPassiveFighterGaugeRegen"


const asset RUI_TOKEN_COIN_JAPAN = $"rui/hud/wildcard_huds/snapback/loot_japan_coin_snapback"
const asset RUI_TOKEN_COIN_JAPAN_DEMON = $"rui/hud/wildcard_huds/snapback/loot_demon_coin_snapback"
const asset RUI_TOKEN_COIN_CHINA = $"rui/hud/wildcard_huds/snapback/loot_china_coin_snapback"
const asset RUI_TOKEN_COIN_INDIA = $"rui/hud/wildcard_huds/snapback/loot_india_coin_snapback"


const asset RUI_PORTRAIT_JAPAN = $"rui/hud/wildcard_huds/snapback/portrait_japan_snapback"
const asset RUI_PORTRAIT_JAPAN_DEMON = $"rui/hud/wildcard_huds/snapback/portrait_japan_demon_snapback"
const asset RUI_PORTRAIT_CHINA = $"rui/hud/wildcard_huds/snapback/portrait_china_snapback"
const asset RUI_PORTRAIT_INDIA = $"rui/hud/wildcard_huds/snapback/portrait_india_snapback"

global array<string> SNAPBACK_FIGHTERS_GEAR_LOOT_REFS = []

const array<int> SNAPBACK_FIGHTERS_GEAR_FIGHTER_PASSIVES = [
	ePassives.PAS_ENDORSEMENT_PILOT,
	ePassives.PAS_SNAPBACK_ASH_DASH,
	ePassives.PAS_SHOULDER_BASH, 
]

array<string> FIGHTERS_GEAR_DISABLED_PLAYER_MODS_LIST = [
	
]

enum eWeaponType
{
	TACTICAL,
	ULTIMATE
}

enum eFighterMessageType
{
	TRANSFORM_BLOCKED,
	NOT_ENOUGH_GAUGE,
	IN_FIGHT_NIGHT,

	_count
}

global struct SnapbackFighterMatchData
{
	int timesEnteredFighterGear = 0
	int damageBlocked = 0
	int timeInFighterForm = 0
	bool manuallySelectedLegend = false
}

global enum eFighterMatchStat
{
	TIMES_ENTERED_FIGHTER_GEAR,
	TIME_IN_FIGHTER_FORM,
	DAMAGE_BLOCKED,
	MANUAL_FIGHTER_SELECTED,

	_count
}

struct
{
	bool hasGaugeBasedFighterMode = true
	float fighterModeMinDuration = 30.0
	float fighterModeTimeLeftNotification = 10.0
	bool giveInfiniteGauge = false
	float infiniteGaugeWaitDuration = 10.0
	float startingFighterGaugeFill = 50.0
	int startingFighterGaugePips = 1
	float fighterGaugeMax = 100.0
	int fighterGaugeSegments = 6
	int minPipsRequiredToTransform = 1 
	bool giveGaugeOnRespawn = true
	float skydiveFighterGearLootRefWaitTime = 5.0

	
	bool giveUltChargeOnShowdownStart = true

	
	bool givePassiveGaugeFill = false
	float gaugeRegenPerTick = 1.0
	float gaugeRegenRate = 1.0

	bool canSpawnInDeathbox = false
	bool canDropAsLoot = false
	float cooldownTotal = 30.0
	float activeCooldownTotal = 1.0
	float damageProtectionPercentage = 0.55
	float enhancedAbilityDamageProtectionPercentage = 0.95
	bool allowShieldRegen = true
	float fighterHealthRegenDelay = 3.0
	float healthRegenAmount = 10.0
	float shieldRegenAmount = 10.0
	float shieldRegenRate = 0.5
	float ultPrcChargeGainedOnAttack = 0.1
	float ultPrcChargeGainedOnAttack_demonFighter = 0.05
	bool storeFighterUltChargeBetweenTransformations = true

	float transformationInDuration = 1.0
	float transformationOutDuration = 0.0
	float transformationNotificationDuration = 1.0
	bool knockbackSurroundingPlayersOnTransform = true
	float knockbackRadius = 125.0
	float knockbackForce = 300.0
	float knockbackMagnitude = 300.0

	
	bool hasFighterGaugeDecay = true
	float fighterModeDurationBeforeDecay = 0.0
	float gaugeDecayRate = 1.0
	float gaugeDecayValue = 6.66
	float gaugeDecayValueModifier = 1.0
	float gaugeNotificationDuration = 3.0
	bool decayStopsDuringShowdown = true

	
	bool abilitiesRequirePips = false
	int gaugeTacSegmentCost = 1
	int gaugeUltSegmentCost = 3

	
	float gaugeCostOnBlock = 1.666 

	
	bool fillGaugeOnEnemyDamaged = true
	float gaugeFillOnEnemyDamaged = 10.0
	float gaugeFillOnEnemyBlockedModifier = 0.5

	
	bool hideHealthRui = true
	bool hideOrdnanceRui = true

	
	float killContextIconWidthMultiplier = 2.5

	
	float timeBeforeComboReset = 1.5
	float comboResetDurationAfterBlock = 1.0
}
tuning

global struct UniqueFighterData
{
	
	string fighterRef = ""

	
	bool canDropAsLoot = false

	
	array<int> fighterPassives
	string tacticalAbilityRef = ""
	string ultimateAbilityRef = ""
	string meleeMod = ""

	
	asset transformationInFX = $""
	asset transformationOutFX = $""
	asset fighterPassiveAuraFX = $""

	
	string announcmentText = ""
	string inventoryTextOverride = ""
	string fighterSelectionSFX = ""

	
	string transformInSFX = ""
	string transformOutSFX = ""
}

struct StoredData
{
	string originalTact = ""
	int tactCharge = 0
	string originalUlt = ""
	int ultCharge = 0
	int fighterUltCharge = 0
	array<int> passives  
	array<string> playerMods
	array<string> meleeWeapons
	int lastEquippedWeaponFromSlotBeforeTransform = WEAPON_INVENTORY_SLOT_PRIMARY_0
	float fighterTransformInTime = 0.0
	string slingWeaponRef = ""

	float timeEnteredFighterForm = 0.0

	
	bool wasPlayerInFighterModeBeforeFightNight = false
}

struct
{
	array<void functionref(entity)> snapback_OnPlayerEnteredFighterMode
	array<void functionref(entity)> snapback_OnPlayerExitFighterMode
	bool showDetailedDebug = false
	bool allowOGAbilityChargeWhileXFormed = false

	table<string, UniqueFighterData> registeredFighterData









		var snapbackWeaponWidgetRui = null
		var targetingRui = null

	table< entity, string > equippedFighterGearLootRef
	EntitySet playersInFightNightRing
} file

void function Ability_SnapBack_FightersGear_Shared_Init()
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() )
	{
		SURVIVAL_Loot_AddDisabledRef( ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF )
		SURVIVAL_Loot_AddDisabledRef( ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF )
		SURVIVAL_Loot_AddDisabledRef( ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF )
		SURVIVAL_Loot_AddDisabledRef( ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF )
		return
	}

	RegisterTuningStruct( "tuning", "snapback_fighters_gear_" )

	FightersGear_RegisterAssets()
	FightersGear_RegisterSignals()
	FightersGear_RegisterNetworking()
	FightersGear_RegisterEndorsements()
















		Survival_AddInventorySlotVisibilityCallback( "gadgetslot", FightersGear_ShouldShowGadgetSlot )
		Survival_AddInventoryPreventGadgetSlotUnequipCallback( FightersGear_ShouldPreventGadgetUnequip )
		AddCallback_GameStateEnter( eGameState.Playing, SnapBack_FighterGauge_OnGameStatePlaying )
		AddCallback_OnPlayerLifeStateChanged( SnapBack_FighterGear_OnLifeStateChanged )
		AddCallback_OnPassiveChanged( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN, FightersGear_OnFighterPassiveChanged )
		AddCallback_OnPassiveChanged( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_CHINA, FightersGear_OnFighterPassiveChanged )
		AddCallback_OnPassiveChanged( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_INDIA, FightersGear_OnFighterPassiveChanged )
		AddCallback_OnPassiveChanged( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON, FightersGear_OnFighterPassiveChanged )
		AddCallback_OnCharacterSelectMenuOpened( FightersGear_OnCharacterSelectMenuOpened )
		FightersGear_RegisterThemeStates()
		Obituary_AddCallback_GetKillContextIcon( FightersGear_GetKillContextIcon )








	AddCallback_EntitiesDidLoad( FightersGear_RegisterFighterData )
	AddCallback_OnPlayerMatchStateChanged( FightersGear_OnPlayerMatchStateChanged )

	tuning.gaugeDecayValue = tuning.fighterGaugeMax / tuning.fighterModeMinDuration

	if ( !tuning.hasGaugeBasedFighterMode && tuning.minPipsRequiredToTransform != 0 )
	{
		Assert( false, "Snapback - Fighter Gear : hasGaugeBasedFighterMode must be set to 0 if false" )
	}

	float startingFill = min( FightersGear_GetGaugeValueForPipCount( tuning.startingFighterGaugePips ), tuning.fighterGaugeMax )

	tuning.startingFighterGaugeFill = startingFill
}

void function FightersGear_RegisterAssets()
{
	PrecacheParticleSystem( VFX_FIGHTERS_GEAR_TRANSFORM_DOWNED )

	PrecacheWeapon( SNAPBACK_FIGHTERS_GEAR_MELEE )
	PrecacheWeapon( SNAPBACK_FIGHTERS_GEAR_MELEE_PRIMARY )

	if ( Ability_SnapBack_FightersGear_Japan_IsEnabled() )
	{
		SNAPBACK_FIGHTERS_GEAR_LOOT_REFS.append( ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE + "_japan" )
	}
	if ( Ability_SnapBack_FightersGear_China_IsEnabled() )
	{
		SNAPBACK_FIGHTERS_GEAR_LOOT_REFS.append( ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE + "_china" )
	}
	if ( Ability_SnapBack_FightersGear_India_IsEnabled() )
	{
		SNAPBACK_FIGHTERS_GEAR_LOOT_REFS.append( ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE + "_india" )
	}
	if ( Ability_SnapBack_FightersGear_Japan_Demon_IsEnabled() )
	{
		SNAPBACK_FIGHTERS_GEAR_LOOT_REFS.append( ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE + "_japan_demon" )
	}

	Assert( SNAPBACK_FIGHTERS_GEAR_LOOT_REFS.len() > 0, "No Fighters Are Enabled, but Fighters Gear is enabled. Please enable at least one fighter or disable Fighters Gear." )
}

void function FightersGear_RegisterNetworking()
{
	RegisterNetworkedVariable( FIGHTERSGEAR_FIGHTER_GAUGE_FILL, SNDC_PLAYER_EXCLUSIVE, SNVT_FLOAT_HIGH_PRECISION, 0.0 )
	RegisterNetworkedVariable( FIGHTERSGEAR_FIGHTER_SELECT_NAG, SNDC_PLAYER_EXCLUSIVE, SNVT_BOOL, false )
	RegisterNetworkedVariable( FIGHTERSGEAR_FIGHTER_INDEX, SNDC_PLAYER_EXCLUSIVE, SNVT_INT, -1 )

	Remote_RegisterClientFunction( string( ServerToClient_FightersGear_Transform_Messaging ), "bool" )
	Remote_RegisterClientFunction( string( ServerToClient_FightersGear_GaugeDecayStart_Messaging ) )
	Remote_RegisterClientFunction( string( ServerToClient_FightersGear_ShowSelectionNag ) )
	Remote_RegisterClientFunction( string( ServerToClient_FightersGear_ShowHint ), "int", 0, eFighterMessageType._count )
	Remote_RegisterClientFunction( string( ServerToClient_FightersGear_EndRuiThread ) )
	Remote_RegisterClientFunction( string( ServerToClient_FightersGear_SetTargetingRuiHasTarget ), "bool" )

	Remote_RegisterServerFunction( string( ClientToServer_FightersGear_SelectFighter ), "int", 0, FIGHTER_GEAR_REF_COUNT_MAX )
	Remote_RegisterServerFunction( string( ClientToServer_FightersGear_SetSelectNag ), "bool" )
	Remote_RegisterServerFunction( string( ClientToServer_FightersGear_ExitFighterModeOnCharSelectOpen ) )


		RegisterNetVarFloatChangeCallback( FIGHTERSGEAR_FIGHTER_GAUGE_FILL, UpdateSnapBackFighterGaugeFillAmount )
		RegisterNetVarIntChangeCallback( FIGHTERSGEAR_FIGHTER_INDEX, UpdateSnapBackEquippedFighterIndex )

}

void function FightersGear_RegisterEndorsements()
{
	
	
	

		Endorsement_Pilot_Init()
		ShPassiveAugmentSchmovement_Init()

}

void function FightersGear_RegisterSignals()
{
	RegisterSignal( SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_START )
	RegisterSignal( SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_STOP )
	RegisterSignal( SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_STOP_FORCE )
	RegisterSignal( SIG_SNAPBACK_FIGHTER_GAUGE_DESTROY_RUI )
	RegisterSignal( SIG_SNAPBACK_WEAPON_WIDGET_STOP )
	RegisterSignal( SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_TRANSFORMED )
	RegisterSignal( SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_TRANSFORMATION_START )
	RegisterSignal( SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_TRANSFORMATION_END )
	RegisterSignal( SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_FORCE_END_LEGEND_ABILITY )
	RegisterSignal( SIG_FIGHTERS_GEAR_CLEAR_SELECTION_NAG )
	RegisterSignal( SIG_FIGHTERS_GEAR_ABILITY_FINISHED )
	RegisterSignal( SIG_FIGHTERS_GEAR_GAUGE_EMPTY )
	RegisterSignal( SIG_FIGHTERS_GEAR_COMBO_INCREASED )
	RegisterSignal( SIG_SNAPBACK_FIGHTERS_GEAR_COOLDOWN_DISPLAY_STOP )

	if ( tuning.givePassiveGaugeFill )
	{
		RegisterSignal( SIG_FIGHTERS_GEAR_GAUGE_REGEN_START )
	}
}

void function FightersGear_RegisterFighterData()
{
	table<string, UniqueFighterData> fighterData

	UniqueFighterData dataJapan = Ability_SnapBack_FightersGear_Japan_GetUniqueFighterData()
	fighterData[dataJapan.fighterRef] <- dataJapan

	UniqueFighterData dataChina = Ability_SnapBack_FightersGear_China_GetUniqueFighterData()
	fighterData[dataChina.fighterRef] <- dataChina

	UniqueFighterData dataIndia = Ability_SnapBack_FightersGear_India_GetUniqueFighterData()
	fighterData[dataIndia.fighterRef] <- dataIndia

	UniqueFighterData dataJapanDemon = Ability_SnapBack_FightersGear_Japan_Demon_GetUniqueFighterData()
	fighterData[dataJapanDemon.fighterRef] <- dataJapanDemon

	file.registeredFighterData = fighterData
}

UniqueFighterData function GetFighterDataFromPlayer( entity player )
{
	UniqueFighterData emptyData

	string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( player )

	if ( fighterRef == "" || !( fighterRef in file.registeredFighterData ) )
		return emptyData

	return file.registeredFighterData[fighterRef]
}

bool function Ability_SnapBack_FightersGear_IsEnabled()
{
	return GetCurrentPlaylistVarBool( PVAR_ABILITY_SNAPBACK_FIGHTERS_GEAR_IS_ENABLED, false )
}

bool function FightersGear_SelectionMenu_IsEnabled()
{
	return GetCurrentPlaylistVarBool( PVAR_FIGHTERS_GEAR_SELECTION_MENU_ENABLED, false )
}

bool function Ability_SnapBack_FightersGear_IsValidRef( string ref )
{
	return ref.find( ABILITY_SNAPBACK_FIGHTERS_GEAR_BASE ) != -1
}

int function SnapBack_FightersGear_GetPassiveForLootRef( string lootRef )
{
	if ( Ability_SnapBack_FightersGear_Japan_IsValidRef( lootRef ) )
		return ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN

	if ( Ability_SnapBack_FightersGear_China_IsValidRef( lootRef ) )
		return ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_CHINA

	if ( Ability_SnapBack_FightersGear_India_IsValidRef( lootRef ) )
		return ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_INDIA

	if ( Ability_SnapBack_FightersGear_Japan_Demon_IsValidRef( lootRef ) )
		return ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON

	return ePassives.INVALID
}

array<string> function SnapBack_FightersGear_GetValidFighterGearRefs()
{
	array<string> validRefs
	foreach( ref in SNAPBACK_FIGHTERS_GEAR_LOOT_REFS )
	{
		if ( SURVIVAL_Loot_IsRefValid( ref ) )
		{
			validRefs.append( ref )
		}
	}

	return validRefs
}

float function SnapBack_FightersGear_GetCooldownTotal()
{
	return tuning.activeCooldownTotal
}



























































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____MELEE___________________________(){}
#endif

entity function Snapback_FightersGear_GetFightersGearMeleePrimaryWeapon( entity player )
{
	entity weapon = player.GetNormalWeapon( WEAPON_INVENTORY_SLOT_PRIMARY_2 )
	if ( IsValid( weapon ) && weapon.GetWeaponClassName() == SNAPBACK_FIGHTERS_GEAR_MELEE_PRIMARY )
	{
		return weapon
	}
	return null
}

entity function Snapback_FightersGear_GetFightersGearMeleeOffhandWeapon( entity player )
{
	entity weapon = player.GetOffhandWeapon( eOffhandInv.MELEE )
	if ( IsValid( weapon ) && weapon.GetWeaponClassName() == SNAPBACK_FIGHTERS_GEAR_MELEE )
	{
		return weapon
	}
	return null
}

void function FightersGear_ResetMeleeCombo( entity player )
{

	if ( !InPrediction() )
		return


	Assert( SnapBack_IsPlayerInFightersGear( player ) )
	entity meleePrimary = Snapback_FightersGear_GetFightersGearMeleePrimaryWeapon( player )
	entity meleeOffhand = Snapback_FightersGear_GetFightersGearMeleeOffhandWeapon( player )
	Assert( IsValid( meleePrimary ) )
	Assert( IsValid( meleeOffhand ) )
	if ( IsValid( meleePrimary ) && IsValid( meleeOffhand ) )
	{
		int comboIdx = meleePrimary.GetScriptInt0()
		int comboNum = comboIdx + 1
		string comboMod = FightersGear_GetFighterSpecificMeleeMod( player ) + SNAPBACK_FIGHTERSGEAR_COMBO_STRING + comboNum
		Assert( (comboIdx == 0) || meleeOffhand.HasMod( comboMod ) )
		if ( meleeOffhand.HasMod( comboMod ) )
		{
			meleeOffhand.RemoveMod( comboMod )
		}

		comboIdx = 0
		meleePrimary.SetScriptInt0( comboIdx )
		comboNum = comboIdx + 1
		comboMod = FightersGear_GetFighterSpecificMeleeMod( player ) + SNAPBACK_FIGHTERSGEAR_COMBO_STRING + comboNum
		meleeOffhand.AddMod( comboMod )	
	}
}

void function FightersGear_IncreaseMeleeCombo_Thread( entity player )
{
	AssertIsNewThread()

	if ( !IsValidPlayer( player ) )
		return


	if ( !InPrediction() )
		return


	Assert( SnapBack_IsPlayerInFightersGear( player ) )
	Signal( player, SIG_FIGHTERS_GEAR_COMBO_INCREASED )

	EndSignal( player, "OnDeath", "OnDestroy", "BleedOut_OnStartDying", SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_STOP, SIG_FIGHTERS_GEAR_COMBO_INCREASED )

	entity meleePrimary = Snapback_FightersGear_GetFightersGearMeleePrimaryWeapon( player )
	entity meleeOffhand = Snapback_FightersGear_GetFightersGearMeleeOffhandWeapon( player )
	Assert( IsValid( meleePrimary ) )
	Assert( IsValid( meleeOffhand ) )
	if ( IsValid( meleePrimary ) && IsValid( meleeOffhand ) )
	{
		string blockMod = FightersGear_GetFighterSpecificMeleeMod( player ) + SNAPBACK_FIGHTERSGEAR_BLOCK_STRING
		if ( meleeOffhand.HasMod( blockMod ) )
			return

		int comboIdx = meleePrimary.GetScriptInt0()
		int comboNum = comboIdx + 1
		string comboMod = format( "%s%s%d", FightersGear_GetFighterSpecificMeleeMod( player ), SNAPBACK_FIGHTERSGEAR_COMBO_STRING, comboNum )
		Assert( meleeOffhand.HasMod( comboMod ) )
		if ( meleeOffhand.HasMod( comboMod ) )
		{
			meleeOffhand.RemoveMod( comboMod )
		}

		int nextComboIdx = (comboIdx + 1) % 3
		meleePrimary.SetScriptInt0( nextComboIdx )
		int nextComboNum = nextComboIdx + 1
		comboMod = format( "%s%s%d", FightersGear_GetFighterSpecificMeleeMod( player ), SNAPBACK_FIGHTERSGEAR_COMBO_STRING, nextComboNum )
		meleeOffhand.AddMod( comboMod )
	}

	Wait( tuning.timeBeforeComboReset )

	






}

void function FightersGear_ResetMeleeComboForBlock_Thread( entity player )
{
	AssertIsNewThread()

	if ( !IsValidPlayer( player ) )
		return


	if ( !InPrediction() )
		return


	Assert( SnapBack_IsPlayerInFightersGear( player ) )

	EndSignal( player, "OnDeath", "OnDestroy", "BleedOut_OnStartDying", SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_STOP )

	OnThreadEnd(
		function() : ( player )
		{
			player.EnableWeaponTypes( WPT_MELEE )
		}
	)

	entity meleePrimary = Snapback_FightersGear_GetFightersGearMeleePrimaryWeapon( player )
	entity meleeOffhand = Snapback_FightersGear_GetFightersGearMeleeOffhandWeapon( player )
	Assert( IsValid( meleePrimary ) )
	Assert( IsValid( meleeOffhand ) )
	string blockMod = FightersGear_GetFighterSpecificMeleeMod( player ) + SNAPBACK_FIGHTERSGEAR_BLOCK_STRING

	if ( IsValid( meleePrimary ) && IsValid( meleeOffhand ) )
	{
		int comboIdx = meleePrimary.GetScriptInt0()
		int comboNum = comboIdx + 1
		string comboMod = FightersGear_GetFighterSpecificMeleeMod( player ) + SNAPBACK_FIGHTERSGEAR_COMBO_STRING + comboNum
		if ( meleeOffhand.HasMod( comboMod ) )
		{
			meleeOffhand.RemoveMod( comboMod )
		}

		meleePrimary.SetScriptInt0( 0 )
		meleeOffhand.AddMod( blockMod )
		player.DisableWeaponTypes( WPT_MELEE )
	}

	Wait( tuning.comboResetDurationAfterBlock )


	if ( !InPrediction() )
		return


	if ( SnapBack_IsPlayerInFightersGear( player ) )
	{
		if ( IsValid( meleeOffhand ) && meleeOffhand.HasMod( blockMod ) )
		{
			meleeOffhand.RemoveMod( blockMod )
		}
		FightersGear_ResetMeleeCombo( player )
	}
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____MELEE_END___________________________(){}
#endif

string function Snapback_FightersGear_GetEquippedFighterGearLootRef( entity player )
{

		
		
		if ( player != GetLocalViewPlayer() )
		{
			string gadgetRef = EquipmentSlot_GetLootRefForSlot( player, GADGET_SLOT )
			if ( Ability_SnapBack_FightersGear_IsValidRef( gadgetRef ) )
			{
				if ( !( player in file.equippedFighterGearLootRef ) )
					file.equippedFighterGearLootRef[player] <- gadgetRef
				else
					file.equippedFighterGearLootRef[player] = gadgetRef
				return gadgetRef
			}
			return ""
		}


	string gadgetRef = EquipmentSlot_GetLootRefForSlot( player, GADGET_SLOT )
	if ( Ability_SnapBack_FightersGear_IsValidRef( gadgetRef ) )
	{
		if ( player in file.equippedFighterGearLootRef )
			file.equippedFighterGearLootRef[player] = gadgetRef
		else
			file.equippedFighterGearLootRef[player] <- gadgetRef
		return gadgetRef
	}

	if ( player in file.equippedFighterGearLootRef )
		delete file.equippedFighterGearLootRef[player]

	return ""
}

bool function SnapBack_IsPlayerInFightersGear( entity player )
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() )
		return false

	if ( FightersGear_PlayerHasFightersGearPassive( player ) == ePassives.INVALID )
		return false

	return true
}

bool function SnapBack_FightersGear_PlayerAtMaxFighterGauge( entity player )
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() )
		return false

#if DEV
	if ( IsInfiniteAmmoEnabled() )
		return true
#endif

	float currentFill = FightersGear_GetPlayerFighterGaugeFill( player )
	return currentFill >= tuning.fighterGaugeMax
}

bool function Ability_SnapBack_FightersGear_TryActivate( entity player, entity gadget )
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() )
		return false

	if ( !IsValidPlayer( player ) )
		return false

	if ( player.IsUsingOffhandWeapon( eActiveInventorySlot.mainHand ) || player.IsUsingOffhandWeapon( eActiveInventorySlot.altHand ) )
		return false

	string gadgetRef = EquipmentSlot_GetLootRefForSlot( player, GADGET_SLOT )

	if ( !SNAPBACK_FIGHTERS_GEAR_LOOT_REFS.contains( gadgetRef ) )
		return false

	if ( player.IsPhaseShifted() )
		return false

	if ( player.Player_IsSkywardLaunching() || player.Player_IsSkywardFollowing() )
		return false

	if ( player.Player_IsSkydiving() || player.Player_IsSkydiveAnticipating() )
		return false

	if ( player.IsPlayerInAnyVehicle() )
		return false

	if ( Bleedout_IsBleedingOut( player ) )
		return false

	if( player.IsMantling() )
		return false

	if ( player.ContextAction_IsMeleeExecution() )
		return false

	float fightersGearCooldown = SnapBack_FightersGear_GetCooldownTotal()

	printt( "FightersGear_TryActivate" )

	if ( FightersGear_PlayerHasFightersGearPassive( player ) > ePassives.INVALID )
	{
		if ( FightersGear_IsPlayerInFightNightRing( player ) )
		{



			return false
		}

		if ( !BoostKit_TryActivate( player, fightersGearCooldown ) )
			return false

		Signal( player, SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_STOP )




	}
	else
	{
		bool infiniteAmmoEnabled = IsInfiniteAmmoEnabled()
		
		if ( !FighterGear_CanPlayerTransformFromGaugeValue( player ) && !infiniteAmmoEnabled )
		{



			return false
		}

		if ( !BoostKit_TryActivate( player, fightersGearCooldown ) )
			return false










	}

	player.ClearOffhand( eActiveInventorySlot.altHand )
	BoostKit_ActivateOffhand( player )

	return true
}






























































































































































bool function Snapback_FightersGear_IsOffhandWeaponFighterGearAbility( entity player, entity offhandWeapon )
{
	if ( !IsValid( offhandWeapon ) )
		return false

	string fighterGearRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( player )

	if ( fighterGearRef == "" )
		return false

	array<string> abilityRefs = FightersGear_GetFighterAbilities( player, fighterGearRef )

	string offhandWeaponLootRef = offhandWeapon.GetWeaponClassName()

	return abilityRefs.contains( offhandWeaponLootRef )
}



















#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____CALLBACKS___________________________(){}
#endif


























































































































































bool function FightersGear_ShouldShowGadgetSlot()
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() )
		return false

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return false

	return true
}



bool function FightersGear_ShouldPreventGadgetUnequip( entity player )
{
	if ( !IsValid( player ) )
		return true

	
	if ( IsFiringRangeOrBoxMap() )
		return false

	string equipRef = EquipmentSlot_GetLootRefForSlot( player, "gadgetslot" )

	
	return Ability_SnapBack_FightersGear_IsValidRef( equipRef )
}




















































void function FightersGear_OnDamageDealtByFighter( entity victim, var damageInfo )
{
	if ( !IsValid( victim ) )
		return

	if ( !victim.IsPlayer() && !IsTrainingDummie( victim ) )
		return

	entity weapon = DamageInfo_GetWeapon( damageInfo )

	if ( !IsValid( weapon ) )
		return

	if ( !FightersGear_HasFighterMeleeMod( weapon ) )
		return

	entity weaponOwner = weapon.GetOwner()

	if ( IsValid( weaponOwner ) )
	{
		
		if ( Bleedout_IsBleedingOut( victim ) )
			return



















	}
}

float function CalculateUltChargeGainedOnFighterMeleeHit( entity player )
{
	bool isDemonFighter = PlayerHasPassive( player, ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON )

	if ( isDemonFighter )
	{
		
		return tuning.ultPrcChargeGainedOnAttack_demonFighter
	}

	return tuning.ultPrcChargeGainedOnAttack
}

































































































void function SnapBack_AddCallback_OnPlayerEnterFighterMode( void functionref( entity ) callbackFunc )
{
	Assert( !file.snapback_OnPlayerEnteredFighterMode.contains( callbackFunc ), "Already added " + string( callbackFunc ) + " with SnapBack_AddCallback_OnPlayerEnterFighterMode" )
	file.snapback_OnPlayerEnteredFighterMode.append( callbackFunc )
}

void function SnapBack_AddCallback_OnPlayerExitFighterMode( void functionref( entity ) callbackFunc )
{
	Assert( !file.snapback_OnPlayerExitFighterMode.contains( callbackFunc ), "Already added " + string( callbackFunc ) + " with SnapBack_AddCallback_OnPlayerExitFighterMode" )
	file.snapback_OnPlayerExitFighterMode.append( callbackFunc )
}
























































































void function SnapBack_FighterGear_OnLifeStateChanged( entity player, int oldLifeState, int newLifeState )
{
	entity localViewPlayer = GetLocalViewPlayer()
	if ( player != localViewPlayer )
		return

	bool isFiringRangeOrBoxMap = IsFiringRangeOrBoxMap()

	if ( newLifeState == LIFE_ALIVE )
	{
		if ( isFiringRangeOrBoxMap )
		{
			ResetToDefaultGadgetRui()
			return
		}

		thread SnapBack_FighterGauge_Rui_Thread( player )
	}
	else if ( isFiringRangeOrBoxMap && newLifeState == LIFE_DEAD  )
	{
		player.Signal( SIG_SNAPBACK_FIGHTER_GAUGE_DESTROY_RUI )
	}

	FightersGear_DestroyTargetingRui( player )
}


void function FightersGear_OnPlayerMatchStateChanged( entity player, int newValue )
{
	if ( !IsValidPlayer( player ) )
		return

	if ( newValue == ePlayerMatchState.STAGING_AREA && IsFiringRangeOrBoxMap() )
	{

			ResetToDefaultGadgetRui()


		return
	}
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____TRANSFORM_INTO___________________________(){}
#endif






































































































































































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____WEAPON_HANDLING_________________(){}
#endif



















































































































































































































string function FightersGear_GetFighterSpecificMeleeMod( entity player )
{
	if ( !IsValidPlayer( player ) )
		return ""

	UniqueFighterData data = GetFighterDataFromPlayer( player )

	if ( data.meleeMod != "" )
	{
		return data.meleeMod
	}

	return ""
}

bool function FightersGear_HasFighterMeleeMod( entity weapon )
{
	if ( !IsValid ( weapon ) )
		return false

	entity player = weapon.GetWeaponOwner()

	if ( !IsValid( player ) )
		return false

	string mod = FightersGear_GetFighterSpecificMeleeMod( player )
	if ( mod == "" )
		return false

	if ( weapon.HasMod( mod ) )
		return true

	return false
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____TRANSFORM_OUT___________________________(){}
#endif




















































































































































































































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____GETTERS___________________________(){}
#endif

int function FightersGear_PlayerHasFightersGearPassive( entity player )
{
	if ( !IsValidPlayer( player ) )
		return ePassives.INVALID

	if ( player.HasPassive( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN ) )
		return ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN
	else if ( player.HasPassive( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_CHINA ) )
		return ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_CHINA
	else if ( player.HasPassive( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_INDIA ) )
		return ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_INDIA
	else if ( player.HasPassive( ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON ) )
		return ePassives.PAS_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON

	return ePassives.INVALID
}

array< string > function FightersGear_GetFighterAbilities( entity player, string fighterRef )
{
	array<string> abilityRefs

	if ( !IsValidPlayer( player ) )
		return abilityRefs

	UniqueFighterData data = GetFighterDataFromPlayer( player )

	if ( data.fighterRef == "" )
		return abilityRefs

	abilityRefs.append( data.tacticalAbilityRef )
	abilityRefs.append( data.ultimateAbilityRef )

	return abilityRefs
}

bool function Ability_SnapBack_FightersGear_CanSpawnInDeathBox( string ref )
{
	return tuning.canSpawnInDeathbox
}





















float function FightersGear_GetFighterGaugeMaxFillAmount()
{
	return tuning.fighterGaugeMax
}

int function FightersGear_GetFightersGaugeSegmentCount()
{
	return tuning.fighterGaugeSegments
}

bool function FightersGear_NewFighterNagIsActive( entity player)
{
	if ( !Ability_SnapBack_FightersGear_IsEnabled() )
		return false

	return player.GetPlayerNetBool( FIGHTERSGEAR_FIGHTER_SELECT_NAG )
}




















































float function FightersGear_GetPlayerFighterGaugeFill( entity player )
{
	if ( !IsValid( player ) )
		return 0.0

	return player.GetPlayerNetFloat( FIGHTERSGEAR_FIGHTER_GAUGE_FILL )
}





















float function FightersGear_GetGaugeValueForPipCount( int pipsToFill )
{
	return ( tuning.fighterGaugeMax / tuning.fighterGaugeSegments ) * pipsToFill
}











































bool function FighterGear_CanPlayerTransformFromGaugeValue( entity player )
{
	return int(FightersGear_GetPlayerFighterGaugeFill( player )) >= int(FightersGear_GetGaugeValueForPipCount( tuning.minPipsRequiredToTransform ))
}

bool function FightersGear_CanPlayerPerformAbility( entity player, entity offhandWeapon )
{
	if ( !IsValidPlayer( player ) )
		return false

	if ( !IsValid( offhandWeapon ) )
		return false

	if ( player.IsZiplining() ) 
		return false

	bool isFighterAbility = Snapback_FightersGear_IsOffhandWeaponFighterGearAbility( player, offhandWeapon )

	if ( !isFighterAbility )
		return false

	if ( tuning.giveInfiniteGauge )
		return true

	if ( !tuning.abilitiesRequirePips )
		return true

	
	if ( SnapBack_Showdown_IsShowdownActive() )
		return true

	float currentFill = FightersGear_GetPlayerFighterGaugeFill( player )
	bool canPerform = false

	if ( offhandWeapon == player.GetOffhandWeapon( eOffhandInv.TACTICAL ) )
	{
		canPerform = currentFill >= FightersGear_GetGaugeValueForPipCount( tuning.gaugeTacSegmentCost )
	}
	else if ( offhandWeapon == player.GetOffhandWeapon( eOffhandInv.ULTIMATE ) )
	{
		canPerform = currentFill >= FightersGear_GetGaugeValueForPipCount( tuning.gaugeUltSegmentCost )
	}

	if ( !canPerform )
	{

		FightersGear_ShowHint( eFighterMessageType.NOT_ENOUGH_GAUGE )

	}

	return canPerform
}

bool function CanAwardFighterGaugeOnDamage( entity attacker, entity victim )
{
	if ( !IsValidPlayer( attacker ) )
		return false

	if ( !IsValidPlayer( victim ) )
		return false

	if ( attacker == victim )
		return false

	if ( tuning.giveInfiniteGauge ) 
		return false

	if ( !tuning.fillGaugeOnEnemyDamaged )
		return false

	if ( FightersGear_GetPlayerFighterGaugeFill( attacker ) >= tuning.fighterGaugeMax )
		return false

	if ( Bleedout_IsBleedingOut( victim ) )
		return false

	return true
}

float function FightersGear_GetTimeToDisplayEndNotification()
{
	return tuning.fighterModeTimeLeftNotification
}

bool function FightersGear_IsPlayerInFightNightRing( entity player )
{
	return player in file.playersInFightNightRing
}

































































bool function IsFiringRangeOrBoxMap()
{
	if ( GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_FIRING_RANGE ) )
		return true
	else if ( GetMapName() == "mp_rr_box" )
		return true

	return false
}

bool function CanFighterAbilityDamageHitEntity( entity hitEnt )
{
	if ( Shocked_CanDestroyEnt( hitEnt ) )
		return true
	if ( Shocked_CanDamageEnt( hitEnt ) )
		return true
	if ( DestructibleVehicle_IsEntityDestructibleVehicle( hitEnt ) )
		return true
	if ( IsCodeDoor( hitEnt ) )
		return true
	if ( IsGibraltarGunShieldEnt( hitEnt ) )
		return true
	if ( IsLGMGunShieldEnt( hitEnt ) ) 
		return true
	if ( IsCoverWallEnt( hitEnt ) ) 
		return true

	return false
}

float function FightersGear_GetFighterGaugeFillOnDamage()
{
	return tuning.gaugeFillOnEnemyDamaged
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____TRANSFORMATION___________________________(){}
#endif













































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____Player_Messaging___________________________(){}
#endif


string function FightersGear_GetFighterAnnouncementText( bool transformingIn, string fighterRef )
{
	string announcementText = ""

	entity player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return announcementText

	if ( !Ability_SnapBack_FightersGear_IsValidRef( fighterRef ) )
		return announcementText

	if ( transformingIn )
	{
		UniqueFighterData data = GetFighterDataFromPlayer( player )

		if ( data.fighterRef != "" )
		{
			return data.announcmentText
		}
	}
	else
	{
		return "#ANNOUNCEMENT_FIGHTERSGEAR_EXIT"
	}

	return announcementText
}


void function ServerToClient_FightersGear_Transform_Messaging( bool transformingIn )
{

	
	entity player = GetLocalViewPlayer()
	player.Set3PWeaponClonesVisibility( !transformingIn )
	AmmoStatusHint_SetForceHidden( transformingIn )

	string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( player )
	vector bannerColor = transformingIn ? FightersGear_GetFighterColor( fighterRef ) : SNAPBACK_COLOR_PURPLE_UI

	CenterAnnouncementItem banner = CenterAnnouncements_CreateNotchedStyle()
	banner.mainText = Localize( FightersGear_GetFighterAnnouncementText( transformingIn, fighterRef ) )
	banner.frameColor = bannerColor
	banner.textureColor = bannerColor
	banner.rightTexture = $"rui/hud/splash/splash_snapback_texture"
	banner.leftTexture = $"rui/hud/splash/splash_snapback_texture"
	banner.imageContainerFrameColor = bannerColor
	banner.priority = eHudNotificationQueuePriority.HIGH


	AnnouncementBuilder builder = CenterAnnouncements_CreateBuilderFromAnnouncementItems( [ banner ] )
	builder.priority = eHudNotificationQueuePriority.HIGH
	builder.duration = tuning.transformationNotificationDuration
	CenterAnnouncements_QueueBuilder( builder, ePersistenceContext.PLAYER )
	

	if ( player == GetLocalViewPlayer() )
	{
		if ( transformingIn )
		{
			FightersGear_SetAbilityHudFighterColor( player, fighterRef )
		}
		else
		{
			FightersGear_RestoreAbilityHudColor( player )
		}
	}

}

void function ServerToClient_FightersGear_GaugeDecayStart_Messaging()
{

	CenterAnnouncementItem banner = CenterAnnouncements_CreateNotchedStyle()
	banner.mainText = Localize( "#ANNOUNCEMENT_FIGHTERSGEAR_GAUGE_DECAY_BEGIN" )
	banner.frameColor = SNAPBACK_COLOR_PURPLE_UI
	banner.textureColor = SNAPBACK_COLOR_PURPLE_UI
	banner.rightTexture = $"rui/hud/splash/splash_snapback_texture"
	banner.leftTexture = $"rui/hud/splash/splash_snapback_texture"
	banner.imageContainerFrameColor = SNAPBACK_COLOR_PURPLE_UI
	banner.priority = eHudNotificationQueuePriority.HIGH


	AnnouncementBuilder builder = CenterAnnouncements_CreateBuilderFromAnnouncementItems( [ banner ] )
	builder.priority = eHudNotificationQueuePriority.HIGH
	builder.duration = tuning.gaugeNotificationDuration
	CenterAnnouncements_QueueBuilder( builder, ePersistenceContext.PLAYER )

}

void function ServerToClient_FightersGear_ShowHint( int hintIndex )
{

	FightersGear_ShowHint( hintIndex )

}

void function ServerToClient_FightersGear_EndRuiThread()
{

	entity player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return

	player.Signal( SIG_SNAPBACK_FIGHTER_GAUGE_DESTROY_RUI )

}


void function FightersGear_ShowHint( int hintIndex )
{
	entity player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return

	if ( hintIndex < 0 || hintIndex >= eFighterMessageType._count )
	{
		Warning( "%s Invalid hint index: %d", FUNC_NAME(), hintIndex )
		return
	}

	string hintText = ""
	string soundToPlay = "Beamstick_DroneStaves_UI_NotReady_1p" 
	float displayTime = 2.0

	switch( hintIndex )
	{
		case eFighterMessageType.TRANSFORM_BLOCKED:
			hintText = "#FIGHTERS_GEAR_HINT_TRANSFORM_BLOCKED_GAUGE"
			break
		case eFighterMessageType.NOT_ENOUGH_GAUGE:
			hintText = "#FIGHTERS_GEAR_HINT_NOT_ENOUGH_GAUGE"
			break
		case eFighterMessageType.IN_FIGHT_NIGHT:
			hintText = "#FIGHTERS_GEAR_HINT_IN_FIGHT_NIGHT"
			break
		default:
			Warning( "%s Invalid hint index: %d", FUNC_NAME(), hintIndex )
			return
	}

	if ( hintText != "" )
	{
		AddPlayerHint( displayTime, 0.25, $"", hintText )
		if ( soundToPlay != "" )
		{
			EmitSoundOnEntity( player, soundToPlay )
		}
	}
}



string function SnapBack_FightersGear_GetActiveFightersGearInventoryText( entity player, int fighterPassiveIndex )
{
	if ( player != GetLocalViewPlayer() )
	{
		return "SnapBack_FightersGear_GetActiveFightersGearInventoryText() : Local Player is not Local view player"
	}

	if ( fighterPassiveIndex == ePassives.INVALID )
	{
		return "SnapBack_FightersGear_GetActiveFightersGearInventoryText() :: Invalid Passive"
	}

	UniqueFighterData data = GetFighterDataFromPlayer( player )

	if ( data.fighterRef != "" )
	{
		return data.inventoryTextOverride
	}

	return "SnapBack_FightersGear_GetActiveFightersGearInventoryText() :: Failed to find Fighter Passive String"
}



asset function FightersGear_GetFighterPortraitImage( string fighterGearRef )
{
	switch ( fighterGearRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return RUI_PORTRAIT_JAPAN
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return RUI_PORTRAIT_JAPAN_DEMON
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return RUI_PORTRAIT_CHINA
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return RUI_PORTRAIT_INDIA
		default:
			return RUI_PORTRAIT_JAPAN
	}

	unreachable
}

KillContextIconData function FightersGear_GetKillContextIcon( entity attacker, entity victim, int damageSourceId )
{
	KillContextIconData data

	if ( !IsValid( victim ) )
		return data

	if ( !IsValidPlayer( attacker ) )
		return data

	if ( !SnapBack_IsPlayerInFightersGear( attacker ) )
		return data

	string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( attacker )
	if ( fighterRef == "" )
		return data

	data.icon = FightersGear_GetFighterPortraitImage( fighterRef )
	data.width = tuning.killContextIconWidthMultiplier
	return data
}



string function FightersGear_GetFighterAbilityDesc( string fighterGearRef )
{
	switch ( fighterGearRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return "#FIGHTERS_GEAR_JAPAN_DESC"
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return "#FIGHTERS_GEAR_CHINA_DESC"
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return "#FIGHTERS_GEAR_INDIA_DESC"
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return "#FIGHTERS_GEAR_JAPAN_DEMON_DESC"
		default:
			return ""
	}

	unreachable
}

asset function FightersGear_GetFighterGearIconForRef( string fighterGearRef )
{
	switch ( fighterGearRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return SNAPBACK_FIGHTERS_GEAR_ICON_JAPAN
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return SNAPBACK_FIGHTERS_GEAR_ICON_CHINA
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return SNAPBACK_FIGHTERS_GEAR_ICON_INDIA
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return SNAPBACK_FIGHTERS_GEAR_ICON_DEMON
		default:
			return $""
	}

	unreachable
}

asset function FightersGear_GetFighterGearIcon( entity player )
{
	if ( !IsValid( player ) || !SnapBack_IsPlayerInFightersGear( player ) || player != GetLocalViewPlayer() )
		return $""

	string fighterGearLootRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( player )
	return FightersGear_GetFighterGearIconForRef( fighterGearLootRef )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____SELECTION_MENU___________________________(){}
#endif

void function ClientToServer_FightersGear_SelectFighter( entity player, int fighterIndex )
{





























}

void function ClientToServer_FightersGear_SetSelectNag( entity player, bool isActive )
{






}

void function ClientToServer_FightersGear_ExitFighterModeOnCharSelectOpen( entity player)
{




}

void function ServerToClient_FightersGear_ShowSelectionNag()
{

		entity player = GetLocalViewPlayer()
		if ( !IsValid( player ) )
			return

		FightersGearPicker_ResetSelection()
		thread FightersGear_ShowSelectionNag_Thread( player )



}



void function FightersGear_OnPlayerSelectedFighter_ClearNag()
{
	entity player = GetLocalViewPlayer()

	if ( !IsValid( player ) )
		return

	Signal( player, SIG_FIGHTERS_GEAR_CLEAR_SELECTION_NAG )
	UpgradeSelectionMenu_TryClose()
}

void function FightersGear_OnPlayerSelectedFighter_ShowAnnouncement( string fighterRef )
{
	string fighterDisplayName = GetWeaponInfoFileKeyField_GlobalString( fighterRef, "printname" )
	string activateHint = IsControllerModeActive() ? Localize( "#GADGET_SLOT_HINT_CONSOLE" ) : Localize( "#GADGET_SLOT_HINT_PC" )

	vector bannerColor = FightersGear_GetFighterColor( fighterRef )

	CenterAnnouncementItem mainBanner = CenterAnnouncements_CreateNotchedStyle()
	mainBanner.mainText = Localize( fighterDisplayName )
	mainBanner.rightTexture = $"rui/hud/splash/splash_snapback_texture"
	mainBanner.leftTexture = $"rui/hud/splash/splash_snapback_texture"
	mainBanner.frameColor = bannerColor
	mainBanner.textureColor = bannerColor
	mainBanner.imageContainerFrameColor = bannerColor
	mainBanner.priority = eHudNotificationQueuePriority.HIGH

	CenterAnnouncementItem subBanner = CenterAnnouncements_CreateGradientStyle()
	subBanner.mainText = Localize( "#ANNOUNCEMENT_FIGHTERSGEAR_SELECTED_ACTIVATE_HINT", activateHint )
	subBanner.scalar = 0.5
	subBanner.paddingTop = 10
	subBanner.leftEndPadding = 200
	subBanner.rightEndPadding = 200

	AnnouncementBuilder builder = CenterAnnouncements_CreateBuilderFromAnnouncementItems( [ mainBanner, subBanner ] )
	builder.priority = eHudNotificationQueuePriority.HIGH
	CenterAnnouncements_QueueBuilder( builder, ePersistenceContext.PLAYER )

	entity player = GetLocalViewPlayer()
	UniqueFighterData data = file.registeredFighterData[fighterRef]
	if ( IsValid( player ) && data.fighterSelectionSFX != "" )
	{
		EmitSoundOnEntity( player, data.fighterSelectionSFX )
	}
}

void function FightersGear_ShowSelectionNag_Thread( entity player )
{
	AssertIsNewThread()

	if ( player.GetPlayerNetBool( FIGHTERSGEAR_FIGHTER_SELECT_NAG ) )
		return

	if ( SnapBack_IsPlayerInFightersGear( player ) )
		return

	Signal( player, SIG_FIGHTERS_GEAR_CLEAR_SELECTION_NAG )
	EndSignal( player, SIG_FIGHTERS_GEAR_CLEAR_SELECTION_NAG )
	EndSignal( player, "OnDeath", "OnDestroy" )

	
	while ( CenterAnnouncements_IsActivelyDisplaying() )
		WaitFrame()

	var rui = CreateCockpitPostFXRui( ASSET_FIGHTERS_GEAR_PING_NAG_RUI, HUD_Z_BASE )
	FightersGearPicker_ApplyNagSkin( rui )
	Remote_ServerCallFunction( string( ClientToServer_FightersGear_SetSelectNag ), true )

	OnThreadEnd( function() : ( rui )
	{
		if ( IsValid( rui ) || RuiIsAlive( rui ) )
		{
			RuiSetFloat( rui, "destroyAnimStartTime", Time() )
		}

		Remote_ServerCallFunction( string( ClientToServer_FightersGear_SetSelectNag ), false )
	})

	while ( true )
	{
		
		if ( SnapBack_IsPlayerInFightersGear( player ) )
		{
			break
		}

		if ( IsValid( rui ) || RuiIsAlive( rui ) )
		{
			bool shouldBeVisible = SURVIVAL_PlayerCanSwitchGadget( player ) && !CenterAnnouncements_IsActivelyDisplaying() && !UpgradeSelectionMenu_IsActive()
			RuiSetBool( rui, "isVisible", shouldBeVisible )
		}

		WaitFrame()
	}
}

bool function FightersGear_IsSelectionNagVisible()
{
	return ( FightersGear_SelectionMenu_IsEnabled() || SnapbackFighterPrematchSelect_IsEnabled() ) && FightersGear_NewFighterNagIsActive( GetLocalViewPlayer() )
}


#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____FightNight___________________________(){}
#endif
















































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____VFX___________________________(){}
#endif



















































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____DEV___________________________(){}
#endif






















































































































































#if INTELLIJ_OUTLINE_SECTION_MARKER
void function ____RUI__________________________(){}
#endif



void function FightersGear_RegisterThemeStates()
{
	ThemeState fighterState
	fighterState.stateIndex = eSnapbackFighterThemeState.FIGHTER_GEAR_ACTIVE


	bool isCompactUI = false

#if SUPPORTS_COMPACT_UI
		isCompactUI = IsUsingCompactUILayout()
#endif

	ThemeFrameArgs playerInfoArgs
	playerInfoArgs.topEffectRui = RUI_SNAPBACK_FIGHTER_FRAME
	fighterState.widgetArgs[THEME_WIDGET_PLAYER_INFO] <- playerInfoArgs

	if ( !GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_FIRING_RANGE ) )
	{
		ThemeFrameArgs inventoryPlayerInfoArgs
		inventoryPlayerInfoArgs.topEffectRui = RUI_SNAPBACK_FIGHTER_FRAME
		fighterState.widgetArgs[THEME_WIDGET_INVENTORY_PLAYER_INFO] <- inventoryPlayerInfoArgs
	}

	ThemeFrameArgs fullmapPlayerInfoArgs
	fullmapPlayerInfoArgs.topEffectRui = RUI_SNAPBACK_FIGHTER_FRAME
	fighterState.widgetArgs[THEME_WIDGET_FULLMAP_PLAYER_INFO] <- fullmapPlayerInfoArgs

	ThemeFrameArgs tacticalAbilityArgs
	fighterState.widgetArgs[THEME_WIDGET_TACTICAL_ABILITY] <- tacticalAbilityArgs

	ThemeFrameArgs gadgetArgs
	fighterState.widgetArgs[THEME_WIDGET_GADGET] <- gadgetArgs

	HudTheming_RegisterState( fighterState )

	
	ThemeState teammateState
	teammateState.stateIndex = eSnapbackFighterThemeState.FIGHTER_GEAR_TEAMMATE

	ThemeFrameArgs unitframeArgs
	unitframeArgs.topEffectRui = RUI_SNAPBACK_FIGHTER_FRAME
	teammateState.widgetArgs[THEME_WIDGET_UNITFRAME] <- unitframeArgs

	if ( !GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_FIRING_RANGE ) )
	{
		ThemeFrameArgs inventoryUnitframeArgs
		inventoryUnitframeArgs.topEffectRui = RUI_SNAPBACK_FIGHTER_FRAME
		teammateState.widgetArgs[THEME_WIDGET_INVENTORY_UNITFRAME] <- inventoryUnitframeArgs
	}

	ThemeFrameArgs fullmapUnitframeArgs
	fullmapUnitframeArgs.topEffectRui = RUI_SNAPBACK_FIGHTER_FRAME
	teammateState.widgetArgs[THEME_WIDGET_FULLMAP_UNITFRAME] <- fullmapUnitframeArgs

	HudTheming_RegisterState( teammateState )

	
	FightersGear_RegisterFighterFrameState( eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN, eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN_TEAMMATE, SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_UI )
	FightersGear_RegisterFighterFrameState( eSnapbackFighterThemeState.FIGHTER_FRAME_CHINA, eSnapbackFighterThemeState.FIGHTER_FRAME_CHINA_TEAMMATE, SNAPBACK_FIGHTER_FRAME_COLOR_CHINA_UI )
	FightersGear_RegisterFighterFrameState( eSnapbackFighterThemeState.FIGHTER_FRAME_INDIA, eSnapbackFighterThemeState.FIGHTER_FRAME_INDIA_TEAMMATE, SNAPBACK_FIGHTER_FRAME_COLOR_INDIA_UI )
	FightersGear_RegisterFighterFrameState( eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN_DEMON, eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN_DEMON_TEAMMATE, SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_DEMON_UI )
}



void function FightersGear_RegisterFighterFrameState( int playerStateIndex, int teammateStateIndex, vector color )
{
	
	
	ThemeState playerState
	playerState.stateIndex = playerStateIndex

	ThemeFrameArgs playerArgs
	playerArgs.frameImage    = SNAPBACK_FIGHTER_FRAME_OVERLAY
	playerArgs.color         = color
	playerArgs.topEffectRui  = RUI_SNAPBACK_FIGHTER_FRAME
	playerState.widgetArgs[THEME_WIDGET_PLAYER_INFO] <- playerArgs
	if ( !GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_FIRING_RANGE ) )
	{
		playerState.widgetArgs[THEME_WIDGET_INVENTORY_PLAYER_INFO] <- playerArgs
	}
	playerState.widgetArgs[THEME_WIDGET_FULLMAP_PLAYER_INFO] <- playerArgs

	ThemeFrameArgs tacticalArgs
	tacticalArgs.tacticalAbilityFrame = $"rui/hud/wildcard_huds/generic_dpad_theme_border"
	tacticalArgs.color = color
	playerState.widgetArgs[THEME_WIDGET_TACTICAL_ABILITY] <- tacticalArgs

	ThemeFrameArgs gadgetFrameArgs
	gadgetFrameArgs.tacticalAbilityFrame = $"rui/hud/wildcard_huds/generic_dpad_theme_border"
	gadgetFrameArgs.color = color
	playerState.widgetArgs[THEME_WIDGET_GADGET] <- gadgetFrameArgs

	HudTheming_RegisterState( playerState )

	
	ThemeState teammateState
	teammateState.stateIndex = teammateStateIndex

	ThemeFrameArgs unitArgs
	unitArgs.frameImage    = SNAPBACK_FIGHTER_FRAME_OVERLAY
	unitArgs.color         = color
	unitArgs.topEffectRui  = RUI_SNAPBACK_FIGHTER_FRAME
	teammateState.widgetArgs[THEME_WIDGET_UNITFRAME] <- unitArgs
	if ( !GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_FIRING_RANGE ) )
	{
		teammateState.widgetArgs[THEME_WIDGET_INVENTORY_UNITFRAME] <- unitArgs
	}
	teammateState.widgetArgs[THEME_WIDGET_FULLMAP_UNITFRAME] <- unitArgs

	HudTheming_RegisterState( teammateState )
}



int function FightersGear_GetPlayerFrameStateForRef( string fighterRef )
{
	switch ( fighterRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return eSnapbackFighterThemeState.FIGHTER_FRAME_CHINA
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return eSnapbackFighterThemeState.FIGHTER_FRAME_INDIA
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN_DEMON
	}
	return -1
}



int function FightersGear_GetTeammateFrameStateForRef( string fighterRef )
{
	switch ( fighterRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN_TEAMMATE
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return eSnapbackFighterThemeState.FIGHTER_FRAME_CHINA_TEAMMATE
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return eSnapbackFighterThemeState.FIGHTER_FRAME_INDIA_TEAMMATE
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN_DEMON_TEAMMATE
	}
	return -1
}



vector function FightersGear_GetFighterColor( string fighterRef )
{
	switch ( fighterRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_UI
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_CHINA_UI
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_INDIA_UI
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_DEMON_UI
	}
	return SNAPBACK_FIGHTER_COLOR_INACTIVE
}



void function FightersGear_SetAbilityHudFighterColor( entity player, string fighterRef )
{
	var ultimateRui = GetUltimateRui()
	if ( ultimateRui == null )
		return

	vector fighterColor = FightersGear_GetFighterColor( fighterRef )
	RuiSetColorAlpha( ultimateRui, "ultimateColor", SrgbToLinear( fighterColor ), 1 )
	RuiSetColorAlpha( ultimateRui, "ultimateColorHighlight", SrgbToLinear( fighterColor ), 1 )
}



void function FightersGear_RestoreAbilityHudColor( entity player )
{
	var ultimateRui = GetUltimateRui()
	if ( ultimateRui == null )
		return

	ItemFlavor character = LoadoutSlot_GetItemFlavor( ToEHI( player ), Loadout_Character() )
	CharacterHudUltimateColorData colorData = CharacterClass_GetHudUltimateColorData( character )
	RuiSetColorAlpha( ultimateRui, "ultimateColor", SrgbToLinear( colorData.ultimateColor ), 1 )
	RuiSetColorAlpha( ultimateRui, "ultimateColorHighlight", SrgbToLinear( colorData.ultimateColorHighlight ), 1 )
}



vector function FightersGear_GetFighterIconColor( string fighterRef )
{
	switch ( fighterRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_ICON
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_CHINA_ICON
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_INDIA_ICON
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_DEMON_ICON
	}
	return SNAPBACK_FIGHTER_COLOR_INACTIVE
}



vector function FightersGear_GetFighterBaseColor( string fighterRef )
{
	switch ( fighterRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_BASE
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_CHINA_BASE
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_INDIA_BASE
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return SNAPBACK_FIGHTER_FRAME_COLOR_JAPAN_DEMON_BASE
	}
	return SNAPBACK_FIGHTER_COLOR_INACTIVE
}



string function FightersGear_GetFighterName( string fighterRef )
{
	switch ( fighterRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return "#WPN_SNAPBACK_FIGHTERSGEAR_JAPAN_SHORT_NAME"
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return "#WPN_SNAPBACK_FIGHTERSGEAR_CHINA_SHORT_NAME"
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return "#WPN_SNAPBACK_FIGHTERSGEAR_INDIA_SHORT_NAME"
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return "#WPN_SNAPBACK_FIGHTERSGEAR_JAPAN_DEMON_SHORT_NAME"
	}
	return "#WPN_SNAPBACK_FIGHTERSGEAR_JAPAN_SHORT_NAME"
}



void function FightersGear_DeactivateAllPlayerFrameStates()
{
	HudTheming_DeactivateState( eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN )
	HudTheming_DeactivateState( eSnapbackFighterThemeState.FIGHTER_FRAME_CHINA )
	HudTheming_DeactivateState( eSnapbackFighterThemeState.FIGHTER_FRAME_INDIA )
	HudTheming_DeactivateState( eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN_DEMON )
}



void function FightersGear_DeactivateAllTeammateFrameStatesOnWidget( string widgetId, var rui )
{
	HudTheming_DeactivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN_TEAMMATE, widgetId, rui )
	HudTheming_DeactivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_FRAME_CHINA_TEAMMATE, widgetId, rui )
	HudTheming_DeactivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_FRAME_INDIA_TEAMMATE, widgetId, rui )
	HudTheming_DeactivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_FRAME_JAPAN_DEMON_TEAMMATE, widgetId, rui )
}



void function FightersGear_SetTopEffectRuiFighterData( var topEffectRui, string fighterRef, float frameScale, entity player )
{
	if ( topEffectRui == null )
		return

	if ( GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_FIRING_RANGE ) )
	{
		RuiSetFloat( topEffectRui, "frameScale", 0 )
		return
	}

	bool isInFighterMode = SnapBack_IsPlayerInFightersGear( player )
	string fighterDisplayName = FightersGear_GetFighterName( fighterRef )
	vector fighterColor = isInFighterMode ? FightersGear_GetFighterColor( fighterRef ) : SNAPBACK_FIGHTER_COLOR_INACTIVE
	vector fighterIconColor = isInFighterMode ? FightersGear_GetFighterIconColor( fighterRef ) : SNAPBACK_FIGHTER_COLOR_INACTIVE
	vector fighterBaseColor = FightersGear_GetFighterBaseColor( fighterRef )

	RuiSetBool( topEffectRui, "isInFighterMode", isInFighterMode )
	RuiSetString( topEffectRui, "fighterName", fighterDisplayName )
	RuiSetImage( topEffectRui, "fighterImage", FightersGear_GetFighterPortraitImage( fighterRef ) )
	RuiSetFloat( topEffectRui, "frameScale", frameScale )
	RuiSetFloat3( topEffectRui, "fighterColor", fighterColor )
	RuiSetFloat3( topEffectRui, "fighterIconColor", fighterIconColor )
	RuiSetFloat3( topEffectRui, "frameBgColor", fighterBaseColor )
	
	if ( player == GetLocalViewPlayer() )
	{
		RuiTrackFloat( topEffectRui, "bleedoutEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "bleedoutEndTime" ) )
	}
	else
	{
		RuiSetFloat( topEffectRui, "bleedoutEndTime", 0 )
	}
}



void function FightersGear_ActivateFighterFrameTheme( entity player )
{
	if ( player != GetLocalViewPlayer() )
		return

	string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( player )
	if ( fighterRef == "" )
	{
		HudTheming_DeactivateState( eSnapbackFighterThemeState.FIGHTER_GEAR_ACTIVE )
		FightersGear_DeactivateAllPlayerFrameStates()
		return
	}

	HudTheming_ActivateState( eSnapbackFighterThemeState.FIGHTER_GEAR_ACTIVE )

	
	if ( SnapBack_IsPlayerInFightersGear( player ) ) 
	{
		FightersGear_DeactivateAllPlayerFrameStates()
		int frameState = FightersGear_GetPlayerFrameStateForRef( fighterRef )
		if ( frameState != -1 )
			HudTheming_ActivateState( frameState )
	}
	else
	{
		FightersGear_DeactivateAllPlayerFrameStates()
	}

	FightersGear_SetTopEffectRuiFighterData( HudTheming_GetTopEffectRui( THEME_WIDGET_PLAYER_INFO ), fighterRef, 1.0, player )
	FightersGear_SetTopEffectRuiFighterData( HudTheming_GetTopEffectRui( THEME_WIDGET_INVENTORY_PLAYER_INFO ), fighterRef, 1.0, player )
	FightersGear_SetTopEffectRuiFighterData( HudTheming_GetTopEffectRui( THEME_WIDGET_FULLMAP_PLAYER_INFO ), fighterRef, FightersGear_GetFrameScale( CLIENT_RUI_FRAME_SCALE ), player )
}



void function FightersGear_UpdateTeammateUnitframeTheme( entity teammate )
{
	if ( !PlayerHasUnitFrame( teammate ) )
		return

	UnitFrameDef unitFrame = GetUnitFrame( teammate )

	string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( teammate )
	if ( fighterRef == "" )
	{
		HudTheming_DeactivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_GEAR_TEAMMATE, THEME_WIDGET_UNITFRAME, unitFrame.rui )
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_UNITFRAME, unitFrame.rui )
		return
	}

	HudTheming_ActivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_GEAR_TEAMMATE, THEME_WIDGET_UNITFRAME, unitFrame.rui )

	
	if ( SnapBack_IsPlayerInFightersGear( teammate ) )
	{
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_UNITFRAME, unitFrame.rui )
		int frameState = FightersGear_GetTeammateFrameStateForRef( fighterRef )
		if ( frameState != -1 )
			HudTheming_ActivateStateOnWidget( frameState, THEME_WIDGET_UNITFRAME, unitFrame.rui )
	}
	else
	{
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_UNITFRAME, unitFrame.rui )
	}

	FightersGear_SetTopEffectRuiFighterData( HudTheming_GetTopEffectRui( THEME_WIDGET_UNITFRAME, unitFrame.rui ), fighterRef, FightersGear_GetFrameScale( CLIENT_RUI_TEAMMATE_UNITFRAME_SCALE ), teammate )
}



void function FightersGear_UpdateAllTeammateMapAndUnitframes()
{
	entity localPlayer = GetLocalViewPlayer()
	if ( !IsValid( localPlayer ) )
		return

	array<entity> team = GetPlayerArrayOfTeam( localPlayer.GetTeam() )
	foreach ( teammate in team )
	{
		if ( teammate == localPlayer )
			continue

		if ( !IsValid( teammate ) )
			continue

		FightersGear_UpdateTeammateUnitframeTheme( teammate )
		FightersGear_UpdateFullmapThemeForTeammate( teammate )
	}
}



void function FightersGear_UpdateInventoryUnitframeTheme( entity teammate, var rui )
{
	if ( !IsValid( teammate ) )
		return

	if ( GameModeVariant_IsActive( eGameModeVariants.SURVIVAL_FIRING_RANGE ) )
	{
		HudTheming_DeactivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_GEAR_TEAMMATE, THEME_WIDGET_INVENTORY_UNITFRAME, rui )
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_INVENTORY_UNITFRAME, rui )
		RuiSetFloat( rui, "compactUIScale", 1.0 )
		RuiSetFloat( rui, "compactUITopEffectYOffset", 0.0 )
		return
	}

	string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( teammate )
	if ( fighterRef == "" )
	{
		HudTheming_DeactivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_GEAR_TEAMMATE, THEME_WIDGET_INVENTORY_UNITFRAME, rui )
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_INVENTORY_UNITFRAME, rui )
		if ( GetRespawnStatus( teammate ) == eRespawnStatus.NONE )
		{
			RuiSetFloat( rui, "compactUIScale", 1.0 )
			RuiSetFloat( rui, "compactUITopEffectYOffset", 0.0 )
		}
		return
	}

	RuiSetFloat( rui, "compactUIScale", 0.8 )
	RuiSetFloat( rui, "compactUITopEffectYOffset", 0.65 )
	HudTheming_ActivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_GEAR_TEAMMATE, THEME_WIDGET_INVENTORY_UNITFRAME, rui )

	
	if ( SnapBack_IsPlayerInFightersGear( teammate ) )
	{
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_INVENTORY_UNITFRAME, rui )
		int frameState = FightersGear_GetTeammateFrameStateForRef( fighterRef )
		if ( frameState != -1 )
			HudTheming_ActivateStateOnWidget( frameState, THEME_WIDGET_INVENTORY_UNITFRAME, rui )
	}
	else
	{
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_INVENTORY_UNITFRAME, rui )
	}

	FightersGear_SetTopEffectRuiFighterData( HudTheming_GetTopEffectRui( THEME_WIDGET_INVENTORY_UNITFRAME, rui ), fighterRef, FightersGear_GetFrameScale( CLIENT_RUI_FRAME_SCALE ), teammate )
}



void function FightersGear_UpdateFullmapUnitframeTheme( entity teammate, var rui )
{
	if ( !IsValid( teammate ) )
		return

	string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( teammate )
	if ( fighterRef == "" )
	{
		HudTheming_DeactivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_GEAR_TEAMMATE, THEME_WIDGET_FULLMAP_UNITFRAME, rui )
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_FULLMAP_UNITFRAME, rui )
		return
	}

	HudTheming_ActivateStateOnWidget( eSnapbackFighterThemeState.FIGHTER_GEAR_TEAMMATE, THEME_WIDGET_FULLMAP_UNITFRAME, rui )

	
	if ( SnapBack_IsPlayerInFightersGear( teammate ) )
	{
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_FULLMAP_UNITFRAME, rui )
		int frameState = FightersGear_GetTeammateFrameStateForRef( fighterRef )
		if ( frameState != -1 )
			HudTheming_ActivateStateOnWidget( frameState, THEME_WIDGET_FULLMAP_UNITFRAME, rui )
	}
	else
	{
		FightersGear_DeactivateAllTeammateFrameStatesOnWidget( THEME_WIDGET_FULLMAP_UNITFRAME, rui )
	}

	FightersGear_SetTopEffectRuiFighterData( HudTheming_GetTopEffectRui( THEME_WIDGET_FULLMAP_UNITFRAME, rui ), fighterRef, FightersGear_GetFrameScale( CLIENT_RUI_FRAME_SCALE ), teammate )
}



void function FightersGear_UpdateFullmapThemeForTeammate( entity teammate )
{
	if ( !Fullmap_IsVisible() )
		return

	array<var> mapUnitFrames = GetUnitFramesRui()

	for ( int i = 1; i < mapUnitFrames.len(); i++ )
	{
		int slotIndex = i - 1
		entity framePlayer = UnitFrame_GetOwnerByIndex( slotIndex )

		if ( !IsValid( framePlayer ) || framePlayer != teammate )
			continue

		FightersGear_UpdateFullmapUnitframeTheme( teammate, mapUnitFrames[i] )
		break
	}
}



float function FightersGear_GetFrameScale( float defaultScale )
{
#if SUPPORTS_COMPACT_UI
        return IsUsingCompactUILayout() ? CLIENT_RUI_COMPACT_FRAME_SCALE : defaultScale
#else
        return defaultScale
#endif
}



void function UpdateSnapBackFighterGaugeFillAmount( entity player, float newFillAmount )
{
	if ( player != GetLocalViewPlayer() )
		return

	var gadgetRui = GetCustomGadgetRui()
	if ( gadgetRui != null )
	{
		RuiSetFloat( gadgetRui, "driveGaugeFrac", newFillAmount / tuning.fighterGaugeMax )
	}
}



void function UpdateSnapBackEquippedFighterIndex( entity player, int fighterGearIndex )
{
	if ( player != GetLocalViewPlayer() )
		return

	if ( fighterGearIndex < 0 || fighterGearIndex >= SNAPBACK_FIGHTERS_GEAR_LOOT_REFS.len() )
	{
		Warning( "%s Invalid fighter gear index: %d", FUNC_NAME(), fighterGearIndex )
		return
	}

	string lootRef = SNAPBACK_FIGHTERS_GEAR_LOOT_REFS[fighterGearIndex]

	if ( player in file.equippedFighterGearLootRef )
	{
		file.equippedFighterGearLootRef[player] = lootRef
	}
	else
	{
		file.equippedFighterGearLootRef[player] <- lootRef
	}

	FightersGear_ActivateFighterFrameTheme( player )
}



asset function GetTokenCoinImageFromGearRef( string fighterGearRef )
{
	switch ( fighterGearRef )
	{
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_REF:
			return RUI_TOKEN_COIN_JAPAN
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_JAPAN_DEMON_REF:
			return RUI_TOKEN_COIN_JAPAN_DEMON
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_CHINA_REF:
			return RUI_TOKEN_COIN_CHINA
		case ABILITY_SNAPBACK_FIGHTERS_GEAR_INDIA_REF:
			return RUI_TOKEN_COIN_INDIA
	}

	return RUI_TOKEN_COIN_JAPAN
}



void function SnapBack_FighterGauge_OnGameStatePlaying()
{
	thread SnapBack_FighterGauge_Rui_Thread( GetLocalViewPlayer() )
}



void function SnapBack_FighterGauge_Rui_Thread( entity player )
{
	AssertIsNewThread()

	if ( !IsValid( player ) )
		return

	if ( !IsLocalViewPlayer( player ) )
		return

	player.Signal( SIG_SNAPBACK_FIGHTER_GAUGE_DESTROY_RUI )
	player.EndSignal( "OnDeath", "OnDestroy" )
	player.EndSignal( SIG_SNAPBACK_FIGHTER_GAUGE_DESTROY_RUI )

	if ( GetCustomGadgetRui() == null )
	{
		CreateCustomGadgetRui( RUI_SNAPBACK_FIGHTER_GAUGE )
		SetCustomGadgetUseDefaultUI( true )
	}

	OnThreadEnd(
		function() : ()
		{
			SetCustomGadgetUseDefaultUI( false )
			ResetToDefaultGadgetRui()
			HudTheming_DeactivateState( eSnapbackFighterThemeState.FIGHTER_GEAR_ACTIVE )
			FightersGear_DeactivateAllPlayerFrameStates()
		}
	)

	var gadgetRui = GetCustomGadgetRui()
	if ( gadgetRui == null )
		return

	RuiSetBool( gadgetRui, "isVisible", true )
	RuiTrackFloat( gadgetRui, "playerHealthFrac", player, RUI_TRACK_HEALTH )
	RuiTrackFloat( gadgetRui, "bleedoutEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "bleedoutEndTime" ) )

	while ( IsValid( player ) )
	{
		gadgetRui = GetCustomGadgetRui()
		if ( gadgetRui == null )
			break

		float fillAmount = FightersGear_GetPlayerFighterGaugeFill( player ) / 100.0
		RuiSetFloat( gadgetRui, "driveGaugeFrac", fillAmount )

		string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( player )
		RuiSetAsset( gadgetRui, "fighterImage", GetTokenCoinImageFromGearRef( fighterRef ) )

		bool isInFighterMode = SnapBack_IsPlayerInFightersGear( player )
		vector fighterColor = isInFighterMode ? FightersGear_GetFighterColor( fighterRef ) : SNAPBACK_FIGHTER_COLOR_INACTIVE
		RuiSetFloat3( gadgetRui, "fighterColor", fighterColor )

		FightersGear_ActivateFighterFrameTheme( player )
		FightersGear_UpdateAllTeammateMapAndUnitframes()
		WaitFrame()
	}
}



void function FightersGear_OnFighterPassiveChanged( entity player, int passive, bool didHave, bool nowHas ) 
{
	if ( player != GetLocalViewPlayer() )
		return

	if ( nowHas )
	{
		
		thread FightersGear_WeaponWidget_Thread( player )

		
		thread FightersGear_GadgetCooldownDisplay_Thread( player, tuning.activeCooldownTotal )
	}
	else
	{
		player.Signal( SIG_SNAPBACK_WEAPON_WIDGET_STOP )
		if ( tuning.hasGaugeBasedFighterMode )
		{
			player.Signal( SIG_ABILITY_SNAPBACK_FIGHTERS_GEAR_LIFETIME_STOP )
			AmmoStatusHint_SetForceHidden( false )
		}

		
		thread FightersGear_GadgetCooldownDisplay_Thread( player, tuning.cooldownTotal )
	}	

	if ( IsFiringRangeOrBoxMap() )
	{
		
		string gadgetRef = EquipmentSlot_GetLootRefForSlot( player, GADGET_SLOT )
		if ( !Ability_SnapBack_FightersGear_IsValidRef( gadgetRef ) )
		{
			player.Signal( SIG_SNAPBACK_FIGHTER_GAUGE_DESTROY_RUI )
		}
	}
}



void function FightersGear_OnCharacterSelectMenuOpened()
{
	if ( !IsFiringRangeOrBoxMap() )
		return

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	if ( !SnapBack_IsPlayerInFightersGear( player ) )
		return

	Remote_ServerCallFunction( string( ClientToServer_FightersGear_ExitFighterModeOnCharSelectOpen ) )
}



void function FightersGear_WeaponWidget_Thread( entity player )
{
	AssertIsNewThread()

	if ( !IsValid( player ) )
		return

	player.Signal( SIG_SNAPBACK_WEAPON_WIDGET_STOP )
	player.EndSignal( "OnDeath", "OnDestroy", SIG_SNAPBACK_WEAPON_WIDGET_STOP )

	file.snapbackWeaponWidgetRui = CreatePermanentCockpitPostFXRui( RUI_SNAPBACK_WEAPON_WIDGET )
	RuiTrackFloat( file.snapbackWeaponWidgetRui, "reviveEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "reviveEndTime" ) )
	RuiTrackFloat( file.snapbackWeaponWidgetRui, "bleedoutEndTime", player, RUI_TRACK_SCRIPT_NETWORK_VAR, GetNetworkedVariableIndex( "bleedoutEndTime" ) )

	string fighterRef = Snapback_FightersGear_GetEquippedFighterGearLootRef( player )
	RuiSetAsset( file.snapbackWeaponWidgetRui, "fighterImage", $"rui/hud/wildcard_huds/snapback/icon_snapback_logo" )
	RuiSetFloat3( file.snapbackWeaponWidgetRui, "fighterColor", FightersGear_GetFighterColor( fighterRef ) )

	HudOverrideSettings settings
	settings.weapon = false
	if ( tuning.hideHealthRui )
		settings.healthUIAlphaOverride = 0.0
	if ( tuning.hideOrdnanceRui )
		settings.ordnanceAlphaOverride = 0.0

	OnThreadEnd(
		function() : ()
		{
			if ( file.snapbackWeaponWidgetRui != null )
			{
				RuiDestroyIfAlive( file.snapbackWeaponWidgetRui )
				file.snapbackWeaponWidgetRui = null
			}
			SetHudOverrides( null )
		}
	)

	while ( IsValid( player ) )
	{
		SetHudOverrides( settings )
		WaitFrame()
	}
}


void function FightersGear_GadgetCooldownDisplay_Thread( entity player, float cooldownTotal )
{
	AssertIsNewThread()

	if ( !IsValid( player ) )
		return

	player.Signal( SIG_SNAPBACK_FIGHTERS_GEAR_COOLDOWN_DISPLAY_STOP )
	player.EndSignal( "OnDeath", "OnDestroy" )
	player.EndSignal( SIG_SNAPBACK_FIGHTERS_GEAR_COOLDOWN_DISPLAY_STOP )

	var dpadRui = GetDpadMenuRui()
	if ( dpadRui == null )
		return

	
	float waitStartTime = Time()
	while ( !StatusEffect_HasSeverity( player, eStatusEffect.boost_kit_cooldown ) )
	{
		if ( Time() - waitStartTime > 2.0 )
			return
		WaitFrame()
	}

	
	float actualCooldownTotal = StatusEffect_GetTimeRemaining( player, eStatusEffect.boost_kit_cooldown )
	if ( actualCooldownTotal <= 0.0 )
	{
		actualCooldownTotal = cooldownTotal
	}

	OnThreadEnd(
		function() : ( dpadRui )
		{
			if ( dpadRui != null )
			{
				RuiSetFloat( dpadRui, "gadgetChargeFrac", 1.0 )
				RuiSetString( dpadRui, "gadgetChargePercent", Localize( "#N_PERCENT", 100 ) )
				RuiSetBool( dpadRui, "gadgetChargeUIEnabled", false )
			}
		}
	)

	RuiSetBool( dpadRui, "gadgetChargeUIEnabled", true )
	RuiSetInt( dpadRui, "ammoMinToFire", int( actualCooldownTotal ) )
	RuiSetFloat( dpadRui, "ammoRefillRate", 1.0 )
	RuiSetInt( dpadRui, "gadgetCount", 1 )
	RuiSetInt( dpadRui, "maxGadgetCount", 1 )
	RuiSetBool( dpadRui, "gadgetUIEnabled", true )
	RuiSetBool( dpadRui, "isGadgetEmpty", false )

	while ( StatusEffect_HasSeverity( player, eStatusEffect.boost_kit_cooldown ) )
	{
		float timeRemaining = StatusEffect_GetTimeRemaining( player, eStatusEffect.boost_kit_cooldown )
		float chargeFrac = clamp( 1.0 - ( timeRemaining / actualCooldownTotal ), 0.0, 1.0 )

		RuiSetFloat( dpadRui, "gadgetChargeFrac", chargeFrac )
		RuiSetString( dpadRui, "gadgetChargePercent", Localize( "#N_PERCENT", int( chargeFrac * 100 ) ) )

		WaitFrame()
	}
}




void function FightersGear_CreateTargetingRui( entity player, vector ornull iconColorOverride = null )
{
	if ( player != GetLocalViewPlayer() )
		return

	if ( file.targetingRui != null )
		return

	file.targetingRui = CreateCockpitPostFXRui( $"ui/targeting_rui.rpak", FULLMAP_Z_BASE ) 
	RuiSetResolutionToScreenSize( file.targetingRui )
	RuiSetBool( file.targetingRui, "isVisible", true )

	if ( iconColorOverride != null )
	{
		RuiSetBool( file.targetingRui, "useIconColorOverride", true )
		RuiSetFloat3( file.targetingRui, "iconColorOverride", expect vector( iconColorOverride ) )
	}
}



void function FightersGear_DestroyTargetingRui( entity player )
{
	if ( player != GetLocalViewPlayer() )
		return

	if ( file.targetingRui != null )
	{
		RuiDestroyIfAlive( file.targetingRui )
		file.targetingRui = null
	}
}


void function ServerToClient_FightersGear_SetTargetingRuiHasTarget( bool hasTarget )
{

	if ( file.targetingRui == null )
		return

	RuiSetBool( file.targetingRui, "hasTarget", hasTarget )

}