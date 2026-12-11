global function MpWeaponCryptoHeirloomPrimary_Init
global function OnWeaponActivate_weapon_crypto_heirloom_primary
global function OnWeaponDeactivate_weapon_crypto_heirloom_primary


const asset CRYPTO_AMB_EXHAUST_FP = $"P_crypto_sword_exhaust"
const asset CRYPTO_AMB_EXHAUST_3P = $"P_crypto_sword_base_3P"  

const asset CRYPTO_AMB_EXHAUST_FP_rt01 = $"P_crypto_sword_rt01_exhaust"
const asset CRYPTO_AMB_EXHAUST_3P_rt01 = $"P_crypto_sword_rt01_base_3P"  

const string SWORD_RT01_MOD = "sword_rt01"

const table<string, table< int, int > > HEIRLOOM_SKIN_REMAP =
{
	["heirloom_rt01"] =
	{
		[eDamageSourceId.mp_weapon_crypto_heirloom] = eDamageSourceId.mp_weapon_crypto_heirloom_rt01_primary,
		[eDamageSourceId.melee_crypto_heirloom] = eDamageSourceId.melee_crypto_heirloom_rt01,
	},
}

void function MpWeaponCryptoHeirloomPrimary_Init()
{

	PrecacheParticleSystem( CRYPTO_AMB_EXHAUST_FP )
	PrecacheParticleSystem( CRYPTO_AMB_EXHAUST_3P )

	PrecacheParticleSystem( CRYPTO_AMB_EXHAUST_FP_rt01 )
	PrecacheParticleSystem( CRYPTO_AMB_EXHAUST_3P_rt01 )









}








void function OnWeaponActivate_weapon_crypto_heirloom_primary( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "heirloom" )
	{
		weapon.PlayWeaponEffect( CRYPTO_AMB_EXHAUST_FP, CRYPTO_AMB_EXHAUST_3P, "Fx_def_blade_01", true )
		weapon.PlayWeaponEffect( CRYPTO_AMB_EXHAUST_FP, CRYPTO_AMB_EXHAUST_3P, "Fx_def_blade_02", true )
		weapon.PlayWeaponEffect( CRYPTO_AMB_EXHAUST_FP, CRYPTO_AMB_EXHAUST_3P, "Fx_def_blade_03", true )

		if ( IsServer() || InPrediction() )
			weapon.RemoveMod( SWORD_RT01_MOD )
	}
	else if ( meleeSkinName == "heirloom_rt01" )
	{
		weapon.PlayWeaponEffect( CRYPTO_AMB_EXHAUST_FP_rt01, CRYPTO_AMB_EXHAUST_3P_rt01, "Fx_def_blade_01", true )
		weapon.PlayWeaponEffect( CRYPTO_AMB_EXHAUST_FP_rt01, CRYPTO_AMB_EXHAUST_3P_rt01, "Fx_def_blade_02", true )
		weapon.PlayWeaponEffect( CRYPTO_AMB_EXHAUST_FP_rt01, CRYPTO_AMB_EXHAUST_3P_rt01, "Fx_def_blade_03", true )

		if ( IsServer() || InPrediction() )
			weapon.AddMod( SWORD_RT01_MOD )
	}
}

void function OnWeaponDeactivate_weapon_crypto_heirloom_primary( entity weapon )
{
	entity player = weapon.GetWeaponOwner()
	string meleeSkinName = MeleeSkin_GetSkinNameFromPlayer( player )

	if ( meleeSkinName == "heirloom" )
	{
		weapon.StopWeaponEffect( CRYPTO_AMB_EXHAUST_FP, CRYPTO_AMB_EXHAUST_3P )
	}
	else if ( meleeSkinName == "heirloom_rt01" )
	{
		weapon.StopWeaponEffect( CRYPTO_AMB_EXHAUST_FP_rt01, CRYPTO_AMB_EXHAUST_3P_rt01 )
	}

}