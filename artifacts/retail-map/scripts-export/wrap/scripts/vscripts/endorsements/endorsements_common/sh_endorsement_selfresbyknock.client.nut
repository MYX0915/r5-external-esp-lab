global function Endorsement_SelfResByKnock_Init
global function Endorsement_SelfResByKnock_GetIcon

void function Endorsement_SelfResByKnock_Init()
{



}

asset function Endorsement_SelfResByKnock_GetIcon()
{
	EndorsementDefinition endorsementDefinition = Endorsements_GetEndorsementDefinitionFromRef( "selfresbyknock" )
	return endorsementDefinition.endorsementIcon
}














