

global function EventPass_Init
global function GetActiveEventPass
global function IsActiveEventPass
global function GetEventPassForActiveEvent
global function EventPass_GetPassLevel
global function EventPass_GetPassLevelForXP
global function EventPass_GetTotalPassXPForLevel
global function EventPass_GetCurrentLevelProgress
global function EventPass_GetProgressForLevel
global function EventPass_GetEarnedCurrencyForLevel
global function EventPass_GetMaxCurrencyForLevel
global function EventPass_IsPremiumTierUnlocked 
global function EventPass_GetCurrency
global function EventPass_GetLinkedChallengeCollection
global function EventPass_GetLinkedChallenges
global function EventPass_GetEffectiveCurrencyTotal
global function EventPass_GetMaxLevelIndex
global function EventPass_GetQuantityForLevel
























































global struct EventPassData
{
	ItemFlavor ornull pass = null
	ItemFlavor ornull linkedChallenges = null
	ItemFlavor ornull currency = null





}





struct FileStruct_LifetimeLevel
{
	table<ItemFlavor, EventPassData> eventPassesMap
}


FileStruct_LifetimeLevel fileLevel 









void function EventPass_Init()
{









	AddCallback_OnItemFlavorRegistered( eItemType.calevent_event_pass, void function( ItemFlavor eventPassEvent ) {
		asset eventPassAsset = GetGlobalSettingsAsset( ItemFlavor_GetAsset( eventPassEvent ), "eventPassFlav" )
		if ( eventPassAsset == $"" )
			return

		ItemFlavor ornull passOrNull = RegisterItemFlavorFromSettingsAsset( eventPassAsset )
		if ( passOrNull == null )
		{
			Warning( "Event Pass '%s' refers to bad battlepass asset: %s", string( ItemFlavor_GetAsset( eventPassEvent ) ), string( eventPassAsset ) )
			return
		}

		ItemFlavor pass = expect ItemFlavor( passOrNull )
		Assert( ItemFlavor_GetType( pass ) == eItemType.battlepass, "Event Pass eventPassFlav must reference a battlepass item flavor." )
		Assert( BattlePass_GetType( pass ) == ePassType.EVENT, "Event Pass eventPassFlav must be pass type EVENT." )
		Assert( !(eventPassEvent in fileLevel.eventPassesMap), format( "Event pass event %s already has a registered pass flavor", string( ItemFlavor_GetAsset( eventPassEvent ) ) ) )

		EventPassData eventPassData
		eventPassData.pass = pass

		
		
		asset xpPurchaseAsset = GetGlobalSettingsAsset( ItemFlavor_GetAsset( pass ), "xpPurchaseFlav" )
		if ( xpPurchaseAsset != $"" )
			RegisterItemFlavorFromSettingsAsset( xpPurchaseAsset )

		
		ItemFlavor ornull linkedChallenges = PlayerPass_GetLinkedChallengeCollection( pass )
		if ( linkedChallenges != null )
		{
			expect ItemFlavor( linkedChallenges )
			Assert( ItemFlavor_GetType( linkedChallenges ) == eItemType.challenge_collection, "Event Pass linked challenges must be a challenge collection." )
			eventPassData.linkedChallenges = linkedChallenges
		}

		
		
		
		RegisterReferencedItemFlavorsFromArray( pass, "challengeTiles", "challengeTile" )

		asset eventPassCurrencyAsset = GetGlobalSettingsAsset( ItemFlavor_GetAsset( eventPassEvent ), "eventPassCurrencyFlav" )
		if ( eventPassCurrencyAsset == $"" )
			return

		eventPassData.currency = RegisterItemFlavorFromSettingsAsset( eventPassCurrencyAsset )






























		fileLevel.eventPassesMap[eventPassEvent] <- eventPassData
	} )










}










































ItemFlavor ornull function GetActiveEventPass( int t )
{
	Assert( IsItemFlavorRegistrationFinished() )
	ItemFlavor ornull activeEventPass = null
	foreach ( ItemFlavor event, EventPassData eventPassData in fileLevel.eventPassesMap )
	{
		if ( !CalEvent_IsActive( event, t ) )
			continue

		Assert( activeEventPass == null, format( "Multiple event passes are active!! (%s, %s)", string( ItemFlavor_GetAsset( expect ItemFlavor( activeEventPass ) ) ), string( ItemFlavor_GetAsset( event ) ) ) )
		activeEventPass = event
	}

	return activeEventPass
}

bool function IsActiveEventPass( ItemFlavor flav )
{
	ItemFlavor ornull activeEventPassCalevent = GetActiveEventPass( GetUnixTimestamp() )
	if ( activeEventPassCalevent == null )
	{
		Warning( "There is no active event pass calevent with given timestamp: %d", GetUnixTimestamp() )
		return false
	}

	ItemFlavor ornull activeEventPass = GetEventPassForActiveEvent( expect ItemFlavor( activeEventPassCalevent ) ) 
	if ( activeEventPass == null )
	{
		return false
	}

	if ( flav.guid == ( expect ItemFlavor( activeEventPass ) ).guid )
	{
		return true
	}

	return false
}

