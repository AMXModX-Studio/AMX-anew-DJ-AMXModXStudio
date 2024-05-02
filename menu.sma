#include <amxmodx>
#include <fakemeta>
#include <reapi>

#define NAME "Bonus Menu"
#define VERSION "1.0"
#define AUTHOR "jbengine"

enum _:AbilityData
{
	STEAM[32],
	ANEW,
	bool:Ability_ExtraJumpEnabled,
	Ability_ExtraJumpCount,
};

new Array:g_aSteamAccess; 
new g_aPlayerData[MAX_PLAYERS + 1][AbilityData];

new iFlag = ADMIN_LEVEL_E; // q
new g_iCostDJ = 20 // Цена двойного прыжка

new const BONUS_MENU_ID[] = "Show_BonusMenu";
new g_iMenuBonus;

native aes_set_player_bonus(player,bonus,bool:force = false);
native aes_get_player_bonus(player);

public plugin_init() {
	register_plugin(NAME, VERSION, AUTHOR);

	new const cmds[][] = {"team_say /bonus", "say /bonus", "bonus"};

	for(new i = 0; i < sizeof(cmds); i++) {
		register_clcmd(cmds[i], "@Command_BonusMenu")
	}

	g_iMenuBonus = register_menuid(BONUS_MENU_ID);
	register_menucmd(g_iMenuBonus, (1<<0|1<<1|1<<9), "@Handle_BonusMenu");

	g_aSteamAccess = ArrayCreate(AbilityData, 0);

	RegisterHookChain(RG_CSGameRules_RestartRound, "@CSGameRules_RestartRound_Pre", false);
	RegisterHookChain(RG_CBasePlayer_Killed, "@CBasePlayer_Killed_Post", true);
	RegisterHookChain(RG_CBasePlayer_Jump, "@CBasePlayer_Jump_Pre", false);
}

public @Command_BonusMenu(iPlayer) {
	if ( get_user_flags(iPlayer) & iFlag ) return Show_BonusMenu(iPlayer);
	return 0;
}

Show_BonusMenu(iPlayer) {
	new sCostDJ[5]; num_to_str(g_iCostDJ, sCostDJ, 5);
	new szMenu[512], iKeys = (1<<9), 
	iLen = formatex(szMenu, charsmax(szMenu), "\yBonus Menu^n^n");

	iLen += formatex(szMenu[iLen], charsmax(szMenu) - iLen, 
	"%s1. %s10 anew^n", 
	g_aPlayerData[iPlayer][ANEW] ? "\d" : "\r", 
	g_aPlayerData[iPlayer][ANEW] ? "\d" : "\w");
	if(!g_aPlayerData[iPlayer][ANEW]) iKeys |= (1<<0);

	iLen += formatex(szMenu[iLen], charsmax(szMenu) - iLen, 
	"%s2. %sДвойной прыжок \w[%s%s\w]^n", 
	g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled] ? "\d" : "\r", 
	g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled] ? "\d" : "\w",
	g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled] ? "\rКуплен" : 
	(aes_get_player_bonus(iPlayer) >= g_iCostDJ ? "\y" : "\r"), 
	g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled] ? "" : sCostDJ);
	if(!g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled] && aes_get_player_bonus(iPlayer) >= g_iCostDJ) 
		iKeys |= (1<<1);

	iLen += formatex(szMenu[iLen], charsmax(szMenu) - iLen, "^n\r0. Выход");

	return show_menu(iPlayer, iKeys, szMenu, -1, BONUS_MENU_ID);
}

public @Handle_BonusMenu(iPlayer, iKey) {
	switch(iKey) {
		case 0: {
			new iAccount = aes_get_player_bonus(iPlayer);
			aes_set_player_bonus(iPlayer, iAccount + 10);
			g_aPlayerData[iPlayer][ANEW] = !g_aPlayerData[iPlayer][ANEW];
			return Show_BonusMenu(iPlayer);
		}
		case 1: {
			g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled] = !g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled];
			new iAccount = aes_get_player_bonus(iPlayer);
			aes_set_player_bonus(iPlayer, iAccount - g_iCostDJ);
			return Show_BonusMenu(iPlayer);
		}
	}
	return PLUGIN_HANDLED;
}

public client_putinserver(iPlayer) {
	new sSteam[32]; get_user_authid(iPlayer, sSteam, charsmax(sSteam))
	g_aPlayerData[STEAM] = sSteam;
	new bool:FindPlayer = false;
	for (new i = 1; i <= ArraySize(g_aSteamAccess); i++) {
		new sData[AbilityData];
		ArrayGetArray(g_aSteamAccess, i, sData);
		if (equal(sSteam, sData[STEAM])) {
			g_aPlayerData[iPlayer][ANEW] = sData[ANEW];
			g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled] = sData[Ability_ExtraJumpEnabled];
			FindPlayer = true;
		}
	}
	if (!FindPlayer) {
		g_aPlayerData[iPlayer][ANEW] = g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled] = false;
	}
}

public client_disconnected(iPlayer) {
	new sSteam[32]; get_user_authid(iPlayer, sSteam, charsmax(sSteam))
	g_aPlayerData[STEAM] = sSteam;
	ArrayPushArray(g_aSteamAccess, g_aPlayerData[iPlayer]);
}

@CSGameRules_RestartRound_Pre() {
	for(new i = 0; i < MaxClients; i++) {
		g_aPlayerData[i][ANEW] = g_aPlayerData[i][Ability_ExtraJumpEnabled] = false;
	}
}

public @CBasePlayer_Jump_Pre(iPlayer) {
	new flags = get_entvar(iPlayer, var_flags);

	if (flags & FL_WATERJUMP)
		return;

	if (get_entvar(iPlayer, var_waterlevel) >= 2)
		return;

	new Float:vecVelocity[3];

	if (g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled])
	{
		if (!(flags & FL_ONGROUND))
		{
			if (!g_aPlayerData[iPlayer][Ability_ExtraJumpCount] && !(get_member(iPlayer, m_afButtonLast) & IN_JUMP))
			{
				get_entvar(iPlayer, var_velocity, vecVelocity);

				vecVelocity[2] = 250.0;
				g_aPlayerData[iPlayer][Ability_ExtraJumpCount]++;

				set_entvar(iPlayer, var_velocity, vecVelocity);
			}
		}
		else
			g_aPlayerData[iPlayer][Ability_ExtraJumpCount] = 0;
	}
}

public @CBasePlayer_Killed_Post(iPlayer) {
	g_aPlayerData[iPlayer][ANEW] = g_aPlayerData[iPlayer][Ability_ExtraJumpEnabled] = false;
}