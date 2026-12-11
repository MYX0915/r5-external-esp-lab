global function NPCSpiderJungle_Init





const asset NPC_SPIDER_JUNGLE_MODEL = $"mdl/creatures/spider/spider_jungle.rmdl"
const asset NPC_SPIDER_JUNGLE_WEAPON = $"npc_weapon_spider_jungle"

struct {
	bool initialised = false
} file

void function NPCSpiderJungle_Init()
{
	if ( file.initialised )
		return

	file.initialised = true

	SetNPCAsset( eNPC.SPIDER_JUNGLE, eNPCAsset.BODY, NPC_SPIDER_JUNGLE_MODEL )
	SetNPCAsset( eNPC.SPIDER_JUNGLE, eNPCAsset.WEAPON_0, NPC_SPIDER_JUNGLE_WEAPON )










}





























