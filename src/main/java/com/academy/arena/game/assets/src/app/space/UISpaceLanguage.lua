local UISpaceLanguage = class("UISpaceLanguage",UIBase)

function UISpaceLanguage:onInit( ... )
    self.csbPath = "res/ccs/UISpaceLanguage.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_166.png",self)
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Panel_touch_selsct = g_seekWidgetByName(self._root,"Panel_touch_selsct",handler(self,self.changeLanguage))
    self.Panel_language_show = g_seekWidgetByName(self._root,"Panel_language_show"):hide()

    self.Button_pull_down = g_seekWidgetByName(self._root,"Button_pull_down")
    self.Button_reboot = g_seekWidgetByName(self._root,"Button_reboot",handler(self,self.sureChange))
    self.Panel_region_select = g_seekWidgetByName(self._root,"Panel_region_select")
    self.ListView_language = g_seekWidgetByName(self._root,"ListView_language")
    local data = g_tabSrc("TAB_Language")
    self.Text_language = g_seekWidgetByName(self._root,"Text_language")
    for i,v in ipairs(data) do
        local item = self.Panel_region_select:clone()
        local Text_name = g_seekWidgetByName(item,"Text_name")
        local Image_region_select = g_seekWidgetByName(item,"Image_region_select")
        Text_name:setString(v.s_Word)
        item.data = v
        Image_region_select:hide()
        if v.s_Type == g_language then
            Image_region_select:show()
            self.Text_language:setString(v.s_Word)
            self.selectItem = item
        end
        UIBase:addTouchEventListenerWithType(item,handler(self,self.selectLanguage))
        self.ListView_language:pushBackCustomItem(item)
    end
end

function UISpaceLanguage:changeLanguage()
    self.Panel_language_show:setVisible(not self.Panel_language_show:isVisible())
    print("123")
    if self.Panel_language_show:isVisible() then
        self.Button_pull_down:setScaleY(-1)
    else
        self.Button_pull_down:setScaleY(1)
    end
end

function UISpaceLanguage:selectLanguage(sender)
    if self.selectItem and self.selectItem == sender then
    else
        g_seekWidgetByName(sender,"Image_region_select"):show()
        if  self.selectItem then
            -- self.selectItem = sender
            g_seekWidgetByName(self.selectItem,"Image_region_select"):hide()
        end
        self.selectItem = sender
    
        self.Text_language:setString(sender.data.s_Word)
        self:changeLanguage()
    end
   
end

function UISpaceLanguage:sureChange()
    local type  = self.selectItem.data.s_Type
    if type == g_language then
       return 
    end
    -- g_reloadLanguage()
    -- display.removeSpriteFrames(g_getdecode("res/plist/common.plist"), g_getdecode("res/plist/common.png"))
    -- g_language = type
    -- GameUserDefault.setString("game_language",type)
    -- -- if device.platform == "android"  then
    --     g_openDlgWithName("UISureAgain", DlgManager._tips):setData( g_getStrById(3248) , function()
    --         os.exit()
    --     end ,true,nil,nil,nil,nil, true)
    -- -- else
        -- g_restart()
    -- -- end
    g_reLanguageStart(type, true, true)
end

return UISpaceLanguage