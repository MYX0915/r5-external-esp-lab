global function Sh_SeasonTeases_Init


struct
{
	array< entity > seasonalTeaseEntities
} file

void function Sh_SeasonTeases_Init()
{







	CryptoIntroCameraTease_Init()
	Sh_BloodhoundTeaseBirds_Init()
}

void function OnSpawnedSeasonTeaseEntity( entity ent )
{



	file.seasonalTeaseEntities.append( ent )
}