ItemFlavor ornull function GetEventPassForActiveEvent( ItemFlavor ornull activeEvent )
{
	if ( activeEvent == null )
		return null

	expect ItemFlavor( activeEvent )

	Assert( ItemFlavor_GetType( activeEvent ) == eItemType.calevent_event_pass )
	if ( activeEvent in fileLevel.eventPassesMap )
		return fileLevel.eventPassesMap[activeEvent].pass

	return null
}

ItemFlavor ornull function EventPass_GetCurrency( ItemFlavor ornull activeEvent )
{
	if ( activeEvent == null )
		return null

	expect ItemFlavor( activeEvent )

	Assert( ItemFlavor_GetType( activeEvent ) == eItemType.calevent_event_pass )
	if ( activeEvent in fileLevel.eventPassesMap )
		return fileLevel.eventPassesMap[activeEvent].currency

	return null
}

ItemFlavor ornull function EventPass_GetLinkedChallengeCollection( ItemFlavor ornull activeEvent )
{
	if ( activeEvent == null )
		return null

	expect ItemFlavor( activeEvent )

	Assert( ItemFlavor_GetType( activeEvent ) == eItemType.calevent_event_pass )
	if ( activeEvent in fileLevel.eventPassesMap )
		return fileLevel.eventPassesMap[activeEvent].linkedChallenges

	return null
}


array<ItemFlavor> function EventPass_GetLinkedChallenges()
{
	array<ItemFlavor> challenges = []

	ItemFlavor ornull activeEventPassEvent = GetActiveEventPass( GetUnixTimestamp() )
	if ( activeEventPassEvent == null )
		return challenges

	ItemFlavor ornull linkedCollectionFlav = EventPass_GetLinkedChallengeCollection( expect ItemFlavor( activeEventPassEvent ) )
	if ( linkedCollectionFlav == null )
		return challenges

	ChallengeCollection linkedCollection = ChallengeCollection_GetByGUID( ( expect ItemFlavor( linkedCollectionFlav ) ).guid )
	foreach ( ChallengeSet challengeSet in linkedCollection.challengeSets )
		challenges.extend( challengeSet.challenges )

	return challenges
}

int function EventPass_GetEffectiveCurrencyTotal( entity player, ItemFlavor pass )
{
	int totalCurrency = EventShopStats_GetCurrencyTotal( player )

#if DEV
		if ( DEV_ShouldIgnorePersistence() )
			return totalCurrency
#endif

	ItemFlavor xpPurchaseFlav = BattlePass_GetXPPurchaseFlav( pass )



		int purchasedLevels = GRX_GetConsumableCount( ItemFlavor_GetGRXIndex( xpPurchaseFlav ) )

	totalCurrency += purchasedLevels * EventPass_GetMaxCurrencyForLevel( pass, 0 )

	return totalCurrency
}

int function EventPass_GetPassLevel( entity player, ItemFlavor pass )
{
	Assert( BattlePass_GetType( pass ) == ePassType.EVENT, "EventPass_GetPassLevel should only be called with event passes." )
	Assert( GetGlobalSettingsAsset( ItemFlavor_GetAsset( pass ), "xpPurchaseFlav" ) != $"", format( "Event pass '%s' is missing required xpPurchaseFlav field.", string( ItemFlavor_GetAsset( pass ) ) ) )

	int totalCurrency = EventPass_GetEffectiveCurrencyTotal( player, pass )

	int maxLevelIndex = EventPass_GetMaxLevelIndex( pass )

	int level = 0
	int cumulativeCurrency = 0
	while ( level < maxLevelIndex )
	{
		int currencyForLevel = EventPass_GetMaxCurrencyForLevel( pass, level )
		if ( cumulativeCurrency + currencyForLevel > totalCurrency )
			break

		cumulativeCurrency += currencyForLevel
		level++
	}

	return level
}

int function EventPass_GetPassLevelForXP( ItemFlavor pass, int xp )
{
	Assert( BattlePass_GetType( pass ) == ePassType.EVENT, "EventPass_GetPassLevelForXP should only be called with event passes." )

	
	int maxLevelIndex = EventPass_GetMaxLevelIndex( pass )
	int level = 0
	for ( int lvl = 0; lvl < maxLevelIndex; lvl++ )
	{
		if ( EventPass_GetTotalPassXPForLevel( pass, lvl ) > xp )
			break
		level = lvl + 1
	}

	return level
}

int function EventPass_GetTotalPassXPForLevel( ItemFlavor pass, int goalLevel )
{
	Assert( BattlePass_GetType( pass ) == ePassType.EVENT, "EventPass_GetTotalPassXPForLevel should only be called with event passes." )

	if ( goalLevel < 0 )
		return 0

	int clampedGoalLevel = minint( goalLevel, EventPass_GetMaxLevelIndex( pass ) )

	int total = 0
	for ( int level = 0; level <= clampedGoalLevel; level++ )
	{
		total += EventPass_GetMaxCurrencyForLevel( pass, level )
	}

	return total
}

