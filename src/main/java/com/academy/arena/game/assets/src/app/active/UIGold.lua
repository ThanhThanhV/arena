local UIGold = class("UIGold",UIBase)

function UIGold:onInit()
    self.csbPath = "res/ccs/UIGold.csb"
	self:createNode()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))

    self.goldData = g_tabSrc("TAB_Gold")
    self.Panel_base = g_seekWidgetByName(self._root,"Panel_base")
    self.Panel_high = g_seekWidgetByName(self._root,"Panel_high")
    self.Panel_super = g_seekWidgetByName(self._root,"Panel_super")

    self.panels = {self.Panel_base,self.Panel_high,self.Panel_super}

    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.showTips))
    self.Text_refresh_time = g_seekWidgetByName(self._root,"Text_refresh_time")

    self:addReddot(self.__cname, g_seekWidgetByName(self.nodes.Panel_base, 'Button_free'), -5, -3, ActivityCache.reddotFreeGold, 1)

    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GOLD_REQ)

    if GAME_NAME == "xiyou" then
        self.Panel_tree_effect = g_seekWidgetByName(self._root,"Panel_tree_effect")
        self.treeEffect = GameEffect.createEffect(self,4,47,nil,handler(self,self.endfunc),false)
        self.treeEffect:addTo(self.Panel_tree_effect)
        self.treeEffect:setPosition(self.Panel_tree_effect:getContentSize().width/2,self.Panel_tree_effect:getContentSize().height/2)
        self.treeEffect:setAnimation(0,"animation_1",true)

    end
end

function UIGold:endfunc( ... )
    self.treeEffect:setAnimation(0,"animation_1",true)
end

function UIGold:drawUI()
    for i,v in ipairs(self.panels) do
        local data = self.goldData[i]
        -- local Text_hangdes_1 = g_seekWidgetByName(v,"Text_hangdes_1")
        -- local Text_earnings_1 = g_seekWidgetByName(v,"Text_earnings_1")
        local Text_get_coin = g_seekWidgetByName(v,"Text_get_coin")
        local Button_cost = g_seekWidgetByName(v,"Button_cost",handler(self,self.getGoldCoin))
        Button_cost.data = data.u_Consume
        local Image_coin = g_seekWidgetByName(v,"Image_coin")
        local Text_cost_coin = g_seekWidgetByName(v,"Text_cost_coin")
        local Text_des_1 = g_seekWidgetByName(v,"Text_des_1")
        local Text_residuals = g_seekWidgetByName(v,"Text_residuals")
        local Image_get = g_seekWidgetByName(v,"Image_get")
        local Button_free = g_seekWidgetByName(v,"Button_free",handler(self,self.getGoldCoin))
        Button_free.data = data.u_Consume
        
        local time = data.Profit/60
        -- g_createRichLabelByCopy(Text_earnings_1,string.format(g_getStrById(971),time..".0"))
        for k,m in ipairs(self.goldList) do
            if m.id == i then
                Text_get_coin:setString(m.goldnum)
                Button_cost.id = m.id
                Button_free.id = m.id
                Text_residuals:setString(string.format(g_getStrById(969),m.count))
                if m.count > 0 then
                    Image_get:hide()
                    if #data.u_Consume == 0 then
                       Button_free:show()
                       Button_cost:hide()
                    else
                        -- g_loadTextureByCode(Image_coin,"res/icon/Item/item_"..g_tab("TAB_Item",data.u_Consume[1],"Icon")..".png")
                        Button_cost:show()
                        Button_free:hide()
                        Text_cost_coin:setString(data.u_Consume[2])
                    end
                else
                    Image_get:show()
                    Button_cost:hide()
                    Button_free:hide()
                end
            end
        end

    end
end

function UIGold:showTips( ... )
    g_openDlgWithName("UIRule",nil,{28})
end

function UIGold:getGoldCoin(sender)
    if #sender.data == 0 then
    else
        if ItemCache.getItemCount(sender.data[1])<sender.data[2] then
            g_showItemNotEnough(sender.data[1])
            return 
        end  
    end
    local reader = activity_pb.MSG_ACTIVITY_GETGOLD_REQ()
    reader.id = sender.id
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GETGOLD_REQ,reader)
    AudioUtils.playEffect("ui_getcoin")

    if GAME_NAME == "xiyou" then
        local Panel_goldget_effect = g_seekWidgetByName(sender:getParent(),"Panel_goldget_effect")
        Panel_goldget_effect:removeAllChildren()
        local treeEffect = GameEffect.createEffect(self,4,47)
        treeEffect:addTo(Panel_goldget_effect)
        treeEffect:setPosition(Panel_goldget_effect:getContentSize().width/2,Panel_goldget_effect:getContentSize().height/2)
        treeEffect:setAnimation(0,"animation_3",false)
    end
end

function UIGold:update()
    local time
    self.day = self:FormatUnixTime2Date(g_server_time)
    local hour = 0
    local day = self.day["day"]
    if self.day["hour"] >= 19 then
        hour = 0
        day = day + 1
    elseif self.day["hour"] >= 9 then
        hour = 19
    elseif self.day["hour"] >= 0 then
        hour = 9
    end
    local updateTime = os.time({year =self.day["year"],month =self.day["month"],day = day,hour = hour})
    if updateTime - g_server_time == 0 then
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_GOLD_REQ)
    end
    time = g_getLeaveTimeH(updateTime - g_server_time)
    self.Text_refresh_time:setString(string.format(g_getStrById(974),time))
end

function UIGold:FormatUnixTime2Date(unixTime)
    if unixTime and unixTime >= 0 then
        local tb = {}
        tb.year = tonumber(os.date("%Y",unixTime))
        tb.month =tonumber(os.date("%m",unixTime))
        tb.day = tonumber(os.date("%d",unixTime))
        tb.hour = tonumber(os.date("%H",unixTime))
        tb.minute = tonumber(os.date("%M",unixTime))
        tb.second = tonumber(os.date("%S",unixTime))
        return tb
    end
end

function UIGold:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_GOLD_RESP then
        if reader.returncode == 0 then
            self.goldList = {}
            for i,v in ipairs(reader.list) do
                local data = {}
                data.id = v.id
                data.count = v.count
                data.goldnum = v.goldnum
                table.insert(self.goldList,data)
            end
            dump(self.goldList)
            self:drawUI()
            -- self:showReddot()
        end
    elseif msgid == msg_pb.MSGID_ACTIVITY_GETGOLD_RESP then
        if reader.returncode == 0 then
            -- g_award(reader)
            for i,v in ipairs(reader.award) do
                local str = string.format( g_getStrById(1565),v.configid,v.count )
                local str2 = ""
                if g_getPlayerVipLevel() > 0 then
                     str2 = string.format( g_getStrById(1568),g_checkShowSvip( g_getPlayerVipLevel()) )
                end

                g_showListTips(str..str2,2)
            end
            for i,v in ipairs(self.goldList) do
                if v.id == reader.id then
                    v.count = reader.count
                end
            end
            self:drawUI()
            -- self:showReddot()
            if GAME_NAME == "xiyou" then
                self.treeEffect:setAnimation(0,"animation_2",false)
            end
        end
    end
end 

return UIGold