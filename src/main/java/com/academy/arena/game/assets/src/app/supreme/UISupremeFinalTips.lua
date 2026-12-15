local UISupremeFinalTips = class("UISupremeFinalTips",UIBase)

function UISupremeFinalTips:onInit()
    self.csbPath = "res/ccs/UISupremeFinalTips.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
    self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goActive))
    self.Text_close = g_seekWidgetByName(self._root,"Text_close")
    self.lastCrossingTime = g_server_time + 5


    local award = g_tab("TAB_MainReminder",13003,"u_Reward")
    for i,v in ipairs(award) do
        local cell = self.Panel_item:clone()
        local nitem =G_ItemAll:icon({configid = v[1],netData = {}}) 
        cell:addChild(nitem)
        g_showItemTips(cell,{configid = v[1]})
        self.ListView_item:pushBackCustomItem(cell)
    end
end

function UISupremeFinalTips:goActive()
    -- g_openDlgWithName("UIArenaMain",DlgManager._ui,{selectPage = 2})
    g_openUIBySouceType(163)
    -- self:close()
end
function UISupremeFinalTips:update()
    if g_server_time - self.lastCrossingTime < 5 and self.lastCrossingTime ~= 0 then
        self.Text_close:setString(g_getStrById(74).."(".. (5-(g_server_time - self.lastCrossingTime)).."s)")
        g_gray(self.Button_close)
    else
        g_disGray(self.Button_close)
        self.Text_close:setString(g_getStrById(74))
    end
end
return UISupremeFinalTips
