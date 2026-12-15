local UIActivityTitlePrefer = class("UIActivityTitlePrefer",ActBase)

function UIActivityTitlePrefer:uiInit( ... )
    self.csbPath = 'res/ccs/UIActivityTitlePrefer.csb'
    self:createNode()
    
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
        -- if data.rewardstatus == 0 then
        --     data.tableSort = i
        -- else
        --     data.tableSort = 100 + i    
        -- end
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
    self.rule = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.openHelp))
    -- self.nodes.Button_back:hide()
end

function UIActivityTitlePrefer:openHelp( ... )
    g_openDlgWithName("UIRule",nil,{58})
end

function UIActivityTitlePrefer:update(  )
    local str,senconds = g_getTimeLoadString(self.data.endtime)
    self.nodes.Text_residuals:setString(string.format(g_getStrById(1405), str))
end

function UIActivityTitlePrefer:drawUI()
    
    g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_"..ActivityCache.getActivityDesp(self.data.activityid, self.data.picture).Pictureid..".png",self)
    self.nodes.ListView_rally:removeAllItems()
    table.sort( self.data.rule, function (a,b  )
        return g_sort_table_min(a,b,{"rewardstatus","index"})
    end )
    for i,v in ipairs(self.data.rule) do
        local item = self.nodes.Panel_rally:clone()
        local ListView_item = g_seekWidgetByName(item,"ListView_item")
        -- local Button_go = g_seekWidgetByName(item,"Button_go")
        local Button_get = g_seekWidgetByName(item,"Button_get")
        local Button_go = g_seekWidgetByName(item,"Button_go"):hide()
        local Text_progress = g_seekWidgetByName(item,"Text_progress")
        local Text_go = g_seekWidgetByName(item,"Text_get")
        local Image_get = g_seekWidgetByName(item,"Image_get")
        local Text_mission = g_seekWidgetByName(item,"Text_mission")
        Text_mission:setString(v.describe)
        -- Button_get:hide()
        local payData = RechargeCache.getRechargeDataByChargeid(v.condition[2])
        dump(v.condition[2])
        Button_get.data = payData
        Text_go:setString(g_getChannelPaypriceByPaydata(payData) )
        Text_progress:setString(string.format(g_getStrById(969),v.condition[1] - v.progress ))
        if v.condition[1] <= v.progress then
            g_gray(Button_get)
            Button_get:hide()
            Image_get:show()
        end
        local hreoCount = 0
        for i_,v_ in ipairs(v.award) do
            local nitem = G_ItemAll:icon({configid = v_.configid,netData = v_})
            if  g_tab("TAB_Item",v_.configid,"ItemType") == 5001 then
                hreoCount = v_.count + hreoCount
            end
            local item = self.nodes.Panel_item:clone()
            item:addChild(nitem)
            g_showItemTips(item,{configid = v_.configid})
            ListView_item:pushBackCustomItem(item)
        end
        Button_get.index = i
        Button_get.hreoCount = hreoCount
        UIBase:addTouchEventListenerWithType(Button_get,handler(self,self.goPay))
        self.nodes.ListView_rally:pushBackCustomItem(item)
    end
end    
function UIActivityTitlePrefer:goPay(sender)
    if sender.hreoCount ~= 0 and #HeroCache.heroInfo + sender.hreoCount > g_player.maxHeros  then
        g_showTipsById(4396)
    end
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
end
function UIActivityTitlePrefer:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            if self.index then
                self.data.rule[self.index ].progress = self.data.rule[self.index ].progress + 1
                self:drawUI()
            end
        end
	end
end

return UIActivityTitlePrefer