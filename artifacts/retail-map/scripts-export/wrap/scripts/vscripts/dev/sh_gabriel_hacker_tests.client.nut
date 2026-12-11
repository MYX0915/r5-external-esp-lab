#if DEV


global function Gabriel_PingSpam

void function Gabriel_PingSpam()
{
    thread Gabriel_PingSpam_Thread()
}

void function Gabriel_PingSpam_Thread()
{
    entity lootBin = ge()

    while ( true )
    {
        for ( int i = 0; i < 9000; i++ )
        {
            Remote_ServerCallFunction( "Crafting_ClientToServer_PingCrafterFromMap", lootBin )
        }
        wait 1.0
    }
}


#endif
