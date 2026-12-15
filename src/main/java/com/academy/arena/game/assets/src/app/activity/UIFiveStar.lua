local UIFiveStar = class("UIFiveStar", ActBase)

function UIFiveStar:uiInit( ... )
    self.csbPath = "res/ccs/UIFiveStar.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_2,"res/icon/UITitle/title_51.png",self)

    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))

    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.shar))
    self.Text_go = g_seekWidgetByName(self._root,"Text_go")
    self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
    self.Panel_array = g_seekWidgetByName(self._root,"Panel_array")
    self.Text_get_level = g_seekWidgetByName(self._root,"Text_get_level")
    self.isOpen = false
    self.isGetward = false
    

end

function UIFiveStar:drawUI( ... )

    
end

function UIFiveStar:setData(data,callBack)
    self.data = data
    printLog(self.data)
    self.Text_get_level:setString(self.data.rule[1].describe)
    self.Text_go:setString(g_getStrById(150))
    self.callBack = callBack
    if GameUserDefault.getString("fivestar_"..g_player.id) and GameUserDefault.getString("fivestar_"..g_player.id) == "true" then
        self.Text_go:setString(g_getStrById(126))
        self.isGetward = true
        self.Text_get_level:hide()
    end
    local margin = self.ListView_reward:getItemsMargin()
    local allMargin = (#self.data.rule[1].award - 1)*margin
    local boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_array:getContentSize().width*#self.data.rule[1].award)/2
    local layout = nil

    self.ListView_reward:removeAllChildren()
    for i,v in ipairs(self.data.rule[1].award) do
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.ListView_reward:getContentSize().width,self.ListView_reward:getContentSize().height)
            self.ListView_reward:addChild(layout)
        end
        local item = self.Panel_array:clone()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = {count = v.count}})
        item:addChild(nitem)
        local x = (i-1)*(self.Panel_array:getContentSize().width + margin ) + boder
        item:setPosition(cc.p(x,0))
        layout:addChild(item)
        g_showItemTips(item,{configid = v.configid})
        -- local item = self.Panel_array:clone()
        -- local nitem = G_ItemAll:icon({configid = v.configid,netData = {count = v.count}})
        -- item:addChild(nitem)
        -- g_showItemTips(item,{configid = v.configid})
        -- self.ListView_reward:pushBackCustomItem(item)
    end
    if self.data.rule[1].rewardstatus ~= 0 then
        self.Text_go:setString(g_getStrById(150))
        self.isGetward = false
    end

end

function UIFiveStar:isgetawrad()
    g_delay(1,function ()
            self.isGetward = true
            self.Text_go:setString(g_getStrById(126))

        end)
end

function UIFiveStar:shar( ... )
    if not self.isGetward then
        local func = self.callBack
        if func then
            func()
        end
    else
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self.data.gmid
        reader.index = 1
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ,reader)

        ActivityCache.datacaches[self.data.gmid] = nil
        g_city_activity:drawEventsAct()
        self:close()
    end
end

return UIFiveStar