local UIActivityExtra = class("UIActivityExtra",ActBase)

function UIActivityExtra:uiInit()
    self.csbPath = 'res/ccs/UIActivityExtra.csb'
	self:createNode()
    self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
    self.Panel_gift = g_seekWidgetByName(self._root,"Panel_gift")
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    -- self.nodes.Text_time:setColor(g_convertColor('22FF42'))
    self:showReddot()
end

function UIActivityExtra:drawUI()
    self.ListView_list:removeAllChildren()
    -- self.ListView_list:setTouchEnabled(false)
    dump(self.data)


    for i,v in ipairs(self.data.rule) do
        local item = self.Panel_gift:clone()
        local Text_name = g_seekWidgetByName(item,"Text_name")
        -- local Text_tip = g_seekWidgetByName(item,"Text_tip")
        local Panel_effect = g_seekWidgetByName(item,"Panel_effect")
        local ListView_gift = g_seekWidgetByName(item,"ListView_gift")
        local Text_limit = g_seekWidgetByName(item,"Text_limit")
        local Text_price = g_seekWidgetByName(item,"Text_price")
        local Text_yuan = g_seekWidgetByName(item,"Text_yuan")
        local payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])
        local Button_buy = g_seekWidgetByName(item,"Button_buy",handler(self,self.goPay))
        local Text_buy = g_seekWidgetByName(item,"Text_buy")
        local Image_gift_bg = g_seekWidgetByName(item,"Image_gift_bg")
        local Image_got = g_seekWidgetByName(item,"Image_got")
        Button_buy.payData = payData
        Button_buy.data = v
        local title = string.split(v.describe,"/")
        Text_name:setString(title[1])
        -- Text_tip:setString(title[2])
        if v.progress < v.condition[1] or v.rewardstatus == 0 then
            Text_limit:setString(string.format(g_getStrById(270),v.progress .."/"..v.condition[1]) )
            Text_limit:show()
            Image_got:hide()
            Button_buy:show()
            
        else
            Text_limit:setString(string.format(g_getStrById(270),v.progress.."/"..v.condition[1]) )
            Text_limit:hide()
            Image_got:show()
            Button_buy:hide()
        end
        -- 
        -- Text_price:setString(v.condition[4]/100)
        -- Text_yuan:setString(string.format("%s", g_getCoinCharacterByCoin(payData.currency)) )
        if v.ruletype == 1002  then
            Text_name:enableOutline(g_convertColor('1562AE'), 2)
            -- Text_yuan:setString(string.format("%s%s", g_getCoinCharacterByCoin("cny"), 0))
            Text_buy:setString(string.format("%s%s", g_getCoinCharacterByCoin(payData), 0) )
             Image_gift_bg:loadTexture("ui_activityextra_6.png",1)
             self:addReddot(self.__cname, Button_buy, -25, -4,function ( ... )
                 -- body
                if v.rewardstatus == 0 then
                    return true
                end

             end)
            -- if v.rewardstatus >0 then
            --     Text_buy:setEnabled(false)
            --     g_gray(Text_buy)
            -- end
        else
            Text_buy:setString(g_getChannelPaypriceByPaydata(payData) )
            -- if v.condition[1] <= v.progress then
            --     Text_buy:setEnabled(false)
            --     g_gray(Text_buy)
            -- end
        end
        if v.ruletype == 1002 then
            if v.rewardstatus > 0 then
                g_gray(Button_buy)
            end
        else
            if v.progress >= v.condition[1] then
                g_gray(Button_buy)
            end
        end
        
        ListView_gift:setTouchEnabled(false)
        self:Itemlist(ListView_gift,v.award)
        self.ListView_list:pushBackCustomItem(item)
    end
end

function UIActivityExtra:getActExitTimes()
	for g,gmdata in pairs(ActivityCache.datacaches) do
		if gmdata.activityid == ActBase.ACTID1025 and gmdata.picture == 12 and ActivityCache.actIsOnline(gmdata.gmid) > 0 then
			return gmdata.endtime
		end
	end
	return 0
end

function UIActivityExtra:goPay(sender)
    if sender.data.ruletype == 1002 then
        self.index = sender.index
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self.gmid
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
        if self.reader.endtime <= g_server_time then
            g_showTipsById(3439)
            g_closeActivityView()
            PlayerCache.midnightRefresh()
            NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_LIST_REQ)             --获取活动列表
        else
            g_payFunc(args)
        end
    end
    
    self.buyData = sender.data
end

function UIActivityExtra:onMessage( msgId,reader )
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            for i,v in ipairs(self.data.rule) do
                if v.index == self.buyData.index then
                    v.progress = v.progress + 1
                    v.rewardstatus = 1
                    break
                end
            end
            self:drawUI()
        end
    end
end

function UIActivityExtra:Itemlist(node,award)
    local layout = nil
	local num = #award
    local boder = 0 
    local rewardDataNum = #award
    local margin = node:getItemsMargin()
	local allMargin = (rewardDataNum - 1)*margin
    boder = (node:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*rewardDataNum)/2
    for i,v in ipairs(award) do
        local item = self.Panel_item:clone()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        item:addChild(nitem)
        g_showItemTips(item,{configid = v.configid})
        node:pushBackCustomItem(item)
        -- if not layout then
        --     layout = ccui.Layout:create()
        --     layout:setContentSize(node:getContentSize().width,self.Panel_item:getContentSize().height)
        --     node:addChild(layout)
        -- end
        -- local x = (i-1)*(item:getContentSize().width + margin ) + boder
        -- item:setPosition(cc.p(x,0))
        -- layout:addChild(item)
    end
end

function UIActivityExtra:update()
    local str,senconds = g_getTimeLoadString(self.reader.endtime)
	self.nodes.Text_time:setString(g_getLeaveTimeH(self.reader.endtime - g_server_time + g_init_zone_time))
end

return UIActivityExtra