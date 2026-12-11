
global function ShPassiveAugmentInfiniteFrag_Init
global function Augment_InfiniteFrag_AmmoUsage


global function ServerToClient_InfiniteFrag_MessageGotFrag


const string INF_FRAG_AMP_REF = "augment_infinite_frag"
const string FRAG_GRENADE_REF = "mp_weapon_frag_grenade"
const string THERMITE_GRENADE_REF = "mp_weapon_thermite_grenade"
const string ARCSTAR_GRENADE_REF = "mp_weapon_grenade_emp"

const string REV_SHELL_REF = "mp_weapon_grenade_rev_shell"


const string NETVAR_INF_FRAGS_ON_COOLDOWN = "inf_frags_on_cooldown"
const string NETVAR_INF_THERMITES_ON_COOLDOWN = "inf_thermites_on_cooldown"
const string NETVAR_INF_ARCSTARS_ON_COOLDOWN = "inf_arcstars_on_cooldown"

const string NETVAR_INF_REV_SHELLS_ON_COOLDOWN = "inf_rev_shells_on_cooldown"


enum eOrdnanceType {
	FRAG_GRENADE = 0,
	THERMITE_GRENADE,
	ARCSTAR_GRENADE,

	REV_SHELL,


	_COUNT
}

struct {
	bool initialized = false



} file

struct
{
	float cooldownTime = 3.0
	int maxGrenadesOnCooldown = 2
	bool hasFrags = true
	bool hasThermites = true
	bool hasArcStars = true

	bool hasRevShells = true

	bool lockInventory = false
	bool fuseAdditionalGrenade = true
	bool grantInitialGrenade = true
	bool unequipRemoveGrenades = false
	bool overflowDropOnGround = false
} tuning

void function ShPassiveAugmentInfiniteFrag_Init()
{
	if ( file.initialized )
		return

	
	
	

	RegisterTuningStruct( "tuning", "augment_inf_frag_" )

	AddCallback_OnPassiveChanged( ePassives.PAS_AUGMENT_INFINITE_FRAG, Augment_InfiniteFrag_OnPassiveChanged )
	Remote_RegisterClientFunction( "ServerToClient_InfiniteFrag_MessageGotFrag", "int", 0, eOrdnanceType._COUNT )

	if ( tuning.hasFrags )
	{
		RegisterNetworkedVariable( NETVAR_INF_FRAGS_ON_COOLDOWN, SNDC_PLAYER_EXCLUSIVE, SNVT_INT, 0 )
	}
	if ( tuning.hasThermites )
	{
		RegisterNetworkedVariable( NETVAR_INF_THERMITES_ON_COOLDOWN, SNDC_PLAYER_EXCLUSIVE, SNVT_INT, 0 )
	}
	if ( tuning.hasArcStars )
	{
		RegisterNetworkedVariable( NETVAR_INF_ARCSTARS_ON_COOLDOWN, SNDC_PLAYER_EXCLUSIVE, SNVT_INT, 0 )
	}

	if ( tuning.hasRevShells && IsRevShellEnabled() )
	{
		RegisterNetworkedVariable( NETVAR_INF_REV_SHELLS_ON_COOLDOWN, SNDC_PLAYER_EXCLUSIVE, SNVT_INT, 0 )
	}








	file.initialized = true
}

bool function Augment_InfiniteFrag_IsDisabled()
{
	return SURVIVAL_Loot_IsRefDisabled( INF_FRAG_AMP_REF )
}

void function Augment_InfiniteFrag_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( !IsValid( player ) )
		return

	if ( didHave )
	{






















	}

	if ( nowHas )
	{

















































































	}


		UpdateDpadHud( player )

}

int function Augment_InfiniteFrag_AmmoUsage( entity player, entity weapon )
{
	if ( Augment_InfiniteFrag_IsDisabled() )
		return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )

	if ( !player.HasPassive( ePassives.PAS_AUGMENT_INFINITE_FRAG ) )
		return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )

	if ( player.GetPlayerNetInt( NETVAR_INF_FRAGS_ON_COOLDOWN ) >= Augment_InfiniteFrag_GrenadesOnCooldown( player ) )
		return weapon.GetWeaponSettingInt( eWeaponVar.ammo_per_shot )

	return 0
}

int function Augment_InfiniteFrag_GrenadesToGive( entity player )
{
	
	return 1
}

int function Augment_InfiniteFrag_InitialGrenadesToGive( entity player )
{
	return tuning.fuseAdditionalGrenade && PlayerHasPassive( player, ePassives.PAS_FUSE ) ? tuning.maxGrenadesOnCooldown + 1 : tuning.maxGrenadesOnCooldown
}

int function Augment_InfiniteFrag_GrenadesOnCooldown( entity player )
{
	return tuning.fuseAdditionalGrenade && PlayerHasPassive( player, ePassives.PAS_FUSE ) ? tuning.maxGrenadesOnCooldown + 1 : tuning.maxGrenadesOnCooldown
}





































































































































































































const string MESSAGE_SOUND = "UI_InGame_Crafting_Extractor_Collect_Squad"
void function ServerToClient_InfiniteFrag_MessageGotFrag( int ordnanceType )
{
	LootData data
	switch ( ordnanceType )
	{
		case eOrdnanceType.FRAG_GRENADE:
			Assert( SURVIVAL_Loot_IsRefValid( FRAG_GRENADE_REF ), "The frag name must be valid. Something sus going on" )
			data = SURVIVAL_Loot_GetLootDataByRef( FRAG_GRENADE_REF )
			break
		case eOrdnanceType.ARCSTAR_GRENADE:
			Assert( SURVIVAL_Loot_IsRefValid( ARCSTAR_GRENADE_REF ), "The arc star name must be valid. Something sus going on" )
			data = SURVIVAL_Loot_GetLootDataByRef( ARCSTAR_GRENADE_REF )
			break
		case eOrdnanceType.THERMITE_GRENADE:
			Assert( SURVIVAL_Loot_IsRefValid( THERMITE_GRENADE_REF ), "The thermite name must be valid. Something sus going on" )
			data = SURVIVAL_Loot_GetLootDataByRef( THERMITE_GRENADE_REF )
			break

		case eOrdnanceType.REV_SHELL:
			if ( IsRevShellEnabled() )
			{
				Assert( SURVIVAL_Loot_IsRefValid( REV_SHELL_REF ), "The rev shell name must be valid. Something sus going on" )
				data = SURVIVAL_Loot_GetLootDataByRef( REV_SHELL_REF )
			}
			break

		default:
			Assert( false, "ServerToClient_InfiniteFrag_MessageGotFrag: invalid ordnance type" )
			return
	}

	AnnouncementMessageRight( GetLocalViewPlayer(), Localize( "#SURVIVAL_BATTERY_PRINTER_BATTERY_GRANTED", data.hudIcon ), "", <214, 214, 214>, $"", 2.5, MESSAGE_SOUND )
}


      