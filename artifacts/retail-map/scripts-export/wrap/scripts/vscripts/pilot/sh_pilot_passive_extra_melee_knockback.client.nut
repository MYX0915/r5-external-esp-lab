



global function Passive_ExtraMeleeKnockback_Init

global const string EXTRA_MELEE_KNOCKBACK_MOD = "pas_extra_melee_knockback"

void function Passive_ExtraMeleeKnockback_Init()
{
	Melee_AddCallback_OnMeleeAttackPlayImpactEffects( Passive_ExtraMeleeKnockback_PlayDamageSounds )








}





































void function Passive_ExtraMeleeKnockback_PlayDamageSounds( entity target, vector startPosition, vector endPosition, vector hitNormal, int surfaceProp, int staticPropID, int codeDamageType, int meleeAttackWeaponImpactTableIndex, entity attacker, int impactEffectFlags )
{
	
	
	if ( !PlayerHasPassive( attacker, ePassives.PAS_EXTRA_MELEE_DAMAGE ) || PlayerHasPassive( attacker, ePassives.PAS_EXTRA_MELEE_KNOCKBACK ) )
		return

	Passive_ExtraMeleeDamage_PlayDamageSounds( target, startPosition, endPosition, hitNormal, surfaceProp, staticPropID, codeDamageType, meleeAttackWeaponImpactTableIndex, attacker, impactEffectFlags )
}
