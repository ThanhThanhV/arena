local UIHookExp = class("UIHookExp",UIBase)

function UIHookExp:onInit()
    self.csbPath = "res/ccs/UIHookExp.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.item = {
        8001,8003,8004,8005
    }
    self.drop = {}
    self.drop2 = {}
    self.dropId = g_tab("TAB_Level",g_player.levelid,"HangUpReward")
    self.dropId2 = g_tab("TAB_Level",g_player.levelid+1,"HangUpReward")
    for i,v in ipairs(g_tabSrc("TAB_Drop")) do
       
        if self.dropId == v.DropID and table.indexOf(self.item,v.DropItemID) then
            self.drop[v.DropItemID] = v
        end
        if self.dropId2 == v.DropID and table.indexOf(self.item,v.DropItemID) then
            self.drop2[v.DropItemID] = v
        end
    end
    for i= 1,4 do
        local icon = g_seekWidgetByName(self._root,"Image_icon_"..i)
        
        g_loadTextureByCode(icon,"res/icon/Item/item_"..self.item[i]..".png",self)
        local num = g_seekWidgetByName(self._root,"Text_drop_"..i)
        if  self.drop[self.item[i]]   then
            num:setString(self.drop[self.item[i]].MinDropNum.."/m")
        else
            num:setString(0 .."/m") 
        end
        local num2 = g_seekWidgetByName(self._root,"Text_drop_next_"..i)
        if  self.drop[self.item[i]]   then
            num2:setString(self.drop[self.item[i]].MinDropNum.."/m")
        else
            num2:setString(0 .."/m") 
        end
    end

    self.nodes.Text_title:setString(g_tab("TAB_Level",g_player.levelid,"s_Name"))

    self:delayFunc(handler(self,self.close),1.5)
end

return UIHookExp