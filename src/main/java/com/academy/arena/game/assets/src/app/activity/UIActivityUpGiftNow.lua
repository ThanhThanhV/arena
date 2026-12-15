local UIActivityUpGiftNow = class("UIActivityUpGiftNow",ActBase)

function UIActivityUpGiftNow:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityUpGiftNow.csb'
	self:createNode()
    self.Panel_good = g_seekWidgetByName(self._root,"Panel_good")
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_159.png",self)
    self.Image_gift_1 = g_seekWidgetByName(self._root,"Image_gift_1")
    self.Image_title_1 = g_seekWidgetByName(self._root,"Image_title_1")
    self.Button_look_1 = g_seekWidgetByName(self._root,"Button_look_1",handler(self,self.lookBox))
    self.Button_look_1.index = 1
    self.Image_gift_2 = g_seekWidgetByName(self._root,"Image_gift_2")
    self.Image_title_2 = g_seekWidgetByName(self._root,"Image_title_2")
    self.Button_look_2 = g_seekWidgetByName(self._root,"Button_look_2",handler(self,self.lookBox))
    self.Button_look_2.index = 2
    self.payData = self._args.payData
    self.ListView_goods_1 = g_seekWidgetByName(self._root,"ListView_goods_1")

    self.ListView_goods_2 = g_seekWidgetByName(self._root,"ListView_goods_2")

    self.pic = g_manager:find("UIActivityUpGift").picture
	g_loadTextureByCode(self.Image_gift_1,"res/icon/UIActivityUpGift/activityup_"..self.pic.."_2"..".png",self)
    -- g_loadTextureByCode(self.Image_gift_2,"res/icon/UIActivityUpGift/activityup_"..self.pic.."_1"..".png",self)

    self.nodes.Image_gift_1:getVirtualRenderer():setState(1)
    if self._args.jihuo ~= 0 then
        self.nodes.Image_gift_1:getVirtualRenderer():setState(0)
       
    end

    
    for i,v in ipairs(self._args.left) do
        local item = self.Panel_good:clone()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v.netData})
        g_showItemTips(item,{configid = v.configid})
        item:addChild(nitem)
        self.ListView_goods_1:pushBackCustomItem(item)
    end
    for i,v in ipairs(self._args.right) do
        local item = self.Panel_good:clone()
        local nitem = G_ItemAll:icon({configid = v.configid, netData = v.netData})
        g_showItemTips(item,{configid = v.configid})
        item:addChild(nitem)
        self.ListView_goods_2:pushBackCustomItem(item)
    end
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.buyGift))
    self.Text_go = g_seekWidgetByName(self._root,"Text_go")

    self.Text_go:setString(g_getChannelPaypriceByPaydata(self.payData))

    self.nodes.ListView_des:removeAllChildren()
    -- dump(g_manager:find("UIActivityUpGift").data.des)
    self.ruleDes = g_manager:find("UIActivityUpGift").data.des
    local rules = string.split(self.ruleDes, '|')
    for i,v in ipairs(rules) do
        local Panel_explain = self.nodes.Panel_des:clone()
        local Text_chat = g_seekWidgetByName(Panel_explain, "Text_rule")
        local context = v
        Text_chat:getVirtualRenderer():setMaxLineWidth(Text_chat:getContentSize().width)
		Text_chat:ignoreContentAdaptWithSize(true)
        Text_chat:setString(v)
        Panel_explain:setContentSize(Panel_explain:getContentSize().width,Text_chat:getContentSize().height+5   ) 
        Text_chat:setPositionY(Text_chat:getContentSize().height + (Panel_explain:getContentSize().height - Text_chat:getContentSize().height)/2)
        self.nodes.ListView_des:pushBackCustomItem(Panel_explain)
    end
end

function UIActivityUpGiftNow:lookBox(sender)
    local data = {}
    if sender.index == 1 then
        data = self._args.right
    else
        data = self._args.left
    end
    g_openDlgWithName("UIActivityUpGiftPreview",nil,data)
end

function UIActivityUpGiftNow:buyGift()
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
    g_payFunc(args)
end
function UIActivityUpGiftNow:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            if reader.gmid == self._args.gmid then
               self:close()
            end
        end
    end
end
return UIActivityUpGiftNow