#if SUPPORTS_COMPACT_UI








global function ClientCodeCallback_UiLayoutModeChanged
global function AddClientCallback_UiLayoutModeChanged
global function RemoveClientCallback_UiLayoutModeChanged


global function IsChangingUILayoutMode

bool isChangingUILayoutMode = false




























































































void function ClientCodeCallback_UiLayoutModeChanged()
{
#if DEV
	if ( IsUsingCompactUILayout() )
		printt( "ClientScript: Switching to Compact UI Layout" )
	else
		printt( "ClientScript: Switching to Full UI Layout" )
#endif

	foreach ( func in clGlobal.uiLayoutModeChangedCallbacks )
		func()

	printt( "ClientScript: Switch Completed" )
}

void function AddClientCallback_UiLayoutModeChanged( void functionref() callbackFunc )
{
	if ( !clGlobal.uiLayoutModeChangedCallbacks.contains( callbackFunc ) )
		clGlobal.uiLayoutModeChangedCallbacks.append( callbackFunc )
}

void function RemoveClientCallback_UiLayoutModeChanged( void functionref() callbackFunc )
{
	if ( clGlobal.uiLayoutModeChangedCallbacks.contains( callbackFunc ) )
		clGlobal.uiLayoutModeChangedCallbacks.removebyvalue( callbackFunc )
}


bool function IsChangingUILayoutMode()
{
	return isChangingUILayoutMode
}


#endif
