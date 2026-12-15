local UIArenaHighWiner = class("UIArenaHighWiner",UIBase)

function UIArenaHighWiner:onInit( ... )
    self.csbPath = "res/ccs/UIArenaHighWiner.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Text_times = g_seekWidgetByName(self._root,"Text_times")
    self.Panel_title_effect = g_seekWidgetByName(self._root,"Panel_title_effect")
    local effect  = GameEffect.createEffect(self,4,96,nil,nil,false,false)
    effect:addTo(self.Panel_title_effect)
	effect:setPosition(self.Panel_title_effect:getContentSize().width/2,self.Panel_title_effect:getContentSize().height/2)
	effect:setAnimation(0,"animation",false)
    cc.UserDefault:getInstance():setStringForKey(g_player.id.."matchEnd","0")
    -- cc.UserDefault:getInstance():setStringForKey(g_player.id.."ZonematchEnd","0")
    for i=1,3 do
        local player = g_seekWidgetByName(self._root,"Panel_"..i)
        local data = ArenaHighCache.ArenaMaininfo[i]
        if data  then
            local head = g_seekWidgetByName(player,"Image_head")
            local Text_player_name = g_seekWidgetByName(player,"Text_player_name")
            local Text_lv = g_seekWidgetByName(player,"Text_lv"):hide()
            g_setPlayerIcon(self,head,data.headid,data.frameid,nil,nil,data.lv)
            Text_lv:setString(data.lv)
            Text_player_name:setString(data.name)
        end
       
    end

    if ArenaHighCache.matchState == 5 or ArenaHighCache.matchState == 6  then
        self.Text_times:setString(string.format( g_getStrById(1083),os.date("%Y-%m-%d %H:%M %S", ArenaCache.starTime + 24*3600*2+ 22*3600) ))
    else
        self.Text_times:setString(string.format( g_getStrById(1083),os.date("%Y-%m-%d %H:%M %S", ArenaCache.starTime + 24*3600*5+ 22*3600) ))    
    end
end

return UIArenaHighWiner