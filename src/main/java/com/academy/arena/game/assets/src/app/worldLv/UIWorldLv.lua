local UIWorldLv = class("UIWorldLv",UIBase)

function UIWorldLv:onInit()
    self.csbPath = "res/ccs/UIWorldLv.csb"
    self:createNode()
    
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.Text_des_1 = g_seekWidgetByName(self._root,"Text_des_1")
    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")
    self.Text_des_3 = g_seekWidgetByName(self._root,"Text_des_3")
    self.Text_world_lv = g_seekWidgetByName(self._root,"Text_world_lv")
    self.Panel_tips = g_seekWidgetByName(self._root,"Panel_tips")
    if self._args.ischange then
        local Panel_tips = self.Panel_tips:clone()
        local Text_world_lv = g_seekWidgetByName(Panel_tips,"Text_world_lv"):hide()
        local Text_des_3 = g_seekWidgetByName(Panel_tips,"Text_des_3"):hide()
        local Text_des_1 = g_seekWidgetByName(Panel_tips,"Text_des_1")
        local Text_des_2 = g_seekWidgetByName(Panel_tips,"Text_des_2")
        -- self.Text_world_lv:hide()
        -- self.Text_des_3:hide()
        Text_des_1:setString(g_getStrById(4242))
        local rich_Text_des_2 ,calWidth = g_createRichLabelByCopy(Text_des_2,"")
        local width = Text_des_2:getContentSize().width + 10
        rich_Text_des_2:setString(string.format(g_getStrById(4243),CrosspvpCache.world_level))
        rich_Text_des_2:setContentSize(width,0)
        rich_Text_des_2:ignoreContentAdaptWithSize(false)
        rich_Text_des_2:formatText()
        local height = self.nodes.Image_share:getContentSize().height
        self.nodes.Image_share:setContentSize(self.nodes.Image_share:getContentSize().width + 5 , rich_Text_des_2:getContentSize().height + 120)
        self.nodes.ListView_tips:pushBackCustomItem(Panel_tips)
        self.nodes.ListView_tips:setPositionY(self.nodes.ListView_tips:getPositionY() + self.nodes.Image_share:getContentSize().height - height)
        -- dump(Panel_tips:getPosition())
        return
    end
    if g_player.worldLv then
        local Panel_tips = self.Panel_tips:clone()
        local Text_world_lv = g_seekWidgetByName(Panel_tips,"Text_world_lv")
        Text_world_lv:setString(g_player.worldLv)
        self.nodes.ListView_tips:pushBackCustomItem(Panel_tips)
    end
    
end

return UIWorldLv