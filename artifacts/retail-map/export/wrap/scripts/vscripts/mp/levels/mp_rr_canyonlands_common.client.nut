global function Canyonlands_MapInit_Common
global function CodeCallback_PlayerEnterUpdraftTrigger
global function CodeCallback_PlayerLeaveUpdraftTrigger





















global const asset LEVIATHAN_MODEL = $"mdl/creatures/leviathan/leviathan_kingscanyon_preview_animated.rmdl"
const asset FLYER_SWARM_MODEL = $"mdl/Creatures/flyer/flyer_kingscanyon_animated.rmdl"
global const string CANYONLANDS_LEVIATHAN1_NAME = "leviathan1"
global const string CANYONLANDS_LEVIATHAN2_NAME= "leviathan2"
global const string CANYONLANDS_LEVIATHANBABY_NAME= "leviathan3"

const string PVAR_SUPPLY_DROP_MAP_FEATURE_ENABLED = "supply_drop_map_feature_enabled"
const bool SUPPLY_DROP_MAP_FEATURE_DEFAULT = true


const asset CAUSTIC_TT_FOUNTAIN_FX = $"P_caustic_tt_geyser_idle"
const asset CAUSTIC_TT_WATER_SMOKE_FX = $"P_caustic_tt_env_steam_slow"
const asset CAUSTIC_TT_CANISTER_GLOW_FX = $"P_caustic_tt_canister"


const array< asset > CRYPTO_TT_MODELS = [











	$"mdl/levels_terrain/mp_rr_canyonlands/crypto_holo_map_hu_01.rmdl",
	$"mdl/levels_terrain/mp_rr_canyonlands/crypto_holo_map_hu_02.rmdl",
	$"mdl/levels_terrain/mp_rr_canyonlands/crypto_holo_map_hu_03.rmdl",
	$"mdl/levels_terrain/mp_rr_canyonlands/crypto_holo_map_hu_04.rmdl",
	$"mdl/levels_terrain/mp_rr_canyonlands/crypto_holo_map_hu_05.rmdl"
]

const array< asset > CRYPTO_TT_PFX = [
	$"P_holo_ar_radius_pc64_CP_1x20",
	$"P_map_holo_ring_CP",
	$"P_map_player_pt_enemy",
	$"P_map_player_pt_team",
	$"P_crypto_holo_sat_scan"
]

struct
{

		entity clientSideLeviathan1
		entity clientSideLeviathan2
		entity clientSideLeviathan3
		int leviathanSkinIndex = -1
		float lastLevAnimCycleChosen = -1.0


} file

void function Canyonlands_MapInit_Common()
{
	printt( "Canyonlands_MapInit_Common" )

	PrecacheModel( LEVIATHAN_MODEL )
	PrecacheModel( FLYER_SWARM_MODEL )


		if ( GameMode_IsActive( eGameModes.CONTROL ) )
		{

				
				Control_SetHomeBaseBadPlacesForMRBForAlliance( ALLIANCE_A, [ <3047.53906, -18727.1953, 2618.70728>, <126.41423, -17895.6758, 2813.13867>, <-2166.80151, -21425.0293, 3244.57471>, <-2173.26196, -24773.0664, 2709.64111>, <19063.1953, -26453.6426, 3033.4397> ] )
				Control_SetHomeBaseBadPlacesForMRBForAlliance( ALLIANCE_B, [ <12111.5732, -22695.7227, 1924.55103>, <17170.1094, -23047.2754, 1744.65686>, <19063.1953, -26453.6426, 3033.4397> ] )

		}


	
	if ( HoverTanks_Enabled() )
	{
   		 Survival_HoverTanks_Init()
	}































		
		AddTargetNameCreateCallback( CANYONLANDS_LEVIATHAN1_NAME, OnLeviathanMarkerCreated ) 
		AddTargetNameCreateCallback( CANYONLANDS_LEVIATHAN2_NAME, OnLeviathanMarkerCreated )
		AddTargetNameCreateCallback( CANYONLANDS_LEVIATHANBABY_NAME, OnLeviathanMarkerCreated )
		AddTargetNameCreateCallback( "leviathan_staging", OnLeviathanMarkerCreated )

		Freefall_SetPlaneHeight( 24000 )
		Freefall_SetDisplaySeaHeightForLevel( -956.0 )

		if ( !IsPVEMode() && GetCurrentPlaylistVarBool( PVAR_SUPPLY_DROP_MAP_FEATURE_ENABLED, SUPPLY_DROP_MAP_FEATURE_DEFAULT ) )
			SetMapFeatureItem( 300, "#SUPPLY_DROP", "#SUPPLY_DROP_DESC", $"rui/hud/gametype_icons/survival/supply_drop" )

		SetMinimapBackgroundTileImage( $"overviews/mp_rr_canyonlands_bg" )






			ForcedSpawn_SetMapViewValues( < 5000, 5000, 0 >, 3.75, 15000 )


}

































































































































































































