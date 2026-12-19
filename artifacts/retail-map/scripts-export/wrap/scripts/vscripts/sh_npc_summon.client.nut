
global function NPCSummon_Init

global function NPCSummon_IsEnabled


global function ServerToClient_NPCSummon_OnSummonAdded
global function ServerToClient_NPCSummon_OnSummonRemoved
global function ServerToClient_NPCSummon_OnSummonsReset
global function ServerToClient_NPCSummon_OnCooldownStart
global function ServerToClient_NPCSummon_OnCooldownEnd
global function NPCSummon_Client_SetSettings
global function NPCSummon_Client_GetActiveSummons





















const string PVAR_NPCSUMMON_ENABLED = "npc_summon_enabled"


global struct NPCSummonClientSettings
{
	void functionref( float )                  		onCooldownStart
	void functionref( )                     		onCooldownEnd
	void functionref( entity )                      onSummonAdded
	void functionref( entity )                      onSummonRemoved
	void functionref( )                      		onSummonsReset
}



































struct
{




		NPCSummonClientSettings& clientSettings
		array<entity> playerSummons

}file

bool function NPCSummon_IsEnabled()
{
	return GetCurrentPlaylistVarBool( PVAR_NPCSUMMON_ENABLED, false )
}

void function NPCSummon_Init()
{
	if ( !NPCSummon_IsEnabled() )
		return


		Remote_RegisterClientFunction( "ServerToClient_NPCSummon_OnSummonAdded", "entity" )
		Remote_RegisterClientFunction( "ServerToClient_NPCSummon_OnSummonRemoved", "entity" )
		Remote_RegisterClientFunction( "ServerToClient_NPCSummon_OnSummonsReset" )
		Remote_RegisterClientFunction( "ServerToClient_NPCSummon_OnCooldownStart", "float", -FLT_MAX, FLT_MAX, 32 )
		Remote_RegisterClientFunction( "ServerToClient_NPCSummon_OnCooldownEnd" )














		file.playerSummons.clear()

}


void function NPCSummon_Client_SetSettings( NPCSummonClientSettings clientSettings )
{
	file.clientSettings = clientSettings
}

array< entity > function NPCSummon_Client_GetActiveSummons()
{
	return file.playerSummons
}

void function ServerToClient_NPCSummon_OnCooldownStart( float cooldown )
{
	
	if ( file.clientSettings.onCooldownStart != null )
	{
		file.clientSettings.onCooldownStart( cooldown )
	}
}

void function ServerToClient_NPCSummon_OnCooldownEnd()
{
	if ( file.clientSettings.onCooldownEnd != null )
	{
		file.clientSettings.onCooldownEnd()
	}
}

void function ServerToClient_NPCSummon_OnSummonAdded( entity summon )
{
	if ( !file.playerSummons.contains( summon ) )
		file.playerSummons.append( summon )

	if ( file.clientSettings.onSummonAdded != null )
	{
		file.clientSettings.onSummonAdded( summon )
	}
}

void function ServerToClient_NPCSummon_OnSummonRemoved( entity summon )
{
	file.playerSummons.fastremovebyvalue( summon )

	if ( file.clientSettings.onSummonRemoved != null )
	{
		file.clientSettings.onSummonRemoved( summon )
	}
}

void function ServerToClient_NPCSummon_OnSummonsReset()
{
	file.playerSummons.clear()

	if ( file.clientSettings.onSummonsReset != null )
	{
		file.clientSettings.onSummonsReset()
	}
}






































































































































































































































































































































































































































































































































































































































































      