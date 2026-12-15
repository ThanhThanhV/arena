local UIActivitySupportBuy = class('UIActivitySupportBuy', ActBase)

function UIActivitySupportBuy:uiInit()
    self.csbPath = 'res/ccs/UIActivitySupportBuy.csb'
	self:createNode()
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item",handler(self,self.showAward))
    self.Panel_item_icon = g_seekWidgetByName(self._root,"Panel_item_icon")
    self.ListView_item = g_seekWidgetByName(self._root,"ListView_item")
    self.ListView_buy = g_seekWidgetByName(self._root,"ListView_buy")
    self.Text_price = g_seekWidgetByName(self._root,"Text_price")
    self.Button_buy = g_seekWidgetByName(self._root,"Button_buy",handler(self,self.buy))
    self.Text_limit_de = g_seekWidgetByName(self._root,"Text_limit_de")
    self.Text_limit = g_seekWidgetByName(self._root,"Text_limit")
    self.Text_buy = g_seekWidgetByName(self._root,"Text_buy")
    self.Panel_beauty_effect = g_seekWidgetByName(self._root,"Panel_beauty_effect")
    self.Image_name = g_seekWidgetByName(self._root,"Image_name")
end

function UIActivitySupportBuy:drawUI()
    dump("self.isBuyNow",self.isBuyNow)
    self.isBuyNow = false
    if self.notdraw == true then
        self.notdraw = false
        return 
    end
    dump(self.data)
    self.ListView_item:setTouchEnabled(false)
    self.parameters = self.data.parameters[1] or 102
    self.nodes.Panel_beauty_effect:removeAllChildren()
    local effect = GameEffect.createEffect(self,4, g_tab('TAB_Hearten', self.parameters, 'EffcetId'), nil, nil, false, true)
	effect:setScale(0.6)
	effect:setPosition(cc.p(self.nodes.Panel_beauty_effect:getContentSize().width / 2, 0))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_beauty_effect)
    g_loadTextureByCode(self.Image_name,"res/icon/ActivitySupport/activitysupport_short_"..self.parameters..".png",self)
    self.ListView_item:removeAllItems()
    self.index = 3
    if self.selectItem then
        self.index = self.selectItem.index
    end
    self.selectItem = nil
    for i,v in ipairs(self.data.rule) do
        local item = self.Panel_item:clone()
        item.index = i
        local Text_name = g_seekWidgetByName(item,"Text_name")
        local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
        local Image_no_select = g_seekWidgetByName(item,"Image_no_select"):show()
        local Image_item = g_seekWidgetByName(item,"Image_item")
        Text_name:setString(v.describe)
        g_setLabelScale(Text_name)
        item.data = v
        if not self.selectItem and i == self.index then
            self.selectItem = item
        else

        end
        g_loadTextureByCode(Image_item,"res/icon/ActivitySupport/support_item_"..v.condition[3]..".png",self)
        self.ListView_item:pushBackCustomItem(item)
    end

    self:showAward(self.selectItem)
end

function UIActivitySupportBuy:showAward(sender)
    if self.selectItem then
        g_seekWidgetByName(self.selectItem,"Image_select"):hide() 
        g_seekWidgetByName(self.selectItem,"Image_no_select"):show()      
    end
    self.selectItem = sender
    self.index = self.selectItem.index
    g_seekWidgetByName(sender,"Image_select"):show() 
    g_seekWidgetByName(sender,"Image_no_select"):hide()       
    
    self.ListView_buy:removeAllItems()
    if #sender.data.award <5 then
        local layout = nil
        local num = #sender.data.award
        local boder = 0 
        local rewardDataNum = #sender.data.award
        local margin = self.ListView_buy:getItemsMargin()
        self.ListView_buy:setTouchEnabled(false)
        local allMargin = (rewardDataNum - 1)*margin
        boder = (self.ListView_buy:getContentSize().width - allMargin - self.Panel_item_icon:getContentSize().width*rewardDataNum)/2
        for i,v in ipairs(sender.data.award) do
            local item = self.Panel_item_icon:clone()
            local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
            item:addChild(nitem)
            g_showItemTips(item,{configid = v.configid})
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.ListView_buy:getContentSize().width,self.Panel_item:getContentSize().height)
                self.ListView_buy:addChild(layout)
            end
            local x = (i-1)*(item:getContentSize().width + margin ) + boder
            item:setPosition(cc.p(x,25))
            layout:addChild(item)
        end
    else
        for i,v in ipairs(sender.data.award) do
            local item = self.Panel_item_icon:clone()
            local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
            item:addChild(nitem)
            g_showItemTips(item,{configid = v.configid})
            self.ListView_buy:pushBackCustomItem(item)
        end
    end
    
    self.payData = RechargeCache.getRechargeDataByChargeid(sender.data.condition[2])
    dump(self.payData)
    self.Text_limit:setString(sender.data.progress.."/"..sender.data.condition[1])
    self.Text_price:setString(string.format(g_getStrById(1682),sender.data.condition[4]/100 .."") )
    self.Text_buy:setString(g_getChannelPaypriceByPaydata(self.payData) )
    self.Button_buy.data = self.payData
    g_disGray(self.Button_buy)
    self.nodes.Image_sell:hide()
    self.Button_buy:show()
    self.Text_price:show()
    self.nodes.Image_4:show()
    if sender.data.progress >= sender.data.condition[1] then
        g_gray(self.Button_buy)
        self.nodes.Image_sell:show()
        self.Button_buy:hide()
        self.Text_price:hide()
        self.nodes.Image_4:hide()
    end
end

function UIActivitySupportBuy:buy(sender)
    -- dump(sender.d)
    dump(self.isBuyNow)
    if  self.isBuyNow and device.platform == "windows" then
        return 
    end
    self.isBuyNow = true
    local info = sender.data
    self.index = sender.index
    local args = {
            recharId = info.product, --商品id
            productName =info.title, --商品名
            productDes =info.describe, --商品描述
            price = info.price, -- 价格
            currency =info.currency, --币种 cyn  usd
            rechargeproduct = info.rechargeproduct,
            commodityid     = info.commodityid,
        }
    self.notdraw = true
    g_payFunc(args)
    
   
end

function UIActivitySupportBuy:update( )
    local str,senconds = g_getTimeLoadString(self.data.endtime)
	self.nodes.Text_time:setString(str)
end

function UIActivitySupportBuy:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            self.isBuyNow = false
            -- g_award(reader)
            if self.selectItem then
                self.selectItem.data.progress = self.selectItem.data.progress + 1
                self:showAward(self.selectItem)
            end
        end
	end
end

return UIActivitySupportBuy