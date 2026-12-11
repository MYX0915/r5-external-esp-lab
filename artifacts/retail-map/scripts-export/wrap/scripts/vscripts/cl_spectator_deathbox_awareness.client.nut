
global function ServerToSpectator_Deathbox_ItemGrabbed
global function Cl_SpectatorDeathboxAwareness_Init

const vector DEFAULT_ANNOUNCEMENT_COLOR = < 214, 214, 214 >
const float ANNOUNCEMENT_DURATION = 1.0
const vector DEFAULT_ANNOUNCEMENT_OVERRIDE_COLOR = <-1, -1, -1>

struct
{
	float scaleFactor = 1.5
} tuning

void function Cl_SpectatorDeathboxAwareness_Init()
{
	RegisterTuningStruct( "tuning", "observer_deathBoxLootUI_" )
}

void function ServerToSpectator_Deathbox_ItemGrabbed( int lootFlavorIndex, int amount, entity viewPlayer, bool isDropping )
{
	if ( !GetCurrentPlaylistVarBool( "observer_displayDeathboxLootUI", true ) )
		return

	entity clientPlayer = GetLocalClientPlayer()
	if ( !clientPlayer.IsObserver() || clientPlayer.GetTeam() != TEAM_SPECTATOR )
		return

	Assert( lootFlavorIndex >= 0, "Item grabbed from deathbox had negative index " + lootFlavorIndex )
	LootData lootFlavor = SURVIVAL_Loot_GetLootDataByIndex( lootFlavorIndex )

	switch ( lootFlavor.lootType )
	{
		case eLootType.AMMO:
		case eLootType.HEALTH:
			AnnounceTookAmmoOrHealth( lootFlavor, amount, isDropping )
			break
		case eLootType.ARMOR:
			AnnounceTookShieldSwap( lootFlavor, viewPlayer, isDropping )
			break
		default:
			AnnounceTookDefaultLoot( lootFlavor, isDropping )
			break
	}
}

void function AnnounceTookAmmoOrHealth( LootData lootFlavor, int amount, bool isDropping )
{
	entity player = GetLocalClientPlayer()
	string text = Localize( isDropping ? "#SPECTATOR_DEATHBOX_DROP_AMMO_OR_HEALTH" : "#SPECTATOR_DEATHBOX_TOOK_AMMO_OR_HEALTH", " %$" + lootFlavor.hudIcon + "% ", amount )
	AnnouncementMessageRight( player, text, "", DEFAULT_ANNOUNCEMENT_COLOR, $"", ANNOUNCEMENT_DURATION, lootFlavor.pickupSound_1p, DEFAULT_ANNOUNCEMENT_OVERRIDE_COLOR, tuning.scaleFactor )
}

void function AnnounceTookShieldSwap( LootData lootFlavor, entity viewPlayer, bool isDropping )
{
	entity player = GetLocalClientPlayer()
	string text = Localize( isDropping ? "#SPECTATOR_DEATHBOX_DROP_SHIELDS" : "#SPECTATOR_DEATHBOX_TOOK_SHIELDS", " %$" + lootFlavor.hudIcon + "% ", EvolvingArmor_GetCharacterShieldHealthMaxForArmorTier( viewPlayer, lootFlavor.tier ) )
	vector color = GetKeyColor( COLORID_HUD_LOOT_TIER0, lootFlavor.tier )
	AnnouncementMessageRight( player, text, "", color, $"", ANNOUNCEMENT_DURATION, lootFlavor.pickupSound_1p, DEFAULT_ANNOUNCEMENT_OVERRIDE_COLOR, tuning.scaleFactor )
}

void function AnnounceTookDefaultLoot( LootData lootFlavor, bool isDropping )
{
	entity player = GetLocalClientPlayer()
	string text = Localize( isDropping ? "#SPECTATOR_DEATHBOX_DROP_WEAPON" : "#SPECTATOR_DEATHBOX_TOOK_WEAPON", " %$" + lootFlavor.hudIcon + "% ", Localize( lootFlavor.pickupString ) )
	vector color = GetKeyColor( COLORID_HUD_LOOT_TIER0, lootFlavor.tier )
	AnnouncementMessageRight( player, text, "", color, $"", ANNOUNCEMENT_DURATION, lootFlavor.pickupSound_1p, DEFAULT_ANNOUNCEMENT_OVERRIDE_COLOR, tuning.scaleFactor )
}

