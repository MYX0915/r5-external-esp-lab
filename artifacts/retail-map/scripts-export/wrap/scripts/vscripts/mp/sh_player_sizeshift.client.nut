



global function Player_SizeShift_Init
















global function SizeShift_InitializeRUI
global function SizeShift_DestroyRUI
global function GetSizeShiftPassiveRui
global function ServerCallback_UpdateSizeShiftRui
global function ServerCallback_EndEnlarge
global function Enlarge_StartRUICountdown
global function SizeShift_Client_IsLocalPlayerShrunk
global function SizeShift_Client_IsLocalPlayerEnlarged



const string SHRINK_ACTIVATE_SOUND_1P = "Wildcard_Juiced_ShrinkSerum_Shrink_1p"
const string SHRINK_ACTIVATE_SOUND_3P = "Wildcard_Juiced_ShrinkSerum_Shrink_3p"
global const string SIZE_SHIFT_FAILURE_SOUND = "ui_survival_lootpickupdeny"
const string ENLARGE_ACTIVATE_SOUND_1P = "Wildcard_Juiced_ShrinkSerum_Grow_1p"
const string ENLARGE_ACTIVATE_SOUND_3P = "Wildcard_Juiced_ShrinkSerum_Grow_3p"


const asset SHRINK_3P_FX = $"P_wpn_unh_shrink_3P"

const asset SHRINK_1P_FX = $"P_wpn_unh_shrink"




const float SHRINK_FX_LINGER_TIME = 2.0


const asset ENLARGE_3P_FX = $"P_wpn_unh_grow_3P"

const asset ENLARGE_1P_FX = $"P_wpn_unh_grow"




const float ENLARGE_FX_LINGER_TIME = 2.0



const int SHRUNKEN_WEAPON_DISABLE_BITFIELD = ( WPT_PRIMARY | WPT_MELEE )
global const string SHRUNKEN_MOD_NAME = "half_scale"
global const string ENLARGED_MOD_NAME = "big_scale"


const string SIG_ABORT_UNSHRINK = "AbortUnshrink"
const string SIG_END_SHRINK = "EndShrink"
const string SIG_ENLARGE = "Enlarge"
const string SIG_END_ENLARGE = "EndEnlarge"


global struct PlayerSizeShiftShrink
{
	bool isTimed = false
	float duration = 0.0
	bool cancelOnKnock = false
	bool weaponsDisabled = false
	var safePosCheck = null
}

global struct PlayerSizeShiftEnlarge
{
	bool isTimed = false
	float duration = 0.0
	bool cancelOnKnock = false
	bool weaponsDisabled = false
	var safePosCheck = null
}

struct
{

		var sizeShiftPassiveRui
		bool isLocalPlayerShrunk = false
		bool isLocalPlayerEnlarged = false
		float localPlayerEnlargeEndTime = -1.0




} file

void function Player_SizeShift_Init()
{
	PrecacheParticleSystem( SHRINK_3P_FX )

	PrecacheParticleSystem( SHRINK_1P_FX )

	RegisterSignal( SIG_ABORT_UNSHRINK )
	RegisterSignal( SIG_END_SHRINK )

	PrecacheParticleSystem( ENLARGE_3P_FX )

	PrecacheParticleSystem( ENLARGE_1P_FX )

	RegisterSignal( SIG_ENLARGE )
	RegisterSignal( SIG_END_ENLARGE )

	Remote_RegisterClientFunction( "SizeShift_InitializeRUI" )
	Remote_RegisterClientFunction( "SizeShift_DestroyRUI" )
	Remote_RegisterClientFunction( "Enlarge_StartRUICountdown", "entity", "float", 0.0, 300.0, 32 )
	Remote_RegisterClientFunction( "ServerCallback_UpdateSizeShiftRui", "bool", "bool", "bool", "float", 0.0, 300.0, 32 )
	Remote_RegisterClientFunction( "ServerCallback_EndEnlarge", "entity")

}


























































































































































































































































































































































































var function GetSizeShiftPassiveRui()
{
	return file.sizeShiftPassiveRui
}

void function Enlarge_StartRUICountdown( entity ent, float duration )
{
	thread SizeShiftPassiveCountdown_Think( ent, duration )
}

void function ServerCallback_EndEnlarge(entity player)
{
	player.Signal("EndEnlarge")
}

void function SizeShift_InitializeRUI()
{
	if( file.sizeShiftPassiveRui != null && RuiIsAlive( file.sizeShiftPassiveRui ) )
		return

	file.sizeShiftPassiveRui = CreateCockpitPostFXRui( $"ui/sizeshift_rui.rpak", HUD_Z_BASE )
	UpdateSizeShiftPassiveRui(false, false, "")
}