bool function EventPass_IsPremiumTierUnlocked( entity player, ItemFlavor battlePassFlav )
{	
	Assert( BattlePass_GetType( battlePassFlav ) == ePassType.EVENT )
	Assert( ItemFlavor_GetGRXMode( battlePassFlav ) != eItemFlavorGRXMode.NONE, "Event pass premium ownership check requires a GRX-registered battlepass flavor." )

	string grxRef = ItemFlavor_GetGRXAlias( battlePassFlav )
	Assert( grxRef != "", "Event pass battlepass is missing grxRef." )
	Assert( IsValidGRXRef( grxRef ), format( "Event pass battlepass grxRef '%s' is not registered.", grxRef ) )

	ItemFlavor grxRefFlav = GetItemFlavorByGRXRef( grxRef )
	Assert( ItemFlavor_GetGUID( grxRefFlav ) == ItemFlavor_GetGUID( battlePassFlav ), "Event pass premium ownership assumption violated: grxRef must resolve to the same battlepass flavor." )

	bool passUnlocked = GRX_IsItemOwnedByPlayer_AllowOutOfDateData( battlePassFlav, player ) 
	return passUnlocked
}

float function EventPass_GetCurrentLevelProgress( entity player, ItemFlavor pass )
{
	Assert( BattlePass_GetType( pass ) == ePassType.EVENT, "EventPass_GetCurrentLevelProgress should only be called with event passes." )
	return EventPass_GetProgressForLevel( player, pass, EventPass_GetPassLevel( player, pass ) )
}

float function EventPass_GetProgressForLevel( entity player, ItemFlavor pass, int level )
{
	Assert( BattlePass_GetType( pass ) == ePassType.EVENT, "EventPass_GetProgressForLevel should only be called with event passes." )
	return float( EventPass_GetEarnedCurrencyForLevel( player, pass, level ) ) / float( EventPass_GetMaxCurrencyForLevel( pass, level ) )
}

int function EventPass_GetEarnedCurrencyForLevel( entity player, ItemFlavor pass, int level )
{
	Assert( BattlePass_GetType( pass ) == ePassType.EVENT, "EventPass_GetEarnedCurrencyForLevel should only be called with event passes." )
	int totalCurrency = EventPass_GetEffectiveCurrencyTotal( player, pass )
	int currencyForPreviousLevels = EventPass_GetTotalPassXPForLevel( pass, level - 1 )
	return totalCurrency - currencyForPreviousLevels
}

int function EventPass_GetMaxCurrencyForLevel( ItemFlavor pass, int level )
{
	Assert( BattlePass_GetType( pass ) == ePassType.EVENT, "EventPass_GetMaxCurrencyForLevel should only be called with event passes." )

	var scheduleDT = BattlePassV2_GetScheduleDatatable( pass )
	int numRows = GetDataTableRowCount( scheduleDT )
	int levelIndexCol = GetDataTableColumnByName( scheduleDT, "levelIndex" )
	int xpPerLevelCol = GetDataTableColumnByName( scheduleDT, "xpPerLevel" )

	for ( int rowIndex = 0; rowIndex < numRows; rowIndex++ )
	{
		if ( GetDataTableInt( scheduleDT, rowIndex, levelIndexCol ) != level )
			continue

		int xpPerLevel = GetDataTableInt( scheduleDT, rowIndex, xpPerLevelCol )
		if ( xpPerLevel > 0 )
			return xpPerLevel
	}

	Assert( false, format( "EventPass_GetMaxCurrencyForLevel: no xpPerLevel found for level %d on pass %s", level, ItemFlavor_GetAssetString( pass ) ) )
	return EVENT_PASS_XP_DIVISOR
}

int function EventPass_GetMaxLevelIndex( ItemFlavor pass )
{
	var scheduleDT = BattlePassV2_GetScheduleDatatable( pass )
	int numRows = GetDataTableRowCount( scheduleDT )
	return GetDataTableInt( scheduleDT, numRows - 1, GetDataTableColumnByName( scheduleDT, "levelIndex" ) )
}

int function EventPass_GetQuantityForLevel( ItemFlavor pass, int level, bool isPremium )
{
	var scheduleDT = BattlePassV2_GetScheduleDatatable( pass )

	int numRows = GetDataTableRowCount( scheduleDT )

	int levelIndexCol = GetDataTableColumnByName( scheduleDT, "levelIndex" )
	int rewardQtyCol = GetDataTableColumnByName( scheduleDT, "rewardQty" )
	int premiumCol = GetDataTableColumnByName( scheduleDT, "premium" )

	for ( int rowIndex = 0; rowIndex < numRows; rowIndex++ )
	{
		if ( GetDataTableInt( scheduleDT, rowIndex, levelIndexCol ) != level )
			continue

		if ( GetDataTableBool( scheduleDT, rowIndex, premiumCol ) != isPremium ) 
			continue

		return GetDataTableInt( scheduleDT, rowIndex, rewardQtyCol )
	}

	Assert( false, format( "EventPass_GetQuantityForLevel: no rewardQtyCol found for level %d on pass %s", level, ItemFlavor_GetAssetString( pass ) ) )
	return -1
}






























































































































































































































































































































































































































































































                        