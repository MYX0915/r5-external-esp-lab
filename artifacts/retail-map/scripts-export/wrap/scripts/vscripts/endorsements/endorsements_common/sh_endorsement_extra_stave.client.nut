







global function Endorsement_ExtraStave_Init






const string PVAR_EXTRA_STAVE_COUNT	= "endorsement_extra_beamstick_stave_count"

struct
{



} file

void function Endorsement_ExtraStave_Init()
{

		AddCallback_OnPassiveChanged( ePassives.PAS_ENDORSEMENT_EXTRA_BEAMSTICK_STAVE, Endorsement_ExtraBeamstickStave_OnPassiveChanged )




}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________CallbackHandling___________________(){}
#endif

void function Endorsement_ExtraBeamstickStave_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !IsValidPlayer( player ) )
		return

	if ( nowHas )
	{





	}
	else
	{



	}
}

#if INTELLIJ_OUTLINE_SECTION_MARKER
void function _____________Getters___________________(){}
#endif






