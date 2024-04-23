#include <amxmodx>
#include <reapi>

#define NAME "Bonus Menu"
#define VERSION "1.0"
#define AUTHOR "jbengine"

new g_aSteamAccess[MAX_PLAYERS][2];
new iFlag = ADMIN_LEVEL_E // q
new const BONUS_MENU_ID[] = "Show_BonusMenu";
new g_iMenuBonus;

public plugin_init() {
    register_plugin(NAME, VERSION, AUTHOR);
    new const cmds[][] = {"team_say /bonus", "say /bonus", "bonus"}
    for(new i = 0; i < sizeof(cmds[i]); i++) {
        register_clcmd(cmds[i], "@Command_BonusMenu")
    }
    g_iMenuBonus = register_menuid(BONUS_MENU_ID);
    register_menucmd(g_iMenuBonus, (1<<0|1<<1|1<<9), "@Handle_BonusMenu");
}

public @Command_BonusMenu(iPlayer) {
    if ( get_user_flags(iPlayer) & iFlag ) return Show_BonusMenu(iPlayer);
    return;
}