local UISupremeRewardBuy = class("UISupremeRewardBuy",UIBase)

function UISupremeRewardBuy:onInit( ... )
    self.csbPath = "res/ccs/UISupremeRewardBuy.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_160.png",self)
    self.ListView_list = g_seekWidgetByName(self._root,"ListView_reward_2")
    self.ListView_allow = g_seekWidgetByName(self._root,"ListView_reward_1")
    self.rawrd = {}
    self.Button_buy = g_seekWidgetByName(self._root,"Button_buy")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_1")

    for i,v in ipairs(g_tabSrc("TAB_StageClear")) do
        if v.Type == 10 then
            for i_,v_ in ipairs(v.u_Reward) do
                local data = {}
                data.configid = v_[1]
                data.itemNum = v_[2]
                data.star = g_tab("TAB_Item",v_[1],"Star")
                table.insert(self.rawrd,data)
            end
            
        end
    end

     self.rawrd = self:merge(self.rawrd)
    local layout = nil
    local num = 4
    local boder = 0 
    local rewardDataNum = #self.rawrd
    local margin = self.ListView_list:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    boder = (self.ListView_list:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*rewardDataNum)/2
    dump(self.rawrd)
    if #self.rawrd >=5  then
        for i,v in ipairs(self.rawrd) do
            local item = self.Panel_item:clone()
            local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
            item:addChild(nitem)
            g_showItemTips(item,{configid = v.configid})
            self.ListView_list:pushBackCustomItem(item)
        end
    else
        for i,v in ipairs(self.rawrd) do
            local item = self.Panel_item:clone()
            local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
            item:addChild(nitem)
            g_showItemTips(item,{configid = v.configid})
            -- self.ListView_list:pushBackCustomItem(item)
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.ListView_list:getContentSize().width,self.Panel_item:getContentSize().height)
                self.ListView_list:addChild(layout)
            end
            local x = (i-1)*(item:getContentSize().width + margin ) + boder
            item:setPosition(cc.p(x,self.Panel_item:getContentSize().height))
            layout:addChild(item)
        end
    end
    

    self.shopData = {}
    for i,v in ipairs(RechargeCache.giftlist) do
        if v.rechargetype == 5 then
            self.shopData = v
            break
        end
    end

     self.nodes.Text_qian:setString(g_getChannelPaypriceByPaydata(self.shopData))
    local margin = self.ListView_allow:getItemsMargin()
    local allMargin = (#self.shopData.award - 1)*margin
    boder = (self.ListView_allow:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*#self.shopData.award)/2
    layout = nil
    for i,v in ipairs(self.shopData.award) do
        local item = self.Panel_item:clone()
        local nitem = G_ItemAll:icon({configid = v.objid,netData = {count = v.num}})
        item:addChild(nitem)
        g_showItemTips(item,{configid = v.objid})
        -- self.ListView_allow:pushBackCustomItem(item)
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(self.ListView_allow:getContentSize().width,self.Panel_item:getContentSize().height)
            self.ListView_allow:addChild(layout)
        end
        local x = (i-1)*(item:getContentSize().width + margin ) + boder
        item:setPosition(cc.p(x,self.Panel_item:getContentSize().height))
        layout:addChild(item)
    end
    self.nodes.Image_after_buy:hide()
    -- if  (next(self.planlist) and  self.planlist.activation == 1) then
    --     self.nodes.Button_unlock:hide()
    --     self.nodes.Image_sell:show()
    -- end

end

function UISupremeRewardBuy:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
        return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v.configid )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re.count = re.count + v.itemNum
        else
            table.insert(tempx,{configid = v.configid,count = v.itemNum})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end

function UISupremeRewardBuy:buy()
     local args = {
        recharId = self.shopData.product, --商品id
        productName =self.shopData.title, --商品名
        productDes =self.shopData.describe, --商品描述
        price = self.shopData.costnum, -- 价格
        currency =self.shopData.currency, --币种 cyn  usd
        rechargeproduct = self.shopData.rechargeproduct,
        commodityid     = self.shopData.commodityid,
        }
    g_payFunc(args)
end

function UISupremeRewardBuy:onMessage( msgId,reader )
    if msgId == msg_pb.MSGID_RECHARGE_BUY_RESP then
        if reader.returncode == 0 then
            self.nodes.Button_unlock:hide()
            self.nodes.Image_sell:show()
            
            if self._args._type then
                NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAN_REQ)
            else
                NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_OPEN_REQ)    
            end
        end
    end    
end





   

return UISupremeRewardBuy