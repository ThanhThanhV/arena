local UIWelfareFund = class("UIWelfareFund",ActBase)

function UIWelfareFund:uiInit()
    self.csbPath = 'res/ccs/UIWelfareFund.csb'
	self:createNode()
	-- self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    -- self:addTouchEventListenerWithType(self.nodes.Button_details, handler(self, self.showDetails))
    if GAME_NAME == "xiyou" then
    else
        self.nodes.Button_back:hide()
    end
    -- local data = ActivityCache.datacaches[self.gmid]
    
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UIActivity/activtiy_pub_7.png",self)
end

function UIWelfareFund:initData( ... )
    local data = self.reader
    -- printLog(data)
    self.data = {}
    self.data.rule = {}
    self.paydata = {}
    self.shopData = {}
    self.isOpen = false
    for i,v in ipairs(data.rule) do
        local data = {}
        data.index = v.index
        data.rewardstatus = v.rewardstatus
        data.progress = v.progress
        data.subid = v.subid
        data.describe = v.describe
        data.ruletype = v.ruletype

        data.award = {}
        for _i,_v in ipairs(v.award) do
            local award = {}
            award.rewardtype = _v.rewardtype
            award.configid = _v.configid
            award.count = _v.count
            -- data.award = award
            table.insert( data.award, award )
        end
        
         
        data.condition = {}
        for _i,_v in ipairs(v.condition) do
            local condition = _v
            if  data.ruletype == 1035 and _i == 2  then
                -- for k,p in ipairs(RechargeCache.rechargelist) do
                --     if p.activityid ==  then
                --         -- data.price = p.price
                        self.shopData = RechargeCache.getRechargeDataByChargeid(_v)
                --     end
                -- end
                
            end
            if data.ruletype == 1035 then
                if _i == 1 then
                    if v.progress >= _v then
                        self.isOpen = true
                    end
                end
            end
            -- if  data.ruletype ~= 1033 and data.ruletype ~= 1001 and _v ~= 0 and v.progress >= _v   then
            --     self.day = self.day + 1 -- 可领取
            -- end        
            table.insert( data.condition, condition )
        end
        
        
        if data.ruletype == 1035 then
            self.paydata = data
        end
        if data.ruletype == 4004 then
            table.insert( self.data.rule, data )
        end
        
    end
    for i,v in ipairs(self.data.rule) do
        if v.rewardstatus > 0  then
            v.sort = 10
        else
            v.sort = 1 
        end
    end
    table.sort( self.data.rule, function ( a,b )
        return g_sort_table_min(a,b,{"sort","index"})
    end )
    -- dump(self.data.rule)
end

