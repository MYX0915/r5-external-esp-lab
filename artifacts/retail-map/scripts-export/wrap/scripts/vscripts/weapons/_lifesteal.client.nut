global function Lifesteal_Init
global function Lifesteal_RegisterFXPack


global function ServerToClient_ShowLifesteal








const string LIFESTEAL_WEAPON_VAR = "lifesteal_heal_percent"


const float VALENTINES_HEAL_DEBOUNCE_SEC = 10


const VFX_COCKPIT_HEALTH = $"P_heal_loop_screen"
const VFX_COCKPIT_SHIELDS = $"P_armor_FP_charging_CP"
const VFX_PLAYER_HEALED_3P = $"P_armor_3P_loop_CP"







const SFX_RECEIVING_HEAL_1P = "DateNight_AOE_Bow_Healing_Success_1P"
const SFX_GAVE_HEAL_1P = "DateNight_AOE_Success_Stinger_1P"
const SFX_RECEIVING_HEAL_3P = "DateNight_AOE_Success_Stinger_3P"

global enum eLifestealFXName
{
	DEFAULT = 0,



	_count
}

struct HealFXPack
{
	asset FXhealth
	asset FXshields
	asset FXshields3P

	string SFXhealSelf
	string SFXhealOther
	string SFXhealOther3P
}

struct
{
	
	table < int, HealFXPack > healFXs


		bool  isHealing = false
		float healedEndTime
		int   healAmountTotal
		var   healRui

} file


void function Lifesteal_Init()
{
	PrecacheParticleSystem( VFX_COCKPIT_HEALTH )
	PrecacheParticleSystem( VFX_COCKPIT_SHIELDS )
	PrecacheParticleSystem( VFX_PLAYER_HEALED_3P )

	Lifesteal_RegisterFXPack( eLifestealFXName.DEFAULT, VFX_COCKPIT_HEALTH, VFX_COCKPIT_SHIELDS, VFX_PLAYER_HEALED_3P, SFX_RECEIVING_HEAL_1P, SFX_GAVE_HEAL_1P, SFX_RECEIVING_HEAL_3P )

	Remote_RegisterClientFunction( "ServerToClient_ShowLifesteal", "bool", "int", INT_MIN, INT_MAX, "int", 0, eLifestealFXName._count )


		AddCallback_GameStateEnter( eGameState.Postmatch, Lifesteal_OnGameState_Ending )

}

void function Lifesteal_RegisterFXPack( int HealFXName, asset FXhealth, asset FXshields, asset FXshields3P, string SFXhealSelf, string SFXhealOther, string SFXhealOther3P )
{
	HealFXPack newPack
	newPack.FXhealth = FXhealth
	newPack.FXshields = FXshields
	newPack.FXshields3P = FXshields3P
	newPack.SFXhealSelf = SFXhealSelf
	newPack.SFXhealOther = SFXhealOther
	newPack.SFXhealOther3P = SFXhealOther3P

	file.healFXs[ HealFXName ] <- newPack
}

HealFXPack function Lifesteal_GetFXPack( int eFXName = eLifestealFXName.DEFAULT )
{
	if ( eFXName < 0 || eFXName >= eLifestealFXName._count )
	{
		Warning( "Lifesteal_GetFXPack requested pack " + eFXName + " outside of the enum range." )
		HealFXPack emptyPack
		return emptyPack
	}

	if ( eFXName in file.healFXs )
	{
		return file.healFXs[ eFXName ]
	}

	Warning( "Lifesteal_GetFXPack requested pack " + eFXName + " that did not exist." )
	HealFXPack emptyPack
	return emptyPack
}

















































































































































































const float HEAL_VFX_DURATION = 1
const float HEAL_HUD_LINGER = 1.5
void function ServerToClient_ShowLifesteal( bool onlyShields, int amount, int eFXName )
{
	if ( Time() > file.healedEndTime )
		file.healAmountTotal = amount
	else
		file.healAmountTotal += amount

	file.healedEndTime = (Time() + HEAL_VFX_DURATION)
	entity player = GetLocalViewPlayer()
	int armorTier = EquipmentSlot_GetEquipmentTier( player, "armor" )
	armorTier = armorTier <= 0 ? 1 : armorTier

	if ( !file.isHealing )
		thread HealVFX_Thread( onlyShields, armorTier, eFXName )

	ShowHealHUD( file.healedEndTime + HEAL_HUD_LINGER, onlyShields, file.healAmountTotal, armorTier )
}

void function ShowHealHUD( float endTime, bool onlyShields, int amount, int armorTier )
{
	if ( file.healRui == null )
		file.healRui = CreateCockpitPostFXRui( $"ui/lifesteal_hud.rpak", MINIMAP_Z_BASE )

	RuiSetGameTime( file.healRui, "endTime", endTime )
	RuiSetBool( file.healRui, "onlyShields", onlyShields )
	RuiSetInt( file.healRui, "healAmount", amount )
	RuiSetInt( file.healRui, "shieldTier", armorTier )
}

void function HealVFX_Thread( bool onlyShields, int armorTier, int eFXName )
{
	entity player = GetLocalViewPlayer()

	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )

	file.isHealing = true

	HealFXPack FXpack = Lifesteal_GetFXPack( eFXName )
	int fxID = onlyShields ? GetParticleSystemIndex( FXpack.FXshields ) : GetParticleSystemIndex( FXpack.FXhealth )

	int fxHandle = StartParticleEffectOnEntity( player, fxID, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( fxHandle, true )
	if ( onlyShields )
	{
		vector shieldColor = GetFXRarityColorForTier( armorTier )
		EffectSetControlPointVector( fxHandle, 1, shieldColor )
	}
	OnThreadEnd(
		function() : (fxHandle)
		{
			file.isHealing = false
			if ( EffectDoesExist( fxHandle ) )
				EffectStop( fxHandle, false, true )
		}
	)

	while( (file.healedEndTime > Time()) )
		WaitFrame()
}

void function Lifesteal_OnGameState_Ending()
{
	if ( file.healRui == null )
		return

	RuiDestroyIfAlive( file.healRui )
	file.healRui = null
}

