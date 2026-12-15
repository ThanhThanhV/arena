local UIActivityTitleGrow = class("UIActivityTitleGrow",ActBase)

function UIActivityTitleGrow:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityTitleGrow.csb'
    self:createNode()
    ActivityCache.open1051 = true
end

function UIActivityTitleGrow:update(  )
    local str,senconds = g_getTimeLoadString(self.reader.endtime)
    self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
    if self.nodes.ListView_rally.cells then
        for i,v in ipairs(self.nodes.ListView_rally.cells) do
            if v ~= 'nil' and v.data then
                if v.data.ruletype == 1002 then
                    local str,senconds = g_getTimeLoadString(g_getAppointTimestamp(59, 59, 23))
                    g_seekWidgetByName(v, 'Text_surplus'):setString(string.format(g_getStrById(3267), str))
                else
                    local str,senconds = g_getTimeLoadString(v.data.condition[8] + v.data.condition[4] * 3600 * 24)
                    g_seekWidgetByName(v, 'Text_surplus'):setString(string.format(g_getStrById(3267), str))
                end
            end
        end
    end
end

function UIActivityTitleGrow:sortData( ... )
    self.viewrule = {}
    for i,v in ipairs(self.data.rule) do
        if v.condition[7] > 0 then
            for j,ru in ipairs(self.reader.rule) do
                if v.condition[7] == ru.index and ru.progress >= ru.condition[1] then
                    if  v.ruletype == 1002    then
                        if v.rewardstatus == 0 then
                            v.sort = -1
                        else
                            v.sort = 100 
                        end
                    else
                        if  v.condition[1] - v.progress >0  then    
                            v.sort = 10
                        else
                            v.sort = 100
                        end    
                    end
                    table.insert(self.viewrule, v)
                end
            end
        end
    end
    GameUserDefault.setString('actopen1051_'..g_player.id, #self.viewrule)
    if tonumber(GameUserDefault.getString('actopen1051_'..g_player.id)) ~= #self.viewrule then
        PushManager.push()
    end
    table.sort( self.viewrule, function ( a,b )
        return g_sort_table_min(a,b,{"sort","index"})
    end )
end

function UIActivityTitleGrow:drawUI()
    if self.notdraw == true then  --领奖后，屏蔽cache的主动刷新
        self.notdraw = false
        return
    end
    g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_"..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid..".png",self)
    if #self.nodes.ListView_rally:getItems() == 0 then
        self:sortData()
        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_rally, -- 列表
            num = 1, --每行多少列
            datas = self.viewrule, --所有数据
            item = self.nodes.Panel_rally, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItem2), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #self.viewrule, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    else
        self.nodes.ListView_rally.datas = self.viewrule
        for i,v in ipairs(self.nodes.ListView_rally.cells) do
            if v ~= "nil" then
                v.data = self.viewrule[i]
            end
            self:updateItem2(v)
        end
    end
end    

function UIActivityTitleGrow:updateItem2(item)
    if item == 'nil' then
        return
    end
    local v = item.data
    local prep
    print('v.condition[7]', v.condition[7])
    for i,ru in ipairs(self.reader.rule) do
        if v.condition[7] == ru.index then
            prep = ru
        end
    end
    local ListView_item = g_seekWidgetByName(item,"ListView_item")
    local Button_go = g_seekWidgetByName(item,"Button_go"):hide()
    local Button_get = g_seekWidgetByName(item,"Button_get")
    local Text_progress = g_seekWidgetByName(item,"Text_progress")
    local Text_go = g_seekWidgetByName(item,"Text_go")
    local Text_get = g_seekWidgetByName(item,"Text_get")
    local Text_14 = g_seekWidgetByName(item,"Text_14")
    local Text_mission = g_seekWidgetByName(item,"Text_mission")
    Text_mission:setString(v.describe)
    local payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])
    Button_get.data = payData
    Button_get.buydata = v
    print('v.ruletype, v.index', v.ruletype, v.index)
    Button_get.prep = prep
    Text_get:setString(g_getChannelPaypriceByPaydata(payData) )
    Text_progress:setString(string.format(g_getStrById(1213),v.condition[1] - v.progress ))
    UIBase:addTouchEventListenerWithType(Button_get,handler(self,self.goPay))
    Button_get.index = item.index
    if v.ruletype == 1002  then
        Text_get:setString(g_getStrById(2813))
         if v.rewardstatus >0 then
            g_gray(Button_get)
        end
        -- Text_progress:setString(string.format( g_getStrById(969),math.max( 0,v.condition[1] - v.progress ) ))
        Text_progress:setString('')
    else
        if v.condition[1] <= v.progress then
            g_gray(Button_get)
        end
    end
    ListView_item:removeAllItems()
    for i_,v_ in ipairs(v.award) do
        local nitem = G_ItemAll:icon({configid = v_.configid,netData = v_})
        local item = self.nodes.Panel_item:clone()
        item:addChild(nitem)
        g_showItemTips(item,{configid = v_.configid})
        ListView_item:pushBackCustomItem(item)
    end
end

function UIActivityTitleGrow:goPay(sender)
    if sender.buydata.ruletype == 1002 then
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self.data.gmid
        reader.index = sender.buydata.index
        print('sender.buydata.index', sender.buydata.index)
        reader.count = 1
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
    else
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
        g_payFunc(args)
        self.buyData = sender.buydata
    end
end

function UIActivityTitleGrow:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            for i,v in ipairs(self.viewrule) do
                if v.index == reader.index then
                    v.progress = v.progress + 1
                    if v.ruletype == 1002 then
                        v.rewardstatus = 1
                    end
                    self:drawUI()
                    break
                end
            end
        end
    end
end

return UIActivityTitleGrow