global function CodeCallback_RegisterClass_C_Player
global function HasPlayerSettingMod

var function CodeCallback_RegisterClass_C_Player()
{
	C_Player.ClassName <- "C_Player"

	C_Player.classChanged <- true
	C_Player.cv <- null
}

bool function HasPlayerSettingMod( entity player, string mod )
{
	array<string> mods = player.GetPlayerSettingsMods()
	return mods.contains( mod )
}
