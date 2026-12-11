



global function Passive_ExtraMeleeDamage_Init
global function Passive_ExtraMeleeDamage_PlayDamageSounds 

const string EXTRA_MELEE_DAMAGE_MOD = "pas_extra_melee_damage"
const string HIT_SWEETENER_IMPACT_TABLE = "melee_sweetener_wildcard"

void function Passive_ExtraMeleeDamage_Init()
{
	PrecacheImpactEffectTable( HIT_SWEETENER_IMPACT_TABLE )
	Melee_AddCallback_OnMeleeAttackPlayImpactEffects( Passive_ExtraMeleeDamage_PlayDamageSounds )








}





































void function Passive_ExtraMeleeDamage_PlayDamageSounds( entity target, vector startPosition, vector endPosition, vector hitNormal, int surfaceProp, int staticPropID, int codeDamageType, int meleeAttackWeaponImpactTableIndex, entity attacker, int impactEffectFlags )
{
	if ( !attacker.HasPassive( ePassives.PAS_EXTRA_MELEE_KNOCKBACK ) && !attacker.HasPassive( ePassives.PAS_EXTRA_MELEE_DAMAGE ) )
		return

	attacker.DispatchImpactEffects( target, startPosition, endPosition, hitNormal, surfaceProp, staticPropID, codeDamageType, GetImpactEffectTable( HIT_SWEETENER_IMPACT_TABLE ), attacker, impactEffectFlags )
}