function UIWelfareFund:drawUI()
    if self.notdraw == true then  --领奖后，屏蔽cache的主动刷新
        self.notdraw = false
        return
    end
    self:initData()
    self.nodes.Button_charge.data = self.shopData
    UIBase:addTouchEventListenerWithType(self.nodes.Button_charge,handler(self,self.goPay)) 
    if self.isOpen then
        g_gray(self.nodes.Button_charge)
    end
    self.nodes.Text_charge:setString(g_getChannelPaypriceByPaydata(self.shopData))
    self.nodes.ListView_list:removeAllItems()
    -- table.sort( self.data.rule,function(a,b)    
    --     return a.condition[1] < b.condition[1]
    -- end )
    for i,v in ipairs(self.data.rule) do
        local item = self.nodes.Panel_list:clone()
        local Text_num = g_seekWidgetByName(item,"Text_num")
        local Text_amo = g_seekWidgetByName(item,"Text_amo")
        local Image_got = g_seekWidgetByName(item,"Image_got"):hide()
        local Image_not = g_seekWidgetByName(item,"Image_not"):hide()
        local Image_dia = g_seekWidgetByName(item,"Image_dia")
        g_loadTextureByCode(Image_dia,"res/icon/Item/item_"..g_tab("TAB_Item",v.award[1].configid,"Icon")..".png",self)
        g_showItemTips(Image_dia, {configid = v.award[1].configid})
        local Image_mond = g_seekWidgetByName(item,"Image_mond")
        -- g_loadTextureByCode(Image_mond,"res/icon/Item/item_"..g_tab("TAB_Item",v.award[2].configid,"Icon")..".png",self)
        local nitem = G_ItemAll:icon({configid = v.award[2].configid,netData = v.award[2]})
        Image_mond:addChild(nitem)
        nitem.Text_num:hide()
        nitem:setScale(0.8)
        g_showItemTips(Image_mond, {configid = v.award[2].configid})
        local Button_no = g_seekWidgetByName(item,"Button_no")
        local Button_yes = g_seekWidgetByName(item,"Button_yes",handler(self,self.getAward))
        Button_yes.data = v
        Button_yes.item = item
        local Text_yes = g_seekWidgetByName(item,"Text_yes")
        local Text_lv = g_seekWidgetByName(item,"Text_lv")
        local Image_lv_light_bg = g_seekWidgetByName(item,"Image_lv_light_bg")
        local Image_lv_bg = g_seekWidgetByName(item,"Image_lv_bg")
        Text_lv:setString(v.describe)
        Text_num:setString("X"..v.award[1].count)
        Text_amo:setString("X"..v.award[2].count)
        if not self.isOpen then
            if g_player.lv < v.condition[1] then
                g_gray(Button_yes)
                Text_yes:setString(g_getStrById(1958))  
                if GAME_NAME == "xiyou" then
                    Text_lv:setColor(cc.c3b(108,104,103))
                    Image_lv_light_bg:hide()
                end
            else
                if GAME_NAME == "xiyou" then
                    Text_lv:setColor(cc.c3b(119,38,17))
                    Image_lv_light_bg:show()
                end
            end
            -- Button_yes:setBright(false)
        else
            if v.rewardstatus > 0 then
                -- Button_no:hide()
                -- g_gray(Button_yes)
                Button_yes:hide()
                Image_got:show()
                Text_yes:setString(g_getStrById(846))
            else
                Button_yes:show()
                -- Button_no:hide()
                g_gray(Button_yes)
                if v.progress >= v.condition[1] then
                    g_disGray(Button_yes) 
                else
                    Button_yes:hide()
                    Image_not:show()
                    Text_yes:setString(g_getStrById(1958))    
                end
            end  
        end
        
        
        self.nodes.ListView_list:pushBackCustomItem(item)
    end
end    

function UIWelfareFund:goPay(sender)
   
    local info = sender.data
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

function UIWelfareFund:getAward(sender)
    if not self.isOpen then
        g_showListTips(1864)
        return 
    end
    self.selectBtn = sender
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.gmid
    reader.index = sender.data.index
    reader.count = 1
    self.selectData = sender.data
    self.notdraw = true
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIWelfareFund:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP then
        -- for i,v in ipairs(self.reader.rule) do
        --     if v.index == reader.index then
        if reader.returncode == 0 then
            if self.reader.rule[reader.index] then
                if self.selectBtn then
                    self.reader.rule[reader.index].rewardstatus = reader.rewardstatus
                        -- break
                    -- end
                     local Image_got = g_seekWidgetByName(self.selectBtn.item,"Image_got"):show()
                -- end
                    self.selectData.rewardstatus = reader.rewardstatus
                    -- self:drawUI()
                    self.selectBtn:hide()
                    -- g_gray(self.selectBtn)
                end
            end
        end
    elseif msgId == msg_pb.MSGID_RECHARGE_BUY_RESP then
        if reader.returncode == 0 then
            self.isOpen = true
            -- self:drawUI()
            g_showTipsById(2158)
        end
    -- elseif msgid == msg_pb.MSGID_ACTIVITY_GETDATA_RESP and reader.returncode == 0 then
    --     if reader.returncode == 0 then
            
    --         for i,v in ipairs(reader.list) do
    --             if v.activityid == 1010 then
    --                 self.isOpen = true
    --                 self:drawUI()
    --             end
    --         end
            
           
    --     end
    end
end

return UIWelfareFund