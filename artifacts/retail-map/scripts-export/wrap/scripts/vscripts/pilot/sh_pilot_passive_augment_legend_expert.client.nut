
global function ShPassiveAugmentLegendExpert_Init
global function Augment_LegendExpert_ShouldTacRefreshOnKnock

struct
{
	bool shouldTacRefreshOnKnock	= false
} tuning

struct
{
	bool hasCheckedEnabled = false
} file

void function ShPassiveAugmentLegendExpert_Init()
{
	RegisterTuningStruct( "tuning", "augment_legend_expert_" )

		AddCallback_OnPassiveChanged( ePassives.PAS_AUGMENT_LEGEND_EXPERT, Augment_LegendExpert_OnPassiveChanged )

}

bool function Augment_LegendExpert_ShouldTacRefreshOnKnock( entity player )
{
	if ( !IsValid( player ) )
		return false

	return player.HasPassive( ePassives.PAS_AUGMENT_LEGEND_EXPERT ) && tuning.shouldTacRefreshOnKnock
}


void function Augment_LegendExpert_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	entity tacticalAbility = player.GetOffhandWeapon( eOffhandInv.TACTICAL )
	entity ultimateAbility = player.GetOffhandWeapon( eOffhandInv.ULTIMATE )

	bool playTacAnim
	bool playUltAnim


		entity localPlayer = GetLocalViewPlayer()


	if ( IsValid( tacticalAbility ) )
	{
		string tacName = tacticalAbility.GetWeaponClassName()

		array<string> possibleTacMods = GetWeaponMods_Global( tacName )
		Assert( possibleTacMods.contains( "survival_armor_cooldown_v2_mod" ), "Tactical Ability (" + tacName + ") is missing mod 'survival_armor_cooldown_v2_mod' required by armor loot!" )

		if ( didHave )
		{




			playTacAnim = false
		}
		if ( nowHas )
		{




			playTacAnim = true
		}


			if ( player == localPlayer )
			{
				var tacRui = null

				switch ( tacName )
				{
					case VANTAGE_LAUNCH_WEAPON_CLASSNAME:
						tacRui = GetVantageTacticalRui()
						break
					case STIM_WEAPON_NAME:
						tacRui = GetOctaneStimSurgeTacticalRui()
						break
					default:
						tacRui = GetTacticalRui()
				}

				ReducedCooldowns_Augments_UpdateHUDAnimationForTac( playTacAnim, tacRui )
			}

	}

	if ( IsValid( ultimateAbility ) )
	{
		string ultName = ultimateAbility.GetWeaponClassName()

		array<string> possibleUltMods = GetWeaponMods_Global( ultName )
		Assert( possibleUltMods.contains( "survival_armor_cooldown_v2_mod" ), "Ultimate Ability (" + ultName + ") is missing mod 'survival_armor_cooldown_v2_mod' required by armor loot!" )

		if ( didHave )
		{




			playUltAnim = false
		}

		if ( nowHas )
		{




			playUltAnim = true
		}


			if ( player == localPlayer )
			{
				ReducedCooldowns_Augments_UpdateHUDAnimationForUlt( playUltAnim )
			}

		
	}
}













































      