void function OnLeviathanMarkerCreated( entity marker )
{
	string markerTargetName = marker.GetTargetName()
	printt( "OnLeviathanMarkerCreated, targetName: " + markerTargetName  )
#if DEV
		if ( IsValid( file.clientSideLeviathan1 ) && markerTargetName == CANYONLANDS_LEVIATHAN1_NAME )
		{
			printt( "Destroying clientSideLeviathan1 with markerName: " + markerTargetName  )
			file.clientSideLeviathan1.Destroy()
		}

		if ( IsValid( file.clientSideLeviathan2 ) && markerTargetName == CANYONLANDS_LEVIATHAN2_NAME )
		{
			printt( "Destroying clientSideLeviathan2 with markerName: " +  markerTargetName )
			file.clientSideLeviathan2.Destroy()
		}

		if ( IsValid( file.clientSideLeviathan3 ) && markerTargetName == CANYONLANDS_LEVIATHANBABY_NAME )
		{
			printt( "Destroying clientSideLeviathan3 with markerName: " +  markerTargetName )
			file.clientSideLeviathan3.Destroy()
		}

#endif

	entity leviathan = CreateClientSidePropDynamic( marker.GetOrigin(), marker.GetAngles(), LEVIATHAN_MODEL )

	if ( markerTargetName == CANYONLANDS_LEVIATHAN1_NAME )
		file.clientSideLeviathan1 = leviathan
	else if ( markerTargetName == CANYONLANDS_LEVIATHAN2_NAME )
		file.clientSideLeviathan2 = leviathan
	else if ( markerTargetName ==  CANYONLANDS_LEVIATHANBABY_NAME )
	{
		file.clientSideLeviathan3 = leviathan
		file.clientSideLeviathan3.SetModelScale( 0.5 )
	}

	leviathan.SetSkin( GetClientSideLeviathanSkin() )

	bool stagingOnly = markerTargetName == "leviathan_staging"
	if ( stagingOnly  )
		SetAnimateInStaticShadow( leviathan, false )
	else
		SetAnimateInStaticShadow( leviathan, true )

	thread LeviathanThink( marker, leviathan, stagingOnly )
}

int function GetClientSideLeviathanSkin()
{
	if ( file.leviathanSkinIndex == -1 )
	{
		file.leviathanSkinIndex = GetCurrentPlaylistVarInt( "leviathan_skin_index", 0 )
	}

	return file.leviathanSkinIndex
}

void function LeviathanThink( entity marker, entity leviathan, bool stagingOnly )
{
	marker.EndSignal( "OnDestroy" )
	leviathan.EndSignal( "OnDestroy" )

	OnThreadEnd(
		function () : ( leviathan )
		{
			if ( IsValid( leviathan ) )
			{
				leviathan.Destroy()
			}
		}
	)

	leviathan.Anim_Play( "ACT_IDLE" )

	
	const float CYCLE_BUFFER_DIST = 0.3
	Assert( CYCLE_BUFFER_DIST < 0.5, "Warning! Impossible to get second leviathan random animation cycle if cycle buffer distance is 0.5 or greater!" )

	float randCycle
	if ( file.lastLevAnimCycleChosen < 0 )
		randCycle = RandomFloat( 1.0 )
	else
	{
		
		
		float randomRoll = RandomFloat( 1.0 - ( CYCLE_BUFFER_DIST * 2 ) )
		float adjustedRandCycle = ( file.lastLevAnimCycleChosen + CYCLE_BUFFER_DIST + randomRoll ) % 1.0
		randCycle = adjustedRandCycle
	}

	file.lastLevAnimCycleChosen = randCycle

	leviathan.SetCycle( randCycle )
	WaitForever()

}

array<entity> function GetClientSideLeviathans()
{
	return [ file.clientSideLeviathan1, file.clientSideLeviathan2  ]
}

entity function GetClientSideLeviathan1()
{
	return file.clientSideLeviathan1

}

entity function GetClientSideLeviathan2()
{
	return file.clientSideLeviathan2

}


void function CodeCallback_PlayerEnterUpdraftTrigger( entity trigger, entity player )
{
	float entZ = player.GetOrigin().z
	OnEnterUpdraftTrigger( trigger, player, entZ + 100 )
}


void function CodeCallback_PlayerLeaveUpdraftTrigger( entity trigger, entity player )
{
	OnLeaveUpdraftTrigger( trigger, player )
}