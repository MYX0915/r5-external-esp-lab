global function Perk_KnockExpert_Init





const string PERK_KNOCK_EXPERT_EXTRA_CHARGE_MOD 	= "perk_knock_expert_extra_charge"
const string PERK_KNOCK_EXPERT_EXTRA_CHARGE_MOD_2 	= "perk_knock_expert_extra_charge_2"

const string SIGNAL_ULT_FLASH 						= "Signal_UltimateAccelerator_UltFlash"
const string SIGNAL_TAC_FLASH 						= "Signal_UltimateAccelerator_TacFlash"












global function ServerToClient_KnockExpert_UpdateRui


struct
{








	var knockExpertRui

} file


struct{
		bool knockSpeedHasFastReload	= false
		float knockSpeedBoostDuration	= 5.0
		float extraTacDuration 			= 30.0
		float extraTacAssistWindow		= 2.5

		float maxAssistTimeGap			= MAX_ASSIST_TIME_GAP

		bool cancelOnDamage				= true
		bool allowShieldRegen			= true
		bool hasRegenMax				= true

		float healRateShieldPerSecond 	= 8.33
		float healRateHealthPerSecond 	= 10.0
		int maxRegenAmount				= 50

		bool givesSpeedBoost			= false
		bool givesHealthRegen			= true
		bool givesExtraTac				= true
} tuning


void function Perk_KnockExpert_Init()
{
	PerkInfo knockExpert
	knockExpert.perkId          = ePerkIndex.KNOCK_EXPERT

		if( Perk_KnockExpert_IsEnabled() )
		{
			knockExpert.activateCallback = Perk_KnockExpert_OnActivate
			knockExpert.deactivateCallback = Perk_KnockExpert_OnDeactivate
		}

	Perks_RegisterClassPerk( knockExpert )

	if( !Perk_KnockExpert_IsEnabled() )
		return






		RegisterTuningStruct( "tuning", "perk_knock_expert_" )

		
		RegisterSignal("Signal_Perk_KnockExpert_ExtraChargeFired")
		RegisterSignal("Signal_KnockExpert_ShieldThenHealthHealOverTimeStarted")
		RegisterSignal("Signal_KnockExpert_HealthHealOverTimeStarted")

		Remote_RegisterClientFunction( "ServerToClient_KnockExpert_UpdateRui" )


























	StatusEffect_RegisterEnabledCallback( eStatusEffect.perk_knock_expert_tac_charge, Perk_KnockExpert_OnStatusEnabled_ExtraCharge )
	StatusEffect_RegisterDisabledCallback( eStatusEffect.perk_knock_expert_tac_charge, Perk_KnockExpert_OnStatusDisabled_ExtraCharge )


}

bool function Perk_KnockExpert_IsEnabled()
{
	return Perks_SkirmisherUpdateEnabled() && GetCurrentPlaylistVarBool( "perk_knock_expert_is_enabled", true )
}


void function Perk_KnockExpert_OnActivate( entity player, string characterName )
{
}

void function Perk_KnockExpert_OnDeactivate( entity player )
{
}


void function Perk_KnockExpert_OnWeaponAttack( entity player, entity weapon, string weaponName, int ammoUsed, vector attackOrigin, vector attackDir )
{

		if ( !InPrediction() )
			return

	if( !IsValid( player ) || !IsValid( weapon ) )
		return

	if ( !weapon.HasMod( PERK_KNOCK_EXPERT_EXTRA_CHARGE_MOD ) && !weapon.HasMod( PERK_KNOCK_EXPERT_EXTRA_CHARGE_MOD_2 )  )
		return

	if( weapon.IsChargeWeapon() && weapon.IsWeaponCharging() )
	{
		thread Perk_KnockExpert_OnWeaponIsCharging_Thread( player, weapon )
		return
	}

	if ( weaponName == "mp_ability_phase_door" ) 
	{
		return
	}

	Perk_KnockExpert_OnUsedExtraCharge( player, weapon )
}

