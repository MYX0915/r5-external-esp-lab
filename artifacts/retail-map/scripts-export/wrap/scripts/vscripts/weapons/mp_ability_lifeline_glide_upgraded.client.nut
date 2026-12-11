global function UpgradedGlide_Init

global const string LIFELINE_UPGRADE_PAS_GLIDE_DURATION = "glide_extra_fuel"
global const string LIFELINE_UPGRADE_PAS_GLIDE_EXTRA_THRUSTER = "glide_extra_thruster"
global const string LIFELINE_UPGRADE_PAS_GLIDE_HANDLING = "glide_better_handling"

void function UpgradedGlide_Init()
{
	AddCallback_OnPassiveChanged( ePassives.PAS_MORE_GLIDE_DURATION, BoostedGlide_OnPassiveChanged )
	AddCallback_OnPassiveChanged( ePassives.PAS_GLIDE_EXTRA_THRUSTER, ExtraThrusterGlide_OnPassiveChanged )
	AddCallback_OnPassiveChanged( ePassives.PAS_GLIDE_BOOSTED_HANDLING, BoostedHandlingGlide_OnPassiveChanged )
}

void function BoostedGlide_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{




















}

void function ExtraThrusterGlide_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{












}

void function BoostedHandlingGlide_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{












}