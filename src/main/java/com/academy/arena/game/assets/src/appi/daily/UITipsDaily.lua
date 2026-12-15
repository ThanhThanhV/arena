local UITipsDaily = class("UITipsDaily",UIBase)

function UITipsDaily:onInit()
    self.csbPath = "res/ccs/UITipsDaily.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    self.configid = self._args.configid
    dump(self._args)
    self.Text_achieve_name = g_seekWidgetByName(self._root,"Text_achieve_name")
    self.Text_achieve_des = g_seekWidgetByName(self._root,"Text_achieve_des")
    self.Text_name_des = g_seekWidgetByName(self._root,"Text_name_des")
    self.Text_player_name = g_seekWidgetByName(self._root,"Text_player_name")
    self.Text_achieve_time = g_seekWidgetByName(self._root,"Text_achieve_time")
    self.advData = g_tab("TAB_AdvAchievement",tonumber(self.configid))
    self.Text_player_name:setString(self.data.name)
    self.Text_achieve_name:setString(self.advData.s_Name)
    self.Text_achieve_des:setString(self.advData.s_Des)
    self.Text_achieve_time:setString(os.date("%Y-%m-%d %H:%M %S", self.data.create_time))

end

return UITipsDaily