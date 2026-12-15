--位面商城
local UIActivityPoten = class('UIActivityPoten', ActBase)

function UIActivityPoten:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityPoten.csb'
    self:createNode()
    
    
    -- local str,senconds = g_getTimeLoadString(self.reader.endtime)
    -- self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
    -- self.nodes.Button_back:hide()
    g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_10.png",self)
end

function UIActivityPoten:update(  )
    -- self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), g_getLeaveTimeH(self.data.endtime - os.time()) ))
    local str,senconds = g_getTimeLoadString(self.reader.endtime)
    self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
end

function UIActivityPoten:initData( ... )
    local data = ActivityCache.datacaches[self.gmid]
    dump(self.gmid)
    self.data = {}
    self.data.rule = {}
    self.data.outside = data.outside
    self.data.inside = data.inside
    self.data.picture = data.picture
    self.data.gmid = data.gmid
    self.data.delayday = data.delayday
    self.data.activityid = data.activityid
    self.data.starttime = data.starttime
    self.data.endtime = data.endtime

    for i,v in ipairs(data.rule) do
        local data = {}
        data.index = v.index
        data.rewardstatus = v.rewardstatus
        data.award = {}
        
        for _i,_v in ipairs(v.award) do
            local award = {}
            award.rewardtype = _v.rewardtype
            award.configid = _v.configid
            award.count = _v.count
            -- data.award = award
            table.insert( data.award, award )
        end
        data.ruletype = v.ruletype
        data.condition = {}
        for _i,_v in ipairs(v.condition) do
            local condition = _v    
            table.insert( data.condition, condition )
        end
        data.progress = v.progress
        data.subid = v.subid
        data.describe = v.describe
        table.insert( self.data.rule, data )
    end
    
    for i,v in ipairs(self.data.rule) do
        if  v.ruletype == 1002    then
            if v.rewardstatus == 0 then
                v.sort = -1
            else
                v.sort = 10000 + v.index
            end
        else
            if  v.condition[1] - v.progress >0  then    
                v.sort = 10 + v.index
            else
                v.sort = 10000 + v.index
            end    
        end
    end
    table.sort( self.data.rule, function ( a,b )
        return g_sort_table_min(a,b,{"sort","index"})
    end )
end

function UIActivityPoten:drawUI()
    -- if self.notdraw == true then  --领奖后，屏蔽cache的主动刷新
    --     self.notdraw = false
    --     return
    -- end
    self:initData()
    g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_"..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid..".png",self)
    self.nodes.ListView_rally:removeAllItems()

    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_rally, -- 列表
        num = 1, --每行多少列
        datas = self.data.rule, --所有数据
        item = self.nodes.Panel_rally, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem1), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.data.rule, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)


end    
function UIActivityPoten:updateItem1( item )
    if not item or item == "nil" then
        return
    end    
    local item = item
    local v = item.data
    local ListView_item = g_seekWidgetByName(item,"ListView_item")
    local Button_get = g_seekWidgetByName(item,"Button_get"):hide()
    local Text_surplus = g_seekWidgetByName(item,"Text_surplus")
    local Text_get = g_seekWidgetByName(item,"Text_get")
    local Text_mission = g_seekWidgetByName(item,"Text_mission")
    local Text_go = g_seekWidgetByName(item,"Text_go")
    local Button_go = g_seekWidgetByName(item,"Button_go")
    Text_mission:setString(v.describe)
    local payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])
   
    -- dump(v.condition[2])
    Button_go.data = payData
    Text_get:setString(g_getChannelPaypriceByPaydata(payData) )
    Text_go:setString(g_getChannelPaypriceByPaydata(payData) )
    Text_surplus:setString(string.format(g_getStrById(969),v.condition[1] - v.progress ))
    UIBase:addTouchEventListenerWithType(Button_go,handler(self,self.goPay))
    if v.condition[1] <= v.progress then
        g_gray(Button_go)
    end
    -- dump(v.award)
    for i_,v_ in ipairs(v.award) do
        local nitem = G_ItemAll:icon({configid = v_.configid,netData = v_})
        local item = self.nodes.Panel_item:clone()
        item:addChild(nitem)
        g_showItemTips(item,{configid = v_.configid})
        ListView_item:pushBackCustomItem(item)
    end
    Button_go.index = i
    -- self.nodes.ListView_rally:pushBackCustomItem(item)
end

function UIActivityPoten:goPay(sender)
    local info = sender.data
    self.button = sender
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
function UIActivityPoten:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            if g_manager:find("UIActivityPoten") and self.button then
                -- g_gray(self.button)
                -- self.data.rule[self.index ].progress = self.data.rule[self.index ].progress + 1
            end
        end
    end
end

return UIActivityPoten