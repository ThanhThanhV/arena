local UIWelfareWeek = class("UIWelfareWeek",ActBase)

function UIWelfareWeek:uiInit( ... )
    self.csbPath = 'res/ccs/UIWelfareWeek.csb'
    self:createNode()
    
    
    -- self.nodes.Button_back:hide()
end

function UIWelfareWeek:sortData( ... )
    -- if not self.data then
    --     local data = ActivityCache.datacaches[self.gmid]
    --     self.data = {}
    --     self.data.rule = {}
    --     self.data.outside = data.outside
    --     self.data.inside = data.inside
    --     self.data.picture = data.picture
    --     self.data.gmid = data.gmid
    --     self.data.delayday = data.delayday
    --     self.data.activityid = data.activityid
    --     self.data.starttime = data.starttime
    --     self.data.endtime = data.endtime
    -- end
   
    
    -- for i,v in ipairs(self.data.rule) do
    --     local data = {}
    --     data.index = v.index
    --     data.rewardstatus = v.rewardstatus
    --     data.award = {}
        
    --     for _i,_v in ipairs(v.award) do
    --         local award = {}
    --         award.rewardtype = _v.rewardtype
    --         award.configid = _v.configid
    --         award.count = _v.count
    --         table.insert( data.award, award )
    --     end
    --     data.ruletype = v.ruletype
    --     data.condition = {}
    --     for _i,_v in ipairs(v.condition) do
    --         local condition = _v    
    --         table.insert( data.condition, condition )
    --     end
    --     data.progress = v.progress
    --     data.subid = v.subid
    --     data.describe = v.describe
    --     table.insert( self.data.rule, data )
    -- end
    dump(self.data)
    for i,v in ipairs(self.data.rule) do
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
    end
    table.sort( self.data.rule, function ( a,b )
        return g_sort_table_min(a,b,{"sort","index"})
    end )

    -- dump(self.data.rule)
end

function UIWelfareWeek:update(  )
    local str,senconds = g_getTimeLoadString(self.data.endtime)
    self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
end

function UIWelfareWeek:backendUpdate()
    if self.notdraw == true then  --领奖后，屏蔽cache的主动刷新
        -- self.notdraw = false
        return
    end
    self.reader         = ActivityCache.datacaches[self.gmid]
    self:initData()
    -- if self.needDraw then
        self:drawUI()
end

function UIWelfareWeek:drawUI()
    if self.notdraw == true then  --领奖后，屏蔽cache的主动刷新
        -- self.notdraw = false
        return
    end
    
    --print("res/icon/UIActivity/activtiy_pub_"..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid..".png")
    g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_"..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid..".png",self)
    -- self.nodes.ListView_rally:removeAllItems()
    -- for i,v in ipairs(self.data.rule) do
    --     local item = self.nodes.Panel_rally:clone()
    --     item.data = v
    --     item.index = v
    --     self:updateItem2(item)
    --     self.nodes.ListView_rally:pushBackCustomItem(item)
    -- end
    if #self.nodes.ListView_rally:getItems() == 0 then
        self:sortData()
        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_rally, -- 列表
            num = 1, --每行多少列
            datas = self.data.rule, --所有数据
            item = self.nodes.Panel_rally, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItem2), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #self.data.rule, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
    else
        self.nodes.ListView_rally.datas = self.data.rule
        for i,v in ipairs(self.nodes.ListView_rally.cells) do
            if v ~= "nil" then
                v.data = self.data.rule[i]
            end
            self:updateItem2(v)
        end
    end
end    

function UIWelfareWeek:updateItem2(item)
    if item == 'nil' then
        return
    end
    local v = item.data
    local ListView_item = g_seekWidgetByName(item,"ListView_item")
    local Button_go = g_seekWidgetByName(item,"Button_go")
    local Button_get = g_seekWidgetByName(item,"Button_get")
    local Text_progress = g_seekWidgetByName(item,"Text_progress")
    local Text_go = g_seekWidgetByName(item,"Text_go")
    -- local Text_des = g_seekWidgetByName(item,"Text_des")
    -- Text_des:setString(v.describe)
    Button_get:hide()
    UIBase:addTouchEventListenerWithType(Button_go,handler(self,self.goPay))
    local payData = {}
    if v.ruletype == 1035 then
        payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])
    end
    -- dump(v.condition[2])
    Button_go.d = v
    Button_go.data = payData
    if v.ruletype == 1002  then
        Text_go:setString(g_getStrById(2813))
        if v.rewardstatus >0 then
            Button_go:setEnabled(false)
            g_gray(Button_go)
        end
    else
        Text_go:setString(g_getChannelPaypriceByPaydata(payData) )
        if v.condition[1] <= v.progress then
            Button_go:setEnabled(false)
            g_gray(Button_go)
        end
    end
    if v.ruletype == 1002 then
        Text_progress:setString(string.format( g_getStrById(969),math.max( 0,v.condition[1] - v.progress ) ))
    else
        Text_progress:setString(string.format(g_getStrById(969),v.condition[1] - v.progress ))
    end

    ListView_item:removeAllItems()
    for i_,v_ in ipairs(v.award) do
        local nitem = G_ItemAll:icon({configid = v_.configid,netData = v_})
        local item = self.nodes.Panel_item:clone()
        item:addChild(nitem)
        g_showItemTips(item,{configid = v_.configid})
        ListView_item:pushBackCustomItem(item)
    end
    Button_go.index = item.index
end
function UIWelfareWeek:goPay(sender)
    -- dump(sender.d)
    if sender.d.ruletype ~= 1002 then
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
        self.buyData = sender.d


    else
        self.index = sender.index
        local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
        reader.gmid = self.gmid
        reader.index = sender.d.index
        reader.count = 1
        NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
    end
    self.notdraw = true
    -- for i,v in ipairs(self.nodes.ListView_rally:getItems()) do
    --     if v.index == sender.index then
    --         self.buyItem = v
    --         break
    --     end
    -- end

end
function UIWelfareWeek:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            -- g_award(reader)
            -- if self.index then
                -- self.data.rule[self.index ].progress = self.data.rule[self.index ].progress + 1
                -- self:drawUI()
            -- end
           
            for i,v in ipairs(self.data.rule) do
                if v.index ==reader.index then
                    v.progress = v.progress + 1
                    -- v.rewardstatus = 1
                    if v.ruletype == 1002 then
                        v.rewardstatus = 1
                    end
                    -- self.buyItem.data = v
                    -- self:updateItem2(self.buyItem)
                    -- self:drawUI()
                    break
                end
            end
            self.nodes.ListView_rally.datas = self.data.rule
            if self.nodes.ListView_rally.cells then
                for i,v in ipairs(self.nodes.ListView_rally.cells) do
                    if v ~= "nil" then
                        v.data = self.data.rule[i]
                    end
                    self:updateItem2(v)
                end
            end
            -- self:drawUI()
        end
	end
end

return UIWelfareWeek