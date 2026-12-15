local UIActivityExtraCall = class("UIActivityExtraCall",ActBase)

function UIActivityExtraCall:uiInit()
    self.csbPath = 'res/ccs/UIActivityExtraCall.csb'
	self:createNode()
    self.ListView_gift = g_seekWidgetByName(self._root,"ListView_gift")
    self.Panel_gift = g_seekWidgetByName(self._root,"Panel_gift")
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
end    

function UIActivityExtraCall:closeUI( ... )
    if g_manager:find("UICall") then
        g_manager:find("UICall"):changeBackground()
    end
    self:close()
end

function UIActivityExtraCall:drawUI( ... )
    self.ListView_gift:removeAllChildren()
    self.ListView_gift:setTouchEnabled(false)
    -- dump(self.data)
    self.data = ActivityCache.getGmdataByPicidAndActid(ActBase.ACTID1026, 2)
    for i,v in ipairs(self.data.rule) do
        if v.index <= 3 then
         
            local item = self.Panel_gift:clone()
            local Text_name = g_seekWidgetByName(item,"Text_name")
            local Panel_1 = g_seekWidgetByName(item,"Panel_1"):hide()
            local Panel_2 = g_seekWidgetByName(item,"Panel_2"):hide()
            local Panel_3 = g_seekWidgetByName(item,"Panel_3"):hide()
            
            local Button_buy = g_seekWidgetByName(item,"Button_buy",handler(self,self.goPay))
            local Image_daimon = g_seekWidgetByName(item,"Image_daimon")
            local Text_limit = g_seekWidgetByName(item,"Text_limit")
            local Text_buy = g_seekWidgetByName(item,"Text_buy")
            local Text_get = g_seekWidgetByName(item,"Text_get")
            Text_limit:setString(string.format(g_getStrById(270),v.progress.."/"..v.condition[1]) )
            local payData
            if v.ruletype == 1035 then
                Image_daimon:hide()
                Text_buy:hide()
                payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])
                Text_get:setString(string.format(g_getStrById(2256),  payData.price) )
            elseif v.ruletype == 1023 then
                Image_daimon:show()
                Text_get:hide()
                g_loadTextureByCode(Image_daimon,"res/icon/Item/item_"..g_tab("TAB_Item",v.cost[1].configid,"Icon")..".png",self)
                Text_buy:setString(v.cost[1].count.." "..g_getStrById(267) ) 
            end
            Text_name:setString(v.describe)
            Button_buy.payData = payData
            Button_buy.type = v.ruletype
            Button_buy.data = v
            if v.progress >= v.condition[1] then
                g_gray(Button_buy)
            end
            local node
            if #v.award>=3 then
                Panel_3:show()
                node = Panel_3
            elseif  #v.award==2 then
                Panel_2:show()
                node = Panel_2
            elseif  #v.award==1 then
                Panel_1:show()
                node = Panel_1
            end

            for i,v in ipairs(v.award) do
                local panel_item = g_seekWidgetByName(node,"Panel_item_"..i)
                if panel_item then
                    local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
                    panel_item:addChild(nitem)
                    g_showItemTips(panel_item,{configid = v.configid})
                end
            end

            self.ListView_gift:pushBackCustomItem(item)
        end
    end    
end


function UIActivityExtraCall:FormatUnixTime2Date(unixTime)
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

function UIActivityExtraCall:getTime()
    local time = self:FormatUnixTime2Date(g_server_time)
    local newHour = time.hour
    local newMin = time.minute
    local newSecond = time.second
    return g_server_time - newHour*3600 - newMin*60 - newSecond + 3600*24
end

function UIActivityExtraCall:goPay(sender)
    if sender.type == 1023 then
        if  ItemCache.getItemCount(sender.data.cost[1].configid) < sender.data.cost[1].count then
                dump(sender.data.cost[1].configid)
                g_showItemNotEnough(sender.data.cost[1].configid)
            return 
        end
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self.data.gmid
        reader.index = sender.data.index
        reader.count = 1
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
    else
        local info = sender.payData
        local args = {
                recharId = info.product, --商品id
                productName =info.title, --商品名
                productDes =info.describe, --商品描述
                price = info.price, -- 价格
                currency =info.currency, --币种 cyn  usd
                rechargeproduct = info.rechargeproduct,
                commodityid     = info.commodityid,
            }
        g_payFunc(args)
    end
    
end

function UIActivityExtraCall:update()
    local str,senconds = g_getTimeLoadString(self.data.endtime)
	self.nodes.Text_time:setString(g_getLeaveTimeH(self:getTime() - g_server_time))

    -- local str,senconds = g_getTimeLoadString(self.data.endtime)
	-- self.nodes.Text_time:setString( str)
end

function UIActivityExtraCall:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 1 then
            self:drawUI()
        end
    elseif msgId == msg_pb.MSGID_RECHARGE_BUY_RESP then
        if reader.returncode == 0 then
            -- NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)
            self:drawUI()
        end   
    elseif msgId == msg_pb.MSGID_ACTIVITY_GETDATA_RESP and reader.returncode == 0 then  		--活动领奖
        if reader.returncode == 0 then
            for i,v in ipairs(reader.list) do
                if v.activityid == 1026 then
                    self:drawUI()
                end
            end
        end     
    end
end

return UIActivityExtraCall