global function Endorsement_SquadHeal_Init

void function Endorsement_SquadHeal_Init()
{

		AddCallback_OnPassiveChanged( ePassives.PAS_HEAL_RADIUS, Endorsement_SquadHeal_PassiveChanged )

}


void function Endorsement_SquadHeal_PassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	
	
}



