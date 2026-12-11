#if DEV

global function TestTrainingModal
global function DEV_TestTrainingPing
global function DEV_TestAbilityHudTrainingPing
global function DEV_TestHealthKitHudTrainingPing
global function DEV_TestTacticalHudTrainingPing
global function DEV_HealthKitHighlight
global function DEV_TacticalHighlight
global function DEV_AbilityHighlight

#endif


global function CLTrainingModal_Init
global function CreateTrainingModal
global function Highlight_HUD



global enum eHighlight
{
	HEALTH_KIT,
	TACTICAL,
	ABILITY
}

const float HIGHLIGHT_DURATION = 5.0
const float HIGHLIGHT_SPEED = 130.0
const int OVERFLOW_CHAR_THRESHOLD = 140



#if DEV

void function TestTrainingModal(bool showIcon = true, bool showChar = true, bool useLongText = true)
{
	TriggerObituaryInvisible()

	var rui = CreateFullscreenPostFXRui( $"ui/training_modal.rpak", 1000 )

	
	string tipText = "I’m Clippy, your personal assistant"

	string longTipText = "I'm Clippy, your personal assistant and I'm here to help! don't worry, %testing icon% I'll make sure your work gets done in no time!"

	string titleText = "Training Title"
	string countText = " 10/10 "
	countText = lstrip( rstrip( countText ) )

	int amountOfChars = 0
	int iterationCount = 0
	int amount = 0

	array<string> splitResult = split( longTipText, "%" )
	foreach( string str in splitResult )
	{
		iterationCount++
		if( iterationCount == 1 || iterationCount == 3 )
		{
			amount += str.len()
		}
	 	if ( str.find( "$") == -1 )
			amountOfChars += str.len()
	}

	amountOfChars = longTipText.len()
	if( iterationCount >= 2 )
	{
		amountOfChars = amount
	}

	if ( amountOfChars > OVERFLOW_CHAR_THRESHOLD )
	{
		RuiSetImage( rui, "characterTexture", $"" )
		RuiSetImage( rui, "iconTexture", $"" )
	}
	else
	{
		RuiSetImage( rui, "characterTexture", showChar ? $"rui/menu/buttons/lobby_character_select/pathfinder" : $"" )
		RuiSetImage( rui, "iconTexture", showIcon ? $"rui/hud/ftue/IconTip_Tutorial" : $"" )
	}

	RuiSetString( rui, "titleText", titleText )
	RuiSetString( rui, "localizedTipText", useLongText ? longTipText : tipText )
	RuiSetString( rui, "countText", countText )
	RuiSetInt( rui, "tipTextLenght", useLongText ? longTipText.len() : tipText.len() )
	RuiSetInt( rui, "titleTextLength", titleText.len() )
	RuiSetColorAlpha( rui, "titleColorRGB", SrgbToLinear(<0.9608, 0.6471, 0.1373>), 1.0 )


	RuiSetFloat( rui, "displayDuration", HIGHLIGHT_DURATION )

	thread WaitDurationThreadResetOffset( HIGHLIGHT_DURATION + 1.0 )
}

void function DEV_HealthKitHighlight()
{
	var rui = CreateFullscreenPostFXRui( $"ui/three_animated_arrows.rpak", 700 )
	RuiSetInt( rui, "selectedHighlight", eHighlight.HEALTH_KIT )
	RuiSetFloat( rui, "animationSpeed", HIGHLIGHT_SPEED )
	thread WaitDurationThread( HIGHLIGHT_DURATION, rui )
}

void function DEV_TacticalHighlight()
{
	var rui = CreateFullscreenPostFXRui( $"ui/three_animated_arrows.rpak", 700 )
	RuiSetInt( rui, "selectedHighlight", eHighlight.TACTICAL )
	RuiSetFloat( rui, "animationSpeed", HIGHLIGHT_SPEED )
	thread WaitDurationThread( HIGHLIGHT_DURATION, rui )
}

void function DEV_AbilityHighlight()
{
	var rui = CreateFullscreenPostFXRui( $"ui/three_animated_arrows.rpak", 700 )
	RuiSetInt( rui, "selectedHighlight", eHighlight.ABILITY )
	RuiSetFloat( rui, "animationSpeed", HIGHLIGHT_SPEED )
	thread WaitDurationThread( HIGHLIGHT_DURATION, rui )
}

#endif


void function CLTrainingModal_Init()
{
	RegisterSignal( "WaitDurationThreadResetOffset" )
}

void function WaitDurationThread( float duration, var rui )
{
	wait duration
	RuiSetBoolIfExists( rui, "isVisible", false )
}

void function WaitDurationThreadResetOffset( float duration )
{
	Signal( clGlobal.signalDummy, "WaitDurationThreadResetOffset" )
	EndSignal( clGlobal.signalDummy, "WaitDurationThreadResetOffset" )

	wait duration
	TriggerResetOffset()
}

var function CreateTrainingModal( TutorialModalData data )
{

	TriggerObituaryInvisible()

	var rui = CreateFullscreenPostFXRui( $"ui/training_modal.rpak", 1000 )

	string localizedText = Localize(data.modalString)

	string title = ( data.titleString == "" ) ? Localize("#TUTORIAL_MODAL_TITLE_GENERIC") :  Localize(data.titleString)

	RuiSetString( rui, "titleText", title)
	RuiSetString( rui, "localizedTipText", localizedText )
	RuiSetString( rui, "countText", lstrip( rstrip( data.numberString ) ) )
	RuiSetInt( rui, "tipTextLenght", localizedText.len() )
	RuiSetColorAlpha( rui, "titleColorRGB", SrgbToLinear(<0.9608, 0.6471, 0.1373>), 1.0 )
	RuiSetFloat( rui, "displayDuration", data.displayTime )
	int amountOfChars = localizedText.len()

	int iterationCount = 0
	int amount = 0

	array<string> splitResult = split( localizedText, "%" )
	foreach( string str in splitResult )
	{
		iterationCount++
		if( iterationCount == 1 || iterationCount == 3 )
		{
			amount += str.len()
		}
		if ( str.find( "$") == -1 )
			amountOfChars += str.len()
	}

	amountOfChars = localizedText.len()
	if( iterationCount >= 2 )
	{
		amountOfChars = amount
	}

	if ( amountOfChars > OVERFLOW_CHAR_THRESHOLD )
	{
		RuiSetImage( rui, "characterTexture", $"" )
		RuiSetImage( rui, "iconTexture", $"" )
	}
	else
	{
		RuiSetImage( rui, "characterTexture", data.characterImage )
		if ( data.isCritical )
		{
			RuiSetImage( rui, "iconTexture", data.iconImage )
		}
		else
		{
			RuiSetImage( rui, "iconTexture", $"" )
		}
	}
	thread WaitDurationThreadResetOffset( data.displayTime )

	return rui
}

void function Highlight_HUD( int highlight, float duration = HIGHLIGHT_DURATION, float speed = HIGHLIGHT_SPEED)
{
	var rui = CreateFullscreenPostFXRui( $"ui/three_animated_arrows.rpak", 700 )
	RuiSetInt( rui, "selectedHighlight", highlight )
	RuiSetFloat( rui, "animationSpeed", HIGHLIGHT_SPEED )
	thread WaitDurationThread( HIGHLIGHT_DURATION, rui )
}



#if DEV

void function DEV_TestTrainingPing()
{
	Obituary_Print_Training_Ping("TestString")
}

#endif

#if DEV

void function DEV_TestAbilityHudTrainingPing()
{
	float duration = 5
	TriggerAbilityHudTraining(duration)
}

#endif

#if DEV

void function DEV_TestHealthKitHudTrainingPing()
{
	float duration = 5
	TriggerHealthKitHudTraining(duration)
}

#endif

#if DEV

void function DEV_TestTacticalHudTrainingPing()
{
	float duration = 5
	TriggerTacticalHudTraining(duration)
}

#endif
