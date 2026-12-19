global function ShPassiveAugmentHealOverflow_Init
global function Augment_HealOverflow_UpdateConsumableUse
global function Augment_HealOverflow_HealOverTime
global function Augment_HealOverflow_GetShieldOverflowToHealAmount
global function Augment_HealOverflow_GetHealOverflowToShieldAmount

const float SMALL_HEAL_REGEN_AMOUNT = 25.0

struct
{
	bool healOverTime = true
	bool healOverTimeCapped = false
	float healOverFlowToShieldMultiplier = 0.5
	float shieldOverFlowToHealMultiplier = 0.5
	float maxHealAmount = 50
	float maxShieldAmount = 50
	float timeToRegenHealthPip = 4.5
	float timeToRegenShieldPip = 4.5
} tuning

struct
{




} file

void function ShPassiveAugmentHealOverflow_Init()
{
	RegisterTuningStruct( "tuning", "augment_heal_overflow_" )

	AddCallback_OnPassiveChanged( ePassives.PAS_AUGMENT_HEAL_OVERFLOW, Augment_HealOverflow_OnPassiveChanged )




}

void function Augment_HealOverflow_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !IsValid( player ) )
		return

	if ( didHave )
	{




	}
}

void function Augment_HealOverflow_UpdateConsumableUse( entity player, ConsumableInfo info, float healthGainAmount, float shieldGainAmount )
{
	if ( !IsValid( player ) )
		return

	if ( !PlayerHasPassive( player, ePassives.PAS_AUGMENT_HEAL_OVERFLOW ) )
		return
















}







































































float function Augment_HealOverflow_GetShieldOverflowToHealAmount( ConsumableInfo info )
{
	if ( Augment_HealOverflow_HealOverTime() )
		return 0.0

	float shieldAmount = min( float( info.shieldAmount ), tuning.maxShieldAmount )
	return shieldAmount * tuning.shieldOverFlowToHealMultiplier
}

float function Augment_HealOverflow_GetHealOverflowToShieldAmount( ConsumableInfo info )
{
	if ( Augment_HealOverflow_HealOverTime() )
		return 0.0

	float healAmount = min( float( info.healAmount ), tuning.maxHealAmount )
	return healAmount * tuning.healOverFlowToShieldMultiplier
}

bool function Augment_HealOverflow_HealOverTime()
{
	return tuning.healOverTime
}
