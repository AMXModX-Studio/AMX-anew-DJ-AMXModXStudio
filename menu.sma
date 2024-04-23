#include <amxmodx>
#include <fakemeta>
#include <reapi>

#define NAME "Bonus Menu"
#define VERSION "1.0"
#define AUTHOR "jbengine"


enum _: eData {
	ANEW,
	DJ
}
new Array:g_aSteamAccess; 
new g_aPlayerData[MAX_PLAYERS][eData];

new iFlag = ADMIN_LEVEL_E; // q
new g_iCostDJ = 20 // Цена двойного прыжка

new const BONUS_MENU_ID[] = "Show_BonusMenu";
new g_iMenuBonus;

native aes_add_player_exp(id,exp,override = 0);

public plugin_init() {
	register_plugin(NAME, VERSION, AUTHOR);

	new const cmds[][] = {"team_say /bonus", "say /bonus", "bonus"};

	for(new i = 0; i < sizeof(cmds); i++) {
		register_clcmd(cmds[i], "@Command_BonusMenu")
	}

	g_iMenuBonus = register_menuid(BONUS_MENU_ID);
	register_menucmd(g_iMenuBonus, (1<<0|1<<1|1<<9), "@Handle_BonusMenu");

	g_aSteamAccess = ArrayCreate(32, 0);

	RegisterHookChain(RG_CSGameRules_RestartRound, "@CSGameRules_RestartRound_Pre", false);
	RegisterHookChain(RG_CBasePlayer_Jump, "@CBasePlayer_Jump", true);
}

public @Command_BonusMenu(iPlayer) {
	if ( get_user_flags(iPlayer) & iFlag ) return Show_BonusMenu(iPlayer);
	return 0;
}

Show_BonusMenu(iPlayer) {
	new szMenu[512], iKeys = (1<<9), 
	iLen = formatex(szMenu, charsmax(szMenu), "\yBonus Menu^n^n");

	iLen += formatex(szMenu[iLen], charsmax(szMenu) - iLen, 
	"%s1. %s10 anew^n", 
	g_aPlayerData[iPlayer][ANEW] ? "\d" : "\r", 
	g_aPlayerData[iPlayer][ANEW] ? "\d" : "\w");
	if(!g_aPlayerData[iPlayer][ANEW]) iKeys |= (1<<0);

	iLen += formatex(szMenu[iLen], charsmax(szMenu) - iLen, 
	"%s2. %sДвойной прыжок \w[%s\w]^n", 
	g_aPlayerData[iPlayer][DJ] ? "\d" : "\r", 
	g_aPlayerData[iPlayer][DJ] ? "\d" : "\w",
	g_aPlayerData[iPlayer][DJ] ? "\rКуплен" : "%s", 
	get_member(iPlayer, m_iAccount) >= g_iCostDJ ? "\y%d" : "\r%d", 
	g_iCostDJ);
	if(!g_aPlayerData[iPlayer][DJ] && get_member(iPlayer, m_iAccount) >= g_iCostDJ) 
		iKeys |= (1<<0);

	iLen += formatex(szMenu[iLen], charsmax(szMenu) - iLen, "^n\r0. Выход");

	return show_menu(iPlayer, iKeys, szMenu, -1, BONUS_MENU_ID);
}

public @Handle_BonusMenu(iPlayer, iKey) {
	switch(iKey) {
		case 0: {
			aes_add_player_exp(iPlayer, 10);
			g_aPlayerData[iPlayer][ANEW]++;
			return Show_BonusMenu(iPlayer);
		}
		case 1: {
			g_aPlayerData[iPlayer][DJ]++;
			new sSteam[32]; get_user_authid(iPlayer, sSteam, charsmax(sSteam))
			ArrayPushString(g_aSteamAccess, sSteam)
			new iAccount = get_member(iPlayer, m_iAccount);
			set_member(iPlayer, m_iAccount, iAccount - g_iCostDJ);
			return Show_BonusMenu(iPlayer);
		}
	}
	return PLUGIN_HANDLED;
}

public client_putinserver(iPlayer) {
	g_aPlayerData[iPlayer][ANEW] = 0;
	g_aPlayerData[iPlayer][DJ] = fnFindSteam(iPlayer);
}

fnFindSteam(iPlayer) {
	new sSteam[32];
	get_user_authid(iPlayer, sSteam, charsmax(sSteam));
	if (ArrayFindString(g_aSteamAccess, sSteam) == -1) return 0;
	return 1;
}

@CSGameRules_RestartRound_Pre() {
	for(new i = 0; i < MaxClients; i++) {
		g_aPlayerData[i][ANEW] = 0;
	}
}

public @CBasePlayer_Jump(iPlayer) {
	if (!g_aPlayerData[iPlayer][DJ])
		return;
	
	if(~pev(iPlayer, pev_oldbuttons) & IN_JUMP)
	{
		new iFlags = pev(iPlayer, pev_flags);
		if(iFlags & (FL_ONGROUND|FL_CONVEYOR))
		{
			new Float:vecVelocity[3];
			pev(iPlayer, pev_velocity, vecVelocity);
			vecVelocity[2] = 500.0;
			set_pev(iPlayer, pev_velocity, vecVelocity);
			return;
		}
		if(~iFlags & (FL_ONGROUND|FL_CONVEYOR|FL_INWATER))
		{
			new Float:vecVelocity[3];
			pev(iPlayer, pev_velocity, vecVelocity);
			vecVelocity[2] = 450.0;
			set_pev(iPlayer, pev_velocity, vecVelocity);
		}
	}
	else if(pev(iPlayer, pev_flags) & (FL_ONGROUND|FL_CONVEYOR))
	{
		new Float:vecVelocity[3];
		pev(iPlayer, pev_velocity, vecVelocity);
		vecVelocity[2] = 250.0;
		set_pev(iPlayer, pev_velocity, vecVelocity);
		set_pev(iPlayer, pev_gaitsequence, 6);
	}
}