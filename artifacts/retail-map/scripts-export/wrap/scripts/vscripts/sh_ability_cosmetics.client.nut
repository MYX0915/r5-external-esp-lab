
global function ShAbilityCosmetics_LevelInit
global function AbilityCosmetics_IsInitialized
global function AbilityCosmetics_Apply
global function AbilitySkinAliases_Setup







#if DEV
global function DEV_DumpAbilitySkinAliases
#endif








struct AbilitySkinAlias
{
	int    legendaryIndex = -1
	string skinName = ""
}

struct FileStruct_LifetimeLevel
{
	bool isInitialized = false

	table< ItemFlavor, table< ItemFlavor, AbilitySkinAlias > > abilitySkinAliasMap
	table< string, table< asset, int > > classnameViewModelIndexMap
}
FileStruct_LifetimeLevel& fileLevel









void function ShAbilityCosmetics_LevelInit()
{
	FileStruct_LifetimeLevel newFileLevel
	fileLevel = newFileLevel
	fileLevel.isInitialized = true




}



bool function AbilityCosmetics_IsInitialized()
{
	return fileLevel.isInitialized
}









void function AbilityCosmetics_Apply( entity ability, string skinName, int camoIndex )
{
	if ( IsValid( ability ) )
	{

		if( !ability.GetPredictable() && !ability.IsClientOnly() )
		{
			return
		}


		int skinIndex = ability.GetSkinIndexByName( skinName )
		if ( skinIndex == -1 )
		{
			skinIndex = 0
			camoIndex = 0
		}

		if ( camoIndex >= CAMO_SKIN_COUNT )
		{
			Assert ( false, "Tried to set camoIndex of " + string(camoIndex) + " but the maximum index is " + string(CAMO_SKIN_COUNT) )
			camoIndex = 0
		}

		ability.SetSkin( skinIndex )
		ability.SetCamo( camoIndex )
	}
}


void function AbilitySkinAliases_Setup( ItemFlavor ability )
{
	Assert( ItemFlavor_GetType( ability ) == eItemType.ability )

	string weaponClassname = CharacterAbility_GetWeaponClassname( ability )
	if ( weaponClassname == "" )
		return

	foreach ( var aliasBlock in IterateSettingsAssetArray( ItemFlavor_GetAsset( ability ), "skinAliases" ) )
	{
		asset characterSkinAsset = GetSettingsBlockAsset( aliasBlock, "characterSkin" )
		if ( characterSkinAsset == $"" )
			continue

		asset  viewModel = GetSettingsBlockAsset( aliasBlock, "viewModel" )
		asset  worldModel = GetSettingsBlockAsset( aliasBlock, "worldModel" )
		string skinName = GetSettingsBlockString( aliasBlock, "skinName" )

		if ( viewModel == $"" && worldModel == $"" && skinName == "" )
		{
			Assert( false, format( "AbilitySkinAliases: %s has a skin alias for %s that sets neither a model nor a skin name; ignoring.", ItemFlavor_GetAssetName( ability ), string( characterSkinAsset ) ) )
			continue
		}

		ItemFlavor ornull characterSkinOrNull = RegisterItemFlavorFromSettingsAsset( characterSkinAsset )
		if ( characterSkinOrNull == null )
			continue

		ItemFlavor characterSkin = expect ItemFlavor( characterSkinOrNull )

		AbilitySkinAlias alias
		alias.skinName = skinName

		Assert( ( worldModel != $"" && viewModel != $"" ) || ( worldModel == $"" ), format( "Invalid ability skin pair found - can't set only a worldModel override. %s - %s", ItemFlavor_GetAssetName( ability ), worldModel ) )
		if ( viewModel != $"" )
			alias.legendaryIndex = RegisterAbilityLegendaryModelPair( ability, weaponClassname, viewModel, worldModel )

		if ( !( ability in fileLevel.abilitySkinAliasMap ) )
			fileLevel.abilitySkinAliasMap[ability] <- {}

		Assert( !( characterSkin in fileLevel.abilitySkinAliasMap[ability] ), format( "Ability %s has duplicate skin aliases for %s", ItemFlavor_GetAssetName( ability ), ItemFlavor_GetAssetName( characterSkin ) ) )

		fileLevel.abilitySkinAliasMap[ability][characterSkin] <- alias
	}
}


int function RegisterAbilityLegendaryModelPair( ItemFlavor ability, string weaponClassname, asset viewModel, asset worldModel )
{
	if ( !( weaponClassname in fileLevel.classnameViewModelIndexMap ) )
		fileLevel.classnameViewModelIndexMap[weaponClassname] <- {}

	table< asset, int > viewModelIndexMap = fileLevel.classnameViewModelIndexMap[weaponClassname]

	if ( viewModel in viewModelIndexMap )
		return viewModelIndexMap[viewModel]

	int legendaryIndex = viewModelIndexMap.len()
	viewModelIndexMap[viewModel] <- legendaryIndex

	
	SetWeaponLegendaryModel( weaponClassname, legendaryIndex, viewModel, worldModel )

	return legendaryIndex
}


































































































#if DEV
void function DEV_DumpAbilitySkinAliases()
{
	printf( "=== Ability Skin Aliases ===" )
	foreach ( ItemFlavor ability, table< ItemFlavor, AbilitySkinAlias > aliasMap in fileLevel.abilitySkinAliasMap )
	{
		printf( "  %s (%s)", ItemFlavor_GetAssetName( ability ), CharacterAbility_GetWeaponClassname( ability ) )
		foreach ( ItemFlavor characterSkin, AbilitySkinAlias alias in aliasMap )
		{
			printf( "    %s -> legendaryIndex %d, skinName \"%s\"", ItemFlavor_GetAssetName( characterSkin ), alias.legendaryIndex, alias.skinName )
		}
	}
}
#endif