void function Perk_KnockExpert_OnWeaponIsCharging_Thread( entity player, entity weapon )
{
	EndSignal( player, "OnDeath", "OnDestroy", "BleedOut_OnStartDying" )
	Assert ( IsNewThread(), "Must be started as a new thread." )

	while( IsValid( weapon ) )
	{
		if( !weapon.IsWeaponCharging() )
		{
			Perk_KnockExpert_OnUsedExtraCharge( player, weapon )
			return
		}

		WaitFrame()
	}
}

void function Perk_KnockExpert_OnUsedOffhandAttack( entity player, entity weapon )
{

		if ( !InPrediction() )
			return


	if( !IsValid( player ) || !IsValid( weapon ) )
		return
	if ( weapon.GetWeaponClassName() != "mp_ability_phase_door" )
		return

	if ( !weapon.HasMod( PERK_KNOCK_EXPERT_EXTRA_CHARGE_MOD ) && !weapon.HasMod( PERK_KNOCK_EXPERT_EXTRA_CHARGE_MOD_2 )  )
		return

	Perk_KnockExpert_OnUsedExtraCharge( player, weapon )
}

void function Perk_KnockExpert_OnGrappleAttached( entity player, entity hitent, vector hitpos, vector hitNormal )
{
	if( !IsValid( player ) )
		return

	entity tacticalWeapon = KnockExpert_GetPerkAbilityWeapon( player )

	if( !IsValid( tacticalWeapon ) )
		return

	if ( !tacticalWeapon.HasMod( PERK_KNOCK_EXPERT_EXTRA_CHARGE_MOD ) && !tacticalWeapon.HasMod( PERK_KNOCK_EXPERT_EXTRA_CHARGE_MOD_2 )  )
		return

	Perk_KnockExpert_OnUsedExtraCharge( player, tacticalWeapon )
}

void function Perk_KnockExpert_OnUsedExtraCharge( entity player, entity weapon )
{
		Signal( player, "Signal_Perk_KnockExpert_ExtraChargeFired" )
}




















































































































































































































































































entity function KnockExpert_GetPerkAbilityWeapon( entity player )
{
	entity weapon = player.GetOffhandWeapon( eOffhandInv.TACTICAL )

	if( player.HasPassive( ePassives.PAS_OCTANE ) )
		weapon = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )

	return weapon
}



void function Perk_KnockExpert_OnStatusEnabled_ExtraCharge( entity player, int statusEffect, bool actuallyChanged )
{
	if( !Perk_KnockExpert_IsEnabled() )
		return

	if ( player != GetLocalViewPlayer() )
		return

	AnnouncementMessageRight( player, Localize( "#SKIRMISHER_KNOCK_EXPERT_GAINED_CHARGE_HINT") , "Skirmisher Knock Expert Hint", <1, 1, 1>, $"", 3 )


	Perk_KnockExpert_CreateRui( player )
}

void function Perk_KnockExpert_OnStatusDisabled_ExtraCharge( entity player, int statusEffect, bool actuallyChanged )
{
	if( !Perk_KnockExpert_IsEnabled() )
		return

	if ( player != GetLocalViewPlayer() )
		return

	Perk_KnockExpert_DestroyRui( player )
}

void function Perk_KnockExpert_CreateRui( entity player )
{
	if ( file.knockExpertRui != null )
		return

	file.knockExpertRui = CreateCockpitRui( $"ui/buffs_hud.rpak" )
	RuiSetFloat( file.knockExpertRui, "buff0StartTime", Time() )
	RuiSetFloat( file.knockExpertRui, "buff0EffectDuration", tuning.extraTacDuration )
	RuiSetAsset( file.knockExpertRui, "buff0Icon", $"rui/hud/gametype_icons/survival/classes_perks/perk_skirmisher_tactical_impact" )
	RuiSetFloat2( file.knockExpertRui, "buff0IconScale", < 0.5, 0.5, 1.0 > )
}

void function Perk_KnockExpert_DestroyRui( entity player )
{
	if ( file.knockExpertRui != null )
	{
		RuiDestroyIfAlive( file.knockExpertRui )
		file.knockExpertRui = null
	}
}

void function ServerToClient_KnockExpert_UpdateRui( )
{
	if ( file.knockExpertRui != null )
		RuiSetFloat( file.knockExpertRui, "buff0StartTime", Time() )

	ServerCallback_UpdateOffhandRuis()
}


















































































































































































































