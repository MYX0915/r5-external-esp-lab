





















global function MatchModifiers_Common_Init






























#if DEV







#endif

global enum eMatchModifier
{
	NONE,
	COMBO,
	GIVE_PASSIVES,
	GIVE_EQUIPMENT,
	GIVE_PLAYER_MODS,
	GIVE_WEAPON_MODS,
	REPLACE_WEAPON,
	CROUCH_CLOAK,
	SHRINK_SERUM,
	UPGRADE_WEAPON,
	FEATHER_SERUM,

	HAUNT,















}

global enum eMatchModifierTrigger
{
	ACTIVATE_IMMEDIATELY_ON_DIRECTOR_SELECT,
	ON_DIRECTOR_SELECT,
	ON_LOOT_FINALIZED,
	ON_PLAYER_RESPAWNED,
	ON_PLAYER_RESPAWNED_POST_LOADOUT,
	ON_PLAYER_KILLED,
	ON_PLAYER_START_BLEEDOUT,
}


global struct MatchModifierActivationParams
{
	int    trigger
	entity sourceEnt
	entity targetEnt
}

struct {




}file

struct {



} tuning


void function MatchModifiers_Common_Init()
{
	
#if DEV
		MatchModifier_Register_Template()
#endif
	MatchModifier_Register_Combo()
	MatchModifier_Register_GivePassives()
	MatchModifier_Register_GiveEquipment()
	MatchModifier_Register_GivePlayerMods()
	MatchModifier_Register_GiveWeaponMods()

	MatchModifier_Register_ReplaceWeapon()
	MatchModifier_Register_CrouchCloak()
	MatchModifier_Register_ShrinkSerum()
	MatchModifier_Register_UpgradeWeapon()
	MatchModifier_Register_FeatherSerum()


	MatchModifier_Register_Haunt()


















		ShPassiveAugmentInfiniteFrag_Init()
		ShPassiveAugmentInfiniteAmmo_Init()



		Endorsement_FastSlide_Init()
		Endorsement_Pilot_Init()
		Endorsement_SpeedBoost_Init()
		Endorsement_SelfDestruct_Init()












	RegisterTuningStruct( "tuning", "match_modifiers_" )
}

































































































































































































































































































































#if DEV

















































#endif
      