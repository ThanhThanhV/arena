local UIArenaHighSettle = class("UIArenaHighSettle",UIBase)

function UIArenaHighSettle:onInit()
    self.csbPath = "res/ccs/UIArenaHighSettle.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    cc.UserDefault:getInstance():setStringForKey(g_player.id.."matchSettle",0)
    self.Text_rank = g_seekWidgetByName(self._root,"Text_rank")
    self.Text_rank_num = g_seekWidgetByName(self._root,"Text_rank_num")
    self.Text_matches = g_seekWidgetByName(self._root,"Text_matches")
    self.Text_matches_num = g_seekWidgetByName(self._root,"Text_matches_num")
    self.Text_win = g_seekWidgetByName(self._root,"Text_win")
    self.Text_win_num = g_seekWidgetByName(self._root,"Text_win_num")
    self.Text_player_win = g_seekWidgetByName(self._root,"Text_player_win")
    self.Text_des = g_seekWidgetByName(self._root,"Text_des")

    self.Text_rank_num:setString(ArenaHighCache.myRank)
    
    self.Text_matches_num:setString(ArenaHighCache.fight_count)
    self.Text_win_num:setString(ArenaHighCache.win_count)
    g_createRichLabelByCopy(self.Text_player_win,string.format(g_getStrById(1078),g_player.name))      
end

return UIArenaHighSettle