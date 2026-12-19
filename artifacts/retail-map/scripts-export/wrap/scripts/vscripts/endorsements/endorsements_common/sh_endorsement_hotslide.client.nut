global function Endorsement_HotSlide_Init
global function Endorsement_HotSlide_GetIcon


const string SIGNAL_ENDORSEMENT_HOT_SLIDE_STOP = "endorsement_hot_slide_stop"


const string THERMITE_GRENADE_NAME = "mp_weapon_thermite_grenade"
const string NAME_THERMITE_PROJECTILE = "grenade_thermite"
const asset MODEL_THERMITE_PROJECTILE = $"mdl/weapons/grenades/w_thermite_grenade_projectile.rmdl"
const asset BURN_EFFECT_ASSET = $"P_fireslide_node"
const asset BURN_EFFECT_FILL_ASSET = $"P_fireslide_fire_CP1_2"
const asset BURN_EFFECT_PLAYER_ASSET = $"P_enemy_jump_jet_ON_trails"
const float RANGE_THERMITE_INDICATOR = 512.0
const float TIME_THERMITE_INDICATOR_LIFETIME = 0.75
const float HOT_SLIDE_SOUND_LIFETIME = 8.0
const vector HOT_SLIDE_SPAWN_OFFSET = <0,0,10>

struct {
	float regenTime = 0.3
	int fireSegments = 1
	float spawnDelay = 0.1
	float minDistance = 100
	float minDistanceSqr 
	bool newFireMethod = true
	bool newFireParticle = true
	float burnDamageRadius = 40.0
	float burnDuration = 8.0
} tuning

void function Endorsement_HotSlide_Init()
{
	RegisterTuningStruct( "tuning", "endorsement_hotslide_" )
	tuning.minDistanceSqr = tuning.minDistance * tuning.minDistance

	RegisterSignal( SIGNAL_ENDORSEMENT_HOT_SLIDE_STOP )

	if ( tuning.newFireMethod )
	{
		PrecacheParticleSystem( BURN_EFFECT_ASSET )
		PrecacheParticleSystem( BURN_EFFECT_FILL_ASSET )
		PrecacheParticleSystem( BURN_EFFECT_PLAYER_ASSET )
	}

	AddCallback_OnPassiveChanged( ePassives.PAS_ENDORSEMENT_HOT_SLIDE, Endorsement_HotSlide_OnPassiveChanged )




}

asset function Endorsement_HotSlide_GetIcon()
{
	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( "hotslide" )
	return endorsementDefinition.endorsementIcon
}

void function Endorsement_HotSlide_OnPassiveChanged( entity player, int passive, bool didHave, bool nowHas )
{
	if ( nowHas )
	{
		thread Endorsement_HotSlide_DetectTriggerCase_Thread( player )
	}






}

void function Endorsement_HotSlide_DetectTriggerCase_Thread( entity player )
{
	AssertIsNewThread()

	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( SIGNAL_ENDORSEMENT_HOT_SLIDE_STOP )


	entity currentEmitter = null
	vector segStart
















	while ( IsValid( player ) )
	{
		if ( Endorsement_HotSlide_IsSliding( player ) )
		{

































			if ( currentEmitter != null )
			{
				thread Endorsement_HotSlide_SoundSegment_Thread( player, currentEmitter, segStart, player.GetOrigin(), false )
			}
			else
			{
				currentEmitter = CreateClientSideAmbientGeneric( player.GetOrigin(), "Unhinged_Wildcard_HotSlide_Flame_Burn_Loop_3p", 0 )
				currentEmitter.RemoveFromAllRealms()
				currentEmitter.AddToOtherEntitysRealms( player )
				SetTeam( currentEmitter, player.GetTeam() )
				currentEmitter.SetEnabled( true )
			}

			segStart = player.GetOrigin()

		}

		else if ( currentEmitter )
		{
			thread Endorsement_HotSlide_SoundSegment_Thread( player, currentEmitter, segStart, segStart, true ) 
			currentEmitter = null
		}
























		wait( tuning.regenTime )
	}
}

bool function Endorsement_HotSlide_IsSliding( entity player )
{
	if ( !IsValid( player ) )
		return false

	if ( !player.IsSliding() || !player.IsOnGround() || player.Player_IsSkydiving() || player.IsDrivingVehicle() || PlayerDrone_IsPlayerInDroneView( player ) || Bleedout_IsBleedingOut( player ) )
		return false

	return true
}















































































void function Endorsement_HotSlide_SoundSegment_Thread( entity player, entity emitter, vector start, vector end, bool final )
{
	AssertIsNewThread()
	player.EndSignal( "OnDeath" )
	player.EndSignal( "OnDestroy" )
	player.EndSignal( SIGNAL_ENDORSEMENT_HOT_SLIDE_STOP )

	if ( final )
		OnThreadEnd( function() : (emitter) { if ( IsValid( emitter ) ) emitter.Destroy() } )

	emitter.AddSegment( start, end )
	wait HOT_SLIDE_SOUND_LIFETIME

	if ( !final )
		emitter.RemoveSegment( start, end )
}





