void function SizeShift_DestroyRUI()
{
	if( file.sizeShiftPassiveRui == null )
		return

	RuiDestroyIfAlive( file.sizeShiftPassiveRui )
	file.sizeShiftPassiveRui = null
}

void function SizeShiftPassiveCountdown_Think( entity player, float duration )
{
	if( file.sizeShiftPassiveRui == null || !RuiIsAlive( file.sizeShiftPassiveRui ) )
	{
		SizeShift_InitializeRUI()
	}

	float enlargeEndTime = Time() + duration
	RuiSetBool( file.sizeShiftPassiveRui, "isVisible", true )
	RuiSetBool( file.sizeShiftPassiveRui, "isSmall", false )
	RuiSetBool( file.sizeShiftPassiveRui, "isBig", true)

	player.EndSignal( SIG_END_ENLARGE )

	OnThreadEnd(
		function() : ( )
		{
			SizeShift_DestroyRUI()
		}
	)

	while(Time() < enlargeEndTime)
	{
		if( !IsValid( file.sizeShiftPassiveRui ) || !RuiIsAlive( file.sizeShiftPassiveRui ) )
			break

		float timeRemaining = enlargeEndTime - Time()
		RuiSetString( file.sizeShiftPassiveRui, "bigTimeRemaining", FormatNumber( "1.00", timeRemaining ))
		WaitFrame()
	}
}

void function UpdateSizeShiftPassiveRui(bool isSmall, bool isBig, string bigTimeRemaining)
{
	entity localViewPlayer = GetLocalViewPlayer()
	if ( IsValid( localViewPlayer ) )
	{
		RuiSetBool( file.sizeShiftPassiveRui, "isVisible", true )
		RuiSetBool( file.sizeShiftPassiveRui, "isSmall", isSmall )
		RuiSetBool( file.sizeShiftPassiveRui, "isBig", isBig)
		RuiSetString( file.sizeShiftPassiveRui, "bigTimeRemaining", bigTimeRemaining)
	}
}

void function ServerCallback_UpdateSizeShiftRui(bool isSmall, bool isBig, bool reset, float bigTimeRemaining)
{
	file.isLocalPlayerShrunk = isSmall
	file.isLocalPlayerEnlarged = isBig
	file.localPlayerEnlargeEndTime = ( isBig && bigTimeRemaining > 0.0 ) ? bigTimeRemaining : -1.0

	if ( file.sizeShiftPassiveRui != null && RuiIsAlive( file.sizeShiftPassiveRui ) )
	{
		UpdateSizeShiftPassiveRui(isSmall, isBig, string(bigTimeRemaining))
	}

	entity player = GetLocalViewPlayer()
	if ( !IsValid( player ) )
		return

	entity cockpit = player.GetCockpit()
	if ( !IsValid( cockpit ) )
		return

	thread UpdateSizeShiftEffects_Thread( isSmall, isBig, reset, cockpit )
}

bool function SizeShift_Client_IsLocalPlayerShrunk()
{
	return file.isLocalPlayerShrunk
}

bool function SizeShift_Client_IsLocalPlayerEnlarged()
{
	return file.isLocalPlayerEnlarged
}

void function UpdateSizeShiftEffects_Thread( bool isSmall, bool isBig, bool reset, entity cockpit )
{
	AssertIsNewThread()

	int enlarge1pFxId = SE_INVALID_HANDLE
	float waitTime
	if ( isSmall )
	{
		enlarge1pFxId = GetParticleSystemIndex( SHRINK_1P_FX )
		waitTime = SHRINK_FX_LINGER_TIME
	}
	else if ( isBig || reset )
	{
		enlarge1pFxId = GetParticleSystemIndex( ENLARGE_1P_FX )
		waitTime = ENLARGE_FX_LINGER_TIME
	}

	if ( enlarge1pFxId == SE_INVALID_HANDLE )
		return

	FXHandle enlargeFx = StartParticleEffectOnEntity( cockpit, enlarge1pFxId, FX_PATTACH_ABSORIGIN_FOLLOW, ATTACHMENTID_INVALID )
	EffectSetIsWithCockpit( enlargeFx, true )
	EffectSetControlPointVector( enlargeFx, 1, COLOR_MAGENTA )

	OnThreadEnd(
		function() : ( enlargeFx )
		{
			if ( EffectDoesExist( enlargeFx ) )
			{
				EffectStop( enlargeFx, false, true )
			}
		}
	)

	wait waitTime
}


