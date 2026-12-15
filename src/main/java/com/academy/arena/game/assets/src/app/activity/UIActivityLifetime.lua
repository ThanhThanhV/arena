local UIActivityLifetime = class("UIActivityLifetime",ActBase)

function UIActivityLifetime:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityLifetime.csb'
	self:createNode()

    self.Button_gift = g_seekWidgetByName(self._root,"Button_gift",handler(self,self.dayGift))
    self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.buyLife))
    self.Text_num = g_seekWidgetByName(self._root,"Text_num")
    self.Button_item = g_seekWidgetByName(self._root,"Button_item")
    self.Image_got = g_seekWidgetByName(self._root,"Image_got"):hide()
    self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.help))
    self.Text_qian = g_seekWidgetByName(self._root,"Text_qian")

    self.Panel_bubble_text = g_seekWidgetByName(self._root,"Panel_bubble_text"):show()
    self.Text_count_1 = g_seekWidgetByName(self.Panel_bubble_text,"Text_count_1")
    self.Text_tips_1 = g_seekWidgetByName(self.Panel_bubble_text,"Text_tips_1")
    self.Text_count = g_seekWidgetByName(self.Panel_bubble_text,"Text_count")
    self.Panel_bubble_text_1 = g_seekWidgetByName(self._root,"Panel_bubble_text_1"):hide()
    self.Panel_item_effect = g_seekWidgetByName(self._root,"Panel_item_effect")
    self.Image_get = g_seekWidgetByName(self._root,"Image_get"):hide()
    -- self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
end

function UIActivityLifetime:help(  )
    g_openDlgWithName("UIRule",DlgManager._border,{nil,self.reader.des})
end

function UIActivityLifetime:drawUI( ... )
    dump(self.data)
    self.dayData = {}
    self.buyData = {}
    self.AllItemData = {}
    for i,v in ipairs(self.data.rule) do
        if v.ruletype == 1002 then
            self.dayData = v
        elseif v.ruletype == 1035 then
            self.buyData = v
        elseif v.ruletype == 9008 then  
            self.AllItemData = v
        end
    end
    self:remReddot(self.Button_gift)
    -- self:remReddot(self.Button_item)
    self:addReddot(self.__cname, self.Button_gift, -20, -20, handler(self,self.dayGiftRot), 1)
    -- self:addReddot(self.__cname, self.Button_item, -20, -20, handler(self,self.itemRot), 1)
    self:showReddot()
    self.payData = RechargeCache.getRechargeDataByChargeid(self.buyData.condition[2])
    self.Text_qian:setString(g_getChannelPaypriceByPaydata(self.payData))
    self.Text_num:setString(math.min(self.AllItemData.progress,100))
    if self.dayData.rewardstatus ~= 0 then
        g_gray(self.Button_gift)
    else
        g_disGray(self.Button_gift)    
    end
    if self.buyData.progress == 0 or self.AllItemData.progress == 0 then
        g_showItemTips(self.Button_item,{configid = self.AllItemData.award[1].configid}) 
    else
        UIBase:addTouchEventListenerWithType(self.Button_item,handler(self,self.showItem))    
    end
    self.Panel_item_effect:removeAllChildren()
    self.Text_count_1:setPositionX(self.Text_num:getContentSize().width +self.Text_num:getPositionX() + self.Text_count_1:getContentSize().width/2 + 8 )
    if self.AllItemData.progress == 0 then
        self.Image_get:show()
        self.Panel_bubble_text:hide()
        self.Panel_bubble_text_1:show()
        g_gray(self.Button_item)
    else
        self.Image_get:hide()
        self.Panel_bubble_text:show()
        self.Panel_bubble_text_1:hide()
        
        g_disGray(self.Button_item)
    end
    self.Text_tips_1:setString(g_getStrById(3281))
    if self.buyData.progress > 0 and self.AllItemData.progress > 0 then
        local effect = GameEffect.createEffect(self,4, 39, nil, nil, false, true)
        effect:setPosition(cc.p(self.Panel_item_effect:getContentSize().width / 2, self.Panel_item_effect:getContentSize().height / 2))
        effect:setAnimation(0,"animation",true)
        effect:addTo(self.Panel_item_effect)
    end
    if self.buyData.progress ~= 0 then
        self.Image_got:show()
        self.Button_get:hide()
        self.Text_tips_1:setString(g_getStrById(3277))
        self.Button_gift:hide()
    else
        self.Panel_bubble_text:show()
        self.Panel_bubble_text_1:hide()    
    end
    if string.find(FAXINGNAME,"moya") and (g_language == 'gr' or g_language == 'fr') then
        self.nodes.Text_num_1:setString(2400)
end
end

function UIActivityLifetime:dayGiftRot()
    if self.dayData.rewardstatus == 0 then
        return true
    else
        return false    
    end
end
function UIActivityLifetime:itemRot()
    if self.buyData.progress > 0 and self.AllItemData.progress > 0  then
        return true
    else
        return false  
    end
end
function UIActivityLifetime:buyLife( ... )
    local info = self.payData
    local args = {
        recharId = self.payData.product, --商品id
        productName =self.payData.title, --商品名
        productDes =self.payData.describe, --商品描述
        price = self.payData.price, -- 价格
        currency =info.currency, --币种 cyn  usd
        rechargeproduct = info.rechargeproduct,
        commodityid     = info.commodityid,
    }
    dump(self.payData)
    g_payFunc(args)
end

function UIActivityLifetime:dayGift( ... )
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.data.gmid
    reader.index = self.dayData.index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityLifetime:showItem(  )
    if self.buyData.progress == 0 or self.AllItemData.progress == 0 then
        return 
    end
    local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
    reader.gmid = self.data.gmid
    reader.index = self.AllItemData.index
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ, reader)
end

function UIActivityLifetime:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            g_gray(self.Button_gift)
        end
        
    elseif msgId == msg_pb.MSGID_ACTIVITY_OPERATION_RESP then
        if reader.returncode == 0 then
            g_award(reader)  
        end
    end
end

return UIActivityLifetime