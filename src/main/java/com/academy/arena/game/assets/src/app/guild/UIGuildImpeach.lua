local UIGuildImpeach = class("UIGuildImpeach",UIBase)

function UIGuildImpeach:onInit()
    self.csbPath = "res/ccs/UIGuildImpeach.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_28.png",self)
    g_seekWidgetByName(self._root,"Text_tips")
    self.Button_impeach = g_seekWidgetByName(self._root,"Button_impeach",handler(self,self.impeach))
end

function UIGuildImpeach:impeach()
    
    if ItemCache.getItemCount(8002) < g_tab("TAB_GlobleValue",10004,"Value") then
        g_showItemNotEnough(8002)
        return 
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_IMPEACH_REQ)
    self:close()
end

return UIGuildImpeach