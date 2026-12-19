




global function Endorsement_InfiniteSelfRes_Init




const string SIG_SELFRES_GRANT_THREAD = "InfiniteSelfRes_GrantThread"

struct
{
	float cooldown = 20.0
} tuning

struct {
	EntitySet playersHaveWildCard
} file

void function Endorsement_InfiniteSelfRes_Init()
{
	RegisterTuningStruct( "tuning", "endorsement_infiniteselfres_" )
	AddCallback_OnPassiveChanged( ePassives.PAS_INFINITE_SELF_REVIVE, Endorsement_InfiniteSelfRes_PassiveChanged )







	RegisterSignal( SIG_SELFRES_GRANT_THREAD )
}

void function Endorsement_InfiniteSelfRes_PassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !IsValidPlayer( player ) )
		return

	Signal( player, SIG_SELFRES_GRANT_THREAD )

	if ( nowHas )
	{











	}
	else if ( didHave )
	{






	}
}







































































































