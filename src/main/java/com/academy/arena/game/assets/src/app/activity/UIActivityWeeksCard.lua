local UIActivityWeeksCard = class("UIActivityWeeksCard",ActBase)

function UIActivityWeeksCard:uiInit()
    self.csbPath = 'res/ccs/UIActivityWeeksCard.csb'
    self:createNode()
    self.nodes.ListView_cards.inity = self.nodes.ListView_cards:getPositionY()
end

function UIActivityWeeksCard:drawUI()
    if self.notdraw then
        self.notdraw = nil
    end
    self.rule1035 = {}
    for i,v in ipairs(self.data.rule) do
        if v.ruletype == ActBase.RULE_1035 then
            table.insert(self.rule1035, v)
        end
    end
    self.nodes.ListView_cards:setTouchEnabled(#self.rule1035 > 2)
    if #self.rule1035 > 2 then
        self.nodes.ListView_cards:setPositionY(self.nodes.ListView_cards.inity)
    else
        self.nodes.ListView_cards:setPositionY(self.nodes.ListView_cards.inity - (self.nodes.ListView_cards:getContentSize().height - self.nodes.Image_card_bg:getContentSize().height * #self.rule1035) / 2)
    end
    dump(self.rule1035)
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_cards, -- 列表
        num = 1, --每行多少列
        datas = self.rule1035, --所有数据
        item = self.nodes.Image_card_bg, -- 需要多次创建的控件
        updateFunc = handler(self,self.drawItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.rule1035, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end    

function UIActivityWeeksCard:drawItem(item)
    g_loadTextureByCode(item, 'res/icon/UIActivityWeeksCard/activityweekscard_bg_'.. item.data.condition[6].. '.png', self)
    local Image_card = g_seekWidgetByName(item, 'Image_card')
    g_loadTextureByCode(Image_card, 'res/icon/UIActivityWeeksCard/activityweekscard_'.. item.data.condition[6].. '.png', self)
    local Image_word = g_seekWidgetByName(item, 'Image_word')
    g_loadTextureByCode(Image_word, 'res/icon/UIActivityWeeksCard/activityweekscard_word_'.. item.data.condition[6].. '.png', self)
    local Text_cost_num = g_seekWidgetByName(item, 'Text_cost_num')
    Text_cost_num:setString(string.format(g_getStrById(1213)..'/%s', item.data.progress, item.data.condition[1]))
    local ListView_goods = g_seekWidgetByName(item, 'ListView_goods')
    for i,v in ipairs(item.data.award) do
        local Panel_good = self.nodes.Panel_good:clone()
        Panel_good:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
        g_showItemTips(Panel_good, {configid = v.configid})
        ListView_goods:pushBackCustomItem(Panel_good)
    end
    local Text_num = g_seekWidgetByName(item, 'Text_num'):hide()
    local Image_item = g_seekWidgetByName(item, 'Image_item'):hide()
    local payData = RechargeCache.getRechargeDataByChargeid(item.data.condition[2])
    dump(payData)
    local Text_day = g_seekWidgetByName(item, 'Text_day')
    Text_day:setString(payData.describe)
    -- Text_day = g_createRichLabelByCopy(Text_day, payData.describe)
    g_setLabelScale(Text_day)
    local Text_last_num = g_seekWidgetByName(item, 'Text_last_num')
    Text_last_num:setString(string.format(g_getStrById(1682), item.data.condition[4]))
    local Text_buy = g_seekWidgetByName(item, 'Text_buy')
    Text_buy:setString(g_getChannelPaypriceByPaydata(payData) )
    local Button_buy = g_seekWidgetByName(item, 'Button_buy')
    Button_buy.payData = payData
    Button_buy.item = item
    self:addTouchEventListenerWithType(Button_buy, handler(self, self.goPay))
    if item.data.progress >= item.data.condition[1] then
        g_gray(Button_buy)
    end
end

function UIActivityWeeksCard:goPay(sender)
    self.item       = sender.item
    local args = {
        recharId            = sender.payData.product, --商品id
        productName         = sender.payData.title, --商品名
        productDes          = sender.payData.describe, --商品描述
        price               = sender.payData.price, -- 价格
        currency            = sender.payData.currency, --币种 cyn  usd
        rechargeproduct     = sender.payData.rechargeproduct,
        commodityid         = sender.payData.commodityid,
    }
    self.notdraw = true
    g_payFunc(args)
end

function UIActivityWeeksCard:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
        if self.item and self.data.gmid == reader.gmid and self.item.data.index == reader.index then
            for i,v in ipairs(self.rule1035) do
                if v.index == reader.index then
                    v.progress = v.progress + 1
                    break
                end
            end
            self.item.data.progress = self.item.data.progress + 1
            self:drawItem(self.item)
            self.item = nil
        end
    end
end

return UIActivityWeeksCard