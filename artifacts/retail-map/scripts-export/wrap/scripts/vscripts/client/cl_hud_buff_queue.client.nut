global function CLHudBuffQueue_Init
global function HudBuffQueue_QueueBuff
global function HudBuffQueue_RemoveBuff

struct BuffInfo
{
	string id
	var rui
	int priority
}

struct 
{
	array<BuffInfo> buffQueue
} file


global enum eHudBuffQueuePriority
{
	TRIVIAL = 0,
	LOW = 10,
	MEDIUM = 25,
	HIGH = 50,
	CRITICAL = 100,
	MAX = 150
}

void function CLHudBuffQueue_Init()
{
	file.buffQueue = []
	AddCallback_OnGameStateChanged( HudBuffQueue_OnGameStateChanged )
	AddCallback_OnViewPlayerChanged( HudBuffQueue_OnViewPlayerChanged )
	AddOnDeathCallback( "player", HudBuffQueue_OnPlayerKilled )
}

void function HudBuffQueue_QueueBuff( string id, var rui, int priority )
{	
	bool addBuffToQueue = true

	foreach ( BuffInfo buffInfo in file.buffQueue )
	{
		if ( buffInfo.id == id)
		{
			addBuffToQueue = false
			break
		}
	}

	if ( addBuffToQueue )
	{
		BuffInfo buffInfo
		buffInfo.id = id
		buffInfo.rui = rui
		buffInfo.priority = priority
		file.buffQueue.append(buffInfo)
		HudBuffQueue_UpdatePositions()
	}	
}

void function HudBuffQueue_RemoveBuff( string id )
{	
	for ( int i = file.buffQueue.len() - 1; i >= 0; i-- )
	{		
		if ( file.buffQueue[i].id == id )
		{
			file.buffQueue.fastremove( i )
			HudBuffQueue_UpdatePositions()
			break
		}
	}
}

void function HudBuffQueue_UpdatePositions()
{		

	file.buffQueue.sort( int function( BuffInfo a, BuffInfo b ) : ( ) {
		if ( a.priority < b.priority )
			return 1
		else if ( a.priority > b.priority )
			return -1
		return 0
	} )

	for ( int i = 0; i < file.buffQueue.len(); i++ )
	{
		BuffInfo buffInfo = file.buffQueue[i]

		if ( RuiIsAlive( buffInfo.rui ) )
		{			
			RuiSetFloat2( buffInfo.rui, "hudOffset", < -8.0 * i, -8.0 * i, 0.0 > )
			RuiSetFloat2( buffInfo.rui, "hudScale", < 1.0, 1.0, 0.0 > )
		}
	}	
}

void function HudBuffQueue_OnGameStateChanged( int newGameState )
{	
	if ( newGameState >= eGameState.WinnerDetermined )
	{
		file.buffQueue = []
	}
}

void function HudBuffQueue_OnViewPlayerChanged( entity player )
{	
	file.buffQueue = []
}

void function HudBuffQueue_OnPlayerKilled( entity player )
{	
	entity localPlayer = GetLocalViewPlayer()
	if ( localPlayer != player || !IsValid( localPlayer ) )
		return

	file.buffQueue = []
}
