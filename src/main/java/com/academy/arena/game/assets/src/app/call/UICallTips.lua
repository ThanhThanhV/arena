local UICallTips = class("UICallTips",UIBase)

function UICallTips:onInit(  )
    self.csbPath = "res/ccs/UICallTips.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.Button_base_look = g_seekWidgetByName(self._root,"Button_base_look",handler(self,self.openHero))
    self.Button_friend_look = g_seekWidgetByName(self._root,"Button_friend_look",handler(self,self.openHero))
    self.Button_high_look = g_seekWidgetByName(self._root,"Button_high_look",handler(self,self.openHero))
    self.Button_int_look = g_seekWidgetByName(self._root,"Button_int_look",handler(self,self.openHero))
    self.Button_base_look.index = 1
    self.Button_friend_look.index = 2
    self.Button_high_look.index = 3
    self.Button_int_look.index = 4
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_42.png",self)

end

function UICallTips:openHero(sender)
    if true then
        g_showListTips(161)
        return 
    end
    g_openDlgWithName("UICallShowTips",nil,sender.index)
end

return UICallTips